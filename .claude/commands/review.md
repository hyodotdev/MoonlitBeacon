# Review a change

Scan in-progress changes before commit. Focus on places that have actually
gone wrong in this repo.

## Usage

```text
/review              staging + everything in progress
/review --staged     staged only
/review apps/game    that path only
```

---

## 0. What changed

```bash
git status --short
git diff --stat
git diff --cached --stat
```

---

## 1. Accident prevention (first)

```bash
# Signing password did not sneak in
git diff --cached --name-only | grep "\.godot/" && echo "!!! stop"

# Original assets did not sneak in
git diff --cached --name-only | grep -E "_downloads/|_asset_sources/|\.zip$"
```

## 2. Terminology

```bash
grep -rn "Phase\|phase-0" apps/ notes/ README.md AGENTS.md 2>/dev/null \
  | grep -v node_modules
```

**Must be 0 hits.**

## 3. Game (`apps/game/`)

### `project.godot`

- [ ] No comments (except the first 7 lines). The editor strips them
- [ ] The 10 locked values are unchanged — table in [`/verify`](./verify.md) section 1
- [ ] `stretch/aspect` is `expand`, `default_texture_filter` is `0`
      (did we forget to restore after shooting an error demo)

### GDScript

- [ ] `##` doc comments explain the node's **role**. Do not transcribe the code
- [ ] Constants have names instead of magic numbers (like `FLARE_SECONDS`)
- [ ] `@onready` paths match real node names
- [ ] Types are attached (`var x: float = 0.0`, `func f() -> void`)
- [ ] Values that leave the screen are not hardcoded.
      `expand` means viewport width differs per device — UI uses anchors,
      backgrounds are center-aligned
- [ ] Sound stops when leaving the scene. Otherwise you get
      `ObjectDB instances were leaked` on quit

### Scenes

- [ ] New nodes have meaningful names (no default names like `Node2D`, `Sprite2D3`)
- [ ] Repeated things were extracted as scenes and placed as instances
- [ ] Canvas layers are not mixed — the layer that takes night tint, the
      self-lit layer, and the UI layer

### Screen

- [ ] **No gray rectangles, debug text, default fonts, or placeholders**
- [ ] Type size is a multiple of 11 (Galmuri11 is an 11px grid)
- [ ] Pixels are not half-pixel off — positions floored to integers
- [ ] Character, monster, item, VFX, and terrain changes were checked with
      Pixel 10 device, full production-PNG, and automated checks kept separate
      per the [visual E2E evidence contract](../skills/moonlit-workflows/references/visual-e2e.md)

## 4. Documents and player pages

- [ ] `docs/game.md` says what the game does now
- [ ] Privacy, Terms and support pages match what the app does (`apps/player-care/`)

## 5. Last

```bash
/verify
```

If the game screen changed, go through [`/device`](./device.md) before
committing.

---

## How to report

List what to fix, most serious first. Attach **file:line** and **why it is a
problem** to each item. Do not write taste-level "this might be nicer".
Write only things that actually break, break a rule, or will cause an
accident later.
