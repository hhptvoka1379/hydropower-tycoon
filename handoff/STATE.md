# Where the work stands
For the main session, after a break or a compaction. Read this first, then `decisions.md`, `mistakes.md`, `uncertainties.md`, `questions.md`. Keep it to what is true now.

## Who is doing what (24 December, 11:40 UTC)
| Where | Who | Job | Branch |
|---|---|---|---|
| here | agent **guide** | `handoff/cast/guide.md`: Hob, jobs on the map, pole, a follower test; then the straw, villagers, church | `claude/cast-guide` |
| here | agent **kit** | smoother outlines for Joan, Thomas and Pike, then these three into the game | `claude/cast-kit` |
| other Mac | **side session**, leads its own workers | timber, then jams 2, 3 and the great one, real sounds and a proper bell (`handoff/cast/sound.md`), then the ground up close (`handoff/cast/ground.md`); Juno, the ending, lines for villagers; looks at the game on a real graphics card | `claude/side-joined`, its report is `handoff/side/PROGRESS.md` there |

Agents here are woken by name with SendMessage; they keep their memory. Their copies are in `.claude/worktrees/`.

**Talking to the side session:** write a new numbered letter at the top of `handoff/side/FROM-MAIN.md` and push. It answers in its `PROGRESS.md` under "For the main session"; a background watch here wakes this session when that changes, or when it joins game work.

## Next, in this order
1. Guide says parts 3 and 4 are done: join, every check, push. It is what the person waits for most.
2. Kit is done: look at the three in the game, join. **After the person has played,** the others, one Opus agent each at medium effort, five at most at once: Perry, Edgar, Bram, Will, Dick, Ann, ferryman, foreman, Juno, merry village women, your own hands (a woman's).
   The person has seen the heads and said go ahead. They start from `tools/people/README.md` and `handoff/cast/COMMON.md`.
3. Side session has joined something: read it, make the changes listed there under "For the main session", merge `claude/side-joined`, every check, push.
4. **The person plays it themselves later today (24 December).** No agents playing it through: "too many tokens". Until then the work is the game's logic: what is in must work and pass every check. Few pictures.

## How to join
`git fetch`, read the diff, look for anything that must not go public, `git merge --no-ff`, `godot --headless --path godot --import`, then in the background
`bash godot/tests/run.sh season guide figures days tour body manor talk jam kept thicket sites channels crew far valley paper haul look_people` (add new ones). Nothing may fail. Update `log.md` only if the game changed. Push to
`claude/practical-pascal-udkcgt`. Never change files in the main copy while its checks run.

## Rules that are easy to forget
- Push only to `claude/practical-pascal-udkcgt` and `claude/cast-<name>`. No force-push, no pull request. No AI attribution, session links, model names or personal details in commits or files.
- The person wants short, plain answers, pictures, and things to play. They design; they do not read code.
- Commands for them go in their own code block. Play: `godot/play.sh`. Other Mac: `handoff/side.sh`. Both by the `curl` line at the top of each file.
