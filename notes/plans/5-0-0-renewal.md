# 5.0.0 renewal

Asked for on 2026-12-23: "이번에 거의 완전 리뉴얼급으로 제대로 보강해줘 100번 순회해서 캐릭터 맵 등 다시 다 만들어도돼
5.0.0으로 가자". 4.1.0 is not released on its own; its combat work ships inside 5.0.0.

## What is wrong now (looked at, not guessed; boards in DevLogs `boards/5-0-0/before_*`)

1. **A place is a floor with litter on it.** One tile repeated over 1900 x 1180 and about 600 small pieces
   scattered evenly. No road, no water, no landmark, nothing that says where you are or where to go. Six places
   differ by tint and by which litter.
2. **Scale is off.** A fallen leaf on the floor is larger than a tree; heroes are taller than most trees.
3. **The beacon, the thing the game is named after, is its crudest picture:** a flat dark ellipse in coarse steps
   under a painted hero.
4. **Three drawing styles at once:** painted heroes, a flat cartoon Lumi, blue-tinted props that ignore the light.
5. **Screens are small print in navy boxes.** Shrine, shop and chronicle ask the player to read 9 px text.
6. **The middle of a run has one verb.** Walk to a beacon, wait, walk to a gate. Nothing on the map is worth a detour.

## Direction

A moonlit storybook: round shapes, clean edges, deep blue night with warm lamplight, readable at a glance. Cute, never
grim. Coral stays danger, mint stays safe. The world is a notch quieter than the heroes and spirits standing on it.

## What changes

| Part | From | To |
| --- | --- | --- |
| Ground | one repeated tile | ground, road and water (or its cousin) blended by a mask painted for each run |
| Layout | even scatter | a drawn plan: a road that joins start, beacons and gates, a pond or stream, clearings, groves |
| Landmarks | none | large set pieces, their own in each place, seen from off screen and remembered |
| Props | tiny, evenly spread | bigger, in groups that belong together, sparse in the open |
| Beacon | flat ellipse | a stone hearth that visibly wakes: cold, kindling, lit |
| Detours | none | small things worth walking to |
| Heroes, guardians | mixed | one hand, one light, one outline |
| Screens | small print | fewer words, larger, one decision at a time |

Held fixed: package name, saves, purchases and their products, account and cloud code, the damage and health tables
unless a round says why, circles for collision, 1,200 nodes, 58 fps on the Pixel 2.

## Order

A. Ground, layout, landmarks (code first with the art there is, then the new art). B. Beacon and gate. C. Heroes.
D. Guardians. E. Detours and run variety. F. Screens. G. Sound. H. Rounds, devices, release.

## Rounds

Each round: what was looked at, what came out, what changed, how it was checked.

### Round 1: the ground, the plan and the title

- Looked at: the six places as whole-map boards and in play, the title on a phone and a tablet, 240 seeded maps.
- Came out: maps were a scatter with no way through; every place shared one shape; five of 2,160 views had fewer than
  two solid pieces; plants alone could pass 600 nodes; the old title was 1,280 small sprites.
- Changed: `RoomPlan` lays roads, clearings and water first; `RoomKit` holds one painted atlas a place; new hearth and
  gate; one node draws everything that lies flat; the title is one painted view. The old terrain sheets, their seven
  tools and their test are gone.
- Checked: 87 of 87 regressions, `test_room_terrain` over four seeds a place, node peak 1,196 before the last trim.

### Round 2: the guardians

- Looked at: all twelve guardians beside the new places, their old state sheets, each state photographed in a live fight
  (`tools/shot_guardians.tscn`, one row a guardian).
- Came out: a guardian was one small drawing pulled about, barely taller than the player, and the same picture whether it
  wound up, struck or rested; shots went for its feet; a beaten one just vanished; a guardian standing in front of the
  player hid them.
- Changed: twelve new creatures, eight drawings each, twice the height; they turn to the player, sink and tremble before
  they strike, land with weight, sit down worn out, and fall asleep when they are beaten. Shots meet the middle of the
  body. The body lets a player behind it show through. The damage and health tables did not change.
- Checked: 87 of 87 regressions; the six-second damage totals of the six heroes are the same as before; the weapons test
  now runs on a fixed clock (178 s to 38 s, same numbers).

### Round 3: the heroes, what they hold and what they pick up

- Looked at: six heroes walking in four directions, their weapons in flight, relic icons, hearts, pickups, spirits and
  Lumi, all at the size a phone shows them.
- Came out: heroes were jointed cut-outs whose arms slid; weapons were small pixel pictures beside painted bodies; the
  dancer's and the scythe hero's colours were the same violet; drops looked like water, not fire.
- Changed: whole painted figures with one outline and no joints; weapons, bullets, relics and pickups from the same
  hand; the scythe hero burns gold; an ember is a flame. The old rig, its packers and its tests are gone.
- Checked: 84 of 84 regressions; weapon reach and damage totals unchanged.

### Round 4: the screens, the entry and the icon

- Looked at: every screen in five languages on a phone and a tablet, the loading and sign-in cards, the lodge, the icon
  under every mask, the launch picture.
- Came out: navy boxes with small print; a flat Lumi and a pixel lodge between painted places; the icon showed a hero
  who no longer exists.
- Changed: carved wood and cloth frames, plump buttons, larger words; the lodge and the gate picture are painted; new
  icon and launch picture; the keepsakes by the beacons are painted.
- Checked: layout tests in five languages; icon limits and safe circle; 84 of 84 regressions.

### Round 5: worth leaving the road for

- Looked at: whole runs. Between beacons there was one thing to do: fight on the way to the next beacon.
- Changed: every place has one detour, in the clearing farthest from the way: a moon chest that wakes what sleeps round
  it, a chest that grabs the loot and runs, an altar that takes a heart for a relic, a potion cart, and a moon rabbit to
  chase. The first of a run is always the chest. A small arrow shows it only from nearby. None is needed to go on.
- Also: Korean lines break between words; a sentence in the banner is half its old size; the ring at the hero's feet
  lies on the ground; the thumb stick, the sparks and the mist are painted like the rest; damage numbers are smaller.
- Came out while testing: the running chest was caught in the same instant it woke, by whoever was standing on it. It
  now leaps clear first.
- Checked: `tests/test_detours.tscn`, 600 cases in the real arena.

### Round 6: what the night sounds like, and the last page

- Looked at: every action that had no sound, every Korean line that broke inside a word, and the story and result screens at the end of a run.
- Came out: losing a heart, dashing, a Moonstep, a heal, a guardian's breath and its landing, a guardian going down, a chest, the rabbit and the gate were all silent. The engine breaks Korean between any two syllables. The result screen had a tiny cottage, a small seal and numbers that did not line up.
- Changed: ten new cues, made by `build_combat_audio.py` with the others, on two more bounded voices. `Words.kept` joins the syllables of a word so a line breaks only at spaces. The result is three columns: the hero on a stage, a ledger with a gold total, and a large seal.
- Checked: 85 regressions, and the ones that compare Korean text now compare the plain text. Every result, chronicle, choice and ending screen was photographed.

### Round 7: the last things still drawn with a ruler

- Looked at: the build on a phone, one relic at a time, and every `draw_arc`, `draw_line` and polygon left in the scripts.
- Came out: the orbs of the Moon Ring were blue crosses, and most of what a relic, a dash or an awakening does was a hard line beside painted art. Each hero's seeking moonlight was a wire outline. The pointers at the screen's edge were bare triangles that all looked alike. Three lines of English ran out of a relic card, and the lines on the left were too faint over a bright field.
- Changed: three small sheets baked by `build_world_assets.py` and one helper, `MoonLight`, that draws from them. Each hero's seekers have a shape of their own: a drop, a crescent, a gem, shot, a sun, a star. A pointer is a bright drop with a sign on it: a flame, a gate, a crown, or a star for something beside the road. The cards are taller, and the quiet lines rest at 70% instead of 40%.
- Checked: `test_skills` opens every relic's card in five languages and fails if a line touches the name or the route. `shot_impact` can now film one relic (`scene=relic:moon_ringx3`), the awakening and a volley.

### Round 8: two readers who had not seen it before

- Looked at: a whole run on a phone, then the whole diff with fresh eyes: one reader for the game code, one for every line of text in five languages.
- Came out, on the phone: the pointer to a chest was drawn over the result screen, and could cover the ember gauge. A long streak stood on the guardian's name.
- Came out, in the code: a chest opened, or a rabbit ran off, behind the result screen and paid nothing after a continue. A defeated guardian was carried asleep into the next place. A hero could stay with both arms up after a cheer. A beacon let go kept its small flame. A chest could stand tilted where a mimic had hopped. A detour's clock ran on under the gate's wipe.
- Came out, in the text: "awakening locked" read as switched off. The six places were called new, and they are rebuilt. The break lesson used another word for the guardian. The heart altar had nearly the shrine's name. A resumed run could say zone 0. Chinese players were told a name could not be Chinese.
- Changed: all of the above. Trails draw one glow a point instead of two.
- Checked: each fix was reproduced first and has a test (`test_detours`, `test_combat_feel`, `test_hero_motion`, `test_beacon_choice`, `test_beacon_compass`).
- Left for a decision: the Eclipse Mage's product text on both stores says crimson rings; they are gold now.

### Round 9: the same fixes on a real screen

- Looked at: the new build on a phone (a crowd, a guardian by day, a core on the ground), and every screen at a tablet's shape.
- Came out: a pointer could stand on the dash button, and its word went under the voice strip. By day the quiet lines on the left were lost in the blossom, because they fade together with their outline.
- Changed: pointers keep off the dash button and the voice strip. The quiet lines rest at 90%.
- Checked: `test_beacon_compass`; photographed again on the phone.

## The 3D rounds

On 2026-12-23 the user dropped the painted 5.0.0 before it was submitted ("새로 3d로 제대로 해보고 싶어") and asked for a
distant camera, so that small bodies read well. 5.0.0 is the 3D version. The rules, the controls, the growth and the
saves are untouched: only what is shown became 3D.

### Round 10: the stage

- Looked at: 46 models made from the project's own paintings, at five camera heights.
- Changed: `StageView` stands a 3D world under the flat one. The painted bodies are put away, and a figure follows each.
  The camera is orthographic, 44 degrees down. A weapon hangs on the bone of the hand, so it can no longer float.
- Checked: `tests/test_stage.tscn` compares the ground of both worlds, in all six places, to under a pixel.

### Round 11: what it costs on a phone

- Looked at: a phone from 2017 (Pixel 2). The first build ran at 35 frames with sixty spirits.
- Changed: shadows of things that never move are baked once; those of bodies are soft discs; the small spirits of one
  kind are drawn together; plants are cards seen from the one side the camera has.
- Checked: 60 frames with 14 spirits, 57 with 28, 49 with the full 40.

### Round 12: three planners and ten developers

- Looked at: every area by a reader of its own, with the bot playing the real rules underneath.
- Came out: the warnings of every guardian were not drawn at all. They lie on the ground, the ground has its own picture,
  and a picture skips whatever has a parent on another layer. Once drawn they came out brown instead of coral, because
  the renderer adds colours up as light. Guns pointed up to 50 degrees beside the shot. A guardian walked in from the far
  end of the map for half a minute. Three evolved guardians had no greeting. The two-dagger hero held one.
- Changed: all of the above; also crowns of trees thin out over the hero, a flyer casts its shadow below it, the head of
  a hero stays clear of the guardian's gauge, and open ground is answered without the slow walk round every rock.
- Checked: `test_stage` now fails if a warning cannot be reached by the ground, or if a guardian starts too far away.

### Round 13: the weakest hero was one people pay for

- Looked at: twelve first loops of the Shadow Dancer by the bot, the same nights with three and with four hearts.
- Came out: with three hearts 4 of 12 lived through the first cycle; more damage changed nothing. With four, 11 of 12.
- Changed: the Dancer has four hearts. Speed, damage and dash are as before.
