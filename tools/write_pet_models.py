#!/usr/bin/env python3
"""Turns tools/pets/pets.json and the uploaded mesh ids into src/shared/Config/PetModels.luau.

    python3 tools/write_pet_models.py ids.json

ids.json: {"fox": {"body_paint": {"mesh": "rbxassetid://..", "texture": "rbxassetid://.."}, ...}}
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCALE = 0.85  # studs in the game per unit modelled


def vector(values):
    return "Vector3.new(%s)" % ", ".join("%.3f" % (v * SCALE) for v in values)


def main():
    manifest = json.loads((ROOT / "tools/pets/pets.json").read_text())
    ids = json.loads(Path(sys.argv[1]).read_text())
    out = [
        "-- Uploaded pet meshes. Written by tools/write_pet_models.py; while a species is missing here",
        "-- the game draws its part-built version from client/Visuals/Pets instead.",
        "-- lift: height of the pet's origin above its feet. pivot: from the parent joint.",
        "-- offset: a mesh's centre from its joint. scale: studs per unit modelled.",
        "return {",
    ]
    for name, pet in manifest.items():
        if name not in ids:
            continue
        out.append("\t%s = { lift = %.3f, scale = %g, joints = {" % (name, pet["lift"] * SCALE, SCALE))
        for joint in pet["joints"]:
            parent = '"%s"' % joint["parent"] if joint["parent"] else "nil"
            out.append('\t\t{ name = "%s", parent = %s, pivot = %s, meshes = {' % (joint["name"], parent, vector(joint["pivot"])))
            for mesh in joint["meshes"]:
                found = ids[name][mesh["key"]]
                extra = ""
                if "color" in mesh:
                    extra += ", color = Color3.fromRGB(%d, %d, %d), glow = true" % tuple(mesh["color"])
                    if mesh["light"]:
                        extra += ", light = true"
                else:
                    extra += ', texture = "%s"' % found["texture"]
                out.append('\t\t\t{ key = "%s", mesh = "%s", size = %s, offset = %s%s },' % (mesh["key"], found["mesh"], vector(mesh["size"]), vector(mesh["offset"]), extra))
            out.append("\t\t} },")
        out.append("\t} },")
    out.append("}")
    (ROOT / "src/shared/Config/PetModels.luau").write_text("\n".join(out) + "\n")
    print("wrote", sum(1 for name in manifest if name in ids), "pets")


main()
