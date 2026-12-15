"""Sculpts the plaza fountain: a lavender-stone octagonal basin with arched panels and gold diamonds,
a fluted violet pedestal, and two lotus bowls (the upper one smaller) whose gold spout collars pour
into the bowl below. One baked PBR atlas; the three water surfaces and the orb are flat glow meshes.

    Blender --background --python tools/make_fountain.py -- tools/fountain [--render DIR]

Blender front (-Y) is the game's front (-Z): game (x, y, z) = Blender (-x, z, y). The origin is the
middle of the basin on the ground. The spout/orb/water positions the game needs are written into the
manifest under "points" (game space).
"""
import argparse
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crypt_lib as L  # noqa: E402

TAU = math.tau
WALL, LAV, DEEP, GOLD = (130, 120, 150), (190, 170, 215), (90, 80, 130), (205, 160, 80)
WATER, AQUA = (60, 200, 190), (150, 230, 225)

CORNER = 8.4  # octagon corner radius
APO = CORNER * math.cos(math.pi / 8)  # ... and its flat-to-centre distance
FACE0 = -math.pi / 2  # a flat face looks along -Y (the front)

# the lotus bowl's outer curve (radius, height) for the middle bowl; the top bowl is this, scaled
BOWL_PATH = [(1.2, 4.2), (2.0, 4.35), (2.9, 4.7), (3.6, 5.2), (4.12, 5.75), (4.3, 6.15), (4.42, 6.42)]
PETAL_WIDTH = [0.35, 0.75, 1.15, 1.4, 1.4, 0.85, 0.02]

MID = dict(base=4.2, rim_y=6.4, rim_r=4.4, water_y=5.85, water_r=3.9, spout_r=4.55, spout_y=5.95, land_r=6.2, land_y=1.85)
TOP = dict(base=7.6, rim_y=9.3, rim_r=2.4, water_y=8.85, water_r=2.0, spout_r=2.55, spout_y=8.95, land_r=3.4, land_y=5.9)
ORB = (0.0, 9.9, 0.0, 0.5)


def spout_angle(k):
    return math.radians(72 * k)


def game_xz(a, r):
    return (math.sin(a) * r, -math.cos(a) * r)


def azimuth(a):
    """Blender azimuth of the direction that the game sees at spout angle `a`."""
    return math.atan2(-math.cos(a), -math.sin(a))


def fluted(name, rings, flutes, per=4, shape=(0.0, 0.6, 1.0, 0.6), z0=0.0):
    """A column turned and fluted. `rings` are (radius, height, flute depth as a fraction of the radius)."""
    n = flutes * per
    bm = bmesh.new()
    table = []
    for radius, z, depth in rings:
        row = []
        for i in range(n):
            f = 1 - depth * shape[i % per]
            ang = TAU * i / n
            row.append(bm.verts.new((radius * f * math.cos(ang), radius * f * math.sin(ang), z)))
        table.append(row)
    for a, b in zip(table, table[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(table[0])))
    bm.faces.new(table[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return L.obj_from_bm(name, bm)


def petal(name, theta, path, widths, thick, lift=0.0, sides=6):
    """One lotus petal: an elliptical section swept up `path`, broad in the belly and pointed at the tip."""
    bm = bmesh.new()
    out = Vector((math.cos(theta), math.sin(theta), 0))
    around = Vector((-math.sin(theta), math.cos(theta), 0))
    up = Vector((0, 0, 1))
    rings = []
    last = len(path) - 1
    for i, (r, y) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, last)]
        dr, dy = b[0] - a[0], b[1] - a[1]
        length = math.hypot(dr, dy)
        nr, ny = dy / length, -dr / length  # the outward-and-down normal of the bowl wall
        th = thick * (0.3 if i == last else 1.0)
        shift = lift - th
        centre = out * (r + nr * shift) + up * (y + ny * shift)
        normal = out * nr + up * ny
        ring = []
        for j in range(sides):
            t = TAU * j / sides
            ring.append(bm.verts.new(centre + around * (widths[i] * math.cos(t)) + normal * (th * math.sin(t))))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((a[j], a[k], b[k], b[j]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return L.obj_from_bm(name, bm)


def bowl_path(cfg):
    h = cfg["rim_y"] - cfg["base"]
    return [(r / 4.42 * cfg["rim_r"], cfg["base"] + (y - 4.2) / 2.2 * h) for r, y in BOWL_PATH]


def face_point(k, u, v, d):
    """A point on basin face `k`: `u` along it, `v` up it, `d` out from the wall."""
    phi = FACE0 + math.pi / 4 * k
    n = Vector((math.cos(phi), math.sin(phi), 0))
    t = Vector((-math.sin(phi), math.cos(phi), 0))
    return n * (APO + d) + t * u + Vector((0, 0, v))


def disc(name, radius, y, segments, turn=0.0):
    o = L.lathe(name, (0, 0, y), [(radius, -0.05), (radius, 0.0)], segments)
    if turn:
        L.spin(o, (0, 0, 0), turn, "Z")
    return o


def gold_collar(k_angle, cfg, scale, length):
    """A short flared spout tube with a ring at its lip, pointing out from the bowl at spout angle `k_angle`."""
    ang = spout_angle(k_angle)
    d = Vector((-math.sin(ang), -math.cos(ang), 0))
    lip = Vector((d.x * cfg["spout_r"], d.y * cfg["spout_r"], cfg["spout_y"]))
    start = lip - d * length
    profile = [(0.22, 0.0), (0.25, 0.3), (0.31, 0.75), (0.36, 0.96), (0.36, 1.0), (0.22, 0.93)]
    tube = L.lathe(f"collar{k_angle}", (0, 0, 0), [(r * scale, z * length) for r, z in profile], 8)
    ring = L.torus(f"lip{k_angle}", (0, 0, length * 0.985), 0.36 * scale, 0.065 * scale, segments=10, sides=4)
    move = Matrix.Translation(start) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    for o in (tube, ring):
        o.data.transform(move)
        for p in o.data.polygons:
            p.use_smooth = True
    return [tube, ring]


def lotus(a, cfg, tag, petals, thick, wscale, core_inset, core_segments, mats, voxel):
    path = bowl_path(cfg)
    lav, deep = mats
    # the darker core under the petals, up to just below the water
    profile = [(r - core_inset, y) for r, y in path[:5]]
    a.add("stone", L.lathe(f"{tag}_core", (0, 0, 0), profile, core_segments), deep, chips=0.03, grain=0.02, voxel=voxel + 0.02, smooth=True)
    made = []
    for j in range(petals):
        # petal j sits at the spout angle when j is even, between spouts when j is odd
        ang = TAU * j / petals
        layer = j % 2
        made.append(petal(f"{tag}_petal{j}", azimuth(ang), path, [w * wscale for w in PETAL_WIDTH], thick, lift=0.07 * layer))
    joined = L.join(made, f"{tag}_petals")
    a.add("stone", joined, lav, chips=0.05, grain=0.03, voxel=voxel, smooth=True)


def make():
    a = L.Asset("fountain", 1024)
    wall = L.source_material("wall", WALL, rough=0.8, vary=0.2, cracks=0.3, crack_scale=1.3, bump=0.4)
    lav = L.source_material("lav", LAV, rough=0.62, vary=0.16, cracks=0.0, bump=0.35, edge=1.25, grain=11.0)
    deep = L.source_material("deep", DEEP, rough=0.7, vary=0.2, cracks=0.0, bump=0.4, edge=1.3, grain=12.0)
    gold = L.source_material("gold", GOLD, rough=0.32, metal=1.0, vary=0.24, cracks=0.0, bump=0.2, edge=1.5, grain=9.0)

    # ---- the basin: an octagon turned so that a flat faces the front, with a bevelled coping
    profile = [(8.1, 0.0), (8.4, 0.12), (8.4, 1.62), (8.62, 1.74), (8.62, 1.98), (8.4, 2.1), (7.62, 2.1), (7.4, 1.96), (7.28, 1.88), (7.28, 1.0), (0.4, 1.0)]
    basin = L.lathe("basin", (0, 0, 0), profile, 8)
    L.spin(basin, (0, 0, 0), math.pi / 8, "Z")
    a.add("stone", basin, wall, chips=0.05, grain=0.03, voxel=0.12)

    # raised arched panels on the eight faces
    panels, diamonds = [], []
    outline = [(-2.3, 0.3), (2.3, 0.3)] + [(-2.3 + 4.6 * i / 6, 1.22 + 0.28 * math.cos(math.pi * (-2.3 + 4.6 * i / 6) / 4.6)) for i in range(7)]
    for k in range(8):
        pts = [face_point(k, u, v, -0.05) for u, v in outline]
        pts += [face_point(k, u * 0.92, 0.85 + (v - 0.85) * 0.92, 0.13) for u, v in outline]
        panels.append(L.hull(f"panel{k}", pts))
        tips = [(0.28, 0.82, 0.1), (-0.28, 0.82, 0.1), (0.0, 1.2, 0.1), (0.0, 0.44, 0.1), (0.0, 0.82, 0.27)]
        diamonds.append(L.hull(f"diamond{k}", [face_point(k, u, v, d) for u, v, d in tips]))
    a.add("stone", L.join(panels, "panels"), lav, chips=0.04, grain=0.02, voxel=0.05)

    # corner pilasters, paler than the walls
    pilasters = []
    for k in range(8):
        phi = FACE0 + math.pi / 8 + math.pi / 4 * k
        c = Vector((math.cos(phi), math.sin(phi), 0))
        t = Vector((-math.sin(phi), math.cos(phi), 0))
        pts = []
        for z in (0.0, 1.72):
            pts += [c * 7.95 + t * s * 0.5 + Vector((0, 0, z)) for s in (-1, 1)]
            pts += [c * 8.58 + t * s * 0.3 + Vector((0, 0, z)) for s in (-1, 1)]
        pilasters.append(L.hull(f"pilaster{k}", pts))
    a.add("stone", L.join(pilasters, "pilasters"), lav, chips=0.04, grain=0.02, voxel=0.05)

    # ---- the pedestal rising out of the water, and the stem between the bowls
    ped = [(2.2, 1.0, 0), (2.2, 1.6, 0), (1.95, 1.9, 0), (1.72, 2.1, 0), (1.7, 2.25, 0.16), (1.6, 2.9, 0.18), (1.45, 3.5, 0.18), (1.3, 3.9, 0.14), (1.3, 4.0, 0), (1.62, 4.12, 0), (1.5, 4.3, 0), (1.1, 4.5, 0)]
    a.add("stone", fluted("pedestal", ped, 12), deep, chips=0.03, grain=0.02, voxel=0.07, smooth=True)
    stem = [(1.0, 5.5, 0), (0.86, 5.95, 0.08), (0.76, 6.5, 0.1), (0.78, 7.1, 0.1), (0.95, 7.35, 0), (0.55, 7.75, 0)]
    a.add("stone", fluted("stem", stem, 8), deep, chips=0.02, grain=0.015, voxel=0.05, smooth=True)

    # ---- the two lotus bowls
    lotus(a, MID, "mid", 10, 0.16, 1.0, 0.2, 24, (lav, deep), 0.07)
    lotus(a, TOP, "top", 10, 0.1, 0.6, 0.12, 20, (lav, deep), 0.05)

    # ---- gold: spout collars with lip rings, the diamonds, and two bands
    golds = list(diamonds)
    for k in range(5):
        golds += gold_collar(k, MID, 1.0, 0.55)
        golds += gold_collar(k, TOP, 0.7, 0.38)
    for name, z, r in (("band_ped", 4.06, 1.66), ("band_stem", 7.05, 0.84)):
        golds.append(L.torus(name, (0, 0, z), r, 0.065, segments=18, sides=4))
    for o in golds:
        if o.name.startswith(("band",)):
            for p in o.data.polygons:
                p.use_smooth = True
    a.add("gold", L.join(golds, "golds"), gold, chips=0.0, grain=0.006, voxel=0.035)

    # ---- the water (one flat glow mesh at three levels) and the orb
    pools = [disc("water_basin", 7.3, 1.75, 8, math.pi / 8), disc("water_mid", MID["water_r"], MID["water_y"], 24), disc("water_top", TOP["water_r"], TOP["water_y"], 20)]
    for pool in pools:
        a.light("water", pool, WATER)
        pool.data.materials.clear()
        pool.data.materials.append(pools[0].data.materials[0] if pool is not pools[0] else bpy.data.materials[f"{a.name}_water"])
    orb = L.ellipsoid("bubble", (0, 0, ORB[1]), (ORB[3] * 2,) * 3, 2)
    for p in orb.data.polygons:
        p.use_smooth = True
    a.light("bubble", orb, AQUA)
    return a


def points():
    def at(angle, r, y):
        x, z = game_xz(angle, r)
        return [round(x, 3), round(y, 3), round(z, 3)]

    def spouts(cfg):
        return [{"from": at(spout_angle(k), cfg["spout_r"], cfg["spout_y"]), "to": at(spout_angle(k), cfg["land_r"], cfg["land_y"])} for k in range(5)]

    return {
        "spoutsMid": spouts(MID),
        "spoutsTop": spouts(TOP),
        "orb": [round(v, 3) for v in ORB],
        "water": {"basin": 1.75, "mid": MID["water_y"], "top": TOP["water_y"]},
    }


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--render")
    args = p.parse_args(argv)
    L.reset()
    out = Path(args.out)
    objects = make().build(out)
    manifest = out / "fountain.json"
    data = json.loads(manifest.read_text())
    data["points"] = points()
    manifest.write_text(json.dumps(data, indent=1))
    if args.render:
        folder = Path(args.render)
        folder.mkdir(parents=True, exist_ok=True)
        L.render(folder / "fountain", objects, [(28, 24), (150, 42), (0, 8)], size=(1100, 900))
    print("BAKED fountain", flush=True)


main()
