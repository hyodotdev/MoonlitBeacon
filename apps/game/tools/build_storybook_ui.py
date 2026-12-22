#!/usr/bin/env python3
"""Draw the storybook interface kit: rounded wooden frames, night-blue cloth, plump buttons.

Every piece keeps the file name, canvas and nine-patch edge that `scripts/ui/world_chrome.gd`
expects (48 of 144 for a panel, 56 of 176 for a card, 32 of 80 for a chip or a button, 16 of 48
for a bar), at four texels per logical pixel. The outlines are the dark warm brown of the painted
characters, so a menu and the world behind it look drawn by one hand.

    python3 apps/game/tools/build_storybook_ui.py            # write
    python3 apps/game/tools/build_storybook_ui.py --check    # is it what is here
"""

from __future__ import annotations

import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets/custom/ui/world"

INK = "#3a2320"
WOOD = ("#f0bd77", "#c98849", "#94572f")
GOLD = ("#fff0b0", "#ffcb52", "#d98a22")
CLOTH = ("#4d62ad", "#3a4a8d", "#2d3a75")
CREAM = "#fff6df"


def gradient(name: str, stops: tuple[str, ...]) -> str:
    step = 1 / (len(stops) - 1)
    body = "".join(f'<stop offset="{round(i * step, 3)}" stop-color="{c}"/>'
                   for i, c in enumerate(stops))
    return f'<linearGradient id="{name}" x1="0" y1="0" x2="0" y2="1">{body}</linearGradient>'


def box(size: int, inset: float, radius: float, fill: str, *, top: float = 0.0,
        bottom: float = 0.0, extra: str = "") -> str:
    """A rounded rectangle `inset` from every side, moved in further at the top or bottom."""
    width = size - 2 * inset
    height = size - 2 * inset - top - bottom
    return (f'<rect x="{inset:g}" y="{inset + top:g}" width="{width:g}" height="{height:g}" '
            f'rx="{radius:g}" fill="{fill}"{extra}/>')


def svg(width: int, height: int, note: str, defs: str, body: list[str]) -> str:
    lines = "\n  ".join(body)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
            f'viewBox="0 0 {width} {height}">\n  <!-- {note} -->\n  <defs>{defs}</defs>\n'
            f"  {lines}\n</svg>\n")


def frame(size: int, note: str, rim: tuple[str, ...], cloth: tuple[str, ...], radius: float,
          thick: float, studs: bool) -> str:
    """A plate: outline, rim, inner line, cloth, and a stitch of light inside it."""
    line = 5 if size > 100 else 4
    defs = gradient("rim", rim) + gradient("cloth", cloth)
    inner = line + thick
    body = [
        box(size, 1, radius, "#1c1230", top=4, extra=' opacity="0.45"'),
        box(size, 1, radius, INK, bottom=4),
        box(size, line, radius - line, "url(#rim)", bottom=4),
        box(size, line + 1.5, radius - line - 1.5, "none", bottom=4,
            extra=f' stroke="{CREAM}" stroke-opacity="0.45" stroke-width="2"'),
        box(size, inner, radius - inner, INK, bottom=4),
        box(size, inner + 3, max(radius - inner - 3, 4), "url(#cloth)", bottom=4),
        box(size, inner + 7, max(radius - inner - 7, 3), "none", bottom=4,
            extra=' stroke="#ffffff" stroke-opacity="0.14" stroke-width="2"'),
    ]
    if studs:
        near, far = line + thick / 2 + 6, size - line - thick / 2 - 6
        for x in (near, far):
            for y in (near, far - 4):
                body.append(f'<circle cx="{x:g}" cy="{y:g}" r="5.5" fill="{INK}"/>')
                body.append(f'<circle cx="{x:g}" cy="{y:g}" r="3.8" fill="{GOLD[1]}"/>')
                body.append(f'<circle cx="{x - 1:g}" cy="{y - 1.2:g}" r="1.4" fill="{CREAM}"/>')
    return svg(size, size, note, defs, body)


def button(note: str, face: tuple[str, ...], lip: str, *, down: bool = False,
           shine: float = 0.5) -> str:
    """A plump button with a lip under it. Pressed, it sits down on the lip."""
    drop = 0 if down else 7
    top = 5 if down else 0
    body = [
        box(80, 1, 25, INK, top=top),
        box(80, 5, 21, lip, top=top),
        box(80, 5, 21, "url(#face)", top=top, bottom=drop),
        box(80, 9, 9, "#ffffff", top=top, bottom=50 - top,
            extra=f' opacity="{shine * (0.5 if down else 1):g}"'),
    ]
    return svg(80, 80, note, gradient("face", face), body)


def ring(size: int, radius: float, note: str) -> str:
    return svg(size, size, note, "", [
        box(size, 3, radius, "none", extra=f' stroke="{GOLD[1]}" stroke-width="6"'),
        box(size, 5, radius - 2, "none", extra=f' stroke="{CREAM}" stroke-width="2.5"')])


MOON = ("M 40 17 A 23 23 0 1 0 40 63 A 23 23 0 0 0 61 49 A 19 19 0 0 1 40 17 Z")


def crest(note: str, drawing: str, disc: tuple[str, ...] = CLOTH) -> str:
    defs = gradient("rim", GOLD) + gradient("disc", disc)
    return svg(80, 80, note, defs, [
        f'<circle cx="40" cy="40" r="38" fill="{INK}"/>',
        '<circle cx="40" cy="40" r="34" fill="url(#rim)"/>',
        f'<circle cx="40" cy="40" r="28" fill="{INK}"/>',
        '<circle cx="40" cy="40" r="25.5" fill="url(#disc)"/>', drawing])


def small_moon(x: float, y: float, scale: float, fill: str = "#ffe58a") -> str:
    return (f'<path transform="translate({x:g} {y:g}) scale({scale:g}) translate(-40 -40)" '
            f'd="{MOON}" fill="{fill}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')


def seal(won: bool) -> str:
    rim = GOLD if won else ("#c9d0e6", "#8f9abf", "#5c6590")
    disc = ("#6f86dc", "#3f51a0") if won else ("#5d6488", "#3a4063")
    defs = gradient("rim", rim) + gradient("disc", disc)
    points = []
    for index in range(24):
        points.append(f'<circle cx="128" cy="128" r="13" fill="url(#rim)" stroke="{INK}" '
                      f'stroke-width="6" transform="rotate({index * 15} 128 128) translate(0 -104)"/>')
    body = points + [
        f'<circle cx="128" cy="128" r="106" fill="{INK}"/>',
        '<circle cx="128" cy="128" r="99" fill="url(#rim)"/>',
        f'<circle cx="128" cy="128" r="80" fill="{INK}"/>',
        '<circle cx="128" cy="128" r="74" fill="url(#disc)"/>',
        small_moon(124, 130, 2.1, "#ffe58a" if won else "#b9c2de")]
    if won:
        for x, y, r in ((176, 88, 11), (190, 126, 7), (166, 166, 8)):
            body.append(f'<path d="M {x} {y - r} L {x + r * .3:g} {y - r * .3:g} L {x + r} {y} '
                        f'L {x + r * .3:g} {y + r * .3:g} L {x} {y + r} L {x - r * .3:g} '
                        f'{y + r * .3:g} L {x - r} {y} L {x - r * .3:g} {y - r * .3:g} Z" '
                        f'fill="{CREAM}"/>')
    else:
        body.append(f'<path d="M 150 58 L 136 96 L 156 116 L 138 150 L 152 198" fill="none" '
                    f'stroke="{INK}" stroke-width="9" stroke-linejoin="round"/>')
    return svg(256, 256, "Journey stamp.", defs, body)


def pieces() -> dict[str, str]:
    files = {
        "frame_panel": frame(144, "Panel: a carved wooden frame round night-blue cloth.",
                             WOOD, CLOTH, 40, 11, True),
        "frame_card": frame(176, "Card: gold frame, brighter cloth.",
                            GOLD, ("#6a80d6", "#4a5db0", "#364690"), 46, 9, False),
        "frame_chip": frame(80, "Chip and list row.", WOOD, CLOTH, 26, 5, False),
        "frame_chip_lit": frame(80, "Chip that is owned or chosen.", GOLD,
                                ("#7389dc", "#5367ba", "#3e4f9c"), 26, 5, False),
        "card_focus": ring(176, 44, "Card in focus."),
        "seal_win": seal(True), "seal_lose": seal(False),
    }
    roads = {
        "ember": (("#ffdf7e", "#ffb93a", "#f59b22"), "#b8641a"),
        "steel": (("#9cc4ff", "#6f9bee", "#5480dc"), "#35559f"),
        "mint": (("#a5efc4", "#5fcf9f", "#3bb086"), "#1f7860"),
        "coral": (("#ffa996", "#f8765f", "#e85a48"), "#a23434"),
    }
    for road, (face, lip) in roads.items():
        light = tuple(_mix(c, "#ffffff", 0.2) for c in face)
        deep = tuple(_mix(c, "#2a1830", 0.14) for c in face)
        grey = tuple(_mix(c, "#6f7396", 0.74) for c in face)
        files[f"btn_{road}_normal"] = button(f"{road}, resting.", face, lip)
        files[f"btn_{road}_hover"] = button(f"{road}, under a pointer.", light, lip)
        files[f"btn_{road}_pressed"] = button(f"{road}, pushed down.", deep, lip, down=True)
        files[f"btn_{road}_disabled"] = button(f"{road}, asleep.", grey, _mix(lip, "#4a4d6b", 0.8),
                                               shine=0.16)
        files[f"btn_{road}_focus"] = ring(80, 24, f"{road}, in focus.")
    files["bar_back"] = svg(48, 48, "Track of a bar.", gradient("slot", ("#1f2550", "#333f7c")), [
        box(48, 4, 16, INK), box(48, 9, 12, "url(#slot)")])
    # The game multiplies a colour over this one, so it is light and shade only.
    files["bar_fill"] = svg(48, 48, "Fill of a bar, tinted by the game.",
                            gradient("fill", ("#ffffff", "#e6e9f6", "#a9b0cc")), [
        box(48, 4, 16, "#3c3a52"), box(48, 9, 12, "url(#fill)"),
        box(48, 13, 5, "#ffffff", bottom=14, extra=' opacity="0.8"')])
    files["bead_moon"] = svg(48, 48, "Bead of a divider.", gradient("rim", GOLD), [
        f'<circle cx="24" cy="24" r="22" fill="{INK}"/>',
        '<circle cx="24" cy="24" r="18.5" fill="url(#rim)"/>', small_moon(24, 24, 0.42, CREAM)])
    files["dais"] = svg(384, 96, "Stage under a hero: a round of lit grass.",
                        gradient("side", ("#c98849", "#7a4527")) + gradient("grass", ("#9fdc83", "#5fae62")), [
        f'<ellipse cx="192" cy="54" rx="188" ry="40" fill="{INK}"/>',
        '<ellipse cx="192" cy="53" rx="183" ry="36" fill="url(#side)"/>',
        f'<ellipse cx="192" cy="42" rx="186" ry="36" fill="{INK}"/>',
        '<ellipse cx="192" cy="42" rx="181" ry="32" fill="url(#grass)"/>',
        '<ellipse cx="192" cy="38" rx="120" ry="18" fill="#ffffff" opacity="0.18"/>'])
    ticks = "".join(
        f'<path d="M 96 17 L 104 30 L 88 30 Z" fill="{CREAM}" opacity="0.9" '
        f'transform="rotate({turn} 96 96)"/>' for turn in (0, 90, 180, 270))
    files["stick_base"] = svg(192, 192, "Where the thumb came down.", gradient("rim", GOLD), [
        f'<circle cx="96" cy="96" r="93" fill="{INK}" opacity="0.55"/>',
        '<circle cx="96" cy="96" r="87" fill="none" stroke="url(#rim)" stroke-width="6"/>',
        f'<circle cx="96" cy="96" r="82" fill="{CLOTH[-1]}" opacity="0.6"/>', ticks])
    files["stick_knob"] = svg(84, 84, "The moon under the thumb.",
                              gradient("moon", ("#fffbe6", "#ffe9a6", "#f3c566")), [
        f'<circle cx="42" cy="42" r="40" fill="{INK}"/>',
        '<circle cx="42" cy="42" r="35" fill="url(#moon)"/>',
        '<circle cx="54" cy="52" r="6" fill="#dca64c" opacity="0.5"/>',
        '<circle cx="34" cy="58" r="4" fill="#dca64c" opacity="0.45"/>',
        '<circle cx="58" cy="32" r="3.5" fill="#dca64c" opacity="0.45"/>',
        '<ellipse cx="32" cy="27" rx="12" ry="7" fill="#ffffff" opacity="0.85" '
        'transform="rotate(-32 32 27)"/>'])
    return files


def _mix(first: str, second: str, share: float) -> str:
    one = [int(first[i:i + 2], 16) for i in (1, 3, 5)]
    two = [int(second[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(a + (b - a) * share):02x}" for a, b in zip(one, two))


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
    print(f"{len(files)} interface pieces {'checked' if check else 'drawn'}")
    if wrong:
        raise SystemExit("not the drawn piece: " + ", ".join(wrong))


if __name__ == "__main__":
    main()
