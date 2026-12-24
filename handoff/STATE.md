# Where the work stands
For the main session, after a break or a compaction. Read this first, then `decisions.md`, `mistakes.md`, `uncertainties.md`, `questions.md`. Keep it to what is true now.

## Now (24 December, 19:15 UTC)
- **All building is done by the side session on the other Mac.** The person wants it so: "don't use our agents put it in the mailbox to be picked up". No agents here. The main session writes letters, reads what comes, checks it, joins it, and answers the person.
- **Usage:** the person said 10% of the five hours were left at 13:10 UTC. Do little: wake, join, push, one short answer.
- **The person plays later today,** from the play command (`godot/play.sh`). No agent plays the game through: "too many tokens". They have not yet said anything about Hob, the village, the new faces or the walks.
- **19:15 UTC: strokes, great jam, sounds, grass and `\credits` go into the person's game.** Joined from side-joined 7f51b48 and cast-work 45d2df0; the lads' help (6b830fb) is not in it. Letters 10 and 11 were unanswered: the other Mac pushed nothing after 17:37 UTC.
- **Their exporter** on the other Mac misses the transcripts of `side.sh`. They have a prompt for Claude there that finds out why; change `side.sh` once they bring back its answer.
- **In their game now:** Hob, jobs on the map, red-rag pole, `\skip`, village and church, roof help, Joan, Thomas and Pike with new bodies, Juno's last days and the ending (after the great jam), a real bell, the finished logs, the strokes, the great jam, real sounds, thick grass, `\credits`.

## The mailbox
Letters go at the top of `handoff/side/FROM-MAIN.md`, numbered; the last is **12**. Push them to the work branch. It answers in `handoff/side/PROGRESS.md` on `claude/side-joined`; it had read 1 to 6 at 13:10. A letter gets answered in seconds to half an hour.
To be woken: `bash handoff/side/watch.sh` in the background (ends at a letter, joined game work, or 75 minutes of silence; start it again each time). Besides that an hourly scheduled task looks in at minute 7.

## What the other Mac does, in this order (letter 9)
| Job | Sheet in `handoff/cast/` | State at 19:15 |
|---|---|---|
| great jam, later jams 2 and 3 | `jams.md` | great jam in the game; by hand, crew and stages at work |
| one strong stroke every 2 s; lads who help you pull; skills from side jobs | `work.md` | strokes in the game; the lads' help on `claude/cast-work`, not joined |
| real sounds, nothing made by a program | `sound.md` | in the game; some things still silent |
| Hob ceramic, people in living skin, woven cloth for all | `cloth.md` | Hob and cloth made on `claude/cast-cloth`; people wrongly ceramic there, letter 11 puts it right |
| Juno made again | `horse.md` | asked for in letter 11 |
| cheap grass | `grass.md` | in the game |
| fur, wood, stone and the rest by code | `stuffs.md` | not begun |
| ground up close | `ground.md` | last |

## After that
1. The other characters: Perry, Edgar, Bram, Will, Dick, Ann, ferryman, foreman, village women, your own hands (a woman's), with proper walks, from `tools/people/README.md` and `COMMON.md`. After cloth is in and the person has seen the first three.
2. Whatever the person says after playing.
3. When everything is in, delete the hourly scheduled task.

## How to join
Work in a worktree of your own (`git worktree add --detach <folder> origin/claude/practical-pascal-udkcgt`), never in the main copy, and push with `git push origin HEAD:refs/heads/claude/practical-pascal-udkcgt`. Add new `.uid` files.
`git fetch`, read the diff, look for anything that must not go public, `git merge --no-ff`, `godot --headless --path godot --import`, then in the background
`bash godot/tests/run.sh follow sounds villagers hob jobs ending season guide figures days tour body manor talk jam kept thicket sites channels crew far valley paper haul look_people work grass great` (add new ones). Nothing may fail; `haul` takes 13 minutes and each part of it now starts on day 1; `great` takes 16 minutes and by hand it passes only sometimes. Update `log.md` only if the game changed. Push to
`claude/practical-pascal-udkcgt`. Never change files in the main copy while its checks run.

## Rules that are easy to forget
- Push only to `claude/practical-pascal-udkcgt` and `claude/cast-<name>`. No force-push, no pull request. No AI attribution, session links, model names or personal details in commits or files.
- The person wants short, plain answers, pictures, and things to play. They design; they do not read code.
- Commands for them go in their own code block. Play: `godot/play.sh`. Other Mac: `handoff/side.sh`. Both by the `curl` line at the top of each file.
