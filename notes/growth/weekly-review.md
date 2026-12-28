# Weekly growth review

What one weekly run does. The user asked on Dec 26, 2026 for a check every week that also does the
growth work by itself. Follow the [grow skill](../../.claude/skills/grow/SKILL.md); this page adds the
order, the places and the limits. Report to the user in Korean.

## Where

Work in the worktree `.claude/worktrees/growth`, branch `docs/weekly-growth`. Leave the main checkout
alone. Fetch first and bring the branch up to `origin/main`; if a conflict cannot be settled safely,
abort the merge and report it.

## Each Monday

1. **Measure** in the user's signed-in Chrome: Play Console, App Store Connect, and YouTube Studio for
   the five trailers in G16. Use the last complete Monday-Sunday week and the filters of the earlier
   snapshots. At a sign-in page, record the source as blocked and go on. Missing is not zero.
2. **Look at what is pending**: App Review of the two App Store pictures, reviews, rejection notices
   and deadlines. When both pictures are approved and unused, publish them on the live version's page
   (Header and Search Results). The user approved exactly this on Dec 26, 2026; it covers no other
   picture.
   Run `pnpm growth:rank --save` for the search positions.
3. **Judge** overdue tasks and experiments. One experiment at a time. Say when numbers are too small
   to read.
4. **Finish one improvement** for the narrowest step of the funnel. On Dec 26 that was reach: people
   see the app in lists and hardly open its page. Candidates: title, subtitle, keywords and short
   description in five languages; the itch.io package at the current version; a featuring nomination
   draft; a fix for something reviews or crash reports show;
   the app previews for the next version. Do not repeat what the ledger says was tried.
5. **Verify**: `growth:check`, `test:growth`, `check:skills`, `check:hygiene`, `git diff --check`, and
   what AGENTS.md asks for when the game or store texts changed.
6. **Record and commit locally**: state.json, ledger.md, strategy.md; the next review is the next Monday.

## Needs the user's yes each time

A push, a pull request, a merge or a deploy; any store submission other than the pictures in step 2; a
change to a public page or video; messages, review replies, posts and comments; any spending (budget
0 KRW); terms, declarations and account settings; new store screenshots; app telemetry. Prepare these
completely (text, files, destination, how to undo) so that one yes is enough.

## Report

Result first: what was improved, a small table of the week against the week before for both stores,
what could not be read, what only the user can do with its deadline, and at most one question.
