#!/usr/bin/env python3
"""Bake the twelve guardians from their painted source sheets.

``notes/workflow/muse/art/5-0-0/guardians/<id>.webp`` is one picture on flat magenta, four
poses across and two down, always in this order:

    0 calm        1 breathing in    2 winding up     3 about to strike
    4 striking    5 following on    6 worn out       7 beaten, asleep

Each becomes ``assets/custom/actors/guardians/<id>.png``: the same eight poses in square
cells, one scale for all of them, feet on one line and the body's weight over the middle, so
the guardian never swells or slides when it changes pose. Which pose is shown when is the
game's business (``Spirit.GUARDIAN_POSES``).

    node scripts/python.mjs -B apps/game/tools/pack_storybook_guardians.py [--check] [id…]
"""
from __future__ import annotations

import sys
from multiprocessing import Pool
from pathlib import Path

from PIL import Image, ImageOps

from pack_storybook_world import cut, lift, png, same, scaled

GAME = Path(__file__).resolve().parents[1]
ROOT = GAME.parents[1]
SOURCE = ROOT / "notes/workflow/muse/art/5-0-0/guardians"
ART = GAME / "assets/custom/actors/guardians"

CELL = 384
COLUMNS, ROWS = 4, 2
# The feet stand this far above the cell's floor.
SOLE = 6
# Clear pixels the outline shader needs at the sides and the top.
MARGIN = 6
# How tall the calm pose is, in sheet pixels.
STAND = 292
TEXELS = 3

# id: (how tall it stands against the others, poses that are off the floor and by how much)
GUARDIANS: dict[str, tuple[float, dict[int, int]]] = {
    "forest": (1.06, {4: 14}),
    "forest_thorn": (1.1, {4: 14}),
    "field": (1.0, {0: 18, 1: 26, 2: 24, 3: 34, 4: 34, 5: 24}),
    "field_storm": (1.04, {0: 18, 1: 26, 2: 24, 3: 34, 4: 34, 5: 24}),
    "camp": (1.02, {}),
    "camp_siege": (1.06, {}),
    "frost": (0.98, {4: 44}),
    "frost_rime": (1.06, {4: 44}),
    "marsh": (0.86, {4: 44}),
    "marsh_glow": (0.94, {4: 44}),
    "ruins": (1.1, {}),
    "ruins_halo": (1.14, {}),
}


# Drawn looking to the right. Every guardian on a sheet looks left; the game turns it round.
MIRRORED = ("marsh", "marsh_glow")


def weight_middle(piece: Image.Image) -> float:
    """The column the picture balances on, so a trailing wing does not push the body aside."""
    row = piece.getchannel("A").resize((piece.width, 1), Image.BOX)
    values = list(row.getdata())
    return sum(x * v for x, v in enumerate(values)) / max(sum(values), 1)


def unsign(sheet: Image.Image) -> None:
    """Paint out the pale star the generator leaves in the lower right of the backdrop."""
    pixels = sheet.load()
    for y in range(890, 956):
        for x in range(1670, 1734):
            red, _, blue = pixels[x, y]
            if red > 232 and blue > 232:
                pixels[x, y] = (255, 0, 255)


def unstain(pose: Image.Image) -> Image.Image:
    """Take the backdrop's violet out of smoke, glow and glass that let it through."""
    data = []
    for red, green, blue, alpha in pose.getdata():
        stain = min(red, blue) - green
        if alpha and stain > 0:
            red -= round(stain * min(1.0, (blue - green) / (red - green)))
            blue -= stain
        data.append((red, green, blue, alpha))
    pose.putdata(data)
    return pose


def bake(name: str) -> bytes:
    stand, airborne = GUARDIANS[name]
    sheet = Image.open(SOURCE / f"{name}.webp").convert("RGB")
    unsign(sheet)
    poses = [unstain(pose) for pose in cut(lift(sheet), COLUMNS, ROWS)]
    if name in MIRRORED:
        poses = [ImageOps.mirror(pose) for pose in poses]
    scale = STAND * stand / poses[0].height
    for index, pose in enumerate(poses):
        room = CELL - SOLE - MARGIN - airborne.get(index, 0)
        scale = min(scale, room / pose.height, (CELL - 2 * MARGIN) / pose.width)
    out = Image.new("RGBA", (CELL * COLUMNS, CELL * ROWS))
    for index, pose in enumerate(poses):
        small = scaled(pose, pose.height * scale / TEXELS)
        left = round(CELL / 2 - weight_middle(small))
        left = max(MARGIN, min(left, CELL - MARGIN - small.width))
        top = CELL - SOLE - airborne.get(index, 0) - small.height
        out.paste(small, (index % COLUMNS * CELL + left, index // COLUMNS * CELL + top))
    return png(out)


def main() -> None:
    check = "--check" in sys.argv
    names = [arg for arg in sys.argv[1:] if not arg.startswith("-")] or list(GUARDIANS)
    wrong = []
    with Pool(min(len(names), 4)) as pool:
        baked = pool.map(bake, names)
    for name, data in zip(names, baked):
        path = ART / f"{name}.png"
        if check:
            if not path.exists() or not same(path, data):
                wrong.append(name)
        else:
            path.write_bytes(data)
    print(f"{len(names)} guardians {'checked' if check else 'baked'}")
    if wrong:
        raise SystemExit("not the baked picture: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
