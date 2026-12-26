---
name: upgrade-game-model
description: Review the whole of Moonlit Beacon with fresh eyes and raise its quality end to end, without being told what to look for. Use when a new AI model is out and the user wants it to go over the game, or for "upgrade the game", "review everything and improve it", "make the game better", "/upgrade-game-model". Plays, looks, scores, picks the weakest things, rebuilds them (feel, characters, art, story, difficulty, sound, UI), tests, documents and repeats, then prepares the release and stops at what needs the user's yes.
---

# Upgrade the game

Each time a stronger model is available the user runs this one skill, and the game should come out clearly better:
**more fun to play, funnier and warmer to look at, more worth finishing.** Nobody hands over a list. Find what is
weak, fix it, prove it, and do it again.

The user's standing wishes, in their words:

- Punchy and fun ("타격감있고 더 재밌게"). Every blow is seen, heard and felt.
- Funny, cute, mischievous characters, each with a personality of its own ("재밌고 귀엽고 장난기 많게", "모든 캐릭터
  개성있게"), and faces that change with what is said. Slapstick, never grim, gritty or epic.
- Seen from a distance, simple shapes ("너무 고퀄 아니어도 되고"). A weapon belongs to the hand that holds it.
- A story that keeps you curious to the end, with an Asian feeling, then an endless road whose difficulty never stops
  rising.
- Finished work ("완성도 있는 게임"), with the documents brought up to date in the same change.

## What a run may do

Running this skill is the user's request to **review, build, test, document and commit locally**. The agent that runs it
builds the changes itself: the point is what the new model can do. Everything in [`AGENTS.md`](../../../AGENTS.md)
still binds.

It is **not** a yes to: a push, a pull request, a merge, a store upload or submission, new store screenshots, buying
anything, creating accounts or keys, or signing in anywhere. If the user's message for this run says to ship it, those
steps are covered as far as the message names them. Otherwise finish everything else first and ask once, at the end.

Do not stop in between to ask what to do next. Decide, and say in one line what was decided.

## 1. Know where it stands

1. `git status`, `git log --oneline -15`. Work that is not yours stays untouched; branch off `main` if on it.
2. Read the last entries of [`notes/workflow/upgrade-log.md`](../../../notes/workflow/upgrade-log.md): scores, what
   earlier runs changed, what they left, what was tried and thrown away.
3. Read `apps/docs/docs/game.md`, the newest plan in `notes/plans/`, and the "Rules" of `AGENTS.md`.
4. Import once (`node scripts/godot-run.mjs --import --timeout 540`), or the tools stop with `Identifier … not declared`.
5. Run the checks once so that later failures are known to be yours:
   `node scripts/verify-fast.mjs <log folder>`.

Logs, pictures and temporary builds go to the storage the user's own instructions name, not into the repo.

## 2. Play it and look at it

Never judge from code. Take the numbers and the pictures **before** touching anything, and keep them for the comparison.

| To see | Run (each file explains its own arguments at the top) |
| --- | --- |
| How a run goes: hits, beacons, bosses, stuck, frame time | `tools/play_bot.tscn`, every hero, several seeds, early and late cycles |
| Whether growth keeps pace with the night | `tools/soak_run.tscn` |
| Whether every place is offered evenly | `--script res://tools/route_stats.gd` (a script, it has no scene) |
| The 3D stage, per hero and place | `tools/shot_stage.tscn` |
| Guardians, telegraphs, skills, blows | `shot_guardians`, `shot_telegraphs`, `shot_skills`, `shot_impact` |
| Screens and panels | `shot_ui`, `shot_hud`, `shot_hero_panel`, `shot_dialogue`, `shot_journey`, `lodge_review` |

```bash
node scripts/godot-run.mjs --windowed --timeout 60 res://tools/shot_stage.tscn --fixed-fps 60 -- hero=warden place=forest crowd=12 out=<folder>
node scripts/python.mjs -B apps/game/tools/board.py <board.png> 3 <pictures…>
```

Open the boards and really look. Then run the app on the emulator or a phone (`/device`) once: touch, sound, loading and
frame rate only show there. A debug run on somebody's own phone can write records; never finish one.

## 3. Score it, honestly

Give each row 1 to 10 **with the picture or number it rests on**, as five people: a child of nine, a parent on the bus, a
player with 300 hours, an artist, a writer. Write the table into the log.

| Row | Ask |
| --- | --- |
| Feel | Does a blow land? Is it clear what hit me and why? |
| Fun of a run | Does something new happen every minute? Are the choices real? |
| Characters | Would I know each from its silhouette? Does each make me smile? |
| Places | Can I tell where I am? Is the path readable? |
| Story | Do I want the next line? Does every face fit its words? |
| Difficulty | Fair at first, never flat, always rising on the endless road? |
| Screens | Readable at arm's length, nothing cut off, in all five languages? |
| Sound | Any silence that should not be one, any sound that grates? |
| Smoothness | 60 fps with a crowd, no hitch at a first use? |

Take the **three lowest** rows, and for each the one change that would move it most. Prefer one thing a player notices at
once over ten tweaks. A new model should also redo the thing earlier models could not do well: the log says what that was.

## 4. Build

- One improvement at a time: build, look, play, compare with the picture from before, keep or throw away. Go round
  **at least ten times** on whatever the player sees most.
- Feature, art, sound, words and test land together. No gray boxes, no debug text.
- What each part is made with:

| Part | Where |
| --- | --- |
| 3D figures and props | `apps/game/tools/stage/`: `heroes.py`, `props.py`; the joke each figure wears is in `jokes.py`, its solids in `charm.py`; then `split_glb.py` and reimport |
| Faces in dialogue | one sheet of eight per person in `notes/workflow/muse/art/…/faces/`, cut by `tools/pack_faces.py` |
| Which face for which line | `scripts/gameplay/story_moods.gd`, one word per line |
| Story | `scripts/gameplay/story_nights.gd`, words in `localization/moonlit.csv` (five languages, every one of them) |
| Difficulty | `scripts/gameplay/hostile_pace.gd`, `expedition.gd`, and the play bot before and after |

- New pictures come from the image service the user named last (see memory). Upload our own picture as the reference,
  describe an original design, never name another work's characters. If the service is overloaded, go on with something
  else and come back. Do not open a paid model service unless the user said it is free to use now.
- A new asset is recorded in `apps/docs/docs/assets/manifest.md` and `apps/game/tools/custom_asset_contracts.json`.
- The rules in `AGENTS.md` that are easy to break here: locked values, no comments in `project.godot`, no "Phase",
  no model names in documents, the package name, clips silent and under 1 MB.

## 5. Prove it

1. The same bot runs and pictures as in step 2, next to the old ones. A number that got worse needs a reason or a fix.
2. Every new behaviour has a test that fails when the behaviour is taken out.
3. `node scripts/verify-fast.mjs <log folder>` is clean.
4. Score the table again. If one of the three rows did not rise by two, go back to step 4.
5. Read the whole diff once more as a stranger (`review-self`), until two rounds in a row find nothing.

## 6. Write it down

- `apps/docs/docs/game.md` and every page that says how something used to be; the newest plan in `notes/plans/`; the
  store text if a player would notice the change.
- One entry in `notes/workflow/upgrade-log.md`: date, scores before and after, what changed, what was thrown away and
  why, what is left for the next model. This is what makes the next run better than this one.
- If the skill itself was missing something, fix the skill, then `pnpm skills:sync` and `pnpm check:skills`.
- Commit locally in sensible pieces.

## 7. Release

Lock version and build numbers, list which store screenshots no longer show the game, and prepare the release notes in
five languages. Then:

- the user asked to ship in this run: follow [`ship-release`](../ship-release/SKILL.md) to the submission;
- otherwise: show what changed with two or three pictures, and ask one question, whether to ship it.
