#!/usr/bin/env python3
"""Cut the pictures of the player-care site out of the game's own art.

    node scripts/python.mjs apps/player-care/tools/build_art.py
    node scripts/python.mjs apps/player-care/tools/build_art.py --shots <folder>

The second line makes the pictures of the start page out of photographs of the running game; the
README says how they are taken.

Nothing is drawn here. The site shows the same faces, beacons and things as the game, only
smaller. The results in art/ are committed; run this again after one of the originals changed.
`icon.png`, `hills.svg` and `hand.woff2` are not made here.
"""

import sys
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
    "face_sol": ("sol", 7),
    "face_postman": ("postman", 7),
    "face_oki": ("oki", 7),
    "face_boatman": ("boatman", 7),
    "face_ricecake": ("ricecake", 7),
}
# Photograph of the game -> name on the site, the part of it to keep (left, top, right, bottom as
# shares of the picture), width.
SHOTS = {
    "wide_title": ("title_wide", (0, 0, 1, 1), 2240),
    "5_640": ("title_tall", (0, 0.14, 1, 0.93), 960),
    "frost_001": ("trailer", (0.1, 0, 0.8916, 1), 1280),
    "field_003": ("row_dodge", (0.1, 0.02, 0.8126, 1), 1100),
    "forest_001": ("row_beacon", (0.1, 0, 0.8126, 0.98), 1100),
    "blades_003": ("row_blades", (0.18, 0.03, 0.8926, 1.0), 1100),
    "c-forest_000": ("place_forest", (0.14, 0, 0.86, 1), 720),
    "c-field_000": ("place_field", (0.1, 0, 0.82, 1), 720),
    "c-camp_000": ("place_camp", (0.28, 0, 1, 1), 720),
    "c-frost_000": ("place_frost", (0.1, 0, 0.82, 1), 720),
    "c-marsh_000": ("place_marsh", (0.28, 0, 1, 1), 720),
    "c-ruins_000": ("place_ruins", (0.28, 0, 1, 1), 720),
}
HEROES = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
MENU = ["beacon_off", "beacon_on", "book", "chest", "cog", "ghost", "pouch", "shrine",
        "signpost", "swords", "trophy"]


def save(picture: Image.Image, name: str, quality: int = 86) -> None:
    picture.save(OUT / f"{name}.webp", quality=quality, method=6)


def shots(folder: Path) -> None:
    for name, (out, (left, top, right, bottom), width) in SHOTS.items():
        picture = Image.open(folder / f"{name}.png").convert("RGB")
        wide, high = picture.size
        picture = picture.crop((round(left * wide), round(top * high), round(right * wide), round(bottom * high)))
        picture = picture.resize((width, round(picture.height * width / picture.width)), Image.LANCZOS)
        save(picture, out, 80)
        if out == "title_wide":
            # What a chat or a search shows beside the link. Not every one of them reads WebP.
            part = picture.crop((0, picture.height - 1176, 2240, picture.height))
            part.resize((1200, 630), Image.LANCZOS).save(OUT / "share.jpg", quality=84, optimize=True)


def main() -> None:
    if len(sys.argv) == 3 and sys.argv[1] == "--shots":
        shots(Path(sys.argv[2]))
        return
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
    # The letter lies in the corner of a large empty picture.
    letter = Image.open(UI / "busts/letter.png").convert("RGBA")
    letter = letter.crop(letter.getbbox())
    letter.thumbnail((132, 132), Image.LANCZOS)
    card = Image.new("RGBA", (144, 144))
    card.alpha_composite(letter, ((144 - letter.width) // 2, (144 - letter.height) // 2))
    save(card, "letter")
    save(Image.open(UI / "paper/grain.png").convert("RGB").resize((320, 320), Image.LANCZOS), "grain", 60)
    copyfile(UI / "paper/seal_win.svg", OUT / "seal.svg")


if __name__ == "__main__":
    main()
