#!/usr/bin/env python3
"""Bake the music and the effects of the game. Standard library only.

A village band plays through the night: eleven loops in Korean folk metres (the title, one for
each of the six places, the road between them, three for the guardians) and every effect made
with the same instruments. `folk_band.py` holds the instruments; here is what they play.

    python3 apps/game/tools/build_combat_audio.py              # bake
    python3 apps/game/tools/build_combat_audio.py --only a,b   # bake some
    python3 apps/game/tools/build_combat_audio.py --check      # is output current
    python3 apps/game/tools/build_combat_audio.py --audition   # everything in one WAV, with levels

Noise comes from a fixed-seed generator, never `random`, so every bake is byte-identical. Loops
are whole bars on a circle: the ring of the last bar is already in the first.
"""

from __future__ import annotations

import argparse
import math
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import folk_band as fb  # noqa: E402
from folk_band import GYEMYEON, PYEONG, Score, Wave, hertz, lay, silence  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[3]
MUSIC_DIR = REPO_ROOT / "apps/game/assets/custom/audio/music"
SFX_DIR = REPO_ROOT / "apps/game/assets/custom/audio/sfx"

# Semitones from A4.
D3, E3, G3, A3, B3 = -19, -17, -14, -12, -10
D4, E4, G4, A4 = -7, -5, -2, 0
D5 = 5


# --- the tune of the game ---------------------------------------------------------

#: Eight bars and their answer. The title sings it, the road hurries it, the night won ends on it.
TUNE_A = ["5-56-54-34--", "3-34-32-12--", "5-56-58-65--", "4-32-10-----"]
TUNE_A2 = ["5-56-54-34--", "3-34-32-12--", "5-56-87-65--", "6-54-35-----"]
TUNE_B = ["8--87-65-67-", "6--65-43-45-", "8--87-89-87-", "6-54-34-----"]


def title_theme() -> Wave:
    """Jajinmori at a stroll: come out, the moon is up."""
    s = Score(16, 12, 60 / 112 / 3, 11)
    s.beat(["O..o..O.xo.."] * 3 + ["O..o..O.xox."] + ["O..O..O.xox."] * 3 + ["O..O.xo.xoxx"]
           + ["O.xo.xO.xox."] * 3 + ["O..O..r..x.."] + ["O..O.xO.xox."] * 3 + ["O..O..r.xO.."], 0.44)
    s.beat([""] * 4 + ["K..k..K.kk.."] * 3 + ["K..k..K.kkk."] + [""] * 4 + ["K..k.kK.kk.k"] * 3 + ["K..k..K....."], 0.13)
    s.beat(["J..........."] + [""] * 7 + ["J..........."] + [""] * 3 + ["J..........."] + [""] * 3, 0.20, 0.3)
    s.beat(["......w.....", "", "..........v.", ""] * 4, 0.10, 0.6)
    s.beat(["z...........", "", "......z.....", ""] * 4, 0.05, 0.4)
    s.tune("geomungo", ["0-----3--0--", "2-----0-----", "0-----3--0--", "2--1--0-----"] * 2
           + ["2-----5--2--", "3-----1--3--", "2-----5--2--", "3--1--0-----"]
           + ["0-----3--0--", "2-----0-----", "0-----3--0--", "2--1--0-----"], D3, PYEONG, 0.42)
    s.tune("gayageum", TUNE_A + TUNE_A2, D4, PYEONG, 0.50, 0.3, 0.5)
    s.tune("gayageum", [""] * 8 + ["2.45.42.45.4", "1.34.31.34.3", "2.45.42.45.4", "3.14.30.....",
                                   "0.35.30.35.3", "2.45.42.45.4", "0.35.30.35.3", "2.41.30-----"],
           D4, PYEONG, 0.30, 0.3, 0.6)
    s.tune("daegeum", [""] * 4 + TUNE_A2 + [""] * 4 + TUNE_A2, D4, PYEONG, 0.24, 0.45)
    s.tune("haegeum", [""] * 8 + TUNE_B + ["5-----4-----", "3-----2-----", "5-----6-----", "6-54-35-----"],
           D4, PYEONG, 0.21, 0.4)
    return s.finish(0.55)


def arena_forest() -> Wave:
    """Gutgeori under old trees. A flute knows something and does not say it."""
    s = Score(12, 12, 60 / 104 / 3, 21)
    s.beat(["O.xor.o.xor.", "O.xor.o.xo.x"] * 6, 0.46)
    s.beat(["......n.....", "...m......n."] * 6, 0.12, 0.4)
    s.beat(["z...........", "", ".....z......", "........v..."] * 3, 0.07, 0.5)
    s.beat(["J...........", "", "", "", "", ""] * 2, 0.20, 0.3)
    a, b, c = "0.35.32.35.4", "1.36.35.36.3", "2.47.43.45.2"
    s.tune("gayageum", [a, a, b, a, c, a, b, a, a, b, c, a], A3, GYEMYEON, 0.40, 0.3, 0.5)
    s.tune("geomungo", ["0-----0--3--", "0-----2--0--", "1-----1--3--", "0-----------",
                        "2-----2--4--", "0-----3--0--"] * 2, A3 - 12, GYEMYEON, 0.42)
    s.tune("daegeum", ["5-----4^-3---", "2--3--0-----", "0-12--3-4-3-", "3-----......",
                       "5--6--5-4-3-", "4-3-2-0-----", "0-23--4-3-2-", "0-----......"], A4, GYEMYEON, 0.27, 0.5)
    s.tune("haegeum", [""] * 8 + ["7---6^-5-----", "6---5-4-3---", "3-45--4-3-2-", "0-------~...."], A3, GYEMYEON, 0.24, 0.45)
    return s.finish(0.65)


def arena_field() -> Wave:
    """Jajinmori between the rice fields: the farmers' band, a day early."""
    s = Score(16, 12, 60 / 124 / 3, 31)
    s.beat(["O..O..O.xox.", "O..O.xo.xox."] * 7 + ["O.xO.xO.xox.", "r..r..O.xO.."], 0.48)
    s.beat(["K..k..K.kk..", "K..k.kK.kk.k"] * 8, 0.16)
    s.beat(["B.....b.....", "B.....b..b.."] * 8, 0.26)
    s.beat(["J...........", "", "", ""] * 4, 0.20, 0.3)
    tune = ["5-54-32-34--", "5-54-32-----", "2-23-45-43--", "3-21-20-----"]
    turn = ["7-76-56-54--", "5-65-43-----", "4-45-43-21--", "2-10-12-----"]
    s.tune("haegeum", tune + turn + [""] * 4 + turn, G4 - 12, PYEONG, 0.28, 0.35)
    s.tune("piri", [""] * 8 + tune + [""] * 4, G4 - 12, PYEONG, 0.19, 0.4)
    s.tune("gayageum", ["0.23.52.35.3", "0.23.52.3...", "1.34.61.34.3", "2.45.75.42.."] * 4,
           G3, PYEONG, 0.34, 0.25, 0.4)
    s.tune("geomungo", ["0-----0--3--", "0-----2--0--", "1-----3-----", "2-----0-----"] * 4, G3 - 12, PYEONG, 0.40)
    return s.finish(0.45)


def arena_camp() -> Wave:
    """A swagger past the tents: everybody here thinks he is the captain."""
    s = Score(12, 12, 60 / 108 / 3, 41)
    s.beat(["B..b.iB..i.i", "B..b.iB.bb.i"] * 6, 0.46)
    s.beat(["O..x.to..x.t"] * 8 + ["O..x........", "O..x.....x.t", "O..x........", "O.xO.xr..O.."], 0.34)
    s.beat(["", "......k..k..", "", "k..k..K....."] * 3, 0.15)
    s.beat(["J..........."] + [""] * 3 + ["J..........."] + [""] * 3 + ["J..........."] + [""] * 3, 0.22, 0.3)
    s.tune("geomungo", ["0..0.23..2.0", "0..0.24..3.2"] * 6, D3, GYEMYEON, 0.60, 0.2)
    s.tune("geomungo", ["0-----3-----", "0-----2-----"] * 6, D3 - 12, GYEMYEON, 0.36, 0.1)
    s.tune("piri", ["5-----4-3^-4-", "3--2--0-----", "0-0-2-3-4-3-", "2-----......",
                    "7--6--5-4-5-", "4--3--2-----", "3-4-3-2-1-2-", "0-----~......"], D4, GYEMYEON, 0.24, 0.35)
    s.tune("haegeum", [""] * 8 + ["......5.4.5.", "......3.2.0.", "......5.4.5.", "7-5-4-5-----"], D4, GYEMYEON, 0.22, 0.35)
    return s.finish(0.40)


def arena_frost() -> Wave:
    """Semachi over the pass: bells on a sledge, breath in the air."""
    s = Score(16, 9, 60 / 104 / 3, 51)
    s.beat(["O..o.xox.", "O..o..o.x"] * 8, 0.32)
    s.beat(["w..v..v..", "w..v.v..."] * 8, 0.20, 0.6)
    s.beat(["J........"] + [""] * 7 + ["J........"] + [""] * 7, 0.20, 0.4)
    s.tune("gayageum", ["0.35.38.5", "1.36.36.3", "0.35.38.5", "2.47.45.4"] * 4, E4, PYEONG, 0.30, 0.45, 0.6)
    s.tune("geomungo", ["0-----3--", "1-----3--", "0-----3--", "2-----4--"] * 4, E3, PYEONG, 0.34)
    s.tune("daegeum", ["5-----4-5", "3--------", "3-5-4-3-2", "3--------",
                       "2-----3-2", "1--0-----", "0-1-2-3-4", "3--------"], E4, PYEONG, 0.27, 0.55)
    s.tune("gayageum", [""] * 8 + ["8--7--5--", "6--5--3--", "5-6-5-4-3", "5--------",
                                   "8-7-5-7--", "6-5-3-5--", "3-4-5-4-3", "5--------"], E4, PYEONG, 0.48, 0.5, 0.8)
    s.tune("haegeum", [""] * 8 + ["3--------", "1--------", "3-----4--", "5--------",
                                  "5-----4--", "3--------", "2-----1--", "0--------"], E4, PYEONG, 0.15, 0.6)
    return s.finish(0.75)


def arena_marsh() -> Wave:
    """Eotmori, five that will not sit still, with the frogs keeping time."""
    s = Score(18, 10, 0.156, 61)
    s.beat(["O.xo.o.xo.", "O.xox.o.xx"] * 9, 0.44)
    s.beat(["m..m.n..m.", "m..m.n.n.."] * 9, 0.20, 0.3)
    s.beat(["q.........", ".....Q....", "", "...q......", "", ".....q...."] * 3, 0.16, 0.4)
    s.beat(["J........."] + [""] * 8 + ["J........."] + [""] * 8, 0.20, 0.3)
    s.tune("geomungo", ["0..2.0..3.", "0..3.2..0."] * 9, B3 - 12, GYEMYEON, 0.52, 0.2)
    s.tune("haegeum", [""] * 2 + ["5--4-5--3-", "2--3-0----", "5--6-7--6-", "5--4-3~----",
                                  "7--6-5--4-", "3--4-2----", "0--2-3--2-", "0-----~...."]
           + [""] * 2 + ["5_-----4-3-", "2--0-2----", "3_-----4-5-", "4--3-2----", "0--2-3--2-", "0-----~...."],
           B3, GYEMYEON, 0.27, 0.4)
    s.tune("gayageum", [""] * 10 + ["5.75.75.42", "3.53.53.20"] * 4, B3, GYEMYEON, 0.32, 0.35, 0.4)
    return s.finish(0.60)


def arena_ruins() -> Wave:
    """A long breath between fallen pillars, and somebody drumming twice as fast behind them."""
    s = Score(10, 12, 60 / 84 / 3, 71)
    s.beat(["O.tx.to.tx.t", "o.tx.to.tr.."] * 5, 0.38)
    s.beat(["J...........", ""] * 5, 0.28, 0.5)
    s.beat(["......v.....", "...w........"] * 5, 0.13, 0.7)
    s.beat(["m.....m.....", "m.....m..m.."] * 5, 0.13, 0.5)
    s.tune("geomungo", ["0--0.3--2-0-", "0--0.4--3-2-", "2--2.4--3-2-", "0--0.3--2-0-", "3--3.5--4-3-"] * 2,
           G3 - 12, GYEMYEON, 0.54, 0.35)
    s.tune("daegeum", ["5--------4^-3", "4-----3-----", "3--2--0-1-2-", "3-----------", "7-----6^--5--",
                       "6--5--4-----", "4-5-4-3-2-3-", "0-----------", "2--3--4--3--", "0-----~......"],
           G4 - 12, GYEMYEON, 0.30, 0.6)
    s.tune("gayageum", [""] * 4 + ["0.35.57.5.3.", "1.46.68.6.4.", "2.47.75.4.2.", "0.35.53.2.0."] + [""] * 2,
           G3, GYEMYEON, 0.32, 0.5, 0.8)
    return s.finish(0.80)


def arena_road() -> Wave:
    """The tune of the title with its sleeves rolled up."""
    s = Score(16, 12, 60 / 128 / 3, 81)
    s.beat(["O.xO.xO.xox.", "O..O.xo.xoxx"] * 7 + ["O.xO.xO.xox.", "r..r..O.xO.."], 0.46)
    s.beat(["K..k.kK.kk..", "K..k.kK.kk.k"] * 8, 0.16)
    s.beat(["B..b..B..b..", "B..b..B.bb.."] * 8, 0.32)
    s.beat(["J...........", "", "", ""] * 4, 0.22, 0.3)
    s.tune("geomungo", ["0..0..3..0.3", "2..2..0..2.0", "0..0..3..0.3", "2..1..0....."] * 2
           + ["2..2..5..2.5", "3..3..1..3.1", "2..2..5..2.5", "3..1..0....."]
           + ["0..0..3..0.3", "2..2..0..2.0", "0..0..3..0.3", "2..1..0....."], D3, PYEONG, 0.50, 0.2)
    s.tune("piri", TUNE_A + [""] * 4 + TUNE_B + [""] * 4, D4, PYEONG, 0.22, 0.35)
    s.tune("haegeum", [""] * 4 + TUNE_A2 + ["5-----4-----", "3-----1-----", "5-----6-----", "6-54-34-----"] + TUNE_A2,
           D4, PYEONG, 0.25, 0.35)
    s.tune("gayageum", ["0.35.30.35.3", "2.45.42.45.4", "0.35.30.35.3", "2.41.30....."] * 4, D4, PYEONG, 0.30, 0.25, 0.4)
    return s.finish(0.42)


def guardian_assault() -> Wave:
    """Hwimori, as fast as the band can run. The shawm calls everybody out."""
    s = Score(18, 8, 60 / 152 / 2, 91)
    s.beat(["O.xxoxo.", "O.xxoxox"] * 8 + ["O.xxoxo.", "r.r.O.O."], 0.50)
    s.beat(["K.kkK.k.", "K.kkK.kk"] * 9, 0.19)
    s.beat(["B.b.B.b.", "B.b.B.bb"] * 9, 0.40)
    s.beat(["J.......", "", "", ""] * 4 + ["J.......", ""], 0.26, 0.3)
    s.tune("geomungo", ["0.0.3.0.", "0.0.2.3.", "0.0.3.0.", "2.2.1.0."] * 4 + ["0.0.3.0.", "0.0.0..."], D3, GYEMYEON, 0.55, 0.2)
    s.tune("taepyeongso", ["5-5654--", "3-4-5---", "7-7654--", "5-----~..", "7-8-7654", "5-4-3---", "2-3-4-3-", "0-----.."],
           D4, GYEMYEON, 0.22, 0.4)
    s.tune("haegeum", [""] * 8 + ["0-0232--", "3-2-0---", "5-5434--", "3-----..", "5-6-5432", "3-2-0---", "2-3-4-5-",
                                  "7-------", "8-7-5-7-", "5-----~.."], D4, GYEMYEON, 0.27, 0.35)
    return s.finish(0.40)


def guardian_hunt() -> Wave:
    """Eotmori at a run: something large is right behind, and limps."""
    s = Score(24, 10, 0.118, 101)
    s.beat(["O.xo.O.xox", "O.xoxo.xo."] * 12, 0.50)
    s.beat(["B..B.B..B.", "B..B.B.bB."] * 12, 0.42)
    s.beat(["i.ii.i.ii.", "i.ii.iiii."] * 12, 0.16)
    s.beat(["J.........", "", "", "", "", "", "", ""] * 3, 0.26, 0.3)
    s.beat([""] * 8 + ["K..k.K..k.", "K..k.k.kk."] * 8, 0.16)
    s.tune("geomungo", ["0..0.3..2.", "0..0.4..3.", "0..0.3..2.", "2..1.0...."] * 6, A3 - 12, GYEMYEON, 0.66, 0.2)
    s.tune("geomungo", ["5..5.8..7.", "5..5.9..8.", "5..5.8..7.", "7..6.5...."] * 6, A3 - 12, GYEMYEON, 0.34, 0.2)
    s.tune("haegeum", [""] * 4 + ["5--4-5--7-", "5--4-3----", "2--3-4--3-", "2--1-0----",
                                  "5--4-5--7-", "8--7-5----", "7--5-4--3-", "0-----~...."]
           + [""] * 4 + ["7--8-a--8-", "7--5-7----", "5--7-8--7-", "5--4-3----", "2--3-4--5-", "7--5-4----", "3--2-3--1-",
                         "0-----~...."], A3, GYEMYEON, 0.28, 0.35)
    return s.finish(0.40)


def guardian_storm() -> Wave:
    """The whole band in the rain."""
    s = Score(18, 12, 60 / 156 / 3, 111)
    s.beat(["O.xO.xO.xoxx", "OxxOxxO.xox."] * 8 + ["O.xO.xO.xoxx", "r..r..r..O.."], 0.48)
    s.beat(["K.kK.kK.kk.k", "K.kKk.K.kkkk"] * 9, 0.18)
    s.beat(["B..b..B..b..", "B..b..B.bB.b"] * 9, 0.44)
    s.beat(["J...........", ""] * 9, 0.24, 0.3)
    s.tune("geomungo", ["0.00.03.32.2", "0.00.04.43.3", "2.22.24.43.3", "0.00.03.22.0"] * 4
           + ["0.00.03.32.2", "0..0..0....."], E3, GYEMYEON, 0.50, 0.2)
    s.tune("taepyeongso", ["5-----7-5-4-", "5-4-3-------", "3-45--7-5-4-", "5-------~....", "8-----7-5-7-", "8-7-5-------",
                           "4-54-32-3---", "0-----~......"], E4, GYEMYEON, 0.22, 0.4)
    s.tune("haegeum", [""] * 8 + ["0-02-34--3--", "2-23-45-----", "3-34-57--5--", "4-32-3------",
                                  "5-57-87--5--", "4-45-75-----", "8-75-47-54--", "3-23-20-----", "5-----7-----", "8-----5~....."],
           E4, GYEMYEON, 0.26, 0.35)
    s.tune("piri", [""] * 12 + ["0-----2-----", "1-----3-----", "4-----2-----", "0-----------", "0-----2-----", "3-----0....."],
           E4, GYEMYEON, 0.14, 0.4)
    return s.finish(0.42)


MUSIC = {one.__name__: one for one in (
    title_theme, arena_forest, arena_field, arena_camp, arena_frost, arena_marsh, arena_ruins, arena_road,
    guardian_assault, guardian_hunt, guardian_storm)}


# --- effects: weapons ---------------------------------------------------------------

def weapon_sword() -> Wave:
    """Paper parts in the air, and the small gong is touched."""
    out = silence(0.24)
    lay(out, fb.level(fb.rush(0.17, 0.95, 0.35, 201, 0.3)), 0.0, 0.9)
    lay(out, fb.partials(0.2, [(921.0, 0.5, 26.0), (1874.0, 0.4, 30.0), (2590.0, 0.24, 40.0)]), 0.025, 0.42)
    return out


def weapon_twin() -> Wave:
    out = silence(0.2)
    lay(out, fb.snip(211), 0.0, 0.8)
    lay(out, fb.zither(hertz(24), 0.12, 212, 0.8, 0.02, wood=0.0), 0.0, 0.3)
    lay(out, fb.snip(213), 0.075, 1.0)
    lay(out, fb.zither(hertz(29), 0.12, 214, 0.8, 0.02, wood=0.0), 0.075, 0.3)
    return out


def weapon_rifle() -> Wave:
    """A temple block shot through a reed."""
    out = silence(0.24)
    lay(out, fb.moktak(760.0), 0.0, 0.9)
    lay(out, fb.level(fb.rush(0.2, 1.0, 0.2, 221, 0.08)), 0.0, 0.7)
    lay(out, fb.slide(1500.0, 420.0, 0.12, 0.5, 0.1), 0.004, 0.4)
    return out


def weapon_shotgun() -> Wave:
    out = silence(0.34)
    lay(out, fb.deok(231), 0.0, 1.0)
    lay(out, fb.deok(232), 0.018, 0.7)
    lay(out, fb.gung(), 0.0, 0.9)
    lay(out, fb.level(fb.rush(0.3, 0.8, 0.1, 233, 0.06)), 0.0, 0.7)
    return out


def weapon_cannon() -> Wave:
    out = silence(0.55)
    lay(out, fb.buk(), 0.0, 1.0)
    lay(out, fb.slide(150.0, 58.0, 0.5, 0.4, 0.3), 0.0, 0.9)
    lay(out, fb.level(fb.rush(0.45, 0.6, 0.05, 241, 0.05)), 0.0, 0.5)
    lay(out, fb.jing(0.5, 210.0), 0.02, 0.16)
    return out


def weapon_scythe() -> Wave:
    """A long sleeve through the dark, a gong at the end of it."""
    out = silence(0.42)
    lay(out, fb.level(fb.rush(0.3, 0.15, 0.85, 251, 0.72)), 0.0, 0.9)
    lay(out, fb.jing(0.36, 352.0), 0.06, 0.34)
    lay(out, fb.blown("haegeum", hertz(-5), 0.16, 252, 3.0, 1.0, 0.0, -4.0), 0.04, 0.12)
    return out


def impact_hit() -> Wave:
    out = silence(0.1)
    lay(out, fb.deok(261, True), 0.0, 1.0)
    lay(out, fb.slide(300.0, 130.0, 0.08, 0.6), 0.0, 0.7)
    return out


def kill_pop() -> Wave:
    """A string let go and a paper bag that bursts. It climbs a scale in the game."""
    out = silence(0.32)
    lay(out, fb.zither(hertz(5), 0.3, 271, 0.75, 0.03, press=2.0, wood=0.2), 0.0, 1.0)
    lay(out, fb.zither(hertz(17), 0.2, 272, 0.8, 0.02, wood=0.0), 0.012, 0.4)
    lay(out, fb.slide(420.0, 1150.0, 0.06, 1.0, 0.1), 0.0, 0.34)
    lay(out, fb.airy(fb.hiss(0.02, 200.0, 273), 0.4), 0.0, 0.3)
    return out


# --- effects: growing ----------------------------------------------------------------

def _run_of(steps: tuple, base: float, scale: tuple, gap: float, ring: float, seed: int, soft: float = 0.7) -> Wave:
    out = silence(gap * (len(steps) - 1) + ring)
    for n, step in enumerate(steps):
        note = base + scale[step % 5] + 12 * (step // 5)
        lay(out, fb.zither(hertz(note), ring, seed + n, soft, 0.10, wood=0.12), gap * n, 0.7 + 0.3 * n / len(steps))
    return out


def level_up() -> Wave:
    """The hand runs over all the strings, the gong says yes."""
    out = silence(1.0)
    lay(out, _run_of((0, 1, 2, 3, 4, 5, 7, 8, 10), D4, PYEONG, 0.042, 0.6, 301), 0.0, 0.8)
    lay(out, fb.kkwaenggwari(), 0.34, 0.16)
    lay(out, fb.wind_bell(hertz(17), 0.6), 0.34, 0.4)
    lay(out, fb.gung(), 0.34, 0.5)
    return out


def core_pickup() -> Wave:
    out = silence(0.6)
    lay(out, fb.wind_bell(hertz(12), 0.55), 0.0, 0.8)
    lay(out, fb.wind_bell(hertz(19), 0.45), 0.055, 0.55)
    lay(out, fb.zither(hertz(0), 0.4, 311, 0.7), 0.0, 0.4)
    return out


def overcharge_win() -> Wave:
    """Three strokes and a call: something is awake now."""
    out = silence(1.25)
    for at in (0.0, 0.11, 0.22):
        lay(out, fb.buk(), at, 0.5 + at)
        lay(out, fb.kkwaenggwari(at < 0.2), at, 0.24)
    lay(out, _run_of((0, 2, 3, 5, 7, 8), D4, PYEONG, 0.05, 0.6, 321), 0.0, 0.5)
    for note, loud in ((5, 0.5), (12, 0.34)):
        lay(out, fb.blown("taepyeongso", hertz(note), 0.62, 322 + note, -2.0), 0.24, loud * 0.6)
    lay(out, fb.jing(0.95, 196.0), 0.24, 0.34)
    return out


def hero_hurt() -> Wave:
    """A bump on the drum and a fiddle whose bow slips."""
    out = silence(0.52)
    lay(out, fb.buk(), 0.0, 1.0)
    lay(out, fb.deok(331), 0.0, 0.4)
    lay(out, fb.blown("haegeum", hertz(3), 0.3, 332, 0.0, 1.0, 0.0, -7.0), 0.05, 0.42)
    return out


def hero_dash() -> Wave:
    """A sleeve of paper snapped open."""
    out = silence(0.26)
    lay(out, fb.level(fb.rush(0.22, 0.2, 0.9, 341, 0.35)), 0.0, 1.0)
    lay(out, fb.airy(fb.hiss(0.03, 130.0, 342), 0.35), 0.03, 0.35)
    lay(out, fb.slide(330.0, 720.0, 0.14, 1.0, 0.1), 0.0, 0.14)
    return out


def moonstep() -> Wave:
    out = silence(1.0)
    for n, note in enumerate((12, 17, 19, 24, 29)):
        lay(out, fb.wind_bell(hertz(note), 0.75), 0.045 * n, 0.5)
    lay(out, fb.level(fb.rush(0.3, 0.1, 0.8, 351, 0.7)), 0.0, 0.22)
    return out


def hero_heal() -> Wave:
    out = silence(0.7)
    lay(out, fb.blown("daegeum", hertz(5), 0.16, 361), 0.0, 0.5)
    lay(out, fb.blown("daegeum", hertz(12), 0.34, 362, -3.0), 0.17, 0.6)
    lay(out, fb.wind_bell(hertz(24), 0.4), 0.2, 0.22)
    return out


# --- effects: guardians and the road ----------------------------------------------------

def guardian_breath() -> Wave:
    """It draws breath: a low reed that rises, long enough to act on."""
    total = int(0.5 * fb.RATE)
    out = []
    turn = 0.0
    table = fb._table("piri", 120.0)
    for i in range(total):
        pos = i / total
        turn += (88.0 + 120.0 * pos * pos) / fb.RATE * 1024.0
        flutter = 0.72 + 0.28 * math.sin(fb.TAU * 19.0 * i / fb.RATE)
        out.append(table[int(turn) % 1024] * flutter * math.sin(math.pi * pos) ** 1.2)
    out = fb.mellow(out, 0.3)
    lay(out, fb.level(fb.rush(0.5, 0.1, 0.6, 371, 0.8)), 0.0, 0.25)
    return out


def guardian_slam() -> Wave:
    out = silence(0.8)
    lay(out, fb.buk(), 0.0, 1.0)
    lay(out, fb.slide(160.0, 42.0, 0.5, 0.45, 0.2), 0.0, 1.0)
    lay(out, fb.jing(0.75, 132.0), 0.0, 0.40)
    lay(out, fb.level(fb.rush(0.4, 0.5, 0.05, 381, 0.05)), 0.0, 0.5)
    return out


def guardian_down() -> Wave:
    """It falls asleep: a yawn on the fiddle, a soft bump, bells."""
    out = silence(1.7)
    lay(out, fb.blown("haegeum", hertz(-2), 0.55, 391, 5.0, 1.0, 0.4, -14.0), 0.0, 0.5)
    lay(out, fb.gung(), 0.56, 0.9)
    lay(out, fb.jing(1.1, 147.0), 0.56, 0.34)
    for n, note in enumerate((5, 10, 12, 17)):
        lay(out, fb.wind_bell(hertz(note), 0.8), 0.68 + 0.08 * n, 0.36)
    return out


def chest_open() -> Wave:
    out = silence(1.1)
    lay(out, fb.moktak(420.0), 0.0, 0.9)
    lay(out, fb.moktak(520.0), 0.10, 0.8)
    lay(out, _run_of((5, 6, 7, 8, 9, 10, 12, 13), D4, PYEONG, 0.045, 0.45, 401, 0.85), 0.20, 0.6)
    lay(out, fb.wind_bell(hertz(29), 0.5), 0.54, 0.25)
    return out


def rabbit_squeak() -> Wave:
    out = silence(0.3)
    lay(out, fb.slide(820.0, 1500.0, 0.09, 1.0, 0.1), 0.0, 0.8)
    lay(out, fb.slide(980.0, 1760.0, 0.12, 1.0, 0.1), 0.12, 0.9)
    return out


def gate_open() -> Wave:
    """The moon gate: the great gong swells and two flutes stand on it."""
    out = silence(1.9)
    lay(out, fb.jing(1.8, 147.0), 0.0, 0.6)
    lay(out, fb.blown("daegeum", hertz(-7), 1.0, 411), 0.1, 0.34)
    lay(out, fb.blown("daegeum", hertz(0), 0.9, 412), 0.22, 0.30)
    lay(out, fb.wind_bell(hertz(17), 1.0), 0.5, 0.25)
    return out


def beacon_ignite() -> Wave:
    """Fire takes the wood: a breath, a crackle, and the drum of the watch."""
    out = silence(1.5)
    lay(out, fb.level(fb.rush(1.0, 0.1, 0.55, 421, 0.25)), 0.0, 0.9)
    dice = fb.Dice(422)
    at = 0.12
    while at < 1.25:
        lay(out, fb.airy(fb.hiss(0.014, 420.0, int(at * 9000)), 0.3), at, 0.55 * (1.3 - at) * abs(dice.noise()) + 0.08)
        at += 0.018 + 0.06 * abs(dice.noise())
    lay(out, fb.buk(), 0.05, 0.9)
    lay(out, fb.jing(1.3, 220.0), 0.06, 0.34)
    lay(out, _run_of((0, 3, 5, 8), D4, PYEONG, 0.07, 0.8, 423), 0.16, 0.4)
    return out


# --- effects: near misses and the finisher -------------------------------------------------

def graze() -> Wave:
    """A bullet passes close enough to ring the bell on the belt."""
    out = silence(0.3)
    lay(out, fb.wind_bell(hertz(24), 0.28), 0.0, 0.8)
    lay(out, fb.level(fb.rush(0.09, 0.9, 0.5, 501, 0.3)), 0.0, 0.3)
    return out


def bullet_cut() -> Wave:
    return fb.snip(511)


def lob_whistle() -> Wave:
    """Something has been thrown high and is coming down."""
    out = silence(0.75)
    lay(out, fb.slide(620.0, 1240.0, 0.28, 0.6, 0.05, 0.3), 0.0, 0.35)
    lay(out, fb.slide(1260.0, 480.0, 0.5, 1.5, 0.05, 0.5), 0.24, 0.55)
    return out


def finisher_ready() -> Wave:
    """The roll before the big blow."""
    out = silence(0.8)
    lay(out, fb.roll(0.16, 521), 0.0, 0.6)
    lay(out, fb.kkwaenggwari(), 0.36, 0.34)
    lay(out, fb.wind_bell(hertz(17), 0.42), 0.36, 0.6)
    lay(out, fb.wind_bell(hertz(24), 0.36), 0.40, 0.4)
    return out


def finisher() -> Wave:
    """All blades leave at once: gathering, silence for an eyeblink, everything."""
    out = silence(1.9)
    lay(out, fb.level(fb.rush(0.42, 0.05, 1.0, 531, 0.9)), 0.0, 0.7)
    lay(out, _run_of((0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10), D4, GYEMYEON, 0.032, 0.35, 532), 0.04, 0.45)
    lay(out, fb.buk(), 0.46, 1.0)
    lay(out, fb.slide(170.0, 46.0, 0.6, 0.4, 0.2), 0.46, 0.8)
    lay(out, fb.jing(1.4, 165.0), 0.46, 0.6)
    lay(out, fb.kkwaenggwari(), 0.46, 0.34)
    for n in range(5):
        lay(out, fb.snip(540 + n), 0.50 + 0.055 * n, 0.4 - 0.05 * n)
    return out


# --- effects: paper and wood of the menus -----------------------------------------------------

def ui_focus() -> Wave:
    """A finger on paper."""
    out = silence(0.07)
    lay(out, fb.moktak(980.0), 0.0, 0.5)
    lay(out, fb.airy(fb.hiss(0.02, 240.0, 601), 0.3), 0.0, 0.3)
    return out


def ui_confirm() -> Wave:
    """A wooden seal set down on the page."""
    out = silence(0.24)
    lay(out, fb.moktak(430.0), 0.0, 0.9)
    lay(out, fb.slide(210.0, 120.0, 0.08, 0.5), 0.0, 0.7)
    lay(out, fb.airy(fb.hiss(0.035, 120.0, 611), 0.4), 0.005, 0.3)
    lay(out, fb.zither(hertz(5), 0.2, 612, 0.6, 0.02, wood=0.0), 0.02, 0.35)
    return out


def title_start() -> Wave:
    """Off we go: the leader strikes, the band answers."""
    out = silence(1.5)
    lay(out, fb.kkwaenggwari(), 0.0, 0.34)
    for at, loud in ((0.0, 0.7), (0.17, 0.6), (0.34, 1.0)):
        lay(out, fb.gung(), at, loud)
        lay(out, fb.deok(621), at, loud * 0.6)
    lay(out, _run_of((0, 2, 3, 5, 7, 8, 10), D4, PYEONG, 0.05, 0.8, 622), 0.02, 0.6)
    lay(out, fb.jing(1.1, 147.0), 0.34, 0.42)
    lay(out, fb.wind_bell(hertz(17), 0.8), 0.36, 0.3)
    return out


def _ending(line: list, voice: str, scale: tuple, cell: float, seconds: float, seed: int) -> Wave:
    out = silence(seconds)
    at = 0
    for step, cells in line:
        note = D4 + scale[step % 5] + 12 * (step // 5)
        lay(out, fb.zither(hertz(note), cells * cell + 0.6, seed + at, 0.7), at * cell, 0.55)
        lay(out, fb.blown(voice, hertz(note), cells * cell * 0.95, seed + 50 + at), at * cell, 0.24)
        at += cells
    return out


def night_won() -> Wave:
    """The last bars of the tune, and the gong that ends a village play."""
    out = _ending([(6, 2), (5, 1), (4, 2), (3, 1), (5, 5)], "taepyeongso", PYEONG, 0.16, 3.0, 641)
    for at, mark in ((0, 1.0), (3, 0.8), (6, 1.0), (7, 0.5), (8, 0.5)):
        lay(out, fb.gung(), at * 0.16, 0.6 * mark)
        lay(out, fb.deok(642), at * 0.16, 0.4 * mark)
        lay(out, fb.kkwaenggwari(at != 6), at * 0.16, 0.2)
    lay(out, fb.jing(2.0, 147.0), 0.96, 0.5)
    return out


def night_lost() -> Wave:
    """The flute goes home first."""
    out = _ending([(5, 3), (4, 2), (3, 1), (2, 2), (0, 5)], "daegeum", GYEMYEON, 0.2, 3.2, 651)
    lay(out, fb.gung(), 0.0, 0.5)
    lay(out, fb.gung(), 1.6, 0.6)
    lay(out, fb.jing(1.5, 131.0), 1.6, 0.34)
    return out


def frog_croak() -> Wave:
    out = silence(0.62)
    lay(out, fb.croak(44.0, 0.22, 661), 0.0, 0.8)
    lay(out, fb.croak(39.0, 0.3, 662), 0.27, 1.0)
    return out


SFX = {one.__name__: one for one in (
    weapon_sword, weapon_twin, weapon_rifle, weapon_shotgun, weapon_cannon, weapon_scythe, impact_hit, kill_pop,
    level_up, core_pickup, overcharge_win, hero_hurt, hero_dash, moonstep, hero_heal,
    guardian_breath, guardian_slam, guardian_down, chest_open, rabbit_squeak, gate_open, beacon_ignite,
    graze, bullet_cut, lob_whistle, finisher_ready, finisher,
    ui_focus, ui_confirm, title_start, night_won, night_lost, frog_croak)}

#: How loud a piece is on the whole (root mean square): the road under a fight stays below the
#: effects, a guardian is a little nearer, the title has the stage to itself.
TITLE_BODY = 0.165
PLACE_BODY = 0.098
GUARDIAN_BODY = 0.110
LOUD_PEAK = 0.80
SFX_PEAK = 0.72


def peak_of(name: str) -> float:
    return LOUD_PEAK if name.startswith("weapon_") or name in ("impact_hit", "kill_pop") else SFX_PEAK


def path_of(name: str) -> Path:
    return (MUSIC_DIR if name in MUSIC else SFX_DIR) / (name + ".wav")


def play(name: str) -> Wave:
    if name in MUSIC:
        wave = MUSIC[name]()
        body = math.sqrt(math.fsum(one * one for one in wave) / len(wave))
        want = TITLE_BODY if name == "title_theme" else GUARDIAN_BODY if name.startswith("guardian_") else PLACE_BODY
        return [one * want / body for one in wave]
    wave = fb.level(SFX[name](), peak_of(name))
    # An effect starts and ends at nothing, so stopping it never clicks.
    wave[0] = 0.0
    return fb.closed(wave, 0.004)


def wav(name: str) -> bytes:
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, one)) * 32767.0)) for one in play(name))
    head = b"RIFF" + struct.pack("<I", 36 + len(frames)) + b"WAVE"
    head += b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, fb.RATE, fb.RATE * 2, 2, 16)
    return head + b"data" + struct.pack("<I", len(frames)) + frames


def bake(names: list) -> dict:
    # The long ones first, so that no worker is left alone with one at the end.
    names = sorted(names, key=lambda name: name not in MUSIC)
    with ProcessPoolExecutor(max_workers=6) as crew:
        return dict(zip(names, crew.map(wav, names)))


def audition(names: list, out: Path) -> None:
    print(f"{'sound':>18} {'seconds':>8} {'peak':>6} {'rms':>6}")
    sheet = bytearray()
    for name, data in bake(names).items():
        frames = data[44:]
        heard = struct.unpack(f"<{len(frames) // 2}h", frames)
        rms = math.sqrt(sum(one * one for one in heard) / len(heard)) / 32767.0
        print(f"{name:>18} {len(heard) / fb.RATE:8.2f} {max(map(abs, heard)) / 32767.0:6.3f} {rms:6.3f}")
        sheet += frames + bytes(2 * int(0.3 * fb.RATE))
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(b"RIFF" + struct.pack("<I", 36 + len(sheet)) + b"WAVEfmt "
                    + struct.pack("<IHHIIHH", 16, 1, 1, fb.RATE, fb.RATE * 2, 2, 16)
                    + b"data" + struct.pack("<I", len(sheet)) + bytes(sheet))
    print(f"{out} ({len(sheet) / 2 / fb.RATE:.0f} s)")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="do not write; say whether the files are current")
    parser.add_argument("--only", default="", help="names, separated by commas")
    parser.add_argument("--audition", nargs="?", const="", help="one WAV of everything (default: builds/audio/audition.wav)")
    args = parser.parse_args()
    names = [name for name in args.only.split(",") if name] or [*MUSIC, *SFX]
    if args.audition is not None:
        audition(names, Path(args.audition) if args.audition else REPO_ROOT / "builds/audio/audition.wav")
        return 0
    stale = 0
    for name, data in bake(names).items():
        path = path_of(name)
        if not args.check:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            print(f"baked {path.relative_to(REPO_ROOT)} ({len(data)} bytes)")
        elif not path.exists() or path.read_bytes() != data:
            print(f"{'stale' if path.exists() else 'missing'}: {path.relative_to(REPO_ROOT)}", file=sys.stderr)
            stale += 1
    if args.check and not stale:
        print(f"combat audio current, {len(names)} files")
    return 1 if stale else 0


if __name__ == "__main__":
    raise SystemExit(main())
