"""Shared Blender tools for the crypt's assets: faceted rock, crystals, texture baking, export and
preview renders. Units are studs. Everything is built facing -Y (Blender's front view), which
the game sees as -Z: Roblox (x, y, z) = Blender (-x, z, y).

Each asset is a set of named meshes. Textured ones share one baked atlas (colour, roughness,
metalness, normal); glow ones are a flat colour and become Neon in the game.
"""
import json
import math
import random
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

TAU = math.tau


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.device = "CPU"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "METAL"
        prefs.get_devices()
        for device in prefs.devices:
            device.use = True
        scene.cycles.device = "GPU"
    except (TypeError, RuntimeError):
        pass


def lin(c):
    """An sRGB 0-255 colour as linear floats."""
    def one(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (one(c[0]), one(c[1]), one(c[2]), 1.0)


def obj_from_bm(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def select_only(objects, active=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = active or objects[0]


def apply_modifiers(o):
    select_only([o])
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def join(objects, name):
    select_only(objects)
    if len(objects) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


# ---------------------------------------------------------------- shapes

def hull(name, points):
    bm = bmesh.new()
    verts = [bm.verts.new(p) for p in points]
    result = bmesh.ops.convex_hull(bm, input=verts)
    inside = [g for g in result["geom_interior"] + result["geom_unused"] if isinstance(g, bmesh.types.BMVert)]
    if inside:
        bmesh.ops.delete(bm, geom=list(set(inside)), context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # merge facets that are all but flat into one another, so rock breaks in broad planes
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(11), verts=bm.verts, edges=bm.edges)
    return obj_from_bm(name, bm)


def rock(name, centre, size, seed, points=34, rough=0.16, turn=(0, 0, 0), block=2.4):
    """A broken boulder filling roughly `size`, centred on `centre`. `block` above 2 squares it."""
    rng = random.Random(seed)
    rot = Matrix.Rotation(turn[2], 3, "Z") @ Matrix.Rotation(turn[1], 3, "Y") @ Matrix.Rotation(turn[0], 3, "X")
    pts = []
    golden = math.pi * (3 - math.sqrt(5))
    for i in range(points):
        z = 1 - 2 * (i + 0.5) / points
        r = math.sqrt(1 - z * z)
        a = golden * i + rng.uniform(-0.35, 0.35)
        d = [math.cos(a) * r, math.sin(a) * r, z]
        scale = sum(abs(v) ** block for v in d) ** (-1 / block)
        jitter = 1 + rng.uniform(-rough, rough * 0.6)
        p = Vector((d[0] * size[0] / 2, d[1] * size[1] / 2, d[2] * size[2] / 2)) * scale * jitter
        pts.append(rot @ p + Vector(centre))
    return hull(name, pts)


def crystal(name, base, direction, width, height, sides=6, seed=0, tip=0.3):
    """A cut crystal: a tapering prism of `sides` faces with a point, standing on `base`."""
    rng = random.Random(seed)
    up = Vector(direction).normalized()
    side = up.orthogonal().normalized()
    other = up.cross(side)
    bm = bmesh.new()

    def ring(along, radius):
        out = []
        for i in range(sides):
            a = TAU * i / sides
            r = radius * (1 + rng.uniform(-0.1, 0.1))
            out.append(bm.verts.new(Vector(base) + up * along + (side * math.cos(a) + other * math.sin(a)) * r))
        return out

    low = ring(0, width / 2)
    high = ring(height * (1 - tip), width / 2 * 0.86)
    point = bm.verts.new(Vector(base) + up * height + side * rng.uniform(-0.08, 0.08) * width)
    foot = bm.verts.new(Vector(base) - up * height * 0.06)
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((low[i], low[j], high[j], high[i]))
        bm.faces.new((high[i], high[j], point))
        bm.faces.new((low[j], low[i], foot))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(name, bm)


def ellipsoid(name, centre, size, subdiv=3, turn=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1)
    rot = Matrix.Rotation(turn[2], 3, "Z") @ Matrix.Rotation(turn[1], 3, "Y") @ Matrix.Rotation(turn[0], 3, "X")
    for v in bm.verts:
        v.co = rot @ Vector((v.co.x * size[0] / 2, v.co.y * size[1] / 2, v.co.z * size[2] / 2)) + Vector(centre)
    return obj_from_bm(name, bm)


def carve(target, cutter):
    """Cuts `cutter` out of `target` (for sockets and mouths), then removes the cutter."""
    m = target.modifiers.new("carve", "BOOLEAN")
    m.operation = "DIFFERENCE"
    m.object = cutter
    m.solver = "EXACT"
    apply_modifiers(target)
    bpy.data.objects.remove(cutter, do_unlink=True)


def bevel(o, width, segments=1):
    m = o.modifiers.new("bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    m.angle_limit = math.radians(24)
    m.harden_normals = False
    apply_modifiers(o)


def detailed(o, grain=0.05, chips=0.09, voxel=0.06, seed=0):
    """The high-detail copy that the normal and colour maps are baked from."""
    high = o.copy()
    high.data = o.data.copy()
    high.name = o.name + "_high"
    bpy.context.scene.collection.objects.link(high)
    r = high.modifiers.new("remesh", "REMESH")
    r.mode = "VOXEL"
    r.voxel_size = voxel
    apply_modifiers(high)
    for kind, scale, strength in (("VORONOI", 0.55, chips), ("CLOUDS", 0.22, grain)):
        if strength <= 0:  # Blender refuses to apply a modifier that does nothing
            continue
        tex = bpy.data.textures.new(f"{kind}{seed}", kind)
        tex.noise_scale = scale
        d = high.modifiers.new(kind, "DISPLACE")
        d.texture = tex
        d.strength = strength
        d.mid_level = 0.5
    apply_modifiers(high)
    for p in high.data.polygons:
        p.use_smooth = True
    return high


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
    return hull(name, pts)


def spin(o, centre, angle, axis="Y"):
    """Turns an object's shape about `centre`."""
    o.data.transform(Matrix.Translation(Vector(centre)) @ Matrix.Rotation(angle, 4, axis) @ Matrix.Translation(-Vector(centre)))
    return o


def plate(name, centre, size, taper=1.0, depth_taper=None, lean=(0, 0, 0), bevel_width=0.14):
    """An armour plate or cut slab: a box whose top is `taper` times as wide as its foot."""
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    dt = taper if depth_taper is None else depth_taper
    pts = [(x * sx, y * sy, -sz) for x in (-1, 1) for y in (-1, 1)] + [(x * sx * taper, y * sy * dt, sz) for x in (-1, 1) for y in (-1, 1)]
    rot = Matrix.Rotation(lean[2], 3, "Z") @ Matrix.Rotation(lean[1], 3, "Y") @ Matrix.Rotation(lean[0], 3, "X")
    o = hull(name, [rot @ Vector(p) + Vector(centre) for p in pts])
    bevel(o, min(bevel_width, min(size) * 0.3), 2)
    return o


def rod(name, start, end, radius, sides=10, tip=None):
    start, end = Vector(start), Vector(end)
    along = end - start
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=radius, radius2=radius if tip is None else tip, depth=along.length)
    bm.transform(Matrix.Translation((start + end) / 2) @ along.to_track_quat("Z", "Y").to_matrix().to_4x4())
    return obj_from_bm(name, bm)


def torus(name, centre, radius, thick, segments=24, sides=8, axis="Z", squash=1.0):
    bm = bmesh.new()
    rings = []
    for i in range(segments):
        a = TAU * i / segments
        ring = []
        for j in range(sides):
            b = TAU * j / sides
            r = radius + thick * math.cos(b)
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a) * squash, thick * math.sin(b))))
        rings.append(ring)
    for i in range(segments):
        for j in range(sides):
            bm.faces.new((rings[i][j], rings[(i + 1) % segments][j], rings[(i + 1) % segments][(j + 1) % sides], rings[i][(j + 1) % sides]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    turn = {"Z": Matrix.Identity(4), "Y": Matrix.Rotation(math.pi / 2, 4, "X"), "X": Matrix.Rotation(math.pi / 2, 4, "Y")}[axis]
    bm.transform(Matrix.Translation(Vector(centre)) @ turn)
    return obj_from_bm(name, bm)


def lathe(name, centre, profile, segments=28):
    """A turned shape (bells, drums, bowls). `profile` is (radius, height) from the bottom up."""
    bm = bmesh.new()
    rings = []
    for radius, z in profile:
        rings.append([bm.verts.new((radius * math.cos(TAU * i / segments), radius * math.sin(TAU * i / segments), z)) for i in range(segments)])
    for a, b in zip(rings, rings[1:]):
        for i in range(segments):
            j = (i + 1) % segments
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.transform(Matrix.Translation(Vector(centre)))
    return obj_from_bm(name, bm)


def bell_solid(name, centre, size):
    """A bell, `size` across at the mouth, its mouth at centre."""
    k = size / 2
    return lathe(name, centre, [(0.86 * k, 0.04 * k), (1.0 * k, 0.0), (0.99 * k, 0.13 * k), (0.8 * k, 0.3 * k), (0.66 * k, 0.62 * k), (0.62 * k, 1.05 * k), (0.54 * k, 1.34 * k), (0.34 * k, 1.52 * k), (0.12 * k, 1.58 * k)])


def cloth(name, x0, x1, top, low, fold, thick=0.1, y=0.0, rows=36, per=5):
    """A sheet hanging in folds: `low(x)` is its foot, `fold(x, z)` how far it ripples in depth."""
    bm = bmesh.new()
    nx = max(2, int((x1 - x0) * per))
    front, back = [], []
    for j in range(rows + 1):
        fr, bk = [], []
        for i in range(nx + 1):
            x = x0 + (x1 - x0) * i / nx
            z = top + (low(x) - top) * j / rows
            d = y + fold(x, z)
            fr.append(bm.verts.new((x, d - thick / 2, z)))
            bk.append(bm.verts.new((x, d + thick / 2, z)))
        front.append(fr)
        back.append(bk)
    for j in range(rows):
        for i in range(nx):
            bm.faces.new((front[j][i], front[j + 1][i], front[j + 1][i + 1], front[j][i + 1]))
            bm.faces.new((back[j][i], back[j][i + 1], back[j + 1][i + 1], back[j + 1][i]))
    for i in range(nx):
        for j, flip in ((0, False), (rows, True)):
            quad = (front[j][i], front[j][i + 1], back[j][i + 1], back[j][i])
            bm.faces.new(quad[::-1] if flip else quad)
    for j in range(rows):
        for i, flip in ((0, True), (nx, False)):
            quad = (front[j][i], front[j + 1][i], back[j + 1][i], back[j][i])
            bm.faces.new(quad[::-1] if flip else quad)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(name, bm)


def facets(o, name):
    """Splits a cut stone into two meshes of alternating faces, so two shades of glow show its cut."""
    other = o.copy()
    other.data = o.data.copy()
    other.name = name
    bpy.context.scene.collection.objects.link(other)
    order = sorted(range(len(o.data.polygons)), key=lambda i: (round(o.data.polygons[i].normal.z, 2), math.atan2(o.data.polygons[i].normal.y, o.data.polygons[i].normal.x)))
    odd = {i for n, i in enumerate(order) if n % 2}
    for obj, drop in ((o, odd), (other, set(range(len(order))) - odd)):
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in drop], context="FACES")
        bm.to_mesh(obj.data)
        bm.free()
    return o, other


# ---------------------------------------------------------------- materials baked from

def source_material(name, base, rough=0.9, metal=0.0, vary=0.22, cracks=0.8, moss=None, moss_from=0.55, bump=0.45, edge=1.35, grain=14.0, weave=0.0, crack_scale=1.15):
    """A procedural material on a high-detail mesh: mottling, worn edges, cracks and moss."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nodes, link = nt.nodes, nt.links.new
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Metallic"].default_value = 0.0
    geo = nodes.new("ShaderNodeNewGeometry")

    def noise(scale, detail=4.0):
        n = nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        link(geo.outputs["Position"], n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(socket, stops):
        r = nodes.new("ShaderNodeValToRGB")
        el = r.color_ramp.elements
        while len(el) < len(stops):
            el.new(0.5)
        for e, (pos, col) in zip(el, stops):
            e.position, e.color = pos, col
        link(socket, r.inputs["Fac"])
        return r.outputs["Color"]

    def mix(a, b, factor, kind="MIX"):
        m = nodes.new("ShaderNodeMix")
        m.data_type = "RGBA"
        m.blend_type = kind
        for socket, value in ((m.inputs[0], factor), (m.inputs[6], a), (m.inputs[7], b)):
            if hasattr(value, "is_output"):
                link(value, socket)
            else:
                socket.default_value = value
        return m.outputs[2]

    def scaled(c, k):
        return (min(c[0] * k, 1), min(c[1] * k, 1), min(c[2] * k, 1), 1)

    full = lin(base)
    colour = ramp(noise(1.6, 6.0), [(0.32, scaled(full, 1 - vary)), (0.5, full), (0.7, scaled(full, 1 + vary))])
    colour = mix(colour, ramp(noise(grain, 2.0), [(0.38, (0.78, 0.78, 0.82, 1)), (0.56, (1, 1, 1, 1)), (0.72, (1.14, 1.12, 1.08, 1))]), 1.0, "MULTIPLY")
    # worn, paler edges
    wear = ramp(geo.outputs["Pointiness"], [(0.5, (0, 0, 0, 1)), (0.6, (1, 1, 1, 1))])
    colour = mix(colour, scaled(full, edge), wear)
    # cracks: thin dark seams
    vor = nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = crack_scale
    warp = nodes.new("ShaderNodeVectorMath")
    warp.operation = "ADD"
    link(geo.outputs["Position"], warp.inputs[0])
    wobble = nodes.new("ShaderNodeTexNoise")
    wobble.inputs["Scale"].default_value = 2.6
    link(geo.outputs["Position"], wobble.inputs["Vector"])
    link(wobble.outputs["Color"], warp.inputs[1])
    link(warp.outputs["Vector"], vor.inputs["Vector"])
    seam = ramp(vor.outputs["Distance"], [(0.0, (1, 1, 1, 1)), (0.055, (0, 0, 0, 1))])
    broken = ramp(noise(0.9), [(0.4, (0, 0, 0, 1)), (0.54, (cracks, cracks, cracks, 1))])
    seam = mix(seam, broken, 1.0, "MULTIPLY")
    colour = mix(colour, scaled(full, 0.22), seam)
    roughness = rough
    if moss:
        green = lin(moss)
        sep = nodes.new("ShaderNodeSeparateXYZ")
        link(geo.outputs["Normal"], sep.inputs[0])
        upward = ramp(sep.outputs["Z"], [(moss_from, (0, 0, 0, 1)), (min(moss_from + 0.18, 1), (1, 1, 1, 1))])
        patches = ramp(noise(1.1, 8.0), [(0.47, (0, 0, 0, 1)), (0.55, (1, 1, 1, 1))])
        cover = mix(upward, patches, 1.0, "MULTIPLY")
        fuzz = ramp(noise(11.0, 2.0), [(0.3, scaled(green, 0.7)), (0.55, green), (0.75, scaled(green, 1.45))])
        colour = mix(colour, fuzz, cover)
    link(colour, bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    if roughness > 0.3:
        r = ramp(noise(3.0), [(0.3, (roughness - 0.14,) * 3 + (1,)), (0.7, (min(roughness + 0.08, 1),) * 3 + (1,))])
        link(r, bsdf.inputs["Roughness"])
    # fine relief in the normal map
    height = nodes.new("ShaderNodeMath")
    height.operation = "SUBTRACT"
    link(noise(grain * 0.55, 8.0), height.inputs[0])
    link(seam, height.inputs[1])
    if weave > 0:
        wave = nodes.new("ShaderNodeTexWave")
        wave.inputs["Scale"].default_value = 9.0
        wave.inputs["Distortion"].default_value = weave
        link(geo.outputs["Position"], wave.inputs["Vector"])
        both = nodes.new("ShaderNodeMath")
        link(height.outputs[0], both.inputs[0])
        link(wave.outputs["Fac"], both.inputs[1])
        height = both
    b = nodes.new("ShaderNodeBump")
    b.inputs["Strength"].default_value = bump
    b.inputs["Distance"].default_value = 0.12
    link(height.outputs[0], b.inputs["Height"])
    link(b.outputs["Normal"], bsdf.inputs["Normal"])
    mat["metal"] = metal
    return mat


def flat_material(name, colour, emit=2.2):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = lin(colour)
    bsdf.inputs["Emission Color"].default_value = lin(colour)
    bsdf.inputs["Emission Strength"].default_value = emit
    bsdf.inputs["Roughness"].default_value = 0.4
    return mat


# ---------------------------------------------------------------- an asset

class Asset:
    def __init__(self, name, size=1024):
        self.name = name
        self.size = size
        self.textured = {}  # mesh name -> list of (low, high)
        self.glow = {}  # mesh name -> (colour, [objects])

    def add(self, mesh, low, material, chips=0.09, grain=0.05, voxel=0.06, smooth=False, unseen=None):
        """A textured piece of mesh `mesh`: `low` is what ships, detail is baked from a copy.
        `unseen` is a direction the game never looks from: faces turned that way are not shipped."""
        high = detailed(low, grain=grain, chips=chips, voxel=voxel, seed=len(self.textured))
        if unseen:
            bm = bmesh.new()
            bm.from_mesh(low.data)
            bm.normal_update()
            away = Vector(unseen)
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.dot(away) > 0.7], context="FACES")
            bm.to_mesh(low.data)
            bm.free()
        high.data.materials.clear()
        high.data.materials.append(material)
        low.data.materials.clear()
        for p in low.data.polygons:
            p.use_smooth = smooth
        self.textured.setdefault(mesh, []).append((low, high))
        return low

    def light(self, mesh, obj, colour):
        obj.data.materials.clear()
        obj.data.materials.append(flat_material(f"{self.name}_{mesh}", colour))
        self.glow.setdefault(mesh, (colour, []))[1].append(obj)
        return obj

    # ---- baking

    def build(self, out: Path):
        out.mkdir(parents=True, exist_ok=True)
        lows, highs, metals = {}, {}, {}
        for mesh, pairs in self.textured.items():
            metals[mesh] = pairs[0][1].data.materials[0]["metal"]
            highs[mesh] = [h for _, h in pairs]
            lows[mesh] = join([l for l, _ in pairs], mesh)
        everything = list(lows.values())
        select_only(everything)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.006, area_weight=0.0)
        bpy.ops.object.mode_set(mode="OBJECT")

        images = {}
        for key, space, fill in (("color", "sRGB", (0.3, 0.27, 0.36, 1)), ("rough", "Non-Color", (0.9, 0.9, 0.9, 1)), ("normal", "Non-Color", (0.5, 0.5, 1, 1)), ("ao", "Non-Color", (1, 1, 1, 1))):
            img = bpy.data.images.new(f"{self.name}_{key}", self.size, self.size, alpha=False)
            img.colorspace_settings.name = space
            img.generated_color = fill
            images[key] = img

        bake_mat = bpy.data.materials.new(f"{self.name}_bake")
        bake_mat.use_nodes = True
        node = bake_mat.node_tree.nodes.new("ShaderNodeTexImage")
        bake_mat.node_tree.nodes.active = node
        for o in everything:
            o.data.materials.clear()
            o.data.materials.append(bake_mat)

        scene = bpy.context.scene
        bake = scene.render.bake
        bake.margin = 6
        bake.use_clear = False
        all_objects = list(scene.collection.objects)
        for mesh, low in lows.items():
            visible = set(highs[mesh]) | {low}
            for o in all_objects:
                o.hide_render = o not in visible
            select_only(highs[mesh] + [low], low)
            for key, kind, extra, samples in (
                ("color", "DIFFUSE", {"pass_filter": {"COLOR"}}, 4),
                ("rough", "ROUGHNESS", {}, 1),
                ("normal", "NORMAL", {}, 4),
                ("ao", "AO", {}, 16),
            ):
                node.image = images[key]
                scene.cycles.samples = samples
                bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.2, max_ray_distance=0.45, **extra)
            print("baked", mesh, flush=True)
        for o in all_objects:
            o.hide_render = False

        def pixels(img):
            buf = np.empty(self.size * self.size * 4, dtype=np.float32)
            img.pixels.foreach_get(buf)
            return buf.reshape(self.size, self.size, 4)

        def save(name, data, space):
            img = bpy.data.images.new(name, self.size, self.size, alpha=False)
            img.colorspace_settings.name = space
            img.pixels.foreach_set(np.ascontiguousarray(data, dtype=np.float32).ravel())
            img.filepath_raw = str(out / f"{name}.png")
            img.file_format = "PNG"
            img.save()
            return img

        colour, ao = pixels(images["color"]), pixels(images["ao"])
        shade = np.clip(0.42 + 0.58 * ao[:, :, :3], 0, 1)
        colour[:, :, :3] *= shade  # depth in the crevices, whatever the lighting
        colour[:, :, 3] = 1
        final_colour = save(f"{self.name}_color", colour, "sRGB")
        normal = save(f"{self.name}_normal", pixels(images["normal"]), "Non-Color")
        orm = np.ones((self.size, self.size, 4), dtype=np.float32)
        orm[:, :, 0] = ao[:, :, 0]
        orm[:, :, 1] = pixels(images["rough"])[:, :, 0]
        orm[:, :, 2] = 0
        # metal pieces: painted into the blue channel over their own islands
        for mesh, low in lows.items():
            if metals[mesh] > 0:
                orm[:, :, 2][island_mask(low, self.size)] = metals[mesh]
        orm_image = save(f"{self.name}_orm", orm, "Non-Color")

        final = bpy.data.materials.new(f"{self.name}_pbr")
        final.use_nodes = True
        nt = final.node_tree
        bsdf = nt.nodes["Principled BSDF"]

        def tex(img):
            n = nt.nodes.new("ShaderNodeTexImage")
            n.image = img
            return n

        nt.links.new(tex(final_colour).outputs["Color"], bsdf.inputs["Base Color"])
        split = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(tex(orm_image).outputs["Color"], split.inputs["Color"])
        nt.links.new(split.outputs["Green"], bsdf.inputs["Roughness"])
        nt.links.new(split.outputs["Blue"], bsdf.inputs["Metallic"])
        bumps = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tex(normal).outputs["Color"], bumps.inputs["Color"])
        nt.links.new(bumps.outputs["Normal"], bsdf.inputs["Normal"])
        for mesh, low in lows.items():
            low.data.materials.clear()
            low.data.materials.append(final)
        for hs in highs.values():
            for h in hs:
                bpy.data.objects.remove(h, do_unlink=True)

        glows = {mesh: join(objs, mesh) for mesh, (_, objs) in self.glow.items()}
        return self.write(out, lows, glows)

    def write(self, out, lows, glows):
        meshes = []
        for mesh, o in list(lows.items()) + list(glows.items()):
            select_only([o])
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            pts = [v.co for v in o.data.vertices]
            lo = Vector(tuple(min(p[i] for p in pts) for i in range(3)))
            hi = Vector(tuple(max(p[i] for p in pts) for i in range(3)))
            c, s = (lo + hi) / 2, hi - lo
            o.data.calc_loop_triangles()
            info = {
                "name": mesh,
                "center": [round(-c.x, 4), round(c.z, 4), round(c.y, 4)],
                "size": [round(s.x, 4), round(s.z, 4), round(s.y, 4)],
                "tris": len(o.data.loop_triangles),
            }
            if mesh in glows:
                info["glow"] = list(self.glow[mesh][0])
            meshes.append(info)
        objects = list(lows.values()) + list(glows.values())
        select_only(objects)
        bpy.ops.export_scene.gltf(filepath=str(out / f"{self.name}.glb"), export_format="GLB", use_selection=True, export_yup=True, export_image_format="AUTO")
        (out / f"{self.name}.json").write_text(json.dumps({"meshes": meshes}, indent=1))
        print(self.name, "triangles", sum(m["tris"] for m in meshes), flush=True)
        return objects


def island_mask(o, size):
    """Which texels of the atlas belong to object `o`."""
    mask = np.zeros((size, size), dtype=bool)
    uv = o.data.uv_layers.active.data
    o.data.calc_loop_triangles()
    for tri in o.data.loop_triangles:
        p = [np.array(uv[i].uv) * size for i in tri.loops]
        lo = np.floor(np.minimum.reduce(p) - 2).astype(int).clip(0, size - 1)
        hi = np.ceil(np.maximum.reduce(p) + 2).astype(int).clip(0, size - 1)
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1) + 0.5, np.arange(lo[1], hi[1] + 1) + 0.5)
        a, b, c = p
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9:
            continue
        u = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / d
        v = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / d
        inside = (u >= -0.05) & (v >= -0.05) & (u + v <= 1.05)
        mask[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1] |= inside
    return mask


# ---------------------------------------------------------------- preview

def render(path: Path, objects, views, size=(900, 900), ground=True):
    scene = bpy.context.scene
    pts = [o.matrix_world @ Vector(c) for o in objects for c in o.bound_box]
    lo = Vector(tuple(min(p[i] for p in pts) for i in range(3)))
    hi = Vector(tuple(max(p[i] for p in pts) for i in range(3)))
    mid = (lo + hi) / 2
    reach = max(hi - lo)
    world = bpy.data.worlds.new("studio")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.055, 0.045, 0.085, 1)
    bg.inputs["Strength"].default_value = 1.0

    def sun(energy, colour, rx, rz):
        light = bpy.data.lights.new("sun", "SUN")
        light.energy, light.color, light.angle = energy, colour, 0.3
        o = bpy.data.objects.new("sun", light)
        o.rotation_euler = (rx, 0, rz)
        scene.collection.objects.link(o)

    sun(3.6, (1.0, 0.9, 0.76), math.radians(48), math.radians(-35))
    sun(1.5, (0.66, 0.6, 1.0), math.radians(60), math.radians(70))
    sun(2.2, (0.8, 0.7, 1.0), math.radians(55), math.radians(180))
    if ground:
        bm = bmesh.new()
        bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=reach * 3)
        floor = obj_from_bm("ground", bm)
        floor.location.z = lo.z - 0.01
        m = bpy.data.materials.new("ground")
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin((78, 68, 96))
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
        floor.data.materials.append(m)
    cam = bpy.data.cameras.new("cam")
    cam.lens = 70
    eye = bpy.data.objects.new("cam", cam)
    scene.collection.objects.link(eye)
    scene.camera = eye
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    for i, (yaw, pitch) in enumerate(views):
        a, b = math.radians(yaw), math.radians(pitch)
        direction = Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
        eye.location = mid + direction * reach * 2.55
        eye.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(path.with_name(f"{path.name}_{i}.png"))
        bpy.ops.render.render(write_still=True)
