"""Sculpts the five spirit companions in Blender and writes one .glb per pet.

Each pet is split at its joints (head, ears, legs, tail ...) so the game can animate it.
A joint has at most one painted mesh and one glowing mesh. Modelled in rig space: Y up,
front towards -Z, feet at y = 0.

    Blender --background --python tools/make_pets.py -- <output folder> [--render <folder>]

Writes <pet>.glb for upload and pets.json (joints, pivots, mesh sizes and offsets).
"""
import json
import math
import os
import random
import struct
import sys
import zlib

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

V = Vector
UP, FRONT = V((0, 1, 0)), V((0, 0, -1))


def rgb(r, g, b):
    return (r, g, b)


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def shade(c, k):
    return tuple(max(0.0, min(255.0, x * k)) for x in c)


# ---------------------------------------------------------------- geometry

class Geo:
    """Triangles with a colour at every face."""

    def __init__(self):
        self.verts, self.faces, self.colors = [], [], []

    def add(self, verts, faces, color):
        n = len(self.verts)
        self.verts.extend(V(v) for v in verts)
        for f in faces:
            self.faces.append(tuple(i + n for i in f))
            if callable(color):
                centre = sum((V(verts[i]) for i in f), V((0, 0, 0))) / len(f)
                self.colors.append(color(centre))
            else:
                self.colors.append(color)
        return self

    def join(self, other):
        n = len(self.verts)
        self.verts.extend(other.verts)
        self.faces.extend(tuple(i + n for i in f) for f in other.faces)
        self.colors.extend(other.colors)
        return self

    def tree(self):
        return BVHTree.FromPolygons(self.verts, self.faces)

    def hit(self, centre, direction):
        """The outermost surface point and normal seen looking back along `direction`."""
        d = V(direction).normalized()
        at, normal, _, _ = self.tree().ray_cast(V(centre) + d * 8, -d)
        if at is None:
            raise ValueError("ray missed from %s towards %s" % (centre, direction))
        if normal.dot(d) < 0:
            normal = -normal
        return at, normal


def from_bmesh(bm):
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.verts.ensure_lookup_table()
    verts = [v.co.copy() for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return verts, faces


def ellipsoid(centre, radii, rot=None, subdiv=3):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    bm.verts.index_update()
    verts, faces = from_bmesh(bm)
    turn = rot if rot is not None else Matrix.Identity(3)
    return [V(centre) + turn @ V((v.x * radii[0], v.y * radii[1], v.z * radii[2])) for v in verts], faces


def frame_from(direction, normal):
    d = V(direction).normalized()
    n = V(normal) - d * V(normal).dot(d)
    if n.length < 1e-5:
        n = d.orthogonal()
    n.normalize()
    return d.cross(n).normalized(), d, n


def spline(points, steps):
    """A smooth curve through the points."""
    p = [V(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for s in range(steps + 1):
        t = s / steps * (len(p) - 3)
        i = min(int(t), len(p) - 4)
        u = t - i
        a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
        out.append(0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (-a + 3 * b - 3 * c + d) * u ** 3))
    return out


def profile(radii, t):
    x = t * (len(radii) - 1)
    i = min(int(x), len(radii) - 2)
    return radii[i] + (radii[i + 1] - radii[i]) * (x - i)


def tube(points, radii, sides=10, steps=18, cap=True):
    path = spline(points, steps)
    verts, faces = [], []
    side = None
    for i, at in enumerate(path):
        way = (path[min(i + 1, steps)] - path[max(i - 1, 0)]).normalized()
        side = way.orthogonal().normalized() if side is None else (side - way * side.dot(way)).normalized()
        other = way.cross(side)
        r = profile(radii, i / steps)
        for k in range(sides):
            a = k / sides * math.tau
            verts.append(at + (side * math.cos(a) + other * math.sin(a)) * r)
    for i in range(steps):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces.append((a, b, b + sides))
            faces.append((a, b + sides, a + sides))
    if cap:
        for end, ring, flip in ((0, 0, True), (steps, steps * sides, False)):
            way = (path[min(end + 1, steps)] - path[max(end - 1, 0)]).normalized()
            tip = len(verts)
            verts.append(path[end] + way * profile(radii, end / steps) * (-0.7 if end == 0 else 0.7))
            for k in range(sides):
                a, b = ring + k, ring + (k + 1) % sides
                faces.append((tip, b, a) if flip else (tip, a, b))
    return verts, faces


def petal(base, direction, normal, length, width, thick, curl=0.0, blunt=0.0, rings=7, sides=8):
    """A flattened, pointed tuft: fur clumps, feathers, leaves and ears."""
    side, d, n = frame_from(direction, normal)
    verts, faces = [], []
    for i in range(rings):
        u = i / rings
        w = math.sin(math.pi * (0.2 + (0.8 - blunt * 0.3) * u)) ** (0.8 - blunt * 0.45)
        at = V(base) + d * (u * length) + n * (curl * u * u * length)
        for k in range(sides):
            a = k / sides * math.tau
            verts.append(at + side * (math.cos(a) * w * width / 2) + n * (math.sin(a) * w * thick / 2))
    for i in range(rings - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces.append((a, b, b + sides))
            faces.append((a, b + sides, a + sides))
    tip = len(verts)
    verts.append(V(base) + d * length + n * (curl * length))
    root = len(verts)
    verts.append(V(base))
    last = (rings - 1) * sides
    for k in range(sides):
        faces.append((last + k, last + (k + 1) % sides, tip))
        faces.append((root, (k + 1) % sides, k))
    return verts, faces


def blob(pieces, color, voxel=0.055, smooth=8, tris=5000):
    """Melts overlapping pieces into one smooth skin, then paints it."""
    verts, faces = [], []
    for v, f in pieces:
        n = len(verts)
        verts.extend(v)
        faces.extend(tuple(i + n for i in face) for face in f)
    mesh = bpy.data.meshes.new("blob")
    mesh.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new("blob", mesh)
    bpy.context.collection.objects.link(obj)
    remesh = obj.modifiers.new("remesh", "REMESH")
    remesh.mode, remesh.voxel_size = "VOXEL", voxel
    soft = obj.modifiers.new("smooth", "SMOOTH")
    soft.factor, soft.iterations = 0.6, smooth
    graph = bpy.context.evaluated_depsgraph_get()
    result = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
    result.calc_loop_triangles()
    count = len(result.loop_triangles)
    bpy.data.objects.remove(obj)
    if count > tris:
        obj = bpy.data.objects.new("thin", result)
        bpy.context.collection.objects.link(obj)
        thin = obj.modifiers.new("decimate", "DECIMATE")
        thin.ratio = tris / count
        graph = bpy.context.evaluated_depsgraph_get()
        result = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
        bpy.data.objects.remove(obj)
        result.calc_loop_triangles()
    out = [v.co.copy() for v in result.vertices]
    tri = [tuple(t.vertices) for t in result.loop_triangles]
    geo = Geo()
    geo.add(out, tri, color)
    return geo


def inside(p, centre, radii, jag=0.0, freq=9.0):
    """Is `p` within an ellipsoid? `jag` gives the edge the look of clumped fur."""
    d = V((p[0] - centre[0], p[1] - centre[1], p[2] - centre[2]))
    r = math.sqrt((d.x / radii[0]) ** 2 + (d.y / radii[1]) ** 2 + (d.z / radii[2]) ** 2)
    if jag:
        r += jag * (abs(math.sin(math.atan2(d.y, d.x) * freq)) + abs(math.sin(math.atan2(d.z, d.x) * freq * 0.7)) - 1.0)
    return r < 1.0


def zigzag(x, z, size=0.09, freq=17.0):
    return size * (abs(((x * freq + z * freq * 0.8) / math.pi) % 2 - 1) - 0.5) * 2


# ---------------------------------------------------------------- faces

def surface_patch(body, centre, direction, radii, color, lift=0.0, turn=0.0):
    """A flat oval stuck on the surface: brows, spots and the like."""
    at, n = body.hit(centre, direction)
    side, d, _ = frame_from(UP, n)
    up = d
    right = up.cross(n).normalized()
    if turn:
        spin = Matrix.Rotation(turn, 3, n)
        right, up = spin @ right, spin @ up
    rot = Matrix((right, up, n)).transposed()
    return Geo().add(*ellipsoid(at + n * lift, radii, rot, 2), color), at, n


def eye(head, centre, direction, rx, ry, iris, lid_color, lash):
    """A big glossy eye set on the head, and the closed lid hidden behind it."""
    at, normal = head.hit(centre, direction)
    n = (normal * 0.45 + FRONT * 0.55).normalized()
    up = (UP - n * UP.dot(n)).normalized()
    right = up.cross(n).normalized()
    rot = Matrix((right, up, n)).transposed()
    at = at - n * 0.015
    geo = Geo()
    dark = rgb(38, 24, 26)

    def disc(out, sx, sy, depth, color, du=0.0, dr=0.0):
        geo.add(*ellipsoid(at + n * out + up * du + right * dr, (sx, sy, depth), rot, 3), color)

    disc(-0.035, rx * 1.1, ry * 1.08, 0.07, dark)
    disc(0.0, rx, ry, 0.075, rgb(250, 242, 232))

    def iris_color(p):
        v = (V(p) - at).dot(up) / (ry * 0.9)
        return mix(shade(iris, 1.55), shade(iris, 0.45), (v + 0.75) / 1.4)

    disc(0.03, rx * 0.86, ry * 0.9, 0.065, iris_color, -ry * 0.05)
    disc(0.062, rx * 0.52, ry * 0.58, 0.05, dark, ry * 0.03)
    for sx, du, dr in ((0.24, 0.36, 0.32), (0.11, -0.3, -0.3)):
        geo.add(*ellipsoid(at + n * 0.112 + up * (ry * du) + right * (rx * dr), (rx * sx, rx * sx, 0.02), rot, 2), rgb(255, 255, 255))
    rim = [at + n * 0.035 + right * (rx * 1.04 * math.cos(a)) + up * (ry * 1.02 * math.sin(a)) for a in (2.75, 2.2, 1.57, 0.95, 0.4)]
    geo.add(*tube(rim, [0.012, 0.03, 0.036, 0.03, 0.012], 6, 12), lash)

    lid = Geo()
    shut = at + n * 0.1
    lid.add(*ellipsoid(shut, (rx * 1.08, ry * 1.06, 0.048), rot, 3), lid_color)
    curve = [shut + n * 0.05 + right * (rx * 0.82 * s) + up * (-ry * 0.28 * (1 - s * s) + ry * 0.05) for s in (-1, -0.5, 0, 0.5, 1)]
    lid.add(*tube(curve, [0.012, 0.026, 0.03, 0.026, 0.012], 6, 12), dark)
    # It waits inside the head and slides forward to blink.
    lid.verts = [v - FRONT * 0.5 for v in lid.verts]
    return geo, lid


def mouth(head, centre, direction, width, height):
    """An open smile with a pink tongue."""
    at, n = head.hit(centre, direction)
    up = (UP - n * UP.dot(n)).normalized()
    right = up.cross(n).normalized()
    rot = Matrix((right, up, n)).transposed()
    geo = Geo()

    def half(p):
        return rgb(104, 44, 48)

    verts, faces = ellipsoid(at - n * 0.015, (width, height, 0.05), rot, 3)
    verts = [v - up * max(0.0, (v - at).dot(up)) * 0.6 for v in verts]
    geo.add(verts, faces, half)
    geo.add(*ellipsoid(at + n * 0.022 - up * height * 0.42, (width * 0.62, height * 0.5, 0.035), rot, 2), rgb(232, 130, 132))
    smile = [at + n * 0.025 + right * (width * 1.3 * s) + up * (height * 0.42 * s * s + 0.004) for s in (-1, -0.5, 0, 0.5, 1)]
    geo.add(*tube(smile, [0.008, 0.016, 0.018, 0.016, 0.008], 5, 12), rgb(70, 40, 40))
    return geo


def paw(centre, radii, color, toes=3):
    pieces = [ellipsoid(centre, radii)]
    x, y, z = centre
    for i in range(toes):
        off = (i - (toes - 1) / 2) * radii[0] * 0.66
        pieces.append(ellipsoid((x + off, y - radii[1] * 0.28, z - radii[2] * 0.78), (radii[0] * 0.34, radii[1] * 0.6, radii[2] * 0.36)))
    return pieces


# ---------------------------------------------------------------- pets

class Pet:
    def __init__(self, name):
        self.name = name
        self.joints = []  # (name, parent, pivot)
        self.paint = {}
        self.glow = {}  # joint -> (colour, Geo)
        self.lights = {}

    def joint(self, name, parent, pivot):
        self.joints.append((name, parent, V(pivot)))
        self.paint[name] = Geo()
        return self.paint[name]

    def move(self, names, offset):
        """Shifts whole joints, geometry and pivot together."""
        by = V(offset)
        self.joints = [(n, parent, pivot + by if n in names else pivot) for n, parent, pivot in self.joints]
        for n in names:
            self.paint[n].verts = [v + by for v in self.paint[n].verts]
            if n in self.glow:
                self.glow[n][1].verts = [v + by for v in self.glow[n][1].verts]

    def shine(self, joint, color, verts, faces, light=False):
        if joint not in self.glow:
            self.glow[joint] = (color, Geo())
        self.glow[joint][1].add(verts, faces, color)
        if light:
            self.lights[joint] = True


def legs_of(pet, corners, build):
    for name, x, y, z in corners:
        geo = pet.joint(name, "body", (x, y, z))
        build(geo, name, x, z)


def fox():
    fur, deep, cream = rgb(184, 102, 66), rgb(156, 82, 54), rgb(238, 222, 200)
    dark, ear_dark = rgb(88, 70, 74), rgb(92, 64, 62)
    orange, yellow = rgb(232, 126, 36), rgb(255, 208, 76)
    pet = Pet("fox")

    body = pet.joint("body", None, (0, 1.0, 0.1))
    body.join(blob([
        ellipsoid((0, 0.98, 0.22), (0.5, 0.47, 0.66)),
        ellipsoid((0, 1.14, -0.16), (0.46, 0.52, 0.42)),
        ellipsoid((-0.24, 0.9, 0.55), (0.3, 0.38, 0.36)), ellipsoid((0.24, 0.9, 0.55), (0.3, 0.38, 0.36)),
    ], lambda p: cream if inside(p, (0, 0.82, -0.42), (0.42, 0.62, 0.45), 0.09) else fur, tris=4500))
    # the ruff on its chest, in layered tufts
    for row, (y, count, spread, length) in enumerate(((1.46, 7, 1.3, 0.34), (1.3, 5, 1.0, 0.38), (1.1, 4, 0.66, 0.38), (0.91, 2, 0.26, 0.32))):
        for i in range(count):
            a = (i / max(count - 1, 1) - 0.5) * 2 * spread
            at, n = body.hit((0, y, -0.05), (math.sin(a), 0, -math.cos(a)))
            body.add(*petal(at - n * 0.07 + UP * 0.1, (n.x * 0.32 + math.sin(a) * 0.3, -1, n.z * 0.32), n, length, 0.34, 0.14, 0.1),
                     shade(cream, 1.0 - row * 0.012 + (i % 2) * 0.015))

    head = pet.joint("head", "body", (0, 1.52, -0.3))
    skull = blob([
        ellipsoid((0, 2.08, -0.34), (0.7, 0.6, 0.58)),
        ellipsoid((-0.4, 1.86, -0.46), (0.4, 0.28, 0.36)), ellipsoid((0.4, 1.86, -0.46), (0.4, 0.28, 0.36)),
        ellipsoid((0, 1.85, -0.82), (0.32, 0.22, 0.3)),
    ], lambda p: cream if (p.y < 1.98 + 0.16 * min(1.0, abs(p.x) / 0.5) - 0.2 * max(0.0, 1 - abs(p.x) / 0.22) + zigzag(p.x, p.z, 0.05) and p.z < -0.34) or inside(p, (0, 1.83, -0.9), (0.34, 0.24, 0.34)) else fur,
        voxel=0.045, tris=7000)
    head.join(skull)
    for s in (-1, 1):
        for i, (dx, dy, length) in enumerate(((0.92, -0.05, 0.36), (0.82, -0.42, 0.36), (0.6, -0.68, 0.3))):
            at, n = skull.hit((s * 0.2, 1.84, -0.46), (s * 1, -0.18 - i * 0.26, -0.3))
            head.add(*petal(at - n * 0.16, (s * dx, dy, 0.08), (0, 0, -1), length, 0.3, 0.17, 0.06), cream)
        brow, _, _ = surface_patch(skull, (0, 2.08, -0.34), (s * 0.42, 0.56, -0.74), (0.13, 0.055, 0.035), shade(cream, 1.02), 0.005, s * -0.25)
        head.join(brow)
    for x, lean, length in ((-0.2, -0.7, 0.34), (-0.07, -0.15, 0.46), (0.08, 0.3, 0.5), (0.2, 0.75, 0.38), (0.26, 1.1, 0.28)):
        at, n = skull.hit((x, 2.08, -0.34), (x * 0.4, 1, -0.45))
        head.add(*petal(at - n * 0.08, (lean * 0.8, 0.55, -0.55), n, length, 0.26, 0.11, 0.12), shade(fur, 1.06))
    nose, _, _ = surface_patch(skull, (0, 1.93, -0.82), (0, 0.12, -1), (0.115, 0.08, 0.07), rgb(48, 38, 44), 0.01)
    head.join(nose)
    head.join(mouth(skull, (0, 1.85, -0.82), (0, -0.42, -1), 0.17, 0.15))

    lids = Geo()
    for s in (-1, 1):
        ball, lid = eye(skull, (0, 2.1, -0.34), (s * 0.45, -0.01, -0.89), 0.21, 0.245, rgb(186, 112, 30), fur, ear_dark)
        head.join(ball)
        lids.join(lid)
    pet.joint("lids", "head", (0, 2.1, -0.34)).join(lids)

    for name, s in (("earL", -1), ("earR", 1)):
        ear = pet.joint(name, "head", (s * 0.42, 2.5, -0.26))
        base, way = V((s * 0.36, 2.34, -0.24)), V((s * 0.5, 1, 0.02)).normalized()
        length = 1.05

        def outer(p, base=base, way=way):
            u = (p - base).dot(way) / length
            return ear_dark if u > 0.6 + zigzag(p.x, p.y, 0.07, 22) else fur

        v, f = petal(base, way, (0, 0, -1), length, 0.68, 0.2, -0.06, 0.1, 12, 14)
        ear.add(v, f, outer)
        ear.add(*petal(base + way * 0.14 + V((0, 0, -0.085)), way, (0, 0, -1), length * 0.68, 0.43, 0.08, -0.04, 0.1, 10, 12), cream)
        for i, (lean, size) in enumerate(((-0.55, 0.34), (-0.1, 0.44), (0.4, 0.28))):
            tuft = V((way.x + lean * s * 0.9, way.y, 0)).normalized()
            ear.add(*petal(base + way * 0.14 + V((0, 0, -0.14 - i * 0.008)), tuft, (0, 0, -1), size, 0.14, 0.07, 0.08), shade(cream, 1.05))

    def leg(geo, name, x, z):
        side = -1 if x < 0 else 1
        front = z < 0.2
        if front:
            pieces = [tube([(x, 1.02, z), (x * 1.08, 0.6, z - 0.04), (x * 1.14, 0.24, z - 0.09)], [0.21, 0.175, 0.17])]
            foot = (x * 1.16, 0.15, z - 0.16)
        else:
            pieces = [ellipsoid((x * 1.02, 0.78, z), (0.24, 0.32, 0.3)), tube([(x, 0.8, z), (x * 1.12, 0.48, z + 0.1), (x * 1.18, 0.22, z + 0.02)], [0.21, 0.17, 0.165])]
            foot = (x * 1.2, 0.15, z - 0.04)
        pieces += paw(foot, (0.22, 0.15, 0.27), dark)
        geo.join(blob(pieces, lambda p: dark if p.y < 0.5 + zigzag(p.x, p.z, 0.08, 24) else fur, voxel=0.035, smooth=4, tris=1800))

    legs_of(pet, (("legFL", -0.29, 0.95, -0.2), ("legFR", 0.29, 0.95, -0.2), ("legBL", -0.3, 0.92, 0.6), ("legBR", 0.3, 0.92, 0.6)), leg)

    # one plume, painted by how far along it we are, cut into two joints
    spine = [(0, 0.98, 0.72), (-0.14, 0.92, 1.16), (-0.46, 1.1, 1.46), (-0.72, 1.52, 1.52), (-0.82, 1.98, 1.38), (-0.78, 2.3, 1.18)]
    path = spline(spine, 60)

    def along(p):
        return min(range(61), key=lambda i: (path[i] - p).length_squared) / 60

    def plume(p):
        t = along(p) + zigzag(p.x, p.y + p.z, 0.055, 13)
        if t > 0.74:
            return mix(yellow, rgb(255, 236, 150), (t - 0.74) * 4)
        if t > 0.55:
            return mix(orange, yellow, (t - 0.55) * 4)
        return mix(fur, deep, t * 1.6) if t < 0.42 else mix(deep, orange, (t - 0.42) * 7)

    def widths(t0, t1):
        return [profile([0.17, 0.3, 0.46, 0.52, 0.45, 0.28, 0.03], t0 + (t1 - t0) * i / 8) for i in range(9)]

    for name, parent, a, b, pivot in (("tail", "body", 0, 27, (0, 0.98, 0.76)), ("tail2", "tail", 24, 60, path[26])):
        seg = pet.joint(name, parent, pivot)
        points = [path[i] for i in range(a, b + 1, max(1, (b - a) // 6))]
        points[-1] = path[b]
        core = tube(points, widths(a / 60, b / 60), 16, 24)
        pieces = [core]
        if name == "tail2":
            for i, t in enumerate((36, 44, 52)):
                for k in range(4):
                    ang = k * 1.57 + i * 0.8
                    way = (path[t + 3] - path[t - 3]).normalized()
                    out = way.orthogonal().normalized()
                    out = Matrix.Rotation(ang, 3, way) @ out
                    r = profile([0.17, 0.3, 0.46, 0.52, 0.45, 0.28, 0.03], t / 60)
                    pieces.append(petal(path[t] + out * r * 0.76, way * 0.95 + out * 0.2, out, 0.34, 0.3, 0.14, -0.05))
        seg.join(blob(pieces, plume, voxel=0.045, smooth=5, tris=3200))
    pet.shine("tail2", rgb(255, 222, 120), *petal(path[53], path[60] - path[53], (0, 0, -1), 0.34, 0.14, 0.14), light=True)
    return pet


def rabbit():
    fur, light, cream = rgb(164, 174, 130), rgb(178, 188, 144), rgb(238, 230, 208)
    pink, rim = rgb(236, 180, 166), rgb(142, 152, 112)
    leaf, moss = rgb(110, 172, 50), rgb(120, 156, 40)
    pet = Pet("hare")

    body = pet.joint("body", None, (0, 0.86, 0.12))
    body.join(blob([
        ellipsoid((0, 0.72, 0.22), (0.8, 0.62, 0.74)),
        ellipsoid((0, 0.86, -0.16), (0.68, 0.54, 0.5)),
        ellipsoid((-0.52, 0.48, 0.34), (0.42, 0.46, 0.56)), ellipsoid((0.52, 0.48, 0.34), (0.42, 0.46, 0.56)),
    ], lambda p: cream if inside(p, (0, 0.56, -0.56), (0.54, 0.66, 0.56), 0.08) else fur, tris=5500))
    for row, (y, count, spread, length) in enumerate(((1.1, 7, 1.25, 0.34), (0.92, 7, 1.1, 0.34), (0.73, 6, 0.9, 0.34), (0.55, 4, 0.55, 0.3))):
        for i in range(count):
            a = (i / (count - 1) - 0.5) * 2 * spread
            at, n = body.hit((0, y, 0.05), (math.sin(a), 0, -math.cos(a)))
            green = abs(a) > 0.72
            body.add(*petal(at - n * 0.06 + UP * 0.08, (n.x * 0.34, -1, n.z * 0.34), n, length, 0.33, 0.12, 0.1),
                     shade(light if green else cream, 1.0 - (row % 2) * 0.03 + (i % 2) * 0.02))

    head = pet.joint("head", "body", (0, 1.38, -0.2))
    skull = blob([
        ellipsoid((0, 1.86, -0.3), (0.72, 0.62, 0.6)),
        ellipsoid((-0.38, 1.64, -0.4), (0.46, 0.34, 0.42)), ellipsoid((0.38, 1.64, -0.4), (0.46, 0.34, 0.42)),
        ellipsoid((0, 1.64, -0.8), (0.3, 0.22, 0.2)),
    ], lambda p: cream if (p.y < 1.66 + zigzag(p.x, p.z, 0.05) and p.z < -0.36 and abs(p.x) < 0.66) or inside(p, (0, 1.63, -0.95), (0.3, 0.3, 0.34)) else fur,
        voxel=0.045, tris=7000)
    head.join(skull)
    for s in (-1, 1):
        for i, (dx, dy, length) in enumerate(((0.95, -0.14, 0.34), (0.8, -0.52, 0.32))):
            at, n = skull.hit((s * 0.2, 1.64, -0.4), (s * 1, -0.2 - i * 0.3, -0.34))
            head.add(*petal(at - n * 0.13, (s * dx, dy, -0.02), (0, 0, -1), length, 0.24, 0.14, 0.06), cream if i else fur)
        brow, _, _ = surface_patch(skull, (0, 1.86, -0.3), (s * 0.4, 0.56, -0.74), (0.11, 0.055, 0.035), cream, 0.005, s * -0.25)
        head.join(brow)
        muzzle = Geo().add(*ellipsoid((s * 0.13, 1.6, -0.91), (0.17, 0.12, 0.11)), shade(cream, 1.03))
        head.join(muzzle)
    for x, lean in ((-0.1, -0.5), (0.04, 0.2), (0.14, 0.7)):
        at, n = skull.hit((x, 1.86, -0.3), (x * 0.4, 1, -0.5))
        head.add(*petal(at - n * 0.07, (lean, 0.45, -0.5), n, 0.3, 0.18, 0.08, 0.12), shade(fur, 1.06))
    head.add(*ellipsoid((0, 1.71, -1.015), (0.095, 0.066, 0.06)), rgb(204, 128, 118))
    head.join(mouth(skull, (0, 1.62, -0.7), (0, -0.62, -1), 0.14, 0.13))
    for s in (-1, 1):
        head.add(*ellipsoid((s * 0.038, 1.475, -0.965), (0.034, 0.055, 0.022)), rgb(255, 250, 238))

    lids = Geo()
    for s in (-1, 1):
        ball, lid = eye(skull, (0, 1.9, -0.3), (s * 0.45, -0.02, -0.89), 0.19, 0.22, rgb(88, 134, 46), fur, rgb(52, 54, 34))
        head.join(ball)
        lids.join(lid)
    pet.joint("lids", "head", (0, 1.9, -0.3)).join(lids)

    for name, s in (("earL", -1), ("earR", 1)):
        ear = pet.joint(name, "head", (s * 0.3, 2.34, -0.14))
        base, way = V((s * 0.28, 2.24, -0.14)), V((s * 0.36, 1, 0.06)).normalized()
        ear.add(*petal(base, way, (0, 0, -1), 1.18, 0.54, 0.19, -0.03, 0.55, 12, 14), lambda p, s=s: rim)
        ear.add(*petal(base + way * 0.1 + V((0, 0, -0.085)), way, (0, 0, -1), 0.95, 0.34, 0.07, -0.025, 0.55, 10, 12), pink)
        for lean, size in ((-0.4, 0.26), (0.2, 0.34)):
            tuft = V((way.x + lean * s, way.y, 0)).normalized()
            ear.add(*petal(base + way * 0.08 + V((0, 0, -0.135)), tuft, (0, 0, -1), size, 0.12, 0.06, 0.08), cream)

    sprout = pet.joint("sprout", "head", (0, 2.44, -0.32))
    sprout.add(*tube([(0, 2.36, -0.32), (0.02, 2.66, -0.36), (-0.01, 2.92, -0.36)], [0.05, 0.038, 0.032], 8, 12), rgb(96, 138, 46))
    for s, up, size in ((-1, 0.32, 0.5), (1, 0.55, 0.56)):
        sprout.add(*petal((0, 2.9, -0.36), (s, up, 0), (0, 0.4, -1), size, 0.32, 0.06, 0.14, 0.0, 10, 12),
                   lambda p, s=s: mix(shade(leaf, 0.9), shade(leaf, 1.3), abs(p.x) * 2.2))

    def leg(geo, name, x, z):
        side = -1 if x < 0 else 1
        if "F" in name:
            pieces = [tube([(x, 0.6, z + 0.04), (x * 1.04, 0.34, z - 0.12), (x * 1.08, 0.2, z - 0.24)], [0.23, 0.2, 0.19])]
            pieces += paw((x * 1.14, 0.15, z - 0.34), (0.25, 0.155, 0.3), cream)
            paint = lambda p: cream if p.y < 0.36 + zigzag(p.x, p.z, 0.05, 24) else fur
        else:
            pieces = paw((x * 1.08, 0.13, z - 0.3), (0.2, 0.13, 0.36), cream)
            pieces.append(ellipsoid((x, 0.3, z), (0.2, 0.22, 0.3)))
            paint = lambda p: cream if p.y < 0.3 + zigzag(p.x, p.z, 0.04, 24) else fur
        geo.join(blob(pieces, paint, voxel=0.033, smooth=4, tris=1600))

    legs_of(pet, (("legFL", -0.32, 0.52, -0.44), ("legFR", 0.32, 0.52, -0.44), ("legBL", -0.66, 0.4, 0.3), ("legBR", 0.66, 0.4, 0.3)), leg)

    tail = pet.joint("tail", "body", (-0.3, 0.72, 0.82))
    centre = V((-0.62, 0.96, 0.92))
    rng = random.Random(7)
    balls = [ellipsoid(centre, (0.4, 0.39, 0.37))]
    for i in range(90):
        d = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
        balls.append(ellipsoid(centre + d * 0.39, (0.09, 0.09, 0.09), None, 2))
    tail.join(blob(balls, lambda p: shade(mix(rgb(92, 122, 34), rgb(152, 188, 56), (p.y - 0.55) * 1.2), 0.93 + 0.14 * random.random()), voxel=0.032, smooth=2, tris=3600))
    tail.add(*ellipsoid((-0.45, 0.52, 0.92), (0.26, 0.21, 0.21)), cream)
    pet.move(("head", "lids", "earL", "earR", "sprout"), (0, -0.24, -0.04))
    return pet


def otter():
    fur, deep, cream = rgb(114, 128, 156), rgb(92, 106, 136), rgb(234, 224, 208)
    stripe, teal = rgb(170, 190, 212), rgb(92, 238, 224)
    pet = Pet("otter")

    body = pet.joint("body", None, (0, 0.78, 0.2))

    def skin(p):
        if inside(p, (0, 0.82, -0.56), (0.44, 0.66, 0.46), 0.08) or (p.y < 0.42 and abs(p.x) < 0.32):
            return cream
        if abs(p.x) > 0.22 and -0.06 < p.z < 1.1:
            for k, (height, half) in enumerate(((0.9, 0.045), (0.7, 0.04), (0.52, 0.032))):
                wave = height + 0.075 * math.sin(p.z * 8 + k * 0.9)
                taper = max(0.0, 1 - ((p.z - 0.5) / 0.6) ** 2)
                if abs(p.y - wave) < half * taper * 1.7:
                    return stripe
        return fur

    body.join(blob([
        ellipsoid((0, 1.0, -0.2), (0.46, 0.56, 0.44)),
        ellipsoid((0, 0.76, 0.24), (0.55, 0.5, 0.64)),
        ellipsoid((0, 0.66, 0.74), (0.55, 0.46, 0.54)),
    ], skin, voxel=0.04, smooth=10, tris=9000))
    for row, (y, count, spread, length) in enumerate(((1.34, 7, 1.15, 0.34), (1.16, 6, 1.0, 0.34), (0.93, 6, 0.95, 0.32))):
        for i in range(count):
            a = (i / (count - 1) - 0.5) * 2 * spread
            if row == 2 and abs(a) < 0.35:
                continue
            at, n = body.hit((0, y, -0.1), (math.sin(a), 0, -math.cos(a)))
            body.add(*petal(at - n * 0.045 + UP * 0.08, (n.x * 0.2, -1, n.z * 0.2), n, length, 0.23, 0.085, 0.12), shade(cream, 1.0 - row * 0.02 + (i % 2) * 0.025))

    head = pet.joint("head", "body", (0, 1.36, -0.28))
    skull = blob([
        ellipsoid((0, 1.86, -0.42), (0.68, 0.58, 0.56)),
        ellipsoid((-0.34, 1.66, -0.52), (0.44, 0.3, 0.4)), ellipsoid((0.34, 1.66, -0.52), (0.44, 0.3, 0.4)),
        ellipsoid((0, 1.68, -0.86), (0.34, 0.22, 0.24)),
    ], lambda p: cream if (p.y < 1.76 + 0.06 * min(1.0, abs(p.x) / 0.4) + zigzag(p.x, p.z, 0.04) and p.z < -0.5) or inside(p, (0, 1.66, -0.98), (0.44, 0.24, 0.36)) else fur,
        voxel=0.042, tris=7000)
    head.join(skull)
    for s in (-1, 1):
        for i, (dx, dy, length) in enumerate(((0.96, -0.1, 0.36), (0.8, -0.5, 0.34), (0.55, -0.74, 0.28))):
            at, n = skull.hit((s * 0.2, 1.68, -0.5), (s * 1, -0.16 - i * 0.26, -0.3))
            head.add(*petal(at - n * 0.12, (s * dx, dy, -0.02), (0, 0, -1), length, 0.21, 0.13, 0.06), cream)
        head.join(Geo().add(*ellipsoid((s * 0.16, 1.68, -1.02), (0.21, 0.14, 0.13)), shade(cream, 1.03)))
        brow, _, _ = surface_patch(skull, (0, 1.86, -0.42), (s * 0.4, 0.62, -0.68), (0.105, 0.06, 0.035), rgb(184, 192, 204), 0.005, s * -0.3)
        head.join(brow)
        for i, (dy, tilt) in enumerate(((0.05, 0.14), (-0.035, -0.02), (-0.11, -0.16))):
            start = V((s * 0.26, 1.68 + dy, -1.1))
            head.add(*tube([start, start + V((s * 0.2, tilt * 0.4, 0.0)), start + V((s * 0.42, tilt, 0.09))], [0.011, 0.008, 0.003], 4, 8), rgb(52, 46, 56))
        ear = V((s * 0.6, 2.24, -0.28))
        head.add(*ellipsoid(ear, (0.2, 0.2, 0.11)), fur)
        head.add(*ellipsoid(ear + V((-s * 0.015, -0.01, -0.085)), (0.11, 0.11, 0.05)), deep)
    head.add(*ellipsoid((0, 1.82, -1.11), (0.135, 0.092, 0.08)), rgb(44, 40, 52))
    head.join(mouth(skull, (0, 1.68, -0.75), (0, -0.55, -1), 0.15, 0.13))

    lids = Geo()
    for s in (-1, 1):
        ball, lid = eye(skull, (0, 1.95, -0.42), (s * 0.46, 0.0, -0.89), 0.165, 0.185, rgb(56, 112, 158), fur, rgb(36, 40, 58))
        head.join(ball)
        lids.join(lid)
    pet.joint("lids", "head", (0, 1.95, -0.42)).join(lids)

    drop = pet.joint("pendant", "body", (0, 1.26, -0.72))
    at, _ = body.hit((0, 0.98, -0.2), (0, 0, -1))
    centre = V((0, 0.98, at.z - 0.13))
    tear = blob([ellipsoid(centre, (0.13, 0.13, 0.08)), tube([centre, centre + V((0, 0.13, 0)), centre + V((0, 0.27, 0))], [0.12, 0.07, 0.012], 10, 10)],
                teal, voxel=0.022, smooth=4, tris=600)
    pet.shine("pendant", teal, tear.verts, tear.faces, light=True)
    drop.add(*ellipsoid(centre + V((-0.035, -0.01, -0.07)), (0.022, 0.04, 0.012), None, 2), rgb(230, 255, 252))

    def leg(geo, name, x, z):
        if "F" in name:
            pieces = [tube([(x * 0.95, 0.9, z + 0.05), (x * 1.1, 0.48, z - 0.07), (x * 1.18, 0.22, z - 0.14)], [0.19, 0.235, 0.215])]
            pieces += paw((x * 1.24, 0.15, z - 0.24), (0.27, 0.155, 0.3), deep, 4)
        else:
            pieces = [ellipsoid((x * 1.05, 0.48, z + 0.06), (0.3, 0.38, 0.4))]
            pieces += paw((x * 1.12, 0.13, z - 0.22), (0.21, 0.13, 0.34), deep, 4)
        geo.join(blob(pieces, lambda p: shade(deep, 1.04) if p.y < 0.3 else fur, voxel=0.033, smooth=4, tris=1700))

    legs_of(pet, (("legFL", -0.33, 0.86, -0.34), ("legFR", 0.33, 0.86, -0.34), ("legBL", -0.46, 0.52, 0.78), ("legBR", 0.46, 0.52, 0.78)), leg)

    spine = [(0, 0.62, 1.04), (-0.14, 0.46, 1.44), (-0.46, 0.62, 1.74), (-0.82, 1.08, 1.82), (-0.98, 1.54, 1.66), (-0.88, 1.78, 1.42), (-0.66, 1.7, 1.26)]
    path = spline(spine, 60)
    thick = [0.34, 0.36, 0.33, 0.28, 0.23, 0.17, 0.08]
    for name, parent, a, b in (("tail", "body", 0, 22), ("tail2", "tail", 20, 42), ("tail3", "tail2", 40, 60)):
        seg = pet.joint(name, parent, path[a + (2 if a else 0)])
        points = [path[i] for i in range(a, b + 1, max(1, (b - a) // 5))]
        points[-1] = path[b]
        radii = [profile(thick, (a + (b - a) * i / 8) / 60) for i in range(9)]
        seg.join(blob([tube(points, radii, 14, 20)], fur, voxel=0.038, smooth=4, tris=1800))
    pet.move(("head", "lids"), (0, -0.07, 0))
    return pet


def owl():
    feather, deep, pale = rgb(128, 110, 138), rgb(106, 90, 120), rgb(232, 218, 208)
    belly, tip = rgb(176, 156, 166), rgb(214, 196, 190)
    beak, claw, glow = rgb(112, 88, 80), rgb(96, 74, 70), rgb(255, 218, 140)
    pet = Pet("owl")

    body = pet.joint("body", None, (0, 1.06, 0.05))
    core = blob([ellipsoid((0, 1.08, 0.06), (0.76, 0.82, 0.68)), ellipsoid((0, 1.5, 0.04), (0.74, 0.55, 0.62))],
                lambda p: belly if inside(p, (0, 0.95, -0.55), (0.62, 0.8, 0.55), 0.06) else feather, tris=5000)
    body.join(core)
    # rows of rounded feathers, overlapping downwards
    for row, (y, count, spread) in enumerate(((1.5, 6, 1.05), (1.25, 6, 1.05), (1.0, 5, 0.88), (0.75, 4, 0.66), (0.54, 2, 0.24))):
        for i in range(count):
            a = (i / (count - 1) - 0.5) * 2 * spread
            at, n = core.hit((0, y, 0.05), (math.sin(a), 0, -math.cos(a)))
            body.add(*petal(at - n * 0.045 + UP * 0.11, (n.x * 0.2, -1, n.z * 0.2), n, 0.36, 0.32, 0.09, 0.08, 0.4),
                     shade(belly, 1.04 - row * 0.012 + (i % 2) * 0.035))
    for row, y in enumerate((1.5, 1.2, 0.9)):
        for i in range(5):
            a = math.pi + (i - 2) * 0.36
            at, n = core.hit((0, y, 0.05), (math.sin(a), 0, -math.cos(a)))
            body.add(*petal(at - n * 0.04 + UP * 0.1, (0, -1, 0), n, 0.34, 0.28, 0.08, 0.1, 0.55), shade(deep, 1.02 + (i % 2) * 0.05))
    for x, y in ((-0.2, 0.62), (0.0, 0.56), (0.2, 0.62)):
        body.add(*petal((x, y, 0.62), (x * 0.6, -0.55, 1), (0, 1, 0.4), 0.46, 0.26, 0.07, -0.1, 0.5), deep)

    head = pet.joint("head", "body", (0, 1.6, 0.02))
    skull = blob([ellipsoid((0, 2.06, -0.04), (0.82, 0.66, 0.68)), ellipsoid((-0.34, 1.92, -0.2), (0.5, 0.42, 0.5)), ellipsoid((0.34, 1.92, -0.2), (0.5, 0.42, 0.5))],
                 lambda p: pale if p.z < -0.3 and (inside(p, (-0.34, 1.98, -0.68), (0.44, 0.46, 0.55)) or inside(p, (0.34, 1.98, -0.68), (0.44, 0.46, 0.55))) else feather,
                 voxel=0.042, tris=7500)
    head.join(skull)
    for s in (-1, 1):
        # the scalloped edge of the face
        for i in range(13):
            a = math.radians(-105 + i * 19)
            dx, dy = s * math.cos(a), math.sin(a)
            try:
                at, n = skull.hit((s * 0.3, 1.98, -0.1), (s * 0.02 + dx * 0.56, dy * 0.6, -0.72))
            except ValueError:
                continue
            if abs(at.x) < 0.1 and at.y > 1.95:
                continue
            head.add(*petal(at - n * 0.03 - V((dx, dy, 0)) * 0.13, (dx, dy, -0.05), n, 0.2, 0.17, 0.07, 0.05, 0.55), shade(pale, 1.0 + (i % 2) * 0.03))
        for i, (a, length) in enumerate(((0.25, 0.62), (0.68, 0.66), (1.1, 0.5), (1.5, 0.36))):
            base = V((s * (0.5 + 0.02 * i), 2.52 - i * 0.07, -0.08 + i * 0.03))
            head.add(*petal(base - V((s * 0.08, 0.06, 0)), (s * math.sin(a), math.cos(a), 0.06), (0, 0, -1), length, 0.22, 0.12, 0.08), shade(feather, 1.0 + (i % 2) * 0.06))
    for y, count, spread, size in ((2.5, 5, 0.85, 0.24), (2.32, 6, 1.5, 0.26)):
        for i in range(count):
            a = math.pi + (i / (count - 1) - 0.5) * 2 * spread
            at, n = skull.hit((0, y, -0.04), (math.sin(a), 0.4, -math.cos(a)))
            head.add(*petal(at - n * 0.04 + UP * 0.08, (n.x * 0.1, -1, n.z * 0.3), n, size, 0.22, 0.06, 0.1, 0.6), shade(feather, 0.97 + (i % 2) * 0.07))
    at, n = skull.hit((0, 1.88, -0.04), (0, -0.04, -1))
    head.add(*petal(at + V((0, 0.12, -0.02)), (0, -0.94, -0.28), (0, 0.3, -1), 0.26, 0.19, 0.16, -0.16, 0.2, 9, 10), beak)

    lids = Geo()
    for s in (-1, 1):
        ball, lid = eye(skull, (0, 1.99, -0.04), (s * 0.45, 0.0, -0.9), 0.215, 0.23, rgb(150, 84, 46), pale, rgb(56, 40, 58))
        head.join(ball)
        lids.join(lid)
    pet.joint("lids", "head", (0, 2.0, -0.04)).join(lids)

    # the crescent on its brow
    cx, cy = 0.0, 2.45
    _, _ = 0, 0
    moon = []
    for i in range(17):
        a = math.radians(55 + i * 250 / 16)
        x, y = cx + 0.145 * math.cos(a), cy + 0.145 * math.sin(a)
        at, n = skull.hit((x, y, -0.04), (0, 0, -1))
        moon.append(at + n * 0.012)
    pet.shine("head", glow, *tube(moon, [0.008, 0.034, 0.055, 0.062, 0.055, 0.034, 0.008], 8, 32), light=True)

    for name, s in (("wingL", -1), ("wingR", 1)):
        wing = pet.joint(name, "body", (s * 0.66, 1.52, 0.04))
        wing.add(*petal((s * 0.66, 1.56, 0.06), (s * 0.16, -1, 0.1), (s, 0, -0.1), 1.0, 0.72, 0.2, -0.02, 0.4, 12, 14), deep)
        for row, (y, count, length, color) in enumerate(((1.5, 3, 0.4, feather), (1.27, 4, 0.42, feather), (1.02, 4, 0.42, shade(feather, 0.95)), (0.86, 4, 0.4, tip))):
            for i in range(count):
                z = -0.2 + (i + 0.5) / count * 0.56
                x = s * (0.77 + 0.05 * row - 0.03 * row * row * 0.3)
                wing.add(*petal((x, y + 0.04, z), (s * 0.08, -1, 0.14 + 0.08 * i), (s, 0.1, -0.12), length, 0.25, 0.08, 0.03, 0.45),
                         shade(color, 1.0 + (i % 2) * 0.04))

    for name, s in (("legL", -1), ("legR", 1)):
        foot = pet.joint(name, "body", (s * 0.3, 0.42, -0.08))
        pieces = [tube([(s * 0.3, 0.46, -0.08), (s * 0.32, 0.2, -0.14)], [0.15, 0.12], 10, 6)]
        for k in (-1, 0, 1):
            pieces.append(tube([(s * 0.32, 0.17, -0.14), (s * 0.32 + k * 0.13, 0.11, -0.31), (s * 0.32 + k * 0.17, 0.08, -0.43)], [0.12, 0.1, 0.085], 8, 10))
        pieces.append(tube([(s * 0.32, 0.17, -0.12), (s * 0.32, 0.08, 0.14)], [0.09, 0.06], 8, 8))
        foot.join(blob(pieces, claw, voxel=0.028, smooth=3, tris=1300))
        for k in (-1, 0, 1):
            foot.add(*petal((s * 0.32 + k * 0.17, 0.08, -0.47), (k * 0.12, -0.45, -1), (0, 1, 0), 0.1, 0.07, 0.06, -0.15), rgb(62, 46, 48))
    pet.move(("head", "lids"), (0, -0.09, 0))
    return pet


def deer():
    fur, deep, cream = rgb(196, 142, 94), rgb(164, 110, 70), rgb(242, 226, 202)
    dark, rim = rgb(92, 62, 48), rgb(110, 72, 50)
    antler, glow, leather = rgb(164, 106, 46), rgb(208, 118, 20), rgb(112, 74, 50)
    pet = Pet("deer")

    body = pet.joint("body", None, (0, 1.28, 0.3))

    def coat(p):
        if inside(p, (0, 1.36, -0.5), (0.34, 0.6, 0.44), 0.09) or (p.y < 1.04 and abs(p.x) < 0.3):
            return cream
        return fur

    core = blob([
        ellipsoid((0, 1.28, 0.4), (0.46, 0.45, 0.7)),
        ellipsoid((0, 1.36, -0.05), (0.42, 0.48, 0.42)),
        ellipsoid((0, 1.34, 0.84), (0.44, 0.44, 0.38)),
        tube([(0, 1.4, -0.12), (0, 1.74, -0.3), (0, 2.02, -0.36)], [0.33, 0.25, 0.25]),
    ], coat, voxel=0.045, tris=6500)
    body.join(core)
    spots = ((0.36, 1.66), (0.56, 1.55), (0.74, 1.68), (0.92, 1.52), (0.68, 1.38), (0.45, 1.34), (0.98, 1.34), (0.86, 1.24), (0.2, 1.54))
    for s in (-1, 1):
        for i, (z, y) in enumerate(spots):
            at, n = core.hit((0, 1.3, z), (s * 1, (y - 1.3) * 2.6, 0))
            size = 0.052 + (i % 3) * 0.014
            side = UP - n * UP.dot(n)
            up = side.normalized()
            rot = Matrix((up.cross(n).normalized(), up, n)).transposed()
            body.add(*ellipsoid(at - n * 0.004, (size, size * 1.05, 0.016), rot, 2), cream)
    for y, count, spread, length in ((1.84, 7, 1.3, 0.28), (1.66, 7, 1.15, 0.32), (1.46, 4, 0.7, 0.32)):
        for i in range(count):
            a = (i / (count - 1) - 0.5) * 2 * spread
            at, n = core.hit((0, y, -0.18), (math.sin(a), 0, -math.cos(a)))
            body.add(*petal(at - n * 0.04 + UP * 0.07, (n.x * 0.2, -1, n.z * 0.2), n, length, 0.2, 0.08, 0.12), shade(cream, 1.0 + (i % 2) * 0.025))
    # collar
    loop = []
    for i in range(17):
        a = i / 16 * math.tau
        at, n = core.hit((0, 1.9 - 0.14 * math.cos(a), -0.3), (math.sin(a), 0, -math.cos(a)))
        loop.append(at + n * (0.09 if math.cos(a) > 0.3 else 0.035))
    body.add(*tube(loop, [0.045, 0.045], 8, 64, False), leather)

    hang = loop[0]
    lamp = pet.joint("lantern", "body", hang)
    x, y, z = hang.x, hang.y - 0.05, hang.z - 0.07
    lamp.add(*tube([(x, y + 0.08, z + 0.05), (x, y - 0.02, z), (x, y - 0.07, z)], [0.026, 0.026], 6, 8), dark)
    y -= 0.09

    def box(centre, radii, turn=0.0):
        cx0, cy0, cz0 = centre
        rx, ry, rz = radii
        verts = [V((cx0 + sx * rx, cy0 + sy * ry, cz0 + sz * rz)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        faces = []
        for quad in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            faces += [(quad[0], quad[1], quad[2]), (quad[0], quad[2], quad[3])]
        return verts, faces

    lamp.add(*tube([(x, y + 0.02, z), (x, y - 0.03, z)], [0.09, 0.19], 4, 1), shade(dark, 1.15))
    lamp.add(*box((x, y - 0.05, z), (0.17, 0.025, 0.14)), dark)
    lamp.add(*box((x, y - 0.34, z), (0.155, 0.03, 0.128)), dark)
    for sx in (-1, 1):
        for sz in (-1, 1):
            lamp.add(*box((x + sx * 0.125, y - 0.195, z + sz * 0.1), (0.018, 0.14, 0.018)), dark)
    lamp.add(*box((x, y - 0.195, z - 0.11), (0.012, 0.14, 0.006)), dark)
    pet.shine("lantern", rgb(255, 208, 104), *box((x, y - 0.195, z), (0.112, 0.125, 0.092)), light=True)

    head = pet.joint("head", "body", (0, 1.98, -0.34))
    skull = blob([
        ellipsoid((0, 2.4, -0.38), (0.6, 0.54, 0.52)),
        ellipsoid((-0.3, 2.22, -0.46), (0.34, 0.28, 0.34)), ellipsoid((0.3, 2.22, -0.46), (0.34, 0.28, 0.34)),
        ellipsoid((0, 2.19, -0.84), (0.27, 0.2, 0.3)),
    ], lambda p: cream if inside(p, (0, 2.14, -0.95), (0.34, 0.24, 0.42), 0.05) or (p.y < 2.1 and p.z < -0.3) else fur, voxel=0.042, tris=7000)
    head.join(skull)
    for s in (-1, 1):
        for i, (dx, dy, length) in enumerate(((0.95, -0.2, 0.3), (0.78, -0.56, 0.28))):
            at, n = skull.hit((s * 0.16, 2.2, -0.42), (s * 1, -0.2 - i * 0.3, -0.34))
            head.add(*petal(at - n * 0.1, (s * dx, dy, -0.02), (0, 0, -1), length, 0.2, 0.12, 0.06), fur if i == 0 else cream)
        brow, _, _ = surface_patch(skull, (0, 2.4, -0.38), (s * 0.4, 0.55, -0.74), (0.12, 0.045, 0.03), cream, 0.005, s * -0.3)
        head.join(brow)
        head.add(*ellipsoid((s * 0.22, 2.87, -0.3), (0.09, 0.07, 0.09)), fur)
    for x, lean, length in ((-0.1, -0.6, 0.3), (0.02, 0.05, 0.4), (0.12, 0.65, 0.32)):
        at, n = skull.hit((x, 2.4, -0.38), (x * 0.4, 1, -0.5))
        head.add(*petal(at - n * 0.06, (lean, 0.6, -0.5), n, length, 0.17, 0.08, 0.14), shade(fur, 1.1))
    nose, _, _ = surface_patch(skull, (0, 2.24, -0.84), (0, 0.2, -1), (0.11, 0.075, 0.065), rgb(56, 38, 36), 0.012)
    head.join(nose)
    head.join(mouth(skull, (0, 2.19, -0.84), (0, -0.5, -1), 0.105, 0.09))
    # antlers: warm brown at the root, glowing above
    for s in (-1, 1):
        root = [(s * 0.2, 2.8, -0.3), (s * 0.27, 3.04, -0.3)]
        head.add(*tube(root, [0.085, 0.076], 10, 6), antler)
        for points, radii in (
            ([(s * 0.27, 3.02, -0.3), (s * 0.34, 3.26, -0.3), (s * 0.32, 3.52, -0.3)], [0.092, 0.086, 0.08]),
            ([(s * 0.3, 3.14, -0.3), (s * 0.5, 3.24, -0.3), (s * 0.66, 3.4, -0.3)], [0.078, 0.072, 0.07]),
            ([(s * 0.33, 3.3, -0.3), (s * 0.2, 3.38, -0.3), (s * 0.12, 3.5, -0.3)], [0.066, 0.062, 0.06]),
        ):
            pet.shine("head", glow, *tube(points, radii, 10, 12), light=s > 0)

    lids = Geo()
    for s in (-1, 1):
        ball, lid = eye(skull, (0, 2.43, -0.38), (s * 0.45, 0.0, -0.89), 0.155, 0.19, rgb(132, 76, 30), fur, rgb(56, 34, 28))
        head.join(ball)
        lids.join(lid)
    pet.joint("lids", "head", (0, 2.43, -0.38)).join(lids)

    for name, s in (("earL", -1), ("earR", 1)):
        ear = pet.joint(name, "head", (s * 0.5, 2.56, -0.26))
        base, way = V((s * 0.44, 2.52, -0.26)), V((s, 0.52, 0.02)).normalized()
        ear.add(*petal(base, way, (0, 0, -1), 0.88, 0.62, 0.17, -0.07, 0.15, 12, 14), rim)
        ear.add(*petal(base + way * 0.03 + V((0, 0, -0.05)), way, (0, 0, -1), 0.76, 0.52, 0.11, -0.065, 0.15, 10, 12), fur)
        ear.add(*petal(base + way * 0.13 + V((0, 0, -0.1)), way, (0, 0, -1), 0.6, 0.37, 0.07, -0.055, 0.15, 10, 12), rgb(236, 196, 170))

    def leg(geo, name, x, z):
        if "F" in name:
            pieces = [tube([(x * 0.95, 1.3, z), (x * 1.05, 0.78, z - 0.04), (x * 1.08, 0.24, z - 0.07)], [0.15, 0.125, 0.118])]
        else:
            pieces = [ellipsoid((x, 1.14, z), (0.22, 0.34, 0.3)), tube([(x, 1.1, z), (x * 1.08, 0.66, z + 0.14), (x * 1.12, 0.24, z + 0.04)], [0.19, 0.125, 0.115])]
        foot_z = z - 0.1 if "F" in name else z + 0.01
        geo.join(blob(pieces, lambda p: cream if p.y < 0.66 + zigzag(p.x, p.z, 0.08, 20) else fur, voxel=0.033, smooth=4, tris=1400))
        fx = x * (1.08 if "F" in name else 1.12)
        for toe in (-1, 1):
            geo.add(*tube([(fx + toe * 0.062, 0.24, foot_z), (fx + toe * 0.078, 0.03, foot_z - 0.04)], [0.09, 0.105], 10, 4), dark)

    legs_of(pet, (("legFL", -0.27, 1.14, -0.1), ("legFR", 0.27, 1.14, -0.1), ("legBL", -0.3, 1.12, 0.86), ("legBR", 0.3, 1.12, 0.86)), leg)

    tail = pet.joint("tail", "body", (0, 1.44, 1.12))
    tail.join(blob([tube([(0, 1.42, 1.08), (0, 1.62, 1.36), (0, 1.94, 1.42)], [0.17, 0.21, 0.05], 12, 14)],
                   lambda p: cream if p.z > 1.42 or p.y > 1.82 else deep, voxel=0.035, smooth=4, tris=1500))
    for x, y, lean in ((-0.14, 1.66, -0.5), (0.14, 1.66, 0.5), (0.0, 1.78, 0.0), (-0.1, 1.55, -0.6), (0.1, 1.55, 0.6)):
        tail.add(*petal((x * 0.5, y - 0.12, 1.36), (lean, 0.75, 0.5), (0, 0, 1), 0.34, 0.2, 0.11, 0.05), cream if y > 1.6 else fur)
    return pet


PETS = {"fox": fox, "hare": rabbit, "otter": otter, "owl": owl, "deer": deer}


# ---------------------------------------------------------------- writing

def painted(geo):
    """A soft painted light: brighter on top, warmer and darker underneath."""
    normals = [V((0, 0, 0)) for _ in geo.verts]
    for f in geo.faces:
        a, b, c = (geo.verts[i] for i in f[:3])
        n = (b - a).cross(c - a)
        for i in f:
            normals[i] += n
    for n in normals:
        n.normalize()
    out = []
    for f, color in zip(geo.faces, geo.colors):
        ny = sum(normals[i].y for i in f) / len(f)
        if min(color) > 250:
            out.append(color)
        else:
            out.append(shade(color, 0.95 + 0.09 * max(-1.0, min(1.0, ny + 0.25))))
    return normals, out


def palette(colors, limit=256):
    """Quantises the face colours to at most `limit` swatches."""
    for step in (4, 6, 8, 12, 16, 24):
        keys = [tuple(min(255, int(round(c / step) * step)) for c in color) for color in colors]
        unique = sorted(set(keys))
        if len(unique) <= limit:
            break
    index = {k: i for i, k in enumerate(unique)}
    return unique, [index[k] for k in keys]


def png(swatches, cells=16, cell=8):
    size = cells * cell
    rows = bytearray()
    for y in range(size):
        rows.append(0)
        for x in range(size):
            i = (y // cell) * cells + x // cell
            rows.extend(swatches[i] if i < len(swatches) else (255, 0, 255))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b"")


def bounds(verts):
    low = V(tuple(min(v[i] for v in verts) for i in range(3)))
    high = V(tuple(max(v[i] for v in verts) for i in range(3)))
    return low, high


def write_glb(meshes, image, file):
    """`meshes`: name -> (points, normals, uvs or None, faces), centred on their own bounds."""
    blob_bytes = bytearray()
    views, accessors, parts, nodes = [], [], [], []

    def view(raw, target=None):
        while len(blob_bytes) % 4:
            blob_bytes.append(0)
        entry = {"buffer": 0, "byteOffset": len(blob_bytes), "byteLength": len(raw)}
        if target:
            entry["target"] = target
        views.append(entry)
        blob_bytes.extend(raw)
        return len(views) - 1

    def accessor(data, fmt, component, kind, count, target, limits=None):
        entry = {"bufferView": view(struct.pack("<%d%s" % (len(data), fmt), *data), target), "componentType": component, "count": count, "type": kind}
        if limits:
            entry["min"], entry["max"] = limits
        accessors.append(entry)
        return len(accessors) - 1

    for name, (points, normals, uvs, faces) in meshes.items():
        low, high = bounds(points)
        attributes = {
            "POSITION": accessor([c for p in points for c in p], "f", 5126, "VEC3", len(points), 34962, (list(low), list(high))),
            "NORMAL": accessor([c for n in normals for c in n], "f", 5126, "VEC3", len(normals), 34962),
        }
        primitive = {"attributes": attributes, "indices": accessor([i for f in faces for i in f], "I", 5125, "SCALAR", len(faces) * 3, 34963)}
        if uvs:
            attributes["TEXCOORD_0"] = accessor([c for uv in uvs for c in uv], "f", 5126, "VEC2", len(uvs), 34962)
            primitive["material"] = 0
        parts.append({"name": name, "primitives": [primitive]})
        nodes.append({"name": name, "mesh": len(parts) - 1})

    picture = view(image)
    gltf = {
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes, "meshes": parts, "accessors": accessors,
        "images": [{"bufferView": picture, "mimeType": "image/png"}],
        "samplers": [{"magFilter": 9728, "minFilter": 9728}],
        "textures": [{"source": 0, "sampler": 0}],
        "materials": [{"name": "paint", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 1}}],
    }
    while len(blob_bytes) % 4:
        blob_bytes.append(0)
    gltf["bufferViews"] = views
    gltf["buffers"] = [{"byteLength": len(blob_bytes)}]
    text = json.dumps(gltf).encode()
    text += b" " * (-len(text) % 4)
    with open(file, "wb") as out:
        out.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob_bytes)))
        out.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        out.write(struct.pack("<II", len(blob_bytes), 0x004E4942) + bytes(blob_bytes))


def export(pet, folder):
    """Writes the .glb and returns the joint table the game poses it with."""
    every = [c for g in pet.paint.values() for c in painted(g)[1]]
    swatches, indices = palette(every)
    cursor = 0
    meshes, joints = {}, []
    origin = next(p for n, _, p in pet.joints if n == "body")
    pivots = {n: p for n, _, p in pet.joints}
    triangles = 0
    for name, parent, pivot in pet.joints:
        entry = {"name": name, "parent": parent, "pivot": list(pivot - (pivots[parent] if parent else origin)), "meshes": []}
        pieces = []
        geo = pet.paint[name]
        if geo.faces:
            normals, _ = painted(geo)
            colors = indices[cursor:cursor + len(geo.faces)]
            cursor += len(geo.faces)
            pieces.append(("paint", geo, normals, colors, None))
        if name in pet.glow:
            color, glow = pet.glow[name]
            pieces.append(("glow", glow, painted(glow)[0], None, color))
        for kind, part, normals, colors, color in pieces:
            low, high = bounds(part.verts)
            centre = (low + high) / 2
            points, norms, uvs, faces, seen = [], [], [], [], {}
            for fi, face in enumerate(part.faces):
                swatch = colors[fi] if colors else 0
                out = []
                for vi in face:
                    key = (vi, swatch)
                    if key not in seen:
                        seen[key] = len(points)
                        p, n = part.verts[vi] - centre, normals[vi]
                        # Roblox's importer turns a model half way round; turn it first.
                        points.append((-p.x, p.y, -p.z))
                        norms.append((-n.x, n.y, -n.z))
                        uvs.append(((swatch % 16 + 0.5) / 16, (swatch // 16 + 0.5) / 16))
                    out.append(seen[key])
                faces.append(tuple(out))
            key = name + "_" + kind
            meshes[key] = (points, norms, uvs if colors else None, faces)
            triangles += len(faces)
            mesh = {"key": key, "size": list(high - low), "offset": list(centre - pivot)}
            if kind == "glow":
                mesh["color"] = [int(c) for c in color]
                mesh["light"] = bool(pet.lights.get(name))
            entry["meshes"].append(mesh)
            if len(faces) >= 20000:
                raise ValueError("%s %s has %d triangles" % (pet.name, key, len(faces)))
        joints.append(entry)
    write_glb(meshes, png(swatches), os.path.join(folder, pet.name + ".glb"))
    print("%s: %d meshes, %d triangles, %d colours" % (pet.name, len(meshes), triangles, len(swatches)))
    return {"lift": origin.y, "joints": joints}


# ---------------------------------------------------------------- preview

def linear(c):
    return tuple(((x / 255) / 12.92 if x / 255 <= 0.04045 else (((x / 255) + 0.055) / 1.055) ** 2.4) for x in c)


def show(pet, offset=(0, 0, 0), blink=False):
    """Builds Blender objects for a preview render."""
    def make(name, geo, colors, emit):
        verts = [v + V(offset) for v in geo.verts]
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts, [], geo.faces)
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        attr = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        data = []
        for poly in mesh.polygons:
            c = linear(colors[poly.index])
            for _ in range(poly.loop_total):
                data.extend((*c, 1.0))
        attr.data.foreach_set("color", data)
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        nodes = material.node_tree.nodes
        shader = nodes["Principled BSDF"]
        source = nodes.new("ShaderNodeVertexColor")
        source.layer_name = "Col"
        material.node_tree.links.new(source.outputs["Color"], shader.inputs["Base Color"])
        shader.inputs["Roughness"].default_value = 0.85
        shader.inputs["Specular IOR Level"].default_value = 0.2
        if emit:
            material.node_tree.links.new(source.outputs["Color"], shader.inputs["Emission Color"])
            shader.inputs["Emission Strength"].default_value = 1.1
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)

    for name, _, _ in pet.joints:
        geo = pet.paint[name]
        if geo.faces and (name != "lids" or blink):
            if name == "lids":
                closed = Geo().join(geo)
                closed.verts = [v + FRONT * 0.5 for v in closed.verts]
                geo = closed
            make(name, geo, painted(geo)[1], False)
        if name in pet.glow:
            make(name + "_glow", pet.glow[name][1], pet.glow[name][1].colors, True)


def stage(folder, name, target, distance, yaw, size):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.view_settings.view_transform = "Standard"
    world = scene.world or bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    back = world.node_tree.nodes["Background"]
    back.inputs["Color"].default_value = (*linear((226, 196, 156)), 1)
    back.inputs["Strength"].default_value = 1.0
    floor = bpy.data.meshes.new("floor")
    floor.from_pydata([V((-30, 0, -30)), V((30, 0, -30)), V((30, 0, 30)), V((-30, 0, 30))], [], [(0, 3, 2, 1)])
    mat = bpy.data.materials.new("floor")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*linear((222, 190, 148)), 1)
    floor.materials.append(mat)
    bpy.context.collection.objects.link(bpy.data.objects.new("floor", floor))
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy, sun.color, sun.angle = 1.8, (1.0, 0.94, 0.86), 0.5
    lamp = bpy.data.objects.new("sun", sun)
    lamp.rotation_euler = V((0.45, -0.75, 0.6)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(lamp)
    cam = bpy.data.cameras.new("cam")
    cam.lens = 85
    eye_obj = bpy.data.objects.new("cam", cam)
    bpy.context.collection.objects.link(eye_obj)
    a = math.radians(yaw)
    at = V(target) + V((math.sin(a) * math.cos(0.16), math.sin(0.16), -math.cos(a) * math.cos(0.16))) * distance
    look = (V(target) - at).normalized()
    right = look.cross(UP).normalized()
    up = right.cross(look)
    eye_obj.matrix_world = Matrix.Translation(at) @ Matrix((right, up, -look)).transposed().to_4x4()
    scene.camera = eye_obj
    scene.render.filepath = os.path.join(folder, name + ".png")
    bpy.ops.render.render(write_still=True)


def clear():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    folder = args[0]
    preview = args[args.index("--render") + 1] if "--render" in args else None
    only = args[args.index("--only") + 1].split(",") if "--only" in args else list(PETS)
    os.makedirs(folder, exist_ok=True)
    if preview:
        os.makedirs(preview, exist_ok=True)
    manifest_path = os.path.join(folder, "pets.json")
    manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
    for name in only:
        clear()
        random.seed(11)
        pet = PETS[name]()
        manifest[name] = export(pet, folder)
        if preview:
            clear()
            show(pet)
            # turned a little, as on the reference sheet
            stage(preview, name, (-0.15, 1.6, 0.1), 12.0, -34, (640, 760))
            if "--turn" in args:
                stage(preview, name + "_side", (0, 1.6, 0.3), 12.5, -90, (760, 760))
    json.dump(manifest, open(manifest_path, "w"), indent=1)


main()
