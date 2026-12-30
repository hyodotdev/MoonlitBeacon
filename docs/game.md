# The game we are making — Moonlit Beacon

## 1. Overview

| Item | Detail |
| --- | --- |
| Korean title | Moonlit Beacon |
| English title | Moonlit Beacon |
| Genre | top-down survivor action / auto-attack / single-player |
| Platforms | **iOS / iPadOS + Android** (App Store · Google Play) |
| Reference devices | iPad + Android phones and tablets, arm64 |
| Orientation | landscape locked (Sensor Landscape) |
| Internal resolution | 808 × 360 — exactly 1/3 of Pixel 10 landscape, integer 3× scale |
| Stretch | mode `canvas_items` / aspect `expand` |
| Controls | full-screen floating move stick / dash and finisher buttons at the bottom right / auto-attack |
| Engine | Godot 4.7.1 Standard, GDScript, Compatibility renderer |
| Picture | the rules run in 2D; the night is drawn in 3D from a distant, slanted camera (5.0.0) |
| Run length | you can cash out after each guardian — keep going after an 8-cycle official win |
| Project version | 5.4.0 (iOS build 29 / Android versionCode 33) |

### One-line pitch

> Light the beacons, grow your weapons with spirit embers, weapon cores,
> and relics, and take on guardians and harder cycles — a top-down
> survivor action game in small 3D places.

The first complete build (1.0) was a 90-second dodge game in 2D: light the
beacons and escape through the moonlight gate. We played it ourselves, added
attack, growth and endless cycles, and in 5.0.0 changed the picture to 3D.
How that first game was taken apart and rebuilt is in [the rebuild](./rebuild.md).

## 2. Flow of a run

1. Tap the title and choose how to enter: continue as a guest on this
   installation, or with Google / Apple sign-in where configured.
   Starting means you accept the in-app Terms and have read the Privacy
   Policy, both linked on the same card. A cloud account entering for
   the first time meets Lumi in the gate lodge before anything else:
   claim one unique adventurer name, practice movement and dash on the
   open floor, then step through the moon gate. A completed guide
   lesson skips the lodge afterwards, while interrupted practice
   returns to it. Pick a character at the shrine,
   and spend collected moon shards on permanent boons. If a journey is
   saved, the gate offers Resume, back to the very place it was left;
   starting over needs a confirmation first so the saved journey is
   never lost by accident.
2. Enter the night forest and scatter spirits with your hero's automatic
   primary weapon — wide sword cuts, twin blades, a piercing rifle, a
   lantern shotgun, a heavy cannon, or an orbiting scythe — backed by a
   lighter sidearm on the other range. Whatever is met for the first time
   stops the night and is explained on a slip of paper, once
   ([Lessons](#lessons)).
3. Walk up to moonlight embers spirits leave behind and fill the
   **Moonfire gauge**. Ten pips raise every weapon's damage for 6.5
   seconds and speed up slash and Moon Disc.
4. When kill value hits a stepped threshold, a **weapon core** drops.
   Each pickup raises missile power from 0 to 8, and the volley grows
   from 1 shot to 8. On screen the volley is called the **fireworks**.
5. Kills bring gifts: you pick one of three relics. You can
   pick the same relic again and keep stacking the main weapon. The first
   costs six kills, each next one 17% more, up to 38, and at least ten
   seconds of fighting lie between two choices. One that is still owed when
   a cycle ends comes in the next. A tap takes a card, whichever finger it
   is and wherever the thumb rests (`FingerButtons`); nothing can be taken
   in the first 0.2 seconds, before the cards are seen.
6. After filling a region's beacon, choose **Safe Kindle** or
   **Overcharge**. Safe Kindle lights the flame right away with no bonus
   and you move on. Overcharge defends the beacon within 88px for
   6.5 seconds in exchange for a weapon core and extra growth; stepping
   away drains progress, and abandoning the defense kindles safely
   without the bonus. The first two beacons fill Moonfire and
   open a moonlight gate with a pursuit pack. Break through the gate and
   you move to the next region.
7. The third beacon locks Moonfire awakening until the guardian falls.
   Beat that terrain's guardian, pick **one dedicated loot tier** from
   one of the three attack paths, and restore one heart. If you
   Overcharged all three beacons, you receive two loot tiers.
8. After picking loot, cash out the current score and shards and return,
   or enter the next cycle where region order and enemies change. An
   8-cycle return is the official win; you can keep going forever after
   that if you want. Cashing out banks the rewards and seals the next
   gate, so Continue resumes at the next cycle with the build intact. The
   first button of the result goes on from there at once. Starting over is
   the title's, which asks first; Restart in the pause asks once as well.
9. Returning shows cycle, beacons, survival time, gifts taken, kill score, and
   rank. Moon shards and records carry into the next run. Hitting 0
   health seals the journey: the final score settles once into shards
   and records, and the save is marked ended, so neither the title, a
   relaunch, nor a cloud restore can resume the defeated run. The seal is
   mirrored into the backup copy, so even a damaged save file still reads
   ended rather than reviving an older checkpoint. The loss screen offers
   three honest roads: spend one continue coin to revive where you fell
   with hero, Wave, score and growth intact; start over from the
   beginning with a new journey; or return to the title. Coins are never
   spent just to resume a saved journey. The coin is charged to the purse
   before the revive exists: a crash mid-continue either keeps the sealed
   defeat with the coin untouched, or recovers the paid revive on the
   next launch without charging again. If the paid revive cannot open,
   the title says so and asks before anything starts. A paid revive
   belongs to the account that paid: switching accounts never moves it
   into another save — it waits until its own account returns. When
   signing in folds a guest save into an existing account, a waiting paid
   revive folds with it and still costs nothing more. With no coins left
   but a paid revive waiting, the loss screen offers a save retry instead
   of the shop.

## 3. Exact shipping-version scope

### Lessons

The first time something is met, the night stands still and goes dark, the thing itself lies in a pool of
light where it is, and a slip of paper beside it says what it does. A tap anywhere and the fight goes on from
the same moment, with a second in which nobody can be hit. Each is shown once in a player's life
(`Onboarding`), one at a time, with some play in between (`Lessons.GAP`).

| When | What is explained |
| --- | --- |
| The night has opened | walking, then the map held up large (`MapGuide`) |
| A spirit comes near | the attack that goes off by itself, then the dash |
| The first piece circles the hero | what it does to whoever runs into it, and what six of them are for |
| Six pieces | the finisher |
| By the first beacon, the open gate, the first guardian | how to light it, where to run, when to strike |
| The first gift, lost heart, ember, firework, chest | what it is good for |
| Later, when it first happens | a perfect dash, a near miss, a lone singer, something falling, a streak nova, a guardian that sits down |

The basics are explained in the first two cycles, the finer points of a fight at any time. Every slip has a
way out for those who know the game: after it nothing more is explained. **How to play** in the pause has
them to read again (`LessonBook`). The order, the gaps and what is lit are in `scripts/gameplay/lessons.gd`
and `arena.gd` (`_look_for_lessons`, `_lesson_spots`), the words in `LESSON_*`. To look at all of them:

```bash
node scripts/godot-run.mjs --windowed --timeout 60 res://tools/shot_lessons.tscn -- out=<absolute folder> locale=ko
```

### Controls — one move stick and two buttons

The move stick is not a fixed pad. It is a **floating stick that appears
where you press.** Dash and the finisher are buttons at the bottom right.
Attack fires automatically at the nearest spirit.

| Input | Role |
| --- | --- |
| Anywhere except the two buttons | a move stick appears where you press |
| Dash button (the hare) | dash in the direction you are walking. Standing still, dash the way you face |
| Finisher button (above it) | from six saved pieces on, throw all that circle the hero ([Finishers](#finishers)) |
| Attack | aims and fires automatically, no extra button |

- The stick is **invisible until you press.** It appears around the press
  point and vanishes on release.
- The dash button takes the touch first, so trying to dash does not spawn
  a move stick.
- The dash button's filling graphic and ready-pop show cooldown.
- **Moonstep.** Dash in the last instant before an attack lands (it would
  have hit within 0.16 seconds of the dash starting) and it costs no heart.
  The night runs at under half speed for 0.6 seconds, up to 40% of the dash
  cooldown comes back (never so much that the next dash is ready before the
  moment of safety has passed), and your hero's next main attack is a heavy
  one for 1.5x damage. A blade saves it until the cut itself reaches a
  spirit, not just its crescent. One moonstep to a dash.

During desktop development, mouse drag is emulated as touch.
`pointing/emulate_touch_from_mouse=true` in `project.godot` makes the
virtual stick work from mouse drag alone.

### Combat and in-run growth

- Each of the six heroes fights with a distinct primary weapon from the
  first fight, plus a lighter sidearm on the other range so every relic
  family and weapon core stays useful in every kit. Up close the primary
  carries most of the output — about two-thirds for the Knight's cannon
  over its chop backup — and all six stay close one-on-one, while grouped
  packs reward the ranged primaries. What differs is range, rhythm, shape,
  and which formation each hero answers.

| Hero | Primary weapon | How it fights |
| --- | --- | --- |
| Moonlit Warden | wide sword cuts | decisive close cone, the reference everything is tuned against |
| Shadow Dancer | alternating twin blades | quick left-right cuts, fastest cadence; each cut knocks up to three small bullets out of the air |
| Beacon Keeper | lantern shotgun fan | broad close burst that falls off fast |
| Silver Moon Knight | heavy cannon shell | slow straight shell, then a delayed blast where it lands |
| Eclipse Mage | orbiting scythe ring | timed full-circle sweeps with a safe hole at the feet |
| Constellation Sage | piercing rifle line | one long bolt through the whole line |

- **The blade throws a crescent.** A swing by the Warden, the Dancer or the
  Eclipse Mage sends a crescent of moonlight on past the tip of the blade,
  to between two and three times the blade's reach (a little over one and a
  half for the scythe's ring), and at most 84 beyond the tip. It carries
  half the swing's damage (70% for the Dancer, whose blades are the
  lightest) and cuts each spirit once, and never one the blade itself has
  just cut, so standing close still pays best. Sidearms throw none.
- **The hands never rest before a guardian.** Reach to a guardian counts from
  the edge of its body, which is wider than most blades are long, not from
  the middle of its feet. With nobody else in range every hero shoots at a
  guardian that stands on the screen, up to 320 away. A shield does not stop
  the hands either, but others are struck first, and skills, circling pieces
  and the finisher wait until it is down.

- Every attack is a visible body action, not just a flash: swords sweep
  through their cut with a carried grip and follow-through, twin blades
  alternate fangs, the crescent sweep rides the orbit pulse, and each gun
  kicks back in its holder's hands and settles. Walking attacks keep
  stepping through the cut; standing attacks stay planted. At rest every
  hero stands upright on both feet, and the same face carries through
  walking, stopping, and attacking. Damage,
  cooldowns, range, and relic balance are unchanged — only the motion is
  new.

- Moon Disc volleys start at power 0 and grow with picked-up cores to
  power 8. Normal fire stays straight: homing unlocks only with evolved
  Starfall, or during Moonfire awakening at power 3 and above. Relic
  families keep their meaning on every hero: Starfall feeds the volley,
  Full Moon the close weapon, Moon Dance the orbiting ring and spreading
  ripple.
- There are 16 relics. Besides raising damage, speed, range, and Moon
  Disc volley power, there are new weapons like Moon Ring and Moonlit
  Ripple.
- Nine **skills** join the gift cards as cycles pass, on the free third
  card. The first time one becomes available it is shown next and marked
  "New skill"; after that roughly one offer in four carries one that is open.
  Each is something that happens, and each deals damage with the same
  multiplier as your other weapons, so one picked late is worth as much as
  one picked early.

| Skill | From cycle | Max | What it does |
| --- | --- | --- | --- |
| Lantern Familiar | 5 | 3 | a lantern spirit circles you and shoots the nearest spirit every 1.5s |
| Moon Ward | 5 | 3 | a bubble swallows one hit, then recharges in 26s (x0.74 per extra stack) |
| Comet Call | 8 | 4 | every 9s (1.4s faster per extra stack) a comet marks and hits the thickest cluster |
| Star Magnet | 8 | 3 | embers, dew, and cores fly to you from 2.2x, 3.4x, 4.6x as far |
| Moon Burst | 10 | 4 | choosing a card bursts moonlight round you (86 wide, +12 per stack) that hurts and pushes back what is near |
| Thorn Bloom | 11 | 3 | a hit bursts thorns that hurt and push back what is near |
| Second Light | 11 | 2 | once a cycle a lethal hit leaves you standing, with 3s of safety |
| Winter Bell | 13 | 3 | every 13s (1.8s faster per extra stack) a ring of frost slows every spirit within 150 by 42% for 2.6s; a guardian feels a third of it |
| Comet Trail | 16 | 3 | a dash leaves three marks of moonlight (up to five) that burst behind you, one after another |

A new skill opens every few cycles, so the endless stretch keeps offering
something you have not seen: two at cycle 5 and 8, one at 10, two at 11, and
one each at 13 and 16.

- Stacking the same relic keeps growing the numbers. Collecting different
  effects unlocks three evolutions that change how you fight.
- Collecting **two different effects on the same attack path** opens
  resonance before the final evolution. Resonant Starfall homes the next
  Moon Disc volley once after a dash, Full Moon turns the next slash
  omnidirectional once, and Moon Dance leaves a weak attack on the dash
  path once. After the final evolution, each path's always-on effect
  continues.

| Evolution | Investment needed | Combat after evolution |
| --- | --- | --- |
| Starfall | learn all 4 Moon Disc effects and reach 6 tiers | opens a homing volley even before power 3, and later Moon Disc investment keeps stacking on the meteor volley |
| Full Moon | learn all 4 slash effects and reach 6 tiers | every third slash that reaches a spirit, and the slash right after a dash, sweep 360 degrees |
| Moon Dance | learn Moon Ring and Ripple and reach 5 tiers | ring and ripple strengthen together and the dash path attacks too |

- Missile power is a separate growth track from relic cards. A normal
  spirit counts as kill value 1, an elite as 3, a guardian as 10. You
  **must pick up** a core dropped at the next table's threshold to gain
  a tier. The table below is the baseline core curve; each hero also
  has native lanes, and the volley takes the wider of the two, so
  Keeper opens with five pellets and Dancer and Eclipse with two at
  power 0.

| Current power | Kill value for next core | Shots | Fire mode |
| ---: | ---: | ---: | --- |
| 0 | 2 | 1 | straight |
| 1 | 3 | 2 | straight |
| 2 | 4 | 3 | straight |
| 3 | 4 | 3 | straight* |
| 4 | 5 | 4 | straight* |
| 5 | 5 | 5 | straight* |
| 6 | 6 | 6 | straight* |
| 7 | 6 | 7 | straight* |
| 8 | max | 8 | straight* |

  \* Fire mode above is normal fire, which stays straight at every
  power. Homing needs evolved Starfall, or Moonfire awakening at
  power 3 and above; a dashed Resonant Starfall still homes the next
  volley once.

- A larger volley does not clone one shot's damage. A per-power total
  damage budget is split across the volley so early bosses do not melt,
  while overall firepower still climbs as tiers rise.
- The first relic pick shows each of the three evolution paths once.
  Later cards prefer missing effects on the path you are growing. Card
  footers show evolution progress, and so does the HUD once the first
  piece of a path is picked.
- Moon Ring circles the hero as something of their own: the Warden's
  swords, the Dancer's fans, the Keeper's lanterns, the Knight's
  shields, the Eclipse Mage's black moons, the Sage's stars. They hit
  what they touch, at the height they are drawn. Fighting forges them
  too, one by one. Those go out at whoever comes near, or are thrown
  all at once: see [Finishers](#finishers).
- Every spirit leaves moonlight embers. A normal ember fills one Moonfire
  pip, an elite ember four. You have to walk up to them to pick them up.
  They lie there as flames cut out of white-edged paper, half as tall as
  the hero, and what you pick up flies into the pot in the corner.
  With more than eight on the ground a new one falls into its neighbour,
  which turns golden once it is worth four.
  Embers, stars and dew follow one rule: **what is seen to touch is
  taken.** The size each of them is drawn in is held against the drawn
  hero, from the soles to the top of the head, along the whole way since
  the last look, so a dash takes what it passes through. An ember can be
  taken 0.2 seconds after it popped up. What lies within a step comes
  flying faster than anybody walks (`PickupMagnet`).
- Ten Moonfire pips raise all weapon damage 22% for 6.5 seconds and cut
  slash and Moon Disc intervals 14%. Collecting more embers during
  awakening extends the duration a little.
- When you are hurt, a spirit can drop Moon Dew. Pick it up to restore
  one heart. Normal dew drops at most once every 12 seconds across the
  whole field. If you are on one heart and there is no dew on the field,
  defeating an elite guarantees one rescue dew.
- Taking a hit at missile power 1 or above keeps relics and **exactly one
  power tier** pops out as an orange core. Reclaim it within 9 seconds
  and most of the lost tier comes back with it — 70% of the next tier's
  kill value, so the rest must be fought for again; miss it and the
  lower power is locked. The HUD counts down the seconds while it lies there.

### Enemies

| Kind | Traits |
| --- | --- |
| 7 normal spirits | original silhouettes. Chase, fast chase, orbit, charge, ranged, and other distinct motion |
| Elites | mix in at random from cycle 2, and the camp elite ember carrier appears from cycle 1. Tougher, leave gold embers. Guarantee one rescue dew only when you are on one heart and the field has no dew |
| 3 terrain guardians + 3 promotions | original per-terrain bosses. Appear at the third beacon. Forest uses chained charges, field uses cross and radial barrages, camp uses fans and opening armor. From cycle 2 the same terrain gets thorn, storm, and siege promotions |
| 3 later guardians + 3 promotions | the places that open from cycle 3 have guardians of their own grammar (see *Guardians of the later places*). The first time you meet one it is the younger form, every time after the grown-up one |

New spirit kinds mix in over time, and a current-terrain raid arrives at
intervals. Each cycle also raises health multiplier, elite chance, and
the simultaneous-spawn cap. From cycle 4 guardians harden faster than
fodder, telegraphs, barrages, and charges pack tighter, and even finished
firepower takes longer to kill. Every guardian attack is telegraphed
first, and hit stun cannot lock the pattern. See *Reading a guardian's
attack* below for how.

### Terrain and day/night

Lighting one beacon in a cycle takes you through a moonlight gate to the
next terrain. Floor, tint, trees, and props actually swap. **Cycle 1 walks
the classic route** (forest, field, camp) through one gate each time, so
the first loop teaches the game and stays the same for everyone. From
cycle 2 a gate is a fork; see *Forks* below.

| Terrain | Dedicated raid | Play it asks for |
| --- | --- | --- |
| Night Forest | surround that leaves the unlit-beacon side open | slip the gap or break toward the next beacon |
| Moonlit Field | both battle lines and casters' crossfire | push one line first and hold the safe half |
| Abandoned Camp | elite ember carrier and wedge escort | ambush the carrier for a large ember, or keep distance |
| Frost Pass | a wall of spirits marching straight in, with a two-lane gap in it | slip through the gap or dash through it |
| Mirewood Marsh | three tight pods rising round you, with a wide gap between each pair | pick a gap and keep moving through it |
| Moonlit Ruins | a group ahead of you, then three seconds later a second group from behind | plan the way out of the first for the second |

Frost Pass and Mirewood Marsh join the forks at cycle 3, Moonlit Ruins at
cycle 4. Each has its own floor, its own trees and stones, four structures
of its own that block the path, and its own light: warm lanterns in the snow,
glowing mushrooms and wisp jars in the bog, gold moon altars in the ruins.

Even inside one cycle, lighting beacons brightens the background
**night → blue dawn → sunrise → day**. Player, enemies, and projectiles
are excluded from the tint so combat readability stays.

### Forks

From cycle 2 lighting a beacon opens **two gates on different rims**. Each
carries the name of the place it leads to, in that place's colour, and
blinks on the small map with that name. The gate you run for decides the next terrain and
the side you arrive on. The gate after the second beacon also names the
**guardian** waiting there, so the route is a choice of boss. A third,
quieter line hints the **memory** waiting in that place — ribbons, chimes,
a kettle, a bell, a boat, a lens — without moving the dodge information.
A new cycle opens somewhere other than where the last guardian fell. The
choices are drawn from the run's seed, so a route is repeatable and
testable.

The classic three places grow their guardian with the cycle. The later
places grow theirs with how often you have met it: the gate names the younger
form the first time and the grown-up one after.

### Beacons and cycles

- Each cycle places one beacon in each of three regions.
- Each beacon needs **1.3 seconds** inside the radius to activate.
- Leaving the radius drains the fill you had.
- After a full charge, choose Safe Kindle or Overcharge. Overcharge is
  the choice to last 6.5 seconds inside the beacon radius against the
  place's own raid formation. Leaving
  the radius drains progress; leaving far away finishes as a normal
  kindle with no reward.
- A successful Overcharge grants a weapon core and extra embers. Overcharging
  all three beacons in a cycle grows guardian loot from one tier to two.
- The first and second beacons each fill one third of the Moonfire gauge.
  If you are already awakened, duration extends 0.5 seconds instead of
  the gauge.
- After the first and second beacons, go to the moonlight gate that
  blinks on the small map. A pursuit pack attaches from the far side of the
  gate; passing through switches terrain and time of day.
- The third beacon locks Moonfire awakening and opens guardian music and
  a health bar.
- Defeating the guardian grants one relic tier from **the guardian's 3-pick-1
  trove**, one card each from Starfall, Full Moon, and Moon Dance, and
  restores one heart.
- After loot, cash out the current record and return, or enter the next
  cycle. The next cycle starts from night again, with a different starting
  terrain and terrain guardian.
- Closing cycle 8 resolves Nari's promise out loud: her signal answers,
  she reaches home, and the kettle is warm. Returning then is the official
  win. Choosing to continue is a voluntary expedition for other forgotten
  roads past the map. There is no time limit or separate final exit.

### Worth leaving the road for (5.0.0)

Every region has one thing beside the road, in the clearing farthest from both
the entrance and the beacon. None is needed to go on, and none can hurt you.

| What | How | What it gives |
| --- | --- | --- |
| Moon chest | stand by it for 0.8 seconds | seven embers and about half a gift, and it wakes a few spirits |
| A chest with teeth | looks the same, then grabs the loot and runs | twelve embers and a gift if you touch it again |
| Heart altar | stand by it for 1.7 seconds | takes one heart, gives one relic pick. It never takes the last heart |
| Potion cart | stand by it for 0.8 seconds | a heart if you are hurt, otherwise Moonfire, otherwise a gift |
| Moon rabbit | bolts when it notices you, for 11 seconds | drops embers as it runs; caught, a weapon core |

- The first region of a run always has the plain chest. After that the run seed
  decides, so a restored journey finds the same thing in the same place.
- The small map marks it with a star that does not blink.

### Small chests (5.4.0)

Now and then a small chest hops out of the ground near the hero: the first about 16 seconds into a run, then one
every 32 to 46 seconds of fighting, and soon after a gate. Stand beside it for half a second and the lid swings up
(`StageChest` cuts the model along its rim). What is inside flies out in a bow and can be taken once it lies on the ground
(`ChestToss`); circling pieces fly to their places round the hero (`MoonRing.bring`). It wakes nobody. Two at most wait at once, and what is left behind at a gate is gone.

What is inside is picked by what would help just then, so it is never something the hero cannot use:

| Inside | When |
| --- | --- |
| Moon Dew, one heart | only when hurt, and the likelier the more hearts are missing |
| A firework | while there are fewer than eight and none lies on the ground |
| Three pieces for the finisher | while the circle is not full |
| Three golden embers, enough to blaze up | always possible |
| A moonburst that throws back whoever is near and clears the shots | when at least three spirits stand close |

- None turns up during a guardian, an open gate or a beacon that is being held.
- It lies in a pool of warm light and the small map shows a little chest.
- A saved journey remembers the ones that stand there and the time until the next.
- Chests that were only scenery in the Abandoned Camp are gone: every chest there is can be opened.

The clock and the draw are in `scripts/objectives/treasures.gd`, what each thing does in `arena.gd`
(`_treasure_wants`, `_on_treasure_opened`). To see one: `tools/shot_stage.tscn -- chest=0..4`.

### The endless stretch: Depth

Past cycle 8 the count is **Depth** (cycle 9 is Depth 1). Cycles 1 to 8 are
exactly the game that shipped; what follows is built to be played for as
long as you like. It gets a little harder every time and there is **no last
step**: whatever carried you through one Depth is a little short at the next,
so a higher score is always a better run and never a longer wait.

- **A gentle curve.** Fodder toughness grows x1.35 a cycle through cycle 3
  and x1.58 a cycle from cycle 4 through cycle 8. Past it, x1.22, and a
  guardian's own extra health x1.10. The elite chance keeps
  climbing towards 80% and never reaches it. The spirit cap stays at 40 for the phone.
- **Night rain.** From Depth 1 shadows gather around you and something
  falls into them a moment later. It comes a little more often at every Depth,
  and more often the longer you stay in one place, so waiting is never the safe
  plan.
- **Heavier blows.** Every fifteenth Depth a hit costs one heart more, and Moon
  Dew gathers a little more slowly at each one.
- **Bigger pay.** Spirits are worth a quarter more at every Depth, and a closed
  cycle pays its own number (see [Time and score](#time-and-score)).
- **A tempo you can read.** A guardian's windups, gaps, bolt speed and charge
  speed harden one step a cycle through cycle 8 exactly as they shipped, then a
  quarter as fast. Left to grow one for one, a cycle-14 windup would last a
  fifth of a second; this way a deep guardian is a little quicker each time
  and still a thing you read and step out of. However quick it has grown, a
  fan, a ring or a charge shows itself for at least 0.45 seconds and a shadow
  lies on the floor at least 0.85 seconds before anything lands in it.
- **Omens.** Each zone carries one rule that changes a single thing, one
  from Depth 1 and two from Depth 5, shown on the world line and on the
  gate that leads there, so an omen is part of the route you choose.

| Omen | Effect |
| --- | --- |
| Blood Moon | more elites, and embers are worth 1.5x |
| Swarm Tide | spirits arrive faster (x0.72 interval) and are weaker (x0.65 health) |
| Iron Night | six fewer spirits at once, and each x1.45 tougher, arriving slower |
| Lantern Bloom | beacons kindle in 60% of the time |
| Dew Rain | moon dew drops 2.2x as often |
| Gale | spirits move 16% faster |

- **Moonless Trial.** Every fifth Depth (cycle 13, 18, ...) the guardian is a
  trial: one more mutation than its cycle grants, and two tiers of loot
  whatever you did at the beacons.

### Guardian mutations

A guardian is a body plus what it has gained. A mutation is one small,
readable rule hung on the move machine every guardian already has, so it
works on any of them. Slots by cycle: none to cycle 4, one at 5 to 7, two at
8 to 10, three at 11 to 14, four after, and a trial adds one. They are drawn
from the seed and never repeat within one guardian, so the same guardian
met again fights differently. Its numeral counts the meetings ("Thornwood
Pursuer II"), the mutations are named in a banner just after it appears, and
they stay under its health bar.

| Mutation | What it adds |
| --- | --- |
| Echo | a volley comes again 0.7s later, turned a little; a run of fans repeats once, after its last fan, and the repeat is drawn beside the volley from the moment it winds up |
| Spiral | the safe gap of each volley turns further round than the last |
| Summoner | at two thirds and one third of its health it calls a pack, within the spirit cap |
| Frenzy | everything it does runs 22% faster |
| Aegis | its whole body shines pale blue for 2.4s and nothing lands, though the hero goes on striking; it never opens during the rest after a volley |
| Meteors | while it rests, burning burrs fall on and around you, their shadows a second ahead of them |

### Guardians of the later places

The three guardians of the places that open from cycle 3 are built from the
same parts as the first three (a fan, a ring, a falling shadow, a dive) and
put together differently. Every one rests for a moment after its pattern, and
that rest is the window to dive in.

| Guardian | Pattern |
| --- | --- |
| Hoarfrost Owl, then Rimecrown Owl (Frost Pass) | glides in wide circles, blows a fan of feathers twice (the second aimed where you fled; the grown-up Rimecrown Owl blows a third, with fewer feathers in each), then dives through where you were standing and perches |
| Mirewood Toad, then Glowcap Toad (Mirewood Marsh) | waddles, then hops at you twice, its shadow going ahead; the third leap is a flop with a wider shadow and a ring of bolts after it, then a long rest |
| Moonstone Sentinel, then Halo Sentinel (Moonlit Ruins) | keeps a little way off, heaves stones high into the air that come down round you (one where you stand), then throws a ring of bolts with a gap facing you, then rests; more stones and a shorter rest as the cycles go on |

### How a blow lands

Every hit has a weight, and the weight decides how it feels, never how much it
hurts. A spray pellet, a familiar or a homing missile is **light**; a hero's main
weapon is **solid**; a Full Moon sweep, a shell, a skill burst or a moonstep's
answer is **heavy**. The heavier the blow, the further the spirit is pushed, the
longer it holds its hurt pose and the bigger the number that hops off it. A felled
spirit is thrown the way it was struck, bounces and goes out in a puff.

| Moment | What happens |
| --- | --- |
| Heavy blow, elite defeated | the picture stops for a few hundredths of a second and jumps the way the blow went |
| Guardian defeated | it shudders, bursts and falls before the loot opens |
| Streak | each defeat within 3.2 seconds of the last climbs one note of a five-note scale |

Stops share a budget of 8% of play time, so a build that lands heavy blows without
pause does not play slower. **Settings** has a switch each for screen effects,
damage numbers and vibration.

**Streak nova.** A streak pays out at 15, 35 and 60 defeats and then every 40.
Moonlight bursts round you, throws back every spirit within 118 and turns the
bullets inside it to sparks. What the burst itself fells keeps the streak alive but
does not count toward the next one. The bar under the streak shows how near the
next nova is, and the streak blinks in its last second.

### Finishers

What circles the hero is a blow that is being saved up. Every defeat, every graze and
every wound of a guardian fills the finisher's gauge, and each twelfth of it forges one more
sword, fan, lantern, shield, moon or star round the hero. **From the sixth on the player may throw
them all with the finisher's button**, which sits over the dash, or go on gathering up to twelve:
the first six go round close by, the others on a wider circle the other way. More pieces are a
harder blow. A press throws everything: the night slows down and goes dark, the whole circle rises
over the hero's head, and it comes down. With fewer than six, or with nobody in reach, the button
shakes its head and nothing is lost. The finisher never goes off by itself.

**What circles also guards.** A spirit that runs into a saved piece uses it up: the piece breaks on them
with a hard blow (12 times a skill's measure, enough for an ordinary spirit of the first nights) and throws
them back, and whoever stands within 40 pixels too (`MoonRing.bumped`). At most one goes every 0.9 seconds,
so a pack does not take the whole circle with it. The six the finisher needs are kept as soon as there are
six, so "ready" never goes away again; only what is gathered on top is used up. Pieces from the Moon Ring
relic strike as well and are never used up. Played by the bot that is three to five of them a minute and as
many finishers as before.

| Hero | Finisher | What it does |
| --- | --- | --- |
| Moonlit Warden | Raining swords! | two swords for each one saved fall point down, one spirit after another |
| Shadow Dancer | Fan whirlwind! | the fans sweep out, round and back, and cut every bullet they meet |
| Beacon Keeper | Lanterns away! | every lantern is lobbed in a high bow and bursts wide |
| Silver Moon Knight | Shields out! | a wall of shields runs outwards and throws the crowd back |
| Eclipse Mage | Moon gulp! | the moons gather where the crowd is thickest, drag it together and shut |
| Constellation Sage | Star downpour! | three stars for each one saved fall out of the sky, and a great one after them |

**The dearer the hero, the grander the show** (`show` in `BladeStorm.STYLES`, drawn by
`StageShots.follow_storm`), and only the show: nobody is meant to hit harder for being dearer. The
Warden, who is free, has the plain rain of swords. Petals stream behind the Dancer's fans. Pillars of
fire stand where the Keeper's lanterns burst. A shield as large as a house comes down before the
Knight's wall runs out. A black sun hangs over the Eclipse Mage, drinks the light and shuts. The Sage's
stars are joined into a figure over a turning map of the sky, and the greatest falls last. The strip
with the face grows with it.

Everything thrown is spent and the gauge starts again from nothing; what the Moon Ring
relic gave comes back after a moment, and each piece of it makes the finisher hit a tenth harder. Where a piece lands, bullets turn
to sparks and what was falling goes out. Fans, shields and moons strike once however many there are,
so twelve of them hit half as hard again as six. All twelve ask for 32 defeats' worth on the first
night, not counting what goes out by itself, and for six more on each later one, up to 80.

**Breaking a guardian.** Blows fill a gauge under the guardian's health bar, fully
while it rests after an attack and at a quarter of that otherwise. When it is full
the guardian breaks at its next rest: it stands still for 2.5 seconds with stars
going round its head and fires nothing. Each break needs a fuller gauge than the last,
so a long fight is not one long opening.

### Reading a guardian's attack

Nothing is painted on the floor. What is about to happen is seen on whoever does it:

- **Shots.** The bolts of the next volley bud round the guardian's body, one for each and each
  on the very side it will fly to. They swell, tremble, are drawn in like a string and go. Where
  there is no bud there will be no bolt, so the way through can be found before anything flies.
  Small casters do the same with their own few shots.
- **A charge.** The guardian turns to you, leans back like a spring and scrapes the ground until the dust
  flies. The way it leans away from is the way it will run.
- **What falls, is thrown or leaps** sends its shadow ahead: wide and faint while it is high,
  dark and as large as the blow when it is about to land.

The warning has a floor. Enrage, frenzy and the cycles can quicken a
guardian's gaps, its bolts and its charges, but a fan, a ring or a charge is
always wound up for at least 0.45 seconds (the first fan of a sequence, the
widest thing a guardian aims, for at least 0.75), and a shadow lies
on the floor for at least 0.85 seconds before anything lands in it. In cycle 1 nothing is
quickened, so every wind-up keeps the length it was made with.

The buds are the volley: they are taken from the angles the bolts are fired along. Growing
volleys add bolts, not width: a fan never spreads past about 70 degrees and
carries at most seven feathers (five when the run is three fans, so the run and
the repeat of its last fan still fit the two dozen bolts the field holds), a
ring or a cross always leaves at least 16 degrees of clear way either side of
the aim (a cross never carries more than eleven arms, a ring never more than
thirty-two spokes), and from cycle 5 the fans that follow the first are
narrower spears, because you are still running when they come. The repeat of
an Echo buds the same way, smaller, between the others while the volley winds up and then until the repeat fires, and
a single aimed shot buds on the side that faces you. A guardian's bolts fly
about a third of the screen's width and fade out: beyond it there is nothing
to be hit by.

### Bullets

Bullets are what the night is made of, and weaving through them while you strike is
the heart of the game. They are little 3D balls that fly at the height of
your belt with a shadow on the floor below, and they read the way they do in a game about
planes: hot pink with a white heart and a streak behind, a colour nothing else in the game
has. The next shot of a spirit swells in front of it before it leaves. A bullet that is
going to hit you where you stand flashes yellow. The more of them fly, the darker
the floor gets. Casters loose a fan the way their buds
pointed, weavers drop one as they circle, wisps let fall a slow ring, chasers spit one
now and then, and a guardian sheds a thin aura for the whole fight and a heavier stream
while it is not winding anything up. A spirit felled from far away throws a last one
back, so a bow has something to dodge too; whoever comes close gets nothing.

**What touches is what you see.** A body is hit inside an oval as wide and as tall as
the figure that is drawn (`Flight`), a little less than its outline, so the hood of a
cloak may be brushed. `tests/test_flight.gd` holds the ovals against the 3D models and
flies bullets at the hero from every side.

**Missiles.** Some guardians and some spirits send rockets that turn after you. A rocket
makes up its mind when it is near and flies straight on, so a step to the side is always
an answer. Your shots and your blade burst it, and one that is led into a spirit goes off
there and hurts that one.

**Solos.** Every few seconds one spirit stops, takes a breath and plays a whole pattern:
rings, turning arms, a curtain with a door that moves, or a run of rockets. Go in through
the gaps and fell the player: its tune goes out with it.

**Things thrown in a bow.** Not everything comes straight at you. From the second night some
spirits throw spiky balls and rockets high over everybody's head, and guardians throw three at
a time. Look at the floor, not at the air: the shadow where it will land is there from the
moment it is thrown, 1.25 seconds before it bursts, and nothing hurts until then. From the fifth night a few slow bullets
fly on from the spot. Whatever somebody has thrown goes out in the air when they fall. Meteors and the
night's rain fall out of the sky the same way.

**Moonlit return.** A bullet that brushes past without hitting is a graze. Each one
quickens your attack for a moment and fills the gold ring at your feet. When the ring
is full, every bullet near you turns round and flies at the spirits, and if you are down
to half your hearts or fewer it brings one back. A hit spills half the ring, and clears
the air round you so that one mistake costs one heart. A moonstep sends back what is
near as well.

The slowest hero always has twice the time it takes to step out of the way of a bullet,
every shot leaves a gap to its neighbours, and mint is never the colour of anything that
hurts. Cover is cover: bullets stop on trees, stones and walls, and when a guardian falls,
everything it threw turns to sparks. The first seconds in a new place are quiet: nothing
ordinary throws until you have had a look round.

### A hero's level

Every hero has a level of their own, and it stays when a run ends. One that was just unlocked or bought
starts at level 1. A hero learns by the second, 30 seconds more for a beacon and 60 for a guardian. The
first level takes 15 minutes and every next one two and a half minutes longer, so the first hour is worth
three or four levels, the tenth one or two, and from level 30 on one takes about an hour. A level adds
1% to that hero's damage, up to 30%, and pays 20 moon shards. The red seal under the face shows it, and
so does the shrine. A save from before 5.3.0 counts its nights for the hero chosen at that moment.

Until 5.2.0 every gift counted as a level, seventy in an hour, and they were gone with the run. In the
code and in saved journeys the gifts of a run are still called `level`.

### Time and score

```text
final score = 1,500 × n × (n + 1) ÷ 2         n = completed cycles
            + beacons lit in the current cycle × 300
            + seconds survived × 12              at most 150 seconds a cycle
            + gifts taken × 120
            + per-kind score of spirits scattered, more at each Depth
```

A completed cycle pays its own number: the first is worth 1,500, the tenth
15,000. Going one deeper is always the biggest thing you can add, and the
choice after a guardian says how much it would be. Waiting pays only for the
first two and a half minutes of a cycle, so nobody climbs the board by
standing still.

Ranks are **S / A / B / C / D**. Thresholds are 140,000 / 60,000 /
20,000 / 6,000. It is an endless-survival game, so rank is not cut by
win/lose or remaining health.

The result screen shows those five lines not only on a loss but also on
a return after a guardian, and pays moon shards on a square-root curve of
score. Longer runs pay more, without one run's gap dominating all
permanent growth. Past cycle 8 the closing line also names the Depth
(cycle 9 is Depth 1), the same count the HUD shows in the endless stretch;
the depth is a caption and adds no points. Below the table a road line
states the waves reached and how many of the six places were remembered,
and a settlement window glows on an official win, waits dim on an early
return, and stays hidden on defeat.

### Save data

| File | What remains |
| --- | --- |
| `records.cfg` | best score and best rank |
| `records.cfg.tmp` | temp file used only while atomically saving the best record |
| `settings.cfg` | language, music and SFX volume, anonymous analytics consent, local cohort start/version, last open day, and D1/D7/D30 check bits |
| `analytics_consent.revoked` | local refusal marker so a save error cannot turn anonymous analytics back on next launch |
| `vault.cfg` | moon shards, every hero's level, 6 boon tiers, unlocked characters, continue-coin balance and grant-transaction ledger |
| `ladder.json` | local top 10 with name, character, app version, score, rank, cycle |
| `ladder.json.tmp` | temp file used only while atomically saving the ladder |
| `chronicle.json` | which story beats, place memories, first-sight lines and endings have been seen (the Chronicle page) |
| `chronicle.json.tmp` | temp file used only while swapping the chronicle in |
| `analytics.json` | allowed events not yet sent after consent. Max 200 events / 14 days; revoked consent deletes immediately |
| `player_identity.cfg` | durable player ID (`MB-` + 32 hex), minted before the first play and shown in full on the moon gate |
| `player_bindings.cfg` | which player ID each signed-in account plays under, keyed by hashed account reference only |
| `journey.<id>.json` | one saved journey per player ID: cycle, hero, relics, growth, score counters and the place it was left at, plus backup, revision and rejected-copy files; a run that ended in defeat keeps an ended marker instead of a resumable gate |

A missing or corrupt save still launches with defaults.

### The moon gate: accounts, guests, and the Hall (4.0.0)

The game opens on a small world that rolls under the feet of the six
heroes, who run for the next beacon with half of the night behind them:
the 3D figures of the game itself, a tap prompt, and five paper charms on
a cord in the corner (Shrine, Shop, Settings, Chronicle, Ladder). Before anything else it mints a durable
player ID; that ID names the saved gate and the Hall rows, and it never
changes on relaunch. A tap opens the gate over that same title: the
sign-in choice — Google, then Apple, then the always-usable guest
door — or, for a cloud-restored account, a returning guest with a
saved gate, or a guest chosen earlier this boot, the account card
with the full ID and the continue options. Unconfigured providers
read disabled rather than missing. The initial cloud save check
owns the card until it resolves: a fetch in flight shows the
checking face, a failure the save error with retry and an explicit
offline door, and no start decision happens before the terminal
result.

- **Guest play works everywhere, including offline.** The gate labels it a
  local guest and never presents it as a registered cloud account. When the
  device supports it, the guest also registers quietly in the background;
  a failure or a missing configuration never blocks play.
- **Platform sign-in appears only where it is real.** Google, Apple, and
  Play Games buttons show up only when the build genuinely supports them,
  each with its own ready state. Linking never merges accounts: a provider
  that already belongs to another player reports a conflict, keeps the
  guest untouched, and offers an explicit switch. Signing out starts a
  fresh guest ID; the previous account's ID, binding, and save stay on the
  device.
- **Continue where you stopped.** The gate resumes the run where it was left:
  the same spot, hearts, relics, gifts that nobody took yet, a lit beacon with
  its way open, a guardian who is still to be fought or the reward of one that
  fell. It is written down with every gift, beacon and guardian, on pause, on
  leaving and when the app goes out of sight; spirits and what lies on the
  ground are met anew. Only while the run is still alive: a
  journey that ended in defeat is marked ended and offers a fresh start
  instead of a free continuation. Starting over with a live save in place
  asks first. Continue coins only revive where you fell, one coin per
  revive, and quitting mid-run always keeps the run.
- **The cloud never takes a run back.** The cloud hears of a run at the gates, on
  pause and on leaving. When both hold the same run, the one that went further stays and nobody is asked.
  Two different runs are the player's choice, with the wave and the time of each. The question comes at
  the title, also when it came up in the middle of a run. Somebody who played as a guest and then signs in
  to an account with a shorter run keeps the longer one.
- **Coming back pays two coins.** A signed-in account that returns after
  twelve hours gets two continue coins, at most once per twelve hours
  since the last claim; days away still pay two, never a stockpile.
  Claiming needs a connection, and the game plays on without the grant
  when offline. On phones, Settings can also switch on a local reminder
  when the next two coins are ready: one notice at eligibility, then
  roughly every twelve hours while away, up to 24 days of scheduled
  notices that refresh whenever the game is opened. Notices stay
  silent while the game is open, never grant coins by themselves, and
  turning them off in Settings cancels everything scheduled.
- **First login opens the gate lodge.** A cloud account that never chose
  its public handle or finished the lesson meets Lumi, the Lantern
  Keeper, in the gate refuge after sign-in: pick the 2–12 character
  handle the register and Hall will remember, walk and dash once on the
  open floor, then step through the moon gate. The lesson touches no
  saved run and spends no coins; a living journey still offers Resume
  against a confirmed fresh start afterwards, and finished accounts
  skip the lodge entirely. Local guests play straight through as before.
  While the phone's keyboard is up the name field and its button lie side by
  side above it. The game never closes the keyboard by itself.
- **A saved run keeps its hero.** A new phone knows the save before it knows
  what was bought. Until then the Warden steps in, and the save goes on
  naming the hero it belongs to.
- **The Hall shows real ranks.** Rows carry the actual hero, score, and full
  player ID, each labeled live, cached, or offline. Equal scores share one
  standing, and the rank chip in the Arena agrees with the board. Local
  bests stay on the device ladder and are never mixed into the cloud board.
  A signed-in account can also claim one permanent public game handle of
  2–12 letters, digits, or Chinese/Japanese/Korean characters; claiming
  needs a connection, and afterwards the handle shows on that account's
  Hall row on every device, including the Hall panel headline next to the
  rank and score. Handles cannot be renamed or moved, and rows
  claimed before handles existed still render honestly without one.
- **Conflicts and offline states are explicit.** When the device save and the
  cloud save differ, the gate shows both and waits for a pick; the rejected
  side is preserved for recovery first. Nothing is overwritten silently, and
  network trouble never pauses a fight.
- **The account card holds link, sign-out, and delete.** Deleting a cloud
  account first needs the cloud's own deletion acknowledgement, then the
  platform sign-in deletion, and only then removes that account's local
  save; any failure keeps the recovery data. The anonymous-metrics toggle
  defaults off, and the privacy and support links open the project's pages.

The legacy online ladder (before 4.0.0) was implemented with Firestore
REST: only when a shipping build included a separate API-key config did
it upload name, character, app version, score, rank, and cycle, and
fetch global top records. That name/rank upload is not the current
Hall. The active 4.0.0 Hall (`mb_hall_v1`) keeps one row per public ID
carrying the public ID, the canonical hero path, score, cycles,
release, schema, and update time — never the legacy typed name or a rank
field — plus the account's claimed public handle when it has one.
Standing is derived from the scores, so equal scores share one
rank. Missing connection or a failed request leaves play and local
records working. Android export has the internet permission on for this
optional feature.

Anonymous game analytics is a **opt-in consent feature** separate from
the global ladder. It only runs when the shipping build's `firebase.cfg`
has `[analytics] enabled=true`, `ingestion_hardened=true`, an https
`ingest_url` and the server's `ingest_key`, **and** the player explicitly allows it. The first start
asks once, before the login card; Settings changes the answer. The address belongs
to the small server in `services/analytics`, which refuses any event that
is not on its list, stops at a fixed number of events a day, and deletes
each one after 90 days. `ingestion_hardened` is set only after that
server was checked live. Name, ladder nickname, purchase/transaction IDs,
device ID, permanent install ID, and free text are never sent. Only a
temporary ID used for app launch and one run records allowed game events
and aggregated D1/D7/D30 return checkpoints. To count the players of a
day, a week, or a month without an ID, the device remembers the last day
the game was opened and marks the first open of each. A run also says on
which story night it began and ended. Returns count only when the
app is foregrounded on the exact UTC calendar D1/D7/D30, and do not
backfill late relaunches. Refuse or revoke and the queue and local
analytics cohort are cleared; rewards and game progress do not change.

2.0.0 had no in-app game-event instrumentation, and the 2.1.0 store
submission also ships analytics disabled because a protected ingest path
was not ready. Do not compare those two versions' event funnels. The
first baseline is the consent cohort of the first version that ships with
that server's address. `pnpm analytics:dashboard` reads the events through
the owner's own sign-in and writes a stats page plus
`builds/analytics/events.jsonl`; go deeper into one version with
`pnpm analytics:report -- --file <path> --version <active-version> --to YYYY-MM-DD`.
`--version` splits play-event app version from retention's first-consent
version, so a return after an update stays in the original consent
cohort. `--to` is the UTC observation end date when the export completed,
and is required. Retention hides rates below a default minimum sample of
20. Deploying the server, the privacy policy, the store data notices, and
confirming release config plus real-device transmission are **shipping
gates** that source code alone does not finish.

### Languages

- Korean (ko)
- English (en)
- Japanese (ja)
- Simplified Chinese (zh_CN)
- Traditional Chinese (zh_TW)

You can change them in Settings during play without restarting.

### UI and story structure (3.0.0)

3.0.0 replaces the 2.x screens and gives the story a shape. This page tracks the current game.

**Everything is paper.** Every window, card, plate and button is a sheet of mulberry paper, dyed and
cut by hand. `scripts/ui/paper.gd` cuts each one while the game runs, from its size and a seed, so no
two share a corner. Scenes do not draw their own boxes; they use the four `World…` controls in
`scripts/ui/`, so changing the look is a change in the kit and not in twenty scenes. The colour of a
button says its role: vermilion is the thing to do, jade is everything else, bare paper with red
letters is something you lose. All of it is written in one hand. Menus and headers carry painted
icons (`assets/custom/ui/menu/`).

**A fight without words on the screen.** The things themselves show how they stand.

- The camera stops at the edge of the map and the hero walks on. Whatever lies in a corner of the screen
  turns thin while they stand behind it (`HUD.make_way`).
- In the corner on the left the hero looks out of a round piece of paper (`HeroTag`). The face laughs on
  a streak, is startled by a hit and gets nervous when one life is left. The lives are paper lanterns
  on a string, and the one that is lost drops off. The twelve notches round the face are the pieces of the
  finisher, and the red seal is the hero's own level, which inks itself on the way to the next one.
- Under it a rocket hangs on a fuse with a knot for every firework (`FuseRow`), and the embers burn in
  a pot whose fire grows (`MoonfireGauge`).
- In the corner on the right is the map, on a torn sheet (`MapSheet`): the place and its omens at the
  head, the night on a red stamp, and along the foot one brazier per beacon, the spirits sent home
  and the time.
- The button for the dash is a moon with a rabbit on it. The moon wanes with a dash and is full again
  when the rabbit can jump.

Words come up only when something changes, and leave again.

**Finding the way.** The map is five screens large, and nothing on the field or at the edge of the
screen points anywhere: arrows were in the way of the fight. The small map in the corner (`Minimap`)
shows the whole place: its ground, roads and water, the part that is on the screen, the hero, the
spirits as red dots, and what is left to do. The next thing to do blinks, and dots walk to it from the
hero: the nearest dark beacon, then the gate, or the guardian while it stands. At a fork both gates
blink, each in the colour and with the name of its place. A firework knocked out of the hand blinks
until it is picked up. A beacon that burns shrinks to a small flame. Over a dark beacon stands a
pillar of light.

Once in a player's life the map is held up large after the first steps (`MapGuide`): here you are,
there is the beacon, this is the way. The night waits, a tap puts the map away into its corner.

**Places you can find your way in.** Every place is laid out before it is
dressed (`RoomPlan`): roads run in from the four gates to a clearing in the
middle, four more clearings lie off them, and ponds and streams fill some of the
land between. Only then does `Room` set the pieces down: a few landmarks big
enough to steer by (a windmill, a great tree, a crystal arch), trees and rocks
in groves with gaps between, a wall of growth around the edge, lamps and signs
along the roads. The road and the water are painted into the ground by one
shader, so they bend freely and never show a tile. The same seed always gives
the same map.

**The night is a 3D stage (5.0.0).** The rules still run on the flat ground they always
had: positions, hits, bullets, timers and saves are 2D. `StageView` (`scripts/stage/`) puts a 3D scene under the canvas and
copies the fight into it every frame:

- `StageSpace` turns a place on the flat ground into a place in the 3D world. The camera
  has no perspective and looks down at 44 degrees from far away, so one step is the
  same length everywhere and the canvas on top always fits;
- `StageRoom` stands a model where the plan of the place has a tree, a house or a lamp.
  Things are as big as they should be beside the hero: a tree stands three heroes high, a
  tent can be walked into, a windmill towers and the lights hang over everybody's head.
  A piece that hides the hero, or a shot close to the hero, turns see-through. Its shadow is baked once, when the
  place opens (`StageShade`), because a live shadow costs a phone too much;
- `StageCast` gives every actor its figure: the hero and the guardians are models of
  their own with their clips, and the weapon hangs on the bone of the right hand
  (`StageHero`). The small spirits of one kind are a single drawing (`StageCrowd`), so
  forty of them cost no more than a few;
- everything that flies is a small model too (`StageShots`, with shapes built in code by
  `ShotShapes`): one drawing for all of one shape, a glow behind it that shows through
  trees and a shadow under it;
- numbers and the HUD are still drawn on the canvas, because they have to
  be read first.

The rules still move flat bodies without a picture. They carry the timing, the squash and the
hop, and a figure does what its body does. One rule had to follow the picture:
the old hit circles sat at the feet, and a figure stands far above them, so a shot from
above crossed a whole head before it counted. The ovals of `Flight` put that right.

On top of that the room is lit as one scene, with moonlight from the upper left:

- lanterns, fires and glowing plants throw a pool of light on the ground
  (`RoomLights`, one node for every pool);
- the air moves: two banks of mist slide at different speeds so walking through a
  room shows its depth, slanted shafts of moonlight sway, and motes drift
  (`RoomAtmosphere`);
- a colour grade over the world (`shaders/stage/grade.gdshaderinc`) deepens the shadows
  with a cool cast and keeps warm light warm. Every paint of the world does it to its own
  colour, because a phone pays dearly for copying the finished screen; the far edge of the
  frame sinks into the dark together with the vignette (`shaders/night_vignette.gdshader`).
  The HUD is not graded;
- where road, water and shadow lie is drawn once when a place opens (`StagePlan`), and the
  floor only looks it up;
- heroes, spirits and guardians wear one ink line and one soft light
  (`shaders/stage/`), so models made one at a time look like one family;
- the light is worked out inside those shaders (`light.gdshaderinc`), not by the engine's lamps,
  and related paints share one shader with a `kind`. A phone needs half a second or more for each
  shader the first time, so there are 12 of them, not 28;
- the first start makes all 12 one after the other (`FirstFires`): every finished one lights a
  beacon on the hills of the opening picture. Later starts fetch them and show no beacon;
- a defeated spirit bursts into moon dust in its own colour (`KillSparks`, one node
  for every burst).

Every terrain describes itself in its `RoomKind` resource (kit, roads, water,
landmarks, mist, shafts, motes), so a new terrain needs its ground and its models and no
new code. The arena's node budget is unchanged in kind: the late-game test still caps the standing node count.

**The story: Why the Moon Sets.** Home is Lantern Hollow. Nari, who keeps its
signal, has been gone for three days and left one note: light the road. Every
night of the story asks a question and a later night answers it, and what a
hint meant is often plain only when you look back.

The story has its own clock. **One fallen guardian is one night**, in any run and
at any cycle, and a night that is over never comes undone. So a run may be
short: the next one begins at the next night. The cycle still decides how hard the
loop is.

| Nights | What happens |
| --- | --- |
| 1–30 | Ten acts of three nights. The moon beside the name of the place fills until night 15 and thins until night 30 |
| 31–90 | The Forgotten Road: twelve written tales, five nights each |
| 91 and on | New tales put together from a caller, a lost thing, a witness, a place and a reason. They never run out |

A night has four parts. A line opens it, over the fight. The first and the last
beacon each hold a clue. The guardian gets a line. Once it is asleep and you have
your reward, the game waits while the people of the village talk, with their
faces and names, and the question of the night closes it. Then you choose to go
home or walk on. Everything can be skipped and read again in the book.

- **The hero you play is one of the six suspects.** On the night of their secret
  the lines change, and you confess instead of asking.
- **The last place of an act is the Secret Forest**: trees, and a deep blue night
  that no beacon pushes back. The road you took still decides which guardian
  waits there.
- **Falling is not empty-handed.** The result screen passes on a line from Nari's
  dream, and shows the question that is still open.
- **An act leaves a small gift** with every run after it (`StoryGifts`): a little
  more Moon Dew, a slightly quicker step, 5% damage, a longer Moonfire, a longer
  moment out of reach after a hit, one relic to start with, one heart, and at
  last a friend who takes one blow for you once a run.
- **Three falls on the same night** bring Lumi with one more heart until that
  night is over.

Who speaks on which night is in `story_nights.gd`; the words are in the
translation table in five languages.

**Everybody has a joke of their own.** The Warden has a plaster on the nose and a gap in the teeth,
the Dancer has a cat's grin with a tooth missing, the Keeper wears a propeller
over his goggles, the Knight went to war in a saucepan, the Eclipse Mage's
stars wobble on springs and the Sage is asleep before the sentence ends. The old
ferryman has a frog on his hat that always makes the same face as he does. The
figures on the stage keep the faces they were painted with: a wolf
pup lets its tongue hang out, and every guardian has something of its own.

**A face for every line.** Each person has eight faces: calm, laughing, shocked,
crying, angry, nervous, smug and thinking. `story_moods.gd` holds one word beside
every line of the ninety written nights, for the lines only one hero says, and for
the pieces the endless tales are made of. `DialogueScene` changes the face with the
line and moves it to match: a laugh bounces, a shock jumps, anger shakes. The
story test counts the words against the lines, so a line added without its face
fails.

**Place memories.** Each terrain keeps one concrete memory beside its beacon:
trail ribbons in the forest, wind chimes in the field, her kettle at the
camp, a signal bell in the frost, a paper boat in the marsh, a signal lens
in the ruins. Each motif stands dim until its beacon burns, and the first
restoration of that terrain in a run speaks its line — kept readable for
three seconds while the fork and guardian lines that share the beacon wait
their turn. Restoring is optional: the story runs on fallen guardians alone and
the official win needs no particular terrain.

**The chronicle.** Entries are written into `chronicle.json` as their moments
occur; a place memory is recorded when its beacon is restored. A discovery or
first-sight line may wait until the screen is quiet, with its record already
kept. The moon gate's Chronicle door opens on the ten acts, a page for each
night: who said what, the question it left, and a stamp with the night that
answered it. Places, spirits, guardians and endings follow, the unmet ones as
blanks. The tales of the Forgotten Road are listed once you walk into them,
and anybody who heard the story of the earlier versions still has it, as the
tale Lumi told.
It has its own save file on purpose: purchases and shards live in the Vault,
whose writes are verified and backed up, and a reading log is not worth that
risk. A missing or unreadable chronicle simply starts empty.

**Hero voices.** Each hero except the Warden has their own line for the first
beacon, a fallen guardian and low health. The
Warden carries Nari's message; the Keeper tends its hearths; the Knight once
guarded its road; the Dancer misses its festival; the Sage charted its
signals; Eclipse recognizes the first missing light. Their line is offered
first; the shared pool fills in after, and no line is ever said twice in a
run.

Store screenshots were renewed for 3.0.0 and match the current screens.


## 4. What this game will not include

The current shipping scope excludes the following.

- Analytics accounts, advertising IDs, and device fingerprinting
- Ads and energy / gacha-style IAP
- Multiplayer
- A manual attack button and a traditional slot inventory
- **Windows / Web builds** (desktop runs are development tests only)

The legacy online ladder was an optional feature that typed a name
with no account; unconnected builds showed only the local top 10.
The current 4.0.0 entry instead identifies each player with the
durable player ID — as a local guest, optionally registered in
the background, or through Google/Apple sign-in where genuinely
configured — and the owned Hall keeps one row per public ID with
no typed name, only the account's claimed public handle when it has
one. Unconnected play still shows only local records.

Seven non-consumables are implemented: Moonlit Supporter, five companion
heroes, and the Lantern Colors pack, plus three consumable continue-coin
SKUs (1, 5, and 10). The free Moonlit Warden alone can play every region
and cycle. Paid heroes are balanced options with different starting
relics and visuals, not a power ladder by price. Continue coins are an
optional convenience that resumes a run where you fell; signed-in
accounts also earn two free coins per twelve-hour return, and you can
start a new run immediately without them. Past Hero Bundle buyers still restore
Shadow Dancer and Beacon Keeper after that SKU left the new-sale list.
All 10 sale products are registered on both stores. Product and verification
boundaries are in [Monetization design](./monetize.md).

## 5. Game states

```text
GATE ──→ PLAYING ⇄ PAUSED
  │           │
  ├─ Shrine   ├─ guardian → loot → return → RESULT → record → restart
  ├─ Hall     │                    └─ continue → next cycle → PLAYING
  └─ Account  └─ health 0 → RESULT ──→ coin continue → PLAYING
                                       └─ start over → fresh journey
```

Android **Back** sends `PLAYING` to `PAUSED`.
Pressing it again from `PAUSED` returns to the moon gate. The app is not
left to quit on its own.
We handle `NOTIFICATION_WM_GO_BACK_REQUEST` and
`quit_on_go_back` is off.

Going to the background (`NOTIFICATION_APPLICATION_PAUSED`) auto-pauses.
Health does not drain during a phone call. The place is saved at that moment, because the phone may close
the game without another word.

## 6. Map

- The map is **1900 × 1180** and the camera follows the player.
- The actual walkable area is `Rect2(90, 90, 1720, 1000)`. Outside is a
  tree belt.
- A seed mixing run, cycle, and terrain builds the edge and interior
  decoration. The same cycle of the same run is reproducible; the next
  cycle changes terrain and decoration layout together.
- Each region is laid out from a plan: roads first, then clearings, water and
  the large landmarks, then everything small around them. Whichever 3×3 camera cell you are in, at least
  two collision structures are visible. Player and spirits walk the
  same circular bounds, and enemy bullets vanish if they hit a structure
  first.
- Beacon positions are re-rolled from cycle number and run seed, preferring
  candidates far from the player in each terrain so the search path exists.
- The objective or the guardian blinks on the small map.
- Because of `expand`, visible horizontal width differs by device, but
  play area and camera limits stay in world coordinates.

## 7. Audio buses

```text
Master
├── Music
└── Sfx
```

Combat, beacon, and UI SFX share the `Sfx` bus.

The music is a village band in Korean folk metres, computed by a script. Each
of the six places has a tune of its own. A tune goes round twice, then the
title theme takes a turn at a quicker step, then the place comes back; the
change always falls on the end of a round. A guardian draws one of three
faster tunes from a bag that does not repeat, and when it sleeps the place
plays on. A near miss, a bullet cut in two, something thrown in a bow and the
finisher can each be told by ear. Each hero's primary weapon
speaks its own voice with the sidearm quieter on its own voice behind it, so
both sound even when both attacks fire in the same tick; hits land with a
crisp knock, and kills, gifts, levels, cores, and overcharge wins each play their
own reward cue. A lost or returned heart, a dash and a Moonstep are heard, and
so is a guardian: it draws breath before it strikes and lands with weight.
Combat runs seven bounded voices with capped polyphony
(primary 3, sidearm 2, impact 4, kill 2, growth 2, hero 2, world 3), rate-limited, ducking under
dialogue, hero lines, and choices, and the title and story stay calm.

## 8. Where each part lives

| Part of the game | Folder in `apps/game/` |
| --- | --- |
| The night: beacons, waves, growth, records | `scripts/gameplay/` |
| Hero, spirits, guardians | `scripts/actors/` |
| The 3D picture of the 2D rules | `scripts/stage/`, `shaders/` |
| Screens and languages | `scripts/ui/`, `localization/` |
| Numbers of heroes, spirits and relics | `resources/` |
| Purchases | `scripts/iap/` |
| Tests, and the bot that plays | `tests/`, `tools/` |

The public history starts with 5.2.0. The 2D game that came before the 3D night
is not in it; [from 2D to 3D](rebuild.md) tells how the one became the other.
