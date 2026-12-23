#!/usr/bin/env python3
"""Bake the storybook places from their painted source sheets.

Every place has these source pictures in ``notes/workflow/muse/art/5-0-0/world``:

* ``<place>_large`` — 4 x 2 large objects on flat magenta,
* ``<place>_small`` — 6 x 3 small objects on flat magenta,
* ``<place>_extra`` — for some places, 4 x 2 more large objects,
* ``<place>_ground`` — three panels side by side: ground, road, water.

``shared_beacon`` holds the hearth and the gate, ``title`` the view behind the title.

This tool lifts the objects off the magenta, scales each one to the height it has in
the world, packs them into one atlas per place, makes the three grounds repeat without
a seam, and writes ``resources/rooms/kits/<place>.tres`` (a ``RoomKit``) which says
where each piece is, where its foot stands and what the room may do with it.

    node scripts/python.mjs -B apps/game/tools/pack_storybook_world.py [--check]

``--check`` bakes into memory and fails when a file on disk is different.
"""
from __future__ import annotations

import io
import sys
from multiprocessing import Pool
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

GAME = Path(__file__).resolve().parents[1]
ROOT = GAME.parents[1]
SOURCE = ROOT / "notes/workflow/muse/art/5-0-0/world"
ART = GAME / "assets/custom/world/storybook"
KITS = GAME / "resources/rooms/kits"

# Atlas pixels per world pixel. The phone shows four, the picture is painted, so three
# with linear filtering is sharp enough and a third of the memory.
TEXELS = 3
ATLAS_WIDTH = 1024
PAD = 4
GROUND_SIZE = 512
GROUND_BLEND = 64

# name, role, world height, collision radius, light (dx, dy, reach) from the foot.
# Roles: landmark, tree, block (all three stop movement), lamp (thin, no collision),
# bush, plant, stone, sign, thing (camp litter), flat (lies on the floor), float (on
# water), skip (in the source sheet, not in the game).
Piece = tuple
LARGE: dict[str, list[Piece]] = {
    "forest": [
        ("house_tree", "landmark", 150, 58, (22, 40, 74)),
        ("oak", "tree", 112, 20, None),
        ("elm", "tree", 116, 20, None),
        ("pine", "tree", 112, 21, None),
        ("boulders", "block", 50, 25, None),
        ("stump", "block", 44, 22, None),
        ("lantern_post", "lamp", 62, 0, (14, 34, 78)),
        ("log", "block", 42, 23, None),
    ],
    "field": [
        ("windmill", "landmark", 158, 54, (0, 46, 70)),
        ("blossom", "tree", 112, 20, None),
        ("meadow_tree", "tree", 112, 20, None),
        ("haystack", "block", 74, 32, None),
        ("wall", "block", 40, 26, None),
        ("scarecrow", "lamp", 62, 0, (16, 26, 66)),
        ("sheaves", "block", 50, 22, None),
        ("well", "block", 66, 28, None),
    ],
    "camp": [
        ("caravan", "landmark", 118, 60, (4, 44, 88)),
        ("tent_orange", "tree", 100, 62, (18, 12, 54)),
        ("tent_blue", "tree", 100, 60, None),
        ("stall", "block", 88, 44, (40, 40, 60)),
        ("crates", "block", 50, 25, None),
        ("barrels", "block", 48, 24, None),
        ("lantern_pole", "lamp", 74, 0, (0, 48, 88)),
        ("cookpot", "block", 48, 22, (0, 10, 84)),
    ],
    "frost": [
        ("inn", "landmark", 140, 68, (6, 40, 96)),
        ("snow_pine", "tree", 108, 21, None),
        ("tall_pine", "tree", 114, 20, None),
        ("crystals", "block", 74, 29, (0, 26, 56)),
        ("boulders", "block", 48, 26, None),
        ("snowman", "block", 58, 20, None),
        ("sled", "block", 50, 25, None),
        ("stone_lantern", "block", 62, 20, (0, 40, 84)),
    ],
    "marsh": [
        ("hut", "landmark", 136, 64, (24, 54, 78)),
        ("willow", "tree", 116, 22, None),
        ("mangrove", "tree", 112, 25, None),
        ("giant_mushroom", "tree", 96, 24, (0, 50, 80)),
        ("boulder", "block", 52, 26, None),
        ("boat", "block", 52, 27, (32, 34, 60)),
        ("cattails", "bush", 52, 0, None),
        ("float_post", "lamp", 58, 0, (18, 30, 78)),
    ],
    "ruins": [
        ("shrine", "landmark", 138, 64, (14, 80, 74)),
        ("arch", "landmark", 124, 56, None),
        ("ring_tree", "tree", 118, 44, (-32, 44, 54)),
        ("rabbit", "landmark", 104, 38, None),
        ("columns", "block", 78, 34, None),
        ("drum", "block", 52, 26, None),
        ("brazier", "block", 66, 23, (0, 40, 86)),
        ("star_table", "block", 48, 26, None),
    ],
}

# A second 4 x 2 sheet, for a place whose first one had nothing to grow at its edge.
EXTRA: dict[str, list[Piece]] = {
    "camp": [
        ("palm", "tree", 116, 19, None),
        ("coconut_palm", "tree", 108, 19, None),
        ("twin_palms", "tree", 116, 25, None),
        ("acacia", "tree", 104, 21, None),
        ("rock_tower", "block", 92, 36, None),
        ("rock_wall", "block", 60, 40, None),
        ("saguaro", "block", 70, 22, None),
        ("agave", "bush", 34, 0, None),
    ],
}

# How much of the road panel is road all the way across, where grass grows in at its sides.
ROAD_SHARE: dict[str, float] = {"field": 0.64}

# name, role, world height, light.
SMALL: dict[str, list[Piece]] = {
    "forest": [
        ("bush", "bush", 26, None), ("white_bush", "bush", 26, None),
        ("fern", "plant", 24, None), ("small_fern", "plant", 17, None),
        ("mushrooms", "plant", 18, None), ("glow_mushrooms", "plant", 18, (0, 9, 26)),
        ("grass", "plant", 17, None), ("flowers", "plant", 15, None),
        ("blue_flowers", "plant", 15, None), ("rock", "stone", 16, None),
        ("pebbles", "flat", 9, None), ("sign", "sign", 40, None),
        ("lilies", "float", 15, None), ("steps", "flat", 15, None),
        ("bridge", "skip", 40, None), ("root", "stone", 24, None),
        ("basket", "thing", 18, None), ("lanterns", "lamp", 34, (0, 20, 60)),
    ],
    "field": [
        ("bush", "bush", 26, None), ("white_bush", "bush", 26, None),
        ("wheat", "bush", 30, None), ("small_wheat", "plant", 20, None),
        ("grass", "plant", 17, None), ("sunflowers", "bush", 32, None),
        ("flowers", "plant", 15, None), ("blue_flowers", "plant", 15, None),
        ("pumpkins", "thing", 20, None), ("rock", "stone", 16, None),
        ("pebbles", "flat", 9, None), ("sign", "sign", 40, None),
        ("fence", "stone", 28, None), ("cart_wheel", "thing", 24, None),
        ("bucket", "thing", 18, None), ("lilies", "float", 15, None),
        ("bridge", "skip", 40, None), ("lanterns", "lamp", 34, (0, 20, 60)),
    ],
    "camp": [
        ("cactus", "bush", 26, None), ("dry_bush", "bush", 24, None),
        ("grass", "plant", 18, None), ("reeds", "plant", 28, None),
        ("rock", "stone", 20, None), ("pebbles", "flat", 12, None),
        ("oranges", "thing", 22, None), ("barrel", "thing", 24, None),
        ("pot", "thing", 20, None), ("sacks", "thing", 22, None),
        ("rolled_rug", "thing", 20, None), ("orange_rug", "flat", 34, None),
        ("blue_rug", "flat", 34, None), ("tea_table", "thing", 24, None),
        ("sign", "sign", 40, None), ("chest", "thing", 24, None),
        ("cushion", "thing", 15, None), ("lanterns", "lamp", 40, (0, 22, 66)),
    ],
    "frost": [
        ("bush", "bush", 25, None), ("holly", "bush", 26, None),
        ("baby_pine", "bush", 38, None), ("snow_heap", "stone", 18, None),
        ("rock", "stone", 20, None), ("pebbles", "flat", 14, None),
        ("crystal", "plant", 24, (0, 10, 26)), ("grass", "plant", 19, None),
        ("snowdrops", "plant", 18, None), ("frost_flowers", "plant", 18, None),
        ("sign", "sign", 40, None), ("fence", "stone", 28, None),
        ("firewood", "thing", 22, None), ("barrel", "thing", 25, None),
        ("snowballs", "thing", 15, None), ("skis", "thing", 32, None),
        ("floe", "float", 20, None), ("lanterns", "lamp", 38, (0, 22, 66)),
    ],
    "marsh": [
        ("bush", "bush", 26, None), ("fern", "plant", 25, None),
        ("grass", "plant", 22, None), ("reeds", "plant", 32, None),
        ("glow_mushrooms", "plant", 22, (0, 11, 32)), ("mushrooms", "plant", 20, None),
        ("lotus", "float", 20, None), ("lilies", "float", 16, None),
        ("lotus_bud", "float", 17, None), ("rock", "stone", 19, None),
        ("pebbles", "float", 14, None), ("steps", "flat", 18, None),
        ("bridge", "skip", 38, None), ("stump", "stone", 28, None),
        ("basket", "thing", 24, None), ("rope", "thing", 16, None),
        ("sign", "sign", 40, None), ("lanterns", "lamp", 38, (0, 20, 62)),
    ],
    "ruins": [
        ("bush", "bush", 26, None), ("white_bush", "bush", 26, None),
        ("fern", "plant", 23, None), ("grass", "plant", 18, None),
        ("flowers", "plant", 15, None), ("blue_flowers", "plant", 15, None),
        ("block", "stone", 24, None), ("rubble", "stone", 18, None),
        ("chips", "flat", 11, None), ("moon_tile", "flat", 22, None),
        ("star_tile", "flat", 24, None), ("urn", "thing", 26, None),
        ("column_stump", "stone", 30, None), ("teal_lantern", "lamp", 32, (0, 18, 58)),
        ("tiny_rabbit", "thing", 24, None), ("bench", "stone", 22, None),
        ("sign", "sign", 40, None), ("garland", "lamp", 36, None),
    ],
}


# The pictures were painted for a flat floor, where a tree twice as tall as the hero was tall
# enough. Beside a figure that stands up it looked like a toy: a tent nobody could enter, lights
# strung at the waist. How many times its painted height each piece stands. The radii above
# already belong to the grown piece.
GROW: dict[str, float] = {
    "house_tree": 1.5, "oak": 1.5, "elm": 1.5, "pine": 1.55, "lantern_post": 1.35,
    "windmill": 1.5, "blossom": 1.5, "meadow_tree": 1.5, "haystack": 1.2, "scarecrow": 1.3, "well": 1.2,
    "caravan": 1.45, "tent_orange": 1.8, "tent_blue": 1.8, "stall": 1.35, "lantern_pole": 1.5,
    "palm": 1.5, "coconut_palm": 1.55, "twin_palms": 1.5, "acacia": 1.5, "rock_tower": 1.3,
    "rock_wall": 1.2, "saguaro": 1.45,
    "inn": 1.55, "snow_pine": 1.55, "tall_pine": 1.55, "crystals": 1.2, "stone_lantern": 1.3, "baby_pine": 1.4,
    "hut": 1.5, "willow": 1.5, "mangrove": 1.5, "giant_mushroom": 1.4, "float_post": 1.4,
    "shrine": 1.5, "arch": 1.6, "ring_tree": 1.45, "rabbit": 1.4, "columns": 1.4, "brazier": 1.2,
    "teal_lantern": 1.6, "garland": 1.9, "lanterns": 1.9, "sign": 1.25,
}


def magenta_excess(image: Image.Image) -> Image.Image:
    """How magenta each pixel is: min(red, blue) - green, 0..255."""
    red, green, blue = image.split()
    return ImageChops.subtract(ImageChops.darker(red, blue), green)


def lift(image: Image.Image) -> Image.Image:
    """Take the magenta out of a sheet and return RGBA.

    Only colour connected to the backdrop is treated as backdrop, so a mauve stripe
    inside a tent keeps its colour, while the glow round a lantern becomes a real,
    see-through glow.
    """
    excess = magenta_excess(image)
    seed = excess.point(lambda v: 255 if v > 105 else 0)
    soft = excess.point(lambda v: 255 if v > 24 else 0)
    reach = seed
    for _ in range(24):
        grown = ImageChops.multiply(reach.filter(ImageFilter.MaxFilter(3)), soft)
        if grown.tobytes() == reach.tobytes():
            break
        reach = grown
    width, height = image.size
    source, back, mask = image.load(), excess.load(), reach.load()
    result = Image.new("RGBA", image.size)
    out = result.load()
    for y in range(height):
        for x in range(width):
            red, green, blue = source[x, y]
            if not mask[x, y]:
                out[x, y] = (red, green, blue, 255)
                continue
            alpha = 1.0 - min(back[x, y] / 238.0, 1.0)
            if alpha < 0.05:
                continue
            # C = a*F + (1-a)*magenta, solved for F.
            rest = (1.0 - alpha) * 255.0
            out[x, y] = (
                max(0, min(255, round((red - rest) / alpha))),
                max(0, min(255, round(green / alpha))),
                max(0, min(255, round((blue - rest) / alpha))),
                round(alpha * 255))
    return result


def blobs(alpha: Image.Image) -> list[tuple[int, int, int, int]]:
    """Boxes of connected marks, found on a quarter-size mask so near parts join."""
    small = alpha.point(lambda v: 255 if v > 70 else 0).resize(
        (alpha.width // 4, alpha.height // 4), Image.BOX).point(lambda v: 255 if v > 20 else 0)
    width, height = small.size
    data = bytearray(small.tobytes())
    boxes = []
    for start in range(len(data)):
        if not data[start]:
            continue
        data[start] = 0
        stack = [start]
        left = right = start % width
        top = bottom = start // width
        count = 0
        while stack:
            spot = stack.pop()
            count += 1
            x, y = spot % width, spot // width
            left, right = min(left, x), max(right, x)
            top, bottom = min(top, y), max(bottom, y)
            for ny in range(max(0, y - 1), min(height, y + 2)):
                for nx in range(max(0, x - 1), min(width, x + 2)):
                    near = ny * width + nx
                    if data[near]:
                        data[near] = 0
                        stack.append(near)
        if count >= 3:
            boxes.append((left * 4, top * 4, right * 4 + 4, bottom * 4 + 4))
    return boxes


def cut(sheet: Image.Image, columns: int, rows: int) -> list[Image.Image]:
    """One picture per cell; every mark belongs to the cell its middle is in."""
    cells: list[list[int] | None] = [None] * (columns * rows)
    for left, top, right, bottom in blobs(sheet.getchannel("A")):
        column = min(columns - 1, int((left + right) / 2 / sheet.width * columns))
        row = min(rows - 1, int((top + bottom) / 2 / sheet.height * rows))
        index = row * columns + column
        box = cells[index]
        if box is None:
            cells[index] = [left, top, right, bottom]
        else:
            cells[index] = [min(box[0], left), min(box[1], top),
                            max(box[2], right), max(box[3], bottom)]
    result = []
    for index, box in enumerate(cells):
        if box is None:
            raise SystemExit(f"cell {index} of a {columns}x{rows} sheet is empty")
        box = [max(0, box[0] - 6), max(0, box[1] - 6),
               min(sheet.width, box[2] + 6), min(sheet.height, box[3] + 6)]
        piece = sheet.crop(tuple(box))
        tight = piece.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
        result.append(piece.crop(tight))
    return result


def scaled(piece: Image.Image, world_height: float) -> Image.Image:
    height = max(1, round(world_height * TEXELS))
    width = max(1, round(piece.width * height / piece.height))
    # Premultiplied, so the edge does not pull colour out of empty pixels.
    alpha = piece.getchannel("A")
    bands = [ImageChops.multiply(band, alpha) for band in piece.split()[:3]]
    small = Image.merge("RGBA", bands + [alpha]).resize((width, height), Image.LANCZOS)
    pixels = small.load()
    for y in range(height):
        for x in range(width):
            red, green, blue, own = pixels[x, y]
            if own < 6:
                pixels[x, y] = (0, 0, 0, 0)
            elif own < 255:
                pixels[x, y] = (min(255, red * 255 // own), min(255, green * 255 // own),
                                min(255, blue * 255 // own), own)
    return small


def foot(piece: Image.Image, role: str) -> tuple[float, float]:
    """The point that touches the ground, in atlas pixels from the piece's corner."""
    if role in ("flat", "float"):
        return piece.width / 2, piece.height / 2
    alpha = piece.getchannel("A")
    band = max(2, piece.height // 8)
    base = alpha.crop((0, piece.height - band, piece.width, piece.height))
    total = weight = 0
    data = base.load()
    for y in range(band):
        for x in range(piece.width):
            if data[x, y] > 128:
                total += x
                weight += 1
    x = total / weight if weight else piece.width / 2
    # A base has depth: the middle of it is a little above its lowest pixel.
    lift_by = {"landmark": 0.12, "tree": 0.06, "block": 0.24}.get(role, 0.08)
    return x, piece.height * (1.0 - lift_by)


def repeatable(panel: Image.Image) -> Image.Image:
    """Make a panel repeat by melting its far edge into its near edge."""
    size, blend = GROUND_SIZE, GROUND_BLEND
    need = size + blend
    scale = max(need / panel.width, need / panel.height)
    if scale > 1.0:
        panel = panel.resize((round(panel.width * scale + 0.5),
                              round(panel.height * scale + 0.5)), Image.LANCZOS)
    left, top = (panel.width - need) // 2, (panel.height - need) // 2
    panel = panel.crop((left, top, left + need, top + need))
    ramp = Image.linear_gradient("L").resize((need, blend))  # 0 at the top, 255 below
    body = panel.crop((0, 0, need, size))
    body.paste(Image.composite(body.crop((0, 0, need, blend)),
                               panel.crop((0, size, need, need)), ramp), (0, 0))
    ramp = Image.linear_gradient("L").rotate(90).resize((blend, size))
    if ramp.getpixel((0, 0)) > ramp.getpixel((blend - 1, 0)):
        ramp = ramp.transpose(Image.FLIP_LEFT_RIGHT)
    out = body.crop((0, 0, size, size))
    out.paste(Image.composite(body.crop((0, 0, blend, size)),
                              body.crop((size, 0, need, size)), ramp), (0, 0))
    return out


def pack(images: list[Image.Image]) -> tuple[Image.Image, list[tuple[int, int]]]:
    order = sorted(range(len(images)), key=lambda i: (-images[i].height, i))
    spots = [(0, 0)] * len(images)
    x = y = PAD
    shelf = 0
    for index in order:
        image = images[index]
        if x + image.width + PAD > ATLAS_WIDTH:
            x, y, shelf = PAD, y + shelf + PAD, 0
        spots[index] = (x, y)
        x += image.width + PAD
        shelf = max(shelf, image.height)
    atlas = Image.new("RGBA", (ATLAS_WIDTH, y + shelf + PAD))
    for image, spot in zip(images, spots):
        atlas.paste(image, spot)
    return atlas, spots


def source(place: str, part: str) -> Image.Image:
    return Image.open(SOURCE / f"{place}_{part}.webp").convert("RGB")


def objects(place: str, part: str) -> Image.Image:
    sheet = source(place, part)
    # The generator signs the lower right corner of the backdrop; it is not an object.
    sheet.paste((255, 0, 255), (1680, 901, 1725, 946))
    return lift(sheet)


def bake(place: str) -> dict[Path, bytes]:
    rows = [(*entry[:3], entry[3], entry[4]) for entry in LARGE[place]]
    rows += [(*entry[:3], 0, entry[3]) for entry in SMALL[place]]
    pictures = cut(objects(place, "large"), 4, 2) + cut(objects(place, "small"), 6, 3)
    if place in EXTRA:
        rows += [(*entry[:3], entry[3], entry[4]) for entry in EXTRA[place]]
        pictures += cut(objects(place, "extra"), 4, 2)
    kept = [(row, scaled(picture, row[2])) for picture, row in zip(pictures, rows)
            if row[1] != "skip"]
    rows, pictures = [row for row, _ in kept], [picture for _, picture in kept]
    atlas, spots = pack(pictures)

    files: dict[Path, bytes] = {ART / f"{place}.png": png(atlas)}
    grounds = source(place, "ground")
    third = grounds.width / 3
    for index, name in enumerate(("ground", "road", "water")):
        # Keep clear of the seams between the painted panels.
        panel = grounds.crop((round(third * index + 6), 6,
                              round(third * (index + 1) - 6), grounds.height - 6))
        if name == "road" and place in ROAD_SHARE:
            keep = panel.width * ROAD_SHARE[place]
            left = round((panel.width - keep) / 2)
            panel = panel.crop((left, 0, round(left + keep), panel.height))
        files[ART / f"{place}_{name}.png"] = png(repeatable(panel))

    lines = ['[gd_resource type="Resource" script_class="RoomKit" load_steps=6 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/resources/room_kit.gd" id="script"]']
    for key, name in (("atlas", place), ("ground", f"{place}_ground"),
                      ("road", f"{place}_road"), ("water", f"{place}_water")):
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/custom/world/storybook/{name}.png" id="{key}"]')
    lines += ["", "[resource]", 'script = ExtResource("script")']
    lines += [f'{key} = ExtResource("{key}")' for key in ("atlas", "ground", "road", "water")]
    lines.append("pieces = {")
    for row, picture, spot in zip(rows, pictures, spots):
        name, role, _height, radius, light = row
        foot_x, foot_y = foot(picture, role)
        lines += [f'"{name}": {{',
                  f'"foot": Vector2({num(foot_x / TEXELS)}, {num(foot_y / TEXELS)}),',
                  f'"light": Vector3({", ".join(num(v) for v in (light or (0, 0, 0)))}),',
                  f'"grow": {GROW.get(name, 1.0)},',
                  f'"radius": {float(radius)},',
                  f'"region": Rect2({spot[0]}, {spot[1]}, {picture.width}, {picture.height}),',
                  f'"role": "{role}"', "},"]
    lines[-1] = "}"
    lines += ["}", ""]
    files[KITS / f"{place}.tres"] = "\n".join(lines).encode()
    return files


# Shared by every place: `shared_beacon` holds the hearth in four states and the gate in
# two. States of one thing must lie exactly on top of each other, so they are cut with one
# box per cell and not by their own outline.
# name, first cell, cells, box inside a 445 x 500 cell, height in world pixels.
TITLE_ROWS = 900
SHARED = [
    ("beacon", 0, 4, (20, 40, 425, 470), 105),
    ("gate", 4, 2, (25, 30, 435, 470), 96),
]


def cool_glow(image: Image.Image) -> Image.Image:
    """A thin teal flame over magenta comes off the backdrop violet; make it teal again."""
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            red, green, blue, alpha = pixels[x, y]
            violet = min(max(blue - green - 22, 0) / 40.0, 1.0)
            if alpha and violet:
                pixels[x, y] = (round(red - violet * max(red - blue * 0.45, 0)),
                                round(green + violet * max(blue * 0.9 - green, 0)), blue, alpha)
    return image


def bake_shared(_place: str = "shared") -> dict[Path, bytes]:
    sheet = objects("shared", "beacon")
    width, height = sheet.width // 4, sheet.height // 2
    files: dict[Path, bytes] = {}
    for name, first, count, box, world_height in SHARED:
        frames = []
        for cell in range(first, first + count):
            left, top = cell % 4 * width, cell // 4 * height
            frame = scaled(sheet.crop((left + box[0], top + box[1],
                                       left + box[2], top + box[3])), world_height)
            frames.append(cool_glow(frame) if name == "beacon" else frame)
        strip = Image.new("RGBA", (frames[0].width * count, frames[0].height))
        for index, frame in enumerate(frames):
            strip.paste(frame, (frame.width * index, 0))
        files[ART / f"{name}.png"] = png(strip)
    # The sky and the hill, down to where the grass stops being interesting.
    view = Image.open(SOURCE / "title.webp").convert("RGB")
    files[ART / "title.png"] = png(view.crop((0, 0, view.width, TITLE_ROWS)))
    return files


def num(value: float) -> str:
    return f"{value:.1f}".rstrip("0").rstrip(".")


def png(image: Image.Image) -> bytes:
    buffer = io.BytesIO()
    image.convert("RGBA").save(buffer, "PNG", optimize=True)
    return buffer.getvalue()


def bake_one(place: str) -> dict[Path, bytes]:
    return bake_shared() if place == "shared" else bake(place)


def same(path: Path, data: bytes) -> bool:
    """Text must match exactly; a picture must look the same.

    Two versions of the image library round a resize or squeeze a PNG differently, so a
    picture passes when it has the same size and no pixel is off by more than a hair.
    """
    if path.suffix != ".png":
        return path.read_bytes() == data
    ours, fresh = Image.open(path), Image.open(io.BytesIO(data))
    if ours.size != fresh.size or ours.mode != fresh.mode:
        return False
    if ours.mode == "RGBA":
        # What a see-through pixel would have been is nobody's business.
        backs = [Image.new("RGBA", ours.size, (128, 128, 128, 255)) for _ in range(2)]
        ours, fresh = (Image.alpha_composite(back, image).convert("RGB")
                       for back, image in zip(backs, (ours, fresh)))
    worst = max(high for _, high in ImageChops.difference(ours, fresh).getextrema())
    return worst <= 6


def main() -> None:
    check = "--check" in sys.argv
    only = [arg for arg in sys.argv[1:] if not arg.startswith("-")]
    wrong = []
    places = only or [*LARGE, "shared"]
    with Pool(min(len(places), 4)) as pool:
        baked = pool.map(bake_one, places)
    for place, files in zip(places, baked):
        for path, data in files.items():
            if check:
                if not path.exists() or not same(path, data):
                    wrong.append(str(path.relative_to(ROOT)))
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        print(f"{place}: {'checked' if check else 'baked'}")
    if wrong:
        raise SystemExit("not the baked picture:\n  " + "\n  ".join(wrong))


if __name__ == "__main__":
    main()
