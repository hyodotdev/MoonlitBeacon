# Growth strategy

Revised 2026-12-29. `state.json` holds sourced observations, attempts, work and
verdicts; `ledger.md` explains decisions. The current tracker is GitHub **#1**.
The preserved `archive-20260918.md` is historical evidence, not current
instructions or permission.

## Where the work happens

`main` of the public repository, AGPL-3.0 since 5.2.0. On Dec 29 the user had the history folded into one first commit
and the GitHub releases removed; commit ids and pull request numbers in older notes no longer resolve. From then on
`main` only grows: no force push, no GitHub release. Do not publish store or play numbers anywhere public without a
separate decision.

## Diagnosis: the constraint is the top of the funnel

Sep 21 direct observations: Play Aug 23–Sep 19 shows approximately 1.14K device
impressions, 3 acquisitions, 1 displayed first open, 4 monthly active devices,
no D7 value. First-open statistics explicitly warn that some data is unavailable.
The Sep 7–13 first-open table shows 1 (India), with the same warning. Neither
an activation rate nor deterioration can be inferred from these incomplete,
unmatched cohorts. Moving-window totals are not weekly net changes.

ASC Aug 21–Sep 19 UTC now supplies 145 impressions, 13 product-page views and
1 first-time download (Sep 17). These are totals, not unique-device impressions.
Opt-in retention for the selected Sep 19 remains Not Enough Data.

At this scale every rate is noise. Retention, conversion, and difficulty work
all wait on one thing: more first opens. The KR/Android focus stays provisional.
Observed acquisitions are Browse/India; no Korean value exists anywhere. Stay
geo-agnostic — English-first creative, no KR-only spend — until data says
otherwise.

Dec 28: the game is found by its own name and almost never by its genre (`pnpm growth:rank`). The names in
both stores carried no genre word. G19: Google Play has the new names since Dec 29, the App Store gets them with 5.2.0. Judge it by the search positions and by impressions, not by installs: those are too few.

## Active program: be found, then be told about

1. Findable names (G19). Read the search positions and impressions again on Jan 7.
2. One community at a time, two days apart, once the new version is public in both stores. The posts say it is a free
   open-source game made with AI and ask how it feels. Every post needs the user's yes.
3. First reading of the play statistics as soon as there are players to read.

No experiment is running.

## Closed: E04 (inconclusive Dec 25)

E04 missed its Nov 13 decision and was closed late on Dec 25: too few listing
visitors from any source, 0 of 5 sessions. Trailers of the
5.0.1 game (G16) are on YouTube as unlisted videos and on the Play listing since Dec 26;
every earlier video and the P1 itch.io set show the game before the 3D renewal. **P2 is withdrawn and P1 needs a new build and new pictures.**
The sections below keep the plans as they were written.

### E03 record

E03 observed the already-published Play listing video (`2JeLS582sRA`, last
publish Sep 18) per [video-measurement.md](video-measurement.md). No verified
verdict exists by the original Oct 2 decision deadline (deadline missed). A
matched after-week was read on Oct 13; the late verdict is **inconclusive**:
sparse observational data cannot establish a listing-video effect. E04
followed it (launched Oct 13, verified publication); preparation elsewhere
below is not a launch.

The old E01 recruitment has no launch evidence: **not_run**, not a failed
product hypothesis. Its replacement is P3, not a rerun.

## Approval packages (prepared, not executed)

Each package is ready for a yes/no. Nothing here spends, posts, or ships
without the user. Ordered by readiness.

### P1 — itch.io page launch (most ready)

Everything is staged since Sep 17: 9 screenshots (2424x1080, viewed clean),
`cover-630x500.jpg`, signed direct APK 2.1.0 (versionCode 14, apksigner
passes) in `builds/release/`, plus KO/EN/JA/ZH page copy in
`notes/release/store-page.md`. The game changed since (title transition veil,
transition-only, no rest-state pixels), so re-verify the staged set against a
fresh build before upload; do not trust it blind.

- Destination: new itch.io project on the user's account. Upload and the
  public switch are user-side; the agent prepares and verifies only.
- Steps: restricted test upload → wiped-device install check (release
  checklist section 10) → public switch.
- Attribution: UTM-tagged store links on the page
  (`utm_source=itch_io&utm_medium=store_link&utm_campaign=launch`); itch
  referrers as the second source.
- First read 7 days after public: page views, downloads, click-through.
- Stop rule: 200+ views with 0 downloads in 7 days pauses the page for a
  cover/copy revisit before any other move. Reversible: unpublish anytime.

### P2 — YouTube trailer public switch

Asset `LDsiyftf93c` is unlisted on the 2,035-sub channel with AEO copy,
captions, and thumbnail done. The Sep 17 twenty-minute public stint voided
H3; a fresh switch restarts its clock.

- What it takes: user flips to public, optionally pins the store-links
  comment (links already in the description).
- 7-day read from switch day: views, click-through to stores, search/AEO
  pickup. H3 verdict rule from the archive applies to the new clock.
- Stop rule: under 100 views in 7 days means reach, not creative, is the
  problem — fix distribution (P1, P4) before any recut.
- The Sep 18 revert signals real hesitation. This package asks the decision
  plainly instead of assuming it.

### P3 — First-play observations without community posts (user picked course readers)

Reddit/X posts stay out per the user's Sep 18 call, so G06 remains blocked on
a destination. The user picked option (c), course readers: the prepared
package is the `/first-play` invitation page, the homepage Play section with
the UTM-tagged Play link, the moderator protocol with its empty P01–P05
template, and the E04 measurement contract. Target: five observations, all
prepared, none scheduled.

- Per observation: device, OS, consent note, app version at first open,
  open-to-run-start plus run-start-to-beacon-1 (yes/no plus time), deaths in
  the run's first 60s, quit screen/step, one verbatim quote with permission.
- No PII, no recording without consent, manual notes until G10 lands.
- One coordinated program (E04 below), not two concurrent exposures.

### P4 — Course site deploy (shipped Sep 26; removed Dec 26 at the user's request)

The course no longer exists. P3 through course readers and E04 cannot be repeated. The rest of this part is history.

Sixteen lessons live at `hyodotdev.github.io/MoonlitBeacon/` with all clips
re-shot in English: PR #3 merged (`da0e0db`), deploy workflow success,
16/16 lesson pages plus nav targets HTTP 200 and 70/70 media assets 200,
verified by direct fetch Sep 26. Tracked store links for the course-to-game
funnel are added (homepage Play section, first-play page); the funnel input
went live with the Oct 13 verified publication below.

## E04 — course channel program (closed inconclusive Dec 25)

Question: does the course move readers to the store, and where do fresh
volunteers get stuck. One identity covers both the attributed Play read
(source + campaign match, seven complete days, >=100 listing visitors for a
quantitative read) and the five manual sessions from the protocol. Follow
[first-play-measurement.md](first-play-measurement.md) and
[first-play-protocol.md](first-play-protocol.md). Launched 2026-10-13:
verified publication observed 2026-10-13T09:10:47.475Z at
`https://moonlitbeacon.hyo.dev/MoonlitBeacon` from merged main `0b88971`
(PR #14); proof in
[course-publication-20261013.md](course-publication-20261013.md). Decision
due Nov 13.

## E02 design (not_run; original Oct 9 deadline retained)

Question: which owned channel converts to installs. Candidates are whichever
of P1/P2 went live. Neither was live on Oct 2, and the Oct 9 decision passed
with no verified launch, so E02 is **not_run** — said explicitly instead of
running a phantom experiment. It is not an exposure to revive silently. The
course channel is not E02; it is the separate E04 program above.

- Attribution: per-channel UTM links, console source rows where available,
  itch referrers. Keep store clicks, acquisitions, and first opens separate
  per the standing rules.
- Window: 7 days from channel launch; decision Oct 9.
- Verdict: descriptive installs per channel at small n; inconclusive on zero
  across the board. A winner needs at least 5 attributed installs plus a
  qualitative replication (second week or second creative). No paid scaling
  off this read.

## First-play evidence (Sep 22 device round, recorded not acted on)

Played the main build on the Pixel_10 emulator (shared instance, software
rendering, 1–27fps): title, tap-to-start, intro dialogue, move, auto-attack,
chains, embers, missile hints, six level-ups with evolution picks, Moon Dance
T1 completion, three deaths, result count-up with grade and shards, three
retries, debug beacon plus brightening, tutorial announces. Result
tappability, core-timer pause
behavior, and a suspected copy typo were all checked and cleared — the typo
was a font misread, confirmed against the CSV and the engine-loaded value.

Two outcomes. Shipped in this branch: a title-to-arena transition veil with
threaded load (the load hung on dead black with no feedback; fast devices
see no change). Deliberately not shipped: difficulty tuning. Three
unassisted runs ended under 25 seconds with zero beacons kindled, but that
read is confounded by emulator lag and tester skill. Tuning waits on funnel
telemetry (G10): first-open to beacon-1, deaths under 60s, quit points. Do
not tune on the anecdote.

Noted follow-ups, none in this round: intro-story frequency (repeat-by-design
today, needs a product call), matching veils for retry and arena-to-title
returns, device passes for dash feel, pause, shrine, and guardian (all
unverified at 1fps).

## Review cadence and boundaries

Every Monday 10:00 Asia/Seoul since Dec 26, 2026 (Monday/Thursday before). Next planned review Jan 4, 2027, saved as the
scheduled task `moonlit-weekly-growth` in the Claude desktop app. The steps of a run are in [weekly-review.md](weekly-review.md). E03 decision Oct 2 missed, late Oct 13 verdict
inconclusive; E02 decision Oct 9 passed with no verified launch (not_run);
E04 launched Oct 13, decision Nov 13 missed, late Dec 25 verdict
inconclusive.
Fetch origin/main before
each run, preserve other work, and report divergence. Read state/log/tracker,
collect with permitted connectors/browser, judge overdue hypotheses, finish
one grounded action, verify and record. Failed attempts never refresh an old
observation date. Keep original missed deadlines visible.

Use complete, non-overlapping Monday–Sunday windows and matched units/filters.
Retention needs mature numerator and denominator; Play, ASC opt-in and
app-consent cohorts differ. No review/problem rows is not a measured 0% crash
or ANR rate. A rounded UI count stays a raw display value unless an exact
export is observed.

Paid marketing budget remains 0 KRW. No ads, spending, external recruitment or
community posting is authorized by this automation. Prepare a destination,
recipient, exact copy, attribution, budget ceiling and stop rule before requesting
any missing approval. Previously reported account actions are history, not reusable
authorization. Do not ask repeatedly about the same login problem.

Play statistics are open since Dec 26, 2026: 5.1.0 and later send them, and only for
players who agreed. `pnpm analytics:dashboard` shows them; limits, privacy answers and how to
shut the server are in `notes/release/analytics-launch.md`. Players who refuse are not in the
numbers, so read them as a sample, not as everybody.

## Commands

`pnpm growth:report` reads recorded data; it does not query consoles.
`pnpm growth:check` validates structure. `pnpm growth:rank` reads the search positions
(`--save` keeps them). `pnpm test:growth` tests missing data,
provenance dates, overdue work and experiment constraints. Date override:
`pnpm growth:report -- --date 2026-10-02`.

The heartbeat is updated through the scheduling tool after these local paths are
verified. Local scheduled work needs the computer and app available, with console
access at execution time ([official scheduling documentation](https://learn.chatgpt.com/docs/automations)).
