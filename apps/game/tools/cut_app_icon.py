#!/usr/bin/env python3
"""Cut the painted app icon into what the stores and phones take.

    node scripts/python.mjs -B apps/game/tools/cut_app_icon.py

Two paintings lie in notes/release/store-assets/source: `icon-painted.webp`, the crescent with the
beacon's fire in it, and `icon-sky.webp`, the same paper sky with nothing before it. Out come

    icon-square.png  1024, the painting, for iOS and the stores
    icon-back.png    432, the sky alone    \\ Android slides these two against
    icon-front.png   432, moon and fire    / each other and cuts its own shape
    icon-mono.png    432, both as one flat shape, for Android's themed icons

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
# The fire is this much stronger in colour than the moon.
FIRE_COLOUR = 110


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


def _round(shape: Image.Image, by: float) -> Image.Image:
    return shape.filter(ImageFilter.GaussianBlur(by)).point(lambda v: 255 if v > 127 else 0)


def flat(painting: Image.Image, figure: Image.Image) -> Image.Image:
    """Moon and fire in plain white with a gap between them: the phone puts its own colour in."""
    whole = figure.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    whole = whole.filter(ImageFilter.MinFilter(13))
    strong = painting.convert("HSV").getchannel("S").point(lambda v: 255 if v >= FIRE_COLOUR else 0)
    # Close the thin line under the pale heart of the fire, then fill the heart.
    strong = ImageChops.multiply(strong, whole).filter(ImageFilter.MaxFilter(5))
    ImageDraw.floodfill(strong, (0, 0), 128)
    fire = strong.point(lambda v: 0 if v == 128 else 255)
    fire = fire.filter(ImageFilter.MinFilter(25)).filter(ImageFilter.MaxFilter(21))
    ImageDraw.floodfill(fire, FIRE, 128)
    fire = fire.point(lambda v: 255 if v == 128 else 0)
    # Blurred and cut again at the middle: that rounds what the square filters left. The gap is
    # wide enough to be seen at 40 pixels.
    fire = _round(fire, 7)
    around = fire.filter(ImageFilter.GaussianBlur(26)).point(lambda v: 255 if v > 14 else 0)
    moon = _round(ImageChops.subtract(whole, around), 9)
    white = Image.new("RGBA", painting.size, (255, 255, 255, 0))
    white.putalpha(ImageChops.lighter(moon, fire).filter(ImageFilter.GaussianBlur(1.5)))
    return white


def layer(figure: Image.Image) -> Image.Image:
    alpha = figure.getchannel("A").point(lambda v: 255 if v > 8 else 0)
    x, y, radius = circle(alpha)
    scale = REACH / radius
    half = LAYER / 2 / scale
    box = (x - half, y - half, x + half, y + half)
    # Colour and shape apart, or the cut-off sky would shine through the edge.
    front = Image.new("RGBA", (LAYER, LAYER))
    side = round(half * 2)
    page = Image.new("RGBA", (side, side), figure.getpixel((0, 0)))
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
    figure = cut(painting)
    layer(figure).save(SOURCE / "icon-front.png", optimize=True)
    shape = layer(flat(painting, figure)).getchannel("A")
    mono = Image.new("RGBA", shape.size, (255, 255, 255, 0))
    mono.putalpha(shape)
    mono.save(SOURCE / "icon-mono.png", optimize=True)


if __name__ == "__main__":
    main()
