# Brief 252: Reward the brave dive

Runs after briefs 250 (hit impact) and 251 (creature motion) are accepted.

## The ask
"현게임을 타격감있고 더 재밌게 보강해줘 sprite제작을 업글해도 좋고 너가 전체적인 국면을 보고 풀 업글 해줘"

Combat now lands. This brief gives the player more to decide and more peaks to reach inside a run.

## Why, and what "good" feels like
The attack is automatic, so the player's whole game is where to stand and when to dash. Today those choices pay
little: a dash through danger earns nothing, a kill streak ends in a quiet attack-speed bonus capped at 20 kills, and a
guardian's rest window only means more numbers. In a filmed 70-second Warden run the first kill came at 49 s.

## Where things stand
- Streak: `COMBO_*` and `_heat_up()` / `_cool_down()` in `scripts/gameplay/arena.gd`; `Hud.set_combo()`.
- Dash: `scripts/actors/player.gd` (`DASH_SECONDS` 0.19, cooldown 0.95 s). Bullets: `scripts/actors/bullet_field.gd`.
- Guardians: move machine, `RECOVER` window, damage budget and mutations in `scripts/actors/spirit.gd`.
- Director's bot, seed-fixed, one loop, cycle 1: Warden 88 kills in 205 s, Knight 104 in 146 s, Keeper 45 in 70 s, Sage
  401 in 287 s. One run each: a rough picture, not a baseline to tune to. Take your own, two batches or more.

## Do
1. **Moonstep.** Dashing through an attack that would have hit within a short window grants one clear reward: a
   brief local slow of nearby spirits and bullets, part of the dash cooldown back, and an empowered next primary
   attack. One reward per dash; it needs a real near hit, not merely a nearby spirit. No new button.
2. **Streak finale.** At set streak counts a moonlight nova bursts from the player: it damages and pushes nearby
   ordinary spirits and dissolves nearby small bullets. Counts rise within one streak, so it is a peak, not a rhythm.
   The HUD shows the way to the next one without a new panel. Give the last second of the streak window a visible cue.
3. **Guardian break.** Damage dealt during a guardian's rest fills a small gauge under its health bar. When full, the
   guardian is broken once: a longer, clearly marked opening. It must respect the damage budget so a strong build
   cannot delete a guardian, never interrupt a warned attack, and get harder to repeat in the same fight.
4. **A quicker first minute.** For a new run in cycle 1, bring the first kill and the first card forward for every hero
   by where and how the first spirits arrive, not by raising damage. Never spawn on or right beside the player.
5. **Teach by play.** One short existing-style tip the first time each of the three happens; never again after.

## Do not
- Add currency, purchases, a new screen or a new button. No reward may depend on a bought hero.
- Change the pinned cycle 1 to 8 tables, warning floors, score formula, shard payout or save format.
- Let any reward chain into itself: nova kills do not advance the count that fires the next nova.

## Acceptance
- Registered tests for each rule above, each shown to fail when its guard is broken.
- First kill at or under 12 s and first card at or under 30 s in the median of at least 12 bot runs, all six heroes.
- Same seeds, before and after, two batches each: guardian fight length within 15%, and cycle 1 survival not lower.
- `test_late_game_performance`, `test_guardian_balance`, `test_volley_fairness`, `test_telegraph_floors` pass
  unmodified. Full game tests, locale (five languages), hygiene and assets pass.

## Deliverables
Code, strings, tests, harness shots of each moment, `apps/docs/docs/game.md`, `notes/plans/combat-impact-log.md`.

## Settle these yourself
Starting points: near-hit window 0.12 s, slow 0.6 s at 45%, 40% cooldown back, next primary +50%; nova at 15, 35, 60 and
then every 40 kills; break at 18% of full health, 2.5 s opening, each later break needs 60% more.

## How the director will judge
The same bot batches on both trees, a mutation on each guard, then filmed play of all three moments.
