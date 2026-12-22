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
