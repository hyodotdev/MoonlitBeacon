#!/usr/bin/env python3
"""Cut the few pieces of the interface that are pictures: two seals, a mat and the stick.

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
    return files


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
    print(f"{len(files)} paper pieces {'checked' if check else 'cut'}")
    if wrong:
        raise SystemExit("not the cut piece: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
