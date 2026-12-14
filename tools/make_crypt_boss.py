"""Sculpts the Bellkeeper and writes bellkeeper.glb with baked PBR maps.

    Blender --background --python tools/make_crypt_boss.py -- <output folder> [--render <folder>]

Mesh names are the joints of Monsters.specs.bellkeeper (hips, torso, head, cape, arms, legs,
hammer), with _glow or _crystal for lit parts. Positions are rig space, feet at 0, front -Z.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import crypt_lib as L  # noqa: E402

GOLD = (224, 170, 68)
AMBER, BRIGHT = (255, 148, 24), (255, 208, 92)


def P(x, y, z):
    return (-x, z, y)


def S(x, y, z):
    return (x, z, y)


def build():
    a = L.Asset("bellkeeper", 1024)
    stone = L.source_material("bk_stone", (146, 138, 156), cracks=0.55, crack_scale=0.8, vary=0.16)
    pale = L.source_material("bk_pale", (182, 172, 184), cracks=0.45, crack_scale=0.9, vary=0.12)
    dark = L.source_material("bk_dark", (84, 76, 100), cracks=0.5, crack_scale=0.9)
    gold = L.source_material("bk_gold", GOLD, rough=0.34, metal=1.0, vary=0.26, cracks=0.0, edge=1.7, grain=7.0, bump=0.35)
    crimson = L.source_material("bk_crimson", (158, 34, 48), rough=0.95, cracks=0.0, vary=0.18, grain=22.0, weave=1.5, edge=1.1)
    crimson_dark = L.source_material("bk_crimson_dark", (108, 20, 36), rough=0.96, cracks=0.0, vary=0.18, grain=22.0, weave=1.5, edge=1.1)
    navy = L.source_material("bk_navy", (44, 48, 98), rough=0.95, cracks=0.0, vary=0.16, grain=22.0, weave=1.5, edge=1.1)
    wood = L.source_material("bk_wood", (108, 72, 48), rough=0.75, cracks=0.5, crack_scale=2.0, vary=0.3)
    black = L.source_material("bk_black", (26, 22, 34), rough=1.0, cracks=0.0, vary=0.05)
    seed = [1000]

    def stonework(mesh, name, at, size, material=stone, taper=1.0, lean=(0, 0, 0), bevel=0.2, chips=0.035, voxel=0.085, depth=None):
        seed[0] += 1
        o = L.plate(f"{mesh}_{name}", P(*at), S(*size), taper=taper, depth_taper=depth, lean=(lean[0], lean[2], lean[1]), bevel_width=bevel)
        return a.add(mesh, o, material, chips=chips, grain=0.035, voxel=voxel)

    def trim(mesh, name, at, size, taper=1.0, lean=(0, 0, 0), bevel=0.08, voxel=0.055, turn=0.0):
        o = L.plate(f"{mesh}_{name}", P(*at), S(*size), taper=taper, lean=(lean[0], lean[2], lean[1]), bevel_width=bevel)
        if turn:
            L.spin(o, P(*at), turn, "Y")
        return a.add(mesh, o, gold, chips=0.008, grain=0.012, voxel=voxel)

    def stud(mesh, name, at, size):
        a.add(mesh, L.ellipsoid(f"{mesh}_{name}", P(*at), S(size, size, size), subdiv=2), gold, chips=0.0, grain=0.006, voxel=0.045, smooth=True)

    def light(mesh, name, at, size, turn=0.0, colour=BRIGHT, suffix="_glow"):
        o = L.plate(f"{mesh}_{name}", P(*at), S(*size), bevel_width=0.06)
        if turn:
            L.spin(o, P(*at), turn, "Y")
        a.light(mesh + suffix, o, colour)

    def bell(mesh, name, at, size, material, depth=0.16, face=1):
        """The bell mark in relief on a front (face 1) or back (face -1) surface."""
        x, y, z = at
        profile = [(-0.40, -0.22), (-0.30, -0.16), (-0.27, 0.10), (-0.21, 0.26), (-0.09, 0.34), (0.09, 0.34), (0.21, 0.26), (0.27, 0.10), (0.30, -0.16), (0.40, -0.22), (0.38, -0.29), (-0.38, -0.29)]
        pts = []
        for px, py in profile:
            pts.append(P(x + px * size, y + py * size, z - face * depth / 2))
            pts.append(P(x + px * size, y + py * size, z + face * depth / 2))
        o = L.hull(f"{mesh}_{name}", pts)
        L.bevel(o, 0.04)
        a.add(mesh, o, material, chips=0.0, grain=0.008, voxel=max(0.04, size * 0.02))
        for dy, w, key in ((0.43, 0.16, "top"), (-0.4, 0.2, "clapper")):
            ball = L.ellipsoid(f"{mesh}_{name}_{key}", P(x, y + dy * size, z), S(w * size, w * size, depth * 1.3), subdiv=2)
            a.add(mesh, ball, material, chips=0.0, grain=0.006, voxel=max(0.04, size * 0.02), smooth=True)

    # ---------------- hips and belt
    stonework("hips", "pelvis", (0, 4.9, 0), (3.4, 1.4, 2.4), dark, taper=1.08)
    trim("hips", "belt", (0, 4.28, 0), (3.7, 0.42, 2.72), bevel=0.14)
    for s in (-1, 1):
        stonework("hips", f"tasset{s}", (s * 1.75, 4.25, -0.35), (1.15, 2.1, 1.7), stone, taper=0.72, lean=(0, 0, s * 0.16))
        trim("hips", f"tasset_edge{s}", (s * 1.95, 3.2, -0.38), (1.3, 0.24, 1.84), lean=(0, 0, s * 0.16))

    # ---------------- torso: a narrow waist under a great chest
    stonework("torso", "waist", (0, 6.1, 0), (3.2, 1.6, 2.35), dark, taper=1.1)
    trim("torso", "girdle", (0, 6.75, 0), (3.62, 0.62, 2.72), bevel=0.2)
    trim("torso", "buckle", (0, 6.75, -1.46), (1.05, 0.95, 0.3), bevel=0.18)
    stonework("torso", "ribs", (0, 7.65, 0), (4.3, 1.4, 2.9), stone, taper=1.16)
    stonework("torso", "chest", (0, 9.45, 0.1), (5.6, 2.8, 3.4), stone, taper=1.1, bevel=0.5)
    stonework("torso", "collar", (0, 11.15, 0.15), (5.2, 0.9, 3.0), pale, taper=0.82, bevel=0.3)
    for s in (-1, 1):
        stonework("torso", f"breast{s}", (s * 1.45, 9.55, -1.72), (2.7, 2.15, 0.65), pale, taper=1.06, lean=(0, s * -0.16, 0), bevel=0.24)
        trim("torso", f"breast_top{s}", (s * 1.45, 10.68, -1.9), (2.75, 0.26, 0.6), lean=(0, s * -0.16, 0))
        trim("torso", f"breast_low{s}", (s * 1.6, 8.42, -1.86), (2.4, 0.24, 0.56), lean=(0, s * -0.16, 0))
        for k in range(3):
            stud("torso", f"rivet{s}{k}", (s * (0.75 + k * 0.72), 8.72, -2.1 + k * 0.1), 0.24)
    # the chest emblem: a gold mount, a faceted jewel and a V of light
    trim("torso", "mount", (0, 9.6, -2.12), (1.9, 1.9, 0.34), bevel=0.16, turn=math.pi / 4)
    jewel = [P(0, 10.45, -2.3), P(0, 8.85, -2.3), P(0.7, 9.65, -2.3), P(-0.7, 9.65, -2.3), P(0, 9.65, -2.82), P(0, 9.65, -2.1)]
    one, two = L.facets(L.hull("torso_jewel", jewel), "torso_jewelb")
    a.light("torso_crystal", one, AMBER)
    a.light("torso_crystalb", two, BRIGHT)
    for s in (-1, 1):
        light("torso", f"vee{s}", (s * 1.02, 9.85, -2.14), (0.24, 1.55, 0.14), s * 0.66)
    # the navy tabard and its gold bell
    foot = lambda x: 2.35 + abs(x) / 1.3 * 0.85
    tab = L.cloth("torso_tabard", -1.3, 1.3, 6.45, foot, lambda x, z: math.sin(x * 3.1) * 0.06, thick=0.14, y=-1.5)
    a.add("torso", tab, navy, chips=0.0, grain=0.012, voxel=0.045, smooth=True)
    for s in (-1, 1):
        band = L.cloth(f"torso_tabedge{s}", *sorted((s * 1.3, s * 1.06)), 6.45, foot, lambda x, z: math.sin(x * 3.1) * 0.06, thick=0.14, y=-1.6)
        a.add("torso", band, gold, chips=0.0, grain=0.008, voxel=0.038, smooth=True)
        a.add("torso", L.rod(f"torso_tabfoot{s}", P(0, 2.42, -1.56), P(s * 1.28, 3.22, -1.56), 0.11, 8), gold, chips=0.0, grain=0.006, voxel=0.038)
    bell("torso", "tabbell", (0, 4.6, -1.66), 1.55, gold)
    # the little bell at its belt
    a.add("torso", L.bell_solid("torso_handbell", P(2.05, 5.35, -1.5), 1.05), gold, chips=0.0, grain=0.008, voxel=0.035, smooth=True)
    a.add("torso", L.rod("torso_handbell_cord", P(2.05, 6.15, -1.5), P(1.85, 6.6, -1.3), 0.08, 6), wood, chips=0.0, grain=0.0, voxel=0.028)
    # the crimson scarf wound high about its neck
    for i, (y, r, t) in enumerate(((11.35, 1.75, 0.5), (11.85, 1.5, 0.42))):
        ring = L.torus(f"torso_scarf{i}", P(0, y, 0.05), r, t, 32, 10, squash=0.82)
        a.add("torso", ring, crimson if i == 0 else crimson_dark, chips=0.06, grain=0.05, voxel=0.06, smooth=True)
    end = L.cloth("torso_scarf_end", -0.65, 0.65, 11.2, lambda x: 8.6 - x * 0.5, lambda x, z: math.sin(z * 1.6) * 0.14, thick=0.14, y=-2.0, rows=24)
    end.data.transform(L.Matrix.Translation((-1.75, 0, 0)))
    a.add("torso", end, crimson, chips=0.0, grain=0.02, voxel=0.045, smooth=True)

    # ---------------- head: a square crowned helm of stone
    y0 = 11.8
    stonework("head", "skull", (0, y0 + 1.3, -0.2), (2.5, 2.35, 2.4), stone, taper=0.94, bevel=0.32)
    stonework("head", "cap", (0, y0 + 2.62, -0.2), (2.15, 0.5, 2.1), pale, taper=0.9)
    trim("head", "crownband", (0, y0 + 2.28, -0.2), (2.72, 0.46, 2.64), bevel=0.14)
    face = L.plate("head_face", P(0, y0 + 1.45, -1.42), S(1.95, 0.72, 0.14), bevel_width=0.05)
    a.add("head", face, black, chips=0.0, grain=0.004, voxel=0.045)
    for s in (-1, 1):
        light("head", f"eye{s}", (s * 0.5, y0 + 1.45, -1.52), (0.58, 0.24, 0.12), -0.2 * s, AMBER)
        stonework("head", f"cheek{s}", (s * 1.28, y0 + 1.0, -0.55), (0.5, 1.9, 1.9), dark, taper=0.9, bevel=0.14)
        trim("head", f"browbar{s}", (s * 0.66, y0 + 1.98, -1.48), (1.2, 0.24, 0.3), turn=-0.12 * s)
    trim("head", "nasal", (0, y0 + 1.05, -1.52), (0.34, 1.55, 0.26), taper=0.72)
    stonework("head", "jaw", (0, y0 + 0.36, -1.12), (2.2, 0.6, 0.7), dark, taper=1.1, bevel=0.16)
    for x in (-0.95, 0.0, 0.95):
        tall = 1.05 if x == 0 else 0.72
        for z in (-1.15, 0.75):
            stonework("head", f"merlon{x}{z}", (x, y0 + 2.9 + tall / 2, z), (0.62, tall, 0.62), stone, taper=0.9, bevel=0.1, voxel=0.06)
            trim("head", f"merloncap{x}{z}", (x, y0 + 2.98 + tall, z), (0.72, 0.2, 0.72), taper=0.7)
    light("head", "brow_gem", (0, y0 + 2.3, -1.56), (0.42, 0.42, 0.18), math.pi / 4, BRIGHT)

    # ---------------- cape: heavy crimson, torn at the foot, the bell in gold on its back
    def cape_fold(x, z):
        drop = (11.5 - z) / 10
        return 1.85 + drop * 1.25 + math.sin(x * 2.1) * 0.24 * min(1, drop * 2) + math.sin(x * 4.7 + 1) * 0.06

    def ragged(x):
        teeth = (math.sin(x * 5.3) + math.sin(x * 2.2 + 1.4)) * 0.45
        return 2.3 + teeth + 0.55 * max(0.0, 1 - abs(((x * 1.35) % 1) - 0.5) * 2)

    sheet = L.cloth("cape_main", -2.9, 2.9, 11.5, ragged, cape_fold, thick=0.2, rows=48, per=9)
    for v in sheet.data.vertices:  # narrower at the shoulders than at the foot
        v.co.x *= 0.82 + 0.3 * (11.5 - v.co.z) / 9
    a.add("cape", sheet, crimson, chips=0.0, grain=0.03, voxel=0.06, smooth=True)
    liner = L.cloth("cape_under", -2.3, 2.3, 10.8, lambda x: ragged(x + 0.6) + 1.3, lambda x, z: cape_fold(x, z) - 0.24, thick=0.14, rows=36, per=7)
    a.add("cape", liner, crimson_dark, chips=0.0, grain=0.02, voxel=0.06, smooth=True)
    for s in (-1, 1):
        stud("cape", f"clasp{s}", (s * 2.1, 11.45, 1.9), 0.62)
    back = cape_fold(0, 7.6) + 0.14
    bell("cape", "device", (0, 7.6, back + 0.08), 3.3, gold, depth=0.14, face=-1)
    bell("cape", "device_in", (0, 7.55, back + 0.2), 2.35, crimson_dark, depth=0.1, face=-1)

    # ---------------- arms: a great stacked pauldron, forearm and fist
    for s, mesh in ((-1, "armL"), (1, "armR")):
        sx, sy = s * 3.7, 10.4
        stonework(mesh, "pauldron", (sx + s * 0.55, sy + 0.55, 0), (3.0, 2.0, 3.5), pale, taper=0.82, lean=(0, 0, -s * 0.22), bevel=0.6)
        stonework(mesh, "pauldron_top", (sx + s * 0.72, sy + 1.72, 0), (2.25, 0.85, 2.85), stone, taper=0.66, lean=(0, 0, -s * 0.22), bevel=0.3)
        trim(mesh, "pauldron_edge", (sx + s * 0.42, sy - 0.5, 0), (3.2, 0.44, 3.72), lean=(0, 0, -s * 0.22), bevel=0.16)
        trim(mesh, "pauldron_mid", (sx + s * 0.68, sy + 1.26, 0), (2.62, 0.2, 3.18), lean=(0, 0, -s * 0.22))
        trim(mesh, "badge", (sx + s * 0.5, sy + 0.5, -1.84), (1.05, 1.05, 0.26), turn=math.pi / 4)
        light(mesh, "badge_gem", (sx + s * 0.5, sy + 0.5, -2.02), (0.44, 0.44, 0.14), math.pi / 4)
        for k in (-1, 1):
            stud(mesh, f"pin{k}", (sx + s * 0.55 + k * 1.05, sy - 0.42, -1.9), 0.3)
        stonework(mesh, "upper", (sx + s * 0.4, sy - 1.55, 0), (1.4, 1.9, 1.55), dark, taper=1.05)
        stonework(mesh, "fore", (sx + s * 0.45, sy - 3.55, -0.2), (2.05, 2.2, 2.25), stone, taper=0.86, bevel=0.3)
        for y in (-2.62, -4.5):
            trim(mesh, f"cuff{y}", (sx + s * 0.45, sy + y, -0.2), (2.3, 0.36, 2.5), bevel=0.12)
        stonework(mesh, "fist", (sx + s * 0.45, sy - 5.3, -0.3), (1.8, 1.35, 1.9), pale, bevel=0.34)
        for k in (-1, 0, 1):
            stonework(mesh, f"knuckle{k}", (sx + s * 0.45 + k * 0.52, sy - 5.55, -1.3), (0.44, 0.62, 0.34), dark, bevel=0.1, voxel=0.055)

    # ---------------- legs
    for s, mesh in ((-1, "legL"), (1, "legR")):
        x = s * 1.45
        stonework(mesh, "thigh", (x, 3.55, 0), (1.75, 1.95, 1.9), stone, taper=1.08)
        stonework(mesh, "knee", (x, 2.5, -0.92), (1.65, 1.05, 0.72), pale, taper=0.6, bevel=0.24)
        trim(mesh, "knee_band", (x, 1.98, -0.95), (1.8, 0.24, 0.74))
        stonework(mesh, "shin", (x, 1.75, 0), (1.95, 1.75, 2.1), pale, taper=0.84)
        stonework(mesh, "boot", (x, 0.62, -0.32), (2.4, 1.24, 3.1), stone, taper=0.86, depth=0.82, bevel=0.3)
        trim(mesh, "sole", (x, 0.14, -0.32), (2.55, 0.28, 3.24))
        trim(mesh, "toecap", (x, 0.56, -1.9), (1.6, 0.62, 0.3), taper=0.8)

    # ---------------- the bell hammer, haft running forward and down from the right fist
    hand = (4.15, 5.1, -0.3)
    d = (0.0, -0.849, -0.529)  # along the haft
    u = (0.0, 0.529, -0.849)  # across it, in the swing plane

    def on(dist, side=0.0, across=0.0):
        return (hand[0] + side, hand[1] + d[1] * dist + u[1] * across, hand[2] + d[2] * dist + u[2] * across)

    def turned_box(name, dist, size, material, bevel=0.14, side=0.0, voxel=0.07, chips=0.0):
        """A box whose length axis follows the haft. size = (across x, along, across)."""
        o = L.plate(f"hammer_{name}", (0, 0, 0), S(*size), bevel_width=bevel)
        roll = math.atan2(-d[2], -d[1])  # tilt the upright axis onto the haft
        o.data.transform(L.Matrix.Translation(L.Vector(P(*on(dist, side)))) @ L.Matrix.Rotation(-roll, 4, "X"))
        return a.add("hammer", o, material, chips=chips, grain=0.02, voxel=voxel)

    a.add("hammer", L.rod("hammer_haft", P(*on(-1.7)), P(*on(5.2)), 0.34, 14), wood, chips=0.015, grain=0.02, voxel=0.05)
    for i, dist in enumerate((-1.75, -0.95, 0.95, 4.3)):
        turned_box(f"collar{i}", dist, (0.9, 0.42, 0.9), gold, voxel=0.045)
    turned_box("head", 6.4, (3.0, 3.6, 2.9), stone, bevel=0.32, chips=0.035, voxel=0.085)
    for i, dist in enumerate((4.35, 8.45)):
        turned_box(f"face{i}", dist, (3.35, 0.7, 3.25), dark, bevel=0.22)
    for i, dist in enumerate((4.95, 7.85)):
        turned_box(f"band{i}", dist, (3.3, 0.46, 3.2), gold, bevel=0.12)
    turned_box("spike", 9.05, (0.95, 0.7, 0.95), gold, bevel=0.2)
    for s in (-1, 1):
        # a lit bell framed on either flank of the head
        turned_box(f"frame{s}", 6.4, (0.24, 2.25, 2.1), gold, bevel=0.1, side=s * 1.52, voxel=0.045)
        turned_box(f"inset{s}", 6.4, (0.2, 1.8, 1.65), black, bevel=0.06, side=s * 1.6, voxel=0.045)
        centre = on(6.4, s * 1.74)
        roll = math.atan2(-d[2], -d[1])
        profile = [(-0.62, -0.34), (-0.45, -0.24), (-0.4, 0.14), (-0.3, 0.4), (-0.12, 0.52), (0.12, 0.52), (0.3, 0.4), (0.4, 0.14), (0.45, -0.24), (0.62, -0.34), (0.58, -0.45), (-0.58, -0.45)]
        frame = L.Matrix.Translation(L.Vector(P(*centre))) @ L.Matrix.Rotation(-roll, 4, "X")
        pts = [frame @ L.Vector((tx, py, pz)) for py, pz in profile for tx in (-0.08, 0.08)]
        a.light("hammer_glow", L.hull(f"hammer_bell{s}", pts), BRIGHT)
        a.light("hammer_glow", L.ellipsoid(f"hammer_tongue{s}", tuple(frame @ L.Vector((0, 0, -0.62))), (0.18, 0.28, 0.28), subdiv=2), BRIGHT)
    return a


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out = Path(args[0]).resolve()
    shots = Path(args[args.index("--render") + 1]).resolve() if "--render" in args else None
    L.reset()
    asset = build()
    objects = asset.build(out)
    if shots:
        shots.mkdir(parents=True, exist_ok=True)
        L.render(shots / "bellkeeper", objects, [(24, 10), (180, 10)], size=(900, 900))


main()
