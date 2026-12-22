#!/usr/bin/env python3
"""Bake the small lights and the mist: nothing here is drawn by hand.

    world/atmosphere/night_mist.png  1024x420, soft clouds that repeat sideways
    world/beacon/spark.png           280x32, a star opening and closing in seven 40x32 frames
    world/beacon/flame.png           48x80, the ember flame in white, for the game to colour

    node scripts/python.mjs -B apps/game/tools/build_world_assets.py            # write
    node scripts/python.mjs -B apps/game/tools/build_world_assets.py --check    # is it what is here
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_storybook_world import png, same  # noqa: E402

CUSTOM = Path(__file__).resolve().parents[1] / "assets/custom"
MIST = (1024, 420)
MOON = (190, 226, 232)
SPARK_CELL = (40, 32)
SPARK_SIZES = (0.34, 0.55, 0.8, 1.0, 0.82, 0.56, 0.32)
# Middle and half size of every cloud. One that crosses the side comes back on the other.
CLOUDS = ((18, 100, 126, 34), (164, 128, 112, 40), (328, 96, 145, 36), (512, 144, 152, 46),
          (694, 104, 128, 38), (864, 134, 151, 42), (70, 296, 154, 42), (248, 256, 127, 36),
          (405, 312, 162, 44), (594, 268, 141, 40), (754, 322, 156, 44), (938, 276, 142, 40))


def mist() -> Image.Image:
    width, height = MIST
    veil = Image.new("L", (width * 3, height))
    draw = ImageDraw.Draw(veil)
    for x, y, half, tall in CLOUDS:
        for turn in range(3):
            middle = x + turn * width
            draw.ellipse((middle - half, y - tall, middle + half, y + tall), fill=104)
    veil = veil.filter(ImageFilter.GaussianBlur(26)).crop((width, 0, width * 2, height))
    out = Image.new("RGBA", MIST, (*MOON, 0))
    out.putalpha(veil)
    return out


def sparks() -> Image.Image:
    """White, so whoever uses it gives the colour."""
    width, height = SPARK_CELL
    out = Image.new("RGBA", (width * len(SPARK_SIZES), height), (255, 255, 255, 0))
    for frame, size in enumerate(SPARK_SIZES):
        reach = 14.5 * size
        for y in range(height):
            for x in range(width):
                dx, dy = abs(x + 0.5 - width / 2) / reach, abs(y + 0.5 - height / 2) / reach
                # Four long points: the closer to an axis, the farther the light runs.
                star = max(0.0, 1 - (math.sqrt(dx) + math.sqrt(dy))) * 3.2
                glow = max(0.0, 1 - math.hypot(dx, dy) / 0.72) ** 2 * 0.75
                light = min(1.0, star + glow)
                if light > 0.004:
                    out.putpixel((frame * width + x, y), (255, 255, 255, round(255 * light)))
    return out


def flame() -> Image.Image:
    """The ember of the pickups with the colour taken out and the light kept."""
    ember = Image.open(CUSTOM / "items/pickups/moon_embers.png").convert("RGBA").crop((48, 0, 96, 80))
    value = ember.convert("RGB").convert("HSV").getchannel("V")
    saturation = ember.convert("RGB").convert("HSV").getchannel("S")
    grey = Image.new("L", ember.size)
    grey.putdata([
        min(255, round(v * (0.72 + 0.28 * (1 - s / 255))))
        for v, s in zip(value.getdata(), saturation.getdata())])
    return Image.merge("RGBA", (grey, grey, grey, ember.getchannel("A")))


def main() -> int:
    files = {
        CUSTOM / "world/atmosphere/night_mist.png": png(mist()),
        CUSTOM / "world/beacon/spark.png": png(sparks()),
        CUSTOM / "world/beacon/flame.png": png(flame()),
    }
    if "--check" in sys.argv:
        stale = [path.name for path, data in files.items() if not same(path, data)]
        print("lights and mist checked" if not stale else "not what is baked: " + ", ".join(stale))
        return 1 if stale else 0
    for path, data in files.items():
        path.write_bytes(data)
    print(f"{len(files)} lights and mist baked")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
