#!/usr/bin/env python3
"""Pack the seven drawn spirits into their runtime sheets.

The masters in ``notes/workflow/muse/art/4-1-0/spirits`` hold one row a view (front, back, side
facing left) and one column a drawing (four movement drawings, hurt, thrown), already cut to the
runtime cell with the soles on one line. A sheet has the facings across (down, up, left, right;
right is left mirrored) and the drawings down.

    node scripts/python.mjs -B apps/game/tools/pack_spirits.py            # write
    node scripts/python.mjs -B apps/game/tools/pack_spirits.py --check    # is it what is here
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageFilter, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_storybook_world import png, same  # noqa: E402

GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME.parents[1] / "notes/workflow/muse/art/4-1-0/spirits"
ART = GAME / "assets/custom/actors/spirits"

SPECIES = ("drifter", "ember", "caster", "weaver", "stalker", "swarm", "wisp")
CELL = 144
ROWS = 6
# Fainter than this is dust from the cutting.
INK = 8
# How far each drawing sits below the line, in sheet pixels.
BOB = (0, -2, 0, 2, 0, 0)
# Flyers hang above it.
LIFT = {"swarm": -6}
# A dark body on dark ground wears a pale edge.
RIM = {"swarm": (214, 204, 255, 190)}


def scrub(art: Image.Image) -> Image.Image:
    out = art.copy()
    out.putalpha(art.getchannel("A").point(lambda v: 0 if v < INK else v))
    return out


def rimmed(cell: Image.Image, colour: tuple[int, int, int, int]) -> Image.Image:
    halo = cell.getchannel("A").filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    rim = Image.new("RGBA", cell.size, colour[:3] + (0,))
    rim.putalpha(halo.point(lambda v: v * colour[3] // 255))
    rim.alpha_composite(cell)
    return scrub(rim)


def bake(name: str) -> bytes:
    master = Image.open(SOURCE / f"{name}.png").convert("RGBA")
    if master.size != (CELL * ROWS, CELL * 3):
        raise SystemExit(f"{name}: the master is {master.size}")
    sheet = Image.new("RGBA", (CELL * 4, CELL * ROWS))
    for facing, view in enumerate((0, 1, 2, 2)):
        for row in range(ROWS):
            cell = scrub(master.crop((row * CELL, view * CELL, (row + 1) * CELL, (view + 1) * CELL)))
            if facing == 3:
                cell = ImageOps.mirror(cell)
            if name in RIM:
                cell = rimmed(cell, RIM[name])
            down = BOB[row] + LIFT.get(name, 0)
            moved = Image.new("RGBA", cell.size)
            moved.paste(cell, (0, down))
            sheet.paste(moved, (facing * CELL, row * CELL))
    return png(sheet)


def main() -> None:
    check = "--check" in sys.argv
    wrong = []
    for name in SPECIES:
        path, data = ART / f"{name}.png", bake(name)
        if not check:
            path.write_bytes(data)
        elif not path.exists() or not same(path, data):
            wrong.append(name)
    print(f"{len(SPECIES)} spirits {'checked' if check else 'baked'}")
    if wrong:
        raise SystemExit("not the baked sheet: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
