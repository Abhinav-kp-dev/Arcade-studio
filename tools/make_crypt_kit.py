"""The crypt's building pieces, sculpted and baked. Each is one .glb; origin at the middle of
its base (the banner: at its rail), front towards -Y (the game's -Z).

    Blender --background --python tools/make_crypt_kit.py -- <output folder> [--only wall,pillar]
        [--render <folder>]
"""
import math
import random
import sys
import traceback
from functools import partial
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import crypt_lib as L  # noqa: E402

STONE, PALE, DARK = (122, 112, 140), (156, 144, 168), (80, 72, 100)
FLOOR = (86, 76, 104)
GOLD, IRON, WOOD = (214, 164, 66), (58, 52, 68), (96, 66, 50)
PURPLE, CLOTH_DARK = (92, 52, 134), (62, 34, 96)
AMBER, VIOLET = (255, 164, 56), (136, 80, 224)


def mats():
    return {
        "stone": L.source_material("stone", STONE, cracks=0.7, crack_scale=0.8),
        "pale": L.source_material("pale", PALE, cracks=0.6, crack_scale=0.9),
        "dark": L.source_material("dark", DARK, cracks=0.8, crack_scale=0.7, moss=(94, 120, 60), moss_from=0.6),
        "floor": L.source_material("floor", FLOOR, rough=0.75, cracks=1.0, crack_scale=0.55, vary=0.3),
        "gold": L.source_material("gold", GOLD, rough=0.38, metal=1.0, vary=0.3, cracks=0.0, bump=0.2, edge=1.6, grain=9.0),
        "iron": L.source_material("iron", IRON, rough=0.52, metal=0.85, vary=0.35, cracks=0.0, bump=0.3, edge=2.2, grain=11.0),
        "cloth": L.source_material("cloth", PURPLE, rough=0.96, vary=0.14, cracks=0.0, bump=0.4, edge=1.05, grain=26.0, weave=1.5),
        "hem": L.source_material("hem", CLOTH_DARK, rough=0.96, vary=0.14, cracks=0.0, bump=0.4, edge=1.05, grain=26.0, weave=1.5),
    }


def block(name, centre, size, seed, jitter=0.06, chips=1):
    """A dressed stone block: a box with uneven corners, some knocked off."""
    rng = random.Random(seed)
    pts = []
    lost = set(rng.sample(range(8), chips)) if chips else set()
    i = 0
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                p = Vector((x * size[0] / 2, y * size[1] / 2, z * size[2] / 2))
                p += Vector((rng.uniform(-jitter, jitter), rng.uniform(-jitter, jitter), rng.uniform(-jitter, jitter)))
                if i in lost:  # a broken corner: three points stepped in along its edges
                    bite = rng.uniform(0.22, 0.5)
                    for axis in range(3):
                        q = p.copy()
                        q[axis] -= math.copysign(min(bite, size[axis] * 0.3), (x, y, z)[axis])
                        pts.append(q + Vector(centre))
                else:
                    pts.append(p + Vector(centre))
                i += 1
    return L.hull(name, pts)


def stone(a, mesh, name, centre, size, material, seed, chamfer=0.09, chips=1, voxel=0.07, **kw):
    o = block(name, centre, size, seed, chips=chips)
    L.bevel(o, chamfer)
    return a.add(mesh, o, material, chips=0.045, grain=0.03, voxel=voxel, **kw)


def turned(o, centre, angle, axis="Y"):
    o.data.transform(Matrix.Translation(Vector(centre)) @ Matrix.Rotation(angle, 4, axis) @ Matrix.Translation(-Vector(centre)))
    return o


def bell_shape(a, mesh, centre, size, material, depth=0.16, seed=0, name="bell"):
    """The bell mark in relief, facing -Y, `size` tall."""
    cx, cy, cz = centre
    profile = [(-0.40, -0.22), (-0.30, -0.16), (-0.27, 0.10), (-0.21, 0.26), (-0.09, 0.34), (0.09, 0.34), (0.21, 0.26), (0.27, 0.10), (0.30, -0.16), (0.40, -0.22), (0.38, -0.29), (-0.38, -0.29)]
    pts = []
    for x, z in profile:
        pts.append((cx + x * size, cy - depth / 2, cz + z * size))
        pts.append((cx + x * size * 1.04, cy + depth / 2, cz + z * size * 1.04))
    bm = bmesh.new()
    front = [bm.verts.new(p) for p in pts[0::2]]
    back = [bm.verts.new(p) for p in pts[1::2]]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(len(front)):
        j = (i + 1) % len(front)
        bm.faces.new((front[j], front[i], back[i], back[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    body = L.obj_from_bm(name, bm)
    L.bevel(body, min(0.05, size * 0.02))
    a.add(mesh, body, material, chips=0.0, grain=0.008, voxel=max(0.025, size * 0.012))
    for dz, w, key in ((0.43, 0.15, "top"), (-0.39, 0.19, "clapper")):
        ball = L.ellipsoid(f"{name}_{key}", (cx, cy, cz + dz * size), (w * size, depth * 1.2, w * size), subdiv=2)
        a.add(mesh, ball, material, chips=0.0, grain=0.006, voxel=max(0.025, size * 0.012), smooth=True)


def rod(name, start, end, radius, sides=10):
    start, end = Vector(start), Vector(end)
    along = end - start
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius, radius2=radius, depth=along.length)
    bm.transform(Matrix.Translation((start + end) / 2) @ along.to_track_quat("Z", "Y").to_matrix().to_4x4())
    return L.obj_from_bm(name, bm)


def link_of_chain(name, centre, radius, thick, turn):
    bm = bmesh.new()
    segs, sides = 14, 6
    rings = []
    for i in range(segs):
        a = math.tau * i / segs
        ring = []
        for j in range(sides):
            b = math.tau * j / sides
            r = radius * 0.62 + thick * math.cos(b)
            ring.append(bm.verts.new((r * math.cos(a), thick * math.sin(b), (radius + thick * math.cos(b)) * math.sin(a))))
        rings.append(ring)
    for i in range(segs):
        for j in range(sides):
            bm.faces.new((rings[i][j], rings[(i + 1) % segs][j], rings[(i + 1) % segs][(j + 1) % sides], rings[i][(j + 1) % sides]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Translation(Vector(centre)) @ Matrix.Rotation(turn, 4, "Z"))
    return L.obj_from_bm(name, bm)


# ---------------------------------------------------------------- the pieces

def wall(open_window=True):
    """14 wide, 31 high: courses of blocks, a plinth, a string course and, maybe, a barred window."""
    a, m, rng = L.Asset("wall" if open_window else "wallplain", 1024), mats(), random.Random(3 if open_window else 4)
    WIDE, HIGH = 14.0, 31.0
    lay = partial(stone, unseen=(0, 1, 0))
    for i in range(4):  # plinth
        x = -WIDE / 2 + (i + 0.5) * WIDE / 4
        lay(a, "stone", f"plinth{i}", (x, -0.35, 0.8), (WIDE / 4 - 0.08, 2.0, 1.6), m["pale"], 100 + i, chamfer=0.14)
    y, row, z = 0, 0, 1.6
    while z < HIGH - 0.4:
        tall = min(2.25, HIGH - 0.9 - z) if z < HIGH - 0.9 else HIGH - z
        if tall < 0.5:
            break
        x = -WIDE / 2
        first = 3.6 if row % 2 == 0 else 2.0
        while x < WIDE / 2 - 0.4:
            w = first if x == -WIDE / 2 else rng.uniform(3.0, 4.6)
            w = min(w, WIDE / 2 - x)
            if WIDE / 2 - (x + w) < 1.2:
                w = WIDE / 2 - x
            cx, cz = x + w / 2, z + tall / 2
            window = open_window and abs(cx) < 2.6 + w / 2 and 9.0 < cz < 22.5
            if not window:
                proud = rng.uniform(-0.12, 0.16)
                lay(a, "stone", f"b{row}_{int(x * 10)}", (cx, 0.5 - proud, cz), (w - 0.1, 1.1, tall - 0.1), m["stone" if rng.random() < 0.7 else "dark"], rng.randrange(10 ** 6), chips=1 if rng.random() < 0.55 else 0)
            else:  # trim the courses back to the window's sides
                for side in (-1, 1):
                    edge = cx + side * w / 2
                    if side * edge > 2.6:
                        inner = side * 2.6
                        width = abs(edge - inner)
                        lay(a, "stone", f"j{row}_{side}_{int(x * 10)}", ((edge + inner) / 2, 0.45, cz), (width - 0.08, 1.15, tall - 0.1), m["stone"], rng.randrange(10 ** 6), chips=0)
            x += w
        z += tall
        row += 1
    for i in range(3):  # string course
        lay(a, "stone", f"string{i}", (-WIDE / 2 + (i + 0.5) * WIDE / 3, -0.3, 25.2), (WIDE / 3 - 0.08, 1.7, 0.9), m["pale"], 200 + i, chamfer=0.18)
    if not open_window:
        return a
    # window: jambs, sill, a pointed head of voussoirs and a deep dark recess
    for side in (-1, 1):
        for k in range(4):
            lay(a, "stone", f"jamb{side}{k}", (side * 2.25, -0.1, 10.6 + k * 2.3), (0.8, 1.6, 2.2), m["pale"], 300 + k + side, chamfer=0.14)
    lay(a, "stone", "sill", (0, -0.45, 9.15), (6.0, 2.1, 0.8), m["pale"], 320, chamfer=0.18)
    for i in range(7):
        ang = math.pi * (i + 0.5) / 7
        c = (math.cos(ang) * 2.25, -0.1, 19.2 + math.sin(ang) * 2.25)
        o = block(f"vous{i}", c, (0.95, 1.6, 1.0), 330 + i, chips=0)
        turned(o, c, -(ang - math.pi / 2), "Y")
        L.bevel(o, 0.1)
        a.add("stone", o, m["pale"], chips=0.03, grain=0.02, voxel=0.06)
    lay(a, "stone", "recess", (0, 1.3, 15.4), (4.4, 0.4, 12.6), m["dark"], 340, chips=0)
    glass = block("glass", (0, 0.75, 15.0), (3.6, 0.12, 11.0), 341, jitter=0, chips=0)
    a.light("window_glow", glass, (112, 66, 196))
    for x in (-0.9, 0.9):
        a.add("iron", rod(f"bar{x}", (x, 0.3, 9.6), (x, 0.3, 21.0), 0.13), m["iron"], chips=0.0, grain=0.02, voxel=0.04)
    for zz in (12.5, 17.5):
        a.add("iron", rod(f"cross{zz}", (-1.85, 0.3, zz), (1.85, 0.3, zz), 0.11), m["iron"], chips=0.0, grain=0.02, voxel=0.04)
    return a


def pillar():
    """About 5 square and 32 high: stepped base, block shaft, gold collar and diamond."""
    a, m, rng = L.Asset("pillar", 1024), mats(), random.Random(5)
    stone(a, "stone", "base", (0, 0, 0.65), (5.0, 5.0, 1.3), m["dark"], 1, chamfer=0.2)
    stone(a, "stone", "base2", (0, 0, 1.7), (4.2, 4.2, 0.8), m["pale"], 2, chamfer=0.2)
    z, k = 2.1, 0
    while z < 27.0:
        tall = min(3.6, 27.2 - z)
        stone(a, "stone", f"shaft{k}", (rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), z + tall / 2), (3.2, 3.2, tall - 0.09), m["stone"], 10 + k, chamfer=0.2, chips=1)
        z += tall
        k += 1
    stone(a, "stone", "neck", (0, 0, 27.8), (3.8, 3.8, 1.1), m["pale"], 30, chamfer=0.22)
    stone(a, "stone", "capital", (0, 0, 29.3), (4.6, 4.6, 1.8), m["stone"], 31, chamfer=0.45, chips=0)
    stone(a, "stone", "abacus", (0, 0, 30.8), (5.2, 5.2, 1.1), m["pale"], 32, chamfer=0.18)
    for zz in (26.3, 3.2):
        for i, (dx, dy, sx, sy) in enumerate(((0, -1.66, 3.55, 0.2), (0, 1.66, 3.55, 0.2), (-1.66, 0, 0.2, 3.15), (1.66, 0, 0.2, 3.15))):
            stone(a, "gold", f"band{zz}{i}", (dx, dy, zz), (sx, sy, 0.6), m["gold"], 60 + i, chamfer=0.06, chips=0, voxel=0.04)
    c = (0, -1.66, 17.0)
    plate = block("plate", c, (1.7, 0.24, 1.7), 70, jitter=0, chips=0)
    turned(plate, c, math.pi / 4)
    L.bevel(plate, 0.09)
    a.add("gold", plate, m["gold"], chips=0.0, grain=0.01, voxel=0.035)
    inner = block("inner", (0, -1.79, 17.0), (1.2, 0.12, 1.2), 71, jitter=0, chips=0)
    turned(inner, (0, -1.79, 17.0), math.pi / 4)
    a.add("stone", inner, m["dark"], chips=0.0, grain=0.015, voxel=0.035)
    bell_shape(a, "gold", (0, -1.9, 17.0), 1.15, m["gold"], depth=0.16)
    return a


def arch():
    """A doorway 14 across: jambs of blocks, a ring of voussoirs and a bell on the keystone."""
    a, m = L.Asset("arch", 1024), mats()
    span, rise = 14.0, 14.0
    r = span / 2
    for side in (-1, 1):
        stone(a, "stone", f"foot{side}", (side * (r + 0.3), 0, 0.8), (4.0, 4.2, 1.6), m["dark"], 5 + side, chamfer=0.22)
        z, k = 1.6, 0
        while z < rise - 0.8:
            tall = min(3.1, rise - 0.8 - z)
            stone(a, "stone", f"jamb{side}_{k}", (side * (r + 0.3), 0, z + tall / 2), (3.0, 3.4, tall - 0.1), m["stone"], 40 + k * 2 + side, chamfer=0.18)
            z += tall
            k += 1
        stone(a, "gold", f"cap{side}", (side * (r + 0.3), 0, rise - 0.4), (3.8, 4.0, 0.8), m["gold"], 80 + side, chamfer=0.14, chips=0, voxel=0.05)
    n = 11
    for i in range(n):
        ang = math.pi * (i + 0.5) / n
        x, z = math.cos(ang) * (r + 0.3), rise + math.sin(ang) * r * 0.62 + 0.15
        lean = math.atan2(-math.cos(ang) * 0.62, math.sin(ang))
        key = i == n // 2
        c = (x, -0.15 if key else 0, z + (0.35 if key else 0))
        o = block(f"v{i}", c, (math.pi * r * 0.8 / n + 0.45, 3.6 if key else 3.2, 3.2 if key else 2.4), 90 + i, chips=0 if key else 1)
        turned(o, c, -lean, "Y")
        L.bevel(o, 0.2)
        a.add("stone", o, m["pale" if key else "stone"], chips=0.04, grain=0.03, voxel=0.07)
    bell_shape(a, "gold", (0, -2.15, rise + r * 0.62 + 0.55), 2.6, m["gold"], depth=0.3)
    return a


def floortile():
    """14 by 14 of worn flagstones with a gold inlay line; top at z = 0."""
    a, m, rng = L.Asset("floortile", 1024), mats(), random.Random(9)
    cells = 3
    lay = partial(stone, unseen=(0, 0, -1))
    w = 14.0 / cells
    for i in range(cells):
        for j in range(cells):
            x, y = -7 + (i + 0.5) * w, -7 + (j + 0.5) * w
            if rng.random() < 0.3:  # a slab broken in two
                cut = rng.uniform(-0.5, 0.5)
                for side, width in ((-1, w / 2 + cut), (1, w / 2 - cut)):
                    cx = x - w / 2 + width / 2 if side < 0 else x + w / 2 - width / 2
                    lay(a, "stone", f"f{i}{j}{side}", (cx, y, -0.3 + rng.uniform(-0.04, 0.04)), (width - 0.16, w - 0.14, 0.6), m["floor"], rng.randrange(10 ** 6), chamfer=0.1)
            else:
                lay(a, "stone", f"f{i}{j}", (x, y, -0.3 + rng.uniform(-0.05, 0.03)), (w - 0.14, w - 0.14, 0.6), m["floor"], rng.randrange(10 ** 6), chamfer=0.1)
    for y in (-5.6, 5.6):
        for i in range(3):
            lay(a, "gold", f"inlay{y}{i}", (-14 / 3 + i * 14 / 3, y, -0.01), (14 / 3 - 0.06, 0.34, 0.12), m["gold"], i, chamfer=0.03, chips=0, voxel=0.035)
    return a


def banner(colour=None, dark=None, name="banner"):
    """6 wide, 15 long, hung from a rod at z = 0: folded cloth, stitched gold border, bell."""
    a, m = L.Asset(name, 1024), mats()
    if colour:
        m["cloth"] = L.source_material("cloth_alt", colour, rough=0.96, vary=0.14, cracks=0.0, bump=0.4, edge=1.05, grain=26.0, weave=1.5)
    W, H = 6.0, 15.0

    def fold(x, z):
        return math.sin(x * 2.3 + 0.6) * 0.2 * min(1.0, -z / 4) + math.sin(x * 1.1 - z * 0.35) * 0.08

    def bottom(x):
        return -H + abs(x) / (W / 2) * 2.4

    def cloth(name, x0, x1, top, low, thick, lift):
        bm = bmesh.new()
        nx, nz = max(2, round((x1 - x0) * 3)), 20
        front, back = [], []
        for j in range(nz + 1):
            fr, bk = [], []
            for i in range(nx + 1):
                x = x0 + (x1 - x0) * i / nx
                z = top + (low(x) - top) * j / nz
                y = fold(x, z) - lift
                fr.append(bm.verts.new((x, y - thick / 2, z)))
                bk.append(bm.verts.new((x, y + thick / 2, z)))
            front.append(fr)
            back.append(bk)
        for j in range(nz):
            for i in range(nx):
                bm.faces.new((front[j][i], front[j + 1][i], front[j + 1][i + 1], front[j][i + 1]))
                bm.faces.new((back[j][i], back[j][i + 1], back[j + 1][i + 1], back[j + 1][i]))
        for i in range(nx):
            for j, flip in ((0, False), (nz, True)):
                quad = (front[j][i], front[j][i + 1], back[j][i + 1], back[j][i])
                bm.faces.new(quad[::-1] if flip else quad)
        for j in range(nz):
            for i, flip in ((0, True), (nx, False)):
                quad = (front[j][i], front[j + 1][i], back[j + 1][i], back[j][i])
                bm.faces.new(quad[::-1] if flip else quad)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return L.obj_from_bm(name, bm)

    a.add("cloth", cloth("cloth", -W / 2, W / 2, -0.15, bottom, 0.1, 0), m["cloth"], chips=0.0, grain=0.012, voxel=0.045, smooth=True)
    for side in (-1, 1):
        x0, x1 = sorted((side * (W / 2 - 0.34), side * (W / 2 + 0.02)))
        a.add("gold", cloth(f"edge{side}", x0, x1, -0.3, bottom, 0.1, 0.07), m["gold"], chips=0.0, grain=0.01, voxel=0.035, smooth=True)
        for k in range(26):  # stitches inside the border
            z = -0.8 - k * 0.47
            x = side * (W / 2 - 0.55)
            if z > bottom(x) + 0.4:
                a.add("gold", rod(f"stitch{side}{k}", (x, fold(x, z) - 0.09, z), (x, fold(x, z - 0.2) - 0.09, z - 0.22), 0.035, 3), m["gold"], chips=0.0, grain=0.0, voxel=0.02)
    for side in (-1, 1):  # the gold hem along the pointed foot
        pts = [(side * W / 2 * t, fold(side * W / 2 * t, bottom(side * W / 2 * t)) - 0.08, bottom(side * W / 2 * t) + 0.1) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        for k in range(4):
            a.add("gold", rod(f"hem{side}{k}", pts[k], pts[k + 1], 0.13, 8), m["gold"], chips=0.0, grain=0.008, voxel=0.035)
    bell_shape(a, "gold", (0, -0.34, -6.2), 3.4, m["gold"], depth=0.18)
    a.add("iron", rod("rail", (-W / 2 - 0.7, 0, 0), (W / 2 + 0.7, 0, 0), 0.2), m["iron"], chips=0.0, grain=0.015, voxel=0.04)
    for side in (-1, 1):
        a.add("gold", L.ellipsoid(f"knob{side}", (side * (W / 2 + 0.85), 0, 0), (0.62, 0.62, 0.62)), m["gold"], chips=0.0, grain=0.008, voxel=0.035, smooth=True)
        for k in range(2):
            x = side * (W / 2 - 0.6)
            a.add("iron", link_of_chain(f"loop{side}{k}", (x - side * k * 1.6, 0, -0.02), 0.34, 0.07, math.pi / 2), m["iron"], chips=0.0, grain=0.005, voxel=0.025, smooth=True)
    return a


def lantern():
    """A square iron lantern, about 3 tall, base at z = 0."""
    a, m = L.Asset("lantern", 512), mats()
    stone(a, "iron", "floor", (0, 0, 0.18), (1.75, 1.75, 0.3), m["iron"], 1, chamfer=0.08, chips=0, voxel=0.035)
    stone(a, "iron", "foot", (0, 0, -0.12), (0.8, 0.8, 0.34), m["iron"], 2, chamfer=0.1, chips=0, voxel=0.03)
    for x in (-0.68, 0.68):
        for y in (-0.68, 0.68):
            a.add("iron", rod(f"post{x}{y}", (x, y, 0.3), (x, y, 2.1), 0.11, 6), m["iron"], chips=0.0, grain=0.012, voxel=0.028)
    for side in (-1, 1):
        for axis in (0, 1):
            p = lambda u, z: (u, side * 0.7, z) if axis == 0 else (side * 0.7, u, z)
            for k, (s, e) in enumerate((((-0.68, 1.75), (0, 2.08)), ((0, 2.08), (0.68, 1.75)), ((0, 0.34), (0, 2.08)))):
                a.add("iron", rod(f"t{side}{axis}{k}", p(*s), p(*e), 0.05, 5), m["iron"], chips=0.0, grain=0.0, voxel=0.02)
    cap = L.hull("cap", [(x * 1.05, y * 1.05, 2.12) for x in (-1, 1) for y in (-1, 1)] + [(x * 0.95, y * 0.95, 2.32) for x in (-1, 1) for y in (-1, 1)] + [(x * 0.36, y * 0.36, 2.95) for x in (-1, 1) for y in (-1, 1)])
    L.bevel(cap, 0.07)
    a.add("iron", cap, m["iron"], chips=0.0, grain=0.02, voxel=0.035)
    a.add("gold", L.ellipsoid("finial", (0, 0, 3.1), (0.36, 0.36, 0.36)), m["gold"], chips=0.0, grain=0.006, voxel=0.025, smooth=True)
    a.add("gold", link_of_chain("eye", (0, 0, 3.42), 0.26, 0.06, 0), m["gold"], chips=0.0, grain=0.0, voxel=0.02, smooth=True)
    glass = block("glass", (0, 0, 1.2), (1.1, 1.1, 1.62), 5, jitter=0, chips=0)
    L.bevel(glass, 0.18, 2)
    a.light("glass_glow", glass, AMBER)
    return a


def brazier():
    """A stone block with an iron fire bowl; base at z = 0."""
    a, m = L.Asset("brazier", 512), mats()
    stone(a, "stone", "foot", (0, 0, 0.3), (3.6, 3.6, 0.6), m["dark"], 1, chamfer=0.16)
    stone(a, "stone", "block", (0, 0, 1.5), (2.9, 2.9, 1.9), m["stone"], 2, chamfer=0.22)
    stone(a, "stone", "top", (0, 0, 2.68), (3.6, 3.6, 0.55), m["pale"], 3, chamfer=0.14)
    a.add("iron", L.lathe("bowl", (0, 0, 2.95), [(0.6, 0.0), (0.95, 0.2), (1.35, 0.75), (1.5, 0.85), (1.3, 0.9), (1.15, 0.75)], 20), m["iron"], chips=0.0, grain=0.02, voxel=0.045)
    a.add("gold", L.torus("lip", (0, 0, 3.82), 1.44, 0.11, 32, 8), m["gold"], chips=0.0, grain=0.008, voxel=0.035, smooth=True)
    bell_shape(a, "gold", (0, -1.52, 1.55), 1.05, m["gold"], depth=0.14)
    for i in range(4):
        ang = math.tau * i / 4 + math.pi / 4
        a.add("iron", L.rod(f"claw{i}", (math.cos(ang) * 0.7, math.sin(ang) * 0.7, 2.9), (math.cos(ang) * 1.55, math.sin(ang) * 1.55, 3.75), 0.12, 6, tip=0.07), m["iron"], chips=0.0, grain=0.01, voxel=0.03)
    for i, (dx, dy, w, h) in enumerate(((0, 0, 0.9, 1.9), (-0.55, 0.2, 0.55, 1.2), (0.55, -0.1, 0.5, 1.35), (0.05, -0.55, 0.45, 0.95), (-0.1, 0.55, 0.45, 1.1))):
        flame = L.lathe(f"flame{i}", (dx, dy, 3.5), [(w * 0.32, 0.0), (w * 0.5, h * 0.22), (w * 0.34, h * 0.55), (w * 0.12, h * 0.82), (0.02, h)], 9)
        a.light("fire_glow" if i else "heart_glow", flame, (255, 190, 60) if i == 0 else (255, 104, 24))
    return a


def crystals():
    """A stone plinth with a cluster of violet crystals; base at z = 0."""
    a, m = L.Asset("crystals", 512), mats()
    stone(a, "stone", "foot", (0, 0, 0.3), (4.0, 4.0, 0.6), m["dark"], 1, chamfer=0.16)
    stone(a, "stone", "block", (0, 0, 1.35), (3.3, 3.3, 1.6), m["stone"], 2, chamfer=0.22)
    stone(a, "stone", "top", (0, 0, 2.4), (4.0, 4.0, 0.55), m["pale"], 3, chamfer=0.14)
    bell_shape(a, "gold", (0, -1.72, 1.35), 0.9, m["gold"], depth=0.13)
    spots = (((0, 0, 2.6), (0.05, 0, 1), 0.95, 3.3), ((-0.85, 0.2, 2.6), (-0.55, 0.1, 1), 0.66, 2.2), ((0.9, -0.1, 2.6), (0.6, -0.1, 1), 0.62, 1.95), ((0.1, -0.85, 2.6), (0.05, -0.65, 1), 0.48, 1.45), ((-0.35, 0.8, 2.6), (-0.2, 0.6, 1), 0.5, 1.6), ((0.75, 0.7, 2.6), (0.45, 0.45, 1), 0.36, 1.05))
    for i, (at, lean, w, h) in enumerate(spots):
        one, two = L.facets(L.crystal(f"c{i}", at, lean, w, h, seed=i), f"c{i}b")
        a.light("dark_crystal", one, (92, 44, 178))
        a.light("light_crystal", two, (134, 76, 224))
    for i in range(5):
        ang = i * 1.3
        o = L.rock(f"grit{i}", (math.cos(ang) * 1.35, math.sin(ang) * 1.35, 2.75), (0.7, 0.6, 0.45), i, points=18)
        L.bevel(o, 0.04)
        a.add("stone", o, m["dark"], chips=0.05, grain=0.03, voxel=0.04)
    return a


def hangbell():
    """A bronze bell with gold rims and a yoke; origin at its mouth, 3 across."""
    a, m = L.Asset("hangbell", 512), mats()
    bronze = L.source_material("bronze", (160, 112, 66), rough=0.33, metal=0.95, vary=0.3, cracks=0.2, edge=1.7, grain=8.0, bump=0.25)
    a.add("bronze", L.bell_solid("body", (0, 0, 0), 3.0), bronze, chips=0.015, grain=0.012, voxel=0.045, smooth=True)
    for z, r, t in ((0.12, 1.5, 0.11), (0.55, 1.2, 0.07), (1.75, 0.93, 0.07)):
        a.add("gold", L.torus(f"rim{z}", (0, 0, z), r, t, 40, 8), m["gold"], chips=0.0, grain=0.006, voxel=0.028, smooth=True)
    bell_shape(a, "gold", (0, -1.04, 1.15), 0.8, m["gold"], depth=0.14)
    a.add("iron", L.torus("loop", (0, 0, 2.66), 0.34, 0.12, 20, 8, axis="Y"), m["iron"], chips=0.0, grain=0.006, voxel=0.028, smooth=True)
    stone(a, "iron", "yoke", (0, 0, 2.36), (1.2, 0.5, 0.26), m["iron"], 3, chamfer=0.08, chips=0, voxel=0.03)
    a.add("iron", L.rod("tongue", (0, 0, 1.0), (0, 0, 0.0), 0.08, 6), m["iron"], chips=0.0, grain=0.0, voxel=0.025)
    a.light("clapper_glow", L.ellipsoid("clapper", (0, 0, -0.08), (0.66, 0.66, 0.66), subdiv=2), AMBER)
    return a


def chandelier():
    """An iron double ring with a great bell and three lantern bells; origin at the foot of the
    great bell, its chains meeting 14 up. Ring radius 5.5."""
    a, m = L.Asset("chandelier", 1024), mats()
    bronze = L.source_material("bronze", (160, 112, 66), rough=0.33, metal=0.95, vary=0.3, cracks=0.2, edge=1.7, grain=8.0, bump=0.25)
    R = 5.5
    for z, r, t in ((4.4, R, 0.24), (5.1, R * 0.96, 0.14), (4.4, R * 0.72, 0.1)):
        a.add("iron", L.torus(f"ring{z}{r:.1f}", (0, 0, z), r, t, 64, 8), m["iron"], chips=0.0, grain=0.015, voxel=0.05, smooth=True)
    for i in range(12):
        ang = math.tau * i / 12
        x, y = math.cos(ang) * R, math.sin(ang) * R
        stone(a, "gold", f"boss{i}", (x, y, 4.4), (0.62, 0.62, 0.72), m["gold"], i, chamfer=0.14, chips=0, voxel=0.04)
        a.add("iron", L.rod(f"stay{i}", (x * 0.99, y * 0.99, 4.4), (x * 0.96, y * 0.96, 5.1), 0.09, 6), m["iron"], chips=0.0, grain=0.0, voxel=0.035)
    for i in range(3):
        ang = math.tau * i / 3 - math.pi / 2
        x, y = math.cos(ang) * R, math.sin(ang) * R
        for k in range(12):
            u = (k + 0.5) / 12
            a.add("iron", L.torus(f"chain{i}_{k}", (x * (1 - u), y * (1 - u), 5.2 + 8.8 * u), 0.33, 0.09, 12, 6, axis="Y" if k % 2 else "X", squash=1.0), m["iron"], chips=0.0, grain=0.0, voxel=0.04, smooth=True)
        a.add("bronze", L.bell_solid(f"small{i}", (x, y, 1.7), 1.9), bronze, chips=0.01, grain=0.01, voxel=0.04, smooth=True)
        a.add("gold", L.torus(f"small_rim{i}", (x, y, 1.8), 0.95, 0.08, 28, 6), m["gold"], chips=0.0, grain=0.0, voxel=0.028, smooth=True)
        a.add("iron", L.rod(f"drop{i}", (x, y, 3.2), (x, y, 4.3), 0.08, 6), m["iron"], chips=0.0, grain=0.0, voxel=0.025)
        a.light("lamp_glow", L.ellipsoid(f"lamp{i}", (x, y, 1.62), (0.44, 0.44, 0.44), subdiv=2), AMBER)
    a.add("iron", L.rod("stem", (0, 0, 5.3), (0, 0, 14.0), 0.17, 8), m["iron"], chips=0.0, grain=0.01, voxel=0.04)
    a.add("bronze", L.bell_solid("great", (0, 0, 0), 4.6), bronze, chips=0.015, grain=0.012, voxel=0.055, smooth=True)
    for z, r, t in ((0.18, 2.3, 0.17), (0.85, 1.83, 0.1), (2.68, 1.43, 0.1)):
        a.add("gold", L.torus(f"great_rim{z}", (0, 0, z), r, t, 48, 8), m["gold"], chips=0.0, grain=0.006, voxel=0.04, smooth=True)
    bell_shape(a, "gold", (0, -1.6, 1.75), 1.2, m["gold"], depth=0.18)
    a.light("lamp_glow", L.ellipsoid("great_lamp", (0, 0, -0.1), (1.0, 1.0, 1.0), subdiv=2), AMBER)
    return a


def gate():
    """Iron bars with a bell medallion, 14 wide and 16 high; origin at the middle of the sill."""
    a, m = L.Asset("gate", 1024), mats()
    W, H = 14.0, 16.0
    x = -W / 2 + 0.6
    k = 0
    while x < W / 2 - 0.4:
        a.add("iron", L.rod(f"bar{k}", (x, 0, 0), (x, 0, H - 0.3), 0.26, 8), m["iron"], chips=0.0, grain=0.02, voxel=0.055)
        a.add("gold", L.lathe(f"tip{k}", (x, 0, H - 0.35), [(0.3, 0.0), (0.42, 0.22), (0.2, 0.5), (0.02, 1.05)], 8), m["gold"], chips=0.0, grain=0.008, voxel=0.035)
        x += 1.8
        k += 1
    for z in (1.6, H - 3.0):
        stone(a, "gold", f"rail{z}", (0, 0, z), (W, 0.75, 0.55), m["gold"], int(z), chamfer=0.12, chips=0, voxel=0.055)
        for i in range(8):
            a.add("iron", L.ellipsoid(f"rivet{z}{i}", (-W / 2 + 1.0 + i * 1.72, -0.42, z), (0.3, 0.24, 0.3), subdiv=2), m["iron"], chips=0.0, grain=0.0, voxel=0.03, smooth=True)
    for side, turn in ((-1, 0.0), (1, math.pi)):
        disc = L.lathe(f"disc{side}", (0, 0, 0), [(2.1, -0.14), (2.25, 0.0), (2.1, 0.14)], 40)
        disc.data.transform(Matrix.Translation((0, side * 0.45, H * 0.52)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        a.add("iron", disc, m["iron"], chips=0.0, grain=0.015, voxel=0.045)
        a.add("gold", L.torus(f"disc_rim{side}", (0, side * 0.62, H * 0.52), 2.0, 0.17, 48, 8, axis="Y"), m["gold"], chips=0.0, grain=0.008, voxel=0.035, smooth=True)
        bell_shape(a, "gold", (0, side * 0.66, H * 0.52), 2.6, m["gold"], depth=0.2, name=f"mark{side}")
    return a


def statue():
    """A stone guard resting on a great sword; base at z = 0, about 10.5 high."""
    a, m = L.Asset("statue", 1024), mats()

    def slab(name, at, size, material, taper=1.0, bevel=0.18, seed=0):
        o = L.plate(name, at, size, taper=taper, bevel_width=bevel)
        a.add("stone", o, material, chips=0.04, grain=0.03, voxel=0.07)

    stone(a, "stone", "foot", (0, 0, 0.8), (5.0, 5.0, 1.6), m["dark"], 1, chamfer=0.2)
    stone(a, "stone", "cap", (0, 0, 1.9), (4.2, 4.2, 0.7), m["pale"], 2, chamfer=0.18)
    for s in (-1, 1):
        slab(f"boot{s}", (s * 0.85, -0.2, 2.65), (1.35, 1.9, 0.8), m["stone"], 0.85)
        slab(f"leg{s}", (s * 0.82, 0, 4.0), (1.2, 1.4, 2.1), m["stone"], 1.12)
        slab(f"shoulder{s}", (s * 2.1, 0, 7.95), (1.7, 2.3, 1.35), m["pale"], 0.7, 0.34)
        slab(f"arm{s}", (s * 1.9, -0.25, 6.55), (0.95, 1.2, 2.0), m["stone"], 1.05)
        slab(f"hand{s}", (s * 0.55, -1.35, 6.2), (0.85, 0.85, 0.75), m["pale"], 1.0, 0.22)
    slab("hips", (0, 0, 5.2), (3.1, 1.9, 0.8), m["pale"])
    slab("chest", (0, 0, 6.9), (3.0, 2.1, 2.7), m["stone"], 1.18, 0.4)
    slab("gorget", (0, -0.1, 8.55), (2.2, 1.7, 0.6), m["pale"], 0.8)
    slab("helm", (0, 0, 9.55), (1.75, 1.75, 1.55), m["stone"], 0.86, 0.3)
    slab("crest", (0, 0, 10.45), (1.95, 0.55, 0.4), m["pale"], 0.8)
    slab("visor", (0, -0.9, 9.55), (1.35, 0.16, 0.26), m["dark"], 1.0, 0.04)
    slab("blade", (0, -1.45, 4.3), (0.62, 0.26, 3.9), m["pale"], 1.0, 0.1)
    slab("point", (0, -1.45, 2.55), (0.3, 0.2, 0.6), m["pale"], 1.9, 0.05)
    stone(a, "gold", "guard", (0, -1.45, 6.3), (2.3, 0.5, 0.42), m["gold"], 5, chamfer=0.14, chips=0, voxel=0.04)
    a.add("gold", L.ellipsoid("pommel", (0, -1.45, 7.0), (0.55, 0.55, 0.55)), m["gold"], chips=0.0, grain=0.008, voxel=0.035, smooth=True)
    bell_shape(a, "gold", (0, -1.16, 7.6), 1.1, m["gold"], depth=0.14)
    return a


def throne():
    """Four steps with a red runner and a high gold-framed seat; origin at the foot of the steps,
    front towards -Y."""
    a, m = L.Asset("throne", 1024), mats()
    red = L.source_material("red", (150, 34, 46), rough=0.96, cracks=0.0, vary=0.16, grain=20.0, weave=1.5, edge=1.1)
    for i in range(4):
        w, d = 20 - i * 2, 7 - i * 1.3
        for k in range(4):
            stone(a, "stone", f"step{i}_{k}", (-w / 2 + (k + 0.5) * w / 4, -1.2 + i * 0.65, 0.4 + i * 0.8), (w / 4 - 0.08, d, 0.82), m["stone" if i % 2 == 0 else "pale"], i * 10 + k, chamfer=0.12)
        stone(a, "cloth", f"runner{i}", (0, -1.2 + i * 0.65 - d / 2 + 0.66, 0.83 + i * 0.8), (5.0, 1.36, 0.12), red, i, chamfer=0.03, chips=0, voxel=0.04)
        for s in (-1, 1):
            stone(a, "gold", f"trim{i}{s}", (s * 2.6, -1.2 + i * 0.65 - d / 2 + 0.66, 0.85 + i * 0.8), (0.24, 1.36, 0.14), m["gold"], i, chamfer=0.03, chips=0, voxel=0.035)
    stone(a, "stone", "seat", (0, 1.6, 3.8), (5.0, 3.4, 1.2), m["dark"], 50, chamfer=0.22)
    stone(a, "cloth", "cushion", (0, 1.4, 4.55), (4.4, 2.8, 0.4), red, 51, chamfer=0.18, chips=0, voxel=0.05)
    stone(a, "cloth", "back", (0, 3.25, 7.7), (4.8, 0.5, 6.4), red, 52, chamfer=0.16, chips=0, voxel=0.06)
    stone(a, "stone", "backstone", (0, 3.75, 7.8), (5.8, 0.6, 7.4), m["dark"], 53, chamfer=0.2)
    for s in (-1, 1):
        stone(a, "gold", f"post{s}", (s * 2.85, 3.35, 7.9), (0.8, 0.9, 7.6), m["gold"], 60 + s, chamfer=0.22, chips=0, voxel=0.055)
        a.add("gold", L.ellipsoid(f"knob{s}", (s * 2.85, 3.35, 12.1), (1.1, 1.1, 1.1)), m["gold"], chips=0.0, grain=0.01, voxel=0.05, smooth=True)
        stone(a, "gold", f"arm{s}", (s * 2.75, 1.5, 5.3), (0.8, 3.2, 0.5), m["gold"], 70 + s, chamfer=0.18, chips=0, voxel=0.045)
        stone(a, "stone", f"armpost{s}", (s * 2.75, 0.4, 4.6), (0.7, 0.8, 1.2), m["pale"], 80 + s, chamfer=0.16)
    crest = block("crest", (0, 3.3, 12.0), (3.6, 0.7, 3.6), 90, jitter=0, chips=0)
    L.spin(crest, (0, 3.3, 12.0), math.pi / 4)
    L.bevel(crest, 0.2)
    a.add("gold", crest, m["gold"], chips=0.0, grain=0.012, voxel=0.05)
    bell_shape(a, "gold", (0, 2.75, 12.0), 2.6, m["gold"], depth=0.3)
    return a


def chest():
    """A violet chest bound in gold, 6 wide; base at z = 0, front -Y."""
    a, m = L.Asset("chest", 512), mats()
    violet = L.source_material("violet", (86, 50, 128), rough=0.7, cracks=0.5, crack_scale=2.2, vary=0.26)
    for k in range(4):
        stone(a, "wood", f"plank{k}", (0, 0, 0.45 + k * 0.72), (5.8, 3.9, 0.7), violet, k, chamfer=0.09, chips=0, voxel=0.045)
    lid = L.rod("lid", (-2.9, 0, 3.05), (2.9, 0, 3.05), 1.9, 20)
    cut = block("cut", (0, 0, 1.0), (7.0, 5.0, 4.1), 3, jitter=0, chips=0)
    L.carve(lid, cut)
    L.bevel(lid, 0.08)
    a.add("wood", lid, violet, chips=0.0, grain=0.02, voxel=0.045)
    for x in (-2.55, 2.55):
        stone(a, "gold", f"strap{x}", (x, 0, 1.55), (0.62, 4.12, 3.1), m["gold"], 5, chamfer=0.09, chips=0, voxel=0.045)
        hoop = L.torus(f"hoop{x}", (x, 0, 3.05), 1.93, 0.17, 40, 8, axis="X")
        L.carve(hoop, block(f"hcut{x}", (x, 0, 1.0), (2.0, 5.0, 4.1), 4, jitter=0, chips=0))
        a.add("gold", hoop, m["gold"], chips=0.0, grain=0.006, voxel=0.035)
        for z in (0.5, 1.55, 2.6):
            a.add("iron", L.ellipsoid(f"nail{x}{z}", (x, -2.1, z), (0.26, 0.2, 0.26), subdiv=2), m["iron"], chips=0.0, grain=0.0, voxel=0.025, smooth=True)
    stone(a, "gold", "lip", (0, 0, 3.02), (6.15, 4.15, 0.34), m["gold"], 6, chamfer=0.08, chips=0, voxel=0.045)
    stone(a, "gold", "lock", (0, -2.14, 2.55), (1.6, 0.34, 1.7), m["gold"], 7, chamfer=0.14, chips=0, voxel=0.035)
    a.light("key_glow", L.plate("key", (0, -2.34, 2.45), (0.4, 0.1, 0.7), bevel_width=0.08), AMBER)
    return a


def redbanner():
    """The banner again, in the throne room's crimson."""
    return banner((150, 34, 48), (108, 20, 36), "redbanner")


ASSETS = {"wall": wall, "wallplain": lambda: wall(False), "pillar": pillar, "arch": arch, "floortile": floortile, "banner": banner, "lantern": lantern, "redbanner": redbanner, "brazier": brazier, "crystals": crystals, "hangbell": hangbell, "chandelier": chandelier, "gate": gate, "statue": statue, "throne": throne, "chest": chest}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out = Path(args[0]).resolve()
    shots = Path(args[args.index("--render") + 1]).resolve() if "--render" in args else None
    names = args[args.index("--only") + 1].split(",") if "--only" in args else list(ASSETS)
    failed = []
    for name in names:
        try:
            L.reset()
            asset = ASSETS[name]()
            objects = asset.build(out)
            if shots:
                shots.mkdir(parents=True, exist_ok=True)
                L.render(shots / name, objects, [(18, 6)], size=(700, 1000), ground=not name.endswith("banner") and name != "chandelier")
    
            print(f"BAKED {name}", flush=True)
        except Exception:
            traceback.print_exc()
            failed.append(name)
    if failed:
        print("FAILED " + " ".join(failed), flush=True)

main()
