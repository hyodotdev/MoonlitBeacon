#!/usr/bin/env python3
"""Set the handwriting face at the size the layouts were made for.

Hakgyoansim Chilpanjiugae (KERIS, open font licence) draws its letters small inside the em, so a
12 px line of it reads like 10 px of any other face. Nothing is redrawn here: the em is made
smaller, which makes every letter and every step between letters larger by the same amount, and
the line height is put back to where it was. What comes out is a changed font, so it does not carry
the name of the original: the copyright, the makers and the licence stay in it as they were.

    node scripts/python.mjs apps/game/tools/build_hand_font.py <original.ttf>            # write
    node scripts/python.mjs apps/game/tools/build_hand_font.py <original.ttf> --check    # compare
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets/third_party/fonts/MoonlitBeaconHand.ttf"
LARGER = 1.16
# Line above and below the baseline, as shares of the em.
RISE, FALL = 0.88, 0.24
NAME = "Moonlit Beacon Hand"
# The records of a name table that say what the font is called, and the trademark.
CALLED = {1, 3, 4, 6, 7, 16, 18}


def checksum(data: bytes) -> int:
    data += b"\0" * (-len(data) % 4)
    return sum(struct.unpack(f">{len(data) // 4}I", data)) & 0xFFFFFFFF


def renamed(font: bytearray, table: int) -> None:
    """Put our own name where the font says what it is called. Records only get shorter."""
    count, storage = struct.unpack(">HH", font[table + 2:table + 6])
    for index in range(count):
        at = table + 6 + 12 * index
        platform, _, _, kind, length, offset = struct.unpack(">6H", font[at:at + 12])
        if kind not in CALLED:
            continue
        text = "" if kind == 7 else NAME.replace(" ", "") if kind == 6 else NAME
        data = text.encode("utf-16-be" if platform == 3 else "latin-1")[:length]
        start = table + storage + offset
        font[start:start + length] = data + b"\0" * (length - len(data))
        font[at + 8:at + 10] = struct.pack(">H", len(data))


def enlarged(source: bytes) -> bytes:
    font = bytearray(source)
    count = struct.unpack(">H", font[4:6])[0]
    tables = {}
    for index in range(count):
        at = 12 + 16 * index
        tag, _, offset, length = struct.unpack(">4sIII", font[at:at + 16])
        tables[tag.decode()] = (at, offset, length)
    head = tables["head"][1]
    em = round(struct.unpack(">H", font[head + 18:head + 20])[0] / LARGER)
    font[head + 18:head + 20] = struct.pack(">H", em)
    rise, fall = round(em * RISE), round(em * FALL)
    hhea = tables["hhea"][1]
    font[hhea + 4:hhea + 10] = struct.pack(">hhh", rise, -fall, 0)
    os2 = tables["OS/2"][1]
    font[os2 + 68:os2 + 78] = struct.pack(">hhhHH", rise, -fall, 0, rise, fall)
    renamed(font, tables["name"][1])
    font[head + 8:head + 12] = b"\0" * 4
    for at, offset, length in tables.values():
        font[at + 4:at + 8] = struct.pack(">I", checksum(bytes(font[offset:offset + length])))
    font[head + 8:head + 12] = struct.pack(">I", (0xB1B0AFBA - checksum(bytes(font))) & 0xFFFFFFFF)
    return bytes(font)


def main() -> None:
    paths = [value for value in sys.argv[1:] if not value.startswith("--")]
    if len(paths) != 1:
        raise SystemExit(__doc__)
    made = enlarged(Path(paths[0]).read_bytes())
    if "--check" not in sys.argv:
        OUT.write_bytes(made)
        print(f"written {OUT.name}")
    elif OUT.read_bytes() != made:
        raise SystemExit("not the face this makes")
    else:
        print("face checked")


if __name__ == "__main__":
    main()
