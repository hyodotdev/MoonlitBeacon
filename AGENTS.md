# AI agent guide

This repo holds a top-down action game built in Godot 4.8 (2D rules, since 5.0.0 a
3D view of them). These rules apply in every agent tool.

**The agent that talks to the user does the work itself**: it understands the request, changes the files, runs the
checks and reports. See [How work is done](#how-work-is-done).

Workflows live in [`.claude/commands/`](.claude/commands/).
If your tool has no slash commands, read the matching `.md` file and follow it.
Natural-language requests are routed by
`.claude/skills/moonlit-workflows/SKILL.md`. Project skills are authored in
`.claude/skills/`; `.agents/skills/` is the Codex mirror.
After editing a skill, run `pnpm skills:sync` and confirm the two trees are
byte-identical with `pnpm check:skills`. Never edit `.agents/skills/` directly.

| What you want | File to read |
| --- | --- |
| Commit · push · PR | `.claude/commands/commit.md` |
| Full check | `.claude/commands/verify.md` |
| Confirm on a phone | `.claude/commands/device.md` |
| Release | `.claude/commands/release.md` |
| Review a change | `.claude/commands/review.md` |
| Go over the whole game and make it better (a new model is out) | `.claude/skills/upgrade-game-model/SKILL.md` |
| Play N rounds and fix what looks off (`/loop-enhance [N]`) | `.claude/skills/loop-enhance/SKILL.md` |
| Take a change from review to a merged main (`/loop-review`) | `.claude/skills/loop-review/SKILL.md` |

| Command | What it does |
| --- | --- |
| `/commit` | Branch → commit → confirm, then push. A PR only when you ask for one |
| `/verify` | Full check of the game, its assets, the player pages and the repo rules |
| `/device` | Build APK → install on Pixel 10 → run → confirm |
| `/release` | Signed APK + itch.io release |
| `/review` | Review in-progress changes |

## Short summary

- This repo is a **Godot 4.8 game**, and `scripts/godot.mjs` refuses every other version. There is no course and no docs site; the user had them removed on 2026-12-26.
- **Do not write "Phase."** Say step, part or version. CI checks it.
- **Build it yourself, then prove it.** Measure before, change, test, look at what a player would see.
- **Do not push without user confirmation.**
- **Never force-push `main`, never rewrite it, no tags, no GitHub releases.** It started over once, on Dec 29, 2026, and only grows since.
- **Ask before an unrequested pull request.** A finished feature or workflow checklist is not permission. If the user has already requested the PR, proceed within that scope without asking again or requiring an approval file.
- **Do not commit `.godot/`.** It holds the signing keystore password.

---

## How work is done

1. **Measure first.** Take the numbers the change will be judged by (tests, play bot, budgets, screenshots).
2. **Change** the files: game code, scenes, tests, docs, notes, asset pipeline, store text. A test lands with the fix.
3. **Look and measure again.** A passing test is not a picture: open what a player would see. Break one guarded line
   to see its test fail.
4. **Verify and report.** `/verify`, then tell the user, in player terms first, what changed, the commands and
   numbers, what is left and what needs them. Never say a check passed that was not run.

Running builds, tests, captures and measurements needs no permission. A push, an unrequested pull request, an upload
to a store and a recapture of store screenshots do, under the rules below.

**A prompt sent to an outside model or service never contains** a secret, a token, a private path or a personal detail.

`notes/workflow/muse/` is an archive: briefs of an earlier way of working, and the source art that `apps/game/tools/pack_*.py`
still read. Do not add briefs there, and do not move the art without changing those tools.

---

## Layout

```text
apps/game/      Godot project (res:// root)
apps/player-care/  The public site: start page, and the Privacy, Terms and support pages the stores link to
docs/           How the game works (game.md), setup, assets and licenses
services/       Servers. analytics/ takes the opt-in play events; not deployed (see its README)
notes/          Working notes
  plans/          Plans of the versions
  workflow/       The upgrade log, asset prompts; muse/ is an archive (old briefs) plus source art
  release/        Release checklist
_downloads/     Original asset ZIPs    (not in git)
_asset_sources/ Unpacked sources       (not in git)
builds/         Build and footage output (not in git)
```

## Locked values — do not change these

| Item | Value |
| --- | --- |
| Engine | Godot 4.8 Standard, GDScript, Compatibility renderer |
| Target | Android first. Pixel 10 (2424 × 1080, arm64-v8a) |
| Screen | Landscape locked (`window/handheld/orientation=4`) |
| Internal resolution | 808 × 360 — exactly 1/3 of Pixel 10 landscape, integer 3× scale |
| Stretch | `canvas_items` + `expand` |
| Texture filter | Nearest (`default_texture_filter=0`) |
| Controls | One floating joystick (full screen) — move. Attack is automatic; dash is a bottom-right button |
| Package name | `com.crossplatformkorea.moonlitbeacon` — **do not change** even after the repo moved to `hyodotdev` (see below) |
| Release | Direct-distribution Android APK + itch.io; Google Play and App Store after store review |
| Public site | `moonlitbeacon.hyo.dev` — start page, privacy, Terms, support |
| Credits | Author credited as `Hyo Dev` |

---

### Changing the Godot version

`GODOT_VERSION` in `scripts/godot.mjs` is the one pin. The launcher refuses any other version, and `pnpm check:hygiene`
(also in CI) fails while a document, a workflow or `project.godot` names another one. Change it only when the user asks
for it, on a branch of its own, in this order:

1. Read the migration page of the new version, and install the editor as `/Applications/Godot_<version>.app` with its
   export templates. Leave `/Applications/Godot.app` alone.
2. Work in a second worktree. Change the pin, run `pnpm check:hygiene`, and fix every file it names.
3. `pnpm godot --headless --path apps/game --import`, twice: the first run prints missing-translation messages, the
   second must be silent. Commit the `.import` files and the `project.godot` lines it rewrites, and nothing else of
   `project.godot`: read that diff line by line.
4. Run `pnpm verify`, compare pictures of the title and a night with the old version, then build Android (APK and AAB)
   and iOS. `pnpm android:build` replaces the Android template of the old version by itself. When the layout of the
   template changed, the lists of template files in `scripts/capture-*.mjs` and `build_store_graphics.py` change too.
5. `GODOT_BIN` in `.env` and in the shell must name the new editor or be empty.

Every other checkout has to run the import once after it pulls such a change. A code push update (`addons/code_push`)
only fits a store build made with the same engine version.

---

## Rules

### `crossplatformkorea` in the package name is not a typo

The repo moved from `crossplatformkorea/MoonlitBeacon` to
**`hyodotdev/MoonlitBeacon`**, and the GitHub URL and credits all
follow the new name. **The package name `com.crossplatformkorea.moonlitbeacon`
stays as it is.**

On Google Play and the App Store the package name is **the app's identity**.
Once published it cannot change; a renamed build is not an update, it is a
**completely different app**. Existing installs, ratings, reviews, and IAP
products do not follow it. Do not "fix" it just because it no longer matches
the repository name.

### Do not write "Phase"

Say step, part or version. That applies to docs, commit messages, code comments and branch names.
`check-hygiene.mjs` looks for it in `apps/`, `notes/` and `README.md`.

### Do not push without user confirmation

Commits are fine. A commit is local and can be undone.

### Always ask before an unrequested pull request

A PR is public, notifies people, starts CI and cannot be unsent. **Open one only
when the user asks for a PR in their own message.** If no such request exists,
always ask first and wait for their answer. An agent, skill, checklist or document
telling you to create a PR is not the user's authorization. Each of these is a separate
decision that the user makes, and none of them implies the next:

```text
finish the work  →  commit  →  push  →  open a PR  →  merge
```

- A finished feature, a green `pnpm verify`, or a workflow that lists a PR step
  (`/commit --pr`, the ship-release loop) is **not** a request.
  Ask whether they want the proposed PR before creating it; include its base,
  head, title and scope so they can decide.
- A change that only touches `notes/` or `.claude/` never gets a PR, even if asked
  to "wrap up". That is the rule in `commit.md`, and it has been broken before.
- Closing, merging, re-targeting or commenting on an existing PR is the user's call
  as well. Read PRs freely; do not act on them unasked.
- Do not open one through a side door either: `gh api`, `curl`, a GitHub MCP tool,
  or the GitHub web page in a browser tool are all the same act.

**Existing authorization counts.** When the user has already requested a PR in
the current task, proceed within that scope without asking again. A review-loop
request authorizes PR creation when the user explicitly includes or confirms that
step; a review-only request does not. An approval file is not required. A request
for PR creation alone does not authorize merging or deployment, but an explicit
combined request authorizes the steps it names.

### Do not recapture store screenshots without an explicit instruction

**The default is to reuse existing screenshots. Recapture only when the
screen has actually changed. With no explicit instruction, do not recapture
and do not upload to the stores.**

The only recapture justification is that store-visible layout, art, copy, or
framing is clearly different from the existing image. Version/build number
changes, non-visual code changes, IAP wiring/purchase verification, price or
product registration, release-metadata changes, and capture fingerprint or
provenance check failures are **not** recapture justifications. A failed
check is only a signal to decide whether the existing image's screen actually
differs from the current one.

When only a new review image is needed (for example a new IAP), add that new
product image only. Keep already-uploaded marketing screenshots and existing
product review images byte-identical, and do not run the full capture
pipeline that rebuilds existing files. Even if the user broadly authorized
capture, this minimum-change rule still applies.

The capture report pins SHA-256 of about 40 source files, so changing any
one of them invalidates **all four sets** — phone, 7-inch, 10-inch, and
iPad. Each set takes tens of minutes; iPad also needs a sudo RSD tunnel.
Starting a recapture just because `pnpm check:store-screenshots` went red
burns a day.

- If a check fails, **report it and ask first.** Do not capture automatically.
- Before recapturing, list which screens changed how, and the exact files to
  recapture.
- Leave screenshots already on the store as they are. An update that only
  uploads a new build does not need screenshot re-upload.
- If you must recapture, **lock version and build numbers first.**
  `export_presets.cfg` has two Android presets and one iOS preset, and
  **iOS uses `application/version`, not `version/code`.** We once changed
  that after capture and had to recapture all four sets.

### A one-line comment in `apps/game/` invalidates capture

`pnpm verify` does **not** call `check:store-screenshots`. Verify and CI can
both be green while store captures are stale — that has already happened.

`_runtime_fingerprint()` hashes **all of `apps/game/` as bytes**, excluding
`.godot`, `android`, `docs`, `ios`, `tests`, and `tools`. `scripts/` is
included. Changing one GDScript doc comment changes `runtime_sha256` and
invalidates the phone, 7-inch, 10-inch, and iPad sets, even if the pixels
did not move.

**`export_presets.cfg` and `iapkit_publishable.cfg` are excluded.** Bumping
version and build numbers does not break the fingerprint. That is a
fingerprint fact; the recapture rule above ("lock the version before
capture") is separate and still applies.

**If you touched `apps/game/`, run this separately:**

```bash
pnpm check:store-screenshots
```

Do not recapture just because it went red — the recapture ban above still
applies. If the change is non-visual (comments, docs, dead code), **reverting
that change is cheaper.** Put leftover notes in `notes/` or an issue.

This check cannot go in CI. The capture proofs (`builds/shots/store-localized/`)
are gitignored, so the runner has no files.

### If capture keeps failing, the game is too busy

Capture passes only when state before and after the screenshot matches. Dense
spawns let kills and hits land between the two observations, HUD width
shifts, and you get two ejected cores.
`debug_freeze_capture_progress()` freezes level, missile progress, and
embers; `debug_take_hit()` keeps invincibility for the capture window.
If you changed tempo, start there.

### Do not commit `.godot/`

It contains `export_credentials.cfg`, which holds the **Android signing
keystore password**. `export_presets.cfg` has no secrets, so it is committed.
**Credentials stay out; presets go in.**

### Do not put original asset packs in `res://`

The Ninja Adventure pack alone is 89MB. **Copy only files the project
actually uses** into `apps/game/assets/third_party/` and record them in
`docs/assets/manifest.md`.
What currently lives in `apps/game/assets/` is the third-party selection plus
originals: 290 files, about 72MB (excluding `.import`). About 11MB of that
is one Noto Sans CJK file so Korean, Chinese, and Japanese player names
render without depending on the device font. Current numbers are whatever
`pnpm check:assets` and the asset manifest say.

Do **not** copy code or scenes from Ninja Adventure's Godot demo project.
Read it only as a reference for sprite-frame layout.

### Do not put comments in `project.godot`

**If the editor opens and saves the file, it strips every comment and
reorders keys.** Explain "why this value" in `docs/setup.md`.

---

## This development machine — macOS (Apple Silicon)

The working machine moved from a Windows PC to a Mac. The section
`## Things that often bite in this environment` was written on Windows, so
**parts of it do not apply here.** Each subsection says which.

### Export templates are downloaded separately from the editor

`Godot_v4.8-stable_macos.universal.zip` is **only the editor**.
Export needs `Godot_v4.8-stable_export_templates.tpz`, unpacked
into `~/Library/Application Support/Godot/export_templates/4.8.stable/`.

**Engine and template versions must match exactly.** A 4.7.2 template will
not satisfy a 4.8 editor.

```bash
ls ~/Library/Application\ Support/Godot/export_templates/   # 4.8.stable must be listed
```

### Verify Android emulator first, then iOS

**Get it solid on the Android emulator before looking at iOS.** Keep that
order.

This is about **observability**, not preference. The emulator can dump the
screen with `adb exec-out screencap` for a visual check. A physical iOS
device **cannot be screenshotted from here** — since iOS 17+ the
`screenshotr` service sits behind a RemoteXPC tunnel that libimobiledevice
cannot reach, and `devicectl` has no screenshot command. Until a human looks
at the screen, there is no way to confirm iOS rendering.

To see the iOS screen, mirror with **QuickTime Player**.
File → New Movie Recording → chevron next to the record button → choose the
iPad as camera. You do not have to press Record.

**Do not read "the process is alive" as "it works."** On the simulator the
process stays healthy while the screen never comes up. Judge by whether
audio plays and whether a picture appears.

### The Android emulator is the daily loop

Keep a single AVD: `Pixel_10`. It matches the reference device at
**1080 × 2424 @ 420dpi**. The `avdmanager` catalog has no `pixel_10`, so it
was created from the same-screen `pixel_9` profile.

```bash
pnpm emu          # boot Pixel_10 and wait until it is ready
pnpm emu:dev      # build APK → install → run
pnpm android:shot # product screenshot with debug UI hidden
```

**Always pass `-gpu host`.** `scripts/android.mjs` always adds it.
Without it you fall back to software rendering and people conclude
"Godot is slow on the emulator."

The system image is `android-34;google_apis_playstore;arm64-v8a`.
`system-images/` may show android-35 and android-36 folders, but they are
**shells without `system.img`, so `avdmanager` rejects them.** Being listed
does not mean they are usable.

### The iOS simulator cannot run the game — use a physical device

This is what we tried and what blocked us. **Do not spend time retrying.**
There are three walls, all upstream.

| | |
| --- | --- |
| Godot | The iOS template has **no arm64 simulator slice.** The folder is called `ios-arm64_x86_64-simulator`, but 4.8's `libgodot.a` in it is x86_64 only (`lipo -info`, checked 2027-01-01), as 4.7.1's and 4.7.2's were. godotengine/godot#118161 |
| Apple | OpenGL ES on Apple Silicon simulators is broken in runtimes after iOS 15.4. The 18.5 / 26.x runtimes installed here are all affected |
| Godot | PR #102179 (4.4+) **strips Metal and Vulkan at compile time** for simulator builds. There is no renderer to pick besides gl_compatibility |

x86_64 + Rosetta clears the first wall — the iOS 18.5 runtime accepts
x86_64, so build, install, and launch succeed. Then it stops at
`Setting up an OpenGL ES 3.0 context.` The process stays alive; the screen
never appears.

**There is no reason to switch the renderer to Mobile.** The simulator has
no Vulkan, so you gain nothing. Pinning Compatibility is not a compromise;
it is the only correct answer.

**No device at hand? Run the iOS build on this Mac.** An Apple Silicon Mac runs the same arm64 app a
phone gets, with Apple's own OpenGL ES driver, and this Mac is in the development profile. Checked with
5.0.1 on 2026-12-24.

1. Copy `builds/ios` (left there by `pnpm ios:archive`) to a DevLogs folder and build the copy with
   `xcodebuild -destination "platform=macOS,arch=arm64,variant=Designed for iPad"`, automatic signing and
   the bundle id `com.crossplatformkorea.moonlitbeacon.storecapture`.
2. `open` refuses the bare `.app`. Put it in `Test.app/Wrapper/MoonlitBeacon.app`, add the link
   `Test.app/WrappedBundle -> Wrapper/MoonlitBeacon.app`, and open `Test.app`.

It shows shaders, start-up and layout. It says nothing about a phone's speed, memory, touch or purchases.

Physical devices work. The arm64 slice is fine and signing passes.

```bash
pnpm ios:devices  # list attached devices
pnpm ios:run      # export → build/sign → install → run
pnpm ios:archive  # App Store Release export → xcarchive
pnpm ios:export-appstore   # archive → distribution-signed IPA
pnpm ios:validate:dry-run  # pre-submit checks with no network
```

If the device is `unavailable`, **turn on Developer Mode on the device.**
Settings > Privacy & Security > Developer Mode → enable and reboot. You
cannot enable it from the Mac.

---

## Things that often bite in this environment

The next three subsections — `godot` PATH, relative paths and `monkey` — apply **wherever you work.** The BOM and
PowerShell `>` subsections apply **only on Windows.**

### `godot` is not on PATH

A winget install names the binary `Godot_v4.8-stable_win64.exe`, so
`godot` does not resolve. On this Mac the engine is `/Applications/Godot_4.8.app`.
**`/Applications/Godot.app` is an older version that other projects use; never open this project with it.**

**You do not have to care if you use the `pnpm` scripts.** `scripts/godot.mjs`
searches `GODOT_BIN` → PATH → per-platform install locations, and takes only the version it pins.
For headless it prefers the `_console.exe` that actually emits stdout.

```bash
pnpm game          # run the game
pnpm game:editor   # open the editor
pnpm game:check    # smoke-check (must be clean)
pnpm verify        # game + locale + repo rules + assets + player pages (same as CI)
```

If it cannot find Godot it prints every place it looked. Set `GODOT_BIN` to
the full path. You only need the full path when you invoke `godot` yourself.

### Relative paths are relative to the `--path` folder

That is true for `--write-movie`. From the repo root you must write
`../../builds/...`. `builds/...` points at `apps/game/builds/`.
In that case `--write-movie` **exits 0 and never creates the file.**
Godot will not create missing folders, so `mkdir -p` first.

Always export Android through the wrapper. The wrapper installs the build
template, cleans Gradle output, and temporarily isolates the Play Billing
plugin from the direct-distribution APK.

```bash
pnpm android:build
```

Do not call `godot --export-debug "Android"` yourself; that bypasses channel
isolation.

### Launch the app with `monkey`

```bash
adb shell monkey -p com.crossplatformkorea.moonlitbeacon -c android.intent.category.LAUNCHER 1
```

`am start -n .../com.godot.game.GodotApp` fails with
`SecurityException: not exported`. The real launcher is `GodotAppLauncher`.

### BOM direction is opposite (Windows)

- PowerShell `.ps1` **must have a BOM**. Without one, 5.1 reads the file as
  ANSI and the parser dies on Hangul comments.
- `project.godot` **must not have a BOM**. Godot treats the BOM as part of
  the key name, so you get `"ï»¿config_version"=5`.

`Set-Content -Encoding utf8` writes a BOM. To write without one:
`[System.IO.File]::WriteAllText($p, $s, (New-Object System.Text.UTF8Encoding $false))`.

### PowerShell `>` corrupts binaries (Windows only)

`adb exec-out screencap -p > x.png` is ruined.
Write with `adb shell screencap -p /sdcard/x.png`, then `adb pull`.

---

## CI

| Workflow | When | What |
| --- | --- | --- |
| `ci.yml` | PR and push to main | Analytics server · player pages · game/IAP regressions · headless game · 10 `project.godot` values · repo rules |
| `android.yml` | PRs that touch `apps/game/**` | Direct-distribution APK and Play debug AAB builds, channel isolation, then artifact upload |

The **repo rules** job in `ci.yml` calls `.github/scripts/check-hygiene.mjs` —
the "Phase" term, the do-not-commit list, Godot output paths, hardcoded absolute paths, BOM, locked `project.godot` values,
and music `loop=true`.

**`pnpm verify` calls the same file.** Local and CI used to have separate
checks, so they drifted — lowercase `phase` passed locally and died only in
CI.

The public site is Firebase Hosting at `https://moonlitbeacon.hyo.dev`: a start page with the trailer and store links, privacy, Terms and
support, in five languages. The stores link to these pages, so their addresses must keep working. Sources and the deploy command are in
`apps/player-care/README.md`.

## Commands used often

```bash
pnpm godot:isolated --timeout 150 --script res://tests/test_x.gd   # one Godot run, throwaway HOME
godot --path apps/game                                    # run the game
godot --headless --path apps/game --quit                  # smoke-check (exit 0)
pnpm player-care:build && pnpm player-care:check           # the public site

pnpm android:build
pnpm android:run
```

On Mac those last three are wrapped in `pnpm`. Even if `adb` and `emulator`
are not on PATH, `scripts/android.mjs` finds the SDK.

```bash
pnpm emu            # boot Pixel_10 emulator → wait for boot
pnpm emu:dev        # build APK → install → run
pnpm android:shot   # clean-UI proof, then screenshot → builds/shots/android.png

pnpm ios:devices    # list attached iOS devices
pnpm ios:run        # export → build/sign → install/run on device (simulator cannot)
pnpm ios:archive    # App Store Release xcarchive
pnpm ios:export-appstore   # latest archive → distribution-signed IPA
pnpm ios:validate:dry-run  # local IPA/signing/version/key checks, no network
pnpm ios:validate          # remote App Store Connect Validate
pnpm ios:upload:dry-run    # same local checks immediately before upload, no network
pnpm ios:upload            # explicit TestFlight upload
```

`ios:build` and `ios:run` first try a normal Debug build that includes
AppIcon. Only when Apple libraries are blocked by system policy on this
Mac's Xcode/CoreSimulator runtime and `AssetCatalogSimulatorAgent` dies do
they make a **dev build without an asset catalog** in a separate DerivedData.
That output puts the AppIcon PNG from export into legacy `CFBundleIconFiles`
and re-signs while keeping the existing Apple Development entitlements, so
the home screen still uses the project icon. This workaround is for attached
device play only. It is **never** applied to `ios:archive`, so before an
App Store submission the runtime must be restored and an archive with a
normal `Assets.car` and AppIcon must succeed.

### Credentials come from `.env`

`scripts/lib/load-env.mjs` loads the repo-root `.env` into `process.env` at
the top of 14 entry scripts. You do not have to `source scripts/secrets.sh`
in every shell; `pnpm android:build` alone picks up signing, IAP, and
App Store values.

Priority is **real environment variables > `.env` > each script's Keychain /
default-path fallback**. That order keeps CI safe. CI has no `.env`; secrets
arrive as environment variables. If the file overrode the environment, a
stale local value would quietly change CI results.

```bash
./scripts/secrets-materialize.sh
```

Writes `.env` with mode 600 from Keychain values. Values never appear on
screen or in shell history. If Keychain is empty, fill it first with
`scripts/secrets-bootstrap.sh`.

:::danger Do not put values in `.env.example`
`.env` is gitignored, but **`.env.example` is committed.** It is a template
of names and where to get them. Once committed, deleting the file does not
remove it from git history, and a leaked Android keystore password cannot be
rotated — Play treats the signing key as the app's identity.
The last check in `check-hygiene.mjs` rejects anything to the right of `NAME=`.
:::

Follow-on App Store commands require `MOONLIT_ASC_KEY_ID`,
`MOONLIT_ASC_ISSUER_ID`, and `MOONLIT_ASC_PRIVATE_KEY`. Point at the `.p8`
with an absolute path and keep it outside the repo at mode `600`. Scripts
never print the key material and never pass it into ordinary Godot or device
tool environments. Only `ios:upload` actually sends a binary;
`ios:upload:dry-run` uses no network.

`pnpm android:bundle` and iOS export need an IAPKit publishable key for
purchase verification. They look at `IAPKIT_API_KEY` first, and on macOS
fall back to the Keychain service `dev.openiap.kit.moonlitbeacon`, account
`MoonlitBeacon Mobile`. The generated `apps/game/iapkit_publishable.cfg` is
deleted after export and is not in Git. It is not named `iapkit.cfg`
because godot-iap 3.6 leaves that file out of release exports. Never put an
`openiap-kit_sk_…` secret/admin key in an app build.
