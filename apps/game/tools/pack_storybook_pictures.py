#!/usr/bin/env python3
"""Pack the full pictures: Lumi's lodge (wide and tall), the start-up picture (the moon of the title alone,
`tools/shot_title.tscn -- 1.05 1024x576 moon`), the app icon in
its four sizes and the shop window: the hill of the title with everybody on it
(`tools/shot_title.tscn -- 3 2048x1000 still`), which `build_store_graphics.py` turns into the Play
feature graphic.

    node scripts/python.mjs -B apps/game/tools/pack_storybook_pictures.py [--check | --letters]

The painted pictures are kept as notes/workflow/muse/art/5-0-0/pictures/*.webp. A room plate
keeps its size: `gate_lodge.gd` places the walls, the desk and the gate by fractions of it.
The icon is a crescent moon with the beacon's fire burning in it, cut by `cut_app_icon.py`: a
square for iOS and the stores, and two layers of the same picture for
Android, and one flat white shape for its themed icons. `build_app_icon_assets.py` checks the files.
"""

from __future__ import annotations

import io
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_storybook_world import same  # noqa: E402

GAME = Path(__file__).resolve().parents[1]
SOURCES = GAME.parents[1] / "notes/workflow/muse/art/5-0-0/pictures"
PICTURES = {
    "room-wide": ("assets/custom/world/lodge/room_wide.png", (1881, 836)),
    "room-tall": ("assets/custom/world/lodge/room_tablet.png", (1448, 1086)),
    "splash": ("assets/custom/ui/boot_splash.png", (2048, 1152)),
}
ICON = "assets/custom/ui/app_icon_"
ICON_PARTS = GAME.parents[1] / "notes/release/store-assets/source"
LAUNCHER = 192


def png(picture: Image.Image) -> bytes:
    out = io.BytesIO()
    picture.convert("RGBA").save(out, "PNG", optimize=True)
    return out.getvalue()


def icons() -> dict[str, bytes]:
    square, back, front, mono = (Image.open(ICON_PARTS / f"icon-{part}.png").convert("RGBA")
                                 for part in ("square", "back", "front", "mono"))
    return {
        f"{ICON}master.png": png(square),
        f"{ICON}main.png": png(square.resize((LAUNCHER, LAUNCHER), Image.Resampling.LANCZOS)),
        f"{ICON}foreground.png": png(front),
        f"{ICON}background.png": png(back),
        f"{ICON}monochrome.png": png(mono),
    }


WINDOW_TARGET = "../../notes/release/store-assets/source/feature-painted.png"
INK, IVORY, GOLD = (30, 32, 74), (255, 250, 232), (255, 212, 96)
LETTERS = SOURCES / "window-letters.png"
WORDS = (("Moonlit", 120, IVORY), ("Beacon", 292, GOLD))
WORDS_PART = 206


def draw_letters() -> Image.Image:
    """The title's letters: one word's outline in red, the other's in green, the letters in blue.

    Kept as a picture, because each build of the font library draws an edge its own way.
    """
    font = ImageFont.truetype(str(GAME / "assets/third_party/fonts/MoonlitBeaconHand.ttf"), 168)
    inks, letters = [], Image.new("L", (2048, 1000))
    for word, y, _ in WORDS:
        ink = Image.new("L", letters.size)
        ImageDraw.Draw(ink).text((1024, y), word, font=font, fill=255, anchor="mm", stroke_width=16)
        inks.append(ink)
        ImageDraw.Draw(letters).text((1024, y), word, font=font, fill=255, anchor="mm")
    return Image.merge("RGB", (*inks, letters))


def shop_window() -> Image.Image:
    """Drawn at twice the size and brought down, so every edge is soft."""
    art = Image.open(SOURCES / "window.webp").convert("RGB")
    *inks, letters = Image.open(LETTERS).convert("RGB").split()
    for ink, (_, y, colour) in zip(inks, WORDS):
        # Both words' letters share a layer; each takes its own half.
        half = Image.new("L", art.size)
        top = 0 if y < WORDS_PART else WORDS_PART
        band = (0, top, art.width, WORDS_PART if top == 0 else art.height)
        half.paste(letters.crop(band), band[:2])
        glow = ink.filter(ImageFilter.GaussianBlur(14)).point(lambda v: round(v * 0.6))
        art.paste((16, 26, 66), mask=glow)
        art.paste(INK, (0, 6), mask=ink)
        art.paste(INK, mask=ink)
        art.paste(colour, mask=half)
    return art.resize((1024, 500), Image.Resampling.LANCZOS)


def bake() -> dict[str, bytes]:
    files = {}
    for name, (target, size) in PICTURES.items():
        picture = Image.open(SOURCES / f"{name}.webp").convert("RGB")
        files[target] = png(picture.resize(size, Image.Resampling.LANCZOS))
    return files | icons() | {WINDOW_TARGET: png(shop_window())}


def apart(path: Path, data: bytes) -> str:
    """How far off and where, so a failure on another machine can be read from its log."""
    ours, fresh = (Image.open(one).convert("RGB") for one in (path, io.BytesIO(data)))
    if ours.size != fresh.size:
        return f"{ours.size} against {fresh.size}"
    off = ImageChops.difference(ours, fresh).convert("L")
    return f"by up to {off.getextrema()[1]} in {off.point(lambda v: 255 * (v > 4)).getbbox()}"


def main() -> int:
    check = "--check" in sys.argv
    if "--letters" in sys.argv:
        draw_letters().save(LETTERS, optimize=True)
    files = bake()
    stale = []
    for target, data in files.items():
        path = GAME / target
        if not check:
            path.write_bytes(data)
        elif not path.is_file():
            stale.append(f"{target}: missing")
        elif not same(path, data):
            stale.append(f"{target}: {apart(path, data)}")
    for target in stale:
        print(f"differs from a fresh bake: {target}")
    print(f"{len(files) - len(stale)}/{len(files)} pictures " + ("match" if check else "baked"))
    return 1 if stale else 0


if __name__ == "__main__":
    raise SystemExit(main())
