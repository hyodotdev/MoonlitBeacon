#!/usr/bin/env python3
"""Bake the relic icons, the bullets and the pickups from their painted sheets.

The sheets are in ``notes/workflow/muse/art/5-0-0/items``, five pictures across and three down on
flat magenta: ``icons-a`` and ``icons-b`` (the 25 relics, hearts, shard, coin and chest),
``icons-ui`` (menus and the heads-up display) and ``shots`` (bullets of both sides and things
to pick up). ``keepsakes`` holds six, three across: what stands beside a beacon in each place.
``treasures`` and ``moon-rabbit`` hold eight each, four across: what is worth leaving the road for.

    node scripts/python.mjs -B apps/game/tools/pack_storybook_items.py            # write
    node scripts/python.mjs -B apps/game/tools/pack_storybook_items.py --check    # is it what is here
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_storybook_guardians import unsign, unstain  # noqa: E402
from pack_storybook_world import cut, lift, png, same  # noqa: E402

GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME.parents[1] / "notes/workflow/muse/art/5-0-0/items"
CUSTOM = GAME / "assets/custom"

ICON = 144
RELICS_A = ("comet_call", "comet_trail", "dew_hunter", "heavy_arrow", "lantern_familiar",
            "light_step", "long_blade", "moon_burst", "moon_dash", "moon_ring",
            "moon_ripple", "moon_ward", "pierce_arrow", "quick_arrow", "second_light")
RELICS_B = ("shadow_veil", "sharp_moon", "star_magnet", "swift_hand", "thorn_bloom",
            "tough_life", "twin_arrow", "warm_beacon", "wide_arc", "winter_bell")
HEART_FULL, HEART_EMPTY, SHARD, COIN, CHEST = 10, 11, 12, 13, 14
MENU = ("cog", "trophy", "book", "pouch", "shrine", "signpost", "cottage", "watch", "ghost",
        "lock", "beacon_on", "beacon_off", "swords", "map", "crown")
# Cells of the shots sheet.
ORB, BOLT, STAR_BOLT, BALL, BLADE_VIOLET, RING, STAR, SPARK_HEART = 0, 1, 6, 7, 8, 9, 12, 13


def crisp(piece: Image.Image) -> Image.Image:
    """Let the outer reach of a glow go, so it never ends in the edge of its cell."""
    alpha = piece.getchannel("A").point(lambda v: max(0, round((v - 45) * 255 / 210)))
    piece.putalpha(alpha)
    return piece.crop(alpha.getbbox())


def sheet(name: str, violet: tuple[int, ...] = (), rows: int = 3,
          columns: int = 5) -> list[Image.Image]:
    """Every picture. Those in `violet` are meant to be that colour and keep it."""
    art = Image.open(SOURCE / f"{name}.webp").convert("RGB")
    unsign(art)
    return [crisp(piece if index in violet else unstain(piece))
            for index, piece in enumerate(cut(lift(art), columns, rows))]


def fit(piece: Image.Image, width: int, height: int, box: tuple[int, int],
        narrow: float = 1.0) -> Image.Image:
    """The picture in the middle of a cell, as large as `box` allows."""
    ratio = min(box[0] / piece.width, box[1] / piece.height)
    size = (max(1, round(piece.width * ratio * narrow)), max(1, round(piece.height * ratio)))
    small = piece.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
    cell = Image.new("RGBA", (width, height))
    cell.alpha_composite(small, ((width - size[0]) // 2, (height - size[1]) // 2))
    return cell


def row(cells: list[Image.Image]) -> bytes:
    out = Image.new("RGBA", (sum(cell.width for cell in cells), cells[0].height))
    left = 0
    for cell in cells:
        out.paste(cell, (left, 0))
        left += cell.width
    return png(out)


def standing(pieces: list[Image.Image], cell: int, tallest: int, columns: int) -> bytes:
    """States of one thing on one floor line, all at one scale, so they can change in place."""
    ratio = tallest / max(piece.height for piece in pieces)
    out = Image.new("RGBA", (cell * columns, cell * math.ceil(len(pieces) / columns)))
    for index, piece in enumerate(pieces):
        size = (round(piece.width * ratio), round(piece.height * ratio))
        small = piece.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        left, _, right, _ = small.crop((0, size[1] * 3 // 4, *size)).getbbox()
        at = (index % columns * cell + cell // 2 - (left + right) // 2,
              (index // columns + 1) * cell - size[1] - 2)
        frame = Image.new("RGBA", out.size)
        frame.paste(small, at)
        out.alpha_composite(frame)
    return png(out)


def dyed(piece: Image.Image, hue: int, fill: float = 1.0) -> Image.Image:
    """The same picture in another colour; light and dark stay where they are."""
    alpha = piece.getchannel("A")
    _, saturation, value = piece.convert("RGB").convert("HSV").split()
    saturation = saturation.point(lambda v: round(v * fill))
    out = Image.merge("HSV", (Image.new("L", piece.size, hue), saturation, value)).convert("RGB")
    out.putalpha(alpha)
    return out


def burst(size: int, rays: int) -> Image.Image:
    """A soft white star: where a shot lands. The game gives it the hero's colour."""
    out = Image.new("RGBA", (size, size))
    pixels = out.load()
    half = size / 2
    for y in range(size):
        for x in range(size):
            dx, dy = (x + 0.5 - half) / half, (y + 0.5 - half) / half
            reach = math.hypot(dx, dy)
            point = abs(math.cos(math.atan2(dy, dx) * rays / 2)) ** 5
            light = max(0.0, 1 - reach / (0.42 + 0.55 * point)) ** 1.1
            pixels[x, y] = (255, 255, 255, round(255 * min(1.0, light * 1.7)))
    return out


def glint(size: int, length: float, thick: float, shine: float) -> Image.Image:
    """A thin lens of light across the middle of a cell: the edge of a swung blade."""
    out = Image.new("RGBA", (size, size))
    pixels = out.load()
    half = size / 2
    for y in range(size):
        for x in range(size):
            across, along = abs(x + 0.5 - half) / half, abs(y + 0.5 - half) / half
            if along >= length:
                continue
            width = thick * (1 - (along / length) ** 2)
            light = max(0.0, 1 - across / width) if width > 0 else 0
            pixels[x, y] = (255, 255, 255, round(255 * min(1.0, light * 1.5) * shine))
    return out


def bake() -> dict[Path, bytes]:
    first, second, shots = sheet("icons-a"), sheet("icons-b"), sheet("shots", (BLADE_VIOLET,))
    files: dict[Path, bytes] = {}
    for names, pieces in ((RELICS_A, first), (RELICS_B, second)):
        for name, piece in zip(names, pieces):
            files[CUSTOM / f"ui/icons/{name}.png"] = png(fit(piece, ICON, ICON, (136, 136)))
    for name, piece in (*zip(MENU, sheet("icons-ui")), ("shard", second[SHARD]),
                        ("coin", second[COIN]), ("chest", second[CHEST])):
        files[CUSTOM / f"ui/menu/{name}.png"] = png(fit(piece, 96, 96, (92, 92)))
    files[CUSTOM / "ui/heart.png"] = row([
        fit(second[HEART_FULL], 64, 64, (58, 58)),
        fit(second[HEART_EMPTY], 64, 64, (58, 58)),
        fit(shots[SPARK_HEART], 64, 64, (58, 58))])
    # A turning star: broad, three quarters, thin, three quarters.
    files[CUSTOM / "items/pickups/power_gem.png"] = row([
        fit(shots[STAR], 96, 96, (90, 90), narrow) for narrow in (1.0, 0.8, 0.45, 0.8)])
    # A moon ember is the fire bolt standing on its head: a flame, blue or gold.
    flame = shots[BOLT].transpose(Image.ROTATE_270)
    files[CUSTOM / "items/pickups/moon_embers.png"] = row([
        fit(dyed(flame, 142, 0.85), 48, 80, (44, 76)), fit(dyed(flame, 30), 48, 80, (44, 76))])
    # One cell a hero, in the order of `Hero.AttackProfile`.
    files[CUSTOM / "items/projectiles/moon_arrow.png"] = row([
        fit(dyed(second[1], 146, 0.42), 96, 96, (76, 76)),
        fit(shots[BLADE_VIOLET], 96, 96, (92, 76)),
        fit(shots[STAR_BOLT], 96, 96, (94, 64)),
        fit(shots[BALL], 96, 96, (84, 84)),
        fit(dyed(shots[RING], 28), 96, 96, (92, 92)),
        fit(dyed(shots[STAR_BOLT], 116, 0.8), 96, 96, (94, 64))])
    # One keepsake a place, in the order of `Expedition.TERRAINS`.
    files[CUSTOM / "world/places/motifs.png"] = row([
        fit(piece, 128, 128, (122, 122)) for piece in sheet("keepsakes", (0,), 2, 3)])
    for name, target in (("treasures", "treasures"), ("moon-rabbit", "moon_rabbit")):
        files[CUSTOM / f"world/storybook/{target}.png"] = standing(
            sheet(name, (), 2, 4), 160, 154, 4)
    files[CUSTOM / "items/fx/shot_burst.png"] = png(burst(96, 8))
    files[CUSTOM / "items/fx/moon_slash.png"] = row([
        glint(96, *shape) for shape in (
            (0.5, 0.10, 0.9), (0.8, 0.16, 1.0), (0.7, 0.10, 0.7), (0.5, 0.05, 0.4))])
    # One cell a colour, in the order of `BulletField.Tint`.
    orb = shots[ORB]
    files[CUSTOM / "items/projectiles/hostile_moon_bolt.png"] = row([
        fit(piece, 64, 64, (62, 62)) for piece in (
            orb, dyed(orb, 105, 0.9), dyed(orb, 30), dyed(orb, 192, 0.8), dyed(orb, 142, 0.85))])
    return files


def main() -> None:
    check = "--check" in sys.argv
    wrong = []
    files = bake()
    for path, data in files.items():
        if not check:
            path.write_bytes(data)
        elif not path.exists() or not same(path, data):
            wrong.append(str(path.relative_to(GAME)))
    print(f"{len(files)} item pictures {'checked' if check else 'baked'}")
    if wrong:
        raise SystemExit("not the baked picture: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
