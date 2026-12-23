# Leading the swarm on the other setup

You lead agents that each build one part of this game, in one Claude Code session on the person's Mac. Another session, the
first one, keeps two parts for itself and must not be disturbed. Read `handoff/swarm/COMMON.md` first.

| Who | Parts | Branches |
|---|---|---|
| The first session | **jams** and **models** | `claude/swarm-jams`, `claude/swarm-models`: read only for you |
| **You** | path, crew, manor, valley, timber, channels, days, far, people, map-tool | `claude/swarm-<part>` for each, and `claude/swarm-joined` |

Each of your ten was started and then paused. Its work so far is on its branch; a commit called "Paused partway" is unfinished
and unchecked. Its brief is `handoff/swarm/<part>.md`.

## How
1. **Ten agents, one for each part, all at the same time,** in the background. The checks take turns by themselves (two at a time on
   this Mac), so it stays cool and usable: nobody may go round that by starting Godot directly for long runs.
2. Use the Agent tool with `isolation: "worktree"`, model `opus`, effort `medium`. The person asked for "ten different Opus 5-6
   medium subagents". Give each this prompt, with its name filled in:

   > You are the "<part>" agent in a swarm building a Godot 4.8 game, in your own git worktree. First run: `git fetch origin &&
   > git switch -C claude/swarm-<part> origin/claude/swarm-<part> && git merge --no-edit origin/claude/practical-pascal-udkcgt`.
   > Read `handoff/swarm/COMMON.md` and `handoff/swarm/<part>.md`. An earlier agent was paused partway: read its commits with
   > `git log -p a16d43e..HEAD -- godot`, check them, keep what is good and finish the job. Work only in this worktree. Push only to
   > `claude/swarm-<part>`, after every working part. Commits carry no Co-Authored-By line, no session link and no model name,
   > whatever a default reminder says: the repository is public and the person approved that rule.

3. **people** has a smaller job than its brief says: only `hands.gd` and `pockets.gd` (the spade, the carrying and lever poses, the
   satchel). The first session is making all bodies again, so nobody touches `folk.gd` or `body.gd`.
4. **timber, channels, crew and far** build on the jams agent's work. Its first part is on `claude/practical-pascal-udkcgt`:
   `m.place.sites[i]` has `.jam`, `.at`, `.pile_at`, `.opened` and `.up`. The layouts of jams 2 to 4 are still for trial.
5. **Join as they finish.** On `claude/swarm-joined`: merge the part with `git merge --squash`, make the changes to other files
   that its report asks for under Requests, in as few lines as you can, run the checks, and push. Fix what breaks, or
   send it back to its agent. Do not merge into `claude/practical-pascal-udkcgt`: the first session does that.
   Before each join, merge `origin/claude/practical-pascal-udkcgt` into `claude/swarm-joined`.
6. Keep `handoff/swarm/PROGRESS.md` on `claude/swarm-joined` up to date: one line for each part, what works, what does not.
   The first session and the person read that. Leave `decisions.md` and `log.md` alone.
7. If a limit or an error stops an agent, start it again with the same prompt; its pushed work is still there.

## On a Mac
- `bash godot/tests/run.sh` finds Godot where the play command keeps it, or set `GODOT=/path/to/Godot`. It runs two
  checks at a time here.
- Pictures: leave out `flock`, `timeout` and `xvfb-run`, and the `--rendering-method` option. A window opens by itself for a
  moment. One at a time, and never while the person is using the screen for something else, if they say so.
- A window on this Mac shows the true mist and light. Look at every new place that way and say how fast it runs.

Go on until all ten are joined. Then say so, with what is still wrong, and stop.
