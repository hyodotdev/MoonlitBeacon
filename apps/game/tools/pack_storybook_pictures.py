#!/usr/bin/env python3
"""Pack the full pictures: Lumi's lodge (wide and tall), the terrace before the moon gate,
the start-up picture, the app icon in its four sizes and the shop window: the six heroes
before the title's hills, which `build_store_graphics.py` turns into the Play feature graphic.

    node scripts/python.mjs -B apps/game/tools/pack_storybook_pictures.py [--check | --letters]

The painted pictures are kept as notes/workflow/muse/art/5-0-0/pictures/*.webp. A room plate
keeps its size: `gate_lodge.gd` places the walls, the desk and the gate by fractions of it.
The icon is the painted Warden (`icon-warden`) before a night sky drawn here, so the round
Android icon and the square iOS one show the same picture. `build_app_icon_assets.py` checks
the four files and writes the site's logo and favicon from them.
"""

from __future__ import annotations

import io
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_storybook_guardians import unstain  # noqa: E402
from pack_storybook_world import lift, same  # noqa: E402

GAME = Path(__file__).resolve().parents[1]
SOURCES = GAME.parents[1] / "notes/workflow/muse/art/5-0-0/pictures"
PICTURES = {
    "room-wide": ("assets/custom/world/lodge/room_wide.png", (1881, 836)),
    "room-tall": ("assets/custom/world/lodge/room_tablet.png", (1448, 1086)),
    "gate": ("assets/gate/moon_gate_title.png", (1672, 941)),
    "splash": ("assets/custom/ui/boot_splash.png", (2048, 1152)),
}
ICON = "assets/custom/ui/app_icon_"
MASTER, LAUNCHER, LAYER = 1024, 192, 432
# Where the square the Warden is painted on goes in Android's 432 px layer: the hood inside the
# circle no mask cuts, the shoulders running out below what any mask shows.
WARDEN_SIZE, WARDEN_TOP = 310, 40


def png(picture: Image.Image) -> bytes:
    out = io.BytesIO()
    picture.convert("RGBA").save(out, "PNG", optimize=True)
    return out.getvalue()


def night(size: int, centre: tuple[float, float], radius: float) -> Image.Image:
    """Blue to violet, a few stars and a big crescent round `centre` (all shares of `size`)."""
    top, bottom = Image.new("RGB", (1, 1), (38, 66, 150)), Image.new("RGB", (1, 1), (112, 74, 176))
    fade = Image.linear_gradient("L").resize((size, size))
    sky = Image.composite(bottom.resize((size, size)), top.resize((size, size)), fade)
    x, y, reach = centre[0] * size, centre[1] * size, radius * size

    def disc(at_x: float, at_y: float, r: float) -> Image.Image:
        big = Image.new("L", (size * 2, size * 2))
        ImageDraw.Draw(big).ellipse(
            [2 * (at_x - r), 2 * (at_y - r), 2 * (at_x + r), 2 * (at_y + r)], fill=255)
        return big.resize((size, size), Image.Resampling.LANCZOS)

    halo = disc(x, y, reach * 1.02).filter(ImageFilter.GaussianBlur(size * 0.07))
    sky = Image.composite(Image.new("RGB", sky.size, (150, 138, 226)), sky,
                          halo.point(lambda v: round(v * 0.6)))
    stars = Image.new("L", (size * 2, size * 2))
    pen, dice = ImageDraw.Draw(stars), random.Random(5)
    for _ in range(46):
        at_x, at_y = dice.random() * size * 2, dice.random() * size * 2
        r = dice.choice((0.0022, 0.0032, 0.0032, 0.0062)) * size * 2
        pen.ellipse([at_x - r, at_y - r, at_x + r, at_y + r], fill=dice.choice((150, 200, 255)))
    sky = Image.composite(Image.new("RGB", sky.size, (255, 244, 205)), sky,
                          stars.resize((size, size), Image.Resampling.LANCZOS))
    moon = ImageChops.subtract(
        disc(x, y, reach), disc(x + reach * 0.13, y - reach * 0.05, reach * 0.885))
    glow = moon.filter(ImageFilter.GaussianBlur(size * 0.025))
    sky = Image.composite(Image.new("RGB", sky.size, (255, 226, 150)), sky,
                          glow.point(lambda v: round(v * 0.8)))
    return Image.composite(Image.new("RGB", sky.size, (255, 246, 208)), sky, moon)


def warden() -> Image.Image:
    """The painted figure alone: what hangs together with the middle of the picture."""
    figure = lift(Image.open(SOURCES / "icon-warden.webp").convert("RGB"))
    body = figure.getchannel("A").point(lambda v: 255 if v > 8 else 0)
    ImageDraw.floodfill(body, (body.width // 2, body.height // 2), 128)
    keep = body.point(lambda v: 255 if v == 128 else 0)
    figure.putalpha(ImageChops.multiply(figure.getchannel("A"), keep))
    return unstain(figure)


def sized(piece: Image.Image, size: int) -> Image.Image:
    return piece.convert("RGBa").resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")


def icons() -> dict[str, bytes]:
    figure = warden()
    square = night(MASTER, (0.5, 0.48), 0.455).convert("RGBA")
    square.alpha_composite(sized(figure, MASTER))
    layer = Image.new("RGBA", (LAYER, LAYER))
    small = sized(figure, WARDEN_SIZE)
    left = (LAYER - WARDEN_SIZE) // 2
    layer.alpha_composite(small, (left, WARDEN_TOP))
    # The cloak goes on to the end of the layer, for launchers that slide it about.
    end = WARDEN_TOP + WARDEN_SIZE - 2
    hem = layer.crop((0, end - 1, LAYER, end)).resize((LAYER, LAYER - end))
    layer.paste(hem, (0, end))
    return {
        f"{ICON}master.png": png(square),
        f"{ICON}main.png": png(square.resize((LAUNCHER, LAUNCHER), Image.Resampling.LANCZOS)),
        f"{ICON}foreground.png": png(layer),
        f"{ICON}background.png": png(night(LAYER, (0.5, 0.485), 0.305)),
    }


# Who stands where in the shop window, back row first: name, middle, feet, height in 1024x500.
WINDOW = (("sage", 262, 410, 150), ("eclipse", 770, 410, 150), ("knight", 350, 440, 166),
          ("dancer", 684, 440, 166), ("keeper", 596, 470, 172), ("warden", 468, 484, 226))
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
    hills = Image.open(GAME / "assets/custom/world/storybook/title.png").convert("RGB")
    tall = round(hills.width * 500 / 1024)
    hills = hills.crop((0, hills.height - tall, hills.width, hills.height))
    art = ImageEnhance.Brightness(
        hills.resize((2048, 1000), Image.Resampling.LANCZOS)).enhance(1.12).convert("RGBA")
    for name, x, y, height in WINDOW:
        figure = Image.open(GAME / f"assets/custom/actors/heroes/{name}/figure.png").convert("RGBA")
        figure = figure.crop(figure.getbbox())
        wide = round(figure.width * height * 2 / figure.height)
        figure = figure.resize((wide, height * 2), Image.Resampling.LANCZOS)
        shadow = Image.new("L", art.size)
        ImageDraw.Draw(shadow).ellipse(
            [2 * x - wide * 0.36, 2 * y - 12, 2 * x + wide * 0.36, 2 * y + 12], fill=130)
        art.paste((6, 14, 30), mask=shadow.filter(ImageFilter.GaussianBlur(6)))
        art.alpha_composite(figure, (round(2 * x - wide / 2), 2 * y - figure.height))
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
    return art.convert("RGB").resize((1024, 500), Image.Resampling.LANCZOS)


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
