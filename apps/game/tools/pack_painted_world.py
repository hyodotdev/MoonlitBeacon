#!/usr/bin/env python3
"""Pack the 4.0.0 painted masters into high-resolution runtime art.

Sources are the original generated turnaround atlases in
``notes/workflow/muse/art/4-0-0/`` (tracked in git, read-only here): six
``<hero>-turnaround.png`` sheets (columns down/up/left/right, rows are four
walk frames), ``gait/<hero>-sidewalk-v2.png`` side-walk donor strips (four
left-facing cells: contact, recover, opposite contact, recover),
and the drawn spirit frames in ``../4-1-0/spirits/`` (one 864x432 sheet a species).
The places are packed by ``pack_storybook_world.py`` and the guardians by
``pack_storybook_guardians.py``.

Every runtime sheet keeps its production path and layout, at 3x the legacy
pixelart pixel size, so ``visual_scale``/``art_zoom`` metadata in the resources
renders the same world footprint with smooth filtering:

    heroes    walk/idle 576x768 (144x192 cells, 4 dirs x 4 frames), portrait 96x96
    spirits   576x864 (144 cells, 4 dirs x 4 movement + hurt + defeat rows)

Hero idle breathes through the torso band only, so its head and soles never move. Nothing here mirrors a front view into
a back view.

    python3 apps/game/tools/pack_painted_world.py           # bake
    python3 apps/game/tools/pack_painted_world.py --check   # is current
    python3 apps/game/tools/pack_painted_world.py --report  # dims/bytes table

``--check`` byte-verifies against a fresh bake when the masters are present and
always validates the committed files structurally (sizes, grids, ink, padding).

Runtime layout contract (world units stay legacy; sheet pixels are x3):

    heroes    columns down/up/left/right, 4 walk-frame rows; solid soles
              planted on the cell bottom edge (y=192), as the legacy 64px
              cells. Walk side columns are donor-registered (left) and its
              exact mirror (right); portraits and down/up walk stay on the
              turnaround masters. Idle shares the walk head per facing:
              down/up rest on their walk row 0, sides on the donor contact
              with gathered standing legs (right mirrors left). Player and
              PlayerPreview read via Hero.cell/visual_scale
              (tests/test_hero_visuals.gd, test_hero_direction_capture.gd).
    spirits   columns down/up/left/right, 4 drawn movement rows, then one
              hurt and one defeat row; soles 18px above the cell foot. Spirit
              reads via SpiritKind.cell/visual_scale/reaction_rows
              (tests/test_spirit_visuals.gd).

tests/test_painted_world.gd re-checks every rect above against the real
texture bounds, so a layout drift fails the suite, not just this tool.
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

from pack_attack_rig import SPEC as RIG_SPEC

TOOL_DIR = Path(__file__).resolve().parent
GAME_ROOT = TOOL_DIR.parent
REPO_ROOT = GAME_ROOT.parents[1]
SOURCE_ROOT = REPO_ROOT / "notes/workflow/muse/art/4-0-0"
## The drawn spirit frames of 4.1.0: 864x432 per species (see bake_spirits).
SPIRIT_SOURCE_ROOT = REPO_ROOT / "notes/workflow/muse/art/4-1-0/spirits"

HERO_ROOT = GAME_ROOT / "assets/custom/actors/heroes"
SPIRIT_ROOT = GAME_ROOT / "assets/custom/actors/spirits"

## Runtime pixels per legacy pixelart pixel. World footprints stay identical
## because resources carry visual_scale = 1/ZOOM (actors) or art_zoom = ZOOM.
ZOOM = 3

HEROES = ("warden", "dancer", "keeper", "knight", "eclipse", "sage")
## Source row order in spirit-turnarounds.png.
SPECIES = ("drifter", "ember", "caster", "weaver", "stalker", "swarm", "wisp")

## Brief-131 side-walk donors: gait/<hero>-sidewalk-v2.png, each four
## LEFT-facing cells in contact / recover / opposite-contact / recover
## order. Runtime walk columns 2 (left) and 3 (right, exact mirror) come
## from these; idle, portraits and down/up walk columns stay on the
## turnaround masters.
GAIT_ROOT = SOURCE_ROOT / "gait"
GAIT_CELL_COUNT = 4
## Torso anchor: ink centroid-x of the top GAIT_TORSO_FRACTION of the
## solid mass (head, chest, hips; the striding legs excluded).
GAIT_TORSO_FRACTION = 0.40
## A boundary-crossing component this whole with its majority cell is one
## figure's boot tip or drapery, not two figures touching: keep it whole.
GAIT_WHOLE_SHARE = 0.90
## Core margin from a valley cut for the contact split (the 14px rule
## from _exact_cells, in one dimension).
GAIT_CORE_MARGIN = 14
## Crop bleed past a valley cut so wholly-assigned tips stay attached.
GAIT_BLEED = 32
## A detached blob this small, sitting past a cut in the bleed, is a
## severed neighbour tip rather than costume detail.
GAIT_FRAGMENT_SHARE = 0.02

HERO_CELL = (144, 192)
SPIRIT_CELL = 144

## Alpha below this is gutter noise and is zeroed, so contract edge padding is
## exact and transparent gutters stay clean under linear filtering.
INK = 8

## Legacy world heights, times ZOOM. Heroes stood 36px tall in 64px cells with
## feet on the bottom edge; spirits used per-species heights with a 6px float
## gap.
HERO_FIT_H = 36 * ZOOM
## Movement drawings 1-4, then the hurt and the defeat drawing.
SPIRIT_ROWS = 6
SPIRIT_BOB = (0, -2, 0, 2, 0, 0)
## The bat flies: its lowest wing beat needs room above the cell edge.
SPIRIT_LIFT = {"swarm": -6}
## Bodies as dark as the ground get a pale edge so a crowd of them still reads.
SPIRIT_RIM = {"swarm": (214, 204, 255, 190)}
## Hero idle breathing: the torso band alone scales vertically about the
## hips, so the head and the planted feet stay byte-identical across frames.
## Whole-body rescale is banned here: it enlarged the face every breath and
## popped the head at every walk→stop. Necks are the head-bottom rows read
## off the idle cells (chin/hood/hair end, face safely above); hips reuse the
## attack rig's own cutlines, the same anatomical line the torso strips use.
HERO_IDLE_NECK = {
    "warden": 130, "dancer": 130, "keeper": 128,
    "knight": 120, "eclipse": 126, "sage": 118,
}
HERO_IDLE_HIPS = {hero: RIG_SPEC[hero]["cutline"] for hero in HEROES}
HERO_IDLE_BREATH = (1.0, 1.02, 1.035, 1.02)
## Standing-stance surgery for the side idle (brief 186): the idle base is
## the walk donor's own contact frame, and the two planted legs rotate about
## near-cut pivots until the feet stand adjacent under the body. Cut rows sit
## just below the crotch while clearing every hand (keeper's glove hangs to
## y155, hence 157); the head and upper stay byte-identical to the walk
## frame, so stopping never changes the face. Right mirrors left exactly,
## like the walk columns.
HERO_STANCE_CUT = {
    "warden": 150, "dancer": 150, "keeper": 157,
    "knight": 150, "eclipse": 150, "sage": 150,
}
## Standing-stance targets: both legs hang vertically beneath the hips,
## with the feet landing overlapped in profile like real standing feet: the
## near boot slightly forward of the far boot, both under the torso. Each
## leg articulates in two rigid segments about its hip: the shin rotates to
## vertical while the boot below the ankle translates flat, so soles plant
## level instead of tilting onto their corners. STANCE_HALF is the foot
## center offset from the fitted cell middle (the stride torso anchor); the
## upper overlaps the hip joint by STANCE_OVERLAP rows, and shin and boot
## overlap across the ankle, so both joints hide inside the paint.
HERO_STANCE_CENTER = 72
HERO_STANCE_HALF = 5
HERO_STANCE_PIVOT_UP = 8
HERO_STANCE_OVERLAP = 6
HERO_STANCE_ANKLE = 181
## Front/back standing construction (brief 188): each down/up idle is built
## from its own walk row-0 leg, mirrored into a symmetric standing pair that
## descends from the hips with both boots planted. HERO_FRONT_HEM is the cut
## row per hero and facing (0 down, 1 up): below the garment hem, so the
## cloak/dress/coat stays intact above while the legs rebuild below. The leg
## is the planted boot column plus a small margin; everything planted outside
## the stance band (robe panels, cloak sides) and every lifted prop (hands,
## tassels, tabard and dress tips) stays where painted. HERO_FRONT_DISCARD
## names the only paint ever removed: inspected trailing-limb rectangles,
## clamped to below the hems (a smear-free replacement, not an erasure: a
## full mirrored leg takes the hidden limb's place).
HERO_FRONT_HEM = {
    "warden": {0: 170, 1: 172},
    "dancer": {0: 160, 1: 160},
    "keeper": {0: 172, 1: 172},
    "knight": {0: 172, 1: 172},
    "eclipse": {0: 178, 1: 178},
    "sage": {0: 176, 1: 178},
}
HERO_FRONT_DISCARD = {
    ("warden", 0): [(81, 170, 87, 182)],
    ("keeper", 0): [(54, 172, 71, 190)],
    ("keeper", 1): [(54, 172, 67, 190)],
}
HERO_FRONT_BAND = (52, 92)
HERO_FRONT_GAP = 4
HERO_FRONT_OVERLAP = 3
## Stance middle per cell, defaulting to the fitted cell middle. Warden's
## back cloak masses left of middle with a fold notch at x80-82, so her
## boots plant at 67, under the garment instead of the notch. Knight's back
## legs mass left with the cape split right, so his boots plant at 66.
HERO_FRONT_CENTER = {("warden", 1): 67, ("knight", 1): 66}
## Static-garment keep for the side stance (brief 197): below-cut paint
## that hangs while the legs gather must not rotate with the shins.
## Knight's trailing cloak keeps per row right of its leg edge (row bands
## to keep-from x); the gathered legs articulate beneath the hanging
## cloth. Rows below the cloak tip keep nothing, so both boots always
## plant from moved paint. Heroes without an entry keep the old behavior
## byte-exact.
HERO_STANCE_KEEP = {
    "knight": ((156, 160, 80), (161, 165, 82), (166, 170, 84),
               (171, 175, 90), (176, 177, 96)),
}
## Shin/garment split inside the staircase (brief 199): the knight's rear
## shin crosses the lower staircase in cool neutral gray, while the only
## cloth paint that low is the warm gold trim tip. Rows at or below the
## split row keep only warm donor paint (red minus blue at least the
## bias); rows above keep every blob pixel as before. Heroes without an
## entry keep the old behavior byte-exact.
HERO_STANCE_KEEP_SPLIT = {
    "knight": (166, 18),
}
## Cross-facing head calibration (brief 196): the side-walk donors painted
## the warden, knight and eclipse side heads about 15% smaller than their
## frontal heads (face height 0.60-0.86 of front, skull width 0.74-0.89),
## so turning visibly shrank the face. Each listed side head band scales
## uniformly about its anchor (factor, anchor_x, anchor_y, head_bottom):
## the face shape is preserved (no per-axis stretch, no frontal stamp)
## and the grown head composites over the donor collar. Rows below the
## scaled head and every arm-capsule row keep their exact bytes. Dancer,
## keeper and sage already match across facings and have no entry here,
## so their bytes never change.
HERO_SIDE_HEAD_CAL = {
    "warden": (1.18, 72, 84, 119),
    "knight": (1.17, 73, 100, 115),
    "eclipse": (1.19, 66, 84, 118),
}
## Audited face-core windows per hero and facing (down, side), in cell
## pixels: skin only, clear of hairlines, hood trim, ears and neck. The
## side windows fit the calibrated heads; the old smaller side faces sit
## inside them and read short, which is what the check below catches.
## Keeper has no face window: the beard mass runs continuous past the
## neck with no measurable chin, so the skull width alone is pinned.
HERO_FACE_CORE = {
    "warden": {0: (62, 106, 88, 126), 2: (50, 100, 76, 123)},
    "dancer": {0: (62, 104, 84, 122), 2: (50, 102, 62, 122)},
    "knight": {0: (63, 102, 82, 118), 2: (55, 94, 74, 118)},
    "eclipse": {0: (62, 107, 82, 121), 2: (52, 101, 70, 123)},
    "sage": {0: (62, 107, 80, 117), 2: (54, 104, 70, 115)},
}
## A core row counts toward the face when it holds this many skin pixels.
HERO_FACE_ROW_INK = 6
## Minimum side/down visible-face-height ratio per hero. A profile never
## foreshortens vertically, so calibrated sides read at or above their
## frontal height; narrow profile faces taper, so fewer rows qualify and
## each bound sits between the old defective ratio and the corrected one
## with room on both sides (warden 0.80/1.15, knight 0.60/1.00, eclipse
## 0.86/1.00). Side-swept hair covers the sage profile forehead, hence
## the lower bound at the audited 0.80.
HERO_FACE_MIN = {
    "warden": 0.95, "dancer": 0.85, "knight": 0.80,
    "eclipse": 0.93, "sage": 0.72,
}
## Skull-width sample: x window (tails and pigtails excluded; the keeper
## window keeps the whole head-plus-beard mass as one stable span) and
## eye/temple-level rows whose median opaque span is the skull.
HERO_SKULL_X = {
    "warden": {0: (45, 105), 2: (44, 102)},
    "dancer": {0: (46, 98), 2: (42, 90)},
    "keeper": {0: (36, 108), 2: (36, 108)},
    "knight": {0: (48, 96), 2: (46, 96)},
    "eclipse": {0: (44, 102), 2: (42, 92)},
    "sage": {0: (50, 90), 2: (42, 82)},
}
HERO_SKULL_ROWS = {
    "warden": {0: (114, 122), 2: (105, 113)},
    "dancer": {0: (109, 117), 2: (106, 114)},
    "keeper": {0: (108, 114), 2: (108, 114)},
    "knight": {0: (104, 112), 2: (99, 107)},
    "eclipse": {0: (108, 116), 2: (104, 112)},
    "sage": {0: (106, 114), 2: (103, 111)},
}
## Minimum side/down skull-width ratio per hero. Chibi skulls read near
## spherical, so the profile skull keeps most of the frontal width; each
## corrected hero sits between the old defective ratio and the corrected
## one (warden 0.74/0.91, knight 0.89/1.05, eclipse 0.88/0.96).
HERO_SKULL_MIN = {
    "warden": 0.85, "dancer": 0.90, "keeper": 0.90,
    "knight": 0.95, "eclipse": 0.92, "sage": 0.90,
}


def _load_master(name: str) -> Image.Image:
    path = SOURCE_ROOT / name
    if not path.is_file():
        raise RuntimeError(f"painted master is missing: {path}")
    return Image.open(path).convert("RGBA")


def _scrub_alpha(art: Image.Image) -> Image.Image:
    """Zero gutter noise; keep every other alpha level graded and smooth."""
    alpha = art.getchannel("A").point(lambda v: 0 if v < INK else v)
    out = art.copy()
    out.putalpha(alpha)
    return out


def _ink_bbox(art: Image.Image) -> tuple[int, int, int, int] | None:
    alpha = art.getchannel("A").point(lambda v: 255 if v >= INK else 0)
    return alpha.getbbox()


def _flat_bytes(art: Image.Image) -> bytes:
    """RGBA bytes with fully transparent pixels zeroed, for comparison.

    Resizes and composites leave arbitrary RGB under alpha 0 (invisible,
    but byte-real), so two identical-looking cells compare unequal. Zero
    the RGB where alpha is 0 first; every visible pixel still compares.
    """
    raw = bytearray(art.tobytes())
    for index in range(3, len(raw), 4):
        if raw[index] == 0:
            raw[index - 3] = raw[index - 2] = raw[index - 1] = 0
    return bytes(raw)


def _hero_grid(art: Image.Image) -> list[list[Image.Image]]:
    """Split a hero turnaround at its alpha gutters into 4x4 direction rows."""
    width, height = art.size
    alpha = art.getchannel("A")
    pixels = alpha.load()
    columns = [sum(
        1 for y in range(0, height, 3) if pixels[x, y] >= INK
    ) for x in range(width)]
    rows = [sum(
        1 for x in range(0, width, 3) if pixels[x, y] >= INK
    ) for y in range(height)]

    def spans(counts: list[int]) -> list[tuple[int, int]]:
        gutters: list[tuple[int, int]] = []
        start: int | None = None
        for index, count in enumerate(counts):
            if count == 0 and start is None:
                start = index
            elif count > 0 and start is not None:
                if index - start >= 4:
                    gutters.append((start, index - 1))
                start = None
        if start is not None and len(counts) - start >= 4:
            gutters.append((start, len(counts) - 1))
        found: list[tuple[int, int]] = []
        edge = 0
        for gutter_start, gutter_end in gutters:
            if gutter_start > edge:
                found.append((edge, gutter_start - 1))
            edge = gutter_end + 1
        if edge < len(counts):
            found.append((edge, len(counts) - 1))
        return found

    col_spans = spans(columns)
    row_spans = spans(rows)
    if len(col_spans) != 4 or len(row_spans) != 4:
        raise RuntimeError(
            f"hero master grid is not 4x4: {len(col_spans)}x{len(row_spans)}")
    return [
        [
            _scrub_alpha(art.crop((x0, y0, x1 + 1, y1 + 1)))
            for x0, x1 in col_spans
        ]
        for y0, y1 in row_spans
    ]


def _sidewalk_valleys(art: Image.Image) -> list[int]:
    """Three lowest-ink x-columns near the strip quarters, deterministic.

    The donor strips are unevenly spaced, so an exact quarter grid would
    cut figures; the valleys are where the background shows through most.
    Ties break toward the lower x so the choice is stable.
    """
    width, height = art.size
    alpha = art.getchannel("A").load()
    counts = [0] * width
    for x in range(width):
        total = 0
        for y in range(height):
            if alpha[x, y] >= INK:
                total += 1
        counts[x] = total
    valleys = []
    for quarter in (0.25, 0.5, 0.75):
        center = int(width * quarter)
        lo = max(0, int(center - width * 0.06))
        hi = min(width, int(center + width * 0.06))
        valleys.append(min(range(lo, hi), key=lambda x: (counts[x], x)))
    if not valleys[0] < valleys[1] < valleys[2]:
        raise RuntimeError(f"sidewalk valleys not ordered: {valleys}")
    return valleys


def _sidewalk_cells(hero: str) -> list[Image.Image]:
    """Split one donor strip into four left-facing cells.

    Valleys first (content-aware), then component assignment: every ink
    component goes wholly to its majority cell unless two figures
    genuinely touch across a cut, in which case the contact splits there
    — the _exact_cells rule in one dimension. Crops keep a bleed past
    each cut so wholly-assigned boot tips stay attached.
    """
    from array import array
    path = GAIT_ROOT / f"{hero}-sidewalk-v2.png"
    if not path.is_file():
        raise RuntimeError(f"sidewalk donor is missing: {path}")
    art = _scrub_alpha(Image.open(path).convert("RGBA"))
    width, height = art.size
    valleys = _sidewalk_valleys(art)
    edges = [0, *valleys, width]

    def cell_of(x: int) -> int:
        for index in range(GAIT_CELL_COUNT):
            if x < edges[index + 1] or index == GAIT_CELL_COUNT - 1:
                return index
        return GAIT_CELL_COUNT - 1

    data = art.getchannel("A").tobytes()
    size = width * height
    parent = array("i", [-1]) * size
    for index, value in enumerate(data):
        if value >= INK:
            parent[index] = index

    def find(node: int) -> int:
        root = node
        while parent[root] != root:
            root = parent[root]
        while parent[node] != root:
            parent[node], node = root, parent[node]
        return root

    for y in range(height):
        base = y * width
        for x in range(width):
            index = base + x
            if parent[index] < 0:
                continue
            if x > 0 and parent[index - 1] >= 0:
                parent[find(index)] = find(index - 1)
            if y > 0:
                if parent[index - width] >= 0:
                    parent[find(index)] = find(index - width)
                if x > 0 and parent[index - width - 1] >= 0:
                    parent[find(index)] = find(index - width - 1)
                if x < width - 1 and parent[index - width + 1] >= 0:
                    parent[find(index)] = find(index - width + 1)

    mass: dict[int, dict[int, int]] = {}
    members: dict[int, list[int]] = {}
    for y in range(height):
        base = y * width
        for x in range(width):
            index = base + x
            if parent[index] < 0:
                continue
            root = find(index)
            cell = cell_of(x)
            cells = mass.setdefault(root, {})
            cells[cell] = cells.get(cell, 0) + 1
            members.setdefault(root, []).append(index)

    label = array("i", [-1]) * size
    for root, cells in mass.items():
        total = sum(cells.values())
        best = max(cells, key=lambda cell: (cells[cell], -cell))
        if cells[best] / total >= GAIT_WHOLE_SHARE:
            for index in members[root]:
                label[index] = best
            continue
        contested: list[int] = []
        queue: list[int] = []
        for index in members[root]:
            x = index % width
            near = min(abs(x - valley) for valley in valleys)
            if near >= GAIT_CORE_MARGIN:
                label[index] = cell_of(x)
                queue.append(index)
            else:
                contested.append(index)
        if not queue:
            for index in members[root]:
                label[index] = best
            continue
        member_set = set(members[root])
        head = 0
        while head < len(queue):
            current = queue[head]
            head += 1
            x, y = current % width, current // width
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= width or ny >= height:
                    continue
                other = ny * width + nx
                if other in member_set and label[other] < 0:
                    label[other] = label[current]
                    queue.append(other)
        for index in contested:
            if label[index] < 0:
                label[index] = cell_of(index % width)

    cells_out: list[Image.Image] = []
    for cell in range(GAIT_CELL_COUNT):
        span_left, span_right = edges[cell], edges[cell + 1]
        left = max(0, span_left - GAIT_BLEED if cell > 0 else 0)
        right = min(width, span_right + GAIT_BLEED
                    if cell < GAIT_CELL_COUNT - 1 else width)
        crop = art.crop((left, 0, right, height))
        pixels = crop.load()
        for y in range(height):
            base = y * width
            for x in range(left, right):
                index = base + x
                if parent[index] >= 0 and label[index] != cell:
                    pixels[x - left, y] = (0, 0, 0, 0)
        cleaned = _erase_gait_fragments(crop, span_left, span_right, left)
        if _ink_bbox(cleaned) is None:
            raise RuntimeError(f"sidewalk {hero} cell {cell} is empty")
        cells_out.append(cleaned)
    return cells_out


def _erase_gait_fragments(
    cell: Image.Image, span_left: int, span_right: int, crop_left: int,
) -> Image.Image:
    """Erase severed neighbour tips past a valley cut.

    Only blobs that are detached from the figure, hold less than
    GAIT_FRAGMENT_SHARE of the cell ink, and reach past the cell's own
    span into the bleed go: contact-split halves are large and stay, and
    interior costume detail never reaches the bleed.
    """
    width, height = cell.size
    alpha = cell.getchannel("A").load()
    seen = bytearray(width * height)
    blobs: list[list[tuple[int, int]]] = []
    for sy in range(height):
        for sx in range(width):
            if alpha[sx, sy] < INK or seen[sy * width + sx]:
                continue
            blob: list[tuple[int, int]] = []
            stack = [(sx, sy)]
            seen[sy * width + sx] = 1
            while stack:
                x, y = stack.pop()
                blob.append((x, y))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if nx < 0 or ny < 0 \
                                or nx >= width or ny >= height:
                            continue
                        if alpha[nx, ny] < INK \
                                or seen[ny * width + nx]:
                            continue
                        seen[ny * width + nx] = 1
                        stack.append((nx, ny))
            blobs.append(blob)
    if len(blobs) < 2:
        return cell
    total = sum(len(blob) for blob in blobs)
    main = max(range(len(blobs)), key=lambda i: len(blobs[i]))
    out = cell.copy()
    rgb = out.load()
    for index, blob in enumerate(blobs):
        if index == main or len(blob) >= total * GAIT_FRAGMENT_SHARE:
            continue
        gmin = min(crop_left + x for x, _y in blob)
        gmax = max(crop_left + x for x, _y in blob)
        if gmin < span_left or gmax >= span_right:
            for x, y in blob:
                rgb[x, y] = (0, 0, 0, 0)
    return _scrub_alpha(out)


def _gait_anchor(cell: Image.Image) -> tuple[float, tuple, tuple]:
    """Torso centroid-x plus the solid and 32-level bboxes of one cell."""
    solid = cell.getchannel("A").point(
        lambda v: 255 if v >= 64 else 0).getbbox()
    if solid is None:
        raise RuntimeError("stride cell has no solid ink")
    ground = cell.getchannel("A").point(
        lambda v: 255 if v >= 32 else 0).getbbox()
    assert ground is not None
    band_bottom = solid[1] + int(
        (solid[3] - solid[1]) * GAIT_TORSO_FRACTION)
    alpha = cell.getchannel("A").load()
    total = 0
    count = 0
    for y in range(solid[1], band_bottom):
        for x in range(solid[0], solid[2]):
            if alpha[x, y] >= 64:
                total += x
                count += 1
    if not count:
        raise RuntimeError("stride cell has no torso ink")
    return total / count, solid, ground


def _fit_stride(cells: list[Image.Image], hero: str) -> list[Image.Image]:
    """Place four left-facing stride cells with one scale, soles planted.

    The scale comes from the taller contact pose (cells 0 and 2) to
    HERO_FIT_H, so passing poses keep their true body size instead of
    being enlarged to contact height. Every cell centers its torso
    anchor on the cell middle and plants its 32-level soles on the
    bottom edge; one global shrink keeps the 4px side/top gutters the
    frame contract requires.
    """
    cell_w, cell_h = HERO_CELL
    anchors = [_gait_anchor(cell) for cell in cells]
    ref_h = max(anchors[0][1][3] - anchors[0][1][1],
                anchors[2][1][3] - anchors[2][1][1])
    scale = HERO_FIT_H / ref_h
    for _pass in range(4):
        shrunk = False
        for cell, (cx, _solid, ground) in zip(cells, anchors):
            full = _ink_bbox(cell)
            assert full is not None
            left_off = (cx - full[0]) * scale
            right_off = (full[2] - cx) * scale
            above = (ground[3] - full[1]) * scale
            for have, want in (
                (left_off, cell_w / 2.0 - 4.0),
                (right_off, cell_w / 2.0 - 4.0),
                (above, cell_h - 4.0),
            ):
                if have > want:
                    scale *= want / have
                    shrunk = True
        if not shrunk:
            break
    placed: list[Image.Image] = []
    for cell, (cx, _solid, ground) in zip(cells, anchors):
        full = _ink_bbox(cell)
        assert full is not None
        size = (max(1, round((full[2] - full[0]) * scale)),
                max(1, round((full[3] - full[1]) * scale)))
        art = cell.crop(full).resize(size, Image.Resampling.LANCZOS)
        at_x = round(cell_w / 2.0 - (cx - full[0]) * scale)
        at_y = round(cell_h - (ground[3] - full[1]) * scale)
        sheet = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
        sheet.alpha_composite(art, (at_x, at_y))
        sheet = _scrub_alpha(sheet)
        box = _ink_bbox(sheet)
        assert box is not None and box[0] >= 4 \
            and box[2] <= cell_w - 4 and box[1] >= 4, (hero, box)
        soles = sheet.getchannel("A").point(
            lambda v: 255 if v >= 32 else 0).getbbox()
        assert soles is not None and soles[3] == cell_h, (hero, soles)
        placed.append(sheet)
    return placed


def _solid_bbox(art: Image.Image) -> tuple[int, int, int, int] | None:
    """Bounding box of the figure's solid mass (alpha >= 64).

    Faint dust skirts and soft snow edges below the feet must not plant the
    figure: the soles are where the solid body ends, and the faint art settles
    onto the ground under them.
    """
    solid = art.getchannel("A").point(lambda v: 255 if v >= 64 else 0)
    return solid.getbbox()


def _natural_fit_scale(
    art: Image.Image,
    box_w: int,
    box_h: int,
    cell_w: int,
    cell_h: int,
    feet_y: int,
    fit_h: int | None = None,
) -> float:
    """The scale _fit_box would place this figure at, without placing it."""
    figure = _scrub_alpha(art)
    full = _ink_bbox(figure)
    if full is None:
        raise RuntimeError("empty figure")
    solid = _solid_bbox(figure) or full
    solid_h = solid[3] - solid[1]
    full_w, full_h = full[2] - full[0], full[3] - full[1]
    # Solid soles sit this far above the full-art bottom.
    soles_up = full[3] - solid[3]
    if fit_h is not None:
        scale = fit_h / solid_h
        if full_w * scale > box_w:
            scale = box_w / full_w
    else:
        scale = min(box_w / full_w, box_h / full_h)
    for _pass in range(3):
        placed_w = full_w * scale
        placed_top = feet_y - (full_h - soles_up) * scale
        placed_left = (cell_w - placed_w) / 2.0
        shrink = 1.0
        if placed_top < 4.0:
            shrink = min(shrink, (feet_y - 4.0) / (full_h - soles_up) / scale
                         if full_h > soles_up else 1.0)
        if placed_left < 2.0:
            shrink = min(shrink, (cell_w - 4.0) / full_w / scale)
        if shrink >= 1.0:
            break
        scale *= shrink
    return scale


def _fit_box(
    art: Image.Image,
    box_w: int,
    box_h: int,
    cell_w: int,
    cell_h: int,
    feet_y: int,
    fit_h: int | None = None,
    fixed_scale: float | None = None,
) -> Image.Image:
    """Fit a figure from its measured bounds, feet planted at feet_y.

    Scales the solid-mass box to fit_h tall (or the full art into box_w x
    box_h when fit_h is None), centers horizontally, and plants the solid
    soles on feet_y. Faint skirts below the soles settle onto the ground;
    anything above the head or past the sides shrinks the whole placement to
    fit instead of clipping. A fixed scale (one hero column sharing its row-0
    scale so walk frames differ by translation, never a rescale) is verified
    against the gutters instead: an overflow raises rather than shrinking
    one frame behind the others.
    """
    figure = _scrub_alpha(art)
    full = _ink_bbox(figure)
    if full is None:
        raise RuntimeError("empty figure")
    solid = _solid_bbox(figure) or full
    full_w, full_h = full[2] - full[0], full[3] - full[1]
    # Solid soles sit this far above the full-art bottom.
    soles_up = full[3] - solid[3]
    if fixed_scale is None:
        scale = _natural_fit_scale(
            art, box_w, box_h, cell_w, cell_h, feet_y, fit_h)
    else:
        scale = fixed_scale
        placed_w = full_w * scale
        placed_top = feet_y - (full_h - soles_up) * scale
        placed_left = (cell_w - placed_w) / 2.0
        if placed_top < 4.0 or placed_left < 2.0 \
                or placed_left + placed_w > cell_w - 2.0:
            raise RuntimeError(
                f"fixed-scale fit overflows gutters: top={placed_top:.1f} "
                f"left={placed_left:.1f} w={placed_w:.1f}")
    size = (max(1, round(full_w * scale)), max(1, round(full_h * scale)))
    art = figure.crop(full).resize(size, Image.Resampling.LANCZOS)
    soles = round((full_h - soles_up) * scale)
    cell = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    cell.alpha_composite(art, ((cell_w - art.width) // 2, feet_y - soles))
    return _scrub_alpha(cell)


def _sole_feet(
    cell: Image.Image, x_lo: int = 0, x_hi: int | None = None,
) -> list[tuple[int, int]]:
    """The two planted feet as x-ranges, from the sole rows.

    Columns inked in at least two of the bottom eight rows group into runs;
    the two widest runs at least 4px wide are the feet. A standing cell and
    a contact cell both qualify; a passing cell with one lifted foot fails
    loudly instead of gathering half a stance. The optional x window
    restricts the hunt to the stance band, past robe panels and cloak sides
    that plant outside it.
    """
    width, height = cell.size
    if x_hi is None:
        x_hi = width
    pixels = cell.load()
    covered = [0] * width
    for y in range(height - 8, height):
        for x in range(x_lo, min(x_hi, width)):
            if pixels[x, y][3] >= INK:
                covered[x] += 1
    feet: list[tuple[int, int]] = []
    start: int | None = None
    for x in range(x_lo, min(x_hi, width)):
        if covered[x] >= 2 and start is None:
            start = x
        elif covered[x] < 2 and start is not None:
            if x - start >= 4:
                feet.append((start, x - 1))
            start = None
    if start is not None and min(x_hi, width) - start >= 4:
        feet.append((start, min(x_hi, width) - 1))
    feet.sort(key=lambda span: -(span[1] - span[0]))
    return sorted(feet[:2])


def _stance_valley(
    cell: Image.Image, cut: int, left: tuple[int, int],
    right: tuple[int, int],
) -> int:
    """Background column between the feet: least ink, ties toward left."""
    pixels = cell.load()
    best = left[1]
    best_ink = None
    for x in range(left[1], right[0] + 1):
        ink = sum(
            1 for y in range(cut + 6, cell.height)
            if pixels[x, y][3] >= INK)
        if best_ink is None or ink < best_ink:
            best_ink = ink
            best = x
    return best


def _below_cut_blobs(
    cell: Image.Image, cut: int,
) -> list[dict]:
    """8-connected ink blobs strictly below the cut row, with extents."""
    width, height = cell.size
    pixels = cell.load()
    seen = bytearray(width * height)
    blobs: list[dict] = []
    for sy in range(cut, height):
        for sx in range(width):
            if pixels[sx, sy][3] < INK or seen[sy * width + sx]:
                continue
            points: list[tuple[int, int]] = []
            stack = [(sx, sy)]
            seen[sy * width + sx] = 1
            while stack:
                x, y = stack.pop()
                points.append((x, y))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if nx < 0 or ny < cut \
                                or nx >= width or ny >= height:
                            continue
                        if pixels[nx, ny][3] < INK \
                                or seen[ny * width + nx]:
                            continue
                        seen[ny * width + nx] = 1
                        stack.append((nx, ny))
            blobs.append({
                "points": points,
                "ymax": max(y for _x, y in points),
            })
    return blobs


def _gather_stance(
    base: Image.Image, cut: int, hero: str, neck: int,
    center: int = HERO_STANCE_CENTER, half: int = HERO_STANCE_HALF,
    overlap: int = HERO_STANCE_OVERLAP,
) -> Image.Image:
    """Stand a contact frame up: vertical shins, level overlapped boots.

    Each leg articulates about its hip: the shin rotates to vertical while
    the boot below the ankle translates flat to its footing, so the near
    boot lands slightly forward of the far boot with both soles level on
    the ground. Cloak tips and sashes (blobs ending above row 178) stay
    where the wind left them, and HERO_STANCE_KEEP garment rows paste back
    over the shins, so hanging cloth keeps its donor paint in front of
    the gathered legs. Rows above the cut plus the overlap come from the
    base untouched; swung thigh paint never reaches the head rows, which
    the assert below pins byte-identical.
    """
    import math
    width, height = base.size
    ankle = HERO_STANCE_ANKLE
    feet = _sole_feet(base)
    if len(feet) != 2:
        raise RuntimeError(f"stance {hero}: want 2 planted feet, got {feet}")
    (front_lo, front_hi), (rear_lo, rear_hi) = feet
    valley = _stance_valley(base, cut, feet[0], feet[1])
    blobs = _below_cut_blobs(base, cut)
    kept = {point for blob in blobs if blob["ymax"] < 178
            for point in blob["points"]}
    garment: set[tuple[int, int]] = set()
    keep = HERO_STANCE_KEEP.get(hero)
    split = HERO_STANCE_KEEP_SPLIT.get(hero)
    if keep is not None:
        base_px = base.load()
        for blob in blobs:
            for x, y in blob["points"]:
                for lo, hi, edge in keep:
                    if not lo <= y <= hi or x < edge:
                        continue
                    if split is not None and y >= split[0]:
                        red, _green, blue, _alpha = base_px[x, y]
                        if red - blue < split[1]:
                            break
                    garment.add((x, y))
                    break
    front_shin = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    rear_shin = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    front_boot = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    rear_boot = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    still = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    cloth = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    fs_px, rs_px = front_shin.load(), rear_shin.load()
    fb_px, rb_px = front_boot.load(), rear_boot.load()
    still_px, cloth_px, base_px = still.load(), cloth.load(), base.load()
    for blob in blobs:
        for x, y in blob["points"]:
            if (x, y) in garment:
                cloth_px[x, y] = base_px[x, y]
            elif (x, y) in kept:
                still_px[x, y] = base_px[x, y]
            elif x < valley:
                if y < ankle + 5:
                    fs_px[x, y] = base_px[x, y]
                if y >= ankle - 5:
                    fb_px[x, y] = base_px[x, y]
            else:
                if y < ankle + 5:
                    rs_px[x, y] = base_px[x, y]
                if y >= ankle - 5:
                    rb_px[x, y] = base_px[x, y]
    pivot_y = cut - HERO_STANCE_PIVOT_UP
    lever = float(height - 1 - pivot_y)
    front_cx = (front_lo + front_hi) / 2.0
    rear_cx = (rear_lo + rear_hi) / 2.0
    want_front_cx = float(center - half)
    want_rear_cx = float(center + half)
    front_turn = math.degrees(math.atan2(want_front_cx - front_cx, lever))
    rear_turn = math.degrees(math.atan2(want_rear_cx - rear_cx, lever))
    ## Swinging inward about the hips dives along the arc, so the rotation
    ## runs on a padded canvas (else the shins clip) and replants signed.
    pad = 8
    front_pad = Image.new("RGBA", (width, height + pad), (0, 0, 0, 0))
    rear_pad = Image.new("RGBA", (width, height + pad), (0, 0, 0, 0))
    front_pad.alpha_composite(front_shin, (0, 0))
    rear_pad.alpha_composite(rear_shin, (0, 0))
    front_pad = front_pad.rotate(
        front_turn, resample=Image.Resampling.BICUBIC,
        center=(want_front_cx, pivot_y))
    rear_pad = rear_pad.rotate(
        rear_turn, resample=Image.Resampling.BICUBIC,
        center=(want_rear_cx, pivot_y))
    ## The swing dives wide corners past the ankle, so clip the shins at a
    ## level ankle line: the flat boot tops continue beneath, and no shin
    ## corner ever reaches the soles.
    for layer in (front_pad, rear_pad):
        layer_px = layer.load()
        for y in range(ankle + 3, height + pad):
            for x in range(width):
                layer_px[x, y] = (0, 0, 0, 0)

    def solid_bottom(part: Image.Image, label: str) -> int:
        solid = part.getchannel("A").point(
            lambda v: 255 if v >= INK else 0).getbbox()
        if solid is None:
            raise RuntimeError(f"stance {hero}: {label} vanished")
        return solid[3] - 1

    def replanted(part: Image.Image, label: str) -> Image.Image:
        shift = (ankle + 5 - 1) - solid_bottom(part, label)
        if not 0 <= shift <= 6:
            raise RuntimeError(
                f"stance {hero}: {label} replants {shift}px, want 0..6")
        out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        out.alpha_composite(part, (0, shift))
        return out

    front_shin = replanted(front_pad, "front shin")
    rear_shin = replanted(rear_pad, "rear shin")

    def planted_boot(part: Image.Image, want_cx: float, label: str,
                     foot_cx: float) -> Image.Image:
        bottom = solid_bottom(part, label)
        if bottom < height - 3:
            raise RuntimeError(
                f"stance {hero}: {label} ends at {bottom}, want ~191")
        out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        out.alpha_composite(
            part, (round(want_cx - foot_cx), (height - 1) - bottom))
        return out

    front_boot = planted_boot(front_boot, want_front_cx, "front boot",
                              front_cx)
    rear_boot = planted_boot(rear_boot, want_rear_cx, "rear boot", rear_cx)
    stood = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    stood.alpha_composite(still, (0, 0))
    stood.alpha_composite(rear_boot, (0, 0))
    stood.alpha_composite(front_boot, (0, 0))
    stood.alpha_composite(rear_shin, (0, 0))
    stood.alpha_composite(front_shin, (0, 0))
    if garment:
        stood.alpha_composite(cloth, (0, 0))
    stood.alpha_composite(base.crop((0, 0, width, cut + overlap)), (0, 0))
    stood = _scrub_alpha(stood)
    if _flat_bytes(stood.crop((0, 0, width, neck))) \
            != _flat_bytes(base.crop((0, 0, width, neck))):
        raise RuntimeError(f"stance {hero}: head changed above the neck")
    landed = _sole_feet(stood, 40, 104)
    if len(landed) == 2:
        if landed[1][0] - landed[0][1] > 8:
            raise RuntimeError(f"stance {hero}: boots split, not standing")
    elif len(landed) == 1:
        sole_w = landed[0][1] - landed[0][0]
        if not 18 <= sole_w <= 54:
            raise RuntimeError(
                f"stance {hero}: merged sole {sole_w}px, want 18..54")
    else:
        raise RuntimeError(f"stance {hero}: no planted boots found")
    return stood


def _stand_front(
    base: Image.Image, hero: str, facing: int, hem: int, neck: int,
    center: int = HERO_STANCE_CENTER, gap: int = HERO_FRONT_GAP,
    overlap: int = HERO_FRONT_OVERLAP,
) -> Image.Image:
    """Stand a front/back stride up: mirror the leg into a planted pair.

    The planted boot column (plus a small margin) is extracted from below
    the garment hem and seated twice, symmetric about the cell middle with
    `gap` between the inner boot edges: two relaxed legs descending from
    the hips, both boots on the soles. Trailing-limb rectangles go first
    (clamped below the hem); planted paint outside the stance band and all
    lifted props stay where painted; the upper overlaps the leg tops so the
    shins tuck under the garment. The head rows never change.
    """
    width, height = base.size
    band_lo, band_hi = HERO_FRONT_BAND
    work = base.copy()
    work_px = work.load()
    for x0, y0, x1, y1 in HERO_FRONT_DISCARD.get((hero, facing), []):
        for y in range(max(y0, hem), min(y1 + 1, height)):
            for x in range(max(x0, 0), min(x1 + 1, width)):
                work_px[x, y] = (0, 0, 0, 0)
    blobs = _below_cut_blobs(work, hem)
    soles = _sole_feet(work, band_lo, band_hi)
    planted = [b for b in blobs
               if any(y == height - 1 for _x, y in b["points"])]
    if not soles or not planted:
        raise RuntimeError(f"front stance {hero}/{facing}: no planted boot")
    main = max(soles, key=lambda span: span[1] - span[0])
    sole_lo, sole_hi = main
    win_lo = max(band_lo, sole_lo - 6)
    win_hi = min(band_hi, sole_hi + 6)
    host = None
    for blob in planted:
        if any(sole_lo <= x <= sole_hi and y == height - 1
               for x, y in blob["points"]):
            host = blob
            break
    if host is None:
        raise RuntimeError(f"front stance {hero}/{facing}: sole has no leg")
    leg = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    leg_px, work_px = leg.load(), work.load()
    for x, y in host["points"]:
        if win_lo <= x <= win_hi:
            leg_px[x, y] = work_px[x, y]
    leg_box = leg.getchannel("A").point(
        lambda v: 255 if v >= INK else 0).getbbox()
    if leg_box is None:
        raise RuntimeError(f"front stance {hero}/{facing}: leg window empty")
    want_left_hi = center - (gap // 2) - 1
    want_right_lo = center + (gap - gap // 2)
    sole_w = sole_hi - sole_lo
    left = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    right = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    left.alpha_composite(leg, (want_left_hi - sole_hi, 0))
    mirror = leg.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    right.alpha_composite(mirror, (want_right_lo - (width - 1 - sole_hi), 0))
    kept = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    kept_px = kept.load()
    host_points = set(host["points"])
    for blob in blobs:
        for x, y in blob["points"]:
            if (x, y) in host_points and win_lo <= x <= win_hi:
                continue
            kept_px[x, y] = work_px[x, y]
    upper = work.crop((0, 0, width, hem + overlap))
    upper_px = upper.load()
    for y in range(overlap):
        for x in range(max(0, win_lo - 2), min(width, win_hi + 3)):
            upper_px[x, y + hem] = (0, 0, 0, 0)
    stood = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    stood.alpha_composite(kept, (0, 0))
    stood.alpha_composite(right, (0, 0))
    stood.alpha_composite(left, (0, 0))
    stood.alpha_composite(upper, (0, 0))
    stood = _scrub_alpha(stood)
    if _flat_bytes(stood.crop((0, 0, width, neck))) \
            != _flat_bytes(base.crop((0, 0, width, neck))):
        raise RuntimeError(f"front stance {hero}/{facing}: head changed")
    check = _sole_feet(stood, band_lo, band_hi)
    if len(check) != 2:
        raise RuntimeError(
            f"front stance {hero}/{facing}: stands on {len(check)}, want 2")
    if check[1][0] - check[0][1] > 8:
        raise RuntimeError(f"front stance {hero}/{facing}: boots split")
    mid = (check[0][0] + check[1][1]) / 2.0
    if abs(mid - center) > 6:
        raise RuntimeError(f"front stance {hero}/{facing}: off middle")
    stood_px = stood.load()
    for boot_lo, boot_hi in check:
        bottom = -1
        for y in range(height - 1, -1, -1):
            if stood_px[(boot_lo + boot_hi) // 2, y][3] >= INK:
                bottom = y
                break
        if bottom != height - 1:
            raise RuntimeError(
                f"front stance {hero}/{facing}: boot floats at {bottom}")
    tuck_px = base.load()
    for slot_cx in (want_left_hi - sole_w / 2.0,
                    want_right_lo + sole_w / 2.0):
        if tuck_px[int(slot_cx), hem - 1][3] < 64:
            raise RuntimeError(
                f"front stance {hero}/{facing}: leg top floats at {slot_cx}")
    return stood


def _idle_breath(
    base: Image.Image, neck: int, hips: int, scale: float,
) -> Image.Image:
    """One idle frame: the torso band breathes, head and feet never move.

    Rows [0, neck) and [hips, 192) come from the base untouched; the band
    between scales vertically about the hips, growing upward under the
    pasted-back head. Scale 1.0 returns the base itself, unresampled. The
    head and legs paste hard (exact bytes, not a blend), so anti-aliased
    chin and sole fringes never re-composite against the shifted band.
    """
    if scale == 1.0:
        return base
    width, height = base.size
    band = base.crop((0, neck, width, hips))
    grown_h = max(1, round((hips - neck) * scale))
    grown = band.resize((width, grown_h), Image.Resampling.BICUBIC)
    frame = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    frame.alpha_composite(grown, (0, hips - grown_h))
    frame.paste(base.crop((0, 0, width, neck)), (0, 0))
    frame.paste(base.crop((0, hips, width, height)), (0, hips))
    frame = _scrub_alpha(frame)
    if _flat_bytes(frame.crop((0, 0, width, neck))) \
            != _flat_bytes(base.crop((0, 0, width, neck))):
        raise RuntimeError("idle breath moved the head")
    if _flat_bytes(frame.crop((0, hips, width, height))) \
            != _flat_bytes(base.crop((0, hips, width, height))):
        raise RuntimeError("idle breath moved the planted feet")
    return frame


def _shifted(cell: Image.Image, dx: int, dy: int) -> Image.Image:
    if dx == 0 and dy == 0:
        return cell
    out = Image.new("RGBA", cell.size, (0, 0, 0, 0))
    out.alpha_composite(cell, (dx, dy))
    return out


def _calibrate_side_head(cell: Image.Image, hero: str, neck: int) -> Image.Image:
    """Grow one undersized donor side head to its frontal proportion.

    Rows [0, head_bottom) scale uniformly about the anchor and composite
    over the donor collar, so the skull, face and eye read at the same
    scale as the front while the chin keeps its clean collar join. Rows
    below the scaled head keep their exact bytes, every attack-rig arm
    capsule starts below the scaled head, and the grown head keeps the
    frame-contract gutters.
    """
    factor, anchor_x, anchor_y, head_bottom = HERO_SIDE_HEAD_CAL[hero]
    width = cell.width
    head = cell.crop((0, 0, width, head_bottom))
    grown = head.resize((round(width * factor), round(head_bottom * factor)),
                        Image.Resampling.LANCZOS)
    at_x = round(anchor_x - anchor_x * factor)
    at_y = round(anchor_y - anchor_y * factor)
    out = cell.copy()
    out.alpha_composite(grown, (at_x, at_y))
    out = _scrub_alpha(out)
    bottom = at_y + grown.height
    if _flat_bytes(out.crop((0, bottom, width, neck))) \
            != _flat_bytes(cell.crop((0, bottom, width, neck))):
        raise RuntimeError(f"head calibration {hero}: rows below {bottom} moved")
    capsule_top = min(
        arm["S"][1] - (arm["w1"] / 2.0 + 1.0)
        for arm in RIG_SPEC[hero]["arms"]["left"].values())
    if bottom > int(capsule_top):
        raise RuntimeError(
            f"head calibration {hero}: head reaches {bottom}, "
            f"arm capsules start at {capsule_top:.1f}")
    box = out.getchannel("A").point(
        lambda v: 255 if v >= INK else 0).getbbox()
    if box is None or box[0] < 4 or box[1] < 4 or box[2] > width - 4:
        raise RuntimeError(f"head calibration {hero}: breaks its gutters")
    return out


def _headed(
    frame: Image.Image, head: Image.Image, neck: int,
) -> Image.Image:
    """One walk frame wearing its column's canonical head, pixel-fixed.

    Rows [0, neck) come from the fitted row-0 head band byte-exact (a hard
    paste, not a blend, so chin and hair fringes never re-composite); rows
    below keep the frame's own torso, arms and striding legs. The skull,
    eyes and baseline never move between frames; the neck join is the
    frame's own collar meeting the canonical chin.
    """
    out = frame.copy()
    out.paste(head, (0, 0))
    if out.crop((0, 0, out.width, neck)).tobytes() != head.tobytes():
        raise RuntimeError("canonical head paste is not byte-exact")
    return out


def bake_heroes() -> dict[Path, Image.Image]:
    """Six walk/idle sheet pairs plus full-body portraits.

    Walk columns share one scale per facing: sides from the registered gait
    donors (left) and their exact mirrors (right) via _fit_stride, down/up
    from the turnaround masters fitted at their row-0 scale, so frames
    differ by translation, never a rescale. Undersized donor side heads
    grow to their frontal proportion first (HERO_SIDE_HEAD_CAL), so the
    canonical head below is already the corrected one. Every walk frame wears its
    fitted row-0 head band pixel-fixed, the same bytes idle shares, so one
    canonical skull, face and baseline holds through motion; legs, arms
    and hair below the neck keep their alternating paint. Idle shares the
    walk head per facing and
    stands on rebuilt lower bodies: down/up mirror their own walk row-0 leg
    into a symmetric planted pair, sides gather the donor contact's legs
    vertically under the hips with overlapped profile feet, right mirroring
    left. Idle frames breathe through the torso band only; head and planted
    feet stay byte-identical on every frame.
    """
    out: dict[Path, Image.Image] = {}
    cell_w, cell_h = HERO_CELL
    for hero in HEROES:
        master = _load_master(f"{hero}-turnaround.png")
        grid = _hero_grid(master)
        stride = _fit_stride(_sidewalk_cells(hero), hero)
        neck = HERO_IDLE_NECK[hero]
        if hero in HERO_SIDE_HEAD_CAL:
            stride[0] = _calibrate_side_head(stride[0], hero, neck)
        side_head = stride[0].crop((0, 0, cell_w, neck))
        stride = [stride[0]] + [
            _headed(frame, side_head, neck) for frame in stride[1:]
        ]
        walk = Image.new("RGBA", (cell_w * 4, cell_h * 4), (0, 0, 0, 0))
        idle = Image.new("RGBA", (cell_w * 4, cell_h * 4), (0, 0, 0, 0))
        hips = HERO_IDLE_HIPS[hero]
        stood_left = _gather_stance(
            stride[0], HERO_STANCE_CUT[hero], hero, neck)
        for direction in range(4):
            col_scale: float | None = None
            front_head = None
            row0 = None
            if direction == 2:
                rest = stood_left
            elif direction == 3:
                rest = _mirrored(stood_left)
            else:
                front_cx = HERO_FRONT_CENTER.get(
                    (hero, direction), HERO_STANCE_CENTER)
                col_scale = _natural_fit_scale(
                    grid[0][direction], cell_w - 12, cell_h - 8,
                    cell_w, cell_h, cell_h, HERO_FIT_H)
                row0 = _fit_box(
                    grid[0][direction], cell_w - 12, cell_h - 8,
                    cell_w, cell_h, cell_h, HERO_FIT_H,
                    fixed_scale=col_scale)
                front_head = row0.crop((0, 0, cell_w, neck))
                rest = _stand_front(
                    row0, hero, direction,
                    HERO_FRONT_HEM[hero][direction], neck, center=front_cx)
            for frame in range(4):
                if direction == 2:
                    pose = stride[frame]
                elif direction == 3:
                    pose = _mirrored(stride[frame])
                else:
                    assert col_scale is not None
                    assert front_head is not None
                    assert row0 is not None
                    if frame == 0:
                        pose = row0
                    else:
                        try:
                            pose = _fit_box(
                                grid[frame][direction], cell_w - 12, cell_h - 8,
                                cell_w, cell_h, cell_h, HERO_FIT_H,
                                fixed_scale=col_scale)
                        except RuntimeError as exc:
                            raise RuntimeError(
                                f"walk {hero}/{direction}/{frame}: {exc}"
                            ) from exc
                        pose = _headed(pose, front_head, neck)
                walk.alpha_composite(pose, (direction * cell_w, frame * cell_h))
                breath = _idle_breath(rest, neck, hips, HERO_IDLE_BREATH[frame])
                idle.alpha_composite(
                    breath, (direction * cell_w, frame * cell_h))
        out[HERO_ROOT / hero / "walk.png"] = walk
        out[HERO_ROOT / hero / "idle.png"] = idle
        figure = _scrub_alpha(grid[0][0])
        box = _ink_bbox(figure)
        assert box is not None
        figure = figure.crop(box)
        scale = 88.0 / max(figure.width, figure.height)
        figure = figure.resize(
            (max(1, round(figure.width * scale)),
             max(1, round(figure.height * scale))),
            Image.Resampling.LANCZOS)
        portrait = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
        portrait.alpha_composite(figure, (
            (96 - figure.width) // 2, (96 - figure.height) // 2))
        out[HERO_ROOT / hero / "portrait.png"] = _scrub_alpha(portrait)
    return out


def _pale_rim(cell: Image.Image, color: tuple[int, int, int, int]) -> Image.Image:
    """A soft light edge under the body, for a dark body on dark ground."""
    alpha = cell.getchannel("A")
    halo = alpha.filter(ImageFilter.MaxFilter(5)).filter(
        ImageFilter.GaussianBlur(0.8))
    rim = Image.new("RGBA", cell.size, color[:3] + (0,))
    rim.putalpha(halo.point(lambda v: v * color[3] // 255))
    rim.alpha_composite(cell)
    return _scrub_alpha(rim)


def bake_spirits() -> dict[Path, Image.Image]:
    """Seven drawn sheets: four movement rows, then a hurt and a defeat row.

    The masters hold one row per view (front, back, side facing left) and one
    column per drawing (four movement drawings, hurt, defeat), already cut to
    the runtime cell with the soles on row 126. The right-facing column is the
    left one mirrored: a side view mirrors, a front view never becomes a back.
    """
    out: dict[Path, Image.Image] = {}
    for name in SPECIES:
        path = SPIRIT_SOURCE_ROOT / f"{name}.png"
        if not path.is_file():
            raise RuntimeError(f"spirit master is missing: {path}")
        master = Image.open(path).convert("RGBA")
        want = (SPIRIT_CELL * SPIRIT_ROWS, SPIRIT_CELL * 3)
        if master.size != want:
            raise RuntimeError(f"{path.name} is {master.size}, want {want}")
        sheet = Image.new(
            "RGBA", (SPIRIT_CELL * 4, SPIRIT_CELL * SPIRIT_ROWS), (0, 0, 0, 0))
        for direction, view in enumerate((0, 1, 2, 2)):
            for frame in range(SPIRIT_ROWS):
                cell = _scrub_alpha(master.crop((
                    frame * SPIRIT_CELL, view * SPIRIT_CELL,
                    (frame + 1) * SPIRIT_CELL, (view + 1) * SPIRIT_CELL)))
                if direction == 3:
                    cell = cell.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                if name in SPIRIT_RIM:
                    cell = _pale_rim(cell, SPIRIT_RIM[name])
                cell = _shifted(
                    cell, 0, SPIRIT_BOB[frame] + SPIRIT_LIFT.get(name, 0))
                sheet.alpha_composite(
                    cell, (direction * SPIRIT_CELL, frame * SPIRIT_CELL))
        out[SPIRIT_ROOT / f"{name}.png"] = sheet
    return out


def _mirrored(art: Image.Image) -> Image.Image:
    return art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def bake_all() -> dict[Path, Image.Image]:
    baked: dict[Path, Image.Image] = {}
    for group in (bake_heroes, bake_spirits):
        baked.update(group())
    return baked


## Committed-file spec: path -> (width, height, alpha mode, grid checks).
## A grid check is (columns, rows, cell_w, cell_h, pad_l, pad_r, pad_t, pad_b):
## every frame must hold ink and keep the padding strips fully transparent.
def output_specs() -> dict[Path, tuple[int, int, str, list[tuple[int, ...]]]]:
    specs: dict[Path, tuple[int, int, str, list[tuple[int, ...]]]] = {}
    actor_pad = (4, 4, 4, 0)
    for hero in HEROES:
        for sheet in ("walk", "idle"):
            specs[HERO_ROOT / hero / f"{sheet}.png"] = (
                576, 768, "graded", [(4, 4, 144, 192, *actor_pad)])
        specs[HERO_ROOT / hero / "portrait.png"] = (
            96, 96, "graded", [(1, 1, 96, 96, 2, 2, 2, 2)])
    for name in SPECIES:
        specs[SPIRIT_ROOT / f"{name}.png"] = (
            576, 864, "graded", [(4, SPIRIT_ROWS, 144, 144, 1, 1, 1, 0)])
    return specs


def _alpha_mode(image: Image.Image) -> str:
    alphas = set(image.getchannel("A").getdata())
    if alphas == {255}:
        return "opaque"
    if alphas <= {0, 255}:
        return "binary"
    return "graded"


def _frame_problems(image: Image.Image, grid: tuple[int, ...],
                    label: str) -> list[str]:
    columns, rows, cell_w, cell_h, pad_l, pad_r, pad_t, pad_b = grid
    problems: list[str] = []
    alpha = image.getchannel("A")
    pixels = alpha.load()
    for row in range(rows):
        for column in range(columns):
            x0, y0 = column * cell_w, row * cell_h
            ink = 0
            for y in range(y0, y0 + cell_h):
                for x in range(x0, x0 + cell_w):
                    if pixels[x, y] > 0:
                        ink += 1
                        break
                if ink:
                    break
            if not ink:
                problems.append(f"{label} frame ({column},{row}) is empty")
                continue
            for side, region in (
                ("left", (x0, y0, pad_l, cell_h)),
                ("right", (x0 + cell_w - pad_r, y0, pad_r, cell_h)),
                ("top", (x0, y0, cell_w, pad_t)),
                ("bottom", (x0, y0 + cell_h - pad_b, cell_w, pad_b)),
            ):
                rx, ry, rw, rh = region
                dirty = any(
                    pixels[x, y] > 0
                    for y in range(ry, ry + rh)
                    for x in range(rx, rx + rw)
                )
                if dirty:
                    problems.append(
                        f"{label} frame ({column},{row}) touches {side}")
    return problems


def check_committed(baked: dict[Path, Image.Image] | None = None) -> list[str]:
    """Validate committed runtime art; byte-compare when a bake is given."""
    problems: list[str] = []
    specs = output_specs()
    for path, (width, height, mode, grids) in specs.items():
        label = path.relative_to(GAME_ROOT).as_posix()
        if not path.is_file():
            problems.append(f"{label} is missing")
            continue
        try:
            committed = Image.open(path).convert("RGBA")
        except Exception as error:  # noqa: BLE001 - any decode failure is stale
            problems.append(f"{label} is unreadable ({error})")
            continue
        if committed.size != (width, height):
            problems.append(
                f"{label} is {committed.width}x{committed.height}, "
                f"want {width}x{height}")
            continue
        actual = _alpha_mode(committed)
        if actual != mode:
            problems.append(f"{label} alpha is {actual}, want {mode}")
        for grid in grids:
            problems.extend(_frame_problems(committed, grid, label))
        if baked is not None and path in baked:
            want = baked[path].convert("RGBA")
            if committed.size != want.size \
                    or committed.tobytes() != want.tobytes():
                problems.append(f"{label} differs from a fresh bake")
    problems.extend(_check_geometry())
    problems.extend(_check_hero_identity())
    problems.extend(_check_face_proportions())
    problems.extend(_check_cloak_continuity())
    problems.extend(_check_facing_distinctness())
    return problems


def _cell_bottom(path: Path, frame: tuple[int, int, int, int]) -> int | None:
    # Any rendered pixel counts (alpha > 0): soft snow and dust edges ground
    # the figure even when they fall below the ink threshold. PIL boxes are
    # exclusive; the last ink row is box[3] - 1.
    image = Image.open(path).convert("RGBA").crop(frame)
    box = image.getchannel("A").getbbox()
    return None if box is None else box[3] - 1


def _check_geometry() -> list[str]:
    """Feet planted where the resources say the soles are."""
    problems: list[str] = []
    # Hero idle breathes about planted soles; walk steps may lift a foot.
    for hero in HEROES:
        idle = HERO_ROOT / hero / "idle.png"
        walk = HERO_ROOT / hero / "walk.png"
        if not idle.is_file() or not walk.is_file():
            continue
        for direction in range(4):
            for frame in range(4):
                region = (direction * 144, frame * 192, 144, 192)
                box = (region[0], region[1],
                       region[0] + region[2], region[1] + region[3])
                bottom = _cell_bottom(idle, box)
                if bottom != 191:
                    problems.append(
                        f"heroes/{hero}/idle.png ({direction},{frame}) "
                        f"soles at {bottom}, want 191")
                bottom = _cell_bottom(walk, box)
                if bottom is None or not 181 <= bottom <= 191:
                    problems.append(
                        f"heroes/{hero}/walk.png ({direction},{frame}) "
                        f"soles at {bottom}, want 181..191")
    # Spirits hover: the movement drawings keep their soles near row 126, with
    # room for a leap or a flap; hurt and defeat drawings may leave the line.
    for name in SPECIES:
        path = SPIRIT_ROOT / f"{name}.png"
        if not path.is_file():
            continue
        for direction in range(4):
            for frame in range(4):
                box = (direction * 144, frame * 144,
                       direction * 144 + 144, frame * 144 + 144)
                bottom = _cell_bottom(path, box)
                if bottom is None or not 112 <= bottom <= 138:
                    problems.append(
                        f"spirits/{name}.png ({direction},{frame}) "
                        f"soles at {bottom}, want 112..138")
    return problems


def _check_hero_identity() -> list[str]:
    """One head per hero and facing, standing sides, breathing torsos.

    Idle row 0 carries the walk row-0 head byte-identical (both side
    columns mirror the same way, so right compares directly); idle frames
    keep the head
    rows and the below-hips rows identical while the torso band visibly
    breathes; side idle stands on overlapped profile feet in a narrow
    stance extent and mirrors left to right exactly. The old mismatched
    side profile (a
    turnaround head much wider than the donor), the old whole-body breath
    (head and soles shifting every frame), and the frozen contact stride
    (feet split fore and aft) fail here, not silently.
    """
    problems: list[str] = []
    for hero in HEROES:
        idle_path = HERO_ROOT / hero / "idle.png"
        walk_path = HERO_ROOT / hero / "walk.png"
        if not idle_path.is_file() or not walk_path.is_file():
            continue
        idle = Image.open(idle_path).convert("RGBA")
        walk = Image.open(walk_path).convert("RGBA")
        neck = HERO_IDLE_NECK[hero]
        hips = HERO_IDLE_HIPS[hero]
        for direction in range(4):
            rest = idle.crop((direction * 144, 0,
                              direction * 144 + 144, 192))
            reference = walk.crop((direction * 144, 0,
                                   direction * 144 + 144, 192))
            if _flat_bytes(rest.crop((0, 0, 144, neck))) \
                    != _flat_bytes(reference.crop((0, 0, 144, neck))):
                problems.append(
                    f"heroes/{hero}/idle.png column {direction} head "
                    f"differs from its walk frame")
            for frame in (1, 2, 3):
                cell = idle.crop((direction * 144, frame * 192,
                                  direction * 144 + 144, frame * 192 + 192))
                if _flat_bytes(cell.crop((0, 0, 144, neck))) \
                        != _flat_bytes(rest.crop((0, 0, 144, neck))):
                    problems.append(
                        f"heroes/{hero}/idle.png column {direction} "
                        f"frame {frame} moves the head")
                if _flat_bytes(cell.crop((0, hips, 144, 192))) \
                        != _flat_bytes(rest.crop((0, hips, 144, 192))):
                    problems.append(
                        f"heroes/{hero}/idle.png column {direction} "
                        f"frame {frame} moves the planted feet")
            peak = idle.crop((direction * 144, 2 * 192,
                              direction * 144 + 144, 2 * 192 + 192))
            if _flat_bytes(peak.crop((0, neck, 144, hips))) \
                    == _flat_bytes(rest.crop((0, neck, 144, hips))):
                problems.append(
                    f"heroes/{hero}/idle.png column {direction} "
                    f"torso never breathes")
        for direction, label in ((2, "left"), (3, "right")):
            rest = idle.crop((direction * 144, 0,
                              direction * 144 + 144, 192))
            feet = _sole_feet(rest)
            if not feet:
                problems.append(
                    f"heroes/{hero}/idle.png {label} stands on 0 feet")
                continue
            extent = feet[-1][1] - feet[0][0] + 1
            # Profile feet overlap in x with a small near/far offset, so one
            # merged sole run is the honest shape; a split run pair with a
            # wide gap is the old contact stride. Contact donors span 56-68px
            # while gathered stances span 26-38px, so the stance extent must
            # sit between: narrow enough to reject the stride, wide enough
            # that a single narrow boot cannot pass (keeper's sparkle fringe
            # is the documented exception, guarded by the in-bake two-piece
            # placement asserts and 4x inspection instead).
            if extent > 46:
                problems.append(
                    f"heroes/{hero}/idle.png {label} stance extent "
                    f"{extent}px, want <= 46")
            if extent < 20:
                problems.append(
                    f"heroes/{hero}/idle.png {label} stance extent "
                    f"{extent}px, want >= 20")
            if len(feet) == 2 and feet[1][0] - feet[0][1] > 12:
                problems.append(
                    f"heroes/{hero}/idle.png {label} stance gap "
                    f"{feet[1][0] - feet[0][1]}px, want <= 12")
        left = idle.crop((2 * 144, 0, 3 * 144, 192 * 4))
        right = idle.crop((3 * 144, 0, 4 * 144, 192 * 4))
        mirror = left.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if mirror.tobytes() != right.tobytes():
            problems.append(
                f"heroes/{hero}/idle.png right is not the left mirror")
    return problems


def _face_skin(hero: str, red: int, green: int, blue: int) -> bool:
    """Warm skin at one opaque pixel, plus the keeper beard mass."""
    if hero == "keeper":
        if red >= 150 and green >= 100 and red - green >= 15 \
                and green >= blue - 5:
            return True
        return red >= 120 and green >= 70 and blue >= 40 \
            and red - green >= 25 and green - blue >= 10
    return red >= 170 and green >= 130 and blue >= 110 \
        and red - blue >= 12 and red >= green - 5 and green >= blue - 12


def _face_height(cell: Image.Image, hero: str, facing: int) -> int:
    """Visible-face rows in the audited core window, first to last."""
    x0, y0, x1, y1 = HERO_FACE_CORE[hero][facing]
    pixels = cell.load()
    rows = []
    for y in range(y0, y1):
        ink = 0
        for x in range(x0, x1):
            red, green, blue, alpha = pixels[x, y]
            if alpha >= 64 and _face_skin(hero, red, green, blue):
                ink += 1
        if ink >= HERO_FACE_ROW_INK:
            rows.append(y)
    return rows[-1] - rows[0] + 1 if rows else 0


def _skull_width(cell: Image.Image, hero: str, facing: int) -> int:
    """Median opaque span over the calibrated skull rows."""
    x0, x1 = HERO_SKULL_X[hero][facing]
    row0, row1 = HERO_SKULL_ROWS[hero][facing]
    pixels = cell.load()
    spans = []
    for y in range(row0, row1 + 1):
        xs = [x for x in range(x0, x1) if pixels[x, y][3] >= 64]
        if xs:
            spans.append(max(xs) - min(xs) + 1)
    spans.sort()
    return spans[len(spans) // 2] if spans else 0


def _check_face_proportions() -> list[str]:
    """Side heads keep their frontal face and skull: no shrunken profile.

    Turning must read as the same character, so the side visible-face
    height and skull width keep most of the frontal measure in every
    state. Both read off calibrated face/skull landmarks (audited core
    windows and skull rows), never off atlas cells or the neck band. The
    old warden, knight and eclipse side heads (face 0.60-0.86 of front,
    skull 0.74-0.89) fail here even pasted identically into walk, idle
    and the attack torso; dancer, keeper and sage already match and pin
    their audited ratios instead.
    """
    problems: list[str] = []
    for hero in HEROES:
        for sheet in ("walk", "idle"):
            path = HERO_ROOT / hero / f"{sheet}.png"
            if not path.is_file():
                continue
            image = Image.open(path).convert("RGBA")
            problems.extend(_face_problems_for(hero, sheet, image))
    return problems


def _face_problems_for(
    hero: str, sheet: str, image: Image.Image,
) -> list[str]:
    """Cross-facing proportion problems in one sheet's row-0 heads."""
    problems: list[str] = []
    front = image.crop((0, 0, 144, 192))
    side = image.crop((2 * 144, 0, 3 * 144, 192))
    label = f"heroes/{hero}/{sheet}.png"
    if hero in HERO_FACE_CORE:
        down_h = _face_height(front, hero, 0)
        side_h = _face_height(side, hero, 2)
        if not down_h or not side_h:
            problems.append(
                f"{label} face core sees no face "
                f"(down {down_h}, side {side_h})")
        elif side_h / down_h < HERO_FACE_MIN[hero]:
            problems.append(
                f"{label} side face {side_h}px keeps "
                f"{side_h / down_h:.2f} of the {down_h}px front, "
                f"want >= {HERO_FACE_MIN[hero]:.2f}")
    down_w = _skull_width(front, hero, 0)
    side_w = _skull_width(side, hero, 2)
    if not down_w or not side_w:
        problems.append(
            f"{label} skull rows see no head "
            f"(down {down_w}, side {side_w})")
    elif side_w / down_w < HERO_SKULL_MIN[hero]:
        problems.append(
            f"{label} side skull {side_w}px keeps "
            f"{side_w / down_w:.2f} of the {down_w}px front, "
            f"want >= {HERO_SKULL_MIN[hero]:.2f}")
    return problems


def _check_cloak_continuity() -> list[str]:
    """Standing garments keep donor paint: no stance-cut tear.

    The side stance gathers the legs under hanging cloth; paint the
    HERO_STANCE_KEEP staircase keeps must read the donor bytes in the
    idle sheet, so the cloth connects across the cut instead of tearing
    where the shin layers rotated away. Knight's trailing cloak tore
    exactly this way (transparent notch right of the trim, displaced
    tip); the check pins the kept bands against the walk donor on every
    idle frame and mirror.
    """
    problems: list[str] = []
    hero = "knight"
    walk = Image.open(HERO_ROOT / hero / "walk.png").convert("RGBA")
    idle = Image.open(HERO_ROOT / hero / "idle.png").convert("RGBA")
    hips = HERO_IDLE_HIPS[hero]
    for facing in (2, 3):
        side = "right" if facing == 3 else "left"
        for frame in range(4):
            oy = frame * 192
            if not _cloak_bands_match(walk, idle, facing, oy, hips):
                problems.append(
                    f"heroes/{hero}/idle.png {side} frame {frame}: "
                    f"standing cloak differs from the donor")
    return problems


def _cloak_bands_match(walk: Image.Image, idle: Image.Image,
                       facing: int, oy: int, hips: int) -> bool:
    """Opaque kept cloth keeps donor paint and opacity (mirrored right).

    Pixels the donor paints nearly opaque cannot shift under the keep:
    antialiased edges may blend where layers meet, but cloth interiors
    read the donor RGB at donor opacity. Displaced paint (the old tear
    moved hundreds of these pixels far from the donor) fails, and so
    does a transparent interior even when its hidden RGB never changed;
    the kept cloak reads zero drift at full opacity. Cool paint below
    the shin/garment split is stale shin that articulates away, so only
    warm kept cloth is pinned there.
    """
    donor = walk.load()
    stood = idle.load()
    split = HERO_STANCE_KEEP_SPLIT["knight"]
    for lo, hi, edge in HERO_STANCE_KEEP["knight"]:
        for y in range(lo, hi + 1):
            if y < hips and oy > 0:
                continue
            if facing == 2:
                xs = range(edge, 131)
            else:
                xs = range(144 - 131, 144 - edge)
            for x in xs:
                want = donor[facing * 144 + x, y]
                if want[3] < 200:
                    continue
                if y >= split[0] and want[0] - want[2] < split[1]:
                    continue
                got = stood[facing * 144 + x, oy + y]
                if got[3] < 200:
                    return False
                drift = max(abs(want[channel] - got[channel])
                            for channel in (0, 1, 2))
                if drift > 40:
                    return False
    return True


def _check_facing_distinctness() -> list[str]:
    """No direction column may duplicate another: backs are drawn, not made."""
    problems: list[str] = []
    for hero in HEROES:
        for sheet in ("walk", "idle"):
            path = HERO_ROOT / hero / f"{sheet}.png"
            if not path.is_file():
                continue
            image = Image.open(path).convert("RGBA")
            columns = [
                image.crop((d * 144, 0, d * 144 + 144, 192)).tobytes()
                for d in range(4)
            ]
            for first in range(4):
                for second in range(first + 1, 4):
                    if columns[first] == columns[second]:
                        problems.append(
                            f"heroes/{hero}/{sheet}.png directions "
                            f"{first} and {second} are identical")
    for name in SPECIES:
        path = SPIRIT_ROOT / f"{name}.png"
        if not path.is_file():
            continue
        image = Image.open(path).convert("RGBA")
        columns = [
            image.crop((d * 144, 0, d * 144 + 144, 144)).tobytes()
            for d in range(4)
        ]
        for first in range(4):
            for second in range(first + 1, 4):
                if columns[first] == columns[second]:
                    problems.append(
                        f"spirits/{name}.png directions "
                        f"{first} and {second} are identical")
    return problems


def _png_bytes(image: Image.Image) -> bytes:
    from io import BytesIO
    buffer = BytesIO()
    image.convert("RGBA").save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def bake_to_disk() -> list[Path]:
    written: list[Path] = []
    for path, image in bake_all().items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(_png_bytes(image))
        written.append(path)
    return written


def report_lines() -> list[str]:
    lines = ["painted-world runtime art:"]
    total_files = 0
    total_png = 0
    total_rgba = 0
    for path in sorted(output_specs()):
        if not path.is_file():
            lines.append(f"  MISSING {path.relative_to(GAME_ROOT)}")
            continue
        image = Image.open(path)
        png_bytes = path.stat().st_size
        rgba_bytes = image.width * image.height * 4
        total_files += 1
        total_png += png_bytes
        total_rgba += rgba_bytes
        lines.append(
            f"  {path.relative_to(GAME_ROOT)} "
            f"{image.width}x{image.height} "
            f"png={png_bytes} rgba={rgba_bytes}")
    lines.append(
        f"total: {total_files} files, "
        f"png={total_png} bytes, rgba={total_rgba} bytes")
    return lines


def check_current(*, byte_verify: bool = True) -> list[str]:
    """Problems with the committed runtime art, empty when current.

    With byte_verify (the default) a fresh bake from the masters is compared
    pixel by pixel; without it the committed files are validated structurally
    only. Retired builders delegate their --check here with byte_verify off:
    the full byte comparison is one manual command, not six slow repeats.
    """
    baked: dict[Path, Image.Image] | None = None
    if byte_verify and SOURCE_ROOT.is_dir():
        baked = bake_all()
    return check_committed(baked)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--report", action="store_true")
    args = parser.parse_args()
    if args.report:
        print("\n".join(report_lines()))
        return 0
    if args.check:
        if not SOURCE_ROOT.is_dir():
            print("masters absent; structural check only")
        problems = check_current()
        if problems:
            for problem in problems:
                print(f"FAIL {problem}")
            return 1
        print(f"painted world packed: {len(output_specs())} outputs current"
              + (" (byte-verified)" if SOURCE_ROOT.is_dir() else ""))
        return 0
    written = bake_to_disk()
    print(f"baked {len(written)} painted-world sheets")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
