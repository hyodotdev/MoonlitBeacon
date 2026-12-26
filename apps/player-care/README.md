# Moonlit Beacon player-care site

Small static privacy/support/terms site for Moonlit Beacon 4.0.0. No
framework, no dependencies, no JavaScript in the pages, no fonts or pictures
from elsewhere, no forms, no tracking. A dependency-free Node generator renders every route
from locale content modules plus the live product catalog and the in-game
Terms CSV.

## Routes

Five locales (`en`, `ko`, `ja`, `zh-Hans`, `zh-Hant`), each with privacy,
support, and terms pages, plus English x-default and chooser routes:

- `/` — language chooser (English)
- `/privacy`, `/support`, `/terms` — full English policy/support/terms (x-default)
- `/{locale}/` — locale chooser
- `/{locale}/privacy`, `/{locale}/support`, `/{locale}/terms` — the 15 localized pages
- `/404.html` — hosting not-found page

Every clean route ships as both `ROUTE.html` and `ROUTE/index.html` with
identical bytes, so Firebase Hosting `cleanUrls` and plain static servers
serve the same content.

## Look

The page is a sheet of hanji under the night of the title screen. The menu is
the row of beacons on the ridge, and the one of the open page burns. Everything
is HTML and `styles.css`; the lit posts beside the privacy policy and the fuse
along the top edge are scroll-driven CSS that older browsers simply leave out.
Light and dark follow the device.

`art/` holds what the pages show, cut from the game's own files:

- `node scripts/python.mjs apps/player-care/tools/build_art.py` — faces, beacons
  and things (needs Pillow)
- `node apps/player-care/tools/build-font.mjs` — the handwriting with only the
  letters of the English and Korean pages; Japanese and Chinese headings use a
  font of the device. Run it after changing English or Korean copy: a test fails
  while a letter is missing.

`art/hills.svg` is drawn for this site. Run `pnpm player-care:build` afterwards.

## Commands (run from the repo root)

```bash
pnpm player-care:build   # render dist/ (reads notes/release/store-localizations.csv)
pnpm player-care:check   # rebuild to a temp dir, verify routes/content/links
pnpm test:player-care    # node --test regression suite (builds fresh, never mutates dist/)
```

`dist/` is committed so the director inspects exactly the bytes that ship at
the site root. Rebuild after any content or CSV change; `--check` fails on
stale output.

## Content sources

- Privacy copy: `notes/release/privacy-four-zero-draft.md` statements S1–S8.
  Audit notes in that draft are NOT published as player copy.
- Product inventory: `notes/release/store-localizations.csv` display names
  and descriptions at build time (7 permanent + 3 coin packs, grants 1/5/10).
- Purchase handling: `notes/release/iap-store-setup.md` privacy baseline.
- Publisher/support: `notes/release/store-page.md`
  (Hyo Dev, copyright 2026 Hyo Jang, `hyo@hyo.dev`).
- Terms: `apps/game/localization/gate_entry.csv` rows `gate.terms.title`
  and `gate.terms.p1`–`p8`, read at build time with the existing CSV
  parser and published verbatim (escaped) on `/terms` and
  `/{locale}/terms`. Only the surrounding labels are localized site copy;
  the agreement itself is never duplicated or edited here.

## Deploy

Hosting only; Firestore rules and the sign-in callback stay untouched. From the repo root:

```bash
pnpm player-care:build && pnpm player-care:check
cd apps/player-care && firebase deploy --only hosting --project moonlitbeacon-778ee
```

`firebase.json` serves `dist/` at `https://moonlitbeacon.hyo.dev`. The stores and the game link to the privacy, Terms
and support pages, so their addresses must keep working; after a deploy, open them. Until 2026-12-26 a course lived
under `/MoonlitBeacon/`; those old addresses now lead to the start page.
