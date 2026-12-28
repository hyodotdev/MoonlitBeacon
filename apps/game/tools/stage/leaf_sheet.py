"""Paint the leaf sheet the 3D trees wear: four clumps in one 512 px picture.

Top left round leaves, top right needles, bottom left grass blades, bottom right blossoms.
Grey is light and shade only; the colour comes from the shader, so one sheet serves every place.

    python3 apps/game/tools/stage/leaf_sheet.py apps/game/assets/custom/models/plants/leaves.png
"""

import math
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

CELL = 1024  # painted large, shrunk by four


def leaf(draw, at, angle, length, width, shade):
    """One pointed leaf with a lighter half."""
    along = (math.cos(angle), math.sin(angle))
    side = (-along[1], along[0])
    edge = []
    for step in range(13):
        t = step / 12
        half = width * math.sin(math.pi * t ** 0.8) * 0.5
        edge.append((t, half))

    def spot(t, half):
        return (at[0] + along[0] * length * t + side[0] * half,
                at[1] + along[1] * length * t + side[1] * half)

    left = [spot(t, h) for t, h in edge]
    right = [spot(t, -h) for t, h in reversed(edge)]
    dark = max(0, int(shade * 0.62))
    rim = [spot(t, h * 1.22) for t, h in edge] + [spot(t, -h * 1.22) for t, h in reversed(edge)]
    draw.polygon(rim, fill=(dark, dark, dark, 255))
    draw.polygon(left + right, fill=(shade, shade, shade, 255))
    light = min(255, int(shade * 1.14))
    draw.polygon(left + [spot(t, 0) for t, _ in reversed(edge)], fill=(light, light, light, 255))


def round_leaves(rng):
    picture = Image.new("RGBA", (CELL, CELL))
    draw = ImageDraw.Draw(picture)
    middle = CELL / 2
    for ring, count, shade in ((330, 22, 150), (230, 18, 182), (120, 13, 210), (20, 7, 235)):
        for index in range(count):
            angle = math.tau * index / count + rng.uniform(-0.2, 0.2)
            reach = ring * rng.uniform(0.82, 1.1)
            at = (middle + math.cos(angle) * reach, middle + math.sin(angle) * reach)
            leaf(draw, at, angle + rng.uniform(-0.6, 0.6), rng.uniform(150, 200),
                 rng.uniform(86, 116), int(shade * rng.uniform(0.9, 1.08)))
    return picture


def needles(rng):
    picture = Image.new("RGBA", (CELL, CELL))
    draw = ImageDraw.Draw(picture)
    for layer, shade in ((0, 140), (1, 180), (2, 222)):
        for index in range(38):
            t = rng.uniform(0.0, 1.0)
            at = (CELL * 0.5 + rng.uniform(-40, 40), CELL * (0.08 + 0.55 * t))
            lean = rng.uniform(-1.05, 1.05) * (1.1 - 0.35 * t)
            leaf(draw, at, math.pi / 2 + lean, rng.uniform(230, 360) * (1 - 0.12 * layer),
                 rng.uniform(34, 50), int(shade * rng.uniform(0.9, 1.1)))
    return picture


def blades(rng):
    picture = Image.new("RGBA", (CELL, CELL))
    draw = ImageDraw.Draw(picture)
    for index in range(30):
        t = rng.uniform(-1, 1)
        shade = int(rng.uniform(140, 235))
        leaf(draw, (CELL * 0.5 + t * 210, CELL * 0.99), -math.pi / 2 + t * 0.62 + rng.uniform(-0.12, 0.12),
             rng.uniform(420, 900) * (1.05 - 0.45 * abs(t)), rng.uniform(58, 84), shade)
    return picture


def blossoms(rng):
    picture = round_leaves(rng)
    draw = ImageDraw.Draw(picture)
    for index in range(17):
        angle = rng.uniform(0, math.tau)
        reach = 370 * math.sqrt(rng.uniform(0, 1))
        at = (CELL / 2 + math.cos(angle) * reach, CELL / 2 + math.sin(angle) * reach)
        for petal in range(5):
            turn = math.tau * petal / 5 + angle
            spot = (at[0] + math.cos(turn) * 30, at[1] + math.sin(turn) * 30)
            draw.ellipse((spot[0] - 31, spot[1] - 31, spot[0] + 31, spot[1] + 31), fill=(255, 0, 255, 255))
        draw.ellipse((at[0] - 17, at[1] - 17, at[0] + 17, at[1] + 17), fill=(255, 255, 0, 255))
    return picture


def bleed(picture):
    """Carry the colour of the leaves out under the clear pixels, or mipmaps grow dark rims."""
    colour = Image.new("RGBA", picture.size)
    for radius in (48, 24, 12, 6, 3):
        colour = Image.alpha_composite(colour, picture.filter(ImageFilter.GaussianBlur(radius)))
        spread = colour.split()[3].point(lambda a: 255 if a > 2 else 0)
        colour.putalpha(spread)
    colour = Image.alpha_composite(colour, picture).convert("RGB")
    colour.putalpha(picture.split()[3])
    return colour


def main():
    rng = random.Random(11)
    sheet = Image.new("RGBA", (512, 512))
    for index, paint in enumerate((round_leaves, needles, blades, blossoms)):
        cell = paint(rng).resize((256, 256), Image.LANCZOS)
        sheet.paste(cell, ((index % 2) * 256, (index // 2) * 256))
    bleed(sheet).save(sys.argv[1], optimize=True)


if __name__ == "__main__":
    main()
