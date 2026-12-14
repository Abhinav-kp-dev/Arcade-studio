"""Sculpts the outfits in Blender and writes one .glb per outfit.

A garment is split by the body segment it rides on (torso, sleeves, boots ...), and hanging
cloth is split off again so the game can swing it. Each mesh is modelled round the centre of
its segment, on the sizes of a standard blocky R15 avatar, front towards -Z. The game scales
it to whoever wears it.

    Blender --background --python tools/make_outfits.py -- <output folder> [--render <folder>]

Writes <outfit>.glb for upload and outfits.json (segment, size, offset and swing of each mesh).
"""
import json
import math
import os
import random
import sys
from pathlib import Path

# The geometry, palette and .glb writer are shared with the pets.
_pets = (Path(__file__).with_name("make_pets.py")).read_text().rsplit("\nmain()", 1)[0]
# a pale studio backdrop and white light, to compare with the concept sheets
_pets = _pets.replace("(226, 196, 156)", "(236, 230, 234)").replace("(222, 190, 148)", "(228, 222, 226)").replace("(1.0, 0.94, 0.86)", "(1.0, 0.98, 0.96)")
exec(compile(_pets, "make_pets.py", "exec"))

SEGMENTS = {  # size, and where it stands in the preview (studs above the ground)
    "UpperTorso": ((2.0, 1.6, 1.0), (0, 3.9, 0)),
    "LowerTorso": ((2.0, 0.4, 1.0), (0, 2.9, 0)),
    "LeftUpperArm": ((1.0, 1.17, 1.0), (-1.5, 4.08, 0)),
    "LeftLowerArm": ((1.0, 1.05, 1.0), (-1.5, 3.05, 0)),
    "RightUpperArm": ((1.0, 1.17, 1.0), (1.5, 4.08, 0)),
    "RightLowerArm": ((1.0, 1.05, 1.0), (1.5, 3.05, 0)),
    "LeftUpperLeg": ((1.0, 1.22, 1.0), (-0.5, 2.1, 0)),
    "LeftLowerLeg": ((1.0, 1.19, 1.0), (-0.5, 0.92, 0)),
    "RightUpperLeg": ((1.0, 1.22, 1.0), (0.5, 2.1, 0)),
    "RightLowerLeg": ((1.0, 1.19, 1.0), (0.5, 0.92, 0)),
}


# ---------------------------------------------------------------- cloth

def speckle(color, amount=0.07, grain=7.0):
    """Cloth that is not one flat colour: blotches from wear."""
    def paint(p):
        n = math.sin(p.x * grain + p.y * 3.1) + math.sin(p.y * grain * 1.3 - p.z * 2.3) + math.sin(p.z * grain * 0.9 + p.x * 4.7)
        step = -1 if n < -0.8 else (1 if n > 0.9 else 0)
        return shade(color, 1 + step * amount)
    return paint


def super_point(theta, rx, rz, power):
    c, s = math.cos(theta), math.sin(theta)
    return (rx * math.copysign(abs(c) ** (2 / power), c), rz * math.copysign(abs(s) ** (2 / power), s))


def sample(rows, t):
    x = t * (len(rows) - 1)
    i = min(int(x), len(rows) - 2)
    u = x - i
    return [rows[i][k] + (rows[i + 1][k] - rows[i][k]) * u for k in range(len(rows[0]))]


def garment(rows, color, power=3.2, thick=0.07, sides=32, steps=8, arc=(0.0, math.tau),
            folds=0, depth=0.0, hem=None, top=None, flare_folds=True):
    """A thick sheet of cloth lofted through `rows` of (y, half width, half depth, x, z), top first.

    theta 0 is +x, a quarter turn is +z (the back), three quarters -z (the front). `folds` ripples
    round the sheet, deeper towards the hem; `hem(theta)` and `top(theta)` shift the two edges.
    """
    whole = abs(arc[1] - arc[0] - math.tau) < 1e-6
    count = sides if whole else sides + 1
    outer, inner = [], []
    for i in range(steps + 1):
        t = i / steps
        y, rx, rz, cx, cz = sample(rows, t)
        for k in range(count):
            theta = arc[0] + (arc[1] - arc[0]) * k / sides
            ripple = math.sin(theta * folds) * depth * (t if flare_folds else 1) if folds else 0
            shift = (hem(theta) * t ** 3 if hem else 0) + (top(theta) * (1 - t) ** 3 if top else 0)
            x, z = super_point(theta, rx + ripple, rz + ripple, power)
            outer.append(V((cx + x, y + shift, cz + z)))
            x, z = super_point(theta, max(rx + ripple - thick, 0.02), max(rz + ripple - thick, 0.02), power)
            inner.append(V((cx + x, y + shift, cz + z)))
    verts, faces = outer + inner, []
    n = len(outer)

    def quad(a, b, c, d):
        faces.append((a, b, c))
        faces.append((a, c, d))

    for i in range(steps):
        for k in range(count if whole else count - 1):
            a, b = i * count + k, i * count + (k + 1) % count
            c, d = b + count, a + count
            quad(a, b, c, d)
            quad(n + a, n + d, n + c, n + b)
    for k in range(count if whole else count - 1):
        a, b = k, (k + 1) % count
        quad(a, n + a, n + b, b)
        a, b = steps * count + k, steps * count + (k + 1) % count
        quad(a, b, n + b, n + a)
    if not whole:
        for i in range(steps):
            a, d = i * count, (i + 1) * count
            quad(a, d, n + d, n + a)
            a, d = a + count - 1, d + count - 1
            quad(a, n + a, n + d, d)
    return verts, faces, color


def put(geo, *shapes):
    for shape in shapes:
        geo.add(shape[0], shape[1], shape[2])
    return geo


def cord(points, radius, color, sides=8, steps=28):
    verts, faces = tube(points, [radius, radius], sides=sides, steps=steps)
    return verts, faces, color


def rope(points, radius, color, turns=18, steps=64):
    """Two strands twisted round each other."""
    path = spline(points, steps)
    out = []
    for strand in (0, math.pi):
        twisted = []
        side = None
        for i, at in enumerate(path):
            way = (path[min(i + 1, steps)] - path[max(i - 1, 0)]).normalized()
            side = way.orthogonal().normalized() if side is None else (side - way * side.dot(way)).normalized()
            other = way.cross(side)
            a = i / steps * turns * math.tau + strand
            twisted.append(at + (side * math.cos(a) + other * math.sin(a)) * radius * 0.6)
        verts, faces = tube(twisted, [radius * 0.72, radius * 0.72], sides=5, steps=steps)
        out.append((verts, faces, color if strand == 0 else shade(color, 0.84)))
    return out


def box(centre, size, color, bevel=0.05, turn=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=V(size), verts=bm.verts[:])
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES", profile=0.5)
    bm.verts.index_update()
    verts, faces = from_bmesh(bm)
    turn = turn if turn is not None else Matrix.Identity(3)
    return [turn @ v + V(centre) for v in verts], faces, color


def patch(geo, centre, direction, width, height, color, turn=0.0, stitch=(232, 214, 186), lift=0.02):
    """A square of other cloth sewn onto whatever `geo` already holds, with stitches round it."""
    tree = geo.tree()
    d = V(direction).normalized()
    up = V((0, 1, 0)) - d * d.y
    up.normalize()
    right = up.cross(d).normalized()
    spin = Matrix.Rotation(turn, 3, d)
    up, right = spin @ up, spin @ right

    def land(u, v, raise_by):
        start = V(centre) + right * u + up * v + d * 3
        at, _, _, _ = tree.ray_cast(start, -d)
        if at is None:
            at = V(centre) + right * u + up * v
        return at + d * raise_by

    steps = 4
    verts, faces = [], []
    for layer, raised in enumerate((lift + 0.03, -0.02)):
        for j in range(steps + 1):
            for i in range(steps + 1):
                verts.append(land((i / steps - 0.5) * width, (j / steps - 0.5) * height, raised))
    row, n = steps + 1, (steps + 1) ** 2
    for j in range(steps):
        for i in range(steps):
            a = j * row + i
            faces.extend([(a, a + 1, a + row + 1), (a, a + row + 1, a + row)])
            faces.extend([(n + a, n + a + row + 1, n + a + 1), (n + a, n + a + row, n + a + row + 1)])
    ring = [i for i in range(row)] + [j * row + steps for j in range(1, row)] + [steps * row + i for i in range(steps - 1, -1, -1)] + [j * row for j in range(steps - 1, 0, -1)]
    for a, b in zip(ring, ring[1:] + ring[:1]):
        faces.extend([(a, n + a, n + b), (a, n + b, b)])
    stitches = []
    for side in range(4):
        for i in range(3):
            f = (i - 1) * 0.3
            u, v, along = [(f, 0.42, up), (f, -0.42, up), (0.42, f, right), (-0.42, f, right)][side]
            a = land(u * width - (along.dot(right)) * 0.05, v * height - (along.dot(up)) * 0.05, lift + 0.055)
            b = land(u * width + (along.dot(right)) * 0.05, v * height + (along.dot(up)) * 0.05, lift + 0.055)
            stitches.append(cord([a, (a + b) / 2, b], 0.016, stitch, sides=4, steps=3))
    put(geo, (verts, faces, color), *stitches)


class Outfit:
    def __init__(self, name):
        self.name = name
        self.parts = {}  # key -> (segment, Geo, swing)
        self.kind = {}  # key -> "metal", or the colour a glowing mesh shines

    def metal(self, segment, key="metal", **swing):
        """Trim and armour, kept apart so the game can give it a soft shine."""
        geo = self.part(segment, key, **swing)
        self.kind[segment + "_" + key] = "metal"
        return geo

    def glow(self, segment, color, key="glow", **swing):
        geo = self.part(segment, key, **swing)
        self.kind[segment + "_" + key] = color
        return geo

    def part(self, segment, key, hinge=None, heavy=1.0, amount=1.0, side=0.0):
        """A mesh riding on `segment`. With a `hinge` (in the segment's frame) the game swings it:
        `heavy` slows it, `amount` scales it, `side` is which way it may swing freely (+1 back)."""
        full = segment + "_" + key
        if full not in self.parts:
            swing = None
            if hinge is not None:
                swing = {"hinge": list(hinge), "heavy": heavy, "amount": amount, "side": side}
            self.parts[full] = (segment, Geo(), swing)
        return self.parts[full][1]


# ---------------------------------------------------------------- shared pieces

def trim(geo, y, rx, rz, height, color, arc=(0.0, math.tau), hem=None, power=3.4, folds=0, depth=0.0, x=0, z=0, sides=None, thick=0.05):
    """A band along the lower edge of a sheet: the same outline, just outside it."""
    put(geo, garment([(y + height, rx + 0.025, rz + 0.025, x, z), (y, rx + 0.03, rz + 0.03, x, z)], color, power=power, arc=arc,
                     thick=thick + 0.04, hem=hem, top=hem, folds=folds, depth=depth, flare_folds=False, steps=1, sides=sides or 24))


def decal(target, geo, centre, direction, outline, color, lift=0.02, turn=0.0, rings=4, thick=0.04):
    """A flat shape (points round its middle, in studs) laid onto the surface of `target`."""
    tree = target.tree()
    d = V(direction).normalized()
    up = V((0, 1, 0)) - d * d.y
    if up.length < 1e-4:
        up = V((0, 0, 1))
    up.normalize()
    right = up.cross(d).normalized()
    spin = Matrix.Rotation(turn, 3, d)
    up, right = spin @ up, spin @ right

    def land(u, v):
        start = V(centre) + right * u + up * v + d * 3
        at, _, _, _ = tree.ray_cast(start, -d)
        if at is None or (at - start).length > 3.6:
            at = V(centre) + right * u + up * v
        return at + d * lift

    ring = []
    for (u0, v0), (u1, v1) in zip(outline, outline[1:] + outline[:1]):
        for i in range(3):
            ring.append((u0 + (u1 - u0) * i / 3, v0 + (v1 - v0) * i / 3))
    n = len(ring)
    verts = []
    for j in range(rings, 0, -1):
        for u, v in ring:
            verts.append(land(u * j / rings, v * j / rings))
    middle = len(verts)
    verts.append(land(0, 0))
    faces = []
    for j in range(rings - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            faces.extend([(a, b, b + n), (a, b + n, a + n)])
    last = (rings - 1) * n
    faces.extend((last + i, last + (i + 1) % n, middle) for i in range(n))
    # a little body, so the edge is not paper thin
    base = len(verts)
    verts.extend(v - d * thick for v in verts[:n])
    for i in range(n):
        a, b = i, (i + 1) % n
        faces.extend([(a, base + a, base + b), (a, base + b, b)])
    put(geo, (verts, faces, color))


def star(r, inner=0.3, points=4, stretch=1.0):
    out = []
    for i in range(points * 2):
        a = math.pi / 2 - i * math.pi / points
        k = r if i % 2 == 0 else r * inner
        out.append((math.cos(a) * k, math.sin(a) * k * stretch))
    return out


def disc(r, sides=12):
    return [(math.cos(-i / sides * math.tau) * r, math.sin(-i / sides * math.tau) * r) for i in range(sides)]


def diamond_shape(w, h):
    return [(0, h), (w, 0), (0, -h), (-w, 0)]


def leaf_shape(w, h):
    return [(0, h), (w * 0.6, h * 0.45), (w, -h * 0.1), (w * 0.55, -h * 0.65), (0, -h), (-w * 0.55, -h * 0.65), (-w, -h * 0.1), (-w * 0.6, h * 0.45)]


def scroll(target, geo, centre, direction, radius, color, start=0.0, turns=1.35, width=0.045, mirror=1):
    """A curling wave crest drawn on a surface."""
    tree = target.tree()
    d = V(direction).normalized()
    up = V((0, 1, 0)) - d * d.y
    up.normalize()
    right = up.cross(d).normalized()
    path = []
    for i in range(15):
        u = i / 14
        a = start + u * turns * math.tau * mirror
        r = radius * (1 - u * 0.68)
        at = V(centre) + right * math.cos(a) * r + up * math.sin(a) * r
        hit, _, _, _ = tree.ray_cast(at + d * 3, -d)
        path.append((hit if hit is not None and (hit - at).length < 0.9 else at) + d * 0.03)
    verts, faces = tube(path, [width, width * 0.55], sides=5, steps=24)
    geo.add(verts, faces, color)


def panel(o, key, rows, color, arc, hinge, heavy=1.0, amount=0.8, side=0.0, hem=None, edge=None, edge_height=0.1,
          folds=15, depth=0.03, power=3.4, segment="LowerTorso", sides=16, steps=7):
    """A hanging piece that swings, with an optional coloured edge along the bottom."""
    geo = o.part(segment, key, hinge=hinge, heavy=heavy, amount=amount, side=side)
    put(geo, garment([(y, rx, rz, 0, 0) for y, rx, rz in rows], speckle(color, 0.045), power=power, arc=arc, folds=folds, depth=depth, hem=hem, sides=sides, steps=steps))
    if edge:
        y, rx, rz = rows[-1]
        trim(geo, y - 0.01, rx, rz, edge_height, edge, arc=arc, hem=hem, power=power, folds=folds, depth=depth, sides=sides)
    return geo


def pointed(angle, width, drop, ripple=0.0, count=9):
    """A hem that comes to a point at `angle`."""
    def hem(theta):
        off = math.atan2(math.sin(theta - angle), math.cos(theta - angle))
        return -max(0.0, 1 - abs(off) / width) * drop - abs(math.sin(theta * count)) * ripple
    return hem


def body_shell(o, color, front=None):
    torso = o.part("UpperTorso", "shirt")
    put(torso, garment([(0.82, 1.0, 0.52, 0, 0), (0.0, 1.04, 0.56, 0, 0), (-0.82, 1.06, 0.57, 0, 0)], speckle(color, 0.04), power=5, folds=14, depth=0.012, flare_folds=False))
    hips = o.part("LowerTorso", "seat")
    put(hips, garment([(0.24, 1.05, 0.56, 0, 0), (-0.24, 1.03, 0.56, 0, 0)], speckle(color, 0.04), power=5, steps=4))
    return torso


def collar(o, color, edge, top=1.22):
    """Two lapels crossing over the chest, the wearer's left over the right."""
    lapel = o.part("UpperTorso", "lapel")
    for x, lift in ((1, 0.0), (-1, 0.035)):
        path = [V((x * 0.3, top - 0.14, 0.02)), V((x * 0.46, 0.82, -0.44)), V((x * 0.2, 0.4, -0.62 - lift)), V((-x * 0.3, -0.52, -0.62 - lift))]
        put(lapel, cord(path, 0.1, color, sides=6, steps=20))
        put(lapel, cord([p + V((x * 0.11, 0, -0.015)) for p in path], 0.045, edge, sides=5, steps=20))
    return lapel


def sleeves(o, color, cuff=None, fold=9):
    for side, x in (("Left", -1), ("Right", 1)):
        arm = o.part(side + "UpperArm", "sleeve")
        put(arm, garment([(0.6, 0.55, 0.55, 0, 0), (0.0, 0.58, 0.58, 0, 0), (-0.58, 0.565, 0.565, 0, 0)], speckle(color, 0.04), power=4, folds=fold, depth=0.022, flare_folds=False))
        if cuff:
            trim(arm, -0.55, 0.57, 0.57, 0.11, cuff, power=4)


def forearms(o, sleeve, bracer, band, plate=False):
    for side, x in (("Left", -1), ("Right", 1)):
        fore = o.part(side + "LowerArm", "forearm")
        put(fore, garment([(0.53, 0.545, 0.545, 0, 0), (0.0, 0.55, 0.55, 0, 0), (-0.45, 0.54, 0.54, 0, 0)], speckle(sleeve, 0.04), power=4, folds=11, depth=0.016, flare_folds=False, steps=6))
        hard = o.metal(side + "LowerArm") if plate else fore
        put(hard, garment([(0.0, 0.6, 0.6, 0, 0), (-0.46, 0.575, 0.575, 0, 0)], speckle(bracer, 0.04), power=3.8, thick=0.09, steps=4, top=lambda th: -math.sin(th * 2) * 0.04))
        metal = o.metal(side + "LowerArm")
        for y in (0.02, -0.46):
            put(metal, garment([(y + 0.035, 0.615, 0.615, 0, 0), (y - 0.035, 0.615, 0.615, 0, 0)], band, power=3.8, steps=1))
        decal(hard, metal, (x * 0.6, -0.22, 0), (x, 0, 0), diamond_shape(0.11, 0.15), band, lift=0.035, rings=2)


def trousers(o, color, fold=11):
    for side in ("Left", "Right"):
        leg = o.part(side + "UpperLeg", "trousers")
        put(leg, garment([(0.62, 0.52, 0.55, 0, 0), (0.0, 0.55, 0.58, 0, 0), (-0.45, 0.53, 0.56, 0, 0), (-0.62, 0.56, 0.59, 0, 0)], speckle(color, 0.04), power=4, folds=fold, depth=0.022, flare_folds=False, steps=10))


def boots(o, shin, shoe, cuff, band=None, toe=None, point=0.0, metal_shoe=False):
    for side, x in (("Left", -1), ("Right", 1)):
        boot = o.part(side + "LowerLeg", "boot")
        put(boot, garment([(0.58, 0.53, 0.56, 0, 0), (-0.45, 0.545, 0.565, 0, 0)], speckle(shin, 0.05), power=3.8, folds=11, depth=0.015, flare_folds=False, steps=8))
        put(boot, garment([(-0.38, 0.565, 0.6, 0, -0.01), (-0.64, 0.575, 0.64, 0, -0.04), (-0.84, 0.58, 0.73, 0, -0.13)], speckle(shoe, 0.05), power=3.6, steps=8))
        put(boot, box((0, -0.87, -0.13), (1.12, 0.12, 1.45), shade(shoe, 0.55), 0.05))
        put(boot, garment([(0.34, 0.63, 0.66, 0, 0), (0.08, 0.59, 0.62, 0, 0)], speckle(cuff, 0.04), power=3.4, thick=0.11, steps=4, top=pointed(math.tau * 0.75, 1.1, -point)))
        if band:
            metal = o.metal(side + "LowerLeg")
            for y in (0.1, -0.4):
                put(metal, garment([(y + 0.04, 0.61, 0.64, 0, 0), (y - 0.04, 0.61, 0.64, 0, 0)], band, power=3.6, steps=1))
        if toe:
            put(o.metal(side + "LowerLeg"), box((0, -0.74, -0.8), (0.9, 0.24, 0.18), toe, 0.08))


def lantern(o, at, frame, light, glow):
    """A little lantern hung from the belt, swinging on its cord."""
    x, y, z = at
    swing = dict(hinge=(x, 0.0, z + 0.06), heavy=0.6, amount=0.8, side=-1)
    iron = o.metal("LowerTorso", "lantern", **swing)
    put(iron, cord([V((x, 0.02, z + 0.08)), V((x, y + 0.3, z)), V((x, y + 0.24, z))], 0.025, frame, sides=5, steps=6))
    put(iron, box((x, y + 0.21, z), (0.34, 0.08, 0.3), frame, 0.02), box((x, y - 0.21, z), (0.3, 0.08, 0.26), frame, 0.02))
    put(iron, box((x, y + 0.29, z), (0.18, 0.08, 0.16), frame, 0.02))
    for dx in (-0.12, 0.12):
        for dz in (-0.1, 0.1):
            put(iron, box((x + dx, y, z + dz), (0.045, 0.38, 0.045), frame, 0.0))
    put(o.glow("LowerTorso", glow, "flame", **swing), box((x, y, z), (0.19, 0.32, 0.15), light, 0.03))


def sash(o, color, buckle, gem=None, gem_glow=None):
    belt = o.part("LowerTorso", "belt")
    put(belt, garment([(0.22, 1.13, 0.65, 0, 0), (0.07, 1.15, 0.67, 0, 0), (-0.1, 1.13, 0.65, 0, 0)], speckle(color, 0.04), power=4.2, thick=0.1, folds=9, depth=0.012, flare_folds=False, steps=4))
    metal = o.metal("LowerTorso")
    put(metal, box((0, 0.06, -0.69), (0.38, 0.34, 0.09), buckle, 0.04))
    if gem:
        put(o.glow("LowerTorso", gem_glow), (*ellipsoid((0, 0.06, -0.75), (0.1, 0.11, 0.06)), gem))
    else:
        put(metal, box((0, 0.06, -0.745), (0.16, 0.16, 0.05), shade(buckle, 0.6), 0.02))
    return belt


def split_coat(o, rows, color, edge, front_color=None, edge_height=0.11, hem_back=None, hem_front=None, hem_side=None, heavy=1.1):
    """A long open coat: two front panels, two hips and two tails."""
    t = math.tau
    for key, arc, hinge, side, hem in (
        ("frontRight", (t * 0.80, t * 0.93), (0.6, 0.02, -0.6), -1, hem_front),
        ("frontLeft", (t * 0.57, t * 0.70), (-0.6, 0.02, -0.6), -1, hem_front),
        ("hipRight", (t * -0.08, t * 0.10), (1.05, 0.02, 0), 0, hem_side),
        ("hipLeft", (t * 0.40, t * 0.58), (-1.05, 0.02, 0), 0, hem_side),
        ("tailRight", (t * 0.09, t * 0.249), (0.45, 0.02, 0.62), 1, hem_back),
        ("tailLeft", (t * 0.251, t * 0.41), (-0.45, 0.02, 0.62), 1, hem_back),
    ):
        panel(o, key, rows, color, arc, hinge, heavy=heavy, amount=0.85, side=side, hem=hem, edge=edge, edge_height=edge_height, sides=12, folds=17)


# ---------------------------------------------------------------- D: Willow Tunic

def willow():
    o = Outfit("willow")
    cream, green, deep, light = (228, 208, 172), (118, 138, 68), (82, 102, 52), (146, 160, 80)
    ochre, bark, bark_dark, brown = (206, 164, 66), (116, 82, 56), (84, 60, 42), (100, 74, 54)
    t = math.tau
    body_shell(o, green)
    put(o.part("UpperTorso", "vneck"), garment([(0.83, 0.56, 0.585, 0, 0), (0.3, 0.3, 0.6, 0, 0)], cream, power=3, arc=(t * 0.66, t * 0.84), sides=10, steps=3))
    collar(o, ochre, shade(ochre, 1.15))
    # the hood resting on the shoulders
    hood = o.part("UpperTorso", "hood")
    put(hood, garment([(1.18, 0.6, 0.52, 0, 0.08), (0.95, 0.86, 0.72, 0, 0.08), (0.76, 0.98, 0.72, 0, 0.05)], speckle(light, 0.04), power=2.6, thick=0.13, folds=7, depth=0.04, flare_folds=False, steps=6,
                      arc=(t * -0.19, t * 0.69), hem=pointed(t * 0.25, 1.2, 0.34), sides=30))
    put(hood, (*ellipsoid((0, 0.82, 0.68), (0.55, 0.34, 0.24)), shade(light, 0.92)))
    for side, x in (("Left", -1), ("Right", 1)):
        plates = o.part(side + "UpperArm", "bark")
        for i, (y, w, c) in enumerate(((0.74, 0.62, bark), (0.46, 0.7, bark_dark), (0.2, 0.74, bark))):
            put(plates, garment([(y, w - 0.2, w - 0.12, x * (0.02 + i * 0.03), 0), (y - 0.14, w, w, x * (0.05 + i * 0.03), 0), (y - 0.3, w + 0.01, w + 0.01, x * (0.07 + i * 0.03), 0)],
                                speckle(c, 0.09), power=3.2, thick=0.1, steps=4, hem=pointed(0.0 if x > 0 else math.pi, 1.0, 0.16, 0.05, 6)))
        ring = o.metal(side + "UpperArm")
        if x < 0:
            put(ring, cord([V((-0.78 - math.cos(i / 12 * t) * 0.0, 0.48 + math.sin(i / 12 * t) * 0.15, math.cos(i / 12 * t) * 0.15)) for i in range(13)], 0.035, ochre, sides=5))
    sleeves(o, green)
    for side, x in (("Left", -1), ("Right", 1)):
        arm = o.part(side + "UpperArm", "sleeve")
        put(arm, garment([(-0.36, 0.61, 0.61, 0, 0), (-0.56, 0.625, 0.625, 0, 0)], speckle(cream, 0.05), power=4, thick=0.09, steps=3))
        fore = o.part(side + "LowerArm", "wraps")
        for i in range(2):
            y = 0.52 - i * 0.16
            put(fore, garment([(y, 0.545 + i * 0.012, 0.545 + i * 0.012, 0, 0), (y - 0.18, 0.55, 0.55, 0, 0)], speckle(cream if i else shade(cream, 0.9), 0.05), power=4.5, steps=2,
                              hem=lambda th, i=i: math.sin(th + i * 2.3) * 0.045))
    forearms(o, brown, bark_dark, ochre)
    sash(o, bark, ochre)
    put(o.part("LowerTorso", "belt"), garment([(0.04, 1.165, 0.685, 0, 0), (-0.06, 1.165, 0.685, 0, 0)], ochre, power=4.2, steps=1))
    lantern(o, (0.72, -0.36, -0.86), bark_dark, (160, 214, 70), (130, 190, 40))

    # the split tunic and its leaf panels
    for key, arc, hinge, side in (("frontLeft", (t * 0.56, t * 0.72), (-0.55, 0.0, -0.6), -1), ("frontRight", (t * 0.78, t * 0.94), (0.55, 0.0, -0.6), -1)):
        g = panel(o, key, [(0.0, 1.1, 0.62), (-0.5, 1.16, 0.72), (-1.05, 1.2, 0.8)], green, arc, hinge, amount=0.8, side=side, hem=pointed((arc[0] + arc[1]) / 2, 0.55, 0.32), edge=light)
        mid = (arc[0] + arc[1]) / 2
        out = (math.cos(mid), 0, math.sin(mid))
        decal(g, g, (math.cos(mid) * 1.0, -0.68, math.sin(mid) * 0.72), out, leaf_shape(0.2, 0.42), light, lift=0.04, turn=0.2 if side else 0)
    for x, mid in ((1, 0.0), (-1, math.pi)):
        panel(o, "hip" + ("Right" if x > 0 else "Left"), [(0.0, 1.14, 0.66), (-0.55, 1.26, 0.76), (-1.0, 1.32, 0.82)], deep, (mid - 0.55, mid + 0.55), (x * 1.08, 0.02, 0), side=0,
              hem=pointed(mid, 0.55, 0.42), edge=light)
    back = panel(o, "back", [(0.0, 1.1, 0.64), (-0.6, 1.18, 0.78), (-1.15, 1.2, 0.86)], green, (t * 0.09, t * 0.41), (0, 0.02, 0.62), side=1, hem=pointed(t * 0.25, 1.0, 0.45), edge=light, sides=24)
    decal(back, back, (0, -0.72, 0.8), (0, 0, 1), leaf_shape(0.24, 0.45), light, lift=0.04)
    for x in (-1, 1):
        decal(back, back, (x * 0.34, -0.62, 0.78), (x * 0.2, 0, 1), leaf_shape(0.13, 0.3), ochre, lift=0.05, turn=x * 0.6)
    trousers(o, brown)
    boots(o, brown, bark_dark, bark, point=0.3)
    for side in ("Left", "Right"):
        cuff = o.part(side + "LowerLeg", "boot")
        trim(cuff, 0.09, 0.6, 0.63, 0.06, ochre, power=3.4)
    return o


# ---------------------------------------------------------------- C: Tidewater Haori

def tidewater():
    o = Outfit("tidewater")
    ivory, cyan, teal, navy = (238, 228, 200), (48, 146, 158), (36, 112, 132), (36, 50, 82)
    gem, glow = (90, 214, 214), (40, 170, 180)
    t = math.tau
    body_shell(o, ivory)
    haori = o.part("UpperTorso", "haori")
    put(haori, garment([(0.84, 1.08, 0.6, 0, 0), (0.0, 1.13, 0.65, 0, 0), (-0.84, 1.15, 0.66, 0, 0)], speckle(cyan, 0.04), power=4.5, arc=(t * -0.19, t * 0.69), folds=13, depth=0.02, flare_folds=False, sides=40))
    collar(o, ivory, navy)
    cape = o.part("UpperTorso", "capelet")
    put(cape, garment([(1.14, 0.56, 0.46, 0, 0.05), (0.92, 1.06, 0.7, 0, 0.04), (0.56, 1.3, 0.78, 0, 0.02)], speckle(navy, 0.04), power=2.8, thick=0.09, arc=(t * -0.19, t * 0.69), sides=34, steps=7, hem=pointed(t * 0.25, 1.0, 0.16)))
    trim(cape, 0.55, 1.3, 0.78, 0.09, ivory, arc=(t * -0.19, t * 0.69), hem=pointed(t * 0.25, 1.0, 0.16), power=2.8, sides=34, z=0.02)
    decal(cape, cape, (0, 0.82, 0.8), (0, 0, 1), disc(0.34, 16), ivory, lift=0.025)
    decal(cape, cape, (0, 0.82, 0.86), (0, 0, 1), disc(0.25, 14), navy, lift=0.055, thick=0.03)
    scroll(cape, cape, (0.02, 0.82, 0.9), (0, 0, 1), 0.2, ivory, start=0.4, width=0.04)

    sleeves(o, cyan, cuff=ivory)
    for side, x in (("Left", -1), ("Right", 1)):
        arm = o.part(side + "UpperArm", "sleeve")
        scroll(arm, arm, (x * 0.62, -0.18, 0.02), (x, 0, -0.25), 0.3, ivory, start=math.pi * 0.2, mirror=x)
        # the wide hanging sleeve
        fore = o.part(side + "LowerArm", "sleeve")
        put(fore, garment([(0.56, 0.57, 0.6, 0, 0), (0.0, 0.7, 0.82, x * 0.05, 0.06), (-0.34, 0.8, 1.0, x * 0.1, 0.1)], speckle(cyan, 0.04), power=3.6, thick=0.07, folds=7, depth=0.04, steps=9, hem=pointed(t * 0.25, 1.4, 0.34)))
        trim(fore, -0.35, 0.8, 1.0, 0.14, ivory, hem=pointed(t * 0.25, 1.4, 0.34), power=3.6, folds=7, depth=0.04, x=x * 0.1, z=0.1, sides=32)
        scroll(fore, fore, (x * 0.8, -0.14, -0.05), (x, 0, -0.2), 0.27, ivory, start=math.pi * 1.1, mirror=-x)
        scroll(fore, fore, (x * 0.35, -0.1, -1.0), (0, 0, -1), 0.22, ivory, start=math.pi * 0.1, mirror=x)
        scroll(fore, fore, (x * 0.3, -0.14, 1.1), (0, 0, 1), 0.24, ivory, start=math.pi * 0.6, mirror=x)

    sash(o, navy, teal, gem=gem, gem_glow=glow)
    lantern(o, (0.78, -0.4, -0.9), navy, (110, 230, 224), (40, 180, 180))
    put(o.part("LowerTorso", "belt"), cord([V((0.2, 0.0, -0.72)), V((0.5, -0.06, -0.78)), V((0.78, 0.0, -0.7))], 0.045, ivory, sides=5, steps=8))
    split_coat(o, [(0.0, 1.14, 0.66), (-0.65, 1.26, 0.8), (-1.3, 1.36, 0.92)], cyan, ivory, edge_height=0.17,
               hem_back=pointed(t * 0.25, 1.1, 0.3), hem_front=lambda th: -0.1, hem_side=lambda th: -0.12, heavy=1.25)
    for key, at, way, mirror in (("tailRight", (0.62, -0.92, 0.86), (0.2, 0, 1), 1), ("tailLeft", (-0.62, -0.92, 0.86), (-0.2, 0, 1), -1),
                                 ("frontRight", (0.72, -0.94, -0.76), (0.2, 0, -1), -1), ("frontLeft", (-0.72, -0.94, -0.76), (-0.2, 0, -1), 1),
                                 ("hipRight", (1.3, -0.9, 0), (1, 0, 0), 1), ("hipLeft", (-1.3, -0.9, 0), (-1, 0, 0), -1)):
        g = o.part("LowerTorso", key)
        scroll(g, g, at, way, 0.27, ivory, start=math.pi * (0.1 if mirror > 0 else 0.9), mirror=mirror)

    for side in ("Left", "Right"):
        leg = o.part(side + "UpperLeg", "hakama")
        put(leg, garment([(0.62, 0.53, 0.57, 0, 0), (-0.1, 0.6, 0.65, 0, 0), (-0.66, 0.64, 0.68, 0, 0)], speckle(navy, 0.04), power=3.8, folds=13, depth=0.035, steps=9))
    boots(o, cyan, navy, navy)
    for side in ("Left", "Right"):
        boot = o.part(side + "LowerLeg", "boot")
        for y, tilt in ((-0.12, 0.09), (-0.3, -0.09)):
            put(boot, garment([(y + 0.04, 0.575, 0.595, 0, 0), (y - 0.04, 0.575, 0.595, 0, 0)], teal, power=3.8, steps=1, top=lambda th, k=tilt: math.cos(th) * k, hem=lambda th, k=tilt: math.cos(th) * k))
        trim(boot, 0.09, 0.6, 0.63, 0.06, ivory, power=3.4)
    return o


# ---------------------------------------------------------------- B: Emberguard Coat

def emberguard():
    o = Outfit("emberguard")
    crimson, deep, coal = (146, 38, 40), (104, 28, 34), (58, 50, 56)
    brass, fire, ember = (222, 164, 60), (250, 150, 40), (200, 92, 20)
    t = math.tau
    body_shell(o, crimson)
    coat = o.part("UpperTorso", "coat")
    put(coat, garment([(0.84, 1.08, 0.6, 0, 0), (0.0, 1.13, 0.65, 0, 0), (-0.84, 1.13, 0.64, 0, 0)], speckle(crimson, 0.04), power=4.5, folds=12, depth=0.016, flare_folds=False, sides=40))
    brassy = o.metal("UpperTorso")
    decal(coat, coat, (0, 0.0, -0.7), (0, 0, -1), [(-0.2, 0.82), (0.2, 0.82), (0.16, -0.82), (-0.16, -0.82)], deep, lift=0.02, rings=5)
    for y in (0.4, 0.08, -0.24):
        put(brassy, box((0, y, -0.7), (0.56, 0.11, 0.07), brass, 0.03))
        for x in (-0.3, 0.3):
            put(brassy, (*ellipsoid((x, y, -0.7), (0.075, 0.075, 0.055)), brass))
    for x in (-1, 1):
        put(brassy, cord([V((x * 0.62, 0.86, -0.5)), V((x * 0.42, 0.3, -0.7)), V((x * 0.3, -0.8, -0.68))], 0.038, brass, sides=5, steps=16))
    # the raised collar
    stand = o.part("UpperTorso", "collar")
    tall = lambda th: 0.16 * max(0.0, math.sin(th)) + 0.1 * abs(math.cos(th))
    put(stand, garment([(1.3, 0.72, 0.62, 0, 0.05), (1.02, 0.58, 0.52, 0, 0.02), (0.76, 0.66, 0.6, 0, 0)], speckle(crimson, 0.04), power=2.8, thick=0.1, arc=(t * -0.19, t * 0.69), sides=30, top=tall, steps=6))
    put(o.metal("UpperTorso"), garment([(1.33, 0.735, 0.635, 0, 0.05), (1.26, 0.72, 0.62, 0, 0.05)], brass, power=2.8, arc=(t * -0.19, t * 0.69), sides=30, top=tall, hem=tall, steps=1))
    # the flame on the back
    flame = [(0.02, 0.56), (0.2, 0.24), (0.14, 0.14), (0.34, 0.02), (0.3, -0.3), (0.06, -0.46), (-0.22, -0.34), (-0.32, -0.06), (-0.16, -0.12), (-0.18, 0.2), (-0.04, 0.12)]
    mark = o.glow("UpperTorso", (210, 130, 30))
    decal(coat, mark, (0, 0.04, 0.8), (0, 0, 1), flame, (240, 165, 45), lift=0.035, rings=3)

    # the furnace on the left shoulder, a plate on the right
    for side, x in (("Left", -1), ("Right", 1)):
        arm = o.part(side + "UpperArm", "sleeve")
        metal = o.metal(side + "UpperArm")
        if x > 0:
            iron = o.metal(side + "UpperArm", "furnace")
            put(iron, box((x * 0.2, 0.6, 0), (1.2, 0.72, 1.3), speckle(coal, 0.08), 0.2, Matrix.Rotation(-0.22, 3, "Z")))
            put(iron, box((x * 0.3, 1.0, 0), (0.66, 0.2, 0.8), coal, 0.07, Matrix.Rotation(-0.22, 3, "Z")))
            slots = o.glow(side + "UpperArm", ember)
            for k in range(3):
                put(slots, box((k * 0.25 - 0.02, 0.62 - k * 0.05, -0.67), (0.11, 0.38, 0.05), fire, 0.02, Matrix.Rotation(-0.22, 3, "Z") @ Matrix.Rotation(-0.25, 3, "Z")))
            put(metal, box((x * 0.14, 0.2, 0), (1.34, 0.14, 1.4), brass, 0.05, Matrix.Rotation(-0.22, 3, "Z")))
        else:
            put(metal, garment([(0.82, 0.3, 0.5, 0.0, 0), (0.62, 0.64, 0.66, 0.04, 0), (0.34, 0.72, 0.7, 0.08, 0)], brass, power=3, thick=0.08, steps=5, hem=pointed(0, 1.1, 0.14)))
            put(o.metal(side + "UpperArm", "plate"), garment([(0.86, 0.22, 0.42, 0.0, 0), (0.66, 0.56, 0.6, 0.05, 0), (0.42, 0.64, 0.66, 0.08, 0)], speckle(coal, 0.08), power=3, thick=0.1, steps=5))
    sleeves(o, crimson, cuff=brass)
    forearms(o, deep, coal, brass, plate=True)
    for side, x in (("Left", -1), ("Right", 1)):
        fore = o.part(side + "LowerArm", "forearm")
        put(fore, garment([(0.5, 0.57, 0.57, 0, 0), (0.12, 0.66, 0.66, 0, 0)], speckle(crimson, 0.04), power=3.8, thick=0.09, steps=4, hem=pointed(0 if x > 0 else math.pi, 1.2, 0.2)))
        trim(fore, 0.11, 0.66, 0.66, 0.08, brass, hem=pointed(0 if x > 0 else math.pi, 1.2, 0.2), power=3.8)

    sash(o, coal, brass, gem=(250, 160, 50), gem_glow=ember)
    lantern(o, (0.78, -0.4, -0.9), coal, (255, 170, 60), (220, 110, 20))
    hem_back = pointed(t * 0.25, 1.3, 0.34)
    split_coat(o, [(0.0, 1.16, 0.68), (-0.7, 1.3, 0.84), (-1.45, 1.4, 0.98)], crimson, brass, edge_height=0.1,
               hem_back=hem_back, hem_front=pointed(t * 0.75, 0.9, -0.2), hem_side=lambda th: -0.16, heavy=1.3)
    # a line of live coals along the lower edge of the coat
    for key, arc, hem in (("tailRight", (t * 0.09, t * 0.249), hem_back), ("tailLeft", (t * 0.251, t * 0.41), hem_back), ("hipRight", (t * -0.08, t * 0.10), lambda th: -0.16), ("hipLeft", (t * 0.40, t * 0.58), lambda th: -0.16)):
        swing = o.parts["LowerTorso_" + key][2]
        live = o.glow("LowerTorso", ember, key + "Coal", hinge=swing["hinge"], heavy=swing["heavy"], amount=swing["amount"], side=swing["side"])
        trim(live, -1.55, 1.405, 0.985, 0.07, fire, arc=arc, hem=hem, folds=17, depth=0.03, sides=12)
    trousers(o, coal)
    boots(o, coal, coal, deep, band=brass, toe=brass, point=0.22)
    return o


# ---------------------------------------------------------------- A: Starfall Regalia

def starfall():
    o = Outfit("starfall")
    night, violet, silver, grey = (48, 44, 88), (104, 66, 156), (184, 178, 204), (130, 124, 150)
    cyan, glow = (130, 214, 255), (60, 150, 220)
    t = math.tau
    body_shell(o, night)
    robe = o.part("UpperTorso", "robe")
    put(robe, garment([(0.84, 1.08, 0.6, 0, 0), (0.0, 1.13, 0.65, 0, 0), (-0.84, 1.13, 0.64, 0, 0)], speckle(night, 0.04), power=4.5, folds=12, depth=0.018, flare_folds=False, sides=40))
    metal = o.metal("UpperTorso")
    for x in (-1, 1):
        put(metal, cord([V((x * 0.52, 0.88, -0.56)), V((x * 0.3, 0.35, -0.72)), V((0, -0.1, -0.7))], 0.045, silver, sides=5, steps=18))
    spark = o.glow("UpperTorso", glow)
    decal(robe, spark, (0, 0.34, -0.8), (0, 0, -1), star(0.4, 0.24, 4, 1.15), cyan, lift=0.07, rings=3)
    for x in (-1, 1):
        put(o.part("UpperTorso", "lapel"), cord([V((x * 0.34, 1.08, -0.1)), V((x * 0.62, 0.66, -0.55)), V((x * 0.6, -0.2, -0.64)), V((x * 0.34, -0.78, -0.66))], 0.085, violet, sides=6, steps=18))

    # the cape: heavier over the wearer's right shoulder, falling lower on that side
    cape_hem = lambda th: -max(0.0, 1 - abs(math.atan2(math.sin(th - t * 0.14), math.cos(th - t * 0.14))) / 1.5) * 0.62
    top_cape = o.part("UpperTorso", "mantle")
    put(top_cape, garment([(1.18, 0.6, 0.5, 0, 0.06), (0.92, 1.18, 0.74, 0, 0.06), (0.5, 1.36, 0.82, 0, 0.04)], speckle(violet, 0.04), power=2.8, thick=0.09, arc=(t * -0.14, t * 0.6), sides=34, steps=7, hem=pointed(t * 0.1, 1.3, 0.34)))
    trim(top_cape, 0.49, 1.36, 0.82, 0.1, silver, arc=(t * -0.14, t * 0.6), hem=pointed(t * 0.1, 1.3, 0.34), power=2.8, sides=34, z=0.04)
    hinge = (0.1, 0.45, 0.84)
    cape = o.part("UpperTorso", "cape", hinge=hinge, heavy=1.35, amount=0.95, side=1)
    put(cape, garment([(0.52, 1.24, 0.84, 0, 0.04), (-0.4, 1.34, 0.94, 0, 0.06), (-1.35, 1.46, 1.06, 0, 0.1)], speckle(night, 0.04), power=2.9, thick=0.08, arc=(t * 0.04, t * 0.46), folds=13, depth=0.05, hem=cape_hem, sides=30, steps=10))
    trim(cape, -1.36, 1.46, 1.06, 0.11, silver, arc=(t * 0.04, t * 0.46), hem=cape_hem, power=2.9, folds=13, depth=0.05, z=0.1, sides=30)
    stars = o.glow("UpperTorso", glow, "constellation", hinge=hinge, heavy=1.35, amount=0.95, side=1)
    spots = [(-0.62, 0.1), (-0.14, -0.08), (0.3, -0.36), (0.62, -0.8), (0.08, -0.74)]
    tree = cape.tree()

    def on_cape(x, y):
        at, _, _, _ = tree.ray_cast(V((x, y, 4)), V((0, 0, -1)))
        return (at if at is not None else V((x, y, 1.1))) + V((0, 0, 0.035))

    for a, b in ((0, 1), (1, 2), (2, 3), (2, 4)):
        (x0, y0), (x1, y1) = spots[a], spots[b]
        points = [on_cape(x0 + (x1 - x0) * i / 4, y0 + (y1 - y0) * i / 4) for i in range(5)]
        put(stars, cord(points, 0.016, cyan, sides=4, steps=10))
    for i, (x, y) in enumerate(spots):
        decal(cape, stars, (x, y, 1.3), (0, 0, 1), star(0.16 if i in (0, 3) else 0.12, 0.3), cyan, lift=0.05, rings=2)

    for side, x in (("Left", -1), ("Right", 1)):
        moon = o.metal(side + "UpperArm", "crescent")
        radius = 0.66 if x > 0 else 0.5
        horn = []
        for i in range(14):
            a = math.radians(-35 + i * 14.6)
            horn.append(V((x * (0.12 + math.cos(a) * radius), 0.3 + math.sin(a) * radius, 0)))
        for z in (-0.5, -0.25, 0.0, 0.25, 0.5):
            verts, faces = tube([p + V((0, 0, z * 0.9)) for p in horn], [0.05, 0.17, 0.17, 0.03], sides=6, steps=16)
            moon.add(verts, faces, silver if abs(z) > 0.3 else shade(silver, 0.86))
        dot = o.glow(side + "UpperArm", glow)
        put(dot, (*ellipsoid((x * (0.14 + radius), 0.34, -0.5), (0.085, 0.085, 0.07)), cyan))
    sleeves(o, night, cuff=silver)
    forearms(o, violet, grey, silver, plate=True)

    sash(o, violet, silver, gem=cyan, gem_glow=glow)
    lantern(o, (0.8, -0.4, -0.9), silver, (140, 220, 255), (50, 140, 220))
    t_hem = pointed(t * 0.75, 0.55, 0.36)
    tab = panel(o, "tabard", [(0.0, 1.17, 0.7), (-0.6, 1.2, 0.8), (-1.2, 1.22, 0.88)], violet, (t * 0.69, t * 0.81), (0, 0.02, -0.68), heavy=1.0, amount=0.7, side=-1, hem=t_hem, edge=silver, sides=14, folds=0)
    decal(tab, tab, (0, -0.76, -1.0), (0, 0, -1), star(0.22, 0.28, 4, 1.3), silver, lift=0.04, rings=2)
    split_coat_rows = [(0.0, 1.14, 0.66), (-0.7, 1.28, 0.82), (-1.4, 1.38, 0.94)]
    for key, arc, at, side, hem, colour in (
        ("frontRight", (t * 0.82, t * 0.94), (0.62, 0.02, -0.6), -1, lambda th: -0.1, night),
        ("frontLeft", (t * 0.56, t * 0.68), (-0.62, 0.02, -0.6), -1, lambda th: 0.12, violet),
        ("hipRight", (t * -0.07, t * 0.1), (1.05, 0.02, 0), 0, pointed(0.1, 0.7, 0.34), violet),
        ("hipLeft", (t * 0.4, t * 0.57), (-1.05, 0.02, 0), 0, lambda th: -0.02, night),
    ):
        panel(o, key, split_coat_rows, colour, arc, at, heavy=1.2, amount=0.85, side=side, hem=hem, edge=silver, sides=12, folds=17)
    panel(o, "back", split_coat_rows, violet, (t * 0.1, t * 0.4), (0, 0.02, 0.62), heavy=1.2, side=1, hem=pointed(t * 0.25, 1.0, 0.3), edge=silver, sides=22)
    trousers(o, grey)
    boots(o, night, grey, silver, band=silver, point=0.3)
    return o


# ---------------------------------------------------------------- S: Dawnfire Sovereign

def dawnfire():
    o = Outfit("dawnfire")
    ivory, gold, crimson = (246, 232, 204), (224, 172, 60), (150, 42, 52)
    pale, sun, glow = (255, 226, 140), (255, 214, 100), (214, 160, 50)
    t = math.tau
    body_shell(o, ivory)
    robe = o.part("UpperTorso", "robe")
    put(robe, garment([(0.84, 1.08, 0.6, 0, 0), (0.0, 1.13, 0.65, 0, 0), (-0.84, 1.13, 0.64, 0, 0)], speckle(ivory, 0.025), power=4.5, folds=12, depth=0.018, flare_folds=False, sides=40))
    metal = o.metal("UpperTorso")
    for x in (-1, 1):
        put(metal, cord([V((x * 0.78, 0.86, -0.46)), V((x * 0.46, 0.34, -0.72)), V((x * 0.14, -0.82, -0.68))], 0.06, gold, sides=6, steps=18))
        put(metal, cord([V((x * 0.96, -0.3, -0.5)), V((x * 0.7, -0.62, -0.68)), V((x * 0.2, -0.78, -0.69))], 0.035, gold, sides=5, steps=12))
    decal(robe, metal, (0, 0.36, -0.8), (0, 0, -1), diamond_shape(0.42, 0.52), gold, lift=0.06, rings=3)
    decal(robe, o.glow("UpperTorso", glow), (0, 0.36, -0.86), (0, 0, -1), diamond_shape(0.24, 0.32), pale, lift=0.11, rings=2)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        decal(robe, metal, (math.cos(a) * 0.44, 0.36 + math.sin(a) * 0.5, -0.8), (0, 0, -1), leaf_shape(0.07, 0.19), gold, lift=0.05, turn=a - math.pi / 2, rings=2)
    for x in (-1, 1):
        put(o.part("UpperTorso", "lapel"), cord([V((x * 0.34, 1.08, -0.1)), V((x * 0.7, 0.66, -0.55)), V((x * 0.68, -0.2, -0.64)), V((x * 0.5, -0.78, -0.66))], 0.08, ivory, sides=6, steps=18))
    # the sun on the back
    decal(robe, metal, (0, 0.14, 0.8), (0, 0, 1), star(0.66, 0.5, 12), gold, lift=0.035, rings=4)
    decal(robe, o.glow("UpperTorso", glow), (0, 0.14, 0.86), (0, 0, 1), disc(0.24), sun, lift=0.085, rings=2)

    for side, x in (("Left", -1), ("Right", 1)):
        hard = o.metal(side + "UpperArm", "pauldron")
        for i, (y, w) in enumerate(((0.82, 0.62), (0.56, 0.72), (0.3, 0.74))):
            put(hard, garment([(y, w - 0.24, w - 0.14, x * (0.0 + i * 0.04), 0), (y - 0.18, w, w, x * (0.06 + i * 0.04), 0), (y - 0.28, w + 0.02, w + 0.02, x * (0.08 + i * 0.04), 0)],
                              gold if i != 1 else (244, 226, 180), power=3.0, thick=0.09, steps=4, hem=pointed(0.0 if x > 0 else math.pi, 1.0, 0.14)))
        for k, (deg, length) in enumerate(((78, 0.62), (52, 0.82), (26, 0.7), (2, 0.52))):
            a = math.radians(deg)
            base = (x * 0.5, 0.5, 0.0)
            way = (x * math.cos(a), math.sin(a), 0)
            verts, faces = petal(base, way, (0, 0, -1), length + 0.18, 0.3, 0.16, blunt=0.0)
            hard.add(verts, faces, pale if k % 2 == 1 else gold)
        put(o.glow(side + "UpperArm", glow), (*ellipsoid((x * 0.72, 0.56, -0.66), (0.1, 0.1, 0.06)), pale))
    sleeves(o, ivory, cuff=gold)
    forearms(o, ivory, (244, 226, 180), gold, plate=True)
    for side, x in (("Left", -1), ("Right", 1)):
        put(o.metal(side + "LowerArm"), box((x * 0.02, -0.38, 0), (1.3, 0.4, 1.28), gold, 0.14))

    sash(o, crimson, gold, gem=pale, gem_glow=glow)
    tab_hem = pointed(t * 0.75, 0.55, 0.4)
    tab = panel(o, "tabard", [(0.0, 1.19, 0.72), (-0.7, 1.23, 0.84), (-1.45, 1.26, 0.96)], crimson, (t * 0.69, t * 0.81), (0, 0.02, -0.7), heavy=1.15, amount=0.7, side=-1, hem=tab_hem, edge=gold, edge_height=0.13, sides=14, folds=0)
    decal(tab, tab, (0, -0.98, -1.1), (0, 0, -1), star(0.24, 0.3, 4, 1.35), pale, lift=0.045, rings=2)
    split_coat(o, [(0.0, 1.15, 0.67), (-0.75, 1.32, 0.86), (-1.55, 1.46, 1.02)], ivory, gold, edge_height=0.13,
               hem_back=pointed(t * 0.25, 1.2, 0.36), hem_front=pointed(t * 0.75, 0.8, -0.12), hem_side=lambda th: -0.14, heavy=1.35)
    # a second, shorter layer and the crimson fall down the back
    for x, mid in ((1, 0.0), (-1, math.pi)):
        panel(o, "over" + ("Right" if x > 0 else "Left"), [(0.02, 1.2, 0.72), (-0.45, 1.36, 0.88), (-0.8, 1.44, 0.96)], ivory, (mid - 0.5, mid + 0.5), (x * 1.12, 0.03, 0), side=0, hem=pointed(mid, 0.5, 0.4), edge=gold, edge_height=0.12, sides=12)
    fall = panel(o, "fall", [(0.02, 1.2, 0.74), (-0.6, 1.3, 0.96), (-1.2, 1.36, 1.12)], crimson, (t * 0.18, t * 0.32), (0, 0.04, 0.74), heavy=1.4, side=1, hem=pointed(t * 0.25, 0.5, 0.36), edge=gold, edge_height=0.13, sides=14, folds=0)
    decal(fall, fall, (0, -0.72, 1.2), (0, 0, 1), star(0.2, 0.3, 4, 1.35), pale, lift=0.045, rings=2)
    trousers(o, ivory)
    boots(o, ivory, gold, gold, band=gold, toe=gold, point=0.34)

    # the halo behind the head, in pieces
    halo = o.metal("UpperTorso", "halo")
    shine = o.glow("UpperTorso", glow, "haloLight")
    middle = V((0, 1.75, 0.62))
    for i in range(10):
        a = i / 10 * t + t / 20
        arc_points = [middle + V((math.cos(a + d) * 0.86, math.sin(a + d) * 0.86, 0)) for d in (-0.24, 0, 0.24)]
        put(halo, cord(arc_points, 0.07, gold, sides=6, steps=8))
        verts, faces = petal(middle + V((math.cos(a) * 0.9, math.sin(a) * 0.9, 0)), (math.cos(a), math.sin(a), 0), (0, 0, -1), 0.34, 0.2, 0.1)
        halo.add(verts, faces, pale)
        put(shine, cord([middle + V((math.cos(a + d) * 0.72, math.sin(a + d) * 0.72, 0)) for d in (-0.22, 0, 0.22)], 0.035, sun, sides=5, steps=8))
    return o


# ---------------------------------------------------------------- E: Patched Traveller

def rags():
    o = Outfit("rags")
    cream, cream_dark = (222, 203, 172), (190, 168, 138)
    taupe, taupe_dark = (142, 114, 94), (118, 92, 74)
    brown, leather, leather_dark = (108, 80, 62), (128, 88, 56), (88, 60, 42)
    rust, teal, sand = (178, 96, 72), (90, 118, 108), (200, 178, 142)
    rope_c, brass = (214, 180, 122), (206, 164, 82)
    front, back = math.tau * 0.75, math.tau * 0.25

    # shirt, then the poncho over it, lower at one corner than the other
    torso = o.part("UpperTorso", "shirt")
    put(torso, garment([(0.82, 1.0, 0.52, 0, 0), (0.0, 1.03, 0.55, 0, 0), (-0.82, 1.05, 0.56, 0, 0)], speckle(cream), power=5, folds=14, depth=0.012, flare_folds=False))

    poncho = o.part("UpperTorso", "poncho")

    def poncho_hem(theta):
        # a point over the wearer's right hip, ragged all round
        point = math.exp(-((math.atan2(math.sin(theta - math.tau * 0.70), math.cos(theta - math.tau * 0.70))) / 0.55) ** 2)
        return -point * 0.55 - abs(math.sin(theta * 7)) * 0.16 + 0.06

    put(poncho, garment([(1.02, 0.52, 0.42, 0, 0.02), (0.84, 1.12, 0.62, 0, 0.02), (0.45, 1.5, 0.72, 0, 0), (0.02, 1.56, 0.76, 0, 0)],
                        speckle(taupe), power=2.7, thick=0.08, folds=11, depth=0.05, hem=poncho_hem, sides=44, steps=9))
    patch(poncho, (0.95, 0.36, -0.4), (0.25, 0.25, -1), 0.5, 0.42, rust, turn=0.22)
    patch(poncho, (-0.95, 0.34, 0), (-1, 0.3, -0.35), 0.52, 0.46, teal, turn=-0.14)

    # the hind corner of the poncho hangs further and swings
    drape = o.part("UpperTorso", "drape", hinge=(0, 0.1, 0.72), heavy=1.0, amount=0.8, side=1)
    put(drape, garment([(0.16, 1.45, 0.76, 0, 0.02), (-0.4, 1.28, 0.8, 0, 0.05), (-0.86, 1.02, 0.82, 0, 0.08)], speckle(taupe_dark),
                       power=2.7, arc=(math.tau * 0.04, math.tau * 0.46), folds=13, depth=0.05,
                       hem=lambda th: -math.exp(-((th - math.tau * 0.19) / 0.4) ** 2) * 0.42 + math.sin(th * 11) * 0.04, sides=20, steps=7))
    patch(drape, (-0.42, -0.38, 0.8), (-0.15, 0, 1), 0.46, 0.5, rust, turn=-0.2)

    # the cowl round the neck and its knot
    cowl = o.part("UpperTorso", "cowl")
    put(cowl, garment([(1.2, 0.62, 0.5, 0, 0.04), (1.04, 0.76, 0.62, 0, 0.02), (0.86, 0.72, 0.6, 0, 0)], speckle(sand), power=2.4, thick=0.14, folds=9, depth=0.045, flare_folds=False, steps=6,
                      top=lambda th: math.sin(th) * 0.1, hem=lambda th: -math.exp(-((th - front) / 0.5) ** 2) * 0.22))
    put(cowl, (*ellipsoid((0, 0.74, -0.68), (0.14, 0.12, 0.1)), sand))
    for x in (-1, 1):
        put(cowl, (*petal((x * 0.05, 0.72, -0.7), (x * 0.5, -1, -0.12), (0, 0, -1), 0.42, 0.2, 0.09), cream_dark))

    # the strap from shoulder to hip, with its buckle
    strap = o.part("UpperTorso", "strap")
    path = [V((0.82, 0.9, -0.5)), V((0.5, 0.56, -0.74)), V((0.05, 0.1, -0.79)), V((-0.45, -0.38, -0.76)), V((-0.92, -0.8, -0.6))]
    for off in (-0.055, 0.055):
        put(strap, cord([p + V((off, off, 0)) for p in path], 0.075, leather_dark, sides=8))
    turn = Matrix.Rotation(math.radians(-44), 3, "Z")
    put(strap, box((0.08, 0.13, -0.89), (0.3, 0.3, 0.07), brass, 0.03, turn), box((0.08, 0.13, -0.925), (0.16, 0.16, 0.04), leather_dark, 0.01, turn),
        box((0.08, 0.13, -0.955), (0.04, 0.26, 0.03), brass, 0.008, turn))

    # hips: trousers' seat, rope belt, then tunic flaps that swing
    hips = o.part("LowerTorso", "seat")
    put(hips, garment([(0.24, 1.04, 0.55, 0, 0), (-0.24, 1.03, 0.56, 0, 0)], speckle(brown), power=5, steps=4))
    belt = o.part("LowerTorso", "belt")
    for y, twist in ((0.1, 26), (-0.04, 29)):
        ring = [V((*super_point(a, 1.14, 0.65, 4.0)[:1], y + math.sin(a * 2) * 0.02, super_point(a, 1.14, 0.65, 4.0)[1])) for a in [i / 24 * math.tau for i in range(25)]]
        put(belt, *rope(ring, 0.085, rope_c, turns=twist - 8, steps=84))
    put(belt, (*ellipsoid((0.36, 0.03, -0.72), (0.17, 0.16, 0.12)), shade(rope_c, 0.92)))

    ends = o.part("LowerTorso", "ropeEnds", hinge=(0.36, 0.0, -0.74), heavy=0.55, amount=1.2, side=-1)
    for x, length in ((0.27, 0.78), (0.47, 0.62)):
        put(ends, *rope([V((0.36, -0.02, -0.76)), V((x, -0.32, -0.82)), V((x + 0.02, -length, -0.82))], 0.06, rope_c, turns=6, steps=22))
        put(ends, (*ellipsoid((x + 0.02, -length, -0.82), (0.085, 0.07, 0.085)), leather))
        for k in range(5):
            a = k / 5 * math.tau
            put(ends, (*petal((x + 0.02, -length - 0.03, -0.82), (math.cos(a) * 0.3, -1, math.sin(a) * 0.3), (math.cos(a), 0, math.sin(a)), 0.2, 0.07, 0.04), rope_c))

    for key, arc, colour, hinge_z, side in (("flapFront", (math.tau * 0.57, math.tau * 0.93), cream, -0.6, -1), ("flapBack", (math.tau * 0.08, math.tau * 0.42), cream_dark, 0.6, 1)):
        flap = o.part("LowerTorso", key, hinge=(0, -0.05, hinge_z), heavy=0.85, amount=0.9, side=side)
        put(flap, garment([(-0.02, 1.08, 0.6, 0, 0), (-0.5, 1.14, 0.7, 0, 0), (-1.0, 1.18, 0.78, 0, 0)], speckle(colour), power=3.6, arc=arc, folds=17, depth=0.035,
                          hem=lambda th: math.sin(th * 13) * 0.07 - 0.04, sides=18, steps=6))
    patch(o.part("LowerTorso", "flapFront"), (0.45, -0.66, -0.7), (0, 0, -1), 0.4, 0.44, teal, turn=0.12)

    for key, arc, hx, side in (("skirtLeft", (math.tau * 0.36, math.tau * 0.64), -1.05, 0), ("skirtRight", (math.tau * -0.14, math.tau * 0.14), 1.05, 0)):
        skirt = o.part("LowerTorso", key, hinge=(hx, 0.0, 0), heavy=1.0, amount=0.7, side=side)
        put(skirt, garment([(0.0, 1.14, 0.66, 0, 0), (-0.55, 1.24, 0.78, 0, 0), (-1.18, 1.3, 0.86, 0, 0)], speckle(taupe_dark), power=3.4, arc=arc, folds=19, depth=0.04,
                           hem=lambda th: -abs(math.sin(th * 9)) * 0.18, sides=14, steps=6))
    patch(o.part("LowerTorso", "skirtRight"), (1.2, -0.72, 0), (1, 0, -0.2), 0.42, 0.44, rust, turn=-0.14)

    pouch = o.part("LowerTorso", "pouch", hinge=(-0.82, 0.05, -0.62), heavy=0.7, amount=0.7, side=-1)
    put(pouch, box((-0.82, -0.36, -0.84), (0.56, 0.54, 0.3), speckle(leather, 0.05), 0.11))
    put(pouch, box((-0.82, -0.2, -0.99), (0.6, 0.28, 0.08), shade(leather, 0.86), 0.035))
    put(pouch, (*ellipsoid((-0.82, -0.3, -1.04), (0.065, 0.065, 0.04)), brass))
    for x in (-1.0, -0.64):
        put(pouch, cord([V((x, 0.12, -0.7)), V((x, -0.02, -0.86)), V((x, -0.12, -0.96))], 0.04, leather_dark, steps=8))

    for side, x in (("Left", -1), ("Right", 1)):
        mantle = o.part(side + "UpperArm", "mantle")
        out_at = 0.0 if x > 0 else math.pi

        def mantle_hem(theta, out_at=out_at):
            point = math.exp(-(math.atan2(math.sin(theta - out_at), math.cos(theta - out_at)) / 0.7) ** 2)
            return -point * 0.34 - abs(math.sin(theta * 4.5)) * 0.13

        put(mantle, garment([(0.72, 0.36, 0.55, -x * 0.12, 0), (0.6, 0.66, 0.7, x * 0.02, 0), (0.24, 0.72, 0.74, x * 0.06, 0), (-0.04, 0.73, 0.73, x * 0.08, 0)],
                            speckle(taupe), power=3.0, thick=0.08, folds=7, depth=0.035, hem=mantle_hem, sides=28, steps=8))
        patch(mantle, (x * 0.6, 0.24, -0.25), (x * 0.55, 0.15, -1), 0.5, 0.46, rust if x < 0 else teal, turn=x * 0.18)
        patch(mantle, (x * 0.6, 0.2, 0.25), (x * 0.4, 0.1, 1), 0.44, 0.4, teal if x < 0 else rust, turn=-x * 0.22)

        arm = o.part(side + "UpperArm", "sleeve")
        put(arm, garment([(0.6, 0.55, 0.55, 0, 0), (0.0, 0.58, 0.58, 0, 0), (-0.55, 0.56, 0.56, 0, 0)], speckle(cream_dark), power=4, folds=9, depth=0.02, flare_folds=False))
        put(arm, garment([(-0.34, 0.6, 0.6, 0, 0), (-0.56, 0.62, 0.62, 0, 0)], speckle(cream), power=4, thick=0.09, steps=4))
        fore = o.part(side + "LowerArm", "wraps")
        for i in range(4):
            y = 0.5 - i * 0.14
            put(fore, garment([(y, 0.535 + i % 2 * 0.012, 0.535 + i % 2 * 0.012, 0, 0), (y - 0.16, 0.55, 0.55, 0, 0)], speckle(cream if i % 2 else cream_dark), power=4.5, steps=2,
                              top=lambda th, i=i: math.sin(th + i * 1.7) * 0.035, hem=lambda th, i=i: math.sin(th + i * 2.3) * 0.045))
        put(fore, garment([(-0.08, 0.57, 0.57, 0, 0), (-0.45, 0.55, 0.55, 0, 0)], speckle(leather_dark, 0.05), power=4, thick=0.09, steps=5))
        for y in (-0.15, -0.36):
            put(fore, garment([(y + 0.035, 0.595, 0.595, 0, 0), (y - 0.035, 0.595, 0.595, 0, 0)], leather, power=4, steps=2))
            put(fore, (*ellipsoid((x * 0.595, y, -0.2), (0.035, 0.05, 0.05)), brass))

        leg = o.part(side + "UpperLeg", "trousers")
        put(leg, garment([(0.62, 0.52, 0.55, 0, 0), (0.0, 0.55, 0.58, 0, 0), (-0.45, 0.53, 0.56, 0, 0), (-0.62, 0.57, 0.6, 0, 0)], speckle(brown), power=4, folds=11, depth=0.025, flare_folds=False, steps=12))
        if x > 0:
            patch(leg, (0.02, -0.22, -0.55), (0, 0, -1), 0.44, 0.4, teal, turn=-0.1)
        else:
            patch(leg, (-0.05, 0.02, -0.55), (0, 0, -1), 0.36, 0.34, sand, turn=0.16, stitch=leather_dark)

        boot = o.part(side + "LowerLeg", "boot")
        put(boot, garment([(0.58, 0.52, 0.55, 0, 0), (0.2, 0.55, 0.58, 0, 0)], speckle(brown), power=4, folds=11, depth=0.02, flare_folds=False, steps=5))
        put(boot, garment([(0.3, 0.63, 0.66, 0, 0), (0.08, 0.59, 0.62, 0, 0)], speckle(leather), power=3.6, thick=0.11, steps=4, hem=lambda th: math.sin(th * 2 + 1) * 0.04))
        put(boot, garment([(0.12, 0.56, 0.58, 0, 0), (-0.45, 0.54, 0.56, 0, 0), (-0.64, 0.57, 0.62, 0, -0.03), (-0.84, 0.58, 0.72, 0, -0.13)], speckle(leather_dark, 0.08), power=3.6, folds=13, depth=0.012, flare_folds=False, steps=14))
        put(boot, box((0, -0.87, -0.13), (1.12, 0.12, 1.44), (46, 32, 26), 0.05))
        put(boot, box((0, -0.7, -0.76), (0.86, 0.26, 0.14), shade(leather_dark, 1.12), 0.07))
        for i, y in enumerate((-0.16, -0.31, -0.45)):
            put(boot, garment([(y + 0.07, 0.6, 0.62, 0, 0), (y - 0.07, 0.6, 0.62, 0, 0)], speckle(sand if i != 1 else cream_dark), power=4, thick=0.06, steps=2,
                              top=lambda th, i=i: math.sin(th + i) * 0.05, hem=lambda th, i=i: math.sin(th + i) * 0.05))
    return o


OUTFITS = {"rags": rags, "willow": willow, "tidewater": tidewater, "emberguard": emberguard, "starfall": starfall, "dawnfire": dawnfire}


# ---------------------------------------------------------------- files

def export(outfit, folder):
    order = [k for k, (_, g, _) in outfit.parts.items() if g.faces]
    every = [c for k in order for c in painted(outfit.parts[k][1])[1]]
    swatches, indices = palette(every)
    cursor, total = 0, 0
    meshes, table = {}, []
    for key in order:
        segment, geo, swing = outfit.parts[key]
        normals, _ = painted(geo)
        colors = indices[cursor:cursor + len(geo.faces)]
        cursor += len(geo.faces)
        low, high = bounds(geo.verts)
        centre = (low + high) / 2
        points, norms, uvs, faces, seen = [], [], [], [], {}
        for fi, face in enumerate(geo.faces):
            swatch = colors[fi]
            out = []
            for vi in face:
                k2 = (vi, swatch)
                if k2 not in seen:
                    seen[k2] = len(points)
                    p, n = geo.verts[vi] - centre, normals[vi]
                    points.append((-p.x, p.y, -p.z))  # the importer turns a model half way round
                    norms.append((-n.x, n.y, -n.z))
                    uvs.append(((swatch % 16 + 0.5) / 16, (swatch // 16 + 0.5) / 16))
                out.append(seen[k2])
            faces.append(tuple(out))
        if len(faces) >= 20000:
            raise ValueError("%s %s has %d triangles" % (outfit.name, key, len(faces)))
        total += len(faces)
        meshes[key] = (points, norms, uvs, faces)
        entry = {"key": key, "segment": segment, "size": list(high - low), "offset": list(centre)}
        kind = outfit.kind.get(key)
        if kind == "metal":
            entry["material"] = "Metal"
        elif kind:
            entry["color"] = list(kind)
        if swing:
            entry["swing"] = swing
        table.append(entry)
    write_glb(meshes, png(swatches), os.path.join(folder, outfit.name + ".glb"))
    print("  " + ", ".join("%s %d" % (k, len(m[3])) for k, m in meshes.items()))
    print("%s: %d meshes, %d triangles, %d colours" % (outfit.name, len(meshes), total, len(swatches)))
    return {"meshes": table}


# ---------------------------------------------------------------- preview

def draw(name, geo, colors, offset, kind=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([v + V(offset) for v in geo.verts], [], geo.faces)
    attr = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    data = []
    for poly in mesh.polygons:
        c = linear(colors[poly.index])
        for _ in range(poly.loop_total):
            data.extend((*c, 1.0))
    attr.data.foreach_set("color", data)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.set_sharp_from_angle(angle=math.radians(38))
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = nodes["Principled BSDF"]
    source = nodes.new("ShaderNodeVertexColor")
    source.layer_name = "Col"
    material.node_tree.links.new(source.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.85
    shader.inputs["Specular IOR Level"].default_value = 0.2
    if kind == "metal":
        shader.inputs["Roughness"].default_value = 0.4
        shader.inputs["Metallic"].default_value = 0.55
    elif kind:
        material.node_tree.links.new(source.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 1.2
    mesh.materials.append(material)
    bpy.context.collection.objects.link(bpy.data.objects.new(name, mesh))


def show(outfit):
    for key, (segment, geo, _) in outfit.parts.items():
        if geo.faces:
            kind = outfit.kind.get(key)
            colors = geo.colors if isinstance(kind, tuple) else painted(geo)[1]
            draw(key, geo, colors, SEGMENTS[segment][1], kind)
    # the figure underneath, as on the reference sheet
    grey = (188, 182, 184)
    for name, (size, at) in SEGMENTS.items():
        body = Geo()
        put(body, box((0, 0, 0), [s * 0.9 for s in size], grey, 0.08))
        draw("body" + name, body, painted(body)[1], at)
    for x in (-1.5, 1.5):
        hand = Geo()
        put(hand, box((0, 0, 0), (0.82, 0.34, 0.82), grey, 0.12))
        draw("hand", hand, painted(hand)[1], (x, 2.36, 0))
    head = Geo()
    put(head, garment([(0.55, 0.42, 0.42, 0, 0), (0.45, 0.6, 0.6, 0, 0), (-0.45, 0.6, 0.6, 0, 0), (-0.55, 0.42, 0.42, 0, 0)], grey, power=2.0, thick=0.4, steps=12))
    put(head, box((0, 0.5, 0), (0.6, 0.08, 0.6), grey, 0.03))
    draw("head", head, painted(head)[1], (0, 5.35, 0))


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    folder = args[0]
    preview = args[args.index("--render") + 1] if "--render" in args else None
    only = args[args.index("--only") + 1].split(",") if "--only" in args else list(OUTFITS)
    os.makedirs(folder, exist_ok=True)
    if preview:
        os.makedirs(preview, exist_ok=True)
    manifest_path = os.path.join(folder, "outfits.json")
    manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
    for name in only:
        clear()
        random.seed(11)
        outfit = OUTFITS[name]()
        manifest[name] = export(outfit, folder)
        if preview:
            clear()
            show(outfit)
            stage(preview, name + "_front", (0, 2.85, 0), 19.0, -12, (640, 760))
            clear()
            show(outfit)
            stage(preview, name + "_back", (0, 2.85, 0), 19.0, 168, (640, 760))
    json.dump(manifest, open(manifest_path, "w"), indent=1)


main()
