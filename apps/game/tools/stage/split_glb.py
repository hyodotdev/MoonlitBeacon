"""Take the pictures out of GLB files and lay them beside the models under clean names.

Godot can then compress each picture for the graphics chip of a phone, which it cannot do for a
picture inside a model. No third-party packages.

    python3 apps/game/tools/stage/split_glb.py <folder of GLB files> apps/game/assets/custom/models

`hero_warden.glb` becomes `heroes/warden.glb`, `heroes/warden.jpg` and `heroes/warden_weapon.jpg`;
`mob_*` goes to `spirits`, `guard_*` to `guardians`, `w_*` is skipped (the heroes hold them) and
everything else goes to `props`.
"""

import json
import pathlib
import struct
import sys

FOLDERS = {"hero_": "heroes", "mob_": "spirits", "guard_": "guardians"}


def split(source, target):
    data = source.read_bytes()
    if data[:4] != b"glTF":
        raise SystemExit(f"{source} is not a GLB file")
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    blob = data[20 + size + 8:]
    views = doc["bufferViews"]
    textures = doc.get("textures", [])
    pictures = set()
    for material in doc.get("materials", []):
        paint = material.get("pbrMetallicRoughness", {}).pop("baseColorTexture", None)
        if paint is None:
            continue
        view = doc["images"][textures[paint["index"]]["source"]]["bufferView"]
        name = target.stem + ("_weapon" if material["name"].startswith("w_") else "") + ".jpg"
        start = views[view].get("byteOffset", 0)
        (target.parent / name).write_bytes(blob[start:start + views[view]["byteLength"]])
        pictures.add(view)
    for key in ("images", "textures", "samplers"):
        doc.pop(key, None)
    kept, moved, out = [], {}, bytearray()
    for index, view in enumerate(views):
        if index in pictures:
            continue
        start = view.get("byteOffset", 0)
        moved[index] = len(kept)
        chunk = blob[start:start + view["byteLength"]]
        view["byteOffset"] = len(out)
        out += chunk + b"\0" * (-len(chunk) % 4)
        kept.append(view)
    doc["bufferViews"] = kept
    for accessor in doc["accessors"]:
        if "bufferView" in accessor:
            accessor["bufferView"] = moved[accessor["bufferView"]]
    doc["buffers"] = [{"byteLength": len(out)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    target.write_bytes(
        struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out))
        + struct.pack("<I4s", len(text), b"JSON") + text
        + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))


def main():
    source, target = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    for model in sorted(source.glob("*.glb")):
        if model.name.startswith("w_"):
            continue
        folder, name = "props", model.name
        for prefix, home in FOLDERS.items():
            if name.startswith(prefix):
                folder, name = home, name[len(prefix):]
        (target / folder).mkdir(parents=True, exist_ok=True)
        split(model, target / folder / name)


if __name__ == "__main__":
    main()
