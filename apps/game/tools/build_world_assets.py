#!/usr/bin/env python3
"""Bake the small lights and the mist: nothing here is drawn by hand.

    world/atmosphere/night_mist.png  1024x420, soft clouds that repeat sideways
    world/beacon/spark.png           280x32, a star opening and closing in seven 40x32 frames
    world/beacon/flame.png           48x80, the ember flame in white, for the game to colour
    items/fx/moon_light.png          1536x256, what the relics are made of: an orb, a ring, a
                                     curl, a burst, a streak and a glow, white but for the orb
    items/projectiles/moon_seeds.png 384x64, the head of each hero's seeking moonlight
    ui/compass.png                   480x96, the pointer at the screen's edge and its four signs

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
LIGHT_CELL = 256
# Where the ring runs, as a share of half a cell; `MoonLight.EDGE` is the same number.
LIGHT_EDGE = 0.8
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


def _light(shape) -> Image.Image:
    """One cell from `shape(x, y)`, light 0..1 at a point where the cell's edge is 1."""
    size = LIGHT_CELL
    half = Image.new("L", (size, size))
    half.putdata([
        round(255 * min(1.0, max(0.0, shape((x + 0.5) * 2 / size - 1, (y + 0.5) * 2 / size - 1))))
        for y in range(size) for x in range(size)])
    out = Image.new("RGBA", half.size, (255, 255, 255, 0))
    out.putalpha(half)
    return out


def _line(distance: float, width: float) -> float:
    """A bright line with a soft glow beside it."""
    return max(0.0, 1 - (distance / width) ** 2) ** 0.7 * 0.95 \
        + max(0.0, 1 - distance / (width * 4.2)) ** 2.2 * 0.42


def moon_light() -> Image.Image:
    def ring(x: float, y: float) -> float:
        r = math.hypot(x, y)
        inside = max(0.0, 1 - (LIGHT_EDGE - r) / 0.42) ** 2 * 0.2 if r < LIGHT_EDGE else 0.0
        return _line(abs(r - LIGHT_EDGE), 0.034) + inside

    def curl(x: float, y: float) -> float:
        # The head points along +x and the tail runs back over two thirds of the circle.
        turn = (-math.atan2(y, x)) % math.tau / (math.tau * 0.68)
        if turn > 1:
            turn = 0.0 if math.hypot(x - LIGHT_EDGE, y) < 0.1 and y > 0 else 1.0
        fade = (1 - turn) ** 1.3
        body = _line(abs(math.hypot(x, y) - LIGHT_EDGE), 0.016 + 0.034 * fade) * fade
        head = max(0.0, 1 - math.hypot(x - LIGHT_EDGE, y) / 0.12) ** 1.4
        return max(body, head)

    def burst(x: float, y: float) -> float:
        r, turn = math.hypot(x, y), math.atan2(y, x)
        ray = abs((turn / math.tau * 12 + 0.5) % 1 - 0.5) * math.tau / 12 * r
        reach = LIGHT_EDGE if round(turn / math.tau * 12) % 2 == 0 else LIGHT_EDGE * 0.84
        along = min(max((r - 0.42) / 0.3, 0.0), 1.0) * min(max((reach + 0.06 - r) / 0.16, 0.0), 1.0)
        return _line(ray, 0.026) * along

    def streak(x: float, y: float) -> float:
        along = (x + 0.9) / 1.8
        if not 0 < along < 1:
            return 0.0
        return _line(abs(y), 0.02 + 0.07 * along) * along ** 1.4 * min(1.0, (1 - along) * 9)

    def dot(x: float, y: float) -> float:
        return max(0.0, 1 - math.hypot(x, y) / 0.96) ** 1.7

    size = LIGHT_CELL
    big = size * 2
    orb = Image.new("RGBA", (big, big), (150, 200, 255, 0))
    glow = Image.new("L", (big, big))
    ImageDraw.Draw(glow).ellipse([big * 0.2] * 2 + [big * 0.8] * 2, fill=190)
    orb.putalpha(glow.filter(ImageFilter.GaussianBlur(big * 0.055)))
    pen = ImageDraw.Draw(orb)
    for share, dx, colour in ((0.27, 0, (62, 84, 168)), (0.243, 0, (166, 196, 255)),
                              (0.205, -0.03, (226, 238, 255)), (0.15, -0.062, (255, 253, 240))):
        x, y = big * (0.5 + dx), big * (0.5 + dx)
        r = big * share
        pen.ellipse([x - r, y - r, x + r, y + r], fill=(*colour, 255))
    for x, y, r in ((0.6, 0.56, 0.034), (0.54, 0.65, 0.024), (0.64, 0.45, 0.02)):
        pen.ellipse([big * (x - r), big * (y - r), big * (x + r), big * (y + r)],
                    fill=(176, 202, 250, 255))
    out = Image.new("RGBA", (size * 6, size), (255, 255, 255, 0))
    cells = [orb.convert("RGBa").resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")]
    cells += [_light(shape) for shape in (ring, curl, burst, streak, dot)]
    for index, cell in enumerate(cells):
        out.paste(cell, (index * size, 0))
    return out


INK = (42, 32, 58, 255)


def _shape(cell: int, points: list, rim: float, fill=(255, 255, 255, 255), rounds=()) -> Image.Image:
    """One flat shape with an ink rim, drawn eight times too large and brought down.

    `points` and `rounds` (x, y, radius) are in a square from -1 to 1. A round with a negative
    radius is cut out.
    """
    big = cell * 8
    mask = Image.new("L", (big, big))
    pen = ImageDraw.Draw(mask)
    place = lambda v: (v + 1) * big / 2  # noqa: E731
    for part in points:
        pen.polygon([(place(x), place(y)) for x, y in part], fill=255)
    for x, y, r in rounds:
        reach = abs(r) * big / 2
        pen.ellipse((place(x) - reach, place(y) - reach, place(x) + reach, place(y) + reach),
                    fill=255 if r > 0 else 0)
    # Corners a little soft: blur and cut again.
    mask = mask.filter(ImageFilter.GaussianBlur(big * 0.012)).point(lambda v: 255 if v > 127 else 0)
    grown = mask
    if rim > 0:
        grown = mask.filter(ImageFilter.GaussianBlur(rim * big / 4)).point(
            lambda v: 255 if v > 18 else 0)
    out = Image.new("RGBA", (big, big), (*INK[:3], 0))
    out.paste(INK, (0, 0), grown)
    out.paste(fill, (0, 0), mask)
    out.putalpha(grown if rim > 0 else mask)
    small = out.convert("RGBa").resize((cell, cell), Image.Resampling.LANCZOS).convert("RGBA")
    return small


def _star(points: int, outer: float, inner: float, turn: float = -math.pi / 2) -> list:
    return [(math.cos(turn + math.pi * i / points) * (outer if i % 2 == 0 else inner),
             math.sin(turn + math.pi * i / points) * (outer if i % 2 == 0 else inner))
            for i in range(points * 2)]


def _drop(tip: float, middle: float, radius: float) -> list:
    """The two straight sides from a round to its tip, touching the round without a corner."""
    turn = math.acos(radius / (tip - middle))
    x, y = middle + radius * math.cos(turn), radius * math.sin(turn)
    return [(tip, 0.0), (x, -y), (middle, 0.0), (x, y)]


def _arch(half: float, thick: float, top: float, foot: float) -> list:
    outer = [(-half * math.cos(math.pi * i / 16), top - half * math.sin(math.pi * i / 16))
             for i in range(17)]
    small = half - thick
    inner = [(small * math.cos(math.pi * i / 16), top - small * math.sin(math.pi * i / 16))
             for i in range(17)]
    return [(-half, foot), *outer, (half, foot), (small, foot), *inner, (-small, foot)]


def _strip(cells: list) -> Image.Image:
    size = cells[0].width
    out = Image.new("RGBA", (size * len(cells), size), (255, 255, 255, 0))
    for index, cell in enumerate(cells):
        out.paste(cell, (index * size, 0))
    return out


def moon_seeds() -> Image.Image:
    """In the order of `Hero.AttackProfile`, each flying to the right."""
    return _strip([
        _shape(64, [_drop(0.82, -0.2, 0.5)], 0.12, rounds=[(-0.2, 0, 0.5)]),
        _shape(64, [], 0.12, rounds=[(0.02, 0, 0.66), (-0.36, 0, -0.56)]),
        _shape(64, [[(0.8, 0), (0, -0.52), (-0.62, 0), (0, 0.52)]], 0.12),
        _shape(64, [], 0.12, rounds=[(0.4, 0, 0.3), (-0.12, -0.42, 0.27), (-0.12, 0.42, 0.27)]),
        _shape(64, [_star(8, 0.76, 0.5, 0)], 0.1),
        _shape(64, [_star(5, 0.8, 0.38, 0)], 0.12),
    ])


def compass() -> Image.Image:
    """The pointer turns and takes the colour; the sign on it stays upright and stays ink."""
    body = _shape(96, [_drop(0.88, -0.12, 0.58)], 0.09, rounds=[(-0.12, 0, 0.58)])
    flame = [(0.02, -0.92), (0.3, -0.36), (0.52, 0.12), (-0.52, 0.12), (-0.3, -0.22), (-0.16, -0.5)]
    crown = [(-0.78, 0.6), (-0.88, -0.45), (-0.4, -0.02), (0, -0.72), (0.4, -0.02), (0.88, -0.45),
             (0.78, 0.6)]
    return _strip([
        body,
        _shape(96, [flame], 0, INK, [(0, 0.3, 0.54)]),
        _shape(96, [_arch(0.68, 0.32, -0.08, 0.8)], 0, INK),
        _shape(96, [crown], 0, INK),
        _shape(96, [_star(5, 0.9, 0.42)], 0, INK),
    ])


def main() -> int:
    files = {
        CUSTOM / "world/atmosphere/night_mist.png": png(mist()),
        CUSTOM / "world/beacon/spark.png": png(sparks()),
        CUSTOM / "world/beacon/flame.png": png(flame()),
        CUSTOM / "items/fx/moon_light.png": png(moon_light()),
        CUSTOM / "items/projectiles/moon_seeds.png": png(moon_seeds()),
        CUSTOM / "ui/compass.png": png(compass()),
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
