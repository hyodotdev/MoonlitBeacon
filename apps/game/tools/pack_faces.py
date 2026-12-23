#!/usr/bin/env python3
"""Cut the painted face sheets into the talking pictures of the story.

``notes/workflow/muse/art/5-0-0/faces/<id>.webp`` holds one person eight times, four across and
two down on flat light grey: calm, laugh, shock, cry, angry, nervous, smug, think. That is the
order of ``StoryMoods.ALL``. Each face becomes one 300-pixel cell of ``ui/faces/<id>.webp``, all
eight at one size and standing on one line, so a change of face does not move the shoulders.
Tears, steam and stars drawn next to a head stay with it.

``guardians`` is one sheet for those who say a line or two: who stands where is written in
``StoryNights.GUARDIAN_FACES``.

From the calm face also come ``portrait.png`` of a hero and ``actors/lumi/bust.png``, and
``nari_maybe`` is Nari in a mirror: her ribbon hangs on the wrong side for anybody who looks twice.

    node scripts/python.mjs -B apps/game/tools/pack_faces.py [--check] [id…]
"""
from __future__ import annotations

import io
import sys
from array import array
from collections import deque
from multiprocessing import Pool
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter, ImageOps

GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME.parents[1] / "notes/workflow/muse/art/5-0-0/faces"
FACES = GAME / "assets/custom/ui/faces"
HEROES = GAME / "assets/custom/actors/heroes"
LUMI = GAME / "assets/custom/actors/lumi/bust.png"

CELL = 300
ACROSS, DOWN = 4, 2
PORTRAIT = 160
HERO_IDS = ("warden", "dancer", "keeper", "knight", "eclipse", "sage")
PEOPLE = HERO_IDS + (
    "lumi", "lumi_moon", "nari", "geumeum", "sol", "duri", "oki", "child", "boatman", "ricecake",
    "postman", "guardians")
# How far a colour may be from the paper and still be paper.
PAPER = 18


def cutout(sheet: Image.Image) -> tuple[Image.Image, Image.Image, list[tuple[int, ...]], array]:
    """Take the paper away and find what is left: every separate piece with its box and size."""
    width, height = sheet.size
    raw = sheet.tobytes()
    back = tuple(raw[(4 * width + 4) * 3 + i] for i in range(3))
    paper = bytearray(width * height)
    for at in range(width * height):
        r, g, b = raw[at * 3], raw[at * 3 + 1], raw[at * 3 + 2]
        if (abs(r - back[0]) <= PAPER and abs(g - back[1]) <= PAPER and abs(b - back[2]) <= PAPER
                and max(r, g, b) - min(r, g, b) <= max(back) - min(back) + 7):
            paper[at] = 1
    # Only what is joined to the edge is paper; grey inside an outline belongs to the picture.
    outside = bytearray(width * height)
    queue = deque()
    for x in range(width):
        queue.append(x)
        queue.append((height - 1) * width + x)
    for y in range(height):
        queue.append(y * width)
        queue.append(y * width + width - 1)
    while queue:
        at = queue.popleft()
        if outside[at] or not paper[at]:
            continue
        outside[at] = 1
        x = at % width
        if x > 0:
            queue.append(at - 1)
        if x < width - 1:
            queue.append(at + 1)
        if at >= width:
            queue.append(at - width)
        if at < width * (height - 1):
            queue.append(at + width)
    # Paper is piece 0; every other pixel gets the number of the piece it belongs to.
    label = array("H", (0 if o else 65535 for o in outside))
    pieces, number = [], 0
    for start in range(width * height):
        if label[start] != 65535:
            continue
        number += 1
        label[start] = number
        queue.append(start)
        left, top, right, bottom, count, darkest = width, height, 0, 0, 0, 255
        while queue:
            at = queue.popleft()
            x, y = at % width, at // width
            left, right, top, bottom = min(left, x), max(right, x), min(top, y), max(bottom, y)
            count += 1
            darkest = min(darkest, raw[at * 3 + 1])
            for near, fits in ((at - 1, x > 0), (at + 1, x < width - 1), (at - width, y > 0),
                               (at + width, y < height - 1)):
                if fits and label[near] == 65535:
                    label[near] = number
                    queue.append(near)
        # Whatever has no line in it is a smudge on the paper.
        if count > 60 and darkest < 170:
            pieces.append((left, top, right + 1, bottom + 1, count, number))
    alpha = Image.frombytes("L", (width, height), bytes(0 if o else 255 for o in outside))
    picture, thin = sheet.convert("RGBA"), sheet.convert("RGBA")
    picture.putalpha(alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8)))
    # A puff or a drop is all outline: taking an edge off it would leave dots.
    thin.putalpha(alpha.filter(ImageFilter.GaussianBlur(0.6)))
    return picture, thin, pieces, label


def filled(part: Image.Image) -> Image.Image:
    """A puff of steam is drawn as a line that does not quite close. White goes inside it:
    wherever there is line on three sides out of four."""
    width, height = part.size
    line = [v > 100 for v in part.getchannel("A").tobytes()]
    across = [[x for x in range(width) if line[y * width + x]] for y in range(height)]
    along = [[y for y in range(height) if line[y * width + x]] for x in range(width)]
    inside = bytes(
        255 if bool(across[y] and across[y][0] <= x) + bool(across[y] and across[y][-1] >= x)
        + bool(along[x] and along[x][0] <= y) + bool(along[x] and along[x][-1] >= y) >= 3 else 0
        for y in range(height) for x in range(width))
    under = Image.new("RGBA", part.size, (255, 255, 255, 0))
    under.putalpha(Image.frombytes("L", part.size, inside))
    under.alpha_composite(part)
    return under


def faces(name: str) -> list[Image.Image]:
    sheet = Image.open(SOURCE / f"{name}.webp").convert("RGB")
    picture, thin, pieces, label = cutout(sheet)
    pieces.sort(key=lambda p: -p[4])
    heads = pieces[:ACROSS * DOWN]
    if len(heads) < ACROSS * DOWN or heads[-1][4] * 3 < heads[0][4]:
        raise SystemExit(f"{name}: did not find eight separate heads")
    heads.sort(key=lambda p: p[1] + p[3])
    rows = [sorted(heads[r * ACROSS:(r + 1) * ACROSS], key=lambda p: p[0]) for r in range(DOWN)]
    heads = [head for row in rows for head in row]
    # The shoulders are cut off flat and drawn alike: they carry the middle, not a hat or a hand.
    middles = []
    for head in heads:
        foot = picture.getchannel("A").crop((head[0], head[3] - 14, head[2], head[3] - 4)).getbbox()
        middles.append(head[0] + (foot[0] + foot[2]) / 2)
    owned = {i: [head] for i, head in enumerate(heads)}
    for piece in pieces[ACROSS * DOWN:]:
        # Whose it is, is told by the gap to a head, not by its middle: a star beside a tilted
        # head can be nearer to the middle of the one before.
        nearest = min(owned, key=lambda i: (
            max(heads[i][0] - piece[2], piece[0] - heads[i][2], 0) ** 2
            + max(heads[i][1] - piece[3], piece[1] - heads[i][3], 0) ** 2))
        owned[nearest].append(piece)
    tall = max(h[3] - h[1] for h in heads)
    reach = max(max(m - h[0], h[2] - m) for h, m in zip(heads, middles))
    side = round(min(max(tall * 1.03, reach * 2.02), tall * 1.2))
    out = []
    for i, (head, middle) in enumerate(zip(heads, middles)):
        left, top = round(middle - side / 2), head[3] - 3 - side
        cell = Image.new("RGBA", (side, side))
        for piece in owned[i]:
            box = (max(piece[0] - 2, left if piece is head else 0), max(piece[1] - 2, top, 0),
                   min(piece[2] + 2, left + side if piece is head else sheet.width),
                   min(piece[3] + 2, top + side))
            if box[2] > box[0] and box[3] > box[1]:
                part = (picture if piece is head else thin).crop(box)
                # A neighbour's steam may reach into this box; only the piece itself is taken.
                own = Image.frombytes("L", part.size, bytes(
                    255 if label[y * sheet.width + x] == piece[5] else 0
                    for y in range(box[1], box[3]) for x in range(box[0], box[2])))
                part.putalpha(ImageChops.darker(
                    part.getchannel("A"), own.filter(ImageFilter.MaxFilter(3))))
                if piece is not head:
                    part = filled(part)
                # A mark that would hang over the edge moves in, close to the head.
                x = box[0] - left if piece is head else min(max(box[0] - left, 0), side - part.width)
                cell.alpha_composite(part, (x, box[1] - top))
        out.append(cell.convert("RGBa").resize((CELL, CELL), Image.LANCZOS).convert("RGBA"))
    return out


def webp(image: Image.Image) -> bytes:
    data = io.BytesIO()
    image.save(data, "WEBP", quality=88, method=6, alpha_quality=95)
    return data.getvalue()


def png(image: Image.Image) -> bytes:
    data = io.BytesIO()
    image.save(data, "PNG", optimize=True)
    return data.getvalue()


def bake(name: str) -> dict[Path, bytes]:
    cells = faces(name)

    def sheet_of(pictures: list[Image.Image]) -> bytes:
        sheet = Image.new("RGBA", (CELL * ACROSS, CELL * DOWN))
        for i, cell in enumerate(pictures):
            sheet.paste(cell, (i % ACROSS * CELL, i // ACROSS * CELL))
        return webp(sheet)

    files = {FACES / f"{name}.webp": sheet_of(cells)}
    if name == "nari":
        files[FACES / "nari_maybe.webp"] = sheet_of([ImageOps.mirror(cell) for cell in cells])
    if name in HERO_IDS:
        files[HEROES / name / "portrait.png"] = png(
            cells[0].convert("RGBa").resize((PORTRAIT, PORTRAIT), Image.LANCZOS).convert("RGBA"))
    if name == "lumi":
        files[LUMI] = png(cells[0])
    return files


def same(path: Path, data: bytes) -> bool:
    if not path.exists():
        return False
    old, new = Image.open(path).convert("RGBA"), Image.open(io.BytesIO(data)).convert("RGBA")
    if old.size != new.size:
        return False
    # Encoders differ by a shade from one machine to the next.
    return max(high for _, high in ImageChops.difference(old, new).getextrema()) <= 24


def main() -> int:
    check = "--check" in sys.argv[1:]
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or list(PEOPLE)
    FACES.mkdir(parents=True, exist_ok=True)
    stale = []
    with Pool(min(len(names), 4)) as pool:
        for files in pool.imap(bake, names):
            for path, data in files.items():
                if not check:
                    path.write_bytes(data)
                elif not same(path, data):
                    stale.append(str(path.relative_to(GAME)))
    if stale:
        print("stale faces:", ", ".join(stale))
        return 1
    print(f"{len(names)} face sheets {'match' if check else 'baked'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
