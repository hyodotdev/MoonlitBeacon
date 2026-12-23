#!/usr/bin/env python3
"""Put pictures side by side on one board, to be looked at together.

    node scripts/python.mjs -B apps/game/tools/board.py <out.png> <columns> <picture…>

Pictures with holes are laid on a dusky blue, so a light edge or a grey fringe is seen.
"""
import sys
from pathlib import Path

from PIL import Image

BACK = (70, 90, 140, 255)
WIDE = 2000


def main() -> None:
    out, columns, names = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
    pictures = []
    for name in names:
        picture = Image.open(name).convert("RGBA")
        page = Image.new("RGBA", picture.size, BACK)
        page.alpha_composite(picture)
        pictures.append(page.convert("RGB"))
    width = max(p.width for p in pictures)
    height = max(p.height for p in pictures)
    ratio = min(1.0, WIDE / (width * columns))
    cell = (int(width * ratio), int(height * ratio))
    rows = -(-len(pictures) // columns)
    board = Image.new("RGB", (cell[0] * columns, cell[1] * rows))
    for index, picture in enumerate(pictures):
        small = picture.resize((cell[0], round(picture.height * cell[0] / picture.width)), Image.LANCZOS)
        board.paste(small, (index % columns * cell[0], index // columns * cell[1]))
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    board.save(out)


if __name__ == "__main__":
    main()
