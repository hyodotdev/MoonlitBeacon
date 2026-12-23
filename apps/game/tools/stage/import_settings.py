"""Set how Godot imports the pictures of the 3D models: compressed for the graphics chip, with
smaller copies for far away. Run it once after new models arrive, then import again.

    python3 apps/game/tools/stage/import_settings.py apps/game/assets/custom/models
"""

import pathlib
import re
import sys

for path in sorted(pathlib.Path(sys.argv[1]).rglob("*.import")):
    text = path.read_text()
    if 'importer="texture"' not in text:
        continue
    mode = 0 if path.name.startswith("leaves") else 2
    text = re.sub(r"compress/mode=\d", f"compress/mode={mode}", text)
    text = text.replace("mipmaps/generate=false", "mipmaps/generate=true")
    text = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", text)
    path.write_text(text)
