# Growth ledger

Current strategy: strategy.md. Structured evidence: state.json. Tracker: #1.
Preserved Sep 18 history: archive-20260918.md. Its old conclusions and permissions
are not authoritative over the current user instructions or newer observations.

## 2026-09-22 — Strategy round and first-play verification

### Repository and continuity

- Main is `f4b283f` after merging the CI fix, growth monitoring, and the MCP
  untrack. CI and Android packages both success on the push. Remote still
  reports **private**.
- `fix/ci-pnpm-version-conflict` deleted (merged, no unique content).
  `chore/growth-monitoring` deleted with its managed worktree (merged via
  `f66077a`; worktree was clean). `private/pre-public-full` deleted at the
  user's explicit request with no backup: its three campaign drafts survive
  only as described in the archive. Strategy no longer references them as
  live files.
- This round works on `feat/first-play-and-growth`, pushed as PR #2, unmerged.
  Loop-review runs before any merge decision.

### Device playtest (main build, Pixel_10 emulator, software GL 1–20fps)

- Covered: boot, title, tap-to-start, intro dialogue (2 lines), objective
  teach, swipe move, auto-attack, chains, embers, missile hints, six
  level-ups with evolution picks, Moon Dance T1 completion, three deaths,
  result count-up with grade and shards, three retries, debug beacon plus
  Blue Dawn brightening, tutorial announces (move, dash, beacon, embers).
- Checked and cleared: result tappability (known prior block, works),
  missile-core timer during modals (tree pause freezes it, correct), a
  suspected "cooldwon" typo (font misread; CSV, engine-loaded value, and 4x
  magnification all read "cooldown").
- Shipped: title-to-arena transition veil with threaded load. The load hung
  on dead black with no feedback; the load now overlaps the flare and the
  veil covers only the leftover. Fast devices see no change. Regression test
  `test_title_transition` (11 cases) plus device tap-to-arena pass.
- Recorded, not acted on: three unassisted runs ended under 25s with zero
  beacons. Confounded by emulator lag and tester skill; tuning waits on
  funnel telemetry (G10). Follow-ups noted in strategy, none implemented.

### Strategy and state

- Diagnosis: top of funnel is the binding constraint (3 acquisitions/28d, 1
  iOS download); all rates are noise. KR focus stays provisional (observed
  traffic is Browse/India). Geo-agnostic until data says otherwise.
- **G13 done:** itch.io launch approval package (P1). Staged Sep 17 set must
  be re-verified against a fresh build; upload and public switch stay
  user-side. UTM attribution, 7-day read, stop rule included.
- **G14 done:** E02 design. Starts after the E03 verdict; runs only on
  channels actually live; decision moved Oct 2 → Oct 9. Queued, not launched.
- P2 (YouTube public switch), P3 (recruitment without community posts), P4
  (course deploy dependency) prepared as yes/no packages in strategy.md.
- E03 unchanged and still the only running experiment. Budget still 0 KRW.
  No ads, posts, uploads, or telemetry activation in this round.

## 2026-09-21 — Monday review and operating-memory repair

### Repository and continuity

- Preserved clean primary checkout `fix/ci-pnpm-version-conflict` at `536a547`.
  Fetched origin/main successfully: `10d31c0`, primary checkout 1 ahead / 0 behind.
- Main now has a single public-release preparation commit; remote API still reports
  **private**. The move removed CLAUDE.md, grow skill, strategy/state/ledger and
  growth:report. The requested command failed as missing before repair. #44 returned 404.
- Existing replacement **#1** was found and read; no new issue created. Its text
  lagged the Sep 18 preserved log. Old local growth commit `1380e68` is unavailable
  in this repository. Prior conversation reports are not recreated as new measurements.
- Read grow and growth-log from `private/pre-public-full` (`d74380b`). Preserved the
  latter verbatim under a provenance header. Isolated current-main-based work on
  `chore/growth-monitoring`; no merge of the old private history, no change to the CI branch.
- Rebuilt source-managed state/report/grow workflow using AGENTS.md and current #1.
  The report is a reader/validator, not a console collector. Failures and observations
  have separate dates. Schema 2 identifies reconstruction instead of pretending
  byte-for-byte restoration of the lost schema 1 files.

### Direct observations (all read today)

- Play Grow **Aug 23–Sep 19**, all countries / device: impressions **about 1.14K**
  (UI `1.14천`, exact count unavailable), acquisition events **3**, displayed first
  opens **1**, monthly active devices **4**, D7 **Data unavailable**.
- The acquisition table contains only **Sep 8: 1; Sep 9: 2**, all Browse. These are
  the same dates seen in the Sep 14 conversation; no new acquisition date appears
  through Sep 19. The lower 28-day total is not evidence of churn or negative new installs.
- Completed **Sep 7–13** week: Browse acquisition events **3**. Country table:
  all countries Sep 8=1/Sep 9=2; India Sep 9=2 and Sep 8=`-`. No KR value.
  Do not guess the country of the remaining event or read `-` as zero.
- First-open detail for that week shows **Sep 9: all 1, India 1**, with an explicit
  provider warning: **some first-open device data is currently unavailable**.
  This invalidates an unqualified activation baseline. No 1/3 activation claim.
  The latest Grow end Sep 19 means Sep 14–20 is still incomplete.
- Play listing top **Aug 20–Sep 16**: visitors **31**, unique install clicks **3**,
  UI rounded click rate **10%**. The separate default row is **48 / 6.3%**, row
  window unconfirmed. Top window ends before the video publication; no post-video result.
- Play reviews all-time **2008-10-01–Sep 21**: ratings with reviews **0**, users **0**.
  Vitals **Aug 24–Sep 21**, all categories / user-perceived filter removed / unarchived:
  no issue rows; update label Sunday 9:00 PM. Crash and ANR rates/denominators missing.
- ASC login works again. **Aug 21–Sep 19 UTC**: total impressions **145**, product-page
  views **13**, first-time downloads **1**, on **Sep 17**. Downloads were previously
  unavailable in this thread; do not infer the change from an assumed historical zero.
  Sep 19 selected / Opt-in Only retention remains **Not Enough Data**.
- Exact URLs, filters and limitations are in the 10 new snapshots. No past observation
  date was refreshed and no failed login state was copied forward as today's outcome.

### Verdicts and completed action

- **E01: not_run**, original Sep 21 decision date. No recruitment/publication proof.
  This is an execution miss, not failure of the first-beacon hypothesis. E02 remains queued.
- Preserved Sep 18 addendum says YouTube master was public 22:39–22:59 UTC on Sep 17,
  then reverted unlisted. **H3 public distribution: inconclusive / clock canceled**;
  Sep 25 seven-day read is void. Do not repeat the archive's contradictory never-public
  or still-running statements. Studio visibility was not freshly inspected this round.
- Existing trailer files were found in the primary checkout: EN 21,154,719 bytes,
  KO 20,598,919, Play-specific master 26,668,378. Creation/visual-check evidence is
  attributed to the Sep 17 archive, not a new review or capture today.
- **G12 completed:** video-measurement.md. The currently-published default listing
  contains `2JeLS582sRA`, and publishing overview shows latest publish Sep 18.
  E03 observes this already-shipped listing change; Sep 21 is our first direct
  confirmation/enrollment, not a claimed publication timestamp. Only E03 is running.
- Defined matched pre-week Sep 7–13, transition Sep 14–20 excluded, conservative
  after-week Sep 21–27, and Oct 2 verdict. Keep top listing clicks/visitors together,
  source/country mix separate, first-open outage explicit, no causal winner or ad scaling.
  Fixed pre-week listing click/visitor baseline is still to collect on Sep 24.
- G03 remains overdue (KR and D1), G06 blocked (external approval), G09 and G10 due
  today and incomplete. Original dates retained. G07 is no longer falsely labeled
  unproduced. This round prioritized operating continuity and existing-video measurement
  over implementing a server from a missing design artifact.

### Validation and next run

- Growth structure validation, growth regression tests (7), skill sync tests (4)
  and byte-identical mirror check passed. Tests cover failure/observation separation,
  invalid dates, false zeros, overdue work, no-launch verdicts, single active experiment,
  completion proof, budget approval and provider warning preservation.
- Heartbeat `automation` was updated through the scheduling tool, preserving ACTIVE,
  the same thread and Monday/Thursday 10:00 cadence. It now points to the managed
  growth worktree, AGENTS.md and tracker #1. Sep 19 completion is not evidenced; no
  successful run is invented. Next **Sep 24**, E03/monthly decision **Oct 2**.
- Local operations and measurement documents only: no game changes, telemetry
  activation, screenshot capture, store mutation, outbound promotion, paid spend or push.
  No app redeployment is needed for these changes.

- Final checks: saved heartbeat target/cadence/thread re-read successfully; existing #1
  updated and re-fetched body matched exactly. G11 completed. Repository hygiene and
  diff checks passed. The primary checkout was preserved; source commit stays local.

## 2026-09-26 round (PR #3, merged da0e0db)

- English course-clip reshoot shipped: 33 clips + 32 posters, Lesson 15-16
  staged via Movie Maker, 3 prose notes where the final game differs.
  `pnpm verify` exit 0; review-self loop ran 5 rounds, last two clean.
- Course site dependency (strategy P4) closed: repo API visibility PUBLIC
  verified Sep 26, Pages deploy workflow success, 16/16 lesson pages and
  70/70 media assets HTTP 200 by direct fetch. E02 still needs tracked
  store links on the course pages for attribution.
- Sep 24 scheduled review was missed (no successful heartbeat run evidenced;
  none invented). Next review Sep 28. Overdue items carried unchanged:
  G03/G09/G10 ready-overdue, G06 blocked on recruitment approval, E01
  not_run. E03 running, decision Oct 2. Budget stays 0 KRW.
- Tracker #1 body updated with this round; "API reports private" corrected.

## 2026-10-13 round — Course first-play preparation (no launch)

- Prepared the P3(c) course-reader recruitment package: `/first-play`
  invitation page (store links, optional email draft, consent terms, no
  forms/trackers/storage), homepage `Play the current game` section with
  `utm_source=moonlit_course / utm_medium=referral /
  utm_campaign=course_first_play_20261013` on the Play link and a plain
  App Store link, moderator protocol with an empty P01–P05 template, and
  the E02-course measurement contract (seven complete days, exact identity,
  >=100 listing visitors for a quantitative read, iOS unmeasured).
- State: **G15 done** (preparation with file evidence); **E01b** and
  **E02-course** queued with null launch timestamp/proof and no clock.
  E01/E02/H3/E03 entries untouched. Participants completed: 0.
- No publication, no messages to testers, no console reads, no spend.
  Budget stays 0 KRW. Missed Sep 24 / Sep 28 reviews and overdue
  G03/G09/G10, blocked G06 stay on the record unchanged.
- `growth:check`, `test:growth` (7), and `test:hosting` (26, incl. 5 new
  canonical-route and entry-identity regressions) pass. Docs/hosting builds
  could not run here (no node_modules, installs banned); the director runs
  them before any hosting-only deploy.

## 2026-10-13 round 3 — Practice foundation checks (no launch)

- Round 3 found root `node_modules` present, so the round-2 "could not run"
  line above is superseded: `docs:build`, `check:docs`, `hosting:build`,
  and `hosting:check` all pass here (one Docusaurus broken-anchor warning
  for `/course` -> `/#play-the-current-game`, verified working in built
  HTML: the target `id` is a TSX section the static checker cannot see).
- `course:create`/`course:verify` added for Lessons 1–8 reference
  checkpoints; `test:course` (7) and `course-verify` (8/8 import/boot)
  pass. No participants, no publication, no spend. Budget stays 0 KRW.

## 2026-10-13 rounds 6-7 — Publication-readiness reconciliation (no launch)

- **E03 verdict (late): inconclusive.** No verified verdict exists by the
  original Oct 2 decision deadline (deadline missed). A matched after-week
  was read on Oct 13; sparse observational data cannot establish a
  listing-video effect. Original deadline and Sep 21 enrollment stay on the
  record. Nothing is running now. (Counts stay out of this ledger.)
- **E02: not_run, original Oct 9 deadline retained.** Neither P1 nor P2 was
  live, and Oct 9 passed with no verified launch. It is not an exposure to
  revive silently. The course channel is the separate E04 program, not E02.
- **E04 queued** (single coordinated experiment, supersedes the E01b/E02-course
  scaffolding): attributed Play read plus five manual sessions under one
  identity, null launch timestamp/proof, no clock, decision due Nov 13.
  P3 destination is the user-picked course readers; invitation page, homepage
  Play section, protocol template, and measurement contract are prepared,
  none scheduled, participants completed: 0. Bookings confirmed separately.
- Measurement: Play exposes source + campaign, not medium — matching uses
  `source=moonlit_course` / `campaign=course_first_play_20261013`;
  `utm_medium=referral` stays URL annotation only. Attributed listing
  visitors/install clicks are primary; global Grow acquisitions/first opens
  are context. First-open outage warning scoped to the Sep 21 observation,
  not re-verified Oct 13. No causal verdict or activation division.
- Public listing scope (listing facts only, not session evidence): Apple
  lookup returned 4.0.1 for KR and US, released 2026-10-08T18:35:39Z; Play
  package page showed 4.0.1 with an Oct 8 update date. Installed version is
  recorded during each agreed session. No new private counts or console
  URLs; historical snapshots/attempts byte-identical.
- Practice scope citable after independent runs: full `course:verify` 16/16
  on official 4.7.1 and 16/16 on 4.7.2 (desktop/headless reference checks,
  Oct 13) — not phone, export, sign-in, volunteer, or future-version proof.
- Next planned review Oct 15 is a plan, not a saved automation. Tracker
  stays #1. Budget stays 0 KRW. `growth:check`, `test:growth` (7) pass;
  docs/hosting/skills/hygiene/diff checks in the implementer report.

## 2026-10-13 — Verified course publication, E04 running

- PR #14 merged into main as `0b88971` at 2026-10-13T09:03:07Z (reviewed
  head `c885995`, all four CI checks successful; two independent clean
  self-review rounds). Director-built combined Hosting release: 49 care +
  146 docs files, 28 docs pages, 2179 local / 447 outbound links;
  hosting-only deploy, 195 files, release complete, exit 0. No other
  Firebase service was deployed.
- Verified public publication observed 2026-10-13T09:10:47.475Z
  (Asia/Seoul 18:10:47.475) — the first verified publication
  observation, not a claimed upload timestamp or first visit. All 195
  deployed files HTTP 200 matching reviewed local bytes; six clean
  routes 200/no NUL, missing route 404; all 131 complete source links
  resolve on main (122 unique files 200, bytes match). Full proof:
  [course-publication-20261013.md](course-publication-20261013.md).
- **E04 running** (single running program, started 2026-10-13, decision
  due Nov 13): attributed Play read over seven COMPLETE reporting days
  plus five manual sessions. Reporting dates/timezone stay unpinned
  until the Console read; no zero-row inference, no iOS attribution.
- E01/E02/H3/E03 entries, original deadlines, and all historical
  snapshot `observedAt` values untouched. E02 stays `not_run`; not
  revived. G15 gains the publication completion note.
- Human sessions still zero: no enquiries/participants/bookings
  observed, no direct recruitment message sent, no fresh store metric
  or attribution read, no spend. Telemetry remains off. G06 stays
  blocked on scoped
  send approval — the live owned course invitation is passive and
  grants no message permission.
- Next planned review Oct 15 (plan only; no schedule verified). Budget
  stays 0 KRW. `growth:check`, `test:growth` pass; diff check in the
  implementer report.

## 2026-12-25 — Late review: E04 closed inconclusive, videos out of date

- No review was recorded between Oct 13 and today. The Oct 15 review and the
  Nov 13 E04 decision were both missed; the original dates stay on record.
- **E04: inconclusive (late).** The window is now pinned to Oct 14-20, seven
  complete days after the verified publication. Listing visitors from all
  sources together were far below the 100 the contract asks for, so the course
  share cannot reach it either. The campaign rows themselves were not read:
  Play moved the store analysis report, and no source/campaign breakdown was
  found on the pages that replaced it. Manual sessions: 0 of 5, no volunteer
  mail under the invitation subject. A passive page is not a channel; this is
  no verdict on the game. (Counts are in state.json, not here.)
- **Reach is still the constraint.** The listing gets too few visitors for any
  conversion, retention or difficulty question.
- **Both trailers show the game before 3D.** The Play listing video of Sep and
  the unlisted YouTube one are pixel art. The public Play page shows no video
  of ours today; when it went away was not checked. P2 is withdrawn. P1 (itch.io) is also stale: its APK
  and pictures are 2.1.0.
- Release seen in the console: 5.0.1 (24) in production, full rollout, 177 of
  178 countries, Dec 24. App Store lookup returns 5.0.1 for KR and US,
  released 2026-12-24T14:52:46Z.
- App Store Connect asked for a sign-in twice, then the user signed in and
  Nov 24 - Dec 23 was read. People see the app in lists and hardly ever open its
  page: impressions grew several times over the Sep 21 window, page views did
  not. Retention still says Not Enough Data. App Store Connect shows 5.0.1 as
  Ready for Distribution. The header, search result and app preview slots are
  empty, so the pictures people see in lists are the next thing to fix.
- **Google Play still shows the old icon and the pixel-art feature graphic**
  (console dates Aug 27 and Aug 20). The release of 5.0.0 replaced the 90
  screenshots only. The Play video field is empty.
- Made for G16: a 38 s trailer and a 29 s app preview in five
  languages, the App Store header and search results pictures, and a feature
  graphic in five languages. All of it is the real 5.0.1 game rendered on a Mac
  with staged fights; files are in `builds/store-5.0.1` (ignored by git).
- Dec 26: the App Store header and search results pictures went to App Review.
  The new Play icon and five feature graphics passed Google's review the same day
  (submission 45, released). They and the 60 screenshots Play lists carry the AI
  label, as the user chose.
- Dec 26: five trailers are on YouTube as unlisted videos (links in G16), and the
  Play video field of each language points to its own one (submission 46,
  released the same day; seen on the public page in all five languages). They are 30 fps copies under 10 MB; the 60 fps
  masters are in `builds/store-5.0.1/youtube`.
- Next: G16 App Review of the two App Store pictures, then publishing them, G18 the first
  complete week after the release (Dec 28 - Jan 3). No experiment is running.
  Budget 0 KRW, telemetry off, no message or post sent.

## 2026-12-26 — 5.1.0 goes to both stores, first look at reach after the new pictures

- 5.1.0 is in review on Google Play (production, all countries) and on the App Store.
  It is the first version that can say where players stop, for those who agree. The App Store privacy
  answers name the purpose and the server is open since the same day.
- Play, Nov 28 - Dec 25, read in the console: the game is shown much more often than in the 28 days before, and
  still hardly anybody installs. First opens and retention: no data. The icon and pictures that replaced the pixel
  art went live only on Dec 26, so this window says nothing about them.
- The conversion rate the console prints for the listing rests on a few visitors. It is no verdict.
- Dec 26, 23:07 KST: at the user's word 5.1.0 was taken out of the App Store review queue, because Apple locks the
  page while it waits. Filled in five languages: ten screenshots per device instead of six, a 29 s app preview for iPhone and iPad, keywords 93-100 of 100 bytes
  instead of 50-75, longer promotional texts (English unchanged), marketing URL. The same build 21 is back in review since
  23:26 KST (submission 80478256, automatic release).
- The header and search results pictures go with it, in all five languages. Apple refuses a version that carries pictures
  which are in a review of their own, so at the user's word that separate review was cancelled and they are reviewed
  together with 5.1.0.
- The page changes all at once with 5.1.0, so a later change in reach or conversion cannot be put down to one of them.
- The course site was taken down on the same day at the user's request: repository and public address. Old links lead
  to the start page of the player pages. No owned channel for new readers is left; do not plan with the course.
- Dec 27 KST, at the user's word: the five paid heroes went from USD 4.99 / 9.99 / 14.99 / 19.99 / 24.99 to 0.99 / 1.99 /
  2.99 / 3.99 / 4.99 (dancer, keeper, knight, eclipse, sage) in both stores and read back the same day. App Store prices
  follow the US price; Play has the converted price in the same 173 regions. Power did not change. The next change in
  buying cannot be told apart from the new store page.
- Android 5.1.0 was seen live on Dec 26. The user will post in communities; nothing was posted, and no Apple featuring
  nomination was sent.
- Next: Dec 28 weekly review, then G18. No experiment is running. Budget 0 KRW, no message or post sent.

## 2026-12-28 — Nobody can find the game by what it is

- First run of the scheduled weekly review. The week asked for is Dec 21-27; neither store had all of it.
- Google Play, console: data ends Dec 24. Four days brought 3 listing visitors and no install click; Dec 14-20 was read
  again and stays at 0. No acquisition on the chart from Dec 14 to 25. The numbers are too small for a trend.
- App Store, first instances of the API reports: Dec 23-26 only, 99 impressions (95 from search), 1 page view, no row for a
  first-time download. App Store Connect in Chrome asked for a sign-in, so there is no complete week for the App Store.
- No reviews in either store. The Play Reporting API has no crash or ANR rows, which is not a measured 0%.
- 5.1.0 is live on Google Play and still waits for App Review with the header and search results pictures. Nothing was
  published. The five trailers show 0 views on their public pages; YouTube Studio refused the account Chrome is signed in to.
- **Found:** in Apple's public search API the game comes first for its own name in four countries, but of 19 genre searches
  only one Korean phrase returns it (position 65). The other 18 do not have it in their results. The name is the strongest search field
  and says nothing about the genre in either store. That API is not the App Store app; it is a baseline to compare later reads with.
- **Prepared (G19), not sent:** one genre word or phrase after the name, and a short description that says what kind of game it is,
  in five languages: [store-texts-next.json](../release/store-texts-next.json). The Play part can go at once with
  `scripts/apply-play-listing-texts.mjs`, which was run against the live listing without sending, and has `--undo`. The
  App Store part needs a new version, so it waits for the one after 5.1.0. The store text checker passes on the proposal.
- `pnpm growth:rank --save` repeats the search read. Today's is the last one before the 5.1.0 keywords go live on the App Store:
  if genre words move on iOS after that, it is the keywords, not the names.
- G09 closed: the user wants no featuring nomination. G10 closed: play statistics are open since 5.1.0.
- Next: Jan 4. Read G18 (Dec 28 - Jan 3) on Jan 7 or later, because the Play console lags about four days. No experiment is
  running. Budget 0 KRW, no message or post sent.

## 2026-12-29 — Google Play names say what the game is

- The user approved G19 for Google Play. Titles and short descriptions in five languages were sent at 05:08 KST and read back
  from the Play API as sent. Minutes later the public page still showed the old names; Google shows such changes with a delay.
- Way back: `scripts/apply-play-listing-texts.mjs --check --undo`, then `--apply --undo` with the token it prints.
- The App Store names wait for the version after 5.1.0, which still waits for review.
- Changed in the middle of the G18 week (Dec 28 - Jan 3): a move in Play visitors that week cannot be given to one cause.

## 2026-12-29 — One larger release, and a clean start for the repository

- The user wants fewer and more thorough releases. 5.2.0 therefore gathers everything: circling pieces that fight, the finisher on a
  button of its own, six different finishers, no empty wait in a new place. Bot runs with the same seeds on 5.1.0 and 5.2.0 say the
  night is as hard and as long as before ([upgrade log](../workflow/upgrade-log.md)).
- 5.1.0 has waited for App Review since Dec 26. 5.2.0 takes its place in the same version record, with the new names (G19). That
  starts the wait again; the public App Store version stays 5.0.1 until then.
- The licence is AGPL-3.0 from 5.2.0 on. Copies published before keep the MIT licence they came with.
- The history of `main` was folded into one first commit and the GitHub releases were removed, at the user's word. The full history
  is kept outside the repository. Commit ids in older entries point there. `main` is not rewritten again.
- E04 stays closed, no experiment is running. Community posts begin when 5.2.0 is public in both stores.
- Budget 0 KRW, no message or post sent.

## 2026-12-31 — Posts and clips prepared, nothing sent

- At the user's word: drafts for Ruliweb, GeekNews, the DCInside indie developer gallery and, only if wanted after all, r/playmygame
  ([community-posts.md](community-posts.md)). Each says that it is the poster's own game and that AI tools were used, and asks one question.
- Rules read today: GeekNews (own work under Show only, no YouTube link, no quick second time) and Ruliweb (no written posting rules found).
  DCInside and Reddit refused to be read; their rules have to be read by a person before a post.
- Each place has its own Google Play link with a `referrer`, so the console can tell them apart. The App Store has none of that yet.
- Three vertical clips of 15 seconds, filmed from 5.4.0. The only trailers so far are wide ones.
- Order: 5.4.0 public on the App Store first, then one place at a time, two days apart. No experiment is running.
- Budget 0 KRW, no message or post sent, no store change.
