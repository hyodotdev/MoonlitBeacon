#!/usr/bin/env python3
"""Cut the few pieces of the interface that are pictures: two seals, a mat, the stick,
the rabbits in the moon and the charms of the menu.

Everything else is cut while the game runs, by `scripts/ui/paper.gd` and `scripts/ui/cutout.gd`.
These are pictures because a scene or a list of the store needs a texture. The dyes are the ones
of `paper.gd`, and every outline misses the round by a hair.

    python3 apps/game/tools/build_paper_pieces.py            # write
    python3 apps/game/tools/build_paper_pieces.py --check    # is it what is here
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets/custom/ui/paper"

INK = "#2a1e26"
HANJI = "#f6eace"
PULP = "#fef9eb"
STRAW = "#e0c693"
VERMILION = "#d5462e"
OCHRE = "#f1b142"
ASH = "#8f8791"
NIGHT_DYE = "#2f2d46"


def around(cx: float, cy: float, rx: float, ry: float, seed: int, *, steps: int = 28,
           slack: float = 0.022, teeth: float = 0.0) -> str:
    """A round cut with scissors, or with `teeth`, the edge of a worn stamp."""
    rng = random.Random(seed)
    points = []
    for step in range(steps):
        turn = math.tau * step / steps
        far = 1 + rng.uniform(-slack, slack) - (teeth * rng.random() if step % 2 else 0)
        points.append(f"{cx + math.cos(turn) * rx * far:.1f} {cy + math.sin(turn) * ry * far:.1f}")
    return "M " + " L ".join(points) + " Z"


def shape(path: str, fill: str, extra: str = "") -> str:
    return f'<path d="{path}" fill="{fill}"{extra}/>'


def line(path: str, color: str, width: float) -> str:
    return shape(path, "none", f' stroke="{color}" stroke-width="{width:g}" stroke-linejoin="round"')


def svg(width: int, height: int, note: str, body: list[str]) -> str:
    lines = "\n  ".join(body)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
            f'viewBox="0 0 {width} {height}">\n  <!-- {note} -->\n  {lines}\n</svg>\n')


def seal(won: bool) -> str:
    """A seal pressed on paper: fat and red for a night that was held, dry and pale for a lost one."""
    ink = VERMILION if won else ASH
    rng = random.Random(4 if won else 9)
    body = [shape(around(128, 128, 112, 110, 3, steps=54, teeth=0.03), ink),
            line(around(128, 128, 96, 95, 5, steps=40, slack=0.008), PULP, 5)]
    # Where the seal did not take.
    for _ in range(26 if won else 70):
        turn, far = rng.uniform(0, math.tau), 112 * math.sqrt(rng.uniform(0.55, 1))
        size = rng.uniform(1.2, 3.6 if won else 6.5)
        body.append(shape(around(128 + math.cos(turn) * far, 128 + math.sin(turn) * far, size,
                                 size * 0.7, rng.randrange(999), steps=7, slack=0.3), PULP))
    return svg(256, 256, "The seal at the end of a night.", body)


def pieces() -> dict[str, str]:
    files = {"seal_win": seal(True), "seal_lose": seal(False)}
    files["dais"] = svg(384, 96, "The straw mat a hero stands on.", [
        shape(around(194, 56, 184, 36, 2), INK, ' opacity="0.3"'),
        shape(around(192, 48, 184, 38, 2), OCHRE),
        shape(around(192, 46, 172, 33, 6), STRAW),
        *[line(around(192, 46, 172 * far, 33 * far, 11 + turn, steps=36, slack=0.006), "#b8945a", 2)
          for turn, far in enumerate((0.84, 0.66, 0.48, 0.3, 0.13))]])
    ticks = "".join(f'<path d="M 96 12 L 105 28 L 87 27 Z" fill="{PULP}" '
                    f'transform="rotate({turn} 96 96)"/>' for turn in (0, 91, 179, 270))
    files["stick_base"] = svg(192, 192, "Where the thumb came down.", [
        shape(around(96, 96, 91, 91, 7), INK, ' opacity="0.5"'),
        line(around(96, 96, 88, 88, 7), HANJI, 5), ticks])
    files["stick_knob"] = svg(84, 84, "The moon under the thumb.", [
        shape(around(43, 45, 38, 38, 8, steps=20), INK, ' opacity="0.45"'),
        shape(around(42, 41, 38, 38, 8, steps=20), INK),
        shape(around(42, 41, 33, 33, 9, steps=20), "#ffedb3"),
        shape(around(53, 50, 7, 6, 1, steps=9, slack=0.1), "#e4bd6d"),
        shape(around(33, 55, 4.5, 4, 2, steps=8, slack=0.1), "#e4bd6d"),
        shape(around(31, 31, 5.5, 5, 3, steps=8, slack=0.1), "#e4bd6d")])
    files["moon_rabbits"] = moon_sheet()
    files |= charms()
    return files


# The scene in the moon of the title, drawn on a moon 512 across. Each piece: the part of that
# drawing it covers (x, y, width, height), and where it lies on the shared sheet. It is a play of
# shadows: black is shadow, white is where the moon shines through a cut, blue is flour flying. The numbers
# stand in `scripts/stage/moon_rabbits.gd`, and --check compares them.
MOON_PIECES = {
    "tree": ((0, 60, 260, 370), (0, 0)),
    "crown": ((60, 10, 330, 190), (430, 0)),
    "body": ((110, 250, 150, 166), (430, 200)),
    "head": ((160, 190, 110, 96), (590, 200)),
    "ear": ((170, 110, 60, 112), (710, 200)),
    "arm": ((200, 282, 100, 34), (780, 200)),
    "mortar": ((236, 292, 130, 124), (780, 0)),
    "pestle": ((260, 130, 50, 220), (920, 0)),
    "cake": ((250, 290, 90, 40), (780, 130)),
    "strand": ((280, 300, 30, 60), (880, 130)),
    "log": ((360, 370, 100, 50), (780, 250)),
    "star": ((0, 0, 40, 40), (900, 250)),
}


def smooth(points: list[tuple[float, float]], closed: bool = True) -> str:
    """A cut along a bent line: a curve through every point."""
    count = len(points)
    path = f"M {points[0][0]:.1f} {points[0][1]:.1f}"
    for index in range(count if closed else count - 1):
        a, b, c, d = (points[(index + step) % count] if closed else
                      points[max(0, min(count - 1, index + step))] for step in (-1, 0, 1, 2))
        path += (f" C {b[0] + (c[0] - a[0]) / 6:.1f} {b[1] + (c[1] - a[1]) / 6:.1f}"
                 f" {c[0] - (d[0] - b[0]) / 6:.1f} {c[1] - (d[1] - b[1]) / 6:.1f} {c[0]:.1f} {c[1]:.1f}")
    return path + (" Z" if closed else "")


SHADOW, LIGHT, FLOUR = "#000000", "#ffffff", "#0000ff"


def cut(points: list[tuple[float, float]], slit: float = 4) -> str:
    """A shadow with a hair of light round it, so one piece can be told from the one behind it."""
    return shape(smooth(points), SHADOW, f' stroke="{LIGHT}" stroke-width="{slit:g}"')


def leaves(spots: list[tuple[float, float, float]], seed: int) -> list[str]:
    """A bunch of long leaves, each folded along its middle, with the small flowers between."""
    rng = random.Random(seed)
    body = []
    for x, y, far in spots:
        for step in range(11):
            turn = math.tau * step / 11 + rng.uniform(-0.2, 0.2)
            long, wide = far * rng.uniform(0.8, 1.12), far * 0.24
            across = (-math.sin(turn) * wide, math.cos(turn) * wide)
            tip = (x + math.cos(turn) * long, y + math.sin(turn) * long * 0.86)
            half = (x + math.cos(turn) * long * 0.5, y + math.sin(turn) * long * 0.43)
            body.append(shape(f"M {x:.1f} {y:.1f} Q {half[0] + across[0]:.1f} {half[1] + across[1]:.1f}"
                              f" {tip[0]:.1f} {tip[1]:.1f} Q {half[0] - across[0]:.1f}"
                              f" {half[1] - across[1]:.1f} {x:.1f} {y:.1f} Z",
                              SHADOW, f' stroke="{LIGHT}" stroke-width="1.6"'))
    for x, y, far in spots:
        for _ in range(4):
            turn, off = rng.uniform(0, math.tau), rng.uniform(0.15, 0.8) * far
            at = (x + math.cos(turn) * off, y + math.sin(turn) * off * 0.8)
            for petal in range(4):
                side = math.tau * petal / 4 + turn
                body.append(shape(around(at[0] + math.cos(side) * 3.4, at[1] + math.sin(side) * 3.4,
                                         2.4, 2.4, petal, steps=7, slack=0.1), LIGHT))
    return body


def moon_rabbit() -> dict[str, list[str]]:
    """One rabbit looking to the right, in the pieces a shadow player would hold on sticks."""
    body = [shape(around(136, 372, 17, 16, 3, steps=11, slack=0.1), SHADOW),
            cut([(160, 402), (141, 372), (142, 330), (160, 292), (190, 274), (216, 288),
                 (232, 325), (236, 370), (224, 402), (190, 406)], 0),
            shape(around(146, 390, 18, 18, 6, steps=11), SHADOW),
            shape(smooth([(156, 294), (188, 272), (218, 288), (232, 322), (242, 356), (190, 368),
                          (130, 356), (144, 318)]), SHADOW),
            line(smooth([(240, 354), (190, 366), (132, 354)], False), LIGHT, 3.4),
            line(smooth([(198, 278), (214, 302), (216, 326), (210, 356)], False), LIGHT, 3),
            cut([(150, 386), (164, 370), (190, 370), (204, 388), (238, 390), (250, 402),
                 (230, 411), (166, 410), (149, 402)], 0)]
    head = [cut([(166, 240), (173, 210), (200, 195), (232, 200), (252, 219), (262, 240),
                 (252, 262), (226, 274), (194, 274), (173, 262)], 0),
            line("M 216 236 Q 226 223 237 235", LIGHT, 4.6)]
    ear = [cut([(188, 218), (177, 180), (179, 140), (194, 115), (209, 138), (215, 176), (208, 218)]),
           line(smooth([(197, 200), (195, 172), (195, 142)], False), LIGHT, 4)]
    arm = [cut([(204, 299), (212, 286), (244, 287), (272, 289), (284, 287), (298, 299), (284, 313),
                (272, 310), (244, 311), (212, 312)]),
           line("M 264 288 L 264 311", LIGHT, 3)]
    return {"body": body, "head": head, "ear": ear, "arm": arm}


def moon_sheet() -> str:
    parts = moon_rabbit()
    parts["tree"] = [
        shape(smooth([(72, 424), (92, 380), (86, 320), (66, 262), (72, 200), (112, 146), (176, 108),
                      (240, 92), (244, 100), (186, 124), (132, 164), (102, 214), (106, 262), (124, 312),
                      (122, 372), (150, 420), (112, 418)]), SHADOW),
        shape(smooth([(76, 250), (48, 224), (30, 186), (38, 184), (58, 212), (84, 230)]), SHADOW),
        shape(smooth([(104, 210), (146, 196), (182, 190), (184, 197), (146, 208), (106, 230)]), SHADOW),
        line(smooth([(96, 390), (106, 350), (92, 290), (84, 240), (94, 200)], False), LIGHT, 2),
        *leaves([(34, 178, 34), (186, 192, 26)], 21)]
    parts["crown"] = leaves([(112, 134, 46), (166, 92, 52), (232, 72, 50), (296, 76, 42), (346, 100, 30),
                             (142, 58, 34), (262, 112, 30)], 8)
    parts["mortar"] = [
        cut([(244, 308), (258, 344), (284, 362), (276, 384), (254, 402), (256, 413), (346, 413),
             (348, 402), (326, 384), (318, 362), (344, 344), (358, 308)], 0),
        line(smooth([(262, 326), (301, 332), (342, 326)], False), LIGHT, 3)]
    parts["pestle"] = [
        cut([(273, 140), (285, 134), (297, 140), (300, 176), (291, 214), (290, 262), (299, 300),
             (298, 336), (285, 345), (272, 336), (271, 300), (280, 262), (279, 214), (270, 176)])]
    parts["cake"] = [cut([(256, 312), (268, 299), (290, 296), (314, 298), (332, 308), (324, 319),
                          (294, 323), (266, 320)])]
    parts["strand"] = [shape("M 283 302 Q 294 304 307 302 Q 298 330 306 358 Q 295 355 284 358 "
                             "Q 292 330 283 302 Z", SHADOW)]
    parts["log"] = [cut([(368, 378), (410, 375), (452, 379), (454, 414), (410, 418), (367, 414)], 0),
                    line(smooth([(374, 390), (410, 394), (446, 390)], False), LIGHT, 2.4)]
    parts["star"] = [shape("M 20 2 Q 22 17 38 20 Q 23 22 20 38 Q 18 23 2 20 Q 17 18 20 2 Z", FLOUR)]
    body = []
    for name, ((x, y, _, _), (left, top)) in MOON_PIECES.items():
        body.append(f'<g transform="translate({left - x} {top - y})">' + "".join(parts[name]) + "</g>")
    return svg(1024, 400, "The shadow play in the moon of the title.", body)


def charms() -> dict[str, str]:
    """The five charms on the cord of the title's menu, each cut from a few dyed papers."""
    edge, jade, blue, rose = "#3b2630", "#3b826d", "#3d5a96", "#e98f86"

    def piece(points: list[tuple[float, float]], dye: str, bent: bool = False) -> str:
        path = smooth(points) if bent else "M " + " L ".join(f"{x} {y}" for x, y in points) + " Z"
        return shape(path, dye, f' stroke="{edge}" stroke-width="3.4" stroke-linejoin="round"')

    def disc(x: float, y: float, r: float, dye: str, seed: int, wide: float = 1.0) -> str:
        return shape(around(x, y, r * wide, r, seed, steps=22), dye,
                     f' stroke="{edge}" stroke-width="3.4" stroke-linejoin="round"')

    # Settings: an old coin that has grown teeth.
    teeth = []
    for step in range(32):
        turn = math.tau * (step + (0.18 if step % 2 else -0.18)) / 32
        far = 58 if step % 4 < 2 else 45
        teeth.append((round(64 + math.cos(turn) * far, 1), round(64 + math.sin(turn) * far, 1)))
    files = {"settings": [
        piece(teeth, OCHRE), disc(64, 64, 36, "#ffd57a", 3), disc(64, 64, 29, OCHRE, 6),
        piece([(52, 53), (75, 51), (77, 75), (54, 77)], NIGHT_DYE),
        line("M 41 47 Q 46 40 54 38", PULP, 5)]}
    # Shrine: a tiled roof with the moon at home under it.
    files["shrine"] = [
        piece([(30, 108), (31, 56), (97, 55), (98, 108)], NIGHT_DYE), disc(64, 84, 18, "#ffedb3", 4),
        piece([(27, 110), (28, 56), (39, 56), (39, 110)], VERMILION),
        piece([(89, 110), (89, 56), (100, 56), (101, 110)], VERMILION),
        piece([(18, 118), (22, 106), (107, 105), (111, 117)], "#a7a0a8"),
        piece([(4, 46), (22, 46), (44, 20), (64, 15), (84, 20), (106, 46), (124, 45), (116, 60),
               (64, 55), (12, 61)], jade, True),
        line("M 40 48 L 52 23 M 64 52 L 64 19 M 88 48 L 76 23", "#2a6152", 4), disc(64, 13, 6, OCHRE, 8)]
    # Ranks: the kite that flies highest.
    files["ladder"] = [
        line("M 55 112 Q 68 122 84 112 Q 98 104 108 116", edge, 3),
        piece([(27, 21), (90, 8), (106, 92), (43, 106)], PULP),
        piece([(27, 21), (90, 8), (95, 34), (32, 47)], blue),
        piece([(37, 73), (100, 60), (106, 92), (43, 106)], VERMILION),
        disc(66, 56, 18, NIGHT_DYE, 5), disc(66, 56, 11, "#ffedb3", 6),
        line("M 28 23 L 105 91 M 90 9 L 44 104", edge, 1.6)]
    # Chronicle: a scroll that was written on.
    files["chronicle"] = [
        piece([(26, 30), (102, 26), (104, 98), (28, 102)], HANJI),
        line("M 87 41 L 88 84 M 74 41 L 75 72 M 61 42 L 62 88 M 48 43 L 48 66", edge, 5),
        piece([(42, 76), (54, 75), (55, 88), (43, 89)], VERMILION),
        piece([(17, 22), (111, 16), (113, 32), (18, 37)], "#93603f"),
        piece([(17, 95), (112, 91), (113, 106), (18, 111)], "#93603f"),
        disc(16, 30, 9, OCHRE, 2), disc(113, 24, 9, OCHRE, 3), disc(16, 103, 9, OCHRE, 4),
        disc(114, 98, 9, OCHRE, 5)]
    # Store: a lucky pouch, tied.
    files["store"] = [
        piece([(42, 42), (34, 18), (50, 24), (64, 12), (78, 24), (94, 17), (87, 42)], rose, True),
        piece([(44, 42), (20, 66), (16, 96), (38, 115), (64, 117), (92, 114), (112, 95), (107, 65),
               (86, 42)], VERMILION, True),
        line("M 36 44 Q 64 54 94 43", OCHRE, 8), disc(65, 82, 20, OCHRE, 7),
        piece([(59, 76), (71, 75), (72, 87), (60, 88)], VERMILION),
        line("M 92 45 Q 106 50 103 66 M 92 45 Q 112 42 116 54", OCHRE, 5),
        line("M 30 78 Q 32 66 42 60", rose, 5)]
    return {f"charm_{name}": svg(128, 128, "A charm on the cord of the title's menu.", body)
            for name, body in files.items()}


def moon_table() -> list[str]:
    return [f'"{name}": [Rect2({x}, {y}, {w}, {h}), Vector2({left}, {top})],'
            for name, ((x, y, w, h), (left, top)) in MOON_PIECES.items()]


def main() -> None:
    check = "--check" in sys.argv
    wrong = []
    files = pieces()
    for name, text in files.items():
        path = OUT / f"{name}.svg"
        if not check:
            path.write_text(text, encoding="utf-8")
        elif not path.exists() or path.read_text(encoding="utf-8") != text:
            wrong.append(name)
    player = OUT.parents[3] / "scripts/stage/moon_rabbits.gd"
    known = player.read_text(encoding="utf-8") if player.exists() else ""
    missing = [row for row in moon_table() if row not in known]
    if missing and check:
        wrong.append("moon_rabbits.gd")
    elif missing:
        print("for moon_rabbits.gd:\n\t" + "\n\t".join(moon_table()))
    print(f"{len(files)} paper pieces {'checked' if check else 'cut'}")
    if wrong:
        raise SystemExit("not the cut piece: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
