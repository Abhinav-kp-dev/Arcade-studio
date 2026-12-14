"""Sculpts Wickrest's street lantern: a stone plinth, a lacquered post whose crook curls over, and a
ribbed paper lantern under a little flared roof. One baked PBR atlas; the paper is its own glow
mesh, so the game can light it and put it out.

    Blender --background --python tools/make_street_lantern.py -- tools/props [--render DIR] [--only-render]

In Blender the arm reaches towards -X, which is +X in the game. The origin is on the ground, under
the post.
"""
import argparse
import math
import sys
from pathlib import Path

import bmesh
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crypt_lib as L  # noqa: E402

TAU = math.tau
STONE, MOSS = (134, 126, 146), (104, 128, 66)
LACQUER, ROOF = (84, 46, 46), (66, 54, 98)
GOLD, IRON, RED = (222, 170, 76), (58, 52, 62), (176, 44, 54)
PAPER = (246, 158, 78)

TALL = 1.6  # how much longer the post is than the first lantern's
HANG = -1.5  # where the lantern hangs, out along the arm
MID = 5.45 + TALL  # the middle of the paper


def smooth_path(points, per=5):
    """A Catmull-Rom curve through `points`, given as (x, z) in the plane of the arm."""
    pts = [Vector((x, 0, z)) for x, z in points]
    pts = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(pts) - 2):
        a, b, c, d = pts[i - 1 : i + 3]
        for k in range(per):
            t = k / per
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(pts[-2])
    return out


def tube(name, path, start, end, sides=6):
    """A tapering tube along `path` (Vectors), capped at both ends."""
    bm = bmesh.new()
    rings, side = [], None
    for i, p in enumerate(path):
        ahead = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = ahead.orthogonal().normalized() if side is None else (side - ahead * side.dot(ahead)).normalized()
        other = ahead.cross(side)
        r = start + (end - start) * i / (len(path) - 1)
        rings.append([bm.verts.new(p + (side * math.cos(TAU * j / sides) + other * math.sin(TAU * j / sides)) * r) for j in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((a[j], a[k], b[k], b[j]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return L.obj_from_bm(name, bm)


def ring(name, z, radius, thick, x=0.0, segments=16, sides=4, axis="Z"):
    return L.torus(name, (x, 0, z), radius, thick, segments=segments, sides=sides, axis=axis)


def collar(a, name, z, radius, height, material):
    profile = [(radius * 0.84, 0), (radius, height * 0.2), (radius, height * 0.8), (radius * 0.84, height)]
    a.add("gold", L.lathe(name, (0, 0, z), profile, 8), material, chips=0.0, grain=0.006, voxel=0.022)


def make():
    a = L.Asset("streetlamp", 512)
    stone = L.source_material("stone", STONE, cracks=0.6, crack_scale=1.3, moss=MOSS, moss_from=0.55)
    wood = L.source_material("wood", LACQUER, rough=0.5, vary=0.3, cracks=0.0, bump=0.35, edge=1.7, grain=7.0)
    roof = L.source_material("roof", ROOF, rough=0.55, vary=0.24, cracks=0.0, bump=0.3, edge=1.7, grain=10.0)
    gold = L.source_material("gold", GOLD, rough=0.34, metal=1.0, vary=0.28, cracks=0.0, bump=0.2, edge=1.6, grain=9.0)
    iron = L.source_material("iron", IRON, rough=0.5, metal=0.85, vary=0.35, cracks=0.0, bump=0.3, edge=2.2, grain=11.0)
    red = L.source_material("red", RED, rough=0.92, vary=0.16, cracks=0.0, bump=0.4, edge=1.15, grain=24.0)

    # the plinth: two dressed stones, the upper one turned a little
    for name, centre, size, seed, turn in (("foot", (0, 0, 0.26), (1.55, 1.55, 0.52), 3, 0.0), ("step", (0, 0, 0.7), (1.08, 1.08, 0.42), 4, math.pi / 4)):
        o = L.block(name, centre, size, seed, jitter=0.035, chips=1)
        L.spin(o, centre, turn, "Z")
        L.bevel(o, 0.1)
        a.add("stone", o, stone, chips=0.03, grain=0.025, voxel=0.04)

    # the post: eight flats, tapering, on a turned stone collar and banded in gold
    a.add("stone", L.lathe("socket", (0, 0, 0.88), [(0.5, 0), (0.46, 0.14), (0.36, 0.26), (0.34, 0.36)], 8), stone, chips=0.0, grain=0.012, voxel=0.03)
    a.add("wood", L.rod("post", (0, 0, 1.15), (0, 0, 7.05 + TALL), 0.29, 8, tip=0.2), wood, chips=0.0, grain=0.01, voxel=0.025)
    collar(a, "band_low", 1.22, 0.36, 0.26, gold)
    collar(a, "band_mid", 3.72 + TALL / 2, 0.31, 0.18, gold)
    collar(a, "band_high", 6.55 + TALL, 0.29, 0.22, gold)
    wrap = [Vector((math.cos(TAU * i / 10) * (0.262 - i * 0.0002), math.sin(TAU * i / 10) * (0.262 - i * 0.0002), 3.92 + TALL / 2 + i * 0.016)) for i in range(41)]
    a.add("red", tube("wrap", wrap, 0.045, 0.045, 4), red, chips=0.0, grain=0.004, voxel=0.018)
    a.add("gold", L.lathe("finial", (0, 0, 7.0 + TALL), [(0.24, 0), (0.29, 0.09), (0.13, 0.2), (0.1, 0.3), (0.2, 0.46), (0.17, 0.62), (0.03, 0.84)], 10), gold, chips=0.0, grain=0.006, voxel=0.022)

    # the crook, curling over and back, and the iron scroll that braces it
    arm = smooth_path([(x, z + TALL) for x, z in [(0, 6.75), (-0.3, 7.6), (-0.9, 7.96), (-1.5, 7.84), (-1.98, 7.58), (-2.14, 7.26), (-1.98, 7.02), (-1.76, 7.06), (-1.76, 7.24)]], per=4)
    a.add("wood", tube("arm", arm, 0.17, 0.075, 6), wood, chips=0.0, grain=0.008, voxel=0.022)
    a.add("gold", L.ellipsoid("arm_tip", (-1.76, 0, 7.27 + TALL), (0.2, 0.2, 0.2), 2), gold, chips=0.0, grain=0.004, voxel=0.02)
    a.add("gold", ring("saddle", 7.84 + TALL, 0.12, 0.05, x=HANG, segments=12, sides=5, axis="X"), gold, chips=0.0, grain=0.0, voxel=0.018)
    brace = smooth_path([(x, z + TALL) for x, z in [(-0.2, 5.55), (-0.4, 6.1), (-0.46, 6.8), (-0.64, 7.45), (-0.98, 7.9)]], per=4)
    a.add("iron", tube("brace", brace, 0.07, 0.055, 5), iron, chips=0.0, grain=0.006, voxel=0.018)
    spiral = []
    for i in range(23):
        t = i / 22
        angle, radius = -0.4 + t * TAU * 1.5, 0.23 - 0.18 * t
        spiral.append(Vector((-0.31 - math.cos(angle) * radius, 0, 6.3 + TALL + math.sin(angle) * radius)))
    a.add("iron", tube("curl", spiral, 0.05, 0.035, 5), iron, chips=0.0, grain=0.004, voxel=0.016)
    for i, (z, axis) in enumerate(((7.66, "Y"), (7.47, "X"), (7.28, "Y"), (7.11, "X"))):
        a.add("iron", ring(f"link{i}", z + TALL, 0.11, 0.032, x=HANG, segments=12, sides=5, axis=axis), iron, chips=0.0, grain=0.0, voxel=0.015)

    # the paper: a swelling drum, the one part that glows
    half = [(0.36, -0.86), (0.6, -0.7), (0.75, -0.42), (0.8, 0.0), (0.75, 0.42), (0.6, 0.7), (0.36, 0.86)]
    paper = L.lathe("paper", (HANG, 0, MID), half, 16)
    for p in paper.data.polygons:
        p.use_smooth = True
    a.light("shade_glow", paper, PAPER)

    def bulge(z):
        for (r0, z0), (r1, z1) in zip(half, half[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return half[0][0]

    for i, z in enumerate((-0.66, -0.22, 0.22, 0.66)):  # bamboo ribs
        a.add("shade", ring(f"rib{i}", MID + z, bulge(z) + 0.004, 0.022, x=HANG), wood, chips=0.0, grain=0.0, voxel=0.015)
    for i, z in enumerate((-0.46, 0.46)):  # the two crimson bands
        profile = [(bulge(z - 0.09) + 0.02, z - 0.09), (bulge(z) + 0.03, z), (bulge(z + 0.09) + 0.02, z + 0.09)]
        a.add("shadered", L.lathe(f"sash{i}", (HANG, 0, MID), profile, 16), red, chips=0.0, grain=0.006, voxel=0.018)
    for i in range(4):  # brass straps down the corners
        turn = TAU * (i + 0.5) / 4
        path = [Vector((HANG + math.cos(turn) * (r + 0.035), math.sin(turn) * (r + 0.035), MID + z)) for r, z in half]
        a.add("shadegold", tube(f"strap{i}", path, 0.026, 0.026, 4), gold, chips=0.0, grain=0.0, voxel=0.014)

    for side, name in ((1, "cap"), (-1, "base")):
        profile = [(0.4, 0.8), (0.47, 0.9), (0.44, 1.02), (0.3, 1.08)]
        if side < 0:
            profile = [(r, -z) for r, z in reversed(profile)]
        a.add("shade", L.lathe(name, (HANG, 0, MID), profile, 12), wood, chips=0.0, grain=0.006, voxel=0.022)
        a.add("shadegold", ring(f"{name}_trim", MID + side * 0.9, 0.475, 0.035, x=HANG), gold, chips=0.0, grain=0.0, voxel=0.015)

    # a little flared roof over it, eaves turned up, a gold bead at each corner
    eaves = [(0.34, 1.03), (0.88, 1.05), (0.9, 1.12), (0.66, 1.15), (0.4, 1.27), (0.21, 1.4), (0.1, 1.46)]
    a.add("shade", L.lathe("roof", (HANG, 0, MID), eaves, 8), roof, chips=0.0, grain=0.012, voxel=0.022)
    a.add("shadegold", ring("eave_trim", MID + 1.09, 0.895, 0.028, x=HANG, segments=8, sides=4), gold, chips=0.0, grain=0.0, voxel=0.015)
    for i in range(8):
        turn = TAU * i / 8
        corner = (HANG + math.cos(turn) * 0.91, math.sin(turn) * 0.91, MID + 1.13)
        a.add("shadegold", L.ellipsoid(f"bead{i}", corner, (0.12, 0.12, 0.14), 1), gold, chips=0.0, grain=0.0, voxel=0.014)
    a.add("shadegold", ring("eye", MID + 1.55, 0.11, 0.032, x=HANG, segments=12, sides=5, axis="Y"), gold, chips=0.0, grain=0.0, voxel=0.015)

    # the tassel: a bead, a knot and a skirt of red cords
    a.add("shadegold", L.ellipsoid("drop", (HANG, 0, MID - 1.2), (0.26, 0.26, 0.26), 2), gold, chips=0.0, grain=0.004, voxel=0.018)
    a.add("shadered", L.lathe("knot", (HANG, 0, MID - 1.56), [(0.14, 0), (0.1, 0.09), (0.13, 0.2), (0.05, 0.27)], 8), red, chips=0.0, grain=0.004, voxel=0.018)
    for i in range(10):
        turn = TAU * i / 10
        top = (HANG + math.cos(turn) * 0.09, math.sin(turn) * 0.09, MID - 1.52)
        foot = (HANG + math.cos(turn) * 0.19, math.sin(turn) * 0.19, MID - 2.12 + (i % 3) * 0.05)
        a.add("shadered", L.rod(f"cord{i}", top, foot, 0.032, 4, tip=0.02), red, chips=0.0, grain=0.0, voxel=0.014)
    return a


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--render")
    args = p.parse_args(argv)
    L.reset()
    objects = make().build(Path(args.out))
    if args.render:
        folder = Path(args.render)
        folder.mkdir(parents=True, exist_ok=True)
        L.render(folder / "streetlamp", objects, [(0, 6), (-35, 14)], size=(900, 1100))
    print("BAKED streetlamp", flush=True)


main()
