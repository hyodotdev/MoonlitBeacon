#!/usr/bin/env python3
"""Deterministically draw Moonlit Beacon environment, beacon VFX, and heart atlases.

The canvas and crop coords the Ninja Adventure sheets provided are a runtime contract.
so AtlasTexture, Sprite2D region, and particle frame counts in the scene do not change, keep the same size and
Keep the same frame grid, but redraw pixels from scratch in the Moonlit Beacon palette.

Output contract:

    world/atmosphere/raylight.png  216x102, three 72x102 frames
    world/atmosphere/night_mist.png 1024x420, keep horizontal tile and drift
    world/beacon/spark.png           70x8, seven 10x8 frames
    world/beacon/flame.png           96x12, eight 12x12 frames
    ui/heart.png                     80x16, five 16x16 frames

Image-create concepts were color and silhouette reference only. The live file uses integer coords and
only a fixed palette, so any machine yields the same bytes.
"""

from __future__ import annotations

import argparse
import hashlib
import sys
from pathlib import Path

sys.dont_write_bytecode = True

from build_warden_assets import Canvas


GAME_ROOT = Path(__file__).resolve().parents[1]
CUSTOM_ROOT = GAME_ROOT / "assets/custom"

RGBA = tuple[int, int, int, int]

OUTLINE: RGBA = (18, 25, 46, 255)
SLATE_DARK: RGBA = (42, 55, 76, 255)
MOON_DIM: RGBA = (78, 132, 153, 255)
MOON: RGBA = (114, 190, 199, 255)
MOON_LIGHT: RGBA = (172, 224, 226, 255)
MOON_CORE: RGBA = (229, 247, 238, 255)
EMBER_DARK: RGBA = (121, 48, 49, 255)
EMBER_LIGHT: RGBA = (255, 151, 67, 255)
EMBER_CORE: RGBA = (255, 225, 136, 255)

def ellipse(
    canvas: Canvas,
    cx: int,
    cy: int,
    rx: int,
    ry: int,
    color: RGBA,
) -> None:
    if rx <= 0 or ry <= 0:
        return
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                canvas.pixel(x, y, color)


def paste(sheet: Canvas, x: int, y: int, artwork: Canvas) -> None:
    sheet.blit(artwork, x, y)


def raylight_sheet() -> Canvas:
    sheet = Canvas(216, 102)
    for frame in range(3):
        x0 = frame * 72
        drift = (-7, 3, 10)[frame]
        # Distinct moonlight columns that finish inside 72x102. Low alpha is outer mist.
        sheet.polygon(
            [(x0 + 14 + drift, 1), (x0 + 31 + drift, 1),
             (x0 + 62 - drift // 2, 100), (x0 + 8, 100)],
            (MOON_LIGHT[0], MOON_LIGHT[1], MOON_LIGHT[2], 46),
        )
        sheet.polygon(
            [(x0 + 20 + drift, 1), (x0 + 28 + drift, 1),
             (x0 + 49 - drift // 3, 100), (x0 + 20, 100)],
            (MOON_CORE[0], MOON_CORE[1], MOON_CORE[2], 86),
        )
        for y in range(12 + frame * 5, 96, 18):
            x = x0 + 20 + ((y * 7 + frame * 13) % 29)
            sheet.pixel(x, y, (MOON_CORE[0], MOON_CORE[1], MOON_CORE[2], 170))
            sheet.pixel(x + 1, y, (MOON_LIGHT[0], MOON_LIGHT[1], MOON_LIGHT[2], 92))
    return sheet


def _wrapped_ellipse(
    canvas: Canvas,
    cx: int,
    cy: int,
    rx: int,
    ry: int,
    color: RGBA,
) -> None:
    """Continue an ellipse that crosses a horizontally tiling texture onto the other side."""
    for offset in (-canvas.width, 0, canvas.width):
        ellipse(canvas, cx + offset, cy, rx, ry, color)


def night_mist() -> Canvas:
    mist = Canvas(1024, 420)
    rgb = MOON_LIGHT[:3]
    # Centers and sizes are a fixed low-res cloud layer. Ellipses past x=0/1024 wrap
    # draw so a 4,400px region has no vertical seam when it tiles.
    clouds = [
        (18, 88, 126, 39), (164, 116, 112, 47), (328, 79, 145, 42),
        (512, 132, 152, 54), (694, 91, 128, 43), (864, 122, 151, 50),
        (70, 286, 154, 49), (248, 246, 127, 42), (405, 304, 162, 51),
        (594, 259, 141, 46), (754, 317, 156, 52), (938, 268, 142, 47),
    ]
    for index, (cx, cy, rx, ry) in enumerate(clouds):
        outer = (rgb[0], rgb[1], rgb[2], 34)
        middle = (rgb[0], rgb[1], rgb[2], 68)
        core = (rgb[0], rgb[1], rgb[2], 102)
        _wrapped_ellipse(mist, cx, cy, rx, ry, outer)
        _wrapped_ellipse(
            mist,
            cx + (-18, 12, 24)[index % 3],
            cy + (-5, 8)[index % 2],
            max(28, rx - 36),
            max(14, ry - 13),
            middle,
        )
        if index % 3 == 1:
            _wrapped_ellipse(
                mist,
                cx + 16,
                cy - 4,
                max(20, rx // 3),
                max(9, ry // 3),
                core,
            )
    return mist


def spark_sheet() -> Canvas:
    sheet = Canvas(70, 8)
    shapes = [
        [(5, 4)],
        [(5, 3), (5, 4), (4, 4)],
        [(5, 2), (5, 3), (5, 4), (4, 4), (6, 4)],
        [(5, 1), (5, 2), (5, 3), (5, 4), (5, 5), (3, 4), (4, 4), (6, 4), (7, 4)],
        [(5, 2), (5, 3), (5, 4), (5, 5), (3, 4), (4, 4), (6, 4), (7, 4)],
        [(5, 3), (5, 4), (4, 4), (6, 4), (5, 5)],
        [(5, 4), (6, 4)],
    ]
    for frame, points in enumerate(shapes):
        x0 = frame * 10
        for x, y in points:
            color = MOON_CORE if (x, y) == (5, 4) else MOON_LIGHT
            sheet.pixel(x0 + x, y, color)
        if frame in (3, 4):
            sheet.pixel(x0 + 5, 3, EMBER_CORE)
    return sheet


def flame_sheet() -> Canvas:
    sheet = Canvas(96, 12)
    for frame in range(8):
        x0 = frame * 12
        lean = (-1, 0, 1, 0, -1, 1, 0, 1)[frame]
        height = (8, 10, 9, 11, 9, 10, 8, 11)[frame]
        sheet.polygon(
            [(x0 + 2, 11), (x0 + 3 + lean, 7),
             (x0 + 6 + lean, 11 - height), (x0 + 9, 7), (x0 + 10, 11)],
            EMBER_DARK,
        )
        sheet.polygon(
            [(x0 + 4, 10), (x0 + 5 + lean, 6),
             (x0 + 7 + lean, max(2, 12 - height)), (x0 + 8, 10)],
            EMBER_LIGHT,
        )
        sheet.pixel(x0 + 6 + lean, 9, EMBER_CORE)
        sheet.pixel(x0 + 6 + lean, 8, MOON_CORE)
    return sheet


def _heart_frame(fill: int, pulse: bool = False) -> Canvas:
    art = Canvas(16, 16)
    outline_points = [
        (3, 3), (6, 2), (8, 4), (10, 2), (13, 3), (14, 6),
        (13, 9), (8, 14), (3, 9), (2, 6),
    ]
    art.polygon(outline_points, OUTLINE)
    inner = [
        (4, 4), (6, 3), (8, 5), (10, 3), (12, 4), (13, 6),
        (12, 8), (8, 12), (4, 8), (3, 6),
    ]
    art.polygon(inner, SLATE_DARK)
    if fill > 0:
        # Moonlight rising from below. The outline stays put so the HUD cell does not shake.
        threshold = 12 - fill * 3
        for y in range(max(3, threshold), 13):
            for x in range(3, 14):
                if art.get(x, y) == SLATE_DARK:
                    art.pixel(x, y, MOON if fill < 3 else MOON_LIGHT)
    art.pixel(5, 4, MOON_CORE if pulse or fill >= 4 else MOON_DIM)
    if fill >= 3:
        art.pixel(6, 5, MOON_CORE)
    if pulse:
        for x, y in [(1, 3), (14, 2), (14, 11), (2, 12)]:
            art.pixel(x, y, EMBER_CORE)
    return art


def heart_sheet() -> Canvas:
    sheet = Canvas(80, 16)
    frames = [
        _heart_frame(0),
        _heart_frame(1),
        _heart_frame(2),
        _heart_frame(4, True),
        _heart_frame(4),
    ]
    for frame, artwork in enumerate(frames):
        paste(sheet, frame * 16, 0, artwork)
    return sheet


def expected_outputs() -> dict[Path, bytes]:
    return {
        CUSTOM_ROOT / "world/atmosphere/raylight.png": raylight_sheet().to_png(),
        CUSTOM_ROOT / "world/atmosphere/night_mist.png": night_mist().to_png(),
        CUSTOM_ROOT / "world/beacon/spark.png": spark_sheet().to_png(),
        CUSTOM_ROOT / "world/beacon/flame.png": flame_sheet().to_png(),
        CUSTOM_ROOT / "ui/heart.png": heart_sheet().to_png(),
    }


def validate_contracts(outputs: dict[Path, bytes]) -> None:
    expected_sizes = {
        "raylight.png": (216, 102),
        "night_mist.png": (1024, 420),
        "spark.png": (70, 8),
        "flame.png": (96, 12),
        "heart.png": (80, 16),
    }
    canvases = {
        "raylight.png": raylight_sheet(),
        "night_mist.png": night_mist(),
        "spark.png": spark_sheet(),
        "flame.png": flame_sheet(),
        "heart.png": heart_sheet(),
    }
    expected_paths = {
        name: CUSTOM_ROOT / (
            "ui/heart.png" if name == "heart.png" else
            "world/atmosphere/" + name if name in {"raylight.png", "night_mist.png"} else
            "world/beacon/" + name
        )
        for name in expected_sizes
    }
    if set(outputs) != set(expected_paths.values()):
        raise RuntimeError("output path and canvas contract differ")
    for name, path in expected_paths.items():
        if outputs[path] != canvases[name].to_png():
            raise RuntimeError(f"{name}: output payload and canvas differ")
    for name, size in expected_sizes.items():
        canvas = canvases[name]
        if (canvas.width, canvas.height) != size:
            raise RuntimeError(f"{name}: canvas {(canvas.width, canvas.height)} != {size}")

    # No frame or region a live consumer crops may be empty.
    required_regions: dict[str, list[tuple[int, int, int, int]]] = {
        "raylight.png": [(index * 72, 0, 72, 102) for index in range(3)],
        "night_mist.png": [(0, 0, 1024, 420)],
        "spark.png": [(index * 10, 0, 10, 8) for index in range(7)],
        "flame.png": [(index * 12, 0, 12, 12) for index in range(8)],
        "heart.png": [(index * 16, 0, 16, 16) for index in range(5)],
    }
    for name, regions in required_regions.items():
        canvas = canvases[name]
        for x0, y0, width, height in regions:
            visible = any(
                canvas.get(x, y)[3] > 0
                for y in range(y0, y0 + height)
                for x in range(x0, x0 + width)
            )
            if not visible:
                raise RuntimeError(f"{name}: empty consumer region {(x0, y0, width, height)}")
    if len(outputs) != len(expected_sizes):
        raise RuntimeError("output file count and canvas contract count differ")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--check",
        action="store_true",
        help="confirm without writing that current PNG matches the deterministic output.",
    )
    args = parser.parse_args()
    outputs = expected_outputs()
    validate_contracts(outputs)
    stale: list[Path] = []
    for path, payload in outputs.items():
        digest = hashlib.sha256(payload).hexdigest()
        shown = path.relative_to(GAME_ROOT)
        if args.check:
            if not path.exists() or path.read_bytes() != payload:
                stale.append(path)
                print(f"stale world asset: {shown}")
            else:
                print(f"OK {shown} sha256={digest}")
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(payload)
        print(f"{shown} sha256={digest}")
    return 1 if stale else 0


if __name__ == "__main__":
    raise SystemExit(main())
