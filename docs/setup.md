# Getting started

Start here to run the game yourself.

## What you need

| | |
| --- | --- |
| Engine | Godot — minimum 4.7.1 Standard, recommended 4.7.2 (see [Godot version](#godot-version)) |
| Language | GDScript (no extra install) |
| Clone tools | Git, plus Node.js 20+ and `pnpm` for the repository's shortcut commands |
| Assets | Already in the clone. [Where they come from](./assets/third-party.md) |
| Phone | Optional. An Android device to feel the controls and measure the speed |

## Running the game

These steps run the **complete game from a clone**:

1. Install Godot for your OS ([Godot version](#godot-version): minimum
   4.7.1 Standard, recommended 4.7.2).
2. Install Node.js 20+ and `pnpm`, then clone the repository:

   ```bash
   git clone https://github.com/hyodotdev/MoonlitBeacon.git
   cd MoonlitBeacon
   pnpm install
   ```

3. Download nothing: the clone includes every model, picture and sound the
   game uses.
4. In the Godot Project Manager, open `apps/game/project.godot`. Open the
   project in the editor once before any command-line launch: a first clean
   import prints missing-generated-translation messages until the editor has
   imported.

## Godot version

| | |
| --- | --- |
| Minimum | Godot 4.7.1 Standard — the version the game is built and shipped with ([exact 4.7.1 archive](https://godotengine.org/download/archive/4.7.1-stable/)) |
| Recommended (latest stable as of 2026-10-13) | Godot 4.7.2 Standard ([exact 4.7.2 archive](https://godotengine.org/download/archive/4.7.2-stable/)) |
| Export templates | Must match the editor exactly — a 4.7.2 editor needs 4.7.2 templates, from the same archive page |

The production engine stays 4.7.1. A newer version was only started on a
computer (October 13, 2026); phones, exports and purchases were not checked
with it.

To run from the command line (inside the clone):

```bash
pnpm game
```

> [!TIP]
> **It is fine if `godot` is not on PATH**
>
> Installing Godot often does not give you a command named `godot`.
> The executable in the install folder is named with a version, like
> `Godot_v4.7.1-stable_win64.exe`.
>
> `pnpm game` above finds the executable for you. If it cannot, it tells
> you where it looked, and you can set `GODOT_BIN` to the full path.
>
> ```bash
> # Windows
> set GODOT_BIN=C:\...\Godot_v4.7.1-stable_win64_console.exe
> # macOS / Linux
> export GODOT_BIN=/path/to/godot
> ```

## Running on a phone

These commands also run **inside the clone**. In the Godot editor, set up
the Android build template and a debug keystore first.

```bash
pnpm android:build
pnpm android:run
```

`android:build` cleans the build template and Gradle output, and isolates
the Play Billing plugin from the direct-distribution APK. Do not call
Godot yourself for Android export.

> [!CAUTION]
> **Do not bypass the wrapper for Android export**
>
> `pnpm android:build` prepares relative paths and the output folder. The
> wrapper also isolates the Play Billing plugin from the direct-distribution
> APK, so do not call `godot --export-debug` yourself.

> [!WARNING]
> **`am start` will not launch it**
>
> `adb shell am start -n com.crossplatformkorea.moonlitbeacon/com.godot.game.GodotApp`
> fails with `SecurityException: not exported`. `GodotApp` is an internal
> activity. The real launcher activity is `com.godot.game.GodotAppLauncher`.
> Throwing a launcher intent with `monkey`, as above, is the safest way.

## This game's display settings

| Item | Value |
| --- | --- |
| Internal resolution | **808 × 360** |
| Orientation | **landscape locked** (`Sensor Landscape`) |
| Stretch | `canvas_items` / `expand` |
| Texture filter (2D) | `Nearest` |
| Renderer | Compatibility |
| Night | rules in 2D, picture in 3D |

**Why 808 × 360.** Pixel 10 landscape is 2424 × 1080.
808 × 360 is **exactly 1/3** of that, so 2D drawings scale by an integer 3×
and stay sharp. The number is also the unit of the rules: distances, speeds and
hit ovals are written in these pixels. The 3D world is drawn at the full
size of the screen, so its models are not made of 3× blocks.

**Why the Compatibility renderer.** It is the one that runs well on old
phones. The night has no lamps of the engine and no live shadows; its shaders work out
the light they need.

**Why `expand` instead of `keep`.** Android devices have many aspect
ratios. `keep` makes black-bar thickness differ by device. `expand` fills
the screen with no bars and extra width becomes extra view, in 2D and in 3D alike. So UI anchors
to the screen edges, and the background image is shifted by the leftover
width to stay centered.

**Physics at 30Hz, render interpolated.** `physics_ticks_per_second=30`
fits a mobile CPU and battery budget. A fight is drawn 60 times a second,
so without interpolation a moving body sits on each physics tick for
several frames and you get **judder that looks like two overlapping
characters**. `physics_interpolation=true` interpolates between the last
two physics ticks on every render frame and removes that. `physics_jitter_fix=0.0`
turns off a correction that overlaps with interpolation — Godot 4 ignores
jitter fix when interpolation is on, so the value itself does not change
behavior. On teleports (zone changes, post-spawn placement) call
`reset_physics_interpolation()` so a trail does not streak across the screen.

**What the battery pays for.** `scripts/gameplay/thrift.gd` decides how often
the game draws. A fight gets 60 pictures a second on every screen (72 on one
that shows 144), a paused fight 30 after three seconds, and so does a title
nobody touches for twenty. The 3D picture has at most 1080 lines; words and
buttons keep every pixel. The screen is kept on only while a fight runs.
Parts of the HUD made of many paper shapes are painted when they change and
laid down as one picture in between (`scripts/ui/still_picture.gd`).

A phone with a 60 Hz screen gains nothing from the cap, and there the graphics chip
takes most of the power. What counts is how much is worked out for each pixel of the
whole screen. So the floor asks as few pictures as it can (`shaders/ground_plan.gdshader`
holds what never changes), and nothing copies the finished screen.
`tests/test_night_cost.tscn` keeps it that way. To weigh a change, run it before
and after with the same arguments:

```bash
node scripts/godot-run.mjs --windowed res://tools/measure_power.tscn -- size=2424x1080
```

Add `paused` or `title` for those screens, `parts` for the draw calls of each
branch. The numbers compare two versions on one machine; they are not a phone's.
An attached iPhone tells its own: `xcrun xctrace record --instrument 'Power Profiler'
--device <id> --time-limit 120s --output run.trace --launch -- <bundle id>`.

**What the download weighs.** Pictures that keep every pixel in memory (faces, grounds,
the lodge) are imported as light WebP at quality 0.95 (`compress/mode=1`), which looks the
same and takes a third. Give a new one the same setting. The two big fonts are cut by
`apps/game/tools/cut_fonts.py`; the [asset manifest](./assets/manifest.md) says what was left out.

## Repository layout

```text
MoonlitBeacon/
  apps/
    game/                  # Godot project (res://)
      scripts/gameplay/    # the night: rules in 2D
      scripts/actors/      # hero, spirits, guardians
      scripts/stage/       # the 3D picture of that night
      scripts/ui/          # screens
      resources/           # numbers: heroes, spirits, relics
      shaders/             # light, ink, water
      tools/               # the bot that plays, and the cameras
      tests/
    player-care/           # the support pages
  docs/                    # how the game works, and its assets
  services/analytics/      # receives the play statistics
  builds/                  # build output           (gitignored)
```

Do **not** put whole asset packs into `apps/game/`. Godot imports every file it finds there.
Copy only the files that are used and record them in the [asset manifest](./assets/manifest.md).
