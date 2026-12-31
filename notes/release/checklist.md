# Release checklist

Used in **Lesson 16 (QA / Export / Release)**.
Copy for store pages is in [store-page.md](./store-page.md).
Release targets are **iOS·iPadOS App Store and Android Google Play**.
APK/itch.io is a separate direct-distribution check; Windows / Web builds are
out of scope.
**Do not ship if any P0 or P1 bug remains.**

| Item | Value |
| --- | --- |
| Package name | `com.crossplatformkorea.moonlitbeacon` |
| App name | Moonlit Beacon |
| Architecture | arm64-v8a |
| Version | 5.4.0 (iOS build 29 / Android versionCode 33) |
| Reference devices | iPad + Android phone, 7-inch, 10-inch tablet |
| Orientation | landscape locked (Sensor Landscape) |

## Bug priority

```text
P0: cannot run, save corruption, cannot progress
P1: cycle progress · defeat · result · restart failure
P2: broken UI, sound issues, small balance issues
P3: minor visual issues
```

## 1. Game flow

- [ ] Start
- [ ] First/second beacon → moonlight gate → next region
- [ ] Beacon charge complete → choose safe light or overcharge
- [ ] Defend forest/field/camp overcharge raid for 6.5s → core and extra embers
- [ ] Leave overcharge range, progress drops; leave far → normal light with no reward
- [ ] Overcharge all three beacons in one cycle → Guardian loot 2 tiers
- [ ] After the gate opens, move while avoiding the chase pack
- [ ] Third beacon → current-region Guardian
- [ ] Two distinct effects on the same attack route → resonance, next attack after dash changes once
- [ ] Guardian kill → loot choice → cash out current or next cycle
- [ ] Cycle-8 cash out → formal victory; continue → endless stretch
- [ ] Hit
- [ ] Relic drop on hit → pick up again to reclaim
- [ ] Dash
- [ ] Pause
- [ ] Defeat
- [ ] Result → local and global ladders
- [ ] Restart
- [ ] Settings change
- [ ] Language change
- [ ] Quit the app then relaunch

## 2. Repeat tests

- [ ] 10 consecutive restarts
- [ ] Guardian kill and loot choice, then next cycle
- [ ] After Guardian kill/loot, cash out 5 times and continue 5 times
- [ ] Lifting the move finger does not auto-select a gift card or a beacon/cycle choice
- [ ] With the move finger still down, one tap of another finger takes a gift card
- [ ] After death during overcharge, coin continue, or region switch, charge/reserved enemies/HUD state does not linger
- [ ] After resonance fires, only the next attack once changes, and it does not stack-explode even overlapping a final evolution's always-on effect
- [ ] Progress 3 cycles with different start regions
- [ ] Restart after defeat
- [ ] Quit the app while paused
- [ ] Home button during play → return (does it come back paused)
- [ ] Incoming call / notification during play → return
- [ ] Screen off → unlock and return
- [ ] Delete the save file
- [ ] Corrupted save file → restore defaults
- [ ] Max enemy-count state

## 3. Controls (touch)

- [ ] A move stick appears at the press except on the bottom-right dash button
- [ ] Pressing the bottom-right dash button while moving does not break the move stick
- [ ] The dash button dashes in the current move direction
- [ ] Dragging a finger off-screen and back does not release the stick
- [ ] The stick vanishes immediately after the finger lifts
- [ ] The move stick can still be operated over non-press HUD such as HP and evolution
- [ ] The stick does not cover beacons or enemies enough to hurt judgment
- [ ] A left-handed press on the other side of the screen still creates the same move stick

## 4. Screen tests

- [ ] Pixel 10 (2424 × 1080, 20:9) — reference device
- [ ] 16:9 device or emulator — UI does not overlap when sides are narrower
- [ ] 21:9+ ultrawide — background does not break when sides are wider
- [ ] Tablet 4:3 — HUD position when extra height remains
- [ ] Rotating 180° (both landscape directions) rotates correctly
- [ ] Holding portrait still keeps landscape (`orientation=4` confirmed)
- [ ] Notch / punch-hole / gesture bar do not cover UI
- [ ] Game UI is unaffected when system font size is maxed
- [ ] UI is not clipped in Korean / English / Japanese / Simplified Chinese / Traditional Chinese

## 5. Performance and heat

- [ ] Max enemy count
- [ ] Max particles
- [ ] Frames hold on forest/field/camp Guardian max patterns
- [ ] Whether 60fps holds on low-end GPU devices (older Adreno / Mali)
- [ ] Low-spec options (fewer particles / screen shake off) actually help
- [ ] Device temperature and frame drops after 20 minutes continuous play
- [ ] Battery drain over 20 minutes continuous play (`adb shell dumpsys batterystats`)
- [ ] No CPU use while backgrounded

## 6. Android build

```bash
pnpm android:release
adb install -r builds/android/MoonlitBeacon.apk
adb shell monkey -p com.crossplatformkorea.moonlitbeacon -c android.intent.category.LAUNCHER 1
```

:::danger Do not call Godot export directly
`android:release` first cleans Gradle products and temporarily isolates the
GodotIap Android plugin. Bypassing that path can leave Play Billing
permission or a previous build's DEX in the direct-distribution APK.
:::

### Signing

- [ ] A release keystore was made and kept **outside the repo**
- [ ] The keystore password is nowhere in the repo
      (`.godot/export_credentials.cfg` is gitignored)
- [ ] The release build is signed with the **release key**, not the debug key
- [ ] `aapt dump permissions` has no `com.android.vending.BILLING`
- [ ] The APK DEX has no `com/android/billingclient`
      (the output below must not contain `CN=Android Debug`)
- [ ] Keystore and password were backed up separately (lose them and you
      cannot ship updates)

```bash
MOONLIT_ANDROID_SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
"$MOONLIT_ANDROID_SDK/build-tools/36.0.0/apksigner" verify \
  --print-certs builds/android/MoonlitBeacon.apk
```

### Package info

- [ ] Package name `com.crossplatformkorea.moonlitbeacon`
- [ ] App name `Moonlit Beacon`
- [ ] `version/code` was **raised** for this release (cannot redistribute the
      same value)
- [x] `version/name` is `2.1.0`, Android `version/code` is `14`
- [ ] Architecture arm64-v8a checked, others unchecked
- [x] Three app icons (adaptive foreground / background / legacy) generated
      on custom paths and wired to Android and Android Play presets
- [x] Every visible pixel of the adaptive foreground is inside the center
      radius 132px (66dp) safe circle
      (`build_app_icon_assets.py --check`)
- [ ] Face, hands, and seed are not clipped under circle/squircle launcher
      masks and the Android 12 splash
- [ ] No unused permissions besides `INTERNET` for the global ladder and
      optional anonymous analytics

### Device install and run

- [ ] Installed with `adb install -r`
- [ ] Launched with `monkey`
      (`am start -n .../com.godot.game.GodotApp` failing as not exported is
      expected)
- [ ] Launches from the launcher icon
- [ ] Opens **landscape** immediately (no portrait flash even for one frame)
- [ ] Splash → title does not leave a black screen for long
- [ ] Hangul displays correctly
- [ ] Save works (personal best kept after relaunch)
- [ ] Works after uninstall and reinstall
- [ ] Dev logs removed (no debug output in `adb logcat -s godot`)

### Back button

Implemented in Lesson 16 and confirmed on Pixel 10
(`config/quit_on_go_back=false`).

- [x] Back during play → **pause** (the app does not quit)
- [x] Back from pause → title
- [x] Back from title → confirm then quit
- [ ] Same behavior with gesture navigation (swipe)
- [ ] Back on the result screen does not break the game

## 7. Export security

- [ ] `export_presets.cfg` is committed (no secrets)
- [ ] `.godot/export_credentials.cfg` is **never committed**
      — the Android keystore password is stored here
- [ ] The release keystore file (`.keystore` / `.jks`) is not in the repo
- [ ] The repo has no keys or passwords
- [ ] A web API key from `firebase.cfg` injected outside the repo does not
      enter logs or analytics events
- [ ] The final product's `firebase.cfg` uses `[analytics] enabled=true` only
      after the real public policy and Firestore deploy are done. A config
      with only public mobile keys does not turn collection on

## 8. Anonymous-analytics release gate

The items below are not completed by source and automatic tests alone. 2.1.0
submits disabled with no analytics config, and a later build that turns on
protected analytics is not submitted if any item below is empty. Store
answers and public copy are matched to each final binary's real state.
The order of work, the policy text in five languages and the store answers
are in [`analytics-launch.md`](./analytics-launch.md).

- [ ] When protected analytics collection is enabled, 5-language privacy-
      policy URLs actually open and describe optional game-usage analytics
      items, purpose, 90-day server retention, and consent withdrawal.
      A build with no analytics config, like this one, discloses the disabled
      state as-is
- [ ] App Store App Privacy and Google Play Data safety match the real final
      binary.
      Analytics-disabled 2.1.0 reflects only existing purchase-verification
      collection; add Product Interaction/App interactions as optional
      Analytics collection only on a later build that turns protected
      analytics on
- [ ] `services/analytics` is deployed to a Convex team of its own on the
      Free plan, its daily delete is listed under the deployment's cron jobs,
      and the live address passed the checks of `analytics-launch.md` (503
      while shut, 200 once, 400 for an extra field)
- [ ] The daily and per-minute limits are the ones in `convex/events.ts`.
      They bound cost, not truth: the address is public, so a stranger can
      still send events that look real
- [ ] Release `firebase.cfg` has the correct `[firebase] web_api_key` and
      `[analytics] enabled=true`, `ingestion_hardened=true`, `ingest_url`, `ingest_key`
      (`pnpm analytics:config`).
      `ingestion_hardened` is set only after the protection above is
      confirmed remotely; do not leave the config original in the repo,
      logs, or the direct-distribution APK
- [ ] Debug builds are `allow_debug=true` only during separate verification
      and do not send by default
- [ ] Consent `unset/denied` has local queue and requests both 0; events
      appear only after allow
- [ ] Withdrawing consent immediately clears the max 200-item · 14-day queue
      and local cohort metadata
- [ ] Names, ladder nicknames, IAP product/transaction IDs, device/ad/
      permanent-install IDs, and free text are absent from stored events and
      network captures
- [ ] Offline play does not stop, and reconnect retries without duplicates
      using deterministic event IDs
- [ ] On-device, confirm allow/deny/withdraw send separately on the later
      Android and iOS builds that first turn protected analytics on
- [ ] `pnpm analytics:dashboard` shows the test phones' events, and
      `pnpm analytics:report -- --file builds/analytics/events.jsonl --version <active-version> --to YYYY-MM-DD`
      creates a report.
      Play events split by app version, retention by first-consent version,
      and a return after an update stays in the original consent cohort.
      `--to` matches the last UTC observation day actually included in the
      export
- [ ] Interpret D1/D7/D30 as rates only when the consent-active cohort meets
      the default minimum `n=20`

2.0.0 has no in-app game events and 2.1.0 is an analytics-disabled submit, so
there is no app-event funnel baseline. Make a baseline from a later version's
live consent cohort and verified export that first turns protected collection
on, then compare same-schema experiments on the next version.

## 9. itch.io page

All copy is prepared in [store-page.md](./store-page.md).
Nine screenshots and the cover are newly made in `builds/release/`.

:::tip Remake screenshots
Put each scene on a Pixel 10 device and take a source PNG with
`pnpm android:shot`.
Copy the received `builds/shots/android.png` into
`builds/release/screenshots/` under the agreed names below. Movie Maker's
1616 × 720 window render is not the 2424 × 1080 device contract, so do not
use it for release screenshots.
:::

- [x] Game title
- [ ] One-line description
- [ ] Korean description
- [ ] English description
- [ ] Controls (floating move stick · bottom-right dash button · auto attack)
- [ ] Feature intro
- [ ] 9 screenshots — **2424 × 1080 device landscape captures**
- [ ] Cover image 630 × 500
- [ ] Credits
- [ ] Mark supported platforms as **Android** and mark the APK file as
      `Android`
- [ ] Check "This file will be downloaded on Android"
- [ ] Minimum requirements (Android 7.0+ / arm64-v8a — template minSdk 24)
- [ ] APK filename includes the version (`MoonlitBeacon-2.1.0.apk`)
- [ ] 2.1.0 release notes
- [ ] How to report bugs
- [ ] Test first as `Restricted` or private, then switch to Public

## 10. After release

- [ ] Install the APK downloaded from itch.io on a **wiped device** and run
- [ ] Wrote "unknown sources" install instructions on the download page
- [ ] `git tag release-2.1.0` and attach final products to a GitHub Release
- [ ] Insert the final video ID in the Lesson 16 notes on the docs site

## 1.0.2 submit record (2026-08-04)

| | |
| --- | --- |
| Google Play | production `PUBLISHED` — review passed, official name/icon/everyone rating confirmed (versionCode 4) |
| App Store | `WAITING_FOR_REVIEW` — build 4, review submission `27d8168f`, 8 items (version + 7 IAPs) |
| IAP | Play 7 ACTIVE · 173 regions (China excluded), App Store 7 included in review |
| Device verification | Pixel 10 real-money purchase and grant confirmed for all 7 on the 1.0.2 production build. IAPKit verify precedes every purchase — code cannot grant or finish without verify success. Color-pack unlock/select confirmed |
| Submit assets | committed to `stores/google-play` · `stores/app-store` (byte-match vs builds originals verified) |

## 1.0.2 resubmit prep record (2026-08-07)

| | |
| --- | --- |
| Google Play | production versionCode 11(1.0.2) uploaded at 100% rollout and submitted for review with 5-locale release notes. Play Console state is `Changes in review` with automatic pre-review in progress |
| Android consumables | `continue_coin` / `_5` / `_10` test orders succeeded. Displayed prices ₩700 / ₩2,800 / ₩5,000, balance 21 → 22 → 27 → 37, all three orders native-consumed |
| IAPKit | three new orders verified first as `Valid / Ready to consume`, then 6 minutes later converged to `Invalid / Consumed`. No 429, `REPEATED_FAILURE`, or duplicate grants |
| App Store | physical iPad 1.0.2(5) confirmed `continue_coin_5` / `continue_coin_10` real-money purchase, grant, persist across restart, and IAPKit verify. ASC 2 products registered. build 6 and 10 IAPs (3 consumables + 7 non-consumables) submitted together as review submission `bab9ff97-f20d-4664-90d0-7864f9ade034`, `WAITING_FOR_REVIEW`. Existing marketing and existing IAP images kept; only the 2 new coin review images added |
| Full check | code, IAP, store metadata, Android/iOS build, docs checks passed. Existing screens did not change, so fingerprint/provenance failure alone did not trigger a full recapture |

## 2.1.0 submit prep record (2026-08-26)

| | |
| --- | --- |
| Source version | app 2.1.0 · Android versionCode 14 · iOS build 9 aligned |
| Play | beacon safe-light/overcharge, two-effect resonance, cash-out/continue after Guardian loot implemented. Full regression, 5 languages, and device confirmation needed before external store submit |
| Analytics | anonymous queue that stores only allowed events after explicit consent, plus Firestore export reporting tool prepared. No 2.0 event baseline or 2.1 live numbers |
| Remaining release gates | privacy notices and store labels, remote deploy of Firestore rules/indexes/TTL, release `firebase.cfg`, Android/iOS on-device network verification. Analytics-enabled submit forbidden until done |

## 2.1.0 store reflection (2026-09-04 console)

| | |
| --- | --- |
| App Store | **2.1.0 Ready for Distribution** — live |
| Google Play | **2.1.0(14) live (2026-09-04)** — promote, review submit, and pass all the same day |
| Remaining | none. **Both stores matched at 2.1.0** |

The console notice is "Your app update has been published", the overview
`Last published` changed from 27 August 2026 to **4 September**, and
`Changes in review` is empty.
Same-day pass, as with 2.0.0.

The 8-cycle victory screen and off-map endless stretch now go to users on
both sides.

### Play track actual state (2026-09-04 Publisher API)

Track state at query time:

| Track | versionCode | State |
| --- | ---: | --- |
| production | 12 | completed — Moonlit Beacon 2.0.0 |
| internal | **14** | completed — Moonlit Beacon 2.1.0 |

Uploaded bundles: 1, 3, 4, 8, 9, 10, 11, 12, 14

**`--apply` was already done.** 2.1.0(14) had been committed to internal on
8/27, and a retry upload without knowing that hit 403. Remaining were only
`--promote-production` and `--submit-production-review`, and those two do not
touch AAB, listings, images, or products, so **there is no store-screenshot
reupload.**

The same day both commands were run, production became 14, and it was sent
to review with 5-language release notes. Right after promotion lifecycle was
`NOT_SENT_FOR_REVIEW`; after review submit the overview became `Changes in
review`. **Promote and stop, and nothing enters review — the two commands
are a pair.**

:::danger Do not read Play 403 PERMISSION_DENIED as a permission problem
Re-uploading an already-used versionCode, Google answers like this.

```json
{"error":{"code":403,"message":"Version code 14 has already been used.",
 "status":"PERMISSION_DENIED"}}
```

`apply-play-release` keeps only the response `status` and `reason` and drops
`message`, so the screen shows only `HTTP 403 PERMISSION_DENIED`. Suspecting
service-account permission from that alone wastes time — Play Console app
permissions (production release, test-track release) were actually fine, and
the account was `active · no expiry`.

The way to split the cause is **fetch the original `message` yourself**.
Get a token as the service account and reproduce `edits.insert` →
`/upload/...` session → byte PUT, and the body comes back as-is. Delete the
diagnostic edit with `DELETE`.

The same account's `inappproducts.list` separately returns `"Please migrate
to the new publishing API."` You hit this wall again when using product
sync (`--include-products`).
:::

## 3.0.0 prep record (2026-09-30)

| | |
| --- | --- |
| Source version | app 3.0.0 · Android versionCode 15 · iOS build 10 aligned (`config/version`, `version/code`, `application/version`) |
| Since 2.1.0 (player terms) | new UI kit with combat-readable HUD, result Depth caption, Wave wording and whole shop blurbs; Lantern Hollow road home with Nari, kettle, three acts plus epilogue, six place memories, discovery guard, pause objective, three endings and 40-entry chronicle; night re-lit with all mobs, guardians and heroes redrawn; expedition to six places through forked gates from cycle 2, with three new guardians and mutations; endless stretch past cycle 8 with Depth, omens, Trials and nine skills; volley-data coral/mint markers plus slow readable bullets |
| Checks run (this copy snapshot) | hygiene pass (1845 tracked); store-graphics pass (8 IAP artworks deterministic); assets pass; locale node half 557 translations · 478 keys in use, Godot half translation load confirmed for 5 locales; store-metadata pass (10 app · 100 IAP rows) with Node tests 8/8. Full regression and device not run in this copy; registry lists 48 entries. Director road-home checks pass (951/135/55/331/695/221, mutation 4 failures restored); desktop diagnostic observed Promise/kettle/ribbon/joystick/objective with debug controls, not mobile verification |
| Budgets (dated comparison only) | build log: arena 1176 of 1200 nodes; bolts 24, marks 8; soak seed 7: lifetime 25 s to 28 s, kills/min 33 then 19, level 75 at cycle 14; gauntlet 168 fights 89% won 1.4 hits/fight. Director same-machine diagnostics: gaunt_one 18 fights 16 won (88.9%) 1.17 hits/fight peak 62 zero stuck (cyclical pairing); mode 4 runs settled after one fight 41.6 s; story_nat 12 runs 61.05 min 0.753 hits/min 46.47 scattered/min 26.08% weaving peak 73 six fights zero stuck (different seed/loop, not final source; combat unchanged after deferred-strip cleanup). Automated only, no human difficulty verdict |
| Store images | six hero IAP images regenerated (`notes/release/store-assets/iap/hero-*-512.png`); marketing proofs stale after redrawn art, place motifs and UI, reported, nothing uploaded; no recapture authorized in this run |
| Release gates left | analytics gate unchanged from 2.1.0: collection stays off until the protected ingest path, privacy labels, Firestore rules/indexes/TTL deploy and release `firebase.cfg` are done; `firestore.rules` is committed on the feature branch and not deployed [user]. Store console steps (listings, review submit) [user]. iPad capture needs a sudo RSD tunnel started by the user [user]; the capture run itself [director] |
| Deliberately not done | result Depth/Wave/shop/road/window done, rank seal still future; marketing screenshots and redrawn-character imagery wait on the user's word; echo-of-ring picture may show spokes the 24-bolt cap trims (safe side); no player-feel verdict yet, bot and soak numbers only; title keeps its own atmosphere without the grade |
| Road home (accepted) | Lantern Hollow with Nari's signal and kettle; three acts plus epilogue over cycles 1/3/6/9; six place memories with discovery guard; pause objective; Wave-8 homecoming only (early return keeps lamp waiting); 40-entry chronicle; per-hero voices. Main arc runs on cycles alone, no terrain required |
| This continuation | PR preparation, not a store submission: merge readiness is repo checks only. Recapture, uploads, Firestore deploy, signed builds, review and tag are later operations — not done, not required to merge. 3.0.0 not live, submitted, tagged or merged. Snapshot 2026-09-30 per director continuity: caption 010b locally accepted and committed (71 gate / 24 quit / 248 staging); director verified 71/248/951/50 with clearance mutation failing nine assertions; brief 015 build-log reconciliation and full final verify/build remain pending |

Fuller record: [release-3.0.0.md](../plans/release-3.0.0.md).

## 5.0.0 submit record (2026-12-24)

| | |
| --- | --- |
| App Store | 5.0.0 build 19, review submission `58f37b38-13f5-42d5-8f2f-908df527be02`, `WAITING_FOR_REVIEW`, one item (the version), released automatically after approval. The 10 products stay approved and were not touched |
| Google Play | 5.0.0 versionCode 23, uploaded to internal, then promoted to production at 100% (`completed`) on 2026-12-24 and handed to Google review. New full descriptions and release notes in 5 languages |
| Play images | 90 pictures replaced and read back by checksum, committed to `stores/google-play`. There is no 7-inch capture of 5.0.0: that slot carries the phone pictures (same 1920×1080). The 10-inch ones are the 2732×2048 captures on the hanji mount. Icon, feature graphic and product pictures were not touched |
| Play check | the APKs cut from the submitted bundle were installed fresh on the Android 34 emulator: guest entry offline, start of a night, walking, dash and fighting without an error. Not checked: an install from Play itself, a real purchase |
| Known in 5.0.0 | the first launch after an install prepares its shaders on a still picture: about 20 s on a Pixel 2, and about 20 s again on the first night. The first hint still says "follow the light on the ground", which is gone |
| Source | the build was archived from commit `869cdaf` |
| Store images | 60 new pictures (6 screens, 5 languages, iPhone 6.5 and iPad 13) on a hanji mount, committed to `stores/app-store`. Both sizes were shot on the Android emulator. The product review pictures on the store are the old ones |
| Checks | 88 game checks and 37 others passed on the submitted source. Apple's validation passed with no errors. The store pictures were read back by checksum |
| Found on the way | a start of a night could lock up on a black screen: 3 of 24 starts on a busy Mac. Build 18 had it. After the fix 72 starts finished; `scripts/lib/worker-load.test.mjs` refuses the pattern |
| Tools | do not archive iOS while the store pictures are being made: the archive changes `export_presets.cfg` for a moment and the picture check then refuses good captures. Move the old `builds/shots/store-platform/android/ten-inch-tablet` away before a tablet capture, or it stops at the last step |

## 5.0.1 release record (2026-12-24)

| | |
| --- | --- |
| Why | the two rows under "Known in 5.0.0": the first launch after an install stood still, and the first hint named a light on the ground that is gone |
| What changed | 28 stage shaders became 12 and work out their own light; `FirstFires` makes them one to a frame behind the opening picture and lights a beacon for each. `TUTORIAL_MOVE` sends the player to the small map, in 5 languages |
| Pixel 2, app data cleared, release build | longest stop once the game's scripts are loaded: 11.2 s before, 1.3 s after. Title shown at 21 s before, 19.5 s after, with beacons lighting from 8.5 s on. First night after that: one stop of 1.8 s behind the picture (a debug build of 5.0.0 stopped for 11.9 s) |
| Still there | about 7 s of opening picture at every start on the Pixel 2 while scripts load. Same as in 5.0.0 |
| Look | six places, title and hero panel compared before and after: mean difference at most 1.2 of 255 |
| Versions | Android versionCode 24, iOS build 20, both built from commit `2574aef` |
| Google Play | uploaded to internal, then promoted to production at 100% (`completed`) and handed to Google review. Notes in 5 languages, pictures not touched |
| App Store | 5.0.0 build 19 was approved and went live the same day. 5.0.1 build 20: review submission `6543a439-56e6-4e80-b406-88a8cae4630c`, one item (the version), approved and live on Dec 24, 2026. Texts and 60 pictures carried over from 5.0.0 |
| Play check | the APK cut from the submitted bundle, installed fresh on the Android 34 emulator with the network off: beacons, title, guest entry, first night, a gift card and walking, without a script error |
| iOS check | after the submission, the project of build 20 (same game data by checksum) was run on an Apple Silicon Mac as an iPhone app: beacons on the first start, title, none on the second start. A copy that walks in on its own showed the first night, shots and the gift cards |
| Not checked | a real iPhone or iPad: none was reachable. So no speed, touch or purchase check there |
| Store pictures | not taken again: the look is unchanged. `pnpm check:store-screenshots` reports them as stale because the source changed |

## 5.1.0 release record (2026-12-26)

| | |
| --- | --- |
| Why | ten rounds of play showed beacons and detours hidden behind trees, no arrow to a guardian above the screen, and a raid shouted where nobody was; and nobody could say where players stop |
| What changed | trees no longer hide beacons and detours; an arrow points at a guardian off the screen; each place has its own line when a raid arrives; the skip button is translated. The game asks once, at the first start, whether it may send play statistics |
| Versions | Android versionCode 25, iOS build 21, both built from commit `16bf61f` |
| Google Play | Data safety: App interactions added (collected, not shared, optional, Analytics), Analytics added to Other actions. Production release at 100% in all targeted countries, notes in 5 languages. Both sent for review. Done on the web page, because `gplay` refuses production by design. Two warnings without effect: no deobfuscation file, no native symbols |
| App Store | build 21 `VALID`; version 5.1.0 submitted 2026-12-26T12:40:29Z, submission `95218c28-2486-445e-bc68-c6727ae09a1a`, one item, released by itself after approval. Notes in 5 languages, 60 pictures carried over |
| How it was submitted | `app-store-release.mjs --reuse-committed-gallery` could not run on this Mac: the capture report it compares with lies on the earlier machine. The report was not replaced by a made-up one. A small one-off script created the version, wrote the notes and submitted, with the same App Store client; no picture was touched |
| Checks | `verify-fast` 126 checks, none failed; a run on the Android emulator |
| Not checked | a real phone, sign-in, purchases, the iOS build running |
| Store answers | App Store, 2026-12-26: Product Interaction also for Analytics; age rating, shared location and dating: No (stays 13+, Korea 12+); China mainland, security assessment and AI content services: No. The game is not sold in China mainland and has no chat, location or AI generation. Look at these again if one of them changes |
| Statistics server | Open since 2026-12-26 (`notes/release/analytics-launch.md`) |

## 5.2.0 release record (2026-12-29)

| | |
| --- | --- |
| Why | the user wanted fewer, larger releases, pieces around the hero that fight instead of only circling, and a finisher thrown by hand |
| What changed | circling pieces strike and are spent on enemies nearby; a finisher button that needs six pieces; six finishers, grander for a dearer hero; no empty wait in a new place; the corner boxes thin out when the hero walks under them |
| Versions | Android versionCode 26, iOS build 22, both built from the tree of the first commit of `main` |
| Balance | bot runs with the same seeds on 5.1.0 and 5.2.0, first and third night, six heroes, 12 runs each: levels 6.6 and 6.8 a minute, kills 108.5 and 113.1, hits 0.7 and 0.5, finishers 2.9 and 2.0. One run of 12 ended in a fall, none before |
| Checks | 27 played rounds; `verify-fast` 126 checks, none failed; Apple's validation without errors |
| Play check | the APK cut from the submitted bundle, on the Android 35 emulator without network: title, guest entry, first night, dash, gift cards, continuing after a restart, and the finisher (grey at five pieces, lit at six, empty after the throw) |
| Not checked | a real phone, touch, sound, sign-in, purchases, the iOS build running |
| Google Play | uploaded to internal, then promoted to production at 100% in all targeted countries on the web page; handed to Google review on Dec 29 together with the five descriptions that name the second button. Two warnings without effect, as before |
| App Store | build 22 `VALID`. 5.1.0 was still waiting for review and was withdrawn; the same version record became 5.2.0 with new names, subtitles, keywords, descriptions and notes in 5 languages. Submitted 2026-12-28T22:45:12Z, submission `1f43b457-211f-4be2-be3a-d18e75995786`, one item, released by itself after approval. 5.1.0 was never public there |
| Store pictures | not taken again: 100 pictures and 10 previews carried over and read back as complete. The descriptions name the finisher button, the pictures do not show it |

## 5.3.0 release record (2026-12-29)

| | |
| --- | --- |
| Why | players: gift cards opened twice, the way was hard to find, pick-ups were small and missed, a save lost the place, levels rose too fast, the battery went down fast, the icon was poor |
| What changed | gifts further apart and never twice; the next place blinks on the small map and the first night explains it; bigger pick-ups that count from the drawn body; a level for each hero; a save brings back the exact place; drawing is capped by `Thrift`; a crescent moon with the beacon's fire as icon, also for themed icons |
| Versions | Android versionCode 29, iOS build 25. Both built from `5bf40bc`, whose tree is `main` at `b54ab6f`. 28 and 24 carried the first new icon, a rendered Warden the user turned down; they never left internal testing and App Store Connect |
| Found on the way | Android's themed icons showed Godot's robot, because no one-colour icon was set. A coin paid to stand up again was refused on the second tap when the first save had failed; a slow CI machine showed it. Both have a check now |
| Checks | `verify-fast` 128 checks, none failed; CI green on the merged commit; Apple's validation without errors |
| Play check | the icon in the app drawer of the Android 34 emulator, from an earlier build of 29 with the same icon files. The game data inside the uploaded bundle was run on a Mac up to the title, without script errors |
| Not checked | the final build on a phone or emulator (the shared emulator was in use), battery on a phone, touch, sound, sign-in, purchases, the iOS build running |
| Google Play | uploaded to internal, then promoted to production at 100% with `gplay`; icon and the five full descriptions replaced the same day. Run its listing calls one after the other: two at once cut each other's edit off, and the reading comes back empty |
| App Store | build 25 `VALID`. 5.2.0 was still waiting for review and was withdrawn; the same version record became 5.3.0 with new descriptions and notes in 5 languages. Submitted 2026-12-29T08:53:20Z, submission `8a06d356-28a0-4015-827c-e06ea5ae4c9b`, one item, released by itself after approval. 5.1.0 and 5.2.0 were never public there |
| Store pictures | not taken again: 20 in each language, read back as complete. As in 5.2.0, they do not show the finisher button |
| Support pages | deployed with the new icon; start page, privacy, Terms and support opened |

## 5.3.1 release record (2026-12-30)

| | |
| --- | --- |
| Why | players: the battery goes down fast, also after 5.3.0; the user asked for a smaller download with it |
| What changed | the floor is worked out once when a place opens, every paint grades its own colour instead of a copy of the whole screen, pictures and fonts are packed smaller. Nothing looks or plays differently |
| Versions | Android versionCode 30, iOS build 26, built from the branch of PR #23, `main` at `b546aa6` |
| Measured | iPhone 13 mini, Power Profiler, old and new in turn: graphics chip 3.7 to 3.0, about a fifth less; processor the same. Android package 112.5 to 85.4 MB, iOS file 94.8 MB |
| Checks | `verify-fast` 129 checks; the one that failed had run beside a second build of the same pages and passes alone. CI green on the merged commit; Apple's validation without errors |
| Play check | the game data inside the uploaded bundle run on a Mac up to the title; a night of the same code on the Android 34 emulator and on the iPhone, from test builds under another name |
| Not checked | battery on an Android phone (none attached), touch, sound, sign-in, purchases |
| Google Play | uploaded to internal, then promoted to production at 100% with `gplay` on 2026-12-30 |
| App Store | build 26 `VALID`. 5.3.0 was still waiting for review and was withdrawn; the same version record became 5.3.1 with new notes in 5 languages, read back as equal. Submitted 2026-12-29T19:34:41Z, submission `57b2a37c-3fa1-4b8d-be79-bef4be058263`, one item, released by itself after approval. 5.1.0 to 5.3.0 were never public there |
| Store pictures | not taken again; the screens look the same |
| Support pages | deployed on 2026-12-30 with the new version in the footer; start page, privacy, Terms and support opened |

## 5.4.0 again, build 29 and versionCode 33 (2026-12-31)

| | |
| --- | --- |
| Why | a gift card had to be tapped twice; the small chests were finished; the user wanted both in 5.4.0 and not in a 5.4.1 |
| What changed | a tap of any finger takes a card while the thumb steers (`FingerButtons`); a card still owed after a guardian waits for the next cycle; small treasure chests |
| Versions | Android versionCode 33, iOS build 29, both built from `37f1af5`, which is the commit on `main` |
| Checks | `verify-fast` 133 checks, none failed; CI and Android packages green on `37f1af5`; Apple's validation without errors; the data inside the bundle starts on a Mac without an error |
| On phones | test copies under other names. iPhone 13 mini: a second finger takes a card while the first stays down, all seven kinds of chest at 60 frames a second, the keyboard of the name form comes once and stays. Pixel 2 with Android 11: single taps through `adb` and the second finger take cards, a name was typed and accepted, chests at 44 to 59 frames a second in a debug build |
| Known | on Android 11 the very first tap after the app starts only brings up the system's buttons. It never reaches the game |
| Not checked | the store builds themselves on a phone, sign-in, purchases, sound |
| Google Play | 33 to internal, then production at 100% with `gplay` on 2026-12-31, read back as `completed`. It replaces 32 |
| App Store | the waiting submission of build 28 was withdrawn once build 29 was `VALID` (about half an hour after the upload; Apple answered 404 once while the old one was being canceled, and going on from a fresh read worked). Same version record, texts in 5 languages read back as equal. Submitted 2026-12-30T20:12:10Z, submission `1279ff6a-c521-4ea9-a951-3e11734d964b`, released by itself after approval |
| Store pictures | not taken again: 20 in each language, read back as complete |

## 5.4.0 release record (2026-12-31)

| | |
| --- | --- |
| Why | players started without understanding the game; a hero hardly attacked a guardian from the sixth round on; "one more round" on the result screen erased the saved run; on many phones a name could not be typed, because the keyboard closed each time |
| What changed | the first night explains each thing once, on a paused slip, and the pause keeps them to read again; circling pieces are used up on contact and saved for the finisher; heroes keep attacking a guardian; a saved run stays; the name form never closes the keyboard and is one row high above it |
| Versions | Android versionCode 32, iOS build 28, both built from `ed5594d`, which is the commit on `main`. 31 and 27 had no keyboard fix; 31 only reached internal testing, 27 only App Store Connect |
| Keyboard | Google's keyboard on the Android 34 emulator takes 775 of 1080 pixels lying down. With the old form the button lay under it, which is where the old code closed it. With the new one five letters were typed and the button was tapped. The emulator ignores the engine's own calls to open and close a keyboard, because it counts as having one, so the test build opened it through Android and the closing itself was not seen, only its cause |
| Checks | `verify-fast` 131 checks, none failed; CI green on the merged commit; Apple's validation without errors |
| Play check | the game data inside the uploaded bundle run on a Mac without script errors; the name form on the emulator from a test build under another name |
| Not checked | the final build on a phone (none attached), the keyboard on an iPhone, touch, sound, sign-in, purchases |
| Google Play | uploaded to internal, then promoted to production at 100% with `gplay` on 2026-12-31. The internal upload answered with error 503 and had gone through all the same: read back with `inspect` before trying again |
| App Store | build 28 `VALID` after 18 minutes, 27 after 34. 5.3.1 was still waiting for review and was withdrawn only then; the same version record became 5.4.0 with new notes in 5 languages, read back as equal. Submitted 2026-12-30T16:36:12Z, submission `78faf04f-baad-454d-abf9-d558e0423b5d`, one item, released by itself after approval. 5.1.0 to 5.3.1 were never public there |
| Store pictures | not taken again: 20 in each language, read back as complete |
| Support pages | deployed on 2026-12-31 with the new version in the footer; all 48 pages opened, and privacy, Terms and support in the five languages |
