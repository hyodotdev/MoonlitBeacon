---
name: loop-enhance
description: Play Moonlit Beacon for N rounds, look at the pictures of every round, catch what a player would call odd (staging, combat, guidance, words, screens), fix the cause and replay until it is gone. Use for "/loop-enhance [N]", "loop enhance", "go round the game and fix what looks off", or a polish pass before a release. For a full review and rebuild with a new model, use upgrade-game-model.
---

# Loop enhance

`/loop-enhance 10` plays ten rounds; without a number, play ten. A round is one stretch of the real game that was
played, **looked at**, judged and settled. A round that only ran without an error is not a finished round.

This is polish: find what looks or feels wrong and put it right. It does not add features, change a locked value or
redesign a part. When a finding needs that, write it down for `upgrade-game-model` and go on.

## What a run may do

Fix and test in the working tree. Commit, push, pull request, store upload and new store screenshots follow
[`AGENTS.md`](../../../AGENTS.md) and the user's own words; running this skill is not a yes to any of them.
Work that is not yours in the tree stays untouched.

## 1. Get ready

1. `git status`, then read "Thrown away" in [`notes/workflow/upgrade-log.md`](../../../notes/workflow/upgrade-log.md),
   so that a look the user already refused does not come back as a fix.
2. Import once. Without it, or after a pull that added scripts, the tools stop with `Identifier … not declared`:

   ```bash
   node scripts/godot-run.mjs --import --timeout 540
   ```

3. Choose an absolute folder for the evidence: the storage the user's own instructions name, otherwise
   `$PWD/builds/loop-enhance/<date>` (not in git). Pictures and logs never go into a commit.

## 2. Play a batch

Five rounds at a time, so that later rounds meet the fixes of earlier ones. Each round films the bot every second and
a half, keeps its hits and guardians as separate pictures, and writes its numbers. Sixty seconds of play take about
forty to run. Two windows at once is the limit; more of them slow each other down and spoil the frame times.

```bash
OUT="$PWD/builds/loop-enhance/$(date +%F)"
round() { # number, hero, seed, starting cycle, then more bot arguments
  local n=$1 hero=$2 seed=$3 start=$4; shift 4
  mkdir -p "$OUT/r$n"
  node scripts/godot-run.mjs --windowed --filter-noise --timeout 150 res://tools/play_bot.tscn --fixed-fps 60 -- \
    runs=1 speed=1 first=60 shots=1 film=1,90,999 "out=$OUT/r$n" "tag=le_r$n" \
    "heroes=$hero" "seed=$seed" "starts=$start" "$@" > "$OUT/r$n/log.txt" 2>&1
  node scripts/python.mjs -B apps/game/tools/board.py "$OUT/r$n/board.png" 4 "$OUT/r$n"/*.jpg
}
round 1 warden 11 1 story=1 & round 2 dancer 12 3 & wait
round 3 keeper 13 5 & round 4 knight 14 3 gauntlet=1 guardians=0 & wait
round 5 eclipse 15 8
grep -hE "PLAY   |SCRIPT ERROR|godot-run: exit" "$OUT"/r[1-5]/log.txt
```

Pictures of the hits, zones and guardians are in `builds/play/le_r<n>/`, the numbers in `builds/play/le_r<n>.json`.

Change the mix from batch to batch, so that ten rounds see:

- all six heroes: `warden dancer keeper knight eclipse sage`;
- a first night (`starts=1`), the middle (`3`, `5`) and the endless road (`8`, `14`);
- at least three guardians: `gauntlet=1 guardians=<place>`, 0 forest, 1 field, 2 camp, 3 frost, 4 marsh, 5 ruins;
- the story told (`story=1 night=<n>`), and seeds that were not used before.

With each batch also run these. The first plays to the end of a run without a window, for what one minute cannot show:

```bash
node scripts/godot-run.mjs --filter-noise --timeout 280 res://tools/play_bot.tscn -- runs=3 seed=21 speed=6 loops=1 tag=le_full starts=1,3,5
node scripts/python.mjs -B apps/game/tools/play_report.py builds/play/le_full.json
node scripts/godot-run.mjs --windowed --timeout 100 res://tools/shot_ui.tscn -- ko
node scripts/godot-run.mjs --windowed --timeout 60 res://tools/shot_dialogue.tscn -- night=8 slot=end hero=warden locale=ko "out=$OUT/dialogue"
```

`shot_ui` writes to `builds/shots/ui/<locale>/`. Take another language and another night with each batch.

## 3. Look

Open the board of every round, then the single pictures where something seems off. Ask:

1. **Bodies.** Does everyone face whom they fight or speak to? Is a weapon in its hand? Do feet match the travel? Does
   anybody jump to another spot, change size, or stand inside something?
2. **Blows.** Does a blow show where it lands? In a `hit_*` picture, can I see what hit me, and could I have seen it
   coming?
3. **Bullets and effects.** Do bullets stand out from the floor in this place? Does an effect hide the hero?
4. **Guidance.** Would a first-time player know where to go from this picture alone? Do messages pile up or stay too long?
5. **Words and screens.** Anything cut off, overlapping, left in another language, or a face that does not fit its line?
6. **Pace.** A stretch of five seconds where nothing happens? A guardian that falls before it shows its moves?
7. **Numbers.** `stuck`, `lulls`, `soft locks`, one cause behind most hits, `frame_max_ms` far above the other rounds.

A finding is a lead, not a verdict. Known false alarms:

- The row of small buttons along the bottom edge and the green numbers at the lower right belong to debug builds
  (`scripts/dev/`). They cover the line somebody speaks; judge that line in `shot_dialogue` or `shot_ui`.
- The bot stands where a person would not, and dies early on a hard seed. Its deaths compare two versions of the game;
  they do not say how a person would do.
- One dark picture with a place name on it is the crossing between two places.
- A slow frame while two windows run, in the first second, or in a run with `speed` above 1. Play that round again alone
  at `speed=1` before believing it.

Sound, touch and the speed of a phone cannot be judged here. Say so in the report, or check them with `/device`.

## 4. Fix the cause

- Group findings by cause. Something the user complained about before comes first, then what a player meets most often.
- Bring it back with the same hero, seed and start **before** editing. Timing moves a little between runs, so look for
  the same moment, not the same frame.
- Fix it in the code that owns it, not for one hero or one place.
- Leave a test behind that fails when the fix is taken out.
- If a fix fails twice, the cause is wrong: film that moment closely (`film=<second>,2,60`) before a third try.
- Words change in all five languages of `localization/moonlit.csv`.

## 5. Replay

Play the round again with the same arguments and a new number, and put the old and the new picture side by side with
`board.py`. A fix that brings another fault is not finished. Then play the next batch on the fixed tree.

Keep one line per round in `$OUT/rounds.md`: number, arguments, what was seen, cause, fix, and the picture that shows it
gone. "Nothing found" is a valid line only for a board that was opened.

## 6. Finish

The loop ends when both hold:

- N rounds were played, looked at and settled;
- the last batch ran on the final tree and left no open finding.

If the last batch still finds something, fix it and play another; N is the least, not the limit. If the same finding
survives three batches, stop and tell the user what was tried.

Then run `node scripts/verify-fast.mjs <log folder>` and read the whole diff once more (`review-self`). What was tried
and thrown away goes into `notes/workflow/upgrade-log.md` under a dated entry, with what is left for the next model.

Report to the user, in player terms first: how many rounds, what changed with a picture from before and after, what is
still open, and what was not looked at.
