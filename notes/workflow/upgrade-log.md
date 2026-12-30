# Upgrade log

One entry for every run of the `upgrade-game-model` skill, newest first. A run reads the last entries
before it starts and adds its own before it ends. Keep an entry to what the next model needs: scores, what changed,
what was thrown away and why, what is left.


## 2026-12-31 — one tap for a card

**Changed.** Players had to tap a card twice. The window waited until every finger had left the glass, so the thumb that steers kept it shut and the
first tap was lost; and a button only ever hears the first finger, because the engine makes a mouse of that one alone. Now each button listens to
every finger (`FingerButtons`). The second card in a row, which came after a guardian when one was still owed, waits for the next cycle.

**Worth knowing.** `test_card_touch` sends real touches with two fingers. Without the change six of its thirteen cases fail; a test that presses a
button by its signal could never have seen this. On a Pixel 2 with Android 11 the very first tap after the app starts only brings
up the system's buttons and never reaches the game. That is Android; hiding the buttons again makes the next tap disappear too, so leave them alone.

## 2026-12-31 — small chests that open now and then

**Changed.** The user wished for treasure chests to open during a night. There was one find in a place and only some of them were chests, so a
night could pass without any. Now a small one hops out of the ground every 32 to 46 seconds of fighting, close to the hero. It gives what would
help just then: dew, a firework, three circling pieces, golden embers or a moonburst. The scenery chests of the camp, which looked the same and could
not be opened, are gone. A lesson explains the first one, the small map shows them, a save keeps them.

**Measured** with the bot, twelve nights with the same seeds, 5.4.0 and then this: hits a minute 0.37 and 0.40 in the first round, 0.29 and 0.25 in the
fifth; spirits beaten 64 and 67, 157 and 151; finishers 1.5 and 1.8, 2.8 and 2.6. A chest was opened 1.4 times a minute. The night is as hard as before.

**Worth knowing.** Every test passed while the chest did not open at all: it faded away on the spot, because the model is one lump and what
stands before the hero is thinned out. Only a row of pictures a few frames apart showed it. The lump is now cut along the rim when the game starts
(`StageChest`), which gives any one-piece model a lid without a new model. What was inside
then lay before it from one picture to the next; now it flies out, and so do the embers of the big moon chest.

**Films.** `tools/film_play.tscn` films a night for vertical clips. macOS stops drawing a window that lies behind another one, and the film then
repeats its last picture: the tool draws by itself in that case.

## 2026-12-31 — a keyboard that stays

**Changed.** A player could not type a name: the keyboard left each time it came up. The form measured whether it fits above the keyboard and
sent the keyboard away when it did not, "once per height"; the memory of that once was wiped as soon as the keyboard was gone. It hit phones whose
keyboard takes more than 63% of the height. The form never closes the keyboard now, and is one row high while it is up, which fits above 74%.
A tap on the button no longer takes the focus, which had moved the button away under the finger.

**Worth knowing.** The old test asked for exactly this behaviour and called it honest. A rule that acts against the player needs a reason in
the player's words, not only a test.

## 2026-12-30 — hands that never rest before a guardian, and a run that is still there after going home

**Changed.**

- Two reports from players: from the sixth round on the hero hardly attacks a guardian, and a run cannot be gone on with.
- Reach was measured to the middle of a guardian's feet. Its body is wider than most blades are long and grows with the rounds, so short
  weapons stood beside it and did nothing; a shield made it no target at all. Now reach counts from the edge of the body
  (`Spirit.apart_from`), every hero shoots at a guardian on the screen, and a shield is struck but costs no skill or circling piece.
- The finisher picks its targets the same way. Its button could be pressed at a guardian whose feet were too far for the blow itself.
- The run that could not be gone on with: a second picture from the same player showed the result after "Head home". The next gate was
  saved, and then the red button under it, "Go again", threw that save away without asking. It goes on with the saved run now, the choice
  before it says that the run is saved, and Restart in the pause asks once.
- A run saved with a bought hero became the Warden's for good when it was opened before the phone had heard of the purchase. The save keeps
  the hero's name now. A refused "Resume" did nothing at all; the card now shows how things stand.

**Measured** with the bot, the same 24 guardian fights of rounds five to eight before and after: hands at rest 28.8% of the time, then 0.1%;
the longest rest 35.5 seconds, then 3.1; a fight 54 seconds, then 41; hits 37, then 28; deaths 3, then 1.
Ordinary nights stay as they were: hits a minute 0.31 and 0.29 before, 0.32 and 0.29 after (first cycle, fifth cycle).
The game closed about 190 times in rounds one to twelve (`quits=19`): no save refused, none lost.

**Worth knowing.** A bot that only counts hits and deaths does not see a hero who stands idle. It counts the idle hands now. And 190 kept
saves said nothing about the button that deletes one: ask a player for the last screen they saw.

## 2026-12-30 — a first night that explains itself, and circling pieces that are used up

**Changed.**

- The user: people start without understanding anything; map, attack, beacon and items need explaining, and then the game has to go on.
  A filmed first run said why: 37 lines ran across the first 95 seconds, each wiping out the one before. "Touch anywhere and drag to walk"
  could be read for 0.7 seconds, the line about fireworks for 0.4.
- Now the night stands still at the first meeting, the thing itself lies in a pool of light, and a slip of paper beside it says what it does
  (`Lessons`, `LessonCard`). Nineteen of them, one at a time, once in a life; "How to play" in the pause has them all (`LessonBook`).
- The user: whoever bumps into a circling sword should use it up and be thrown back, and saved up they become the finisher. The pieces no
  longer fly out by a clock; contact uses one (`MoonRing.bumped`). At six they are kept.

**Measured** with the bot, the same twelve runs before and after: hits a minute 0.35 and 0.29 before, 0.31 and 0.29 after (first cycle, fifth
cycle); finishers 1.43 and 2.38, then 1.51 and 2.56; kills 67 and 149, then 63 and 149.

**Thrown away.** Lines across a fight as a way to teach. Pieces that fly out every 4.2 seconds: nobody could see why.

**Worth knowing.** What hangs under a node that always runs never pauses. The bot is such a node, so its hero walked on while a slip was up,
and the light seemed to fall beside the beacon. The bot and the test now make the arena pausable.

## 2026-12-30 — what a night costs a phone, and what the game weighs

**Changed.**

- Players, again: the battery goes down fast. The cap of 5.3.0 only helps a screen faster than 60 pictures a second. On a phone with 60 the
  graphics chip takes most of the power, and what counts there is how much is worked out for each pixel of the whole screen.
- The floor asked seventeen pictures for each pixel. Where road, water and shadow lie never changes, so it is drawn once when a place opens
  (`StagePlan`), and the floor asks three, with up to six more only where they show.
- The colour grade copied the whole finished screen and painted it again. Every paint now grades its own colour (`grade.gdshaderinc`), and
  the haze of the far edge lives in the vignette, which covers the screen anyway.
- A place that opened just as the app was put away had no shadows for the whole night: they were waited for in steps of the game, and
  nothing is drawn then. Drawn pictures are counted now.
- The Android package goes from 112.5 to 85.4 MB: light WebP for the pictures that keep every pixel in memory, the two big fonts cut to what
  the game can draw (`tools/cut_fonts.py`), launcher pictures out of the game data.

**Measured** on an iPhone 13 mini with the Power Profiler of Xcode, the same fight for twelve seconds, old and new put on in turn.
The chip goes from 3.7 to 3.0 on average, a fifth less (five stretches of 5.3.0 between 3.56 and 3.83, seven of 5.3.1 between 2.72 and
3.12). The processor stays at 0.5; one stretch of 5.3.1 showed 1.08, and four more did not repeat it. Runs of one version differ by up to a
tenth from one hour to the next, so compare only what was measured in turn.

**Left out.** Drawing the world at 0.7 of the screen saves another sixth of the chip's work, but it changes the look, and the wish was to keep
that. Thirty pictures a second halves the work; a game of weaving through bullets should not do that unasked, but it could be a choice in
the settings.

## 2026-12-29 — pick-ups counted from the picture, the battery, a new icon

**Changed.**

- The user: "make the pick-up judgement exact". One rule in `PickupMagnet.touches`: the drawn size of the thing against the drawn hero,
  along the whole way since the last look. Before, an ember looked fifteen times a second and only at the end of each step, ignored the
  hero for 0.8 seconds, and the head was ten pixels outside the body. `tools/shot_pickups.tscn` lays the boxes over all six heroes.
- Players: the battery goes down fast. The game drew as often as the screen could, 120 times on a new phone, also behind the pause menu,
  and never let the screen go dark. `Thrift` now decides (`docs/setup.md`). Half of all draw calls were four HUD parts of cut paper that
  almost never change; they are kept as pictures (`StillPicture`), and look the same.
- The user: many people do not like the app icon. It was a painted face with nothing of the game in it. Now it is a crescent
  moon with the beacon's fire burning in it, the name of the game as one shape (`tools/cut_app_icon.py`). The user chose it.
- Phones with themed icons (Android 13 and later) showed Godot's robot, because no one-colour icon was ever set. It is moon and fire now.
- A coin paid to stand up again, whose save then failed, could not be used by a second tap: the save carries its second, so the second tap
  looked like another purchase and was refused until the game was started again. The test tapped twice within one second and passed; a slow
  CI machine crossed the second and showed it. The test waits now.

**Measured** on a Mac with a 120 Hz screen, first night, 2424×1080 (`tools/measure_power.tscn`): processor 55% -> 22%, draw calls 412 -> 198.
With both versions at 60 pictures a second the processor goes from 27% to 22%. No phone was measured.

**Thrown away.** For the icon: the Warden rendered from the model with a raised sword ("distorted and odd", said the user, and rightly:
the model is made for a distant camera), a grinning Warden as a smooth vinyl figure ("another feel than the game"), a black figure before
the moon (a hole at 40 pixels), a red sky (the moon became a sun). Show an icon to the user before it goes into a build.

## 2026-12-29 — `/loop-enhance 10`, gifts, the way and the things on the ground

Fourteen rounds with all six heroes on the first, third, fifth and sixth night and story night 12, five of them guardian fights, and
some forty runs of the bot against 5.2.0 with the same seeds.

**Changed.**

- The user: "I chose a skill and it sometimes comes again". Two causes. Gifts that were owed opened one after the other in one pause; now a
  fight of ten seconds lies between two. And a card opened again in the frame it closed in kept a face that was about to be freed, so it
  stood there as bare letters (`WorldFace.let_go`).
- The user wanted fewer gifts: six kills for the first, 17% more each time, at most 38. In six pairs of runs 73 gifts became 57.
- The user: the arrow that says where to go is in the way. No arrow is left on the field or at the edge. The next place blinks on the small
  map with dots walking to it, and once in a player's life the map is held up large and explains itself.
- The user asked what the blue thing does, it was too small to see it being taken. Embers are paper flames half as tall as the hero and fly
  into the pot they fill. Late in a run they covered the ground, so above eight they melt together.
- A player: the star is not taken when I stand right in front of it. The reach was counted from the feet, 22 pixels, and it was drawn in as
  slowly as the hero walks. Now it is counted from the whole body (`PickupMagnet.gap`), 34 pixels, at more than twice walking speed.
- The corner that turns thin over the hero took the blinking mark with it. Only the paper turns thin now.
- A beacon could fill while a gift was open and hand back a pause nobody ends.

- Players: "I left and came back, and my progress was gone", "I was at level 70 and am at 40". Two causes. Only moon gates were saved; now the
  place itself is, with every gift, beacon and guardian and whenever the game is left. And an upload whose answer got lost made the game take
  its own save in the cloud for somebody else's: nothing went up any more, and then it offered the old one without saying which was older. The
  same run now never conflicts with itself, the further one stays.
- The window that asks which of two saves should stay showed no word about either: a label that wraps and has `clip_text` is one pixel high.
  Its test read the text and never the height. Each side now says how far it went, who ran it and when it was saved.
- From a read of the whole save path: a run played as a guest was hidden by signing in; a start without a network meant no upload until the
  game was closed; board and rank requests pushed the save out of the line at every start; a saved run could not be gone on with offline
  before the first lesson; "continue" did nothing while a token was refreshed.
- The user: "level 70 in an hour? It should be three or four", "slower the higher it is", "every character has their own". What was called a
  level is a gift and is called one now. The level belongs to the hero, stays, and adds 1% damage, up to 30%.

**Compared with 5.2.0.** Nine short runs each on the first and third night: four falls before, one now.

**Not explained.** Three long runs of the bot, two of them on 5.2.0, stood still with the picture still running. The bot now says `PLAY FROZEN`
with the state of every panel when that happens. It did not in more than sixty runs since. The pause at the beacon is one possible cause, not
a proven one.

**Thrown away.** A painted blue flame for the ember: the spirits are blue flames too, and it was taken for one of them.

## 2026-12-29 — `/loop-enhance 10`, the finisher in the player's hand

Twenty-seven rounds, then 48 whole runs and 12 guardian fights of the bot, half of them on 5.1.0, with the same seeds. All six heroes on
the first, third and sixth night.

**Changed.**

- Every new place was empty for some fifteen seconds. With nobody near, the next pack now comes from the nearest entrance outside the picture.
- The finisher went off by itself. Now up to twelve pieces circle, and a button throws them from the sixth on.
- The user: "it only goes round and hits nobody". A saved piece now leaves the circle for whoever comes near and is spent. Once six are
  there they are kept, or "ready" would come and go.
- Each finisher has a look of its own, grander with the price of the hero. The strength does not follow the price.
- At the edge of the map the hero stood under the small map. Corners turn thin while somebody is behind them.
- The credits named sound packs that are long gone.
- From the review: three heroes could throw everything at somebody they cannot reach (`BladeStorm.reach_of`), the black sun and the star
  map jumped to the crowd in one frame, and after a fall the saved pieces did not circle until the next kill.

**5.1.0 and this version.** Level and kills a minute within ten per cent on every night, guardian fights as long as before, hits 0.57 -> 0.42 a
minute, empty stretches 0.37 -> 0.30 a minute, a finisher about every 30 seconds.

**Thrown away.** One piece every 2.4 seconds: on the first night nothing was ever left for the finisher. Going for the nearest spirit first:
it stood inside the circle and nobody saw the piece fly.

**A trap of the tools.** A window nobody can see is not drawn, and a whole film showed one frame. The bot now draws before every picture.
Compare versions with `--fixed-fps 60`, or the load of the machine decides who is hit.

**Left for the next model.** Guardians fall in 19 to 30 seconds to a bot. In one of 24 runs it stood for seven seconds before a pickup in the
camp it could not reach. A bot that dodges out of the keeper's range
can make one fight last 80 seconds; compare medians of a dozen. Touch, sound and the speed of a real phone were not checked.

## 2026-12-26 — `/loop-enhance 10`

Twenty-eight rounds in the end: ten, eight replays of a fix, and two more batches of five because the fixes went on. All six heroes, all
six guardians, first night to endless road, nights 1, 4, 12 and 20. No scores: this was polish.

**Changed.**

- Walking into a place shouted the line of its raid ("An ambush!") with nobody there. Each place now has a line of
  its own that says what to expect, and only a raid shouts.
- The first relic of a kind was "Another …! That makes 1".
- With the guardian above the screen the arrow stayed away: it took the body for a circle round the feet, but a figure
  stands up from them. What the small map covers counted as seen too. The arrow also keeps off the gauge below the traits.
- "Ten sets you ablaze" was said to somebody already ablaze. The tails of a guardian's traits touched the gauge below.
- About one map in twenty hid its beacon behind a tree or a tent, and as many their detour. Those spots now move into the
  open.
- The button that leaves a conversation said SKIP in every language.

**Thrown away.** "Your first %s!" for a new relic: one of them is called Second Light. Read a line with every name that
can stand in it.
A heart altar "behind the wagon" was only its arrow lying over the wagon; the altar was off the screen. Look for the
thing itself before moving it.

**Left for the next model.**

- An arrow leaves from the middle of the screen, not from the hero. At the rim of the map, where the camera stops, it can
  stand on the wrong side of the hero or on top of them, and over a wagon it reads as a label. Leaving from the hero puts it
  on their head in the corners; it needs another idea.
- The buttons of the settings are two or three pixels apart. There is no room without smaller buttons.
- The bot calls a heart given to an altar a hit of cause `unknown`.


## 2026-12-23 — 5.0.0, before release

The run the skill was made from, so the scores were given afterwards by the agent that built it,
from pictures and bot runs. Read them as a guess and score again.

| Row | Before | After | Rests on |
| --- | --- | --- | --- |
| Characters | 5 | 8 | boards of all heroes, spirits and guardians on the stage; nineteen face sheets |
| Story | 4 | 8 | ten acts read in five languages; dialogue pictures of eight nights |
| Difficulty | 6 | 8 | the endless road rises forever; bot runs in `notes/plans/5-0-0-story.md` |
| Places | 6 | 8 | tour of the six places in 3D |
| Feel | 5 | 8 | frame by frame films of the play bot; 0.95 hits a minute, the bot spends 35% of a run with a bullet close by while it strikes (24% before) |
| Screens, sound, smoothness | not scored again | | tests only |

**Changed.** The night became a 3D stage over the old flat rules. The story grew from one episode to ten acts, thirty
nights and a road that never ends. Every figure got a joke of its own. Every speaker got eight faces, one word per line
says which.

**Thrown away.** The painted 2D figures of the first 5.0.0: weapons floated beside the hands and the poses looked stiff.
One still picture per speaker: thirty nights with one face felt dead.

Ping-pong eyes and rims stuck on the 3D faces: the user asked why everybody wore glasses. The painted eyes stay as they are.
Bullets in five colours with little faces: on a blue river a blue bullet is a decoration. One hot pink family that
nothing else uses, a white heart, a streak and a dark floor made them readable at once.
A light on the hero's chest for the point that must not be touched, as in games about planes: the user asked what the dot
was. A mark that needs explaining is not a mark. The bullet that is going to hit flashes instead.

Arrows of light on the floor that led to the next beacon: they lay under the hero's feet in the middle of the fight, and
the user found them annoying. A small map in the corner, a pillar of light over the beacon and the pointer at the edge
took their place.
The same white orbs circling everybody: each hero has their own thing now.
A world at the size it was painted: trees twice as tall as the hero, tents nobody could enter, lights strung at the
waist. It was right for flat pictures and looked like toys beside figures that stand up; the user saw it at once. Pieces
now have a `grow` in `tools/pack_storybook_world.py`. When something grows, check four things: the circle that blocks,
the reach of the distance map in `RoomPlan` (a house wider than it measures finds no place at all), what hides behind
the crown, and the border trees at the lower edge.
Pieces that only circled the hero: the user said swords going round and round mean nothing. They are now the gauge of
a finisher that throws them all away. An ornament near the hero has to be about to do something.
Bullets that only fly straight: the user asked for things thrown in a bow, so some now go over everybody's head and the
mark on the floor is what you dodge.
Pictures of the 3D heroes on the title, first painted, then photographed: the user called the faces ghostly. The
title is now a small round world with the real figures running on it, seen from the side and never close up. Animals
that only bobbed up and down were noticed at once, so the frog and the rabbit got bones and a jump
(`tools/stage/joints.py`). Every sprite sheet nobody saw any more is gone from the repo.
A light disc around the rabbits on the moon: they are a faint shadow now, as in the tale.
Dark boxes with gold rims for the interface: they read as made by a machine. Mulberry paper cut by hand, one
handwriting, and things from the world for buttons.
Music by synthesizer over a drum machine: it could have belonged to any game. A folk band in real Korean metres, one
tune a place (`tools/folk_band.py`). An agent cannot hear; it checked tuning in cents, bar lengths, the level of
every line and spectrograms, and the ear is the user's.
Warnings painted on the floor, first as red lines, then as soft coral and mint light: the user called both made by a
machine and would rather have none. Now the shots of the next volley bud round the body on the very sides they will fly
to, a charge leans back and scrapes the ground, and what falls sends its shadow. The rings under the hero, chests,
beacons and pick-ups went the same way. The angles still come from one function, so the test for fair volleys kept
its meaning.
Lines like "Volley complete · 8/8": words joined by dots and nouns without a speaker read as written by a machine. Say it
the way somebody would call it across a room.

Night-blue boxes with gold rims, a row of hearts, pills for gauges and a rounded game font: the user liked the figures
and said the interface looked made by a machine. Same radius, same rim, same gradient on every box is what gives it away.
Now nothing is a box: sheets of dyed paper cut from their own size, one handwriting for all words, and a thing for each
number (a lantern for a life, a knot on a fuse for a firework, a moon that wanes for the dash). Before adding a bar or a
label, ask what object of this village would show it.

**What worked.** One finished sheet as the style reference and one portrait of the person as the identity reference gave
nineteen sheets that look like one hand. Cutting faces: a loose drop or star belongs to the head with the smallest gap,
not to the nearest middle.

**Left for the next model.**

- The jokes on the 3D figures are simple solids glued to the head bone; the faces of the models themselves do not move.
- Meshy batch for the people of the village, who still have no figure on the stage (`notes/plans/5-0-0-story.md`).
- Sound was not touched: nobody speaks, laughs or gasps with their new faces yet.
- Smoothness with a crowd. A phone from 2017 (debug build) runs 59 fps with 14 spirits, 51 with 28, 45 with 40 and 38
  with 60. Before the jokes were put on it was 60, 56, 53 and 40: they are paid for with triangles.
