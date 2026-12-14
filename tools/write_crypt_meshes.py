"""Writes src/shared/Config/CryptMeshes.luau from the manifests in tools/crypt, with the uploaded
asset ids from tools/crypt_ids.json ({"pebble": "123", ...}) where there are any.

A model with no id is still listed, so that one brought in by hand (Studio's 3D Importer, into
ServerStorage.CryptImports) is picked up. With neither, the game draws its part-built version.

    python3 tools/write_crypt_meshes.py
"""
import json
from pathlib import Path

root = Path(__file__).resolve().parent
manifest = {}
for path in sorted((root / "crypt").glob("*.json"), key=lambda p: (p.name != "crypt.json", p.name)):
    if path.name == "crypt.json":
        manifest.update(json.loads(path.read_text()))
    else:
        manifest[path.stem] = json.loads(path.read_text())
if not manifest:
    raise SystemExit("no manifests in tools/crypt: run the make_crypt_*.py scripts first")
ids_file = root / "crypt_ids.json"
ids = json.loads(ids_file.read_text()) if ids_file.exists() else {}


def vec(v):
    return f"Vector3.new({v[0]}, {v[1]}, {v[2]})"


lines = [
    "-- The sculpted crypt models (tools/make_crypt_*.py, baked PBR maps inside). Written by",
    "-- tools/write_crypt_meshes.py. A model is used once it has an asset id here or has been brought",
    "-- into ServerStorage.CryptImports; until then it is drawn part-built.",
    "-- center and size are in the model's own space: origin at the base, front towards -Z.",
    "return {",
]
written = 0
for name in sorted(manifest):
    asset = f"asset = {int(ids[name])}, " if name in ids else ""
    lines.append(f"\t{name} = {{ {asset}meshes = {{")
    for m in manifest[name]["meshes"]:
        glow = m.get("glow")
        extra = f", glow = Color3.fromRGB({glow[0]}, {glow[1]}, {glow[2]})" if glow else ""
        lines.append(f'\t\t{{ name = "{m["name"]}", center = {vec(m["center"])}, size = {vec(m["size"])}{extra} }},')
    lines.append("\t} },")
    written += 1
lines.append("}")
(root.parent / "src" / "shared" / "Config" / "CryptMeshes.luau").write_text("\n".join(lines) + "\n")
print("wrote", written, "models")
