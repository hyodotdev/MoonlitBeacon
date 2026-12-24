#!/usr/bin/env python3
"""Make the grain of the mulberry paper every sheet of the interface is cut from.

Long bast fibres lie crossed in it, a few of them dark, and the pulp is thicker here than there.
It is light and shade only: `scripts/ui/paper.gd` dyes it. The picture meets itself at its edges.

    node scripts/python.mjs apps/game/tools/build_paper_grain.py            # write
    node scripts/python.mjs apps/game/tools/build_paper_grain.py --check    # is it what is here
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "assets/custom/ui/paper/grain.png"
SIZE = 512
WIDE = 3  # drawn on a 3x3 field and cut from the middle, so the edges meet


def tiled(draw_one) -> Image.Image:
    """`draw_one(draw, dx, dy)` is called for the nine neighbours of the middle tile."""
    field = Image.new("L", (SIZE, SIZE), 128)
    pen = ImageDraw.Draw(field)
    for dx in (-SIZE, 0, SIZE):
        for dy in (-SIZE, 0, SIZE):
            draw_one(pen, dx, dy)
    return field


def blur(picture: Image.Image, radius: float) -> Image.Image:
    field = Image.new("L", (SIZE * WIDE, SIZE * WIDE))
    for x in range(WIDE):
        for y in range(WIDE):
            field.paste(picture, (x * SIZE, y * SIZE))
    field = field.filter(ImageFilter.GaussianBlur(radius))
    return field.crop((SIZE, SIZE, SIZE * 2, SIZE * 2))


def fibre(rng: random.Random, length: float, bend: float) -> list[tuple[float, float]]:
    x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
    way = rng.choice((0.0, math.pi / 2)) + rng.gauss(0, 0.45)
    points = [(x, y)]
    for _ in range(int(length / 6)):
        way += rng.gauss(0, bend)
        x += math.cos(way) * 6
        y += math.sin(way) * 6
        points.append((x, y))
    return points


def grain() -> Image.Image:
    rng = random.Random(1217)
    clouds = Image.new("L", (32, 32))
    clouds.putdata([rng.randint(60, 196) for _ in range(32 * 32)])
    clouds = blur(clouds.resize((SIZE, SIZE), Image.BICUBIC), 16)
    fine = Image.new("L", (SIZE, SIZE))
    fine.putdata([rng.randint(86, 170) for _ in range(SIZE * SIZE)])
    fine = blur(fine, 0.9)

    fibres = [(fibre(rng, rng.uniform(40, 190), 0.16), rng.choice((146, 152, 160, 108, 102)),
               rng.choice((1, 1, 2))) for _ in range(420)]
    bark = [(fibre(rng, rng.uniform(16, 60), 0.3), rng.choice((66, 78, 90)), 2) for _ in range(16)]

    def lay(pen: ImageDraw.ImageDraw, dx: int, dy: int) -> None:
        for points, tone, width in fibres + bark:
            pen.line([(x + dx, y + dy) for x, y in points], fill=tone, width=width, joint="curve")

    threads = blur(tiled(lay), 0.7)
    out = Image.new("L", (SIZE, SIZE))
    cloud, dust, thread = (list(p.getdata()) for p in (clouds, fine, threads))
    out.putdata([max(0, min(255, round(
        242 + (c - 128) * 0.26 + (d - 128) * 0.34 + (t - 128) * 0.5)))
        for c, d, t in zip(cloud, dust, thread)])
    return out


def main() -> None:
    picture = grain()
    if "--check" not in sys.argv:
        OUT.parent.mkdir(parents=True, exist_ok=True)
        picture.convert("RGBA").save(OUT, optimize=True)
        print(f"drawn {OUT.name}")
        return
    same = OUT.exists() and ImageChops.difference(Image.open(OUT).convert("L"), picture).getextrema()[1] <= 2
    if not same:
        raise SystemExit("not the drawn grain: run build_paper_grain.py")
    print("grain checked")


if __name__ == "__main__":
    main()
