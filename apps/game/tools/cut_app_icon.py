#!/usr/bin/env python3
"""Cut the painted app icon into what the stores and phones take.

    node scripts/python.mjs -B apps/game/tools/cut_app_icon.py

Two paintings lie in notes/release/store-assets/source: `icon-painted.webp`, the crescent with the
beacon's fire in it, and `icon-sky.webp`, the same paper sky with nothing before it. Out come

    icon-square.png  1024, the painting, for iOS and the stores
    icon-back.png    432, the sky alone    \\ Android slides these two against
    icon-front.png   432, moon and fire    / each other and cuts its own shape

`pack_storybook_pictures.py` puts them into the game.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SOURCE = Path(__file__).resolve().parents[3] / "notes/release/store-assets/source"
SQUARE, LAYER = 1024, 432
# No phone cuts into a circle of 132 pixels round the middle; two are left for the soft edge.
REACH = 130.0
# The sky is this much bluer than red, and never as dark as the line round the moon.
SKY_BLUE, LINE_BLUE = 24, 68
# A point in the fire: what hangs together with it is the figure, the rest is paper.
FIRE = (627, 700)
INK = (24, 22, 46)


def cut(painting: Image.Image) -> Image.Image:
    """The painting without its sky: all that blue which hangs together with the border."""
    red, _, blue = painting.split()
    sky = ImageChops.multiply(ImageChops.subtract(blue, red).point(lambda v: 255 if v >= SKY_BLUE else 0),
                              blue.point(lambda v: 255 if v >= LINE_BLUE else 0))
    # Grain leaves holes in the sky, and an odd pixel must not open the moon's line.
    sky = sky.filter(ImageFilter.MedianFilter(5))
    room = Image.new("L", (sky.width + 2, sky.height + 2), 255)
    room.paste(sky, (1, 1))
    ImageDraw.floodfill(room, (0, 0), 128)
    outside = room.crop((1, 1, sky.width + 1, sky.height + 1)).point(lambda v: 255 if v == 128 else 0)
    shape = ImageChops.invert(outside)
    # What is thin and cold is a bit of paper edge or a piece of the moon's line. Off with both.
    warm = ImageChops.subtract(red, blue).point(lambda v: 255 if v >= 6 else 0)
    thick = shape.filter(ImageFilter.MinFilter(21)).filter(ImageFilter.MaxFilter(21))
    shape = ImageChops.lighter(thick, ImageChops.multiply(shape, warm))
    shape = shape.filter(ImageFilter.MedianFilter(5))
    ImageDraw.floodfill(shape, FIRE, 128)
    shape = shape.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MinFilter(3))
    # The line comes back whole and even, all the way round.
    around = shape.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(1.5))
    figure = Image.new("RGBA", painting.size, INK + (0,))
    figure.paste(painting, mask=shape.filter(ImageFilter.GaussianBlur(1.0)))
    figure.putalpha(around)
    return figure


def circle(shape: Image.Image) -> tuple[float, float, float]:
    """The smallest circle round it, near enough: walk towards whatever is farthest."""
    rim = ImageChops.subtract(shape, shape.filter(ImageFilter.MinFilter(3)))
    data, wide = rim.tobytes(), rim.width
    points = [(at % wide, at // wide) for at, value in enumerate(data) if value]
    x, y = wide / 2, rim.height / 2
    step = 0.5
    while step > 0.0002:
        far = max(points, key=lambda p: (p[0] - x) ** 2 + (p[1] - y) ** 2)
        x, y = x + (far[0] - x) * step, y + (far[1] - y) * step
        step *= 0.97
    return x, y, max(math.hypot(p[0] - x, p[1] - y) for p in points)


def layer(figure: Image.Image) -> Image.Image:
    alpha = figure.getchannel("A").point(lambda v: 255 if v > 8 else 0)
    x, y, radius = circle(alpha)
    scale = REACH / radius
    half = LAYER / 2 / scale
    box = (x - half, y - half, x + half, y + half)
    # Colour and shape apart, or the cut-off sky would shine through the edge.
    front = Image.new("RGBA", (LAYER, LAYER))
    side = round(half * 2)
    page = Image.new("RGBA", (side, side))
    page.paste(figure, (round(-box[0]), round(-box[1])))
    small = page.resize((LAYER, LAYER), Image.Resampling.LANCZOS)
    small.putalpha(small.getchannel("A").point(lambda v: 0 if v < 10 else v))
    front.paste(small)
    print(f"moon and fire: circle {radius:.0f} at {x:.0f},{y:.0f}, brought down to {scale:.3f}")
    return front


def main() -> None:
    painting = Image.open(SOURCE / "icon-painted.webp").convert("RGB")
    sky = Image.open(SOURCE / "icon-sky.webp").convert("RGB")
    painting.resize((SQUARE, SQUARE), Image.Resampling.LANCZOS).save(
        SOURCE / "icon-square.png", optimize=True)
    sky.resize((LAYER, LAYER), Image.Resampling.LANCZOS).save(SOURCE / "icon-back.png", optimize=True)
    layer(cut(painting)).save(SOURCE / "icon-front.png", optimize=True)


if __name__ == "__main__":
    main()
