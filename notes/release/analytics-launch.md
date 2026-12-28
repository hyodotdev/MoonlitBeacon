# Turning game analytics on

**Where it stands, 2026-12-26.** The server is **open**. The policy is live, the privacy answers of both
stores are given, and 5.1.0, the first version that can send anything, is in review on both. Left: steps
6 and 9.

Each step marked **yes** needs the owner's own go-ahead for that step. The order matters: the
policy and the store answers must describe the build that players receive.

## What the owner will see

`pnpm analytics:dashboard` writes `builds/analytics/index.html`: people a day, a week and a month,
by version and platform, the night where runs end, heroes, returns after 1, 7 and 30 days, and the
latest store numbers beside them. Only players who agreed are in it, and only from after the moment
they agreed. The question comes with the first start of the game, before the first run, so the first
run of a new player is in it. Whoever updates from an earlier version is asked at their next start.
Do not turn the question into a line of the policy: App Store guideline 5.1.1(ii) wants consent for
usage data even when it is anonymous, and an easy way to take it back.

People are counted without telling them apart. The game remembers, on the device only, the last day
it was opened, and marks the first open of a day, a week and a month. The marks add up.

## Steps

1. Done 2026-12-26: project `moonlit-beacon` in the owner's **Hyo Dev** team, as the owner chose, with
   one deployment, `production` (`valuable-puffin-411`, US East). The Convex tool refuses to link a
   folder to a production server, so every command names it:

   ```bash
   pnpm --dir services/analytics exec convex env list --deployment hyodev:moonlit-beacon:production
   ```

2. Done: deployed, with a hard stop on every kind of usage, because a flood of data once ran up a
   bill: 25,000 function calls a day and 300,000 a month, 1 GB a month of database I/O and of egress,
   1 GB-hour a day of action compute, and the least possible on what it does not use. Past one of them
   Convex switches this server off until the day or month ends and writes to the team; the owner's other
   apps go on. `convex deployment usage-limits list` shows them. Convex does not say whether calls
   refused by a stopped server count, so a spending limit of the whole team, on its billing page, is
   the last line. Deploy again with:

   ```bash
   CONVEX_DEPLOYMENT=prod:valuable-puffin-411 pnpm --dir services/analytics exec convex deploy
   ```

3. Done: shut it answers `503`, a `GET` `404`. Opened for a minute it stored a good event once, refused
   one with an extra field and one without the key or with a wrong one (`401`), and did not show the
   events without a sign-in. A debug build of 5.1.0 on this Mac sent nothing before agreeing, three
   events after, none after withdrawing. The test events
   were deleted and the server shut again.
4. Done 2026-12-26, on the owner's word. Checked right after: a `GET` answers `404`, no key or a wrong
   one `401`, the right key with an empty event `400` and with a body that is too large `413`. Nothing was
   stored by the check. The command, should it ever be shut and opened again:

   ```bash
   pnpm --dir services/analytics exec convex env set INGEST_ENABLED true --deployment hyodev:moonlit-beacon:production
   ```

5. Write the settings of the release build, with the key the server knows, into
   `apps/game/firebase.cfg` (not in git), and delete the file after the export. The key is only on the
   server and in the builds; `--new-key` adds one for a later version:

   ```bash
   pnpm analytics:config
   ```

6. On a real Android phone and a real iPhone, with the release candidate: no request before
   agreeing or after refusing, events after agreeing, none after withdrawing, and play without a
   connection goes on and is sent once later.
7. Done: deploy the player-care site with the policy for 5.1.0. The text is in the five files of
   `apps/player-care/content/`, section `analytics`.
8. Done: submitted on both stores, privacy answers given on both (App Store published 2026-12-26).
9. Afterwards close the unused way in: `analytics_events_v1` in `firestore.rules` still lets anyone
   create a document of the right shape. Set it to `allow create: if false`, change the "valid
   create" case in `tests/cloud-rules/` with it, and deploy the rules (**yes**).

**Turning it off** at any time, without a new build: `convex env remove
INGEST_ENABLED --deployment hyodev:moonlit-beacon:production`. The
game then keeps at most 200 events for 14 days on the device and drops them.

## Store answers

Added to what is declared today, nothing removed. Compare with the live forms first: the wording of
the consoles changes.

**Google Play, Data safety**

| Data type | Collected | Shared | Processed ephemerally | Required | Purpose |
| --- | --- | --- | --- | --- | --- |
| App activity > App interactions | Yes | No | No | Optional | Analytics |
| App activity > Other actions (Google's example is gameplay) | Yes | No | No | Optional | Analytics, beside any purpose already declared |

Encrypted in transit: yes. Convex works for us as a service provider, which Google does not count
as sharing.

**App Store, App Privacy**

- Usage Data > Product Interaction: add the purpose **Analytics**. App Privacy takes one answer per
  data type on "linked to the user"; the cloud save already makes it linked, so that stays as it is.
  The analytics events themselves are not linked.
- Used for tracking: No. No App Tracking Transparency prompt.
