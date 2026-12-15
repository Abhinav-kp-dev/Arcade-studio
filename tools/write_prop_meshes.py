"""Writes src/shared/Config/PropMeshes.luau from the manifests in tools/props and tools/fountain, with the uploaded
asset ids from tools/prop_ids.json ({"streetlamp": "123", "fountain": "456"}) where there are any. Without an id (or a
hand import into ServerStorage.PropImports) the game draws its part-built version.

    python3 tools/write_prop_meshes.py
"""
import json
from pathlib import Path

root = Path(__file__).resolve().parent
manifest = {}
for folder in ("props", "fountain"):  # tools/props/*.json, tools/fountain/*.json (stem = prop name)
    for p in sorted((root / folder).glob("*.json")):
        manifest[p.stem] = json.loads(p.read_text())
if not manifest:
    raise SystemExit("no manifests in tools/props or tools/fountain: run tools/make_street_lantern.py first")
ids_file = root / "prop_ids.json"
ids = json.loads(ids_file.read_text()) if ids_file.exists() else {}


def vec(v):
    return f"Vector3.new({v[0]}, {v[1]}, {v[2]})"


lines = [
    "-- Sculpted props for the town (tools/make_street_lantern.py, baked PBR maps inside). Written by",
    "-- tools/write_prop_meshes.py. center and size are in the model's own space, origin on the ground.",
    "return {",
]
for name, data in manifest.items():
    asset = f"asset = {int(ids[name])}, " if name in ids else ""
    lines.append(f"\t{name} = {{ {asset}meshes = {{")
    for m in data["meshes"]:
        glow = m.get("glow")
        extra = f", glow = Color3.fromRGB({glow[0]}, {glow[1]}, {glow[2]})" if glow else ""
        lines.append(f'\t\t{{ name = "{m["name"]}", center = {vec(m["center"])}, size = {vec(m["size"])}{extra} }},')
    lines.append("\t} },")
lines.append("}")
(root.parent / "src" / "shared" / "Config" / "PropMeshes.luau").write_text("\n".join(lines) + "\n")
print("wrote", len(manifest), "props")
