#!/usr/bin/env python3
"""Cut the pictures of the player-care site out of the game's own art.

    node scripts/python.mjs apps/player-care/tools/build_art.py

Nothing is drawn here. The site shows the same faces, beacons and things as the game, only
smaller. The results in art/ are committed; run this again after one of the originals changed.
"""

from pathlib import Path
from shutil import copyfile

from PIL import Image

APP = Path(__file__).resolve().parents[1]
UI = APP.parent / "game/assets/custom/ui"
OUT = APP / "art"

# A sheet of faces is four across and two down: calm, laughing, startled, crying,
# then angry, afraid, sly, thinking.
FACES = {
    "face_privacy": ("warden", 0),
    "face_terms": ("sol", 0),
    "face_support": ("postman", 1),
    "face_lost": ("oki", 2),
}
HEROES = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
MENU = ["beacon_off", "beacon_on", "book", "chest", "cog", "ghost", "pouch", "shrine",
        "signpost", "swords", "trophy"]
ICONS = ["lantern_familiar", "second_light", "sharp_moon"]


def save(picture: Image.Image, name: str, quality: int = 86) -> None:
    picture.save(OUT / f"{name}.webp", quality=quality, method=6)


def main() -> None:
    OUT.mkdir(exist_ok=True)
    for name, (who, place) in FACES.items():
        sheet = Image.open(UI / f"faces/{who}.webp").convert("RGBA")
        side = sheet.width // 4
        left, top = place % 4 * side, place // 4 * side
        save(sheet.crop((left, top, left + side, top + side)), name)
    for hero in HEROES:
        save(Image.open(UI / f"portraits/{hero}.png").convert("RGBA"), f"hero_{hero}")
    for thing in MENU:
        save(Image.open(UI / f"menu/{thing}.png").convert("RGBA"), thing)
    for thing in ICONS:
        save(Image.open(UI / f"icons/{thing}.png").convert("RGBA").resize((112, 112), Image.LANCZOS), thing)
    # The letter lies in the corner of a large empty picture.
    letter = Image.open(UI / "busts/letter.png").convert("RGBA")
    letter = letter.crop(letter.getbbox())
    letter.thumbnail((132, 132), Image.LANCZOS)
    card = Image.new("RGBA", (144, 144))
    card.alpha_composite(letter, ((144 - letter.width) // 2, (144 - letter.height) // 2))
    save(card, "letter")
    save(Image.open(UI / "paper/grain.png").convert("RGB").resize((320, 320), Image.LANCZOS), "grain", 60)
    copyfile(UI / "paper/seal_win.svg", OUT / "seal.svg")
    copyfile(APP.parent / "docs/static/img/logo.png", OUT / "icon.png")


if __name__ == "__main__":
    main()
