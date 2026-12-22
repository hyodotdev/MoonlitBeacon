# Brief 251: Living creatures and clean floors

## The ask
"현게임을 타격감있고 더 재밌게 보강해줘 sprite제작을 업글해도 좋고 너가 전체적인 국면을 보고 풀 업글 해줘"

The user allows a sprite upgrade as part of making the game feel better. This is the picture half. Brief 250 (hit
impact) runs beside you in another copy.

## Why, and what "good" feels like
The director filmed real play and looked at the sheets. Two defects are plain:
1. **The seven spirits do not move.** Each facing has one painted pose, and the four frames are that pose scaled by
   1.000 to 1.020 and shifted by 3 sheet pixels (1 px in the world). A bat does not flap, a moth does not beat its
   wings, a wolf does not run, a flame does not lick. In play they slide like stickers.
2. **The forest floor is covered in vertical and horizontal streaks**, like a smeared plaid cloth, in every frame.
   The master panel in `notes/workflow/muse/art/4-0-0/biome-floors.png` is clean. The streaks are made by
   `_ramp_match()` in `tools/pack_painted_world.py`: it tilts every row and then every column by that line's own edge
   difference, so neighbouring lines get different tilts. Look at `assets/custom/world/terrain/forest_floor.png` beside
   the master. The marsh, ruins and other floors go through the same code.
Also: when twenty wisps gather they fuse into one white mass in which no single creature can be read.

## Do
1. **Floors.** Make all six panels tile without streaks, ridges, blur bands, ghosted doubles or a visible repeat line,
   from the same masters. A minimum-error seam between offset copies of the panel (quilting) is the expected approach;
   low-frequency colour drift may be equalised with a smooth two-dimensional field, never per line. Keep the 512 px
   size, paths and deterministic bytes across machines.
   Large foreground leaves on the forest floor currently render almost as tall as the hero. Reduce that mismatch if it
   can be done cleanly (for example the panel's world scale), without raising node or draw cost.
2. **Fix the guard that allowed it.** `_check_floor_seams()` passed the streaked floors. Add a check that measures line
   coherence against the master (for example the excess variance of per-row and per-column mean differences) and
   prove it fails on today's committed `forest_floor.png` and passes on the new one.
3. **Spirit motion.** Rebuild the seven sheets with six genuinely different movement frames per facing, made by
   deterministic part-based warping of the existing painted poses in the packer:
   - swarm (bat): full wing beat, body dipping against it;
   - weaver (moth): slower, wide wing beat, antennae and body lag;
   - stalker (wolf): a real run with alternating leg pairs, spine flex, head and tail counter-motion;
   - ember: flame licking upward with the rock core steady;
   - wisp: flame tail and crown swaying, body gently squashing;
   - drifter and caster: cloak hem rippling as a travelling wave, hood lagging.
   Use masks and smooth displacement so no part tears, doubles or leaves a hole. Faces stay readable and unwarped. The
   loop must close.
4. **Two reaction frames per facing** after the six: `hurt` (squashed back, eyes shut or wide in the simple cute
   style the face allows) and `defeat` (tumbling, limp, dizzy). Painted-looking, not a recolour.
   **Contract with brief 250:** register them in `Spirit._apply_kind()` as one-frame, non-looping animations
   `hurt_down/up/left/right` and `defeat_down/up/left/right`. Brief 250 plays them. Do not edit `take_damage()`,
   `_perish()`, movement or effects.
5. **Guardians.** Their six idle frames are the same breathing trick. Give each species a readable idle with the same
   technique (cloak, wings, leaves, throat or stone parts) and make windup, charge and recover frames progress
   through the action rather than breathe. Timing, warning lengths, sheet paths and cell size stay.
6. **Crowds.** Make a dense wisp, swarm or drifter pack read as separate creatures: slightly different animation
   offset and rate per spirit, plus a small deterministic variation in tone, and a clear dark contour between
   overlapping pale bodies. Tune through the existing `actor_polish` shader and kind values. No separation, speed,
   spawn or collision change.
7. A harness or an extension of an existing one that shows all seven spirits in all four facings moving, all
   reaction frames, the guardians' states, a 24-wisp pack, and each floor over a 2x2 repeat, with a headless validate
   mode. Also write contact sheets as PNG from Python so they can be judged without a display.

## Do not
- Redesign a creature, invent a new species look, change its palette identity, or generate art from outside the repo.
- Make anything darker, grittier or more detailed. The game is a cute, bright mini-game. If the wolf can read a little
  rounder and friendlier through proportion alone, good; do not force it.
- Change hero sheets, weapons, attack rigs, telegraphs, world body size, collision or any balance number.
- Edit the masters under `notes/workflow/muse/art/`.
- Touch `arena.gd`, `kill_sparks.gd`, settings or audio: brief 250 is changing them.

## Acceptance
- Between any two of the six movement frames of a facing, at least 8% of the body's opaque pixels change, measured
  after removing whole-body translation and scale; print the table. The same measurement on today's sheets fails.
- No holes, detached islands over 2% of the ink, clipped cells or neighbour bleed. Faces unchanged within tolerance.
- Every `pack_painted_world.py --check`, `test_painted_world`, `test_spirit_visuals`, `test_guardian_staging` pass;
  pins that encoded four frames are updated deliberately and explained, not loosened.
- The new floor guard fails on the old floors and passes on the new, for the reason given.
- Late-game performance test passes unmodified; report texture memory and package size before and after (added size
  under 6 MB).
- `pnpm test:game`, `game:check`, `check:assets`, `check:hygiene` pass, or each failure is explained.

## Deliverables
Packer, sheets, floors, `SpiritKind`/resource frame counts, `_apply_kind()` registration, checks and registered tests,
harness, manifest and `apps/docs/docs/game.md` where a player would notice, `notes/plans/living-creatures-log.md` (new
log; do not extend the older ones).

## Settle these yourself
- Frame rates per species. Default: bat 12, moth 9, wolf 11, ember 10, others 7.
- If one species cannot reach a clean result by warping, ship the best clean version, say so plainly in the report and
  describe the painted frames that would be needed.

## How the director will judge
By eye at shipped size and at 3x, in contact sheets and in filmed play, before anything else. Then the checks above, a
mutation on each new guard, and a comparison of world body size before and after.
