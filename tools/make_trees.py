#!/usr/bin/env python3
"""Builds the forest trees as real geometry and writes one .glb file per tree.

A flared, tapering trunk, limbs that fork twice and thousands of separate leaves. Each file
holds three meshes (wood, leavesA, leavesB). Upload them as Model assets, then put the mesh
ids into src/shared/Config/Models.luau.

    python3 tools/make_trees.py <output folder>
"""
import json
import math
import os
import random
import struct
import sys

# trunk: height and base radius. limbs: how many and how long. leaves: per cluster.
KINDS = {
    "greatoak":  dict(seed=11, trunk=25, radius=1.9, lean=0.9, limbs=8, reach=12.5, start=0.42, leaves=112, leaf=1.75, cluster=3.3),
    "greatoak2": dict(seed=29, trunk=22, radius=2.2, lean=2.2, limbs=7, reach=13.5, start=0.38, leaves=115, leaf=1.85, cluster=3.4),
    "greatoak3": dict(seed=63, trunk=30, radius=1.6, lean=0.6, limbs=9, reach=9.5, start=0.5, leaves=100, leaf=1.7, cluster=3.0),
    "youngtree": dict(seed=47, trunk=22, radius=0.75, lean=0.7, limbs=7, reach=6.0, start=0.45, leaves=80, leaf=1.45, cluster=2.5),
}


def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, s): return (a[0] * s, a[1] * s, a[2] * s)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def length(a): return math.sqrt(dot(a, a))
def unit(a):
    n = length(a)
    return (a[0] / n, a[1] / n, a[2] / n) if n > 1e-9 else (0.0, 1.0, 0.0)


UP = (0.0, 1.0, 0.0)


class Mesh:
    def __init__(self):
        self.points, self.normals, self.faces = [], [], []

    def vertex(self, at, normal=None):
        self.points.append(at)
        self.normals.append(normal)
        return len(self.points) - 1

    def triangle(self, a, b, c):
        self.faces.append((a, b, c))

    def smooth(self):
        """Gives every vertex without a normal the average of its faces."""
        total = [(0.0, 0.0, 0.0)] * len(self.points)
        for a, b, c in self.faces:
            n = cross(sub(self.points[b], self.points[a]), sub(self.points[c], self.points[a]))
            for i in (a, b, c):
                total[i] = add(total[i], n)
        self.normals = [n if n else unit(total[i]) for i, n in enumerate(self.normals)]


def tube(mesh, points, radius, sides, flare=0.0, twist=0.0):
    """A tube through `points`, radius[i] thick at each; `flare` widens the foot into roots."""
    rings, side = [], None
    for i, point in enumerate(points):
        tangent = unit(sub(points[min(i + 1, len(points) - 1)], points[max(i - 1, 0)]))
        # Carry the frame along the branch so the tube never twists on itself.
        u = sub(side, mul(tangent, dot(side, tangent))) if side else None
        if not u or length(u) < 0.05:
            u = cross(tangent, (1.0, 0.0, 0.0) if abs(tangent[1]) > 0.9 else UP)
        side = unit(u)
        v = cross(tangent, side)
        ring = []
        for k in range(sides):
            a = k / sides * math.pi * 2
            r = radius[i]
            if flare:
                foot = math.exp(-max(point[1], 0) / (radius[0] * 1.1))
                r *= 1 + flare * foot * (0.35 + 0.65 * max(0, math.cos(a * 5 + twist)) ** 2)
            ring.append(mesh.vertex(add(point, mul(add(mul(side, math.cos(a)), mul(v, math.sin(a))), r))))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        for k in range(sides):
            n = (k + 1) % sides
            mesh.triangle(low[k], low[n], high[n])
            mesh.triangle(low[k], high[n], high[k])
    tip = mesh.vertex(points[-1])
    last = rings[-1]
    for k in range(sides):
        mesh.triangle(last[k], last[(k + 1) % sides], tip)


def jitter(rng, amount):
    return (rng.uniform(-amount, amount), rng.uniform(-amount, amount), rng.uniform(-amount, amount))


def path(rng, start, direction, reach, segments, lift, wander):
    """A wandering path that bends toward the light."""
    points, at, heading = [start], start, unit(direction)
    for _ in range(segments):
        heading = unit(add(add(heading, mul(UP, lift)), jitter(rng, wander)))
        at = add(at, mul(heading, reach / segments))
        points.append(at)
    return points


def taper(count, start, end):
    return [start + (end - start) * (i / (count - 1)) ** 0.85 for i in range(count)]


def along(points, t):
    f = t * (len(points) - 1)
    i = max(0, min(int(f), len(points) - 2))
    step = sub(points[i + 1], points[i])
    return add(points[i], mul(step, f - i)), unit(step)


def fork(parent, angle, roll):
    """A new direction leaving `parent` at `angle`, rolled `roll` around it."""
    u = unit(cross(parent, (1.0, 0.0, 0.0) if abs(parent[1]) > 0.9 else UP))
    v = cross(parent, u)
    side = add(mul(u, math.cos(roll)), mul(v, math.sin(roll)))
    return unit(add(mul(parent, math.cos(angle)), mul(side, math.sin(angle))))


def build(kind):
    rng = random.Random(kind["seed"])
    wood, leaves = Mesh(), [Mesh(), Mesh()]
    clusters = []

    angle = rng.uniform(0, math.pi * 2)
    bend = (math.cos(angle) * kind["lean"], 0.0, math.sin(angle) * kind["lean"])
    trunk = []
    for i in range(12):
        t = i / 11
        sway = math.sin(t * math.pi * 1.15) + t * 0.6
        trunk.append(add(add((0.0, t * kind["trunk"] - 0.7, 0.0), mul(bend, sway)), mul(jitter(rng, 0.18), t)))
    tube(wood, trunk, taper(len(trunk), kind["radius"], kind["radius"] * 0.3), 12, 1.25, rng.uniform(0, 6))

    for limb in range(kind["limbs"]):
        part = limb / kind["limbs"]
        t = kind["start"] + (1 - kind["start"]) * part ** 0.9
        base, _ = along(trunk, min(t, 0.97))
        turn = (limb + 1) * 2.399 + rng.uniform(-0.3, 0.3)  # golden angle, so none hide another
        upright = math.radians(72 - 48 * part)
        direction = (math.cos(turn) * math.sin(upright), math.cos(upright), math.sin(turn) * math.sin(upright))
        reach = kind["reach"] * (1 - 0.35 * part) * rng.uniform(0.85, 1.12)
        thick = min(kind["radius"] * (1 - t * 0.7) * 0.72, kind["radius"] * 0.55)
        points = path(rng, base, direction, reach, 7, 0.1, 0.17)
        tube(wood, points, taper(len(points), thick, thick * 0.28), 7)
        for branch, at in enumerate((0.4, 0.66, 0.9)):
            start, way = along(points, at)
            side = path(rng, start, fork(way, rng.uniform(0.6, 1), (branch + 1) * 2.4 + limb), reach * rng.uniform(0.38, 0.52), 5, 0.14, 0.2)
            slim = thick * (0.55 - at * 0.25)
            tube(wood, side, taper(len(side), max(slim, 0.09), 0.06), 5)
            for twig, where in enumerate((0.55, 0.85)):
                foot, going = along(side, where)
                shoot = path(rng, foot, fork(going, rng.uniform(0.5, 1), (twig + 1) * 3.1 + branch), reach * 0.2, 3, 0.1, 0.22)
                tube(wood, shoot, taper(len(shoot), max(slim * 0.45, 0.07), 0.04), 4)
                if twig == 0 and branch == 1:
                    clusters.append((shoot[-1], 0.85))
            clusters.append((side[-1], 1.0))
            if branch == 0:
                clusters.append((along(side, 0.5)[0], 0.7))
        clusters.append((points[-1], 1.1))
    clusters.append((add(trunk[-1], (0, 1, 0)), 1.2))

    # Leaf normals lean out from the heart of the crown, so it lights like one mass.
    heart = mul((sum(c[0][0] for c in clusters), sum(c[0][1] for c in clusters), sum(c[0][2] for c in clusters)), 1 / len(clusters))
    heart = sub(heart, (0, 3, 0))
    for index, (centre, size) in enumerate(clusters):
        into = leaves[index % 2]
        outward = unit(add(unit(sub(centre, heart)), mul(UP, 0.55)))
        reach = kind["cluster"] * size
        for _ in range(int(kind["leaves"] * size)):
            offset = jitter(rng, 1)
            while length(offset) > 1:
                offset = jitter(rng, 1)
            base = add(centre, (offset[0] * reach, offset[1] * reach * 0.72, offset[2] * reach))
            way = unit(sub(add(jitter(rng, 1), mul(outward, 0.35)), mul(UP, 0.25)))
            flat = cross(way, unit(add(UP, jitter(rng, 0.8))))
            flat = unit(flat) if length(flat) > 0.05 else (1.0, 0.0, 0.0)
            face = unit(cross(flat, way))
            long = kind["leaf"] * rng.uniform(0.75, 1.2)
            mid = add(base, mul(way, long * 0.45))
            fold = mul(face, long * 0.1)
            normal = unit(add(outward, jitter(rng, 0.35)))
            a = into.vertex(base, normal)
            b = into.vertex(add(add(mid, mul(flat, long * 0.28)), fold), normal)
            c = into.vertex(add(base, mul(way, long)), normal)
            d = into.vertex(add(sub(mid, mul(flat, long * 0.28)), fold), normal)
            into.triangle(a, b, c)
            into.triangle(a, c, d)

    meshes = {"wood": wood, "leavesA": leaves[0], "leavesB": leaves[1]}
    for mesh in meshes.values():
        mesh.smooth()
    return meshes


def write_glb(meshes, file):
    """Writes the meshes as a binary glTF, each centred on its own bounds."""
    blob = bytearray()
    views, accessors, parts, nodes = [], [], [], []

    def accessor(data, fmt, component, kind, count, target, bounds=None):
        while len(blob) % 4:
            blob.append(0)
        raw = struct.pack("<%d%s" % (len(data), fmt), *data)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        blob.extend(raw)
        entry = {"bufferView": len(views) - 1, "componentType": component, "count": count, "type": kind}
        if bounds:
            entry["min"], entry["max"] = bounds
        accessors.append(entry)
        return len(accessors) - 1

    for name, mesh in meshes.items():
        low = [min(p[i] for p in mesh.points) for i in range(3)]
        high = [max(p[i] for p in mesh.points) for i in range(3)]
        centre = [(low[i] + high[i]) / 2 for i in range(3)]
        points = [p[i] - centre[i] for p in mesh.points for i in range(3)]
        half = [(high[i] - low[i]) / 2 for i in range(3)]
        count = len(mesh.points)
        position = accessor(points, "f", 5126, "VEC3", count, 34962, ([-h for h in half], half))
        normal = accessor([c for n in mesh.normals for c in n], "f", 5126, "VEC3", count, 34962)
        uv = accessor([c for p in mesh.points for c in (math.atan2(p[2], p[0]) / math.pi, p[1] / 8)], "f", 5126, "VEC2", count, 34962)
        index = accessor([i for face in mesh.faces for i in face], "I", 5125, "SCALAR", len(mesh.faces) * 3, 34963)
        parts.append({"name": name, "primitives": [{"attributes": {"POSITION": position, "NORMAL": normal, "TEXCOORD_0": uv}, "indices": index}]})
        nodes.append({"name": name, "mesh": len(parts) - 1, "translation": centre})

    while len(blob) % 4:
        blob.append(0)
    header = json.dumps({
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes, "meshes": parts, "accessors": accessors, "bufferViews": views,
        "buffers": [{"byteLength": len(blob)}],
    }, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    with open(file, "wb") as out:
        out.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(header) + 8 + len(blob)))
        out.write(struct.pack("<II", len(header), 0x4E4F534A) + header)
        out.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


if __name__ == "__main__":
    folder = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(folder, exist_ok=True)
    for name, kind in KINDS.items():
        meshes = build(kind)
        write_glb(meshes, os.path.join(folder, name + ".glb"))
        print(name, {key: len(mesh.faces) for key, mesh in meshes.items()})
