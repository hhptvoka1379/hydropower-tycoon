# guide: commands, the rope, Hob, jobs, villagers, the church

**What is there.**
- `\` or `/` opens a line (`scripts/line.gd`, `logic/commands.gd`). Tab finishes a word, Tab again the next. Long answers stand on torn paper. Walking 3.2 m/s, running 7.
- `scripts/guide.gd` knows every place and person, on both sides of the hill, and finds dry, open ground beside them.
- Rope on a log with two by it: laid straight, bound, set right (`scripts/bunch.gd`). Shallows where it lies aground count as bank. Heavier than 650 kg goes to Juno alone. The twine is as it was.
- Hob (`scripts/hob.gd`, his body `hob_body.gd`, when and what `logic/hints.gd`): something new once, once more after 200 s, stuck after 90 s, then twice as long each time.
- Jobs (`logic/jobs.gd`) numbered on the map (`scripts/page.gd`); a number pressed there takes you to it. The pole stands at the job in hand, at the nearest log once the stream runs.
- Straw to a whole roof by his word alone. Home at dusk comes before a job taken up earlier in the day.
- Village (`scripts/villagers.gd`, `villager.gd`): six grown women, four men, three children, a cow, a cart. Church: five on a weekday, nine on a Sunday (days 1, 8).

**Tests.** `guide`, `hob`, `jobs`, `villagers`; `follow` is a player who does only what Hob says: first jam done, every log, in 29 minutes of play,
4 bunches bound (run before the villagers were put in). It calls him whenever she has nothing to do, so he comes far oftener there than for a person. It takes several minutes, so it is not among the everyday ones.

**Known.**
- Crossing the hill crashed Godot twice under load here (exit 134), once in `jobs`, once in `far`. Before it stood "Jolt Physics job system exceeded the maximum number of jobs".
  That warning is there without this work too (9 of 12 runs of the old version), but none of those 12 crashed. `\go` over the hill now stops physics while the
  valley is made. Going on foot through the lane does not. The cause is not proved.
- One of 12 runs of `far` failed on the way home under the same load; not looked into.
- `land.heap` gave errors on the person's Mac for a jam with no logs left (seen in `shots/log.txt`). Not mine, not changed.

**Not checked.** Nobody has played any of it by hand after part 2 here. Speed on the Mac with 23 more people, true light in the church, how his words read in mist.
