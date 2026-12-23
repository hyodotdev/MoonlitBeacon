# Asset manifest

**Only files actually copied into the project** are recorded here.
This is not a full asset-pack listing. It is a source record of files
inside `res://assets/`.

Each entry follows this format as-is.

```text
## <use>
Source:         <asset pack name>
Creator:        <author>
License:        <license>
Original path:  <path inside the original pack>
Project path:   <res:// path>
Used:           <what is actually used>
Modification:   <rename / dropped frames / crop, etc.>
```

---

## Icon (project · iOS app icon)

```text
Source:         original painting, generated for this project with an
                image model
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/pictures/icon-warden.webp
Project path:   res://assets/custom/ui/app_icon_master.png
Used:           Godot editor and window icon, iOS AppIcon generation source
Modification:   tools/pack_storybook_pictures.py cuts the Moonlit Warden
                from flat magenta and sets it before a night sky and a
                crescent it draws itself, 1024×1024
```

Face, gold crescent and beacon flame are meant to read large. Type, weapons,
and platform rounded corners are not in the source.

## Icon (docs favicon · logo)

The docs site shows the painted launcher art: `static/img/logo.png` is
`app_icon_main.png` bytes and `static/img/favicon.png` its exact 6x
nearest decimation to 32×32, both written deterministically by
`tools/build_app_icon_assets.py`. The archive copy `apps/game/icon.svg`
still comes from the 108×108 fixed-shape definition. None of these are
used for the app launcher or store icon.

## Icon (Android launcher icon)

```text
Source:         original painting, generated for this project with an
                image model
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/pictures/icon-warden.webp
                notes/workflow/muse/art/5-0-0/pictures/splash.webp
Project path:   res://assets/custom/ui/
Used:           app_icon_main.png (192, opaque legacy)
                app_icon_foreground.png (432, graded-alpha adaptive foreground)
                app_icon_background.png (432, opaque adaptive background)
                boot_splash.png (2048×1152, opaque splash)
Modification:   baked by tools/pack_storybook_pictures.py. The foreground is
                the figure alone: hood and face inside the 132px safe circle
                (farthest pixel 131.85px), the shoulders running down past
                the lower edge of every mask. The background is the crescent
                and the night sky; main is the 1024 master at 192.
                tools/build_app_icon_assets.py checks size, alpha and the
                safe circle and writes docs favicon.png · logo.png
```

:::warning Android still keeps separate foreground and background paths
An Android adaptive icon has the launcher apply a mask (circle, squircle,
and so on), and **only the center 66dp safe area is uncropped under any
OEM mask.** On the 432px production files that is diameter 264px, radius
132px. Center 72dp (radius 144px) is the actual mask viewport; the outer
18dp of the 108dp canvas is for parallax and masking.

If `launcher_icons/*` is empty in `export_presets.cfg`, Godot can use
`icon.svg` as the foreground as-is. Then the opaque background is merged
into the foreground layer and adaptive mask and parallax break. Both the
Android and Android Play presets name the custom foreground and background
above, and the generator's `--check` inspects both preset paths and the
safe circle together.
:::

---

## Fonts (UI body / titles)

```text
Source:         Nexon MapleStory Font
Creator:        Nexon Korea Co., Ltd.
License:        free use (commercial use allowed, embedding allowed, sale and modification forbidden)
Original path:  Maplestory Light.ttf, Maplestory Bold.ttf
Project path:   res://assets/third_party/fonts/MaplestoryLight.ttf
                res://assets/third_party/fonts/MaplestoryBold.ttf
Used:           Light = body, Bold = titles/buttons
Modification:   none. distribution as-is (spaces stripped from filenames only)
Download:       https://maplestory.nexon.com/Media/Font
```

The license **forbids modifying or editing**, so we do not touch the font
files themselves. We no longer use the old synthetic bold that thickened
Noto with `variation_embolden` — MapleStory ships Bold separately, so we
layer the real Bold.

The two `.tres` files **keep the old filenames** —
`res://assets/third_party/fonts/Galmuri11-Multilingual.tres` and
`res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres`.
The original Galmuri `.ttf` files are no longer used, so they were
removed from the repo. About 40 scenes reference these paths; renaming
would mean fixing every reference, and all you gain is a name. Only the
face they point at inside changed.

### Font file list

Every font resource the game actually loads.

The manifest checker only reads `Project path:` lines. Declaring the
whole fonts folder in one line means new files are not missed.

```text
Project path:   res://assets/third_party/fonts/
```

| File | What |
| --- | --- |
| `MaplestoryLight.ttf` | body face · (c) NEXON Korea |
| `MaplestoryBold.ttf` | title and button face · (c) NEXON Korea |
| `NotoSansCJKsc-Regular.otf` | Japanese, Chinese, and player-name fallback · SIL OFL 1.1 |
| `Galmuri11-Multilingual.tres` | body = MapleStory Light + CJK fallback (old name kept) |
| `Galmuri11-Bold-Multilingual.tres` | titles and buttons = MapleStory Bold + CJK fallback |
| `NotoSansCJKsc-SyntheticBold.tres` | CJK bold fallback (Noto synthetic bold) |
| `GoogleSans[GRAD,opsz,wght].ttf` | Google door title face, used at weight 500 · SIL OFL 1.1 |
| `OFL.txt` | license text accompanying the Google Sans face |

### Why we left the pixel font

Galmuri11 is an 11px-grid font, so it is **sharp only at multiples of
11.** UI used non-multiple sizes at 53 places, including 9, 10, 12, 13,
14, 15, 16, and those glyphs were all resampled and mushy. Matching every
size to a multiple would mean redoing layout per panel.

The 2026-08 graphics renewal moved characters and spirits to soft cell
shading, and the pixel font started to clash with the paintings too. An
outline font does not care about size, so the 53 places stay and get sharp.

Import settings:

| Item | Value | Why |
| --- | --- | --- |
| `antialiasing` | 1 (grayscale) | outline fonts are easier to read with the stairs removed |
| `subpixel_positioning` | 0 (disabled) | half-pixel placement jitters glyphs at low resolution (808×360) |

### CJK fallback

```text
Source:         Noto Sans CJK SC
Creator:        Google, Adobe and Noto CJK contributors
License:        SIL Open Font License 1.1
Original path:  Sans/OTF/SimplifiedChinese/NotoSansCJKsc-Regular.otf
Project path:   res://assets/third_party/fonts/NotoSansCJKsc-Regular.otf
Used:           Japanese, simplified, and traditional glyphs Galmuri lacks, plus ladder player names
Modification:   none. original SHA-256 2c76254f6fc379fddfce0a7e84fb5385bb135d3e399294f6eeb6680d0365b74b
```

We include one original OTF from the official `notofonts/noto-cjk` repo
as-is. A partial subset is small when you only display fixed translations,
but it cannot guarantee Korean, Chinese, and Japanese characters a player
types on the ladder, so we do not use one. Bold UI shows the same original
with synthetic bold from
`res://assets/third_party/fonts/NotoSansCJKsc-SyntheticBold.tres`
(Noto is OFL so synthetic bold is allowed — MapleStory uses the Bold
original).
`res://assets/third_party/fonts/MaplestoryBold.ttf` owns Korean and English
bold faces; this fallback only fills Japanese and Chinese bold glyphs.
The license text is kept as `apps/game/docs/licenses/NOTO-OFL-1.1.txt`.

MapleStory's system fallback is off, so Noto is always hit first. The
Noto original draws Korean, Chinese, and Japanese UI and player names
directly; OS fallback after Noto is allowed only for emoji or extra
characters a player can type. Fixed UI glyph checks do not count system
fallback; they only check `has_char()` on Galmuri and the Noto original.

The original's GSUB/GPOS `hani` script has `JAN`, `ZHS`, and `ZHT`
language systems. We also confirmed that shaping `骨直返令` with HarfBuzz
picks different regional glyph IDs for `ja`, `zh-cn`, and `zh-tw`. The
game passes the `TranslationServer` locale as each Control's language, so
even one SC original uses `locl` substitutions for Japanese and Taiwan
forms.

---

## Player (Ninja Green)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Actor/CharacterAnimated/NinjaGreen/Separate/
Project path:   res://assets/third_party/ninja_adventure/actors/player/
Used:           currently unused at runtime. kept to compare with pre-course versions
Modification:   filenames changed to lowercase snake_case. pixels untouched
```

The current six heroes all use the dedicated custom sheets below.
These five frames remain to compare frame specs with earlier lessons.
`Attack` / `Jump` / `Swim` / `Climb` / `Push` / `Item` / `Pickup` in the
same folder were not copied.

The frame spec is a **32x32 cell**. A 16x16 character sits in the middle
of the cell.
The whole pack is unified at 32x32 so it matches sheets whose attack
effects leave the cell.

| File | Image size | hframes x vframes | Frames per facing |
| --- | --- | --- | --- |
| `idle.png` | 128x128 | 4 x 4 | 4 |
| `walk.png` | 128x128 | 4 x 4 | 4 |
| `roll.png` | 128x96 | 4 x 3 | 3 |
| `hit.png` | 128x64 | 4 x 2 | 2 |
| `dead.png` | 32x64 | 1 x 2 | 2 (no facing) |

**Columns are facing, rows are animation frames.** In
`Sprite2D.frame_coords` that is `frame_coords.x` = facing,
`frame_coords.y` = frame number.

| Column (x) | Facing |
| --- | --- |
| 0 | Down |
| 1 | Up |
| 2 | Left |
| 3 | Right |

---

## Tileset (night-forest arena)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Backgrounds/Tilesets/
Project path:   res://assets/third_party/ninja_adventure/tilesets/
Used:           tileset_nature.png, tileset_field.png, tileset_floor.png, tileset_camp.png
Modification:   filenames changed to lowercase snake_case
```

Tile size is 16x16.

| File | Image size | 16px grid | Tile count | Use |
| --- | --- | --- | --- | --- |
| `tileset_nature.png` | 384x336 | 24 x 21 | 504 | trees, brush, rocks |
| `tileset_field.png` | 80x240 | 5 x 15 | 75 | grass, flowers, floor decoration |
| `tileset_floor.png` | 352x417 | 22 x 26 | 572 | dirt/grass floor |
| `tileset_camp.png` | 368x144 | 23 x 9 | 207 | camp props. beacon hearth |

Only `tileset_floor.png` is 417px tall, not a multiple of 16. The last
1px row is leftover margin, so a TileSet uses 26 rows only.

A tile boundary is not a sprite boundary. Large objects span several
tiles with no empty cell between, so without looking you crop the
neighboring tree. `region_rect` values actually used on the title screen
are below. (units: px, relative to `tileset_nature.png`)

| Name | region_rect | Notes |
| --- | --- | --- |
| Round tree | `0,0,32,32` / `256,0,32,32` / `288,0,32,32` | 32x32 broadleaf |
| Conifer | `32,0,32,32` | 32x32. night-forest mainstay |
| Dead tree | `64,0,32,32` | 32x32. cursed-forest mood |
| Root tree | `96,0,32,32` | 32x32 |
| Large conifer | `0,32,48,48` | 48x48 |
| Large broadleaf | `64,32,48,48` / `256,32,48,48` / `320,32,48,48` | 48x48 |
| Tall dead tree | `0,80,32,48` / `32,80,32,48` | 32x48 |
| Small tree | `96,128,32,32` | 32x32 |
| Stump | `0,128,32,32` | 32x32 |
| Rock | `208,128,32,32` (brown) / `256,128,32,32` (gray) | 32x32 |
| Brush, grass, fern | `0..176,160,16,16` | row 10 is brush and grass |
| Pebbles | `240,144,16,16` / `288,144,16,16` | 16x16 |

The beacon hearth in `tileset_camp.png` is `192,80,32,30`.
Grab 32x32 and 1px of the neighboring tile comes in at the bottom.

---

## The storybook world (six places · beacon · moon gate · title view)

```text
Source:         original painted sheets, generated for this project with an
                image model from written descriptions (5.0.0)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/world/storybook/
Used:           <place>.png, <place>_ground.png, <place>_road.png and
                <place>_water.png for forest, field, camp, frost, marsh, ruins;
                beacon.png, gate.png, title.png
Modification:   tools/pack_storybook_world.py cuts each picture out of its flat
                magenta sheet, removes the spill, scales it to 3 texels per
                world pixel, packs one atlas per place, makes the grounds
                repeat, and writes resources/rooms/kits/<place>.tres
                (--check compares the committed files with a fresh bake)
```

The sheets it reads are kept as `notes/workflow/muse/art/5-0-0/world/*.webp`.

| File | Size | What it holds |
| --- | --- | --- |
| `<place>.png` | varies | every standing and lying piece of the place on one atlas, so a whole map draws in a few batches |
| `<place>_ground.png` · `_road.png` · `_water.png` | 512×512 | repeating paint; the ground shader lays the road and the water into the ground along the plan of the map |
| `beacon.png` | 4 frames | the hearth cold, catching, burning and burning high, on the same stones |
| `gate.png` | 2 frames | the moon gate asleep and open |
| `treasures.png` | 4×2 of 160px | what is worth leaving the road for: a moon chest shut, open, empty and with teeth; a moon altar cold, ready and burning; a potion cart. Baked by `tools/pack_storybook_items.py` |
| `moon_rabbit.png` | 4×2 of 160px | the moon rabbit: four frames of a hop, sitting, startled, caught, waving. Same baker |
| `title.png` | 1780×900 | the view behind the title: the hilltop, the paved spot the hearth stands on, and the places of the journey beyond it |

`resources/rooms/kits/<place>.tres` says for each piece where it is in the
atlas, which point of it stands on the floor, how many times its painted size it
stands in the world (`grow`), how far it blocks, and what it
is for (landmark, tree, block, bush, plant, lamp, sign, flat). Collision comes
from that table, never from the pixels. The same seed gives the same map.

---

## Place memories (what stands beside a beacon)

```text
Source:         original painted sheet, generated for this project with an
                image model
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/items/keepsakes.webp
Project path:   res://assets/custom/world/places/
Used:           motifs.png (768×128, six 128px cells: forest, field, camp,
                frost, marsh, ruins)
Modification:   cut from flat magenta by tools/pack_storybook_items.py
```

The six keepsakes stand beside their beacon clearings: trail ribbons, wind
chimes, the camp kettle, a signal bell, a paper boat, a signal lens. The game
tints them blue while they sleep and shows them as painted once the beacon
burns. The cottage on the result screen (`ui/menu/cottage.png`) answers Nari's
opening message the same way: lit on an official win, dim on an early return,
hidden on defeat.

---

## UI theme (Theme Wood)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Ui/Theme/Theme Wood/
Project path:   res://assets/third_party/ninja_adventure/ui/
Used:           panel_wood.png, nine_path_panel.png
                currently unused at runtime, kept only to compare theme specs
Modification:   copied flat, no folder hierarchy. ThemePreview.gif excluded
```

`ThemePreview.gif` is a preview document image and Godot cannot import it
as a texture.
The 12 unfinished themes under `Ui/Theme/Wip/` are not copied either.

The current screen does not reference Theme Wood. The table below is a
spec record for when the course-compatibility files are reused, not a
claim that they are used now.

These are margin values for stretching as 9-slice. They were taken at
the point where border decoration ends and pixels become fully uniform.
Smaller than this and the border mush when stretched; larger is still
safe.

| File | Size | left | top | right | bottom |
| --- | --- | --- | --- | --- | --- |
| `nine_path_bg.png`, `nine_path_bg_2.png` | 16x16 | 2 | 2 | 2 | 2 |
| `nine_path_panel*.png` | 16x16 | 6 | 6 | 6 | 6 |
| `nine_path_panel_interior.png` | 16x16 | 3 | 3 | 2 | 2 |
| `nine_path_focus.png` | 8x8 | 3 | 3 | 3 | 3 |
| `button_normal/hover/disabled.png` | 16x8 | 2 | 2 | 2 | 2 |
| `button_pressed.png` | 16x8 | 2 | 3 | 2 | 1 |
| `inventory_cell.png` | 16x16 | 3 | 3 | 1 | 1 |
| `slider_progress*.png` | 16x16 | 3 | 3 | 4 | 3 |
| `tab*.png` | 16x12 | 4 | 4 | 6 | 0 |

`nine_path_panel` family has a thick decorative border, so margin needs
to go to 6.
On a 16px original the stretchable center is only 4px, so use this panel
at 12x12 or larger.

`button_pressed` and `tab` families are asymmetric top to bottom. A
pressed button is a picture sunk 1px; tabs are open at the bottom so
bottom is 0. Lump them into symmetric values and the shape goes wrong.

---

## Music (title screen)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Audio/Musics/13 - Mystical.ogg
Project path:   res://assets/third_party/ninja_adventure/audio/music/title_theme.ogg
Used:           title-screen BGM
Modification:   renamed to title_theme.ogg. audio not re-encoded
```

Length 60.000s, 1.19MB, 44.1kHz stereo.

Grounds for comparing candidates:

| Track | Length | Spectral centroid | 4kHz+ | last 3s / body | Size | Call |
| --- | --- | --- | --- | --- | --- | --- |
| **13 - Mystical** | 60.0s | 531Hz | 0.1% | 1.05 | 1.16MB | **chosen** |
| 22 - Dream | 96.0s | 389Hz | 0.6% | 0.68 | 2.23MB | 96s is long for a title |
| 30 - Ruins | 48.0s | 356Hz | 0.3% | **0.37** | 1.11MB | fade-out at the end, cannot loop |
| 37 - Dark Forest | 153.6s | 176Hz | 0.2% | 0.77 | 4.31MB | 4.3MB, too much for a title |

Three reasons we picked `13 - Mystical`.

1. Length is exactly 60.000s. That means it was written to the bar, so
   the loop does not drift.
   `30 - Ruins` drops to 37% of the body in the last 3 seconds, a fade-out
   you cannot loop (last 8s −35.6dB, body −25.7dB).
2. Highs are only 0.1%. No cymbals or hi-hat, so it sounds low and warm.
   Spectral centroid itself is lower on `37 - Dark Forest`, but that
   track is 4.3MB, too much for a title.
3. The first 12 seconds sit quiet at −22.1dB then rise to the body
   (−15.4dB). You can use that as-is for entering the title, and the
   loop coming back also sounds like taking a breath.

Import default is `loop=false`, so we changed `.import` to `loop=true`.

---

## Music (arena)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Audio/Musics/27 - Chill.ogg
Project path:   res://assets/third_party/ninja_adventure/audio/music/arena_theme.ogg
Used:           formerly arena BGM; combat now runs the original arena_kinetic.wav loop.
                kept because course lessons reference this track
Modification:   renamed to arena_theme.ogg. audio not re-encoded
```

Length 48.000s, 1.11MB. **Measured again the same way as the title
track** to make the table below.

| Track | Length | Spectral centroid | 4kHz+ | last 3s / body | Size | Call |
| --- | --- | --- | --- | --- | --- | --- |
| **27 - Chill** | 48.0s | 579Hz | 0.4% | 0.72 | 1.11MB | **chosen** |
| 11 - Clearing | 69.1s | 570Hz | 0.0% | **0.36** | 1.32MB | fade-out at the end |
| 29 - Lament | 48.0s | 473Hz | 0.2% | **0.57** | 1.12MB | fade-out hint |
| 26 - Lost Village | 36.0s | 367Hz | 0.3% | 1.43 | 0.84MB | 36s makes the repeat obvious |
| 2 - The Cave | 44.0s | 356Hz | 1.1% | 0.82 | 0.85MB | see below |
| 16 - Melancholia | 40.0s | 682Hz | 1.7% | 0.79 | 0.93MB | most highs |
| 37 - Dark Forest | 153.6s | 176Hz | 0.2% | 0.77 | 4.31MB | 4.3MB, too much |
| 13 - Mystical | 60.0s | 531Hz | 0.1% | 1.05 | 1.16MB | already used on the title |

Filter order:

1. **Throw out broken loops first.** If the last 3 seconds drop below 70%
   of the body, splicing makes the sound die then pop back every time.
   `11 - Clearing` (0.36) and `29 - Lament` (0.57) leave here.
2. **Length and size.** 36s makes the repeat obvious; 153.6s 4.3MB is too
   much. `26 - Lost Village` and `37 - Dark Forest` leave.
3. Of the remaining three, pick **the one with the smallest swings.**
   Arena music has to sit under play, so a big wave is in the way.
   1-second-window RMS:

| Track | Coefficient of variation | loudest / quietest |
| --- | --- | --- |
| **27 - Chill** | **0.281** | **10.6dB** |
| 16 - Melancholia | 0.298 | 18.4dB |
| 2 - The Cave | 0.323 | 13.3dB |

:::note Picking by name is wrong
By name alone `11 - Clearing` looks like the answer. The stage we are
making is a forest clearing.
Measure it and **the last 3 seconds drop to 36% of the body, a fade-out.**
Loop it and the sound dies then pops back every time.
:::

:::warning Do not pick on spectral centroid alone
`2 - The Cave` is 356Hz, lower than `27 - Chill` (579Hz). Lower does
sink into the background, but that track also has **the most highs at
1.1% and large swings.**
Decide on one column and you miss that.
:::

Same as the title track, `.import` was changed to `loop=true`.
Default is `loop=false`.

:::info How we measured
Both tables use the same method. Decode to 44.1kHz mono, walk the whole
track with a 4096-sample Hann window at 50% overlap, compute each
window's power-spectrum centroid, and energy-weighted average.
Near-silent windows (under 1/10000 of max power) have a meaningless
centroid, so they were dropped.

**We once measured the two tables with different methods and wrote
"same criterion."** The same track `37 - Dark Forest` came out with
different values in the two tables and we were caught. We measured again.
:::

---

## Enemy (spirit)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Actor/Monster/Spirit/SpriteSheet.png
Project path:   res://assets/third_party/ninja_adventure/actor/spirit.png
Used:           currently unused at runtime. kept to compare pre-course versions and frame specs
Modification:   filename lowercased. pixels untouched
```

64×64, **columns = facing, rows = frames** (16px cells 4×4). Same layout
as the ninja sheet.

Early lessons picked `Spirit` over `Spirit2`. `Spirit2` is an orange flame
shape, so **it collides with the beacon.** In the night forest, orange is
the beacon's color.
`Spirit` is pale blue, so it matches the night tint and separates from
the beacon.
Current combat uses the seven original spirits below.

---

## Enemy (three spirit kinds + guardian)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Actor/Monster/Spirit2/SpriteSheet.png, Actor/Monster/BlueBat/SpriteSheet.png,
                Actor/Boss/GiantSpirit/Idle.png, Audio/Musics/17 - Fight.ogg
Project path:   res://assets/third_party/ninja_adventure/actor/, res://assets/third_party/ninja_adventure/audio/music/guardian_theme.ogg
Used:           guardian_theme.ogg was boss music; combat now runs the original
                guardian_assault.wav loop. kept because course lessons reference this track.
                spirit_ember.png, spirit_bat.png, guardian.png are currently unused at runtime
Modification:   filenames lowercased. audio not re-encoded
```

| File | Size | Cell | Layout |
| --- | --- | --- | --- |
| `spirit_ember.png` | 64×64 | 16 | columns=facing 4, rows=frames 4 |
| `spirit_bat.png` | 64×64 | 16 | columns=facing 4, rows=frames 4 |
| `guardian.png` | 250×50 | **50** | **columns=frames 5, no facing** |

Only the old guardian sheet had a different layout. No facing, so the
picture is the same from every side.
To absorb that spec difference, `SpiritKind` got separate `cell` ·
`facings` · `frames`, and the current original guardians use the same
data structure.

`guardian_theme.ogg` is `17 - Fight`. Opposite of the arena track
(`27 - Chill`): big swings and fast — the ear has to know first that
this is the last stretch.
`loop=true` in `.import`.

---

## SFX (beacon ignite)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Audio/Sounds/Elemental/Fire2.wav
Project path:   res://assets/third_party/ninja_adventure/audio/sfx/beacon_ignite.ogg
Used:           the instant a beacon lights
Modification:   wav -> ogg (q4). 216KB -> 20KB
```

Of `Fire` (0.89s) · `Fire2` (1.25s) · `Fire3` (0.65s) we picked `Fire2`.
A beacon takes 0.45s to light (`Beacon.IGNITE_SECONDS`), so the sound
has to last longer than that and continue while the fire settles.
`Fire3` is too short and ends before it lights.

**The original is a 216KB wav.** No reason to put that in the APK, so we
changed it to ogg — 20KB.
Unlike music it is a short one-shot, so lowering quality does not show.

---

## Icons (relics · menus · hearts)

```text
Source:         original painted sheets, generated for this project with an
                image model from written descriptions (5.0.0)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/ui/icons/
Project path:   res://assets/custom/ui/menu/
Project path:   res://assets/custom/ui/heart.png
Project path:   res://assets/custom/ui/compass.png
Used:           one icon per relic, the icons of the menus and the heads-up
                display, and the hearts
Modification:   tools/pack_storybook_items.py cuts the pictures out of flat
                magenta sheets, takes the spill away and fits each into its
                cell (--check compares the committed files with a fresh bake);
                compass.png (480×96, the pointer at the screen's edge and its
                four signs) is drawn by tools/build_world_assets.py
```

The sheets it reads are kept as `notes/workflow/muse/art/5-0-0/items/*.webp`.

| File | Size | Use |
| --- | --- | --- |
| `icons/<relic>.png` | 144×144 ×25 | one emblem per relic, named by relic id |
| `menu/<name>.png` | 96×96 ×18 | title menu, panel headers, and the lit and cold beacon of the heads-up display |
| `heart.png` | 192×64 | full, empty and sparkling, one 64px cell each |

---

## UI (storybook frames and buttons)

```text
Source:         original vector drawings
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/ui/world/
Used:           nine-patch faces of every panel, card, chip, bar and button, and
                a few ornaments
Modification:   tools/build_storybook_ui.py draws all of them (--check compares
                the committed files with a fresh drawing)
```

Carved wood round night-blue cloth, and plump buttons on a darker lip: ember
(the thing to do), steel (everything else) and coral (something you lose). The
outline is the warm dark brown of the characters. Every source keeps **4 texels
per logical unit** (a 36-unit frame is 144px of vector art) and every control
samples it with an explicit Linear filter; the locked global Nearest never
touches this kit.

Godot 4.7 `StyleBoxTexture` passes its margins through as destination fixed
edges, so a 48px margin corner would draw 48 logical pixels wide. The kit is
therefore painted by four tiny classes (`WorldPanel`, `WorldFrame`,
`WorldButton`, `WorldLabel`) whose `_draw` maps source texels to logical units
through `WorldChrome.slices`: 48 → 12, 32 → 8, 56 → 14, 16 → 4. Native text,
icons, focus, signals and hitboxes stay native.

| File | Size | Use |
| --- | --- | --- |
| `frame_panel.svg` | 144×144 | window frame. 48px source → 12 units a corner |
| `frame_chip.svg` · `frame_chip_lit.svg` | 80×80 ×2 | small plates and list rows; lit marks what is owned or found |
| `frame_card.svg` · `card_focus.svg` | 176×176 ×2 | relic card and the ring of the chosen one |
| `btn_<ember·steel·mint·coral>_<state>.svg` | 80×80 ×20 | normal, hover, pressed, disabled, focus |
| `bar_back.svg` · `bar_fill.svg` | 48×48 ×2 | progress slot and a pale fill the game tints |
| `stick_base.svg` · `stick_knob.svg` | 192×192, 84×84 | the ring and the moon that appear under the thumb |
| `bead_moon.svg` | 48×48 | bead of dividers and title flanks |
| `seal_win.svg` · `seal_lose.svg` | 256×256 ×2 | stamps of the journey record |
| `dash_base.svg` · `dash_fill.svg` | 208 · 104 | ring and bolt of the dash button |
| `dais.svg` | 384×96 | the patch of grass a hero stands on |

`test_run_choice_panel` proves the 48 → 12 and 32 → 8 mapping and that labels,
focus and hitboxes are unaffected.

---

## Shots and things to pick up

```text
Source:         original painted sheets, generated for this project with an
                image model from written descriptions (5.0.0)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/items/projectiles/
Project path:   res://assets/custom/items/pickups/
Project path:   res://assets/custom/items/fx/
Used:           the shots of both sides, moon embers, missile cores, the light
                of a swung blade and the burst where a shot lands
Modification:   tools/pack_storybook_items.py, as above. moon_slash.png and
                shot_burst.png are drawn by the script
```

| File | Size | What it holds |
| --- | --- | --- |
| `projectiles/moon_arrow.png` | 576×96 | one 96px cell a hero, in the order of `Hero.AttackProfile` |
| `projectiles/hostile_moon_bolt.png` | 320×64 | the round enemy bullet in five colours, in the order of `BulletField.Tint` |
| `pickups/power_gem.png` | 384×96 | the missile core, a star turning through four pictures |
| `pickups/moon_embers.png` | 96×80 | a blue flame and a golden one |
| `fx/moon_slash.png` | 384×96 | a white lens of light, four steps |
| `fx/shot_burst.png` | 96×96 | a soft white star; the game gives it the hero's colour |
| `fx/moon_light.png` | 1536×256 | an orb, a ring, a curl, a burst, a streak and a glow, baked by `build_world_assets.py` |
| `projectiles/moon_seeds.png` | 384×64 | the head of each hero's seeking moonlight, same script |

```text
Source:         past original derivative
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/derived/objectives/moon_gate.png
Used:           currently unused at runtime, kept for course compatibility
Modification:   34×52 arch and vertical light pillar
```

---

## FX (moonlight slash)

```text
Source:         derived (generated)
License:        n/a (we made it)
Project path:   res://assets/derived/fx/moon_slash.png
Used:           crescent mark that appears when swinging the moonlight blade
Modification:   128x32 (four 32x32 cells). tools/build_slash.py bakes it
```

**Make only one frame facing right (+x) and rotate it in the game.** Draw
all four facings and you have four places to fix.

The fan angle must be **the same value** as `ATTACK_ARC` in `player.gd`.
If visible range and actual hit range differ you get "I clearly hit it
and it did not die."
So we do not draw by hand. Code bakes it — change the angle and the
picture follows.

---

## Heroes, their weapons and Lumi

```text
Source:         original painted pose sheets, generated for this project with an
                image model from written descriptions (5.0.0)
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/heroes/
Project path:   res://assets/custom/actors/heroes/
Project path:   res://assets/custom/actors/lumi/
Project path:   res://assets/custom/items/weapons/
Used:           one weapon for each of the six heroes, and Lumi; portrait.png and
                Lumi's bust.png come from the face sheets below; walk.png,
                idle.png, poses.png and figure.png are pictures of the 3D models
                (see "3D stage")
Modification:   tools/pack_storybook_heroes.py cuts the weapons and Lumi out of
                flat magenta sheets and takes the spill away (--check compares
                the committed files with a fresh bake); tools/stage/bake_heroes.gd
                photographs the models, weapon in hand, on the same soles line
                and at one scale
```

| Hero | Design | Weapon |
| --- | --- | --- |
| Moonlit Warden | midnight-blue hooded cloak with a crescent, silver hair with one long cowlick, a plaster on the nose | curved moon sword |
| Shadow Dancer | pale-blue robe, silver hair in two buns with red pompoms, sleepy eyes, a cat's mouth with a tooth missing | a pair of short blades |
| Beacon Keeper | orange coat, enormous red beard, two front teeth, brass goggles pushed up on the forehead, a propeller on the head | brass lantern pistol |
| Silver Moon Knight | brown hair under a dented saucepan, silver armour, blue cape, a plaster on the cheek | stout ring cannon |
| Eclipse Mage | red hood with stars wobbling on springs, a star on the eyepatch | scythe |
| Constellation Sage | teal robe, dark ponytail, soot on the cheek, half asleep with a bubble at the nose | slim star rifle |

| File | Size | Layout | Playback |
| --- | --- | --- | --- |
| `walk.png` | 768×768 | 192px cells, columns down·up·left·right, four steps down | with the distance walked |
| `idle.png` | 768×768 | the same columns: four moments of standing | 4fps |
| `poses.png` | 960×192 | dashing left, dashing right, proud, hurt, worn out | one picture each |
| `portrait.png` | 160×160 | head and shoulders, for cards | still |
| `figure.png` | 288×288 | the whole hero, for the preview stage and the journey record | still |

## The faces of the story

Everybody who speaks has eight faces, and every line of the story names the one it is said with
(`scripts/gameplay/story_moods.gd`): calm, laughing, shocked, crying, angry, nervous, smug, thinking.

```text
Source:         original expression sheets, generated for this project with an image
                model from written descriptions and our own character pictures (5.0.0);
                the paper boat too; the letter is drawn by script
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/faces/
Original path:  notes/workflow/muse/art/5-0-0/story/paperboat.webp
Project path:   res://assets/custom/ui/faces/
Project path:   res://assets/custom/ui/busts/
Used:           19 sheets of eight faces, 1200×600, 300px cells: the six heroes, Lumi,
                Lumi as the moon, Nari and the Nari who may not be Nari, Geumeum,
                Grandma Sol, Duri, Oki, the child, the ferryman, the rice cake seller,
                the postman, and one sheet the six talking guardians share;
                letter.png and paperboat.png, 300×300
Modification:   tools/pack_faces.py takes the grey paper away, sets all eight faces of a
                person to one size on one shoulder line and keeps tears, steam and
                stars with their head; it also makes portrait.png and Lumi's bust.png.
                tools/pack_story_faces.py makes the letter and the paper boat
                (--check compares both with a fresh bake)
```

A standing hero is 144 texels tall in the sheets, weapon in hand, and about 32 world
pixels in the game (`Hero.visual_scale`). The title, the lodge and the small cards show
the sheets; in the night the 3D model stands in their place and `WeaponRig` keeps the
aim, the cuts and the flashes. `tests/test_hero_sheets.gd` checks the cells.

Shrine cards and the five hero cards of the store open the full-body preview even
before purchase, and looking changes nothing.

---

## 3D stage (heroes · spirits · guardians · places)

```text
Source:         models made with Meshy from the project's own paintings, 5.0.0;
                the trees, bushes and grass are grown by our own script
Creator:        Moonlit Beacon
License:        see "3D models" in third-party.md (credited to Meshy);
                plants follow the project license
Original path:  not in the repository (the downloaded FBX files are kept apart)
Project path:   res://assets/custom/models/
Used:           6 heroes with their clips, 7 spirits, 6 guardians,
                20 buildings and pieces, 8 plants
Modification:   tools/stage/props.py and heroes.py (Blender) reduce the triangles,
                stand every model on the ground and hang each weapon on the bone
                of the right hand; split_glb.py lays the pictures beside the models;
                plants.py and leaf_sheet.py make the plants
```

The fight itself stays flat: the 3D figures follow the painted sprites, so the rules,
hitboxes and effects of the game do not depend on a model.

---

## Enemies · bosses (Moonlit spirit bestiary)

```text
Source:         normal enemies: original masters made with Google Gemini image
                generation (Nano Banana), 4.1.0; guardians: original
                pose sheets made the same way, 5.0.0. Packed
                deterministically
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/4-1-0/spirits/,
                notes/workflow/muse/art/5-0-0/guardians/
Project path:   res://assets/custom/actors/spirits/, res://assets/custom/actors/guardians/
Used:           4-facing movement, hurt and defeat for 7 normal enemies
                eight poses for each of the 12 guardians
Modification:   tools/pack_spirits.py packs the drawn views of each spirit
                into one sheet (--check compares the committed files with a
                fresh bake). SpiritKind.visual_scale renders them with a
                smooth filter.
                tools/pack_storybook_guardians.py cuts the eight poses of each
                guardian out of a flat magenta sheet, takes the spill and the
                generator's mark away, turns every guardian to face left,
                keeps one scale for all eight and stands them on one floor
```

| Normal enemy | Design | Behavior cue |
| --- | --- | --- |
| Wisp | pale lantern sprite, a small flame above and below | default chase |
| Drifter | little ghost in a tattered frost hood | high-inertia float |
| Ember | round coal with a flame for hair | fast chase |
| Caster | violet hood and a white crescent mask | keep-distance fire |
| Weaver | teal moth with ringed wings | orbit around the player |
| Stalker | grey wolf pup with red eyes | straight charge |
| Swarm | small blue bat | weak and fast cluster |

Normal-enemy sheets are all `576×864` with `144×144` cells in four columns
down·up·left·right. Four rows are movement, the fifth is the pose of taking a blow and
the sixth the pose of being thrown. They are not recolors: each creature has its
own silhouette, and asset regression checks that all 7 alpha silhouettes and all 7
full-image hashes differ. Down and up are views of their own; left and right mirror
each other. The four movement frames belong to the creature: the moth and the bat
flap, the puppy runs, the ember hops, the ghosts drift.

| Guardian | File | Design |
| --- | --- | --- |
| Forest stag | `forest.png` | round stag with a mossy mane and lanterns on blossoming antlers |
| Thornheart | `forest_thorn.png` | the grown stag: dark coat, thorn crown, red roses |
| Fieldwing | `field.png` | fluffy pale-blue moth that wraps itself in its moon wings |
| Storm Fieldwing | `field_storm.png` | the grown moth: midnight blue with lightning drawn on its wings |
| Camp tortoise | `camp.png` | old tortoise carrying a lit lantern tower; its shell opens into a furnace |
| Fortress Warden | `camp_siege.png` | the grown tortoise: battlements, a flag, a white beard |
| Snow owl | `frost.png` | round snowy owl in an orange scarf |
| Rimecrown | `frost_rime.png` | the grown owl: crown and feathers of ice |
| Marsh toad | `marsh.png` | wide green toad with mushrooms on its back |
| Glowcap King | `marsh_glow.png` | the grown toad under a glowing mushroom cap |
| Ruins sentinel | `ruins.png` | blocky stone sentinel with moon runes |
| Halo Sentinel | `ruins_halo.png` | the grown sentinel: silver pauldrons and a ring of moons |

Every guardian sheet is `1536×768`: eight poses in `384×384` cells, four across and
two down, in the order calm, breathing, winding up, ready, striking, following
through, worn out, asleep (`Spirit.Pose`). The pictures face left and the game
mirrors them toward the player. Weight between the poses, such as the squash of a
landing or the lean of a charge, is added by the game and always keeps the feet on
the floor.

---

## Player (ninja compatibility sheet)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Actor/Character/NinjaBlue/SeparateAnim/Walk.png, Idle.png
Project path:   res://assets/third_party/ninja_adventure/actor/
Used:           ninja_walk.png, ninja_idle.png
                currently unused at runtime. kept for course compatibility and frame-spec comparison
Modification:   filenames lowercased. pixels untouched
```

| File | Size | Layout | Use |
| --- | --- | --- | --- |
| `ninja_walk.png` | 64x64 | **columns = facing, rows = frames** (16px cells 4x4) | walk 4 facings × 4 frames |
| `ninja_idle.png` | 64x16 | columns = facing (16px cells 4x1) | idle 4 facings × 1 frame |

Column order is `down` · `up` · `left` · `right`. Confirmed by enlarging
the sprite sheet — column 0 shows the face, column 1 the back of the
head, columns 2 and 3 left and right profiles.

:::note Idle is only one frame
`Idle.png` has one frame per facing. Leave it and you get a fully frozen
picture.
`AnimationPlayer` lifts the sprite 1px and drops it so it looks like
breathing (1.8s period). Solved without making more frames.
:::

```text
Source:         derived (generated)
License:        n/a (we made it)
Project path:   res://assets/derived/player/shadow.png
Used:           shadow at the player's feet
Modification:   24x10 soft ellipse. numpy drew alpha only
```

The shadow has `light_mask = 0`. **Light hitting a shadow brightens it**,
so beside a beacon the shadow thins. A shadow is not something that
receives light. It is something that blocks light.

---

## FX (flame and sparks)

```text
Source:         original (baked by a tool)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/world/beacon/
Used:           flame.png, spark.png
Modification:   tools/build_world_assets.py computes the star and takes the colour
                out of the ember of the pickups (--check bakes it again)
```

| File | Design | Size | Use |
| --- | --- | --- | --- |
| `flame.png` | the ember flame in white | 48×80 | the four beacon colours in the shop, tinted by the game |
| `spark.png` | a star opening and closing | 280×32, seven 40×32 frames | embers of the beacon, motes in the air, dust of a beaten spirit |

`CanvasItemMaterial` `particles_animation` plays the seven frames of the
star once over the life of a particle.

Existing Ninja Adventure FX files are kept for course compatibility and
license records but are not referenced at runtime now.

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Project path:   res://assets/third_party/ninja_adventure/fx/
Used:           currently unused at runtime, kept for course compatibility and frame comparison
```

---

## Custom textures (drifting mist)

```text
Source:         original (baked by a tool)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/world/atmosphere/night_mist.png
Used:           night_mist.png
Modification:   tools/build_world_assets.py blurs twelve clouds into one veil
```

`night_mist.png` is 1024×420, soft clouds in one colour that repeat sideways
without a seam. It drifts over 48 seconds, in large masses that do not cover
actors or projectiles.

Existing CC0 derivatives also stay in the repo to reproduce the course-
era screen, but are not referenced at runtime.

```text
Source:         past derivative of Ninja Adventure Asset Pack tiles
Creator:        Pixel-Boy and AAA (original), Moonlit Beacon (layout)
License:        CC0
Project path:   res://assets/derived/title/
Used:           currently unused at runtime, kept for course compatibility
```

---

## UI SFX

```text
Source:         Kenney UI Audio
Creator:        Kenney
License:        CC0
Original path:  Audio/click1.ogg, Audio/rollover2.ogg
Project path:   res://assets/third_party/kenney/ui_audio/
Used:           ui_confirm.ogg = button confirm, ui_focus.ogg = focus move
Modification:   rename only. audio as-is
```

We picked two of 51. Length and pitch were spread so the two sounds do
not overlap.

| File | Original | Length | Fundamental | Role |
| --- | --- | --- | --- | --- |
| `ui_confirm.ogg` | click1.ogg | 0.091s | 88Hz | low and thick, so it reads as "decide" |
| `ui_focus.ogg` | rollover2.ogg | 0.054s | 1396Hz | short and high, so fast scrolling does not mush |

`rollover1.ogg` is 0.224s, long enough that fast menu scrolling overlaps
the sound. So we excluded it.

---

## Original combat music loops

```text
Source:         original (deterministic synthesis)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/audio/music/
Used:           arena_kinetic/ember/watch.wav = three night-motif arena loops;
                guardian_assault/hunt/storm.wav = three faster guardian loops
Modification:   n/a. apps/game/tools/build_combat_audio.py bakes them
```

Same rule as the dialogue blip below: bake, do not fetch. All six share
one A-minor lantern motif over driving drums and bass, so the guardian
escalation sounds like the same night turning dangerous. The arena draws one
of three tracks per region and each guardian entrance draws one of three
faster tracks; defeating the guardian returns to a fresh arena draw, and a
shuffled no-repeat bag tours each pool without restarting a track mid-fight.
Musically exact whole bars with short raised-cosine edge fades, so each loop
starts and ends at exact zero and the boundary cannot click.

| File | Length | Peak | Role |
| --- | --- | --- | --- |
| `arena_kinetic.wav` | 14.55s | 0.620 | kinetic arena ground, 132 BPM × 8, motif lead |
| `arena_ember.wav` | 15.24s | 0.620 | shuffling triplets, 126 BPM × 8, motif in thirds |
| `arena_watch.wav` | 13.91s | 0.620 | half-time watch, 138 BPM × 8, eighth-note arps |
| `guardian_assault.wav` | 17.14s | 0.620 | same motif doubling as the loop heats, 140 BPM × 10 |
| `guardian_hunt.wav` | 12.63s | 0.620 | four-on-the-floor pursuit, 152 BPM × 8, motif stabs |
| `guardian_storm.wav` | 15.00s | 0.620 | double-kick storm, 160 BPM × 10, racing 8ths |

## Dialogue-window letter sound

```text
Source:         original (deterministic synthesis)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/audio/sfx/
Used:           dialogue_blip.wav = the sound of letters printing in a visual-novel dialogue window;
                weapon_sword/twin/rifle/shotgun/cannon/scythe.wav = the six heroes' attack voices;
                impact_hit.wav = crisp contact knock; kill_pop.wav = kill tick;
                level_up.wav = growth surge; core_pickup.wav = core chime;
                overcharge_win.wav = overcharge triumph;
                hero_hurt/dash/heal.wav, moonstep.wav = what happens to the hero;
                guardian_breath/slam/down.wav = a guardian about to strike, landing, asleep;
                chest_open.wav, rabbit_squeak.wav = beside the road; gate_open.wav = the moon gate
Modification:   n/a. apps/game/tools/build_dialogue_sfx.py bakes the blip,
                apps/game/tools/build_combat_audio.py bakes the combat cues
```

We do not download it. We bake it. Pictures are all made with
`build_*_assets.py`; this sound follows the same rule, so the license-
notice set does not grow. 40ms · 1,808 bytes.

| Value | Why |
| --- | --- |
| 40ms | letter speed is 42 per second. longer than this overlaps the next sound and mushes |
| 1180Hz + 2nd harmonic | a pure tone is a grating "beep." add a harmonic and it is closer to a wooden xylophone |
| 2ms attack | a sudden start clicks |

`dialogue_scene.gd` plays once every three letters and wobbles pitch
±14% each play. The same sound on every character sounds like a machine
talking.

---

## Title (moon gate entry background)

```text
Source:         original painting, generated for this project with an
                image model
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/pictures/gate.webp
Project path:   res://assets/gate/moon_gate_title.png
Used:           full-screen background of the moon gate entry surface
                (GateEntry); the gate sits right, control space stays quiet
                left
Modification:   scaled to 1672×941 by tools/pack_storybook_pictures.py;
                runtime framing crops with TextureRect cover at 808x360,
                wide-phone and tablet viewports
```

The entry scene draws it with a per-item linear filter while the project keeps
its global nearest filter. Light, mist and dust above it are small procedural
layers.

---

## UI (moon gate entry frames · forecourt lineup — drawn from code)

```text
Source:         original (vector geometry drawn at runtime, no image files)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://scripts/ui/gate_frame_style.gd
                res://scripts/ui/gate_beacon_mark.gd
                res://scripts/ui/gate_hero_forecourt.gd
Used:           every button face, dialog card, ID field, progress bar and
                Hall row on the moon gate entry/account/Hall/conflict/exit/
                loading surfaces; the crescent-and-beacon title mark; the
                six-hero forecourt lineup behind the interaction layer
Modification:   none — these scripts are the editable source. No PNG, SVG or
                .tres was added for this look. The lineup reuses the shipped
                hero sheets already recorded under the Player rows; no new hero,
                weapon or bitmap art was introduced.
```

Author note: the entry screen is the smooth-shaded surface — painting, hero
sheets and MapleStory type all render linear — so its frames are drawn as
smooth vector chamfers at runtime instead of chunky nine-patch pixels. That
keeps one look per surface: the pixel UI kit stays the in-game voice, these
frames stay the gate voice. `gate_frame_style.gd` also pins the entry
minimum-size rule (content margins only): any extra floor clamps the 420px
Hall card wider and off-center, and the layout suite guards that width.

Round 082 hardened both pieces. The lineup grounds on measured opaque
bounds (alpha >= 32): every down/left idle cell carries 110px of paint
tall (cell y 82..191, feet at the cell bottom), 57-82px wide depending on
hero and facing. Those numbers live as constants in
`gate_hero_forecourt.gd` and the state suite re-measures them from the
source sheets, so an art refresh fails loudly instead of drifting the
footing. The gate-mouth keep-clear rect is read off the committed master
(painting pixels 1140,220-1450,500) and mapped through aspect-cover
framing per viewport. The accent language is fixed: gold for the one
gate-entry action, mint for provider/guest passage, coral for destructive
choices, steel blue for navigation.

---

## UI (official Google sign-in tiles)

```text
Source:         Google Identity branding kit (gradient Super G tiles)
Creator:        Google LLC
License:        Google brand use as permitted by the sign-in branding
                guidelines; the mark itself is unmodified
Original path:  signin-assets.zip from
                https://developers.google.com/identity/branding-guidelines
                (kit updated 2026-07-07)
Project path:   res://assets/third_party/signin/
Used:           the Google door's mark on the moon gate entry chooser;
                the Android tile on Android/desktop, the iOS tile on iOS
Modification:   none to the bytes. SHA-256 android
                2bc2ae8e4c67de66d74bf1deed12cd8f22981270266a487576b671b0b4df361c
                ios
                085692d68716db0e621635128407cb0f0a8db058b1dbfebe3f57a2c9d625d145
                (donor record notes/workflow/muse/donors/official-signin-110/
                donor-sha256.json). Runtime draws an AtlasTexture crop of
                the measured 79x80 glyph alone (android x40-118 y40-119,
                iOS x48-126 y48-127); every colorful pixel is kept and no
                stroke, corner, or baked padding pixel reaches the button.
```

Author note: both tiles hold the same 79x80 gradient G with platform
padding baked in (40px Android, 48px iOS) on a white rounded tile with
the 1px #747775 stroke. An earlier ring-only crop kept the tiles'
rounded-corner stroke pixels and is not used: the button draws its own
spec face (white fill, inside 1px stroke) with the glyph alone at an
explicit 20px logical height and exact spec edge/gap padding, so no
tile edge can double-draw or leave corner dirt. Import keeps the pixels
lossless with mipmaps on, minified with a mipmapped linear filter. The
reference's older four-solid-color G was measured and not shipped.

---

## UI (official Apple sign-in artwork)

```text
Source:         Apple Design Resources, Logo Sign in with Apple
Creator:        Apple Inc.
License:        Apple Design Resources license EA1677, approved by the
                user before extraction; artwork unmodified
Original path:  Logo-Sign-in-with-Apple.dmg from
                https://developer.apple.com/design/resources/
Project path:   res://assets/third_party/signin/apple-left-white-medium.svg
Used:           the Apple door's mark on the moon gate entry chooser,
                drawn whole at button height on the black brand face
Modification:   none to the bytes. SHA-256
                f43d1ed5be59bcffdf4c20b5e29f8de041858678f549515377d0ba4f5ebd115e
                (donor record notes/workflow/muse/donors/official-signin-110/
                donor-sha256.json). Import rasterizes the 31x44 file at
                4x with mipmaps for the 3x device scale; the file's own
                padding is preserved and the glyph is never cropped out.
```

Author note: the shipped file is the padded medium white-on-black
artwork (31x44, glyph about 15x19), so its apparent size balances the
Google G at the shared 44px door height. The license RTF stays with
the donor record and is not shipped at runtime. The square logo-only
variant was kept as reference only and not shipped.

---

## Fonts (Google Sans for the Google door)

```text
Source:         Google Sans official font repo (ofl/googlesans)
Creator:        Google LLC
License:        SIL Open Font License 1.1
Original path:  GoogleSans[GRAD,opsz,wght].ttf + OFL.txt from
                https://github.com/google/fonts/tree/main/ofl/googlesans
Project path:   res://assets/third_party/fonts/GoogleSans[GRAD,opsz,wght].ttf
                res://assets/third_party/fonts/OFL.txt
Used:           Google door titles through a FontVariation at weight 500
                with the bundled Noto Sans CJK fallback for localized
                glyphs; no other surface uses this face
Modification:   none to the bytes. SHA-256 font
                d0a87d835a944b8b40d0e82a5651bb59ab97b936a2aeed5946eb57e7b2a3a90a
                license
                2b75ef20f13d83a7514aee452c4782c20cdc9ff2dee17600f44d37a06d4fb958
                (donor record notes/workflow/muse/donors/official-signin-110/
                donor-sha256.json)
```

Author note: the variable face keeps its original bracketed filename so
the shipped bytes map to the donor record with no renaming step.

---

## Gate lodge room plates (first-login refuge)

```text
Source:         original painting, generated for this project with an
                image model
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/workflow/muse/art/5-0-0/pictures/room-wide.webp
                notes/workflow/muse/art/5-0-0/pictures/room-tall.webp
Project path:   res://assets/custom/world/lodge/room_wide.png, res://assets/custom/world/lodge/room_tablet.png
Used:           gate lodge environment plate; the wide plate (1881×836)
                serves 808x360 and wider landscape, the tablet plate
                (1448×1086) serves taller 4:3 landscape such as 808x606
Modification:   scaled by tools/pack_storybook_pictures.py
```

Lumi, who keeps the lodge, is listed with the heroes above.
