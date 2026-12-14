"""Sculpts the crypt's monsters and writes one .glb each, with baked PBR maps.

    Blender --background --python tools/make_crypt_monsters.py -- <output folder> --only pebble
        [--render <folder>]

Mesh names are the game's joint names (see client/Visuals/CryptMonsters), with _glow or
_crystal on the end for parts the game lights up. Positions are rig space, feet at 0.
"""
import math
import sys
import traceback
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import crypt_lib as L  # noqa: E402

ROCK, ROCK_LIGHT, ROCK_DARK = (126, 112, 146), (150, 136, 168), (98, 84, 118)
MOSS = (104, 134, 62)
AMBER, BRIGHT, DIM = (255, 140, 20), (255, 206, 88), (226, 112, 24)
AMBER_DEEP = (206, 96, 12)
LAVENDER = (170, 128, 246)


def P(x, y, z):
    """Rig space (x right, y up, -z front) to Blender's."""
    return (-x, z, y)


def S(x, y, z):
    return (x, z, y)


def gem(a, joint, name, at, lean, width, height, seed=0, sides=6):
    """A glowing crystal at rig position `at`, leaning along rig vector `lean`."""
    o = L.crystal(f"{joint}_{name}", P(*at), (-lean[0], lean[2], lean[1]), width, height, sides=sides, seed=seed)
    one, two = L.facets(o, f"{joint}_{name}b")
    a.light(f"{joint}_crystal", one, AMBER_DEEP)
    a.light(f"{joint}_crystalb", two, AMBER)


def boulder(a, mesh, name, centre, size, material, seed, chamfer=0.07, grain=0.045, chips=0.08, voxel=0.055, **kw):
    o = L.rock(f"{mesh}_{name}", P(*centre), S(*size), seed, **kw)
    L.bevel(o, chamfer)
    return a.add(mesh, o, material, chips=chips, grain=grain, voxel=voxel)


def shard(a, mesh, name, centre, lean, width, height, material, seed=0):
    """A pointed stone blade (spines, mane feathers)."""
    o = L.crystal(f"{mesh}_{name}", P(*centre), (-lean[0], lean[2], lean[1]), width, height, sides=5, seed=seed, tip=0.5)
    L.bevel(o, 0.04)
    return a.add(mesh, o, material, chips=0.04, grain=0.03, voxel=0.045)


def slit(a, mesh, name, centre, size, turn=0.0, colour=None):
    """A glowing inset: eyes, runes, cracks. `turn` rolls it in the face it sits on."""
    o = L.plate(f"{mesh}_{name}", P(*centre), S(*size), bevel_width=0.05)
    L.spin(o, P(*centre), turn, "Y")
    a.light(f"{mesh}_glow", o, colour or BRIGHT)


def pebble():
    a = L.Asset("pebble", 1024)
    stone = L.source_material("pebble_stone", ROCK, moss=MOSS, moss_from=0.62)
    pale = L.source_material("pebble_pale", ROCK_LIGHT, moss=MOSS, moss_from=0.55)
    dark = L.source_material("pebble_dark", ROCK_DARK)
    moss = L.source_material("pebble_moss", MOSS, rough=1.0, cracks=0.0, vary=0.35, bump=0.8, grain=20.0)

    def stone_piece(mesh, name, centre, size, material, seed, chamfer=0.07, **kw):
        o = L.rock(name, P(*centre), S(*size), seed, **kw)
        L.bevel(o, chamfer)
        return a.add(mesh, o, material, chips=0.08, grain=0.045, voxel=0.055)

    # -- body: one big round boulder with sockets cut into its face, plated over
    core = L.rock("core", P(0, 2.55, 0.05), S(3.3, 3.0, 2.85), 11, points=60, rough=0.07, block=2.6)
    for side in (-1, 1):
        L.carve(core, L.ellipsoid("socket", P(side * 0.56, 3.0, -1.42), S(0.62, 0.84, 0.85)))
    L.carve(core, L.ellipsoid("mouth", P(0, 2.3, -1.44), S(0.78, 0.46, 0.8)))
    L.bevel(core, 0.06)
    a.add("body", core, stone, chips=0.07, grain=0.045, voxel=0.055)
    stone_piece("body", "crown", (0, 3.98, 0.2), (2.6, 1.0, 2.3), pale, 12, rough=0.14)
    stone_piece("body", "browL", (-0.72, 3.56, -1.14), (1.3, 0.52, 0.66), pale, 13, turn=(0, 0.3, 0), block=3.2)
    stone_piece("body", "browR", (0.72, 3.56, -1.14), (1.3, 0.52, 0.66), pale, 14, turn=(0, -0.3, 0), block=3.2)
    stone_piece("body", "cheekL", (-1.33, 2.3, -0.82), (0.86, 1.15, 0.9), dark, 15, turn=(0, 0.25, 0.3))
    stone_piece("body", "cheekR", (1.33, 2.3, -0.82), (0.86, 1.15, 0.9), dark, 16, turn=(0, -0.25, -0.3))
    stone_piece("body", "chin", (0, 1.5, -0.98), (1.75, 0.72, 0.85), pale, 17, block=3.0)
    stone_piece("body", "back", (0, 2.65, 1.22), (2.5, 2.1, 0.95), dark, 18, turn=(0.1, 0, 0), block=3.0)
    stone_piece("body", "hips", (0, 1.38, 0.15), (2.3, 0.9, 1.9), dark, 19, block=3.0)
    for i, (x, y, z, w) in enumerate(((-1.05, 4.2, 0.35, 1.25), (1.2, 3.92, -0.15, 0.85), (-1.35, 3.6, 0.7, 0.8), (0.5, 4.38, 0.75, 0.7))):
        tuft = L.rock(f"tuft{i}", P(x, y, z), S(w, w * 0.34, w * 0.85), 40 + i, points=26, rough=0.3, block=2.0)
        a.add("body", tuft, moss, chips=0.16, grain=0.16, voxel=0.04, smooth=True)

    # eyes and mouth, sitting back inside their sockets
    for side in (-1, 1):
        a.light("body_glow", L.ellipsoid("eye", P(side * 0.56, 3.0, -1.2), S(0.4, 0.6, 0.26)), BRIGHT)
    a.light("body_glow", L.ellipsoid("maw", P(0, 2.3, -1.2), S(0.54, 0.26, 0.26)), DIM)
    for i, (at, lean, w, h) in enumerate((
        ((0.08, 4.3, 0.0), (-0.1, 1, 0.05), 0.5, 1.35),
        ((-0.46, 4.26, 0.2), (-0.55, 1, 0.12), 0.34, 0.86),
        ((0.55, 4.2, 0.18), (0.6, 1, 0.0), 0.3, 0.68),
        ((0.12, 4.2, -0.42), (0.15, 1, -0.6), 0.24, 0.5),
    )):
        gem(a, "body", f"crown{i}", at, lean, w, h, i)

    # -- arms: a shoulder stone, a narrow neck of rock, a great fist with knuckles
    for side, mesh in ((-1, "armL"), (1, "armR")):
        k = 100 if side < 0 else 200
        stone_piece(mesh, "shoulder", (side * 2.05, 2.95, 0), (1.35, 1.25, 1.35), pale, k + 1, rough=0.14)
        stone_piece(mesh, "elbow", (side * 2.4, 2.18, -0.08), (0.82, 1.05, 0.82), dark, k + 2, turn=(0, -side * 0.35, 0))
        stone_piece(mesh, "fist", (side * 2.68, 1.24, -0.24), (1.82, 1.82, 1.9), stone, k + 3, rough=0.1, points=46, block=2.9)
        stone_piece(mesh, "cuff", (side * 2.6, 2.0, -0.18), (1.42, 0.5, 1.45), pale, k + 4, block=3.2)
        for i in range(3):
            x = side * 2.68 + (i - 1) * 0.5
            stone_piece(mesh, f"knuckle{i}", (x, 0.95 + abs(i - 1) * 0.06, -1.12), (0.46, 0.56, 0.42), dark, k + 5 + i, chamfer=0.05, points=20, block=3.0)
        stone_piece(mesh, "thumb", (side * 1.86, 1.02, -0.72), (0.5, 0.62, 0.8), pale, k + 9, chamfer=0.05, points=22)

    # -- legs: a stub and a broad foot
    for side, mesh in ((-1, "legL"), (1, "legR")):
        k = 300 if side < 0 else 400
        stone_piece(mesh, "thigh", (side * 0.86, 0.95, 0), (0.95, 0.85, 1.0), dark, k + 1)
        stone_piece(mesh, "foot", (side * 0.95, 0.38, -0.2), (1.42, 0.76, 1.72), stone, k + 2, block=3.4)
        for i in range(3):
            stone_piece(mesh, f"toe{i}", (side * 0.95 + (i - 1) * 0.42, 0.22, -1.02), (0.36, 0.34, 0.38), pale, k + 3 + i, chamfer=0.04, points=18, block=3.0)
    return a


# ---------------------------------------------------------------- the floating ones
def sprite():
    a = L.Asset("sprite", 512)
    rock = L.source_material("sprite_rock", ROCK)
    pale = L.source_material("sprite_pale", ROCK_LIGHT)
    # the core: a tall eight-faced crystal
    k = 1.35
    pts = [P(0, 3.9 + 1.55, 0), P(0, 3.9 - 1.55, 0), P(k, 3.9, 0), P(-k, 3.9, 0), P(0, 3.9, k), P(0, 3.9, -k)]
    one, two = L.facets(L.hull("core_cut", pts), "core_cutb")
    a.light("core_glow", one, AMBER_DEEP)
    a.light("core_glowb", two, AMBER)
    # the V of its face, standing just off the front faces
    for side in (-1, 1):
        o = L.plate("core_v", P(side * 0.24, 3.92, -1.18), S(0.66, 0.14, 0.2), bevel_width=0.04)
        L.spin(o, P(side * 0.24, 3.92, -1.18), side * -0.78, "Y")
        a.light("core_face", o, (255, 232, 170))
        a.light("core_face", L.ellipsoid("core_eye", P(side * 0.44, 4.34, -0.98), S(0.2, 0.2, 0.16), subdiv=1), (255, 232, 170))
    # a broken orbit ring
    for i in range(26):
        if i < 21:
            t = math.tau * i / 26
            next_t = math.tau * (i + 0.82) / 26
            r = 2.15
            a.light("ring_glow", L.rod("ring_seg", P(r * math.cos(t), 3.8, r * math.sin(t)), P(r * math.cos(next_t), 3.8, r * math.sin(next_t)), 0.085 if i % 7 else 0.14, 6), LAVENDER)
    for i in range(5):
        t = math.tau * i / 5
        size = 0.72 - (i % 3) * 0.12
        at = (math.cos(t) * 2.5, 4.0 + math.sin(t * 2) * 0.65, math.sin(t) * 2.5)
        boulder(a, "orbit", f"stone{i}", at, (size, size * 0.85, size), rock if i % 2 else pale, 500 + i, chamfer=0.04, points=22, voxel=0.035, chips=0.06)
    return a


def sentry():
    a = L.Asset("sentry", 1024)
    stone = L.source_material("sentry_stone", ROCK)
    pale = L.source_material("sentry_pale", ROCK_LIGHT)
    dark = L.source_material("sentry_dark", ROCK_DARK)
    y = 4.6
    # the heart: a cut diamond of rock with a sunk rune plate
    k = 1.55
    pts = [P(0, y + k, 0), P(0, y - k, 0), P(k, y, 0), P(-k, y, 0), P(0, y, k * 0.85), P(0, y, -k * 0.85)]
    pts += [P(k * 0.55, y + k * 0.55, -k * 0.5), P(-k * 0.55, y + k * 0.55, -k * 0.5), P(k * 0.55, y - k * 0.55, -k * 0.5), P(-k * 0.55, y - k * 0.55, -k * 0.5)]
    heart = L.hull("core_heart", pts)
    L.bevel(heart, 0.1)
    a.add("core", heart, stone, chips=0.07, grain=0.04, voxel=0.055)
    frame = L.plate("core_frame", P(0, y, -1.3), S(1.45, 1.45, 0.34), bevel_width=0.1)
    L.spin(frame, P(0, y, -1.3), math.pi / 4)
    a.add("core", frame, pale, chips=0.03, grain=0.02, voxel=0.04)
    jewel = L.plate("core_jewel", P(0, y, -1.47), S(0.92, 0.92, 0.12), bevel_width=0.06)
    L.spin(jewel, P(0, y, -1.47), math.pi / 4)
    a.light("core_glow", jewel, DIM)
    slit(a, "core", "rune_a", (0, y, -1.56), (0.13, 0.92, 0.08), colour=(255, 236, 170))
    slit(a, "core", "rune_b", (0.17, y + 0.17, -1.56), (0.5, 0.12, 0.08), 0.65, (255, 236, 170))
    slit(a, "core", "rune_c", (-0.17, y - 0.14, -1.56), (0.5, 0.12, 0.08), 0.65, (255, 236, 170))
    # six stone wedges turning round it, each with its own rune
    for i in range(6):
        t = math.tau * i / 6 + math.pi / 2
        def around(r, side=0.0, z=0.0):
            return (math.cos(t) * r - math.sin(t) * side, y + math.sin(t) * r + math.cos(t) * side, z)
        pts = [P(*around(r, side, z)) for r, w in ((2.15, 0.55), (3.05, 0.95)) for side in (-w, w) for z in (-0.42, 0.42)]
        pts.append(P(*around(3.6, 0.0, 0.0)))
        wedge = L.hull(f"ring_wedge{i}", pts)
        L.bevel(wedge, 0.09)
        a.add("ring", wedge, stone if i % 2 else dark, chips=0.07, grain=0.04, voxel=0.05)
        boulder(a, "ring", f"knot{i}", around(2.95, 0, -0.3), (0.7, 0.7, 0.45), pale, 600 + i, chamfer=0.05, points=20, voxel=0.04)
        o = L.plate(f"ring_mark{i}", P(*around(2.55, 0, -0.45)), S(0.16, 0.62, 0.08), bevel_width=0.04)
        L.spin(o, P(*around(2.55, 0, -0.45)), t - math.pi / 2, "Y")
        a.light("ring_glow", o, AMBER)
    # the pointed stone beneath
    low = [P(0, 0.75, 0), P(0.62, 2.45, 0), P(-0.62, 2.45, 0), P(0, 2.45, 0.55), P(0, 2.45, -0.6), P(0, 2.95, 0)]
    spike = L.hull("shard_point", low)
    L.bevel(spike, 0.07)
    a.add("shard", spike, dark, chips=0.06, grain=0.035, voxel=0.05)
    slit(a, "shard", "eye", (0, 2.3, -0.52), (0.22, 0.34, 0.1), colour=AMBER)
    return a


# ---------------------------------------------------------------- Arena 2's hunter
def stalker():
    a = L.Asset("stalker", 1024)
    stone = L.source_material("stalker_stone", ROCK)
    pale = L.source_material("stalker_pale", ROCK_LIGHT)
    dark = L.source_material("stalker_dark", ROCK_DARK)
    boulder(a, "body", "trunk", (0, 1.95, 0), (2.2, 1.35, 3.5), stone, 701, block=2.8, points=50, chamfer=0.1)
    boulder(a, "body", "chest", (0, 2.1, -1.15), (2.7, 1.35, 1.55), pale, 702, turn=(-0.12, 0, 0), block=2.8)
    boulder(a, "body", "rump", (0, 2.0, 1.35), (2.15, 1.3, 1.6), dark, 703, block=2.6)
    boulder(a, "body", "belly", (0, 1.3, 0), (1.5, 0.5, 2.8), dark, 704, points=26)
    for i in range(4):
        z = -1.45 + i * 0.95
        h = 1.35 - abs(i - 1) * 0.22
        for s in (-1, 0, 1):
            tall = h if s == 0 else h * 0.68
            base = (s * 0.72, 2.5 - abs(s) * 0.14, z)
            lean = (s * 0.55, 1, 0.55)
            shard(a, "body", f"spine{i}{s}", base, lean, 0.52, tall, dark, 710 + i * 3 + s)
            n = math.sqrt(sum(v * v for v in lean))
            tip = tuple(base[j] + lean[j] / n * tall * 0.7 for j in range(3))
            gem(a, "body", f"tip{i}{s}", tip, lean, 0.22, tall * 0.55, i * 3 + s + 4, sides=5)
    for s in (-1, 1):
        slit(a, "body", f"seam{s}", (s * 1.12, 2.02, -0.1), (0.14, 0.2, 2.0), colour=DIM)
    # head: a wedge of a skull, brow ridges, a jaw
    skull = L.hull("head_skull", [P(*p) for p in ((-0.85, 2.0, -1.8), (0.85, 2.0, -1.8), (-0.8, 2.75, -2.0), (0.8, 2.75, -2.0), (-0.42, 2.0, -3.9), (0.42, 2.0, -3.9), (-0.34, 2.38, -3.85), (0.34, 2.38, -3.85), (0, 2.9, -2.6))])
    L.bevel(skull, 0.09)
    a.add("head", skull, pale, chips=0.06, grain=0.035, voxel=0.045)
    boulder(a, "head", "jaw", (0, 1.7, -2.8), (1.0, 0.4, 1.9), dark, 720, turn=(0.12, 0, 0), points=26, block=2.8)
    for s in (-1, 1):
        boulder(a, "head", f"brow{s}", (s * 0.52, 2.66, -2.75), (0.55, 0.32, 0.9), dark, 722 + s, points=20, chamfer=0.04, voxel=0.035)
        slit(a, "head", f"eye{s}", (s * 0.56, 2.44, -3.1), (0.14, 0.17, 0.44), colour=BRIGHT)
        shard(a, "head", f"horn{s}", (s * 0.55, 2.7, -2.1), (s * 0.5, 0.75, 0.8), 0.34, 1.05, dark, 730 + s)
    # tail: two stretches and an amber blade
    boulder(a, "tail", "root", (0, 2.1, 2.7), (1.2, 0.9, 2.0), stone, 740, points=30)
    boulder(a, "tail", "mid", (0, 2.35, 4.2), (0.9, 0.72, 1.7), dark, 741, turn=(0.22, 0, 0), points=26)
    shard(a, "tail", "spine", (0, 2.45, 2.7), (0, 1, 0.7), 0.3, 0.75, dark, 742)
    boulder(a, "tail2", "end", (0, 2.7, 5.55), (0.55, 0.55, 1.5), stone, 743, turn=(0.28, 0, 0), points=22, chamfer=0.05, voxel=0.04)
    blade = L.hull("tail2_blade", [P(*p) for p in ((0, 2.7, 6.0), (0, 3.85, 6.7), (0, 3.2, 8.1), (0, 2.55, 7.0), (-0.14, 3.0, 6.75), (0.14, 3.0, 6.75))])
    one, two = L.facets(blade, "tail2_bladeb")
    a.light("tail2_crystal", one, AMBER_DEEP)
    a.light("tail2_crystalb", two, AMBER)
    for mesh, s, z in (("legFL", -1, -1.2), ("legFR", 1, -1.2), ("legBL", -1, 1.2), ("legBR", 1, 1.2)):
        k = 750 + (0 if z < 0 else 20) + (s + 1) * 4
        boulder(a, mesh, "hip", (s * 1.42, 1.65, z), (1.1, 0.95, 1.1), pale, k, points=24)
        boulder(a, mesh, "shin", (s * 1.85, 0.95, z), (0.7, 1.3, 0.8), stone, k + 1, turn=(0, s * 0.2, 0), points=24, chamfer=0.05)
        boulder(a, mesh, "paw", (s * 1.9, 0.28, z - 0.25), (0.95, 0.5, 1.25), dark, k + 2, block=3.0, points=24, chamfer=0.05, voxel=0.045)
        for i in (-1, 0, 1):
            gem(a, mesh, f"claw{i}", (s * 1.9 + i * 0.3, 0.3, z - 0.75), (0, -0.35, -1), 0.17, 0.55, k + i, sides=4)
    return a


# ---------------------------------------------------------------- the last hall's helpers
def warden():
    a = L.Asset("warden", 1024)
    stone = L.source_material("warden_stone", ROCK, moss=MOSS, moss_from=0.7)
    pale = L.source_material("warden_pale", ROCK_LIGHT)
    dark = L.source_material("warden_dark", ROCK_DARK)
    bone = L.source_material("warden_bone", (226, 212, 186), rough=0.6, cracks=0.3, vary=0.1)
    boulder(a, "body", "chest", (0, 4.15, -0.85), (3.9, 3.0, 3.6), stone, 801, points=60, chamfer=0.14, voxel=0.075)
    boulder(a, "body", "rump", (0, 3.95, 1.95), (3.1, 2.4, 2.9), dark, 802, points=46, voxel=0.07)
    boulder(a, "body", "withers", (0, 5.55, -1.0), (4.1, 1.25, 2.4), pale, 803, turn=(-0.18, 0, 0), block=3.0, voxel=0.065)
    boulder(a, "body", "back", (0, 5.3, 1.6), (3.3, 0.9, 1.9), stone, 804, turn=(0.2, 0, 0), block=3.0)
    for s in (-1, 1):
        boulder(a, "body", f"flank{s}", (s * 1.75, 4.2, 0.55), (0.9, 1.9, 1.9), pale, 806 + s, turn=(0, 0, s * 0.12))
        for i, (z, y, roll, long) in enumerate(((-1.45, 4.35, 0.6, 1.5), (-0.35, 3.75, -0.5, 1.1), (2.3, 4.15, 0.4, 1.3))):
            slit(a, "body", f"crack{s}{i}", (s * (2.0 if z < 1 else 1.66), y, z), (0.14, long, 0.2), roll * s, AMBER)
    for i in range(4):
        gem(a, "body", f"ridge{i}", (0, 6.0 - i * 0.14, -0.9 + i * 0.95), (0, 1, 0.5), 0.66 - i * 0.07, 1.85 - i * 0.28, i)
        for s in (-1, 1):
            gem(a, "body", f"side{i}{s}", (s * 1.2, 5.65 - i * 0.1, -0.6 + i * 0.9), (s * 0.55, 1, 0.45), 0.4, 1.05 - i * 0.12, 10 + i)
    # the head, with a mane of stone blades
    skull = L.hull("head_skull", [P(*p) for p in ((-1.25, 4.3, -2.6), (1.25, 4.3, -2.6), (-1.1, 5.9, -2.7), (1.1, 5.9, -2.7), (-0.8, 4.35, -4.7), (0.8, 4.35, -4.7), (-0.6, 5.15, -4.75), (0.6, 5.15, -4.75), (0, 6.15, -3.4))])
    L.bevel(skull, 0.13)
    a.add("head", skull, pale, chips=0.08, grain=0.045, voxel=0.06)
    boulder(a, "head", "brow", (0, 5.65, -3.95), (2.5, 0.6, 1.1), dark, 820, turn=(-0.22, 0, 0), block=3.0, chamfer=0.07)
    for s in (-1, 1):
        slit(a, "head", f"eye{s}", (s * 0.66, 5.2, -4.5), (0.52, 0.22, 0.2), -0.38 * s, BRIGHT)
        gem(a, "head", f"horn{s}", (s * 0.75, 5.9, -3.5), (s * 0.45, 1, 0.55), 0.5, 1.5, 30 + s)
        a.add("head", L.rod(f"head_fang{s}", P(s * 0.52, 4.5, -4.65), P(s * 0.5, 3.85, -4.75), 0.13, 8, tip=0.01), bone, chips=0.0, grain=0.01, voxel=0.03)
    slit(a, "head", "gullet", (0, 4.25, -4.25), (1.1, 0.18, 0.7), colour=DIM)
    for i in range(13):
        t = math.pi * (-0.25 + i * 0.125)
        long = 2.2 + (i % 2) * 0.6
        base = (math.cos(t) * 1.25, 4.85 + math.sin(t) * 1.05, -2.6)
        shard(a, "head", f"mane{i}", base, (math.cos(t) * 0.8, math.sin(t) * 0.8 + 0.15, 0.75), 0.78, long, stone if i % 2 == 0 else dark, 840 + i)
    jaw = L.hull("jaw_low", [P(*p) for p in ((-0.85, 3.55, -3.0), (0.85, 3.55, -3.0), (-0.85, 4.05, -3.0), (0.85, 4.05, -3.0), (-0.6, 3.6, -4.6), (0.6, 3.6, -4.6), (-0.55, 3.95, -4.65), (0.55, 3.95, -4.65))])
    L.bevel(jaw, 0.09)
    a.add("jaw", jaw, dark, chips=0.05, grain=0.035, voxel=0.05)
    slit(a, "jaw", "tongue", (0, 4.05, -3.95), (0.9, 0.1, 1.0), colour=DIM)
    for s in (-1, 1):
        a.add("jaw", L.rod(f"jaw_fang{s}", P(s * 0.45, 3.95, -4.45), P(s * 0.47, 4.5, -4.55), 0.11, 8, tip=0.01), bone, chips=0.0, grain=0.01, voxel=0.03)
    boulder(a, "tail", "root", (0, 4.6, 4.05), (0.95, 0.95, 2.1), dark, 860, turn=(0.28, 0, 0), points=28)
    boulder(a, "tail", "mid", (0, 5.35, 5.5), (0.68, 0.68, 1.8), stone, 861, turn=(0.62, 0, 0), points=24, chamfer=0.05)
    gem(a, "tail", "tip", (0, 5.85, 6.1), (0, 0.75, 1), 0.8, 1.6, 40)
    for mesh, s, z, big in (("legFL", -1, -1.6, 1.5), ("legFR", 1, -1.6, 1.5), ("legBL", -1, 2.3, 1.1), ("legBR", 1, 2.3, 1.1)):
        k = 870 + (0 if z < 0 else 20) + (s + 1) * 4
        boulder(a, mesh, "shoulder", (s * 2.0, 3.25, z), (big * 1.1, 2.1, big * 1.25), pale, k, turn=(0, -s * 0.15, 0), voxel=0.065)
        boulder(a, mesh, "shin", (s * 2.25, 1.6, z - 0.1), (big * 0.85, 1.9, big * 0.95), stone, k + 1, voxel=0.06)
        boulder(a, mesh, "paw", (s * 2.3, 0.45, z - 0.35), (big * 1.25, 0.9, big * 1.5), dark, k + 2, block=3.0, voxel=0.06)
        slit(a, mesh, "crack", (s * (2.25 + big * 0.42), 1.7, z - 0.1), (0.14, 1.1, 0.18), 0.35, AMBER)
        for i in (-1, 0, 1):
            gem(a, mesh, f"claw{i}", (s * 2.3 + i * big * 0.36, 0.5, z - 0.35 - big * 0.62), (0, -0.4, -1), 0.3, 0.85, k + i, sides=4)
    return a


def ringer():
    a = L.Asset("ringer", 1024)
    bronze = L.source_material("ringer_bronze", (152, 108, 66), rough=0.34, metal=0.9, vary=0.28, cracks=0.25, edge=1.7, grain=9.0, bump=0.25)
    gold = L.source_material("ringer_gold", (222, 172, 80), rough=0.36, metal=1.0, vary=0.25, cracks=0.0, edge=1.6, grain=9.0, bump=0.2)
    iron = L.source_material("ringer_iron", (66, 56, 78), rough=0.5, metal=0.85, cracks=0.0, edge=2.0)
    robe = L.source_material("ringer_robe", (98, 60, 140), rough=0.96, cracks=0.0, vary=0.16, grain=24.0, weave=1.5, edge=1.1)
    under = L.source_material("ringer_under", (60, 36, 92), rough=0.96, cracks=0.0, vary=0.16, grain=24.0, weave=1.5, edge=1.1)
    horn = L.source_material("ringer_horn", (122, 82, 164), rough=0.6, cracks=0.35, edge=1.5)
    void = L.source_material("ringer_void", (30, 20, 46), rough=1.0, cracks=0.0, vary=0.1)

    def y_of(v):
        return v  # rig heights are Blender's z

    # the bell it wears for a head, with rims, a crown loop and its mark
    a.add("head", L.lathe("head_bell", P(0, 6.45, 0), [(1.5, 0.0), (1.66, 0.04), (1.55, 0.28), (1.34, 0.55), (1.22, 1.3), (1.08, 1.75), (0.75, 2.05), (0.25, 2.15)], 36), bronze, chips=0.02, grain=0.012, voxel=0.05, smooth=True)
    a.add("head", L.torus("head_rim", P(0, 6.55, 0), 1.6, 0.14, 40, 8), gold, chips=0.0, grain=0.01, voxel=0.035, smooth=True)
    a.add("head", L.torus("head_band", P(0, 7.85, 0), 1.23, 0.09, 36, 8), gold, chips=0.0, grain=0.008, voxel=0.03, smooth=True)
    a.add("head", L.rod("head_neck", P(0, 8.55, 0), P(0, 8.95, 0), 0.24, 10), gold, chips=0.0, grain=0.008, voxel=0.03)
    a.add("head", L.torus("head_loop", P(0, 9.2, 0), 0.32, 0.1, 20, 8, axis="Y"), gold, chips=0.0, grain=0.006, voxel=0.025, smooth=True)
    a.add("head", L.ellipsoid("head_face", P(0, 6.35, -0.3), S(2.0, 1.55, 1.7)), void, chips=0.0, grain=0.01, voxel=0.05, smooth=True)
    for s in (-1, 1):
        slit(a, "head", f"eye{s}", (s * 0.42, 6.38, -1.12), (0.5, 0.2, 0.14), -0.42 * s, BRIGHT)
    mark = L.lathe("head_mark", P(0, 7.0, -1.3), [(0.34, 0.0), (0.27, 0.07), (0.2, 0.3), (0.14, 0.45), (0.05, 0.52)], 16)
    a.light("head_glow", mark, BRIGHT)
    # the body: a short bodice, then ragged tiers running to a point
    a.add("body", L.plate("body_bodice", P(0, 5.2, 0), S(2.3, 1.7, 1.5), taper=1.12, bevel_width=0.3), robe, chips=0.0, grain=0.02, voxel=0.05, smooth=True)
    a.add("body", L.torus("body_collar", P(0, 6.05, 0), 1.2, 0.17, 32, 8, squash=0.68), gold, chips=0.0, grain=0.01, voxel=0.035, smooth=True)
    jewel = L.plate("body_sigil", P(0, 5.35, -0.86), S(0.74, 0.74, 0.18), bevel_width=0.07)
    L.spin(jewel, P(0, 5.35, -0.86), math.pi / 4)
    a.add("body", jewel, gold, chips=0.0, grain=0.008, voxel=0.03)
    core = L.plate("body_gem", P(0, 5.35, -0.99), S(0.34, 0.34, 0.1), bevel_width=0.04)
    L.spin(core, P(0, 5.35, -0.99), math.pi / 4)
    a.light("body_glow", core, BRIGHT)
    for layer, (top, long, radius) in enumerate(((4.55, 1.35, 1.35), (3.85, 1.5, 1.0), (3.05, 1.6, 0.66))):
        petals = 9 - layer
        for i in range(petals):
            t = math.tau * (i + 0.5 * (layer % 2)) / petals
            out = (math.cos(t), math.sin(t))
            width = math.tau * radius / petals * 1.25
            across = (-out[1], out[0])

            def at(u, v, r):
                return P(out[0] * r + across[0] * u, v, out[1] * r + across[1] * u)

            drop = long * (1.0 + 0.3 * ((i * 7 + layer) % 3 - 1))
            pts = [at(-width / 2, top, radius * 0.86), at(width / 2, top, radius * 0.86), at(-width / 2, top - drop * 0.5, radius * 1.02), at(width / 2, top - drop * 0.5, radius * 1.02), at(0, top - drop, radius * 0.78)]
            pts += [at(-width / 2, top, radius * 0.72), at(width / 2, top, radius * 0.72), at(0, top - drop * 0.9, radius * 0.68)]
            a.add("body", L.hull(f"body_petal{layer}_{i}", pts), robe if (i + layer) % 2 else under, chips=0.0, grain=0.02, voxel=0.04, smooth=True)
        a.add("body", L.torus(f"body_band{layer}", P(0, top, 0), radius * 0.92, 0.07, 32, 6), gold, chips=0.0, grain=0.006, voxel=0.028, smooth=True)
    a.add("body", L.rod("body_tail", P(0, 3.0, 0), P(0, 0.9, 0), 0.42, 9, tip=0.02), under, chips=0.0, grain=0.02, voxel=0.04, smooth=True)
    for s, arm, chain in ((-1, "armL", "chainL"), (1, "armR", "chainR")):
        a.add(arm, L.rod(f"{arm}_sleeve", P(s * 1.05, 5.7, 0), P(s * 2.35, 5.95, 0), 0.52, 12, tip=0.36), robe, chips=0.0, grain=0.02, voxel=0.045, smooth=True)
        a.add(arm, L.torus(f"{arm}_cuff", P(s * 2.3, 5.95, 0), 0.38, 0.09, 20, 6, axis="X"), gold, chips=0.0, grain=0.006, voxel=0.028, smooth=True)
        # a horn that curves up from the forearm
        pts = ((2.3, 5.9, 0.32), (2.95, 6.55, 0.3), (3.15, 7.45, 0.24), (2.95, 8.3, 0.17), (2.55, 8.85, 0.04))
        for i in range(len(pts) - 1):
            x0, y0, r0 = pts[i]
            x1, y1, r1 = pts[i + 1]
            a.add(arm, L.rod(f"{arm}_horn{i}", P(s * x0, y0, 0), P(s * x1, y1, 0), r0, 8, tip=r1), horn, chips=0.02, grain=0.015, voxel=0.035)
        for i in range(7):
            link = L.torus(f"{chain}_link{i}", P(s * 2.8, 5.95 - i * 0.3, -0.1), 0.17, 0.045, 12, 6, axis="Y" if i % 2 else "X", squash=1.0)
            a.add(chain, link, iron, chips=0.0, grain=0.0, voxel=0.018, smooth=True)
        for i, (y, size) in enumerate(((3.55, 0.95), (2.35, 0.75))):
            a.add(chain, L.bell_solid(f"{chain}_bell{i}", P(s * 2.8, y, -0.1), size), bronze, chips=0.0, grain=0.008, voxel=0.025, smooth=True)
            a.add(chain, L.torus(f"{chain}_lip{i}", P(s * 2.8, y + size * 0.05, -0.1), size * 0.49, size * 0.05, 24, 6), gold, chips=0.0, grain=0.0, voxel=0.018, smooth=True)
            a.light(f"{chain}_glow", L.ellipsoid(f"{chain}_clapper{i}", P(s * 2.8, y - 0.06, -0.1), S(size * 0.34, size * 0.34, size * 0.34), subdiv=2), BRIGHT)
        a.add(chain, L.rod(f"{chain}_cord", P(s * 2.8, 4.2, -0.1), P(s * 2.8, 3.05, -0.1), 0.04, 6), iron, chips=0.0, grain=0.0, voxel=0.018)
    return a


ASSETS = {"pebble": pebble, "sprite": sprite, "sentry": sentry, "stalker": stalker, "warden": warden, "ringer": ringer}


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
                L.render(shots / name, objects, [(28, 12), (180, 10)], size=(800, 800))
    
            print(f"BAKED {name}", flush=True)
        except Exception:
            traceback.print_exc()
            failed.append(name)
    if failed:
        print("FAILED " + " ".join(failed), flush=True)

main()
