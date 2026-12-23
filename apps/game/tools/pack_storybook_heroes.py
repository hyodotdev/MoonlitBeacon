#!/usr/bin/env python3
"""Bake the six weapons and Lumi from their painted sheets on flat magenta.

The heroes themselves come from elsewhere: ``walk``, ``idle``, ``poses`` and ``figure`` are pictures
of the 3D models (``tools/stage/bake_heroes.gd``), ``portrait`` and the talking faces are cut by
``pack_faces.py``, and so is the bust of Lumi.

``notes/workflow/muse/art/5-0-0/heroes/weapons.webp`` holds the six weapons lying on their sides, three across
and two down; each is shrunk to its size in the hand and gets the fist that holds it. The rows of
WEAPONS end with the numbers ``scripts/actors/weapon_rig.gd`` needs, printed by ``--points``.

    node scripts/python.mjs -B apps/game/tools/pack_storybook_heroes.py [--check]
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

from pack_storybook_guardians import unsign, unstain, weight_middle
from pack_storybook_world import TEXELS, cut, lift, png, same, scaled

GAME = Path(__file__).resolve().parents[1]
ROOT = GAME.parents[1]
SOURCE = ROOT / "notes/workflow/muse/art/5-0-0/heroes"
LUMI_ART = GAME / "assets/custom/actors/lumi"
HANDS = GAME / "assets/custom/items/weapons"

# Texels per world pixel in the weapon sheets.
HELD = 4
# id: cell, length in world pixels, grip and tip in source pixels, colour of the fist.
WEAPONS = {
    "warden": (0, 24, (92, 88), (498, 88), (134, 84, 52)),
    "dancer": (1, 17, (92, 70), (396, 70), (250, 212, 186)),
    "eclipse": (2, 34, (200, 238), (560, 238), (70, 62, 72)),
    "keeper": (3, 21, (92, 112), (482, 68), (124, 78, 48)),
    "knight": (4, 20, (62, 180), (398, 118), (158, 170, 188)),
    "sage": (5, 29, (168, 112), (548, 78), (250, 212, 186)),
}
OUTLINE = (58, 36, 34)
# Texels across the hand.
FIST = 21


def head_middle(piece: Image.Image) -> float:
    """The column the head balances on."""
    return weight_middle(piece.crop((0, 0, piece.width, round(piece.height * 0.42))))


def fist(colour: tuple[int, int, int]) -> Image.Image:
    """Four fingers and a thumb around a handle, seen from the back of the hand."""
    big = 8
    side = 28
    hand = Image.new("RGBA", (side * big, side * big))
    draw = ImageDraw.Draw(hand)
    dark = tuple(round(v * 0.72) for v in colour)
    light = tuple(min(255, round(v * 1.12 + 10)) for v in colour)

    def blob(box: tuple[float, ...], round_by: float, fill: tuple[int, int, int]) -> None:
        draw.rounded_rectangle([v * big for v in box], round_by * big, fill=fill)

    blob((3.0, 3.5, 24.0, 24.5), 8.0, OUTLINE)
    for finger in range(4):
        left = 5.0 + finger * 4.4
        blob((left, 5.4, left + 4.0, 22.6), 2.0, colour if finger else dark)
        blob((left + 0.8, 6.6, left + 2.6, 13.0), 0.9, light)
    blob((6.0, 17.0, 17.0, 22.4), 2.7, dark)
    blob((7.0, 16.4, 16.6, 20.8), 2.2, colour)
    return hand.resize((FIST, FIST), Image.LANCZOS)


def bake_weapons() -> tuple[dict[str, bytes], dict[str, tuple]]:
    art = Image.open(SOURCE / "weapons.webp").convert("RGB")
    unsign(art)
    pieces = [unstain(piece) for piece in cut(lift(art), 3, 2)]
    files, points = {}, {}
    for name, (cell, length, grip, tip, colour) in WEAPONS.items():
        piece = pieces[cell]
        ratio = length * HELD / piece.width
        small = scaled(piece, piece.height * ratio / TEXELS)
        hand = fist(colour)
        hold = (round(grip[0] * ratio), round(grip[1] * ratio))
        left = max(0, hand.width // 2 - hold[0]) + 2
        top = max(0, hand.height // 2 - hold[1]) + 2
        right = max(small.width, hold[0] + hand.width // 2) + 2
        bottom = max(small.height, hold[1] + hand.height // 2) + 2
        out = Image.new("RGBA", (left + right, top + bottom))
        out.alpha_composite(small, (left, top))
        out.alpha_composite(hand, (left + hold[0] - hand.width // 2, top + hold[1] - hand.height // 2))
        files[name] = png(out)
        points[name] = (left + hold[0], top + hold[1], left + round(tip[0] * ratio),
                        top + round(tip[1] * ratio), out.size)
    return files, points


# Frame of Lumi's sheet for each picture. She stands on one line at one height, like the heroes.
LUMI = {"front": 0, "happy": 1, "talk": 2, "point": 3, "right": 4, "rear": 5, "worried": 6}
LUMI_HEIGHT = 288


def bake_lumi() -> dict[str, bytes]:
    art = Image.open(SOURCE / "lumi.webp").convert("RGB")
    unsign(art)
    pieces = [unstain(piece) for piece in cut(lift(art), 4, 2)]
    ratio = LUMI_HEIGHT / pieces[0].height
    files = {}
    for name, index in LUMI.items():
        piece = pieces[index]
        small = piece.convert("RGBa").resize(
            (round(piece.width * ratio), round(piece.height * ratio)), Image.LANCZOS).convert("RGBA")
        cell = Image.new("RGBA", (320, LUMI_HEIGHT + 8))
        # Her lantern hangs out to one side; her head is what belongs in the middle.
        cell.alpha_composite(small, (round(160 - head_middle(small)),
                                     cell.height - small.height))
        files[name] = png(cell)
        if name == "right":
            files["left"] = png(ImageOps.mirror(cell))
    return files


def main() -> None:
    check = "--check" in sys.argv
    wrong = []
    weapons, points = bake_weapons()
    for name, data in weapons.items():
        path = HANDS / f"{name}.png"
        if not check:
            path.write_bytes(data)
        elif not path.exists() or not same(path, data):
            wrong.append(f"weapons/{name}")
    for name, data in bake_lumi().items():
        path = LUMI_ART / f"{name}.png"
        if not check:
            path.write_bytes(data)
        elif not path.exists() or not same(path, data):
            wrong.append(f"lumi/{name}")
    if "--points" in sys.argv:
        for name, point in points.items():
            print(name, "grip", point[:2], "tip", point[2:4], "sheet", point[4])
    print(f"{len(weapons)} weapons and Lumi {'checked' if check else 'baked'}")
    if wrong:
        raise SystemExit("not the baked picture: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
