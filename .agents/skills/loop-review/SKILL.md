---
name: loop-review
description: Take a finished or running change of Moonlit Beacon from a fresh main to a merged main. Check what each touched part needs, review the whole diff until a round finds nothing, commit, open a pull request, merge its exact head once CI is green and return to a clean main. Use for "/loop-review", "loop review", "review it until it is clean and merge". For playing the game and polishing what looks off, use loop-enhance; for the stores, use ship-release.
---

# Loop review

One change, from the newest `main` to a merged `main`. The other skills and commands hold the details; this page only
says in which order they run and when to stop.

## What a run may do

The user's `/loop-review` is the yes to commit, push a topic branch, open the pull request, answer its review and merge
it. It is not a yes to a store upload, a release, a deployment, new store screenshots, cleaning up something else, or a
force push of `main`. A topic branch of this loop may be force-pushed after a rebase.

## 1. Start from the newest main

1. `git status --short --branch`. Work that is not yours stays as it is; never stash, reset or discard it.
2. New work: `git fetch origin`, `git switch main`, `git pull --ff-only origin main`, then a branch
   (`feat/`, `fix/`, `docs/`, `chore/`).
3. Work that has already begun: find the merge base and bring it onto `origin/main` only if nothing of the user's is
   overwritten. If it would be, stop and ask.
4. A second worktree (`git worktree list`) may hold a branch that belongs to the same change. Bring it in now, not
   after the review.

## 2. Check what was touched

| Touched | What it needs |
| --- | --- |
| Game rules, scenes, screens, models, effects | its own regression test, and pictures that were opened: `shot_stage`, `shot_ui`, or a round of [`loop-enhance`](../loop-enhance/SKILL.md) |
| Balance, spawning, guardians | the play bot before and after with the same seeds (`play_report.py`) |
| Words in the game | all five languages, `pnpm check:locale`, one picture in another language |
| Touch, sound, speed on a phone | [`/device`](../../commands/device.md); say so if it was not possible |
| Privacy, terms, support pages | `pnpm player-care:build && pnpm player-care:check` |
| Skills, `AGENTS.md`, docs | run every command that is written down; `pnpm skills:sync` and `pnpm check:skills` |
| Growth records | `pnpm growth:check` |
| Everything | `git diff --check`, and before the last commit `node scripts/verify-fast.mjs <log folder>` |

Nothing goes on while a check that is needed fails.

## 3. Review until a round finds nothing

Run [`review-self`](../review-self/SKILL.md) on the whole difference from the merge base, not only on the last commit.
Read it as a stranger would. Look for what is missing as well as for what is wrong: a caller that still expects the old
behaviour, a document that describes it, a test that passes without the change.

Fix a round's confirmed findings together, then repeat only the checks those fixes touch and any that failed before.
The full set runs once more on the final tree. An unchanged tree is not reviewed twice.

## 4. Commit, push, pull request

Follow [`/commit`](../../commands/commit.md): only files of this change, an English subject in lower case after the
type, labels on the pull request. No keys, no `.env`, no `firebase.cfg`, nothing from `builds/`.

## 5. Merge the head that was reviewed

Merge when all of this is true for the same commit: CI is green, no review comment is open, the branch has everything
from `main`, and its tree is the one the last clean round read. Any push that changes the tree needs step 3 again.

Then merge, delete the topic branch, `git switch main`, `git pull --ff-only origin main`, and look at the CI of `main`.
`git status` must be clean at the end.

## Stop and tell the user

- a decision is needed that nobody has made;
- the same finding comes back after two fixes;
- a picture, a device or a check that is needed cannot be had;
- CI fails for a reason outside this change.

Say what is missing. A pull request that is waiting is not a merged one.
