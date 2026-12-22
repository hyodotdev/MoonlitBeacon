# Combat impact log (4.1.0)

Asked for on 2026-12-23: make hits land and the game more fun, redraw the seven normal enemies
with Gemini Nano Banana, iterate 10 to 20 rounds, carry it to release. The enemy art is approved.

Rules held through every round: no change to the damage, health, spawn or score tables (round 5
adds one column to the hero weapon table, the blade heroes' crescent, and says why); the weight of
a blow never comes from a purchased thing; warnings and fairness tests pass unmodified;
at most 1,200 nodes late in a run; bright and round, never dark or gritty.

## Baseline (4.0.1, 12 bot games, seed 3, one loop)

| Hero | First defeat (s) | First card (s) | Defeats in 60 s | Reached cycle 2 |
| --- | --- | --- | --- | --- |
| Warden | 16.5, 47.7 | 42.1, 96.4 | 6, 2 | 0 of 2 |
| Dancer | 17.9, 51.6 | none, 67.0 | 1, 2 | 0 of 2 |
| Eclipse | 15.5, 40.9 | 22.4, 49.1 | 37, 24 | 0 of 2 |
| Keeper | 3.0, 3.0 | 19.8, 19.3 | 47, 45 | 2 of 2 |
| Knight | 0.6, 0.5 | 16.4, 18.5 | 52, 51 | 2 of 2 |
| Sage | 1.1, 1.1 | 17.8, 20.3 | 60, 47 | 2 of 2 |

The free starter hero and the other blade heroes wait for the fight to come to them.

## Rounds

1. First wiring. The crescent and the contact flash asked the engine to triangulate slivers and it
   refused, every frame. Drawn as plain triangles since.
2. Rings looked like drawn circles and numbers sat on top of each other. Rings became a shaded wave;
   numbers step aside.
3. The new test found the stop budget leaking: the few thousandths of a second it earns back each
   frame bought a whole held frame, so constant heavy blows stopped half of all frames. A stop is
   now at least 0.03 s or nothing. Damage per hero is identical to 4.0.1 again.
4. Six heroes filmed in the same crowd. Numbers outstayed the blow they told of: 0.62 s became
   0.46 s. Whole bot games: spirits now start closer, yet Warden still needed 28 to 63 s for a first
   defeat and Dancer 70 to 110 s.
5. A second-by-second trace showed why. A blade reached 38 to 46 px; a Warden with eighteen spirits
   40 to 100 px behind felled none of them for half a minute. Bringing spirits closer only brought
   more of them. The three blade heroes' swings now throw a crescent of moonlight past the tip
   (`BladeWave`): half the damage, each spirit once, never what the blade already cut. First-minute
   bots, 18 games on six heroes, seeds 11 then 23:

   | | Before (seed 11) | Crescent (seed 11) | Tuned (seed 23) |
   | --- | --- | --- | --- |
   | Warden first defeat (s) | none, 33.7, 28.9 | 1.6, 2.7, 2.7 | 1.7, 2.7, 2.7 |
   | Dancer first defeat (s) | 59.5, 48.7, 59.6 | 6.1, 15.4, 20.2 | 1.5, 7.4, 4.8 |
   | Eclipse first defeat (s) | 1.4, 44.2, 48.5 | 1.0, 3.3, 2.7 | 2.8, 2.6, 3.3 |
   | First card, all heroes, median (s) | 10.4 | 8.0 | 8.0 |

   Tuned: Dancer's crescent goes a little farther (its damage per swing is the lowest), and the
   Eclipse one is violet, because a red ring on the floor reads as an attack coming in.
6. The Moonstep window went from 0.12 to 0.16 s: a thumb on glass needs the difference.
7. The old pixel slash sprite sat in coarse blocks on top of the smooth crescent. It is a faint,
   smoothed glint now.
8. Whole bot games, seed 3, the same as the baseline. Warden and Eclipse reach cycle 2 in 4 of 4
   (baseline 0 of 4); the three ranged heroes play as before; guardian fights last 16 to 27 s
   (baseline 17 to 28) but for one Warden game at 46 s. Dancer still fell in cycle 1, at 94 and
   129 s.
9. Dancer has three hearts and the lightest blade, and a bot that never dashes wastes her best
   move. Her crescent carries 70% of a swing instead of half. Six games: 3 reach cycle 2 (baseline
   0 of 2), median 222 s (baseline 156). She stays the fragile one.
10. "Moonstep!" stayed where the dash began. It follows the hero now.
11. A built-up hero in a crowd of 33: three-digit numbers lay on top of each other, and the full-circle
    crescent filled half the screen. A number that finds no room is not written; the crescent goes at
    most 84 px past the tip and a whole ring is half as bright.
12. The same crowd again, Warden and Sage: every number reads and the warnings show through.
13. Self-review: a blow that set off another (a chain, a burst) lost its own weight half way, so the
    rest of it landed as SOLID. Each blow gets its own weight back now, with a test.
14. Whole bot games on the final code, seed 5, one a hero: 5 of 6 reach cycle 2, guardian fights last
    15 to 24 s, median first defeat 1.6 s and first card 7.0 s. Dancer fell in cycle 1 at 141 s.
    The settings screen fits in all five languages with the three new switches.

## Release, as it stands

- 4.1.0, Android code 21, iOS build 16. The Android presets ask for the VIBRATE permission: new.
- `pnpm android:build` failed because the release keystore was not on this Mac: `godot.mjs` read
  `.env` again and handed the path back to a debug export. Debug exports no longer see it.
- The upload keystore `moonlit-beacon-upload.jks` is missing from where `ship-release` says it is.
  It was there on 2026-10-31. A Play bundle cannot be signed until it is back.
