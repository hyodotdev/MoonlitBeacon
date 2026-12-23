#!/usr/bin/env python3
"""Bake the talking pictures of everyone in the story who is not one of the six heroes.

``notes/workflow/muse/art/5-0-0/story/<id>.webp`` holds one figure from the front on flat light
grey. The grey that touches the edge goes away and the upper part becomes ``ui/busts/<id>.png``,
framed like the heroes' own (``pack_storybook_heroes.py``): head high, cut off below the chest.

Two pictures are made here instead of painted: ``nari_maybe`` is Nari in a mirror, so her ribbon
hangs on the wrong side for anybody who looks twice, and ``letter`` is a folded sheet of paper.

    node scripts/python.mjs -B apps/game/tools/pack_story_faces.py [--check]
"""
from __future__ import annotations

import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME.parents[1] / "notes/workflow/muse/art/5-0-0/story"
BUSTS = GAME / "assets/custom/ui/busts"
SIZE = 300

# id: how much of the figure's height the picture keeps, from the top.
PEOPLE = {
    "nari": 0.56, "geumeum": 0.62, "lumi_moon": 0.56, "sol": 0.56, "duri": 0.60, "oki": 0.68,
    "child": 0.56, "boatman": 0.66, "ricecake": 0.56, "postman": 0.56,
    "jangseung": 0.80, "lion": 0.86, "imugi": 0.78, "haetae": 0.82, "bulgae": 0.76, "names": 0.86,
}
OUTLINE = (58, 36, 34)


def cut(name: str) -> Image.Image:
    """The figure alone. Grey is taken away only where it is joined to the edge of the picture."""
    image = Image.open(SOURCE / f"{name}.webp").convert("RGB")
    width, height = image.size
    pixels = image.load()
    back = pixels[3, 3]
    seen = bytearray(width * height)
    queue = deque([(x, y) for x in range(width) for y in (0, height - 1)]
                  + [(x, y) for y in range(height) for x in (0, width - 1)])
    while queue:
        x, y = queue.popleft()
        if not (0 <= x < width and 0 <= y < height) or seen[y * width + x]:
            continue
        colour = pixels[x, y]
        if max(abs(a - b) for a, b in zip(colour, back)) > 22 or max(colour) - min(colour) > 12:
            continue
        seen[y * width + x] = 1
        queue.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    alpha = Image.frombytes("L", (width, height), bytes(0 if s else 255 for s in seen))
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    out = image.convert("RGBA")
    out.putalpha(alpha)
    return out.crop(alpha.point(lambda v: 255 if v > 128 else 0).getbbox())


def face(name: str, keep: float) -> Image.Image:
    figure = cut(name)
    tall = round(figure.height * keep)
    head = figure.crop((0, 0, figure.width, tall))
    # The middle of the head, not of the whole figure: an arm or a tail must not push it aside.
    top = head.getchannel("A").crop((0, 0, figure.width, round(tall * 0.5))).getbbox()
    middle = (top[0] + top[2]) / 2
    side = tall
    square = Image.new("RGBA", (side, side))
    square.paste(head, (round(side / 2 - middle), 0))
    margin = 8
    small = square.resize((SIZE - margin, SIZE - margin), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(small, (margin // 2, margin))
    return out


def paper_boat() -> Image.Image:
    boat = cut("paperboat")
    boat.thumbnail((264, 264), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(boat, ((SIZE - boat.width) // 2, (SIZE - boat.height) // 2 + 6))
    return out


def letter() -> Image.Image:
    """A folded sheet with a few brushed columns and a moon seal."""
    k = 4
    image = Image.new("RGBA", (SIZE * k, SIZE * k))
    draw = ImageDraw.Draw(image)

    def at(*points: float) -> list[tuple[float, float]]:
        return [(points[i] * k, points[i + 1] * k) for i in range(0, len(points), 2)]

    draw.polygon(at(70, 52, 232, 40, 240, 236, 78, 250), fill=(244, 234, 210), outline=OUTLINE, width=4 * k)
    draw.polygon(at(70, 52, 232, 40, 235, 104, 73, 116), fill=(252, 245, 226), outline=OUTLINE, width=3 * k)
    draw.line(at(75, 182, 237, 170), fill=(214, 200, 170), width=3 * k)
    for column, length in enumerate((92, 70, 84, 48)):
        x = 208 - column * 32
        # Brushed syllables: a short bar and a hook under it, too small to be read.
        for step in range(length // 16):
            y = 130 + step * 17 + column * 2
            lean = (step * 7 + column * 5) % 5 - 2
            draw.line(at(x - 6, y + lean / 2, x + 6, y - 1), fill=(92, 78, 82), width=3 * k)
            draw.line(at(x + lean, y, x + lean / 2, y + 9), fill=(92, 78, 82), width=4 * k)
            draw.line(at(x + lean / 2, y + 9, x + 5, y + 8), fill=(92, 78, 82), width=3 * k)
    draw.ellipse(at(136, 60, 170, 94), fill=(226, 122, 104), outline=OUTLINE, width=2 * k)
    draw.ellipse(at(143, 66, 165, 88), fill=(255, 236, 196))
    draw.ellipse(at(150, 64, 169, 83), fill=(226, 122, 104))
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def pictures() -> dict[str, Image.Image]:
    out = {name: face(name, keep) for name, keep in PEOPLE.items()}
    out["nari_maybe"] = ImageOps.mirror(out["nari"])
    out["paperboat"] = paper_boat()
    out["letter"] = letter()
    return out


def main() -> int:
    check = "--check" in sys.argv[1:]
    stale = []
    for name, picture in pictures().items():
        path = BUSTS / f"{name}.png"
        if check:
            if not path.exists() or ImageChops.difference(
                    Image.open(path).convert("RGBA"), picture).getbbox():
                stale.append(name)
        else:
            picture.save(path, optimize=True)
    if stale:
        print("stale story faces:", ", ".join(stale))
        return 1
    print(f"{len(PEOPLE) + 3} story faces {'match' if check else 'baked'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
