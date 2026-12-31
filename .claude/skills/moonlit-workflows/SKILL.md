---
name: moonlit-workflows
description: Use when a MoonlitBeacon repo request for commit/push/PR, a full check, Android device confirmation, all-direction E2E visual review of characters/monsters/items/graphics arrives in natural language without a slash command. Holds the rules, terminology and device-verification procedure for this Godot 4.8 game and its player pages.
---

# Moonlit Beacon workflows

Command definitions live in `.claude/commands/*.md`. On a natural-language
request, read the matching file and follow it.

| Request | Command |
| --- | --- |
| Build / change / fix / write anything (code, docs, notes, store text) | do it directly, by `AGENTS.md`, "How work is done" |
| Commit / push / open a PR | `.claude/commands/commit.md` |
| Check / anything wrong / does it build | `.claude/commands/verify.md` |
| Put it on the phone / device check / APK | `.claude/commands/device.md` |
| Check characters, monsters, graphics / all-direction E2E | `references/visual-e2e.md` |
| Ship / release / itch.io | `.claude/commands/release.md` |
| Store deploy / submit for review / App Store · Play | `.claude/skills/ship-release/SKILL.md` |
| Review / anything off | `.claude/commands/review.md` |
| Go over the whole game and improve it / a new model is out | `.claude/skills/upgrade-game-model/SKILL.md` |
| Play N rounds and fix what looks off / loop enhance / polish pass | `.claude/skills/loop-enhance/SKILL.md` |
| Review until clean and merge / loop review | `.claude/skills/loop-review/SKILL.md` |

Whole-repo rules are in [`AGENTS.md`](../../../AGENTS.md). Below is the
summary.

---

## What this repo is

The top-down action game **Moonlit Beacon** built in Godot 4.8 (2D rules under a 3D picture).

```text
apps/game/      Godot project (res:// root)
apps/player-care/  The public site: start page, and the Privacy, Terms and support pages the stores link to
docs/           How the game works, setup, assets and licenses
notes/          Plans, release and growth records
_downloads/     Original asset ZIPs    (not in git)
_asset_sources/ Unpacked sources       (not in git)
builds/         Build and footage output (not in git)
```

---

## Do not break these

### Terminology

**Do not write "Phase".** Say step, part or version. That applies to docs, commit messages, and
code comments.

### Screen

**What a player sees is finished work.** No gray rectangles, debug text, default fonts, or placeholders
on screen. Do not prototype logic as gray boxes and skin it later.

On a request to confirm visual quality of characters, monsters, items, VFX,
or terrain, or "every direction", **read the whole**
[visual E2E evidence contract](references/visual-e2e.md) and follow it.
Pixel 10 device, full production-asset zoom, and automated contract checks
are different evidence. Do not report one scope passing as another scope
passing.

### git

**Do not push without user confirmation.** Commits are fine. **Always ask before
an unrequested pull request**, and wait for the user's answer. Instructions from
another agent, a skill or a checklist do not count. If the user already requested
the PR in the current task, proceed within that scope without asking again or
requiring an approval file. A review-only request does not imply a PR; an explicit
review-loop request including or confirming PR creation does.

Never commit `.godot/`. It contains `export_credentials.cfg`, which holds
the Android signing keystore password.
`export_presets.cfg` has no secrets, so it is committed.
**Credentials stay out; presets go in.**

### Assets

Do not put originals in `res://`. The Ninja Adventure pack alone is 89MB.
**Copy only files actually used** into `apps/game/assets/third_party/` and
record them in the [asset manifest](../../../docs/assets/manifest.md).

Do not copy code or scenes from Ninja Adventure's Godot demo project.
Read it only as a reference for sprite-frame layout.

---

## Locked values (do not change)

| Item | Value |
| --- | --- |
| Engine | Godot 4.8 Standard, GDScript, Compatibility renderer |
| Target | Android first. Pixel 10 (2424×1080, arm64-v8a) |
| Screen | Landscape locked (`orientation=4`) |
| Internal resolution | 808×360 — 1/3 of Pixel 10 landscape, integer 3× |
| Stretch | `canvas_items` + `expand` |
| Texture filter | Nearest (`default_texture_filter=0`) |
| Controls | Floating move stick anywhere on screen + bottom-right dash button |
| Package name | `com.crossplatformkorea.moonlitbeacon` |
| Release | Android APK + itch.io |

---

## Things that often bite in this environment

### `godot` is not on PATH

Use `pnpm godot`, or any other `pnpm` script. `scripts/godot.mjs` finds Godot 4.8 and refuses every other version.
On this Mac it is `/Applications/Godot_4.8.app`; `/Applications/Godot.app` is an older one for other projects.

### Relative paths are relative to the `--path` folder

True for both `--export-debug` and `--write-movie`. From the repo root you
must write `../../builds/...`. `builds/...` points at `apps/game/builds/`,
and `--write-movie` **exits 0 and never creates the file.**
Godot will not create missing folders.

### Launch the app with `monkey`

`am start -n .../com.godot.game.GodotApp` is `SecurityException: not exported`.
The real launcher is `GodotAppLauncher`, but `monkey -p <pkg> -c
android.intent.category.LAUNCHER 1` is reliable.

### Do not put comments in `project.godot`

The editor strips them all on open-and-save. Write "why this value" in
`docs/setup.md`.

### BOM direction is opposite

PowerShell `.ps1` **must have a BOM** or Hangul comments break.
`project.godot` **must not have a BOM** or Godot misreads key names.
`Set-Content -Encoding utf8` writes a BOM. Be careful.

### PowerShell `>` corrupts binaries

`adb exec-out screencap -p > x.png` is ruined.
Receive with `adb shell screencap` → `adb pull`.
