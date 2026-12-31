# Moonlit Beacon site

The start page that shows the game (trailer, store links, pictures) and the privacy, support and terms pages the
stores link to. No framework, no dependencies, no fonts or pictures from elsewhere, no forms, no tracking. A
dependency-free Node generator renders every route from locale content modules, the in-game Terms and names (CSV)
and the version in the game's `project.godot`.

## Routes

Five locales (`en`, `ko`, `ja`, `zh-Hans`, `zh-Hant`):

- `/{locale}/` is the start page, `/{locale}/privacy`, `/{locale}/support`, `/{locale}/terms` the others
- `/`, `/privacy`, `/support`, `/terms` are the same pages in English (x-default)
- `/404.html` is the not-found page

Nobody is asked for a language. `language.js` runs on the four addresses without one and sends a browser set to
another of the five languages on to the same page there. An address with a language in it is left alone. The links
at the foot of every page are for whoever wants another language, and for search engines.

Every clean route ships as both `ROUTE.html` and `ROUTE/index.html` with
identical bytes, so Firebase Hosting `cleanUrls` and plain static servers
serve the same content.

## The start page

The trailer, the store badges right under it, the night of the title screen, what one does in the game, the six heroes, the six places, and the stores
once more. Words are in `content/{locale}.mjs`; the names of heroes and places come from the game.

- **Trailer**: one on YouTube for each language (`TRAILERS` in `content/shared.mjs`). `trailer.js` starts it without sound as
  soon as the page is open, and a press on the film or its button starts it again with sound. The picture with its link stays until the film really runs,
  and stays for good where a browser or network stops the film or the visitor asks for less motion or data. The player
  comes from `youtube-nocookie.com`, so opening the start page asks YouTube for it.
- **Stores**: `STORES` in the same file. The Play address ends in `utm_source=website`. The badges
  (`art/badge_{store}_{locale}`) are the stores' own and are never redrawn, recoloured or cropped:
  `https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/ko-kr` and
  `https://play.google.com/intl/en_us/badges/static/images/badges/ko_badge_web_generic.png`, with `en-us`, `ja-jp`,
  `zh-cn`, `zh-tw` and `en`, `ja`, `zh-cn`, `zh-tw` for the others. The line about trademarks belongs to them.
- **Pictures**: photographs of the running game, not the store screenshots. To take them again:

```bash
S='node scripts/godot-run.mjs --windowed --timeout 90 --fixed-fps 60 res://tools/shot_stage.tscn -- out=<folder> hud=0 wide=1920 png=1'
$S tag=field hero=dancer place=field guardian=1 crowd=4 at=160 every=50 count=4
$S tag=frost hero=eclipse place=frost guardian=1 crowd=4 at=160 every=50 count=4
$S tag=forest place=forest beacon=1 light=1 crowd=10 at=60 every=40 count=4
$S tag=blades place=ruins crowd=16 finish=110 at=96 every=9 count=6
$S tag=c-camp place=camp near=caravan crowd=0 at=20    # and one of each place: SHOTS in build_art.py
node scripts/godot-run.mjs --windowed --timeout 60 res://tools/shot_title.tscn -- 5 1120x640   # wide_title.png
node scripts/godot-run.mjs --windowed --timeout 60 res://tools/shot_title.tscn -- 5 480x640    # 5_640.png
node scripts/python.mjs apps/player-care/tools/build_art.py --shots <folder>
```

`shot_title` writes to `builds/shots/title/`; rename the wide one, both are called `5_640.png`.

## What the other pages say

Only what somebody came for. No introduction under a heading, nothing said twice, no links that repeat the menu. The
game's version stands once, small, in the footer.

## Look

The page is a sheet of hanji under the night of the title screen. On all but the start page the menu is
the row of beacons on the ridge, and the one of the open page burns. Everything
is HTML and `styles.css`; the lit posts beside the privacy policy and the fuse
along the top edge are scroll-driven CSS that older browsers simply leave out.
Light and dark follow the device.

`art/` holds what the pages show, cut from the game's own files:

- `node scripts/python.mjs apps/player-care/tools/build_art.py` — faces, beacons
  and things (needs Pillow); with `--shots` the photographs of the start page
- `node apps/player-care/tools/build-font.mjs` — the handwriting with only the
  letters of the English and Korean pages; Japanese and Chinese headings use a
  font of the device. Run it after changing English or Korean copy: a test fails
  while a letter is missing.

`art/hills.svg` is drawn for this site. Run `pnpm player-care:build` afterwards.

## Commands (run from the repo root)

```bash
pnpm player-care:build   # render dist/ (reads the game's Terms and version)
pnpm player-care:check   # rebuild to a temp dir, verify routes/content/links
pnpm test:player-care    # node --test regression suite (builds fresh, never mutates dist/)
```

`dist/` is committed so the director inspects exactly the bytes that ship at
the site root. Rebuild after any change to the content, the Terms, the names of heroes and places or the game's version; `--check` fails on
stale output.

## Content sources

- Privacy copy: `notes/release/privacy-four-zero-draft.md` statements S1–S8.
  Audit notes in that draft are NOT published as player copy.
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
