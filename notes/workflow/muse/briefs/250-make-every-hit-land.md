# Brief 250: Make every hit land

## The ask
"현게임을 타격감있고 더 재밌게 보강해줘 sprite제작을 업글해도 좋고 너가 전체적인 국면을 보고 풀 업글 해줘"

The user wants combat with real impact and a more enjoyable game. This is the impact half. Brief 251 (creature motion
and floors) runs beside you in another copy; a later brief adds new combat rewards on top of yours.

## Why, and what "good" feels like
The director filmed 70 seconds of real play at 30 fps and read it frame by frame. Today a kill is a white blink, a
0.25 s swell-and-fade and about eight 2-3 px sparks. A hit that does not kill is a 1.65x blink. A sword cut and a
cannon shell push a spirit exactly the same distance. Nothing on screen says how hard a hit was. A player should feel
three clearly different weights: a light tick (sidearm, orbiting ring, pellets), a solid blow (primary weapon), and a
heavy event (cannon blast, full moon slash, elite kill, guardian kill). The game stays a cute, bright mini-game: pops,
stars, puffs and squash; no blood, no grit, no strobing.

## Where things stand
- `scripts/actors/spirit.gd` `take_damage(amount, from_position)`: white flash through `_sprite.modulate`, constant
  `KNOCKBACK_SPEED` 96 for every source, `stagger_seconds`. Guardians flash only (on purpose: hits must never lock a
  guardian's pattern). `_perish()` fades and scales by 1.35 over `PERISH_SECONDS`.
- `scripts/gameplay/kill_sparks.gd`: one pooled node draws every burst. That is the pattern to follow.
- `scripts/gameplay/arena.gd`: `_shake()` / `_tick_shake()` (random jitter, 4 px cap, one 0.165 s length),
  `_on_spirit_perished()`, `_on_player_hit()`, `combat_impact()` and `_play_kill_sfx()`, `_heat_up()`.
- Damage callers: arena slash (`_player` origin), `moon_arrow.gd`, `moon_missile.gd`, `items/moon_ring.gd`,
  `items/moon_ripple.gd`, `gameplay/player_skills.gd`.
- There is no hit-stop, no damage number, no haptic call and no in-game use of `Settings.reduced_motion` anywhere.
- Late-game budget: `tests/test_late_game_performance.gd` caps the tree at 1200 nodes; the live arena already sits at
  about 1190 in a debug run. Everything new must be drawn by pooled single nodes.
- `tools/play_bot.gd` and the soak set `Engine.time_scale` themselves.

## Do
1. **Weight.** Give each damage source an impact class (light, solid, heavy) without breaking existing two-argument
   callers of `take_damage`. The class drives everything below. One small table of named constants, one place.
2. **Hit-stop, two layers.** (a) Local: the struck spirit freezes on its flash for a few hundredths of a second before
   the knockback carries it. (b) Global: a very short stop only for heavy events (heavy primary connecting, elite kill,
   guardian kill, the player losing a heart). It must respect and restore whatever `Engine.time_scale` was already
   set, never stack, never outlive pause, result, revive, room travel or scene exit, and be rate-limited so that no
   second of play loses more than 8% to it, guardian kill excepted. The move stick must never feel dropped.
3. **Knockback by weight**, eased out rather than cut off, along the direction of the blow. Average displacement of
   the light class must not exceed today's, so crowd pressure does not vanish. Guardians still never move or stagger.
4. **Squash and stretch** on the struck sprite (not the root: collision, shadow and tier scale must not move), with a
   small overshoot back. Guardians get a subtle version that never touches their action clock or telegraph.
5. **A better death.** The body is thrown along the killing blow, squashes, and pops into puff, stars and a short
   ring in the spirit's own colour; the weight and the current streak tier decide size. Extend `KillSparks`; keep the
   one-node design. Elites and guardians get distinct, larger versions. A guardian kill is the peak of a cycle: a
   global stop, a brief slow stretch, layered rings, and its remaining bullets and minions must not hurt during it.
6. **Impact marks.** A contact spark where a blow lands, oriented along the blow, distinct by weight. Make the melee
   cuts read as thick crescent sweeps with a bright leading edge and a fading tail, still inside their true reach.
7. **Damage numbers.** One pooled, budgeted node, the project's own font with an outline, small and quick, heavier
   for heavier hits, merged when one spirit is struck several times within a tenth of a second or so, hard cap on
   live labels. They must stay legible over snow and grass and never cover the player or a telegraph.
8. **Shake.** Replace the jitter with a decaying directional kick plus a little noise, by weight. Keep the 4 px cap for
   ordinary combat; only a guardian kill may exceed it, to 6 px.
9. **Sound.** Layer the existing impact and kill voices by weight, and let the kill tick climb a gentle musical scale
   with the streak and reset when it cools. Derive any new sample with `tools/build_combat_audio.py` in the style of
   the current ones and keep its `--check` green. Voice limits and ducking stay.
10. **Haptics.** Short pulses through `Input.vibrate_handheld` for heavy events and heart loss only, rate-limited,
    behind a wrapper that is silent on desktop and headless. Do not edit the export presets: the director handles
    platform permission separately; without it the wrapper must simply do nothing.
11. **Settings.** Add three player settings, persisted like the others and localized in all five languages: screen
    effects (full / reduced), damage numbers (on / off), vibration (on / off). `reduced_motion` must finally do its job
    in the arena: no global stop, no slow stretch, at most 1 px of shake, softer flash. The panel must fit at 808x360
    in every language with no overlap, keep its present look, and keep every current control working.
12. A harness `tools/shot_impact.tscn` with a movie-friendly deterministic script: for each hero, primary hits on one
    spirit, on a pack, an elite kill, and one guardian kill. It must have a headless validate mode.

## Do not
- Change damage, health, fire rate, range, spawn counts, drop rates, scores, hero balance or any tuned table.
- Let impact class come from hero price or anything bought. The sidegrade contract stands.
- Touch sprite sheets, `tools/pack_painted_world.py`, `SpiritKind` sheet fields or the `_apply_kind()` sprite-frame
  assembly: brief 251 owns them. **Contract with 251:** its sheets will add one-frame animations named
  `hurt_down/up/left/right` and `defeat_down/up/left/right`. Play them during the hit freeze and the death throw only
  when `sprite_frames.has_animation()` says they exist, and look right without them.
- Draw thin debug-looking lines, flash the full screen white, or add per-hit nodes.
- Add gameplay rewards; the next brief does that.

## Acceptance
- A new registered test proves: each caller's weight; global stop restores a non-1.0 time scale exactly (try 1, 3 and
  4) after normal end, pause, result, room travel and scene exit; the 8% cap under a 40-kill chain; guardians' position
  and action clock identical with and without hits; light displacement not above today's; reduced effects honoured;
  number and spark caps hold; guardian death window cannot hurt the player.
- `tests/test_late_game_performance.gd` passes unmodified, still at most 1200 nodes.
- Balance is unmoved: damage dealt per second against a stationary target is identical per hero before and after.
- `pnpm test:game`, `pnpm game:check`, `check:locale`, `check:hygiene`, `check:assets` pass, or each failure is explained.
- The director films the harness and a bot run and must be able to tell light, solid and heavy apart in a muted clip.

## Deliverables
Code, settings UI, strings, harness, registered tests, `apps/docs/docs/game.md` (what a player meets),
`notes/plans/combat-impact-log.md` (new log for this work; do not extend the older build logs), manifest rows for any
new asset.

## Settle these yourself
- Exact values. Starting points: local freeze 30/50/80 ms, global stop 45 ms heavy, 70 ms elite, 140 ms guardian, then
  about 0.6 s at 35% speed; knockback 80/130/210; pulses 12/25/60 ms.
- Where the global stop lives. Default: a small dedicated class the arena owns, not more state in `arena.gd`.
- Defaults: effects full, numbers on, vibration on.

## How the director will judge
Full game tests, the bot before and after on the same seeds (kills, hits and level must not shift beyond noise), a
mutation on each guard, then frame-by-frame film of the harness and of real play.
