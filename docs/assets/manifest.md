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
Source:         painted by ChatGPT image generation on 2026-12-29 to our brief,
                with the game's own screenshots as the reference for the look
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/release/store-assets/source/icon-painted.webp
Project path:   res://assets/custom/ui/app_icon_master.png
Used:           Godot editor and window icon, iOS AppIcon generation source
Modification:   tools/cut_app_icon.py brings it down to 1024×1024
                (source/icon-square.png); tools/pack_storybook_pictures.py
                copies it
```

A crescent moon lying on its back with the beacon's fire burning in it, before
the torn-paper sky of the title. Nobody is in it. Type and platform rounded
corners are not in the source.

## Icon (Godot editor)

`apps/game/icon.svg` comes from the 108×108 fixed-shape definition in
`tools/build_app_icon_assets.py`. It is not used for the app launcher or a
store icon.

## Icon (Android launcher icon)

```text
Source:         the same painting, and the same sky painted empty
Creator:        Moonlit Beacon
License:        follows the project license
Original path:  notes/release/store-assets/source/icon-{painted,sky}.webp,
                cut into icon-{square,back,front,mono}.png by tools/cut_app_icon.py
                notes/workflow/muse/art/5-0-0/pictures/splash.webp
Project path:   res://assets/custom/ui/
Used:           app_icon_main.png (192, opaque legacy)
                app_icon_foreground.png (432, graded-alpha adaptive foreground)
                app_icon_background.png (432, opaque adaptive background)
                app_icon_monochrome.png (432, one white shape for themed icons)
                boot_splash.png (2048×1152, opaque splash)
Modification:   baked by tools/pack_storybook_pictures.py. The foreground is
                the moon and the fire alone, all of it inside the 132px safe
                circle (farthest pixel 130.92px), with the dark line round
                it drawn whole again. The background is the empty sky;
                main is the 1024 master at 192. The splash
                is a painting (notes/workflow/muse/art/5-0-0/pictures).
                tools/build_app_icon_assets.py checks size, alpha and the
                safe circle
```

> [!WARNING]
> **Android still keeps separate foreground and background paths**
>
> An Android adaptive icon has the launcher apply a mask (circle, squircle,
> and so on), and **only the center 66dp safe area is uncropped under any
> OEM mask.** On the 432px production files that is diameter 264px, radius
> 132px. Center 72dp (radius 144px) is the actual mask viewport; the outer
> 18dp of the 108dp canvas is for parallax and masking.
>
> If `launcher_icons/*` is empty in `export_presets.cfg`, Godot can use
> `icon.svg` as the foreground as-is. Then the opaque background is merged
> into the foreground layer and adaptive mask and parallax break. Both the
> Android and Android Play presets name the custom foreground and background
> above, and the generator's `--check` inspects both preset paths and the
> safe circle together.

---

## Fonts (UI body / titles)

```text
Source:         Hakgyoansim Chilpanjiugae (학교안심 칠판지우개), Bold
Creator:        KERIS (Korea Education and Research Information Service), drawn by Heumm Design
License:        SIL Open Font License 1.1
Original path:  Hakgyoansim Chilpanjiugae TTF B.ttf
Project path:   res://assets/third_party/fonts/MoonlitBeaconHand.ttf
Used:           every word on the screen, Korean and English
Modification:   tools/build_hand_font.py makes the em smaller, so the letters are 16%
                larger at the same size, and gives the changed file a name of its own
Download:       https://copyright.keris.or.kr/wft/fntDwnldView?fntGrpId=GFT202408200000000000009
```

The whole game is written in one hand, because everything around the letters is paper. No
outline of a letter was redrawn. The licence asks that a changed font does not go by the name of
the original, so the file is called `MoonlitBeaconHand` and still carries the copyright and the
makers inside.

The two `.tres` files **keep the old filenames** —
`res://assets/third_party/fonts/Galmuri11-Multilingual.tres` and
`res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres`.
About 40 scenes reference these paths; renaming would mean fixing every
reference, and all you gain is a name. Only the face they point at inside
changed: Galmuri, then MapleStory, then this hand.

### Font file list

Every font resource the game actually loads.

The manifest checker only reads `Project path:` lines. Declaring the
whole fonts folder in one line means new files are not missed.

```text
Project path:   res://assets/third_party/fonts/
```

| File | What |
| --- | --- |
| `MoonlitBeaconHand.ttf` | the hand: Hakgyoansim Chilpanjiugae Bold, set larger · KERIS · SIL OFL 1.1 |
| `NotoSansCJKsc-Regular.otf` | Japanese, Chinese, and player-name fallback, without the rare extension characters · SIL OFL 1.1 |
| `Galmuri11-Multilingual.tres` | body = the hand + CJK fallback (old name kept) |
| `Galmuri11-Bold-Multilingual.tres` | titles and buttons = the hand + CJK bold fallback |
| `NotoSansCJKsc-SyntheticBold.tres` | CJK bold fallback (Noto synthetic bold) |
| `GoogleSans-Medium.ttf` | Google door title face, Latin letters at weight 500 · SIL OFL 1.1 |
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
Used:           Japanese, simplified, and traditional glyphs the hand lacks, plus ladder player names
Modification:   rare extension characters and hinting removed by apps/game/tools/cut_fonts.py
                original SHA-256 2c76254f6fc379fddfce0a7e84fb5385bb135d3e399294f6eeb6680d0365b74b
                shipped SHA-256  f773a87bfe515188bed079ede15bf7fb9ecc0f5d4614fafcd32e296b1cc369e6
```

The original OTF from the official `notofonts/noto-cjk` repo is 16.4 MB
and hardly packs smaller. Since 5.3.1 the game carries 10.8 MB of it:
every Korean syllable, kana and all 20,976 characters of the common
Chinese block, with their Japanese and Taiwanese forms. A cut down to
the words of the game would be far smaller, but players type names on
the ladder, so we do not use one. What is gone are CJK Extension A
(6,582 characters) and the ideographs above U+20000; the phone's own
font draws one of those if it turns up in a name. Bold UI shows the same file
with synthetic bold from
`res://assets/third_party/fonts/NotoSansCJKsc-SyntheticBold.tres`
(Noto is OFL, so synthetic bold is allowed).
`res://assets/third_party/fonts/MoonlitBeaconHand.ttf` owns Korean and
English; this fallback only fills Japanese and Chinese glyphs.
The license text is kept as `apps/game/docs/licenses/NOTO-OFL-1.1.txt`.

The hand's system fallback is off, so Noto is always hit first. Noto
draws Korean, Chinese, and Japanese UI and player names
directly; OS fallback after Noto is allowed only for emoji or extra
characters a player can type. Fixed UI glyph checks do not count system
fallback; they only check `has_char()` on the hand and the bundled Noto.

The original's GSUB/GPOS `hani` script has `JAN`, `ZHS`, and `ZHT`
language systems. We also confirmed that shaping `骨直返令` with HarfBuzz
picks different regional glyph IDs for `ja`, `zh-cn`, and `zh-tw`. The
game passes the `TranslationServer` locale as each Control's language, so
even one SC original uses `locl` substitutions for Japanese and Taiwan
forms.

---

## Tileset (first 2D version)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Backgrounds/Tilesets/
Project path:   res://assets/third_party/ninja_adventure/tilesets/
Used:           tileset_nature.png, tileset_camp.png — the first 2D version and its
                example project; the game itself does not show them
Modification:   filenames changed to lowercase snake_case
```

Tile size is 16x16.

| File | Image size | 16px grid | Tile count | Use |
| --- | --- | --- | --- | --- |
| `tileset_nature.png` | 384x336 | 24 x 21 | 504 | trees, brush, rocks |
| `tileset_camp.png` | 368x144 | 23 x 9 | 207 | camp props. beacon hearth |

A tile boundary is not a sprite boundary. Large objects span several
tiles with no empty cell between, so without looking you crop the
neighboring tree. The `region_rect` values it used are below. (units: px, relative to `tileset_nature.png`)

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

## The storybook world (six places)

```text
Source:         original painted sheets, generated for this project with an
                image model from written descriptions (5.0.0)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/world/storybook/
Used:           <place>.png, <place>_ground.png, <place>_road.png and
                <place>_water.png for forest, field, camp, frost, marsh, ruins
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

## Music (title screen)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Audio/Musics/13 - Mystical.ogg
Project path:   res://assets/third_party/ninja_adventure/audio/music/title_theme.ogg
Used:           the title music of the first 2D version. The game plays its own title
                theme now (see "The music of the night")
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
Used:           formerly arena BGM; the game plays its own music now.
                kept from the first 2D version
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

> [!NOTE]
> **Picking by name is wrong**
>
> By name alone `11 - Clearing` looks like the answer. The stage we are
> making is a forest clearing.
> Measure it and **the last 3 seconds drop to 36% of the body, a fade-out.**
> Loop it and the sound dies then pops back every time.

> [!WARNING]
> **Do not pick on spectral centroid alone**
>
> `2 - The Cave` is 356Hz, lower than `27 - Chill` (579Hz). Lower does
> sink into the background, but that track also has **the most highs at
> 1.1% and large swings.**
> Decide on one column and you miss that.

Same as the title track, `.import` was changed to `loop=true`.
Default is `loop=false`.

> [!NOTE]
> **How we measured**
>
> Both tables use the same method. Decode to 44.1kHz mono, walk the whole
> track with a 4096-sample Hann window at 50% overlap, compute each
> window's power-spectrum centroid, and energy-weighted average.
> Near-silent windows (under 1/10000 of max power) have a meaningless
> centroid, so they were dropped.
>
> **We once measured the two tables with different methods and wrote
> "same criterion."** The same track `37 - Dark Forest` came out with
> different values in the two tables and we were caught. We measured again.

---

## Enemy (spirit)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Actor/Monster/Spirit/SpriteSheet.png
Project path:   res://assets/third_party/ninja_adventure/actor/spirit.png
Used:           currently unused at runtime. kept to compare earlier versions and frame specs
Modification:   filename lowercased. pixels untouched
```

64×64, **columns = facing, rows = frames** (16px cells 4×4). Same layout
as the ninja sheet.

The first version picked `Spirit` over `Spirit2`. `Spirit2` is an orange flame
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
Used:           guardian_theme.ogg was boss music; the game plays its own
                now. kept from the first 2D version.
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
Used:           nowhere in the game now; it has its own sound
                (see "The sounds of the night"). kept from the first 2D version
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
                compass.png (480×96: a gate, a crown and a star for the small
                map; the drop and the flame before them are no longer shown)
                is drawn by tools/build_world_assets.py
```

The sheets it reads are kept as `notes/workflow/muse/art/5-0-0/items/*.webp`.

| File | Size | Use |
| --- | --- | --- |
| `icons/<relic>.png` | 144×144 ×25 | one emblem per relic, named by relic id |
| `menu/<name>.png` | 96×96 ×14 | panel headers, and the lit and cold beacon of the heads-up display |
| `heart.png` | 192×64 | full, empty and sparkling, one 64px cell each |

---

## UI (cut paper)

```text
Source:         original drawings made by a program
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/ui/paper/
Used:           the grain of every sheet, the seals of the result, the mat under a
                hero, the stick under the thumb, the charms of the title menu and
                the rabbits on the moon
Modification:   tools/build_paper_grain.py and tools/build_paper_pieces.py draw all of
                them (--check compares the committed files with a fresh drawing)
```

Everything a screen is made of is mulberry paper, dyed in the colours painted under the eaves of a
pavilion and cut by hand. The sheets are not pictures: `scripts/ui/paper.gd` cuts each one from its
size and a seed, so no two buttons share a corner and the same button is always crooked the same
way. `scripts/ui/cutout.gd` cuts the small things: the lanterns, the fire pot, the rocket, the
rabbit on the moon. `WorldPanel`, `WorldFrame`, `WorldButton` and `WorldLabel` lay the sheets under
native controls; text, focus, signals and hitboxes stay native.

| File | Size | Use |
| --- | --- | --- |
| `grain.png` | 512×512 | fibres and clouds of the paper, repeated and multiplied by the dye |
| `seal_win.svg`, `seal_lose.svg` | 256×256 | the seal pressed on the result |
| `dais.svg` | 384×96 | the straw mat a hero stands on |
| `charm_<name>.svg` ×5 | 128×128 | the charms (norigae) that hang from the corner of the title and open the shrine, the shop, the settings, the records and the ladder |
| `moon_rabbits.svg` | 1024×400 | two rabbits pounding rice cake, a faint shadow on the moon of the title |
| `stick_base.svg`, `stick_knob.svg` | 192×192, 84×84 | the ring and the moon that appear under the thumb |

`test_run_choice_panel` proves that a sheet stays as it was cut, that it fills its control without
leaving it, and that labels, focus and hitboxes are unaffected.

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
| `pickups/moon_embers.png` | 96×80 | a blue flame and a golden one; since 5.3.0 only the source `build_world_assets.py` cuts the beacon's flame from, embers are drawn as paper |
| `fx/moon_slash.png` | 384×96 | a white lens of light, four steps |
| `fx/shot_burst.png` | 96×96 | a soft white star; the game gives it the hero's colour |
| `fx/moon_light.png` | 1536×256 | an orb, a ring, a curl, a burst, a streak and a glow, baked by `build_world_assets.py` |
| `projectiles/moon_seeds.png` | 384×64 | the head of each hero's seeking moonlight, same script |

```text
Source:         past original derivative
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/derived/objectives/moon_gate.png
Used:           the first 2D version, not the current game
Modification:   34×52 arch and vertical light pillar
```

---

## Heroes and Lumi

Every figure is a 3D model (see "3D stage"); there are no walking sheets and no painted
weapons any more. What stays painted is the face that speaks.

```text
Source:         cut from the face sheets below
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/ui/portraits/
Used:           <hero>.png and lumi.png, 160×160, head and shoulders for small cards
Modification:   tools/pack_faces.py writes them with the sheets
```

| Hero | Design | Weapon |
| --- | --- | --- |
| Moonlit Warden | midnight-blue hooded cloak with a crescent, silver hair with one long cowlick | curved moon sword |
| Shadow Dancer | pale-blue robe, silver hair in two buns with red pompoms, sleepy eyes | a pair of short blades |
| Beacon Keeper | orange coat, enormous red beard, brass goggles, a propeller on the head | brass lantern pistol |
| Silver Moon Knight | brown hair under a dented saucepan, silver armour, blue cape | stout ring cannon |
| Eclipse Mage | red hood with stars wobbling on springs, a star on the eyepatch | scythe |
| Constellation Sage | teal robe, dark ponytail, half asleep | slim star rifle |

---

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
                stars with their head; it also makes the small portraits.
                tools/pack_story_faces.py makes the letter and the paper boat
                (--check compares both with a fresh bake)
```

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
Used:           6 heroes with their clips, Lumi, 7 spirits, 6 guardians,
                20 buildings and pieces, 8 plants
Modification:   tools/stage/props.py and heroes.py (Blender) reduce the triangles,
                stand every model on the ground and hang each weapon on the bone
                of the right hand; split_glb.py lays the pictures beside the models;
                joints.py gives the toad and the rabbit bones and a jump of their own;
                plants.py and leaf_sheet.py make the plants
```

The fight itself stays flat: the 3D figures stand where the rules put a body, so hitboxes
and effects do not depend on a model. The same figures run on the title, stand in the lodge,
turn on the shrine and pose on the result; nothing is a picture of them.

---

## Enemies · bosses (Moonlit spirit bestiary)

The models are listed under "3D stage". The table says who is who.

| Normal enemy | Design | Behavior cue |
| --- | --- | --- |
| Wisp | pale lantern sprite, a small flame above and below | default chase |
| Drifter | little ghost in a tattered frost hood | high-inertia float |
| Ember | round coal with a flame for hair | fast chase |
| Caster | violet hood and a white crescent mask | keep-distance fire |
| Weaver | teal moth with ringed wings | orbit around the player |
| Stalker | grey wolf pup with red eyes | straight charge |
| Swarm | small blue bat | weak and fast cluster |

They are not recolors: each creature has its own model and its own way to move. The moth and
the bat flap, the pup runs, the ember hops, the ghosts drift.

| Guardian | Its grown form | Design |
| --- | --- | --- |
| Forest stag | Thornheart | stag with lanterns on its antlers |
| Fieldwing | Storm Fieldwing | fluffy moth that wraps itself in its moon wings |
| Camp tortoise | Fortress Warden | old tortoise carrying a lit lantern tower |
| Snow owl | Rimecrown | round snowy owl |
| Marsh toad | Glowcap King | wide green toad with mushrooms on its back; it jumps with its own legs |
| Ruins sentinel | Halo Sentinel | blocky stone sentinel with moon runes |

A grown form is the same animal a little larger and in other colours. Weight, such as the squash
of a landing or the lean of a charge, is added by the game and always keeps the feet on the floor.

---

## Player (ninja compatibility sheet)

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Original path:  Actor/Character/NinjaBlue/SeparateAnim/Walk.png, Idle.png
Project path:   res://assets/third_party/ninja_adventure/actor/
Used:           ninja_walk.png, ninja_idle.png
                currently unused at runtime. kept for frame-spec comparison
Modification:   filenames lowercased. pixels untouched
```

| File | Size | Layout | Use |
| --- | --- | --- | --- |
| `ninja_walk.png` | 64x64 | **columns = facing, rows = frames** (16px cells 4x4) | walk 4 facings × 4 frames |
| `ninja_idle.png` | 64x16 | columns = facing (16px cells 4x1) | idle 4 facings × 1 frame |

Column order is `down` · `up` · `left` · `right`. Confirmed by enlarging
the sprite sheet — column 0 shows the face, column 1 the back of the
head, columns 2 and 3 left and right profiles.

> [!NOTE]
> **Idle is only one frame**
>
> `Idle.png` has one frame per facing. Leave it and you get a fully frozen
> picture.
> `AnimationPlayer` lifts the sprite 1px and drops it so it looks like
> breathing (1.8s period). Solved without making more frames.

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

```text
Source:         Ninja Adventure Asset Pack
Creator:        Pixel-Boy and AAA
License:        CC0
Project path:   res://assets/third_party/ninja_adventure/fx/raylight.png
Used:           the first 2D version, not the current game
```

---

## UI SFX

```text
Source:         Kenney UI Audio
Creator:        Kenney
License:        CC0
Original path:  Audio/click1.ogg, Audio/rollover2.ogg
Project path:   res://assets/third_party/kenney/ui_audio/
Used:           the first 2D version: ui_confirm.ogg = button confirm, ui_focus.ogg = focus
                move. The game has its own (see "The sounds of the night")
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

## The music of the night

```text
Source:         original (deterministic synthesis, no samples)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/audio/music/
Used:           title_theme.wav on the title; one tune for each of the six places;
                arena_road.wav between two rounds of a place; three for the guardians
Modification:   n/a. apps/game/tools/build_combat_audio.py bakes them with the
                instruments of apps/game/tools/folk_band.py (--check compares the
                committed files with a fresh bake)
```

A village band plays through the night: silk zithers (gayageum, geomungo), a bamboo flute, a
two-string fiddle, reed pipes and the farmers' drums and gongs. The pieces keep real folk metres,
so a place can be told from the next one with closed eyes. Strings are plucked by a
Karplus-Strong loop, the winds and gongs are computed as well, so nobody else's recording is in
the game.

| File | Length | Metre | Plays |
| --- | --- | --- | --- |
| `title_theme.wav` | 34.29s | jajinmori at a stroll | the title; the tune of the game |
| `arena_forest.wav` | 27.69s | gutgeori | the forest: a flute that knows something |
| `arena_field.wav` | 30.97s | jajinmori | the fields: the farmers' band |
| `arena_camp.wav` | 26.67s | a swaggering four | the camp |
| `arena_frost.wav` | 27.69s | semachi | the pass: bells on a sledge |
| `arena_marsh.wav` | 28.08s | eotmori | the marsh: frogs keep time |
| `arena_ruins.wav` | 28.57s | a slow breath over fast drums | the ruins |
| `arena_road.wav` | 30.00s | jajinmori | the title tune in a hurry, after two rounds of a place |
| `guardian_assault.wav` | 28.42s | hwimori | a guardian: the shawm calls everybody out |
| `guardian_hunt.wav` | 28.32s | eotmori at a run | a guardian that limps right behind you |
| `guardian_storm.wav` | 27.69s | the whole band | a guardian in the rain |

A tune goes round twice, then the next one begins at the end of a round, never in the middle of a
phrase. A guardian draws from a bag of three that does not repeat. Every loop is laid on a
circle: what rings past the last bar is already in the first, so there is no seam.

---

## The sounds of the night

```text
Source:         original (deterministic synthesis, no samples)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://assets/custom/audio/sfx/
Used:           34 short sounds, played with the same instruments as the music
Modification:   n/a. apps/game/tools/build_combat_audio.py bakes them,
                apps/game/tools/build_dialogue_sfx.py bakes dialogue_blip.wav
```

| File | Heard when |
| --- | --- |
| `weapon_sword/twin/rifle/shotgun/cannon/scythe.wav` | one of the six heroes strikes |
| `impact_hit.wav`, `kill_pop.wav` | a blow lands; a spirit is sent home, a step higher each time |
| `graze.wav`, `bullet_cut.wav` | a bullet passes close; the Dancer cuts one |
| `lob_whistle.wav` | something is thrown in a bow and is on its way down |
| `finisher_ready.wav`, `finisher.wav` | the gauge is full; all blades fly |
| `level_up.wav`, `core_pickup.wav`, `overcharge_win.wav` | growth, a core, the overcharge |
| `hero_hurt.wav`, `hero_dash.wav`, `hero_heal.wav`, `moonstep.wav` | what happens to the hero |
| `guardian_breath.wav`, `guardian_slam.wav`, `guardian_down.wav` | a guardian is about to strike, lands, falls asleep |
| `beacon_ignite.wav`, `gate_open.wav`, `chest_open.wav`, `rabbit_squeak.wav` | things on the road |
| `ui_focus.wav`, `ui_confirm.wav`, `title_start.wav` | a finger on paper, a decision, setting out |
| `night_won.wav`, `night_lost.wav` | the last bars of a night |
| `frog_croak.wav` | the frog of the title lands and has an opinion |
| `dialogue_blip.wav` | letters print in a conversation |

The letter sound is 40ms and 1,808 bytes.

| Value | Why |
| --- | --- |
| 40ms | letter speed is 42 per second. longer than this overlaps the next sound and mushes |
| 1180Hz + 2nd harmonic | a pure tone is a grating "beep." add a harmonic and it is closer to a wooden xylophone |
| 2ms attack | a sudden start clicks |

`dialogue_scene.gd` plays once every three letters and wobbles pitch ±14% each play. The same
sound on every character sounds like a machine talking.

---

## UI (moon gate entry frames — drawn from code)

```text
Source:         original (vector geometry drawn at runtime, no image files)
Creator:        Moonlit Beacon
License:        follows the project license
Project path:   res://scripts/ui/gate_frame_style.gd
                res://scripts/ui/gate_beacon_mark.gd
Used:           every button face, dialog card, ID field, progress bar and
                Hall row on the moon gate entry/account/Hall/conflict/exit/
                loading surfaces; the crescent-and-beacon title mark
Modification:   none — these scripts are the editable source
```

`gate_frame_style.gd` also pins the entry minimum-size rule (content margins only): any extra
floor clamps the 420px Hall card wider and off-center, and the layout suite guards that width.
The accent language is fixed: gold for the one gate-entry action, mint for provider/guest
passage, coral for destructive choices, steel blue for navigation.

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
Project path:   res://assets/third_party/fonts/GoogleSans-Medium.ttf
                res://assets/third_party/fonts/OFL.txt
Used:           Google door titles through a FontVariation
                with the bundled Noto Sans CJK fallback for localized
                glyphs; no other surface uses this face
Modification:   Latin letters at weight 500 only, cut by
                apps/game/tools/cut_fonts.py. SHA-256 original font
                d0a87d835a944b8b40d0e82a5651bb59ab97b936a2aeed5946eb57e7b2a3a90a
                shipped font
                e1ab6d175bdc3694401716c0bdaa8c4f9be991bdd266a851360ec55589f6061a
                license
                2b75ef20f13d83a7514aee452c4782c20cdc9ff2dee17600f44d37a06d4fb958
                (donor record notes/workflow/muse/donors/official-signin-110/
                donor-sha256.json)
```

Author note: the variable original is 5 MB for one line of text. The cut
is 41 KB and keeps the family name, which the license does not reserve.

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

Lumi, who keeps the lodge, is the 3D model listed under "3D stage".
