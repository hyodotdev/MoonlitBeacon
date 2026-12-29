"""Cut the two big fonts down to what the game can draw.

The full files are 21 MB and were a sixth of the Android package. Run it only when a font changes:

    uv run --no-project --with fonttools==4.69.1 python apps/game/tools/cut_fonts.py <folder with the originals>

Noto Sans CJK SC keeps every Korean syllable, kana and all 20,976 common Chinese characters, with the
Japanese and Taiwanese forms. What goes are the rare characters of the extensions (CJK A, B and later).
If a player's name has one, the phone's own font draws it: `allow_system_fallback` is on for this file.

Google Sans writes one line, the title on the Google door. It keeps the Latin letters in weight 500.
"""

import hashlib
import pathlib
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

FONTS = pathlib.Path(__file__).resolve().parents[1] / "assets/third_party/fonts"
NOTO = ("NotoSansCJKsc-Regular.otf", "2c76254f6fc379fddfce0a7e84fb5385bb135d3e399294f6eeb6680d0365b74b")
GOOGLE = ("GoogleSans[GRAD,opsz,wght].ttf", "d0a87d835a944b8b40d0e82a5651bb59ab97b936a2aeed5946eb57e7b2a3a90a")
RARE = (range(0x3400, 0x4DC0), range(0x20000, 0x40000))
LATIN = [*range(0x20, 0x7F), *range(0xA0, 0x180), 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2026]


def original(folder: pathlib.Path, name: str, digest: str) -> TTFont:
    path = folder / name
    found = hashlib.sha256(path.read_bytes()).hexdigest()
    if found != digest:
        raise SystemExit(f"{name}: not the original ({found})")
    return TTFont(path, recalcTimestamp=False)


def cut(font: TTFont, letters: list, features: list, out: str) -> None:
    options = subset.Options()
    options.layout_features = features
    options.name_IDs = ["*"]
    options.notdef_outline = True
    options.hinting = False
    work = subset.Subsetter(options)
    work.populate(unicodes=letters)
    work.subset(font)
    font.save(FONTS / out)
    data = (FONTS / out).read_bytes()
    print(f"{out}: {len(letters)} characters, {len(data):,} bytes, sha256 {hashlib.sha256(data).hexdigest()}")


def main() -> None:
    folder = pathlib.Path(sys.argv[1])
    noto = original(folder, *NOTO)
    kept = [c for c in noto.getBestCmap() if not any(c in some for some in RARE)]
    cut(noto, kept, ["locl", "ccmp", "kern", "mark", "mkmk", "ljmo", "vjmo", "tjmo"], NOTO[0])
    google = original(folder, *GOOGLE)
    known = google.getBestCmap()
    google = instancer.instantiateVariableFont(google, {"wght": 500, "GRAD": None, "opsz": None},
        updateFontNames=True)
    cut(google, [c for c in LATIN if c in known], ["kern", "liga", "mark", "mkmk", "ccmp"], "GoogleSans-Medium.ttf")


if __name__ == "__main__":
    main()
