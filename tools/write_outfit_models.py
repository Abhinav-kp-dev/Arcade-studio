#!/usr/bin/env python3
"""Turns tools/outfits/outfits.json and the uploaded mesh ids into
src/shared/Config/OutfitMeshes.luau.

    python3 tools/write_outfit_models.py ids.json

ids.json: {"rags": {"UpperTorso_poncho": {"mesh": "rbxassetid://..", "texture": "rbxassetid://.."}, ...}}
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def vector(values):
    return "Vector3.new(%s)" % ", ".join("%.3f" % v for v in values)


def main():
    manifest = json.loads((ROOT / "tools/outfits/outfits.json").read_text())
    ids = json.loads(Path(sys.argv[1]).read_text())
    out = [
        "-- Uploaded outfit meshes. Written by tools/write_outfit_models.py; while an outfit is missing",
        "-- here the game draws its part-built version from Shared/OutfitModels instead.",
        "-- size and offset are on a standard blocky R15 segment. swing: how a hanging piece moves.",
        "return {",
    ]
    done = 0
    for name, outfit in manifest.items():
        # An outfit is only switched over when every one of its meshes is there.
        if name not in ids or any(mesh["key"] not in ids[name] for mesh in outfit["meshes"]):
            continue
        done += 1
        out.append("\t%s = {" % name)
        for mesh in outfit["meshes"]:
            found = ids[name][mesh["key"]]
            swing = ""
            if "swing" in mesh:
                s = mesh["swing"]
                swing = ", swing = { hinge = %s, heavy = %g, amount = %g, side = %g }" % (vector(s["hinge"]), s["heavy"], s["amount"], s["side"])
            # A glowing mesh takes a colour of its own; metal keeps the palette but shines a little.
            if "color" in mesh:
                look = "color = Color3.fromRGB(%d, %d, %d)" % tuple(mesh["color"])
            else:
                look = 'texture = "%s"' % found["texture"]
                if "material" in mesh:
                    look += ', material = "%s"' % mesh["material"]
            out.append('\t\t{ key = "%s", segment = "%s", mesh = "%s", %s, size = %s, offset = %s%s },' % (
                mesh["key"], mesh["segment"], found["mesh"], look, vector(mesh["size"]), vector(mesh["offset"]), swing))
        out.append("\t},")
    out.append("}")
    (ROOT / "src/shared/Config/OutfitMeshes.luau").write_text("\n".join(out) + "\n")
    print("wrote", done, "outfits")


main()
