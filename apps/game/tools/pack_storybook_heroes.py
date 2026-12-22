#!/usr/bin/env python3
"""Bake the six heroes from their painted pose sheets.

``notes/workflow/muse/art/5-0-0/heroes/<id>-a.webp`` and ``<id>-b.webp`` are two pictures on
flat magenta, four poses across and two down:

    a   0 front   1 front, left step   2 front, right step   3 front, eyes closed
        4 back    5 back, left step    6 back, right step    7 back, cloth swaying
    b   0 side    1 side, near step    2 side, feet passing  3 side, far step
        4 dashing 5 cheering           6 hurt                7 sitting, worn out

Everyone on sheet b looks right; the left column is its mirror. Each hero becomes

    walk.png   four facings across (down, up, left, right), four steps down
    idle.png   the same facings: standing, breathing out, standing, blinking
    poses.png  dashing left, dashing right, cheering, hurt, sitting

with ``portrait.png`` (head and shoulders), ``figure.png`` (the whole hero, for a stage) and the
``ui/busts`` picture that talks in dialogue. ``weapons.webp`` holds the six weapons lying on their sides, three across
and two down; each is shrunk to its size in the hand and gets the fist that holds it. The rows of
WEAPONS end with the numbers ``scripts/actors/weapon_rig.gd`` needs, printed by ``--points``.

One scale for a whole hero, the soles on one line and the head over the
middle of the cell, so nobody swells, slides or nods sideways between two pictures.

    node scripts/python.mjs -B apps/game/tools/pack_storybook_heroes.py [--check] [id…]
"""
from __future__ import annotations

import sys
from multiprocessing import Pool
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

from pack_storybook_guardians import unsign, unstain, weight_middle
from pack_storybook_world import TEXELS, cut, lift, png, same, scaled

GAME = Path(__file__).resolve().parents[1]
ROOT = GAME.parents[1]
SOURCE = ROOT / "notes/workflow/muse/art/5-0-0/heroes"
ART = GAME / "assets/custom/actors/heroes"
BUSTS = GAME / "assets/custom/ui/busts"
LUMI_ART = GAME / "assets/custom/actors/lumi"
HANDS = GAME / "assets/custom/items/weapons"

CELL = 192
# The standing figure, in sheet pixels. `Hero.visual_scale` turns it into world pixels.
STAND = 156
# The soles stand this far above the cell's floor.
SOLE = 8
MARGIN = 5
PORTRAIT = 160
FIGURE = 288
# The talking picture ends at the belt, below the edge of the screen.
BUST = (300, 300)

# id: how tall it stands against the others.
HEROES = {"warden": 1.0, "dancer": 1.0, "keeper": 0.97, "knight": 0.97, "sage": 1.01, "eclipse": 1.03}

# Far steps that were painted with their eyes shut; they borrow the near step's face.
SLEEPWALKERS = ("warden",)
# Dashes that were painted running left.
LEFT_DASHERS = ("dancer",)
# How far the body rises over a foot that is passing the other, in sheet pixels.
RISE = 5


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


def poses(name: str, part: str) -> list[Image.Image]:
    sheet = Image.open(SOURCE / f"{name}-{part}.webp").convert("RGB")
    unsign(sheet)
    return [unstain(pose) for pose in cut(lift(sheet), 4, 2)]


def with_face(body: Image.Image, face: Image.Image) -> Image.Image:
    """``body`` wearing the eyes and mouth of ``face``, laid head on head."""
    box = (round(head_middle(face) - face.height * 0.15), round(face.height * 0.27),
           round(head_middle(face) + face.height * 0.17), round(face.height * 0.445))
    patch = face.crop(box)
    mask = Image.new("L", patch.size)
    ImageDraw.Draw(mask).ellipse((5, 3, patch.width - 6, patch.height - 4), fill=255)
    mask = ImageChops.multiply(mask.filter(ImageFilter.GaussianBlur(3)), patch.getchannel("A"))
    result = body.copy()
    result.paste(patch, (box[0] + round(head_middle(body) - head_middle(face)), box[1]), mask)
    return result


def place(piece: Image.Image, scale: float, squash: float = 1.0, lift_by: int = 0,
          middle: float | None = None) -> Image.Image:
    """One pose on its own cell."""
    middle = head_middle(piece) if middle is None else middle
    small = scaled(piece, piece.height * scale * squash / TEXELS)
    if squash != 1.0:
        # `scaled` keeps the proportions; breathing out only lowers the head.
        small = small.resize((round(piece.width * scale), small.height), Image.LANCZOS)
    cell = Image.new("RGBA", (CELL, CELL))
    left = round(CELL / 2 - middle * scale)
    left = max(MARGIN, min(left, CELL - MARGIN - small.width))
    cell.paste(small, (left, CELL - SOLE - lift_by - small.height))
    return cell


def sheet(columns: list[list[Image.Image]]) -> Image.Image:
    out = Image.new("RGBA", (CELL * len(columns), CELL * len(columns[0])))
    for x, column in enumerate(columns):
        for y, cell in enumerate(column):
            out.paste(cell, (x * CELL, y * CELL))
    return out


def portrait(front: Image.Image) -> Image.Image:
    """The head and shoulders, filling the card."""
    side = round(front.height * 0.62)
    middle = round(head_middle(front))
    square = Image.new("RGBA", (side, side))
    square.paste(front, (side // 2 - middle, round(side * 0.04)))
    return scaled(square, PORTRAIT / TEXELS)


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
    talking = pieces[LUMI["talk"]]
    scale = 300 / (talking.height * 0.66)
    close = talking.convert("RGBa").resize(
        (round(talking.width * scale), round(talking.height * scale)),
        Image.LANCZOS).convert("RGBA")
    bust = Image.new("RGBA", (260, 320))
    bust.paste(close, (round(130 - head_middle(close)), 14))
    files["bust"] = png(bust)
    return files


def figure(front: Image.Image) -> Image.Image:
    """The whole hero, soles on the floor of the picture."""
    ratio = min((FIGURE - 4) / front.height, (FIGURE - 4) / front.width)
    small = scaled(front, front.height * ratio / TEXELS)
    out = Image.new("RGBA", (FIGURE, FIGURE))
    out.alpha_composite(small, ((FIGURE - small.width) // 2, FIGURE - 2 - small.height))
    return out


def bust(front: Image.Image) -> Image.Image:
    """Head to belt at the size it was painted."""
    out = Image.new("RGBA", BUST)
    ratio = BUST[1] / (front.height * 0.72)
    small = scaled(front, front.height * ratio / TEXELS)
    left = BUST[0] // 2 - round(head_middle(front) * ratio)
    out.paste(small, (left, 2))
    return out


def bake(name: str) -> dict[str, bytes]:
    front, back = poses(name, "a")[:4], poses(name, "a")[4:]
    side = poses(name, "b")
    if name in SLEEPWALKERS:
        side[3] = with_face(side[3], side[1])
    if name in LEFT_DASHERS:
        side[4] = ImageOps.mirror(side[4])
    blink = with_face(front[0], front[3])
    tall = STAND * HEROES[name]
    a, b = tall / front[0].height, tall / side[0].height
    # Front and back were drawn on one sheet but not always at one height.
    c = tall / back[0].height

    def turn(cells: list[Image.Image]) -> list[Image.Image]:
        return [ImageOps.mirror(cell) for cell in cells]

    down = [place(front[1], a), place(front[0], a, lift_by=RISE), place(front[2], a), place(front[0], a, lift_by=RISE)]
    up = [place(back[1], c), place(back[0], c, lift_by=RISE), place(back[2], c), place(back[0], c, lift_by=RISE)]
    right = [place(side[1], b), place(side[2], b, lift_by=RISE), place(side[3], b), place(side[2], b, lift_by=RISE)]
    walk = sheet([down, up, turn(right), right])

    still, out = place(side[0], b), place(side[0], b, 0.982)
    rest_right = [still, out, still, out]
    idle = sheet([
        [place(front[0], a), place(front[0], a, 0.982), place(front[0], a), place(blink, a)],
        [place(back[0], c), place(back[0], c, 0.982), place(back[0], c), place(back[0], c, 0.982)],
        turn(rest_right), rest_right])

    dash = place(side[4], min(b, (CELL - 2 * MARGIN) / side[4].width), middle=weight_middle(side[4]))
    acts = sheet([[ImageOps.mirror(dash)], [dash], [place(side[5], b, lift_by=10)],
                  [place(side[6], b)], [place(side[7], b, middle=weight_middle(side[7]))]])
    return {"walk": png(walk), "idle": png(idle), "poses": png(acts),
            "portrait": png(portrait(front[0])), "figure": png(figure(front[0])),
            "bust": png(bust(front[0]))}


def main() -> None:
    check = "--check" in sys.argv
    names = [arg for arg in sys.argv[1:] if not arg.startswith("-")] or list(HEROES)
    wrong = []
    with Pool(min(len(names), 4)) as pool:
        baked = pool.map(bake, names)
    for name, pictures in zip(names, baked):
        for part, data in pictures.items():
            path = BUSTS / f"{name}.png" if part == "bust" else ART / name / f"{part}.png"
            if check:
                if not path.exists() or not same(path, data):
                    wrong.append(f"{name}/{part}")
            else:
                path.write_bytes(data)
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
    print(f"{len(names)} heroes {'checked' if check else 'baked'}")
    if wrong:
        raise SystemExit("not the baked picture: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
