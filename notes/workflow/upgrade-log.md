# Upgrade log

One entry for every run of the `upgrade-game-model` skill, newest first. A run reads the last entries
before it starts and adds its own before it ends. Keep an entry to what the next model needs: scores, what changed,
what was thrown away and why, what is left.


## 2026-12-23 — 5.0.0, before release

The run the skill was made from, so the scores were given afterwards by the agent that built it,
from pictures and bot runs. Read them as a guess and score again.

| Row | Before | After | Rests on |
| --- | --- | --- | --- |
| Characters | 5 | 8 | boards of all heroes, spirits and guardians on the stage; nineteen face sheets |
| Story | 4 | 8 | ten acts read in five languages; dialogue pictures of eight nights |
| Difficulty | 6 | 8 | the endless road rises forever; bot runs in `notes/plans/5-0-0-story.md` |
| Places | 6 | 8 | tour of the six places in 3D |
| Feel, screens, sound, smoothness | not scored again | | tests only |

**Changed.** The night became a 3D stage over the old flat rules. The story grew from one episode to ten acts, thirty
nights and a road that never ends. Every figure got a joke of its own. Every speaker got eight faces, one word per line
says which.

**Thrown away.** The painted 2D figures of the first 5.0.0: weapons floated beside the hands and the poses looked stiff.
One still picture per speaker: thirty nights with one face felt dead.

**What worked.** One finished sheet as the style reference and one portrait of the person as the identity reference gave
nineteen sheets that look like one hand. Cutting faces: a loose drop or star belongs to the head with the smallest gap,
not to the nearest middle.

**Left for the next model.**

- The jokes on the 3D figures are simple solids glued to the head bone; the faces of the models themselves do not move.
- Meshy batch for the people of the village, who still have no figure on the stage (`notes/plans/5-0-0-story.md`).
- Sound was not touched: nobody speaks, laughs or gasps with their new faces yet.
- Smoothness with a crowd. A phone from 2017 (debug build) runs 59 fps with 14 spirits, 51 with 28, 45 with 40 and 38
  with 60. Before the jokes were put on it was 60, 56, 53 and 40: they are paid for with triangles.
