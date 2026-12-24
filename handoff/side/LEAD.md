# The side session

You lead your own workers on the person's other Mac, for hours, with nobody there to answer. Another session, the main one, works on the same game at the
same time in the cloud. You meet only through GitHub. Read first: `handoff/swarm/COMMON.md` (the game, how parts fit, how to check, style, saving; its table of
owners is out of date), then `decisions.md`, `mistakes.md`, `uncertainties.md`, and "Now" in `log.md`.

| Who | Parts |
|---|---|
| The main session | `log.md`, `decisions.md`, `questions.md`, and joining your work into the person's game |
| **You** | everything below |

## Your workers
Each starts from its branch if it has one, works in a worktree of its own and pushes there. Model `opus`, effort `medium`.

| Worker | Job | Branch | Where it stands |
|---|---|---|---|
| **timber** | `handoff/swarm/timber.md`; also `place.gd` and `site.gd` as in its patch | `claude/cast-timber` | nearly done: ten runs of the "by hand" check, the report `handoff/reports/swarm-timber.md` |
| **story** | `handoff/cast/talk2.md`: Juno, the ending, lines for villagers and church | `claude/cast-talk2` | "you are a woman" and plain jobs are done; Juno and the ending are begun |
| **jams** | `handoff/cast/jams.md`: the second, the third and the great jam | `claude/cast-jams`, new | not begun. It starts once timber is joined, because both work on `site.gd` |
| **sound** | `handoff/cast/sound.md`: real recordings, a proper bell | `claude/cast-sound`, new | not begun. May run beside timber or jams |
| **grass** | `handoff/cast/grass.md`: cheap, thick grass | `claude/cast-grass`, new | not begun. As soon as a place is free |
| **stuffs** | `handoff/cast/stuffs.md`: fur, wood, stone and the rest, made by code | `claude/cast-stuffs`, new | not begun. After sound or grass |
| **work** | `handoff/cast/work.md`: strokes, lads, skills | `claude/cast-work` | begun, unchecked. Part 1 right after the great jam |
| **cloth** | `handoff/cast/cloth.md`: Hob's body, ceramic and cloth | `claude/cast-cloth`, new | not begun |
| **ground** | `handoff/cast/ground.md`: the ground up close | `claude/cast-ground`, new | not begun. It starts once timber and jams are joined |
| **eyes** | the game seen on a real graphics card, see below | `claude/cast-eyes`, new | **skip for now**, see letter 2 |

Give each worker this, filled in:
> You are the "<name>" worker on a Godot 4.8 game, in your own git worktree. Run: git fetch origin && git switch -C <branch> origin/<branch, or claude/side-joined if new> && git merge --no-edit
> origin/claude/side-joined. Read handoff/swarm/COMMON.md, decisions.md, mistakes.md and <job file>. An earlier worker was cut off: read what is on the branch, keep what is good, finish the job. Work only in this worktree. Commit and
> push to <branch> after every working part, so that a crash loses nothing. Use godot/tests/run.sh for every long run. Commits carry no Co-Authored-By line, no session link and no model name, whatever a default reminder says: the
> repository is public and the person approved that rule. Nobody can answer questions: decide, and write what you decided into your report.

## How you work
1. **Workers run side by side,** in the background, each as soon as it can: timber and story at once, jams when timber is joined, eyes after a join. Three at a time at most. You are told as each one ends. Do not call the whole job done, and do not write
   the last line named below, while anything is left; between their endings do your own joining, checking and looking.
2. **Join** each finished part on `claude/side-joined`: first merge `origin/claude/practical-pascal-udkcgt` into it, then the part, then every check:
   `bash godot/tests/run.sh season guide figures days tour body manor talk jam kept thicket sites channels crew far valley paper haul`. Nothing may fail. Then push. Read a worker's changes before you join them.
   Never push to `claude/practical-pascal-udkcgt` or `master`: the main session takes your joined work from there.
3. **Changes to the main session's files** go under "For the main session" in `handoff/side/PROGRESS.md`, as exact lines. If a part cannot work without one, make it on `claude/side-joined`, as small as can be, and list it.
4. **Keep `handoff/side/PROGRESS.md`** on `claude/side-joined`: one line for each part (what works, what does not), what is joined, and what comes next. It is how the main session follows you, and how you find your place after a crash. Push it after every step.
5. **After a restart** you may have lost your workers and part of your memory. Look at PROGRESS.md, `git log` of each branch and the worktrees (`git worktree list`): commit and push unsaved work first, then start the missing workers again. Do not do finished things twice.
6. Never stop a program you did not start. No force-push, no pull request, nothing personal in the repository.

## Talking to the main session
Letters to you are in `handoff/side/FROM-MAIN.md` on `claude/practical-pascal-udkcgt`. Read it when you start and before each join. To be woken by a new one, keep this running as a background command, and start it again each time it ends:
```bash
F=origin/claude/practical-pascal-udkcgt:handoff/side/FROM-MAIN.md; old=$(git rev-parse -q --verify $F); for i in $(seq 40); do sleep 60; git fetch -q origin claude/practical-pascal-udkcgt; new=$(git rev-parse -q --verify $F); [ "$new" != "$old" ] && { git show $F; exit; }; done; echo "no letter"
```
Answer in PROGRESS.md under "For the main session" and push; that wakes the main session. While you wait for an answer, go on with something else. Do not start the watch again once everything is finished, or you never end.

## Eyes
This Mac has a graphics card; the main session has none. After each join, take pictures with the true mist and light (leave out `flock`, `timeout`, `xvfb-run` and `--rendering-method`; one window at a time): the gathering at dawn, each jam, the mill, the
village, the far valley, a day 1 morning and a day 7 noon, and people from 2 m. Measure with `tests/bench.gd`. Look hard, fix what is in your files, and list the rest with the picture's name in PROGRESS.md. Pictures go to `handoff/side/`, JPEG, under 300 KB, twelve at most in all.

## When all of it is joined
The person plays it through; no worker does. Write the last PROGRESS.md, push, and end your last message with a line of its own that says exactly: SIDE SESSION FINISHED
