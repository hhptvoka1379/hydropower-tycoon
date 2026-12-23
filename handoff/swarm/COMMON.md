# Rules for the swarm

Twelve agents build this game at the same time, each in a copy of its own. Read this, then your own brief
(`handoff/swarm/<name>.md`), then `decisions.md` (what the person decided, in their words), `decisions/two-hours.md`
(the shape of the game) and the parts of `docs/research/england-1670s.md` that touch your job.

## The game
A first-person 3D Mac game in Godot 4.8, GDScript. Rural England, 1670s. A jobbing labourer clears debris jams from a
stream in return for a home. Quiet, exploratory, heavy and satisfying work, neighbours with dry humour. The person has
strong taste. **Never** add a HUD, counters, arrows, quest lists, panels, icons, an overlay on the screen, a clock or a
generic typeface. The only writing is speech above heads in Fell lettering (`folk.say`), and ink on paper in your hands.
Bright by day; dim and misty at dawn and dusk. Trackpad and mouse must both work: click, never hold a button down.

## How the parts fit
- `scripts/main.gd` is the player's hands and the frame loop. It loads each part named in `PARTS`, sets `part.m` to
  itself, then adds it. A part may answer `use(kind, thing)`, `tool(kind, thing, tool, at)` and `shout(words)`; see the
  comment there. Everything else a part does in its own `_ready` and `_process`.
- `logic/tale.gd` (as `m.tale`) is what has happened. Tell it, ask it, or listen to `m.tale.told`. The list of events
  is at its top. Use those names exactly. Need another? Put it in your report.
- To make something clickable: a `StaticBody3D` on collision layer 2 (solid) or 16 (touch only) with metas `kind` and
  `thing`, as `_body` in `scripts/place.gd` does. Clicking within 4.6 m reaches your `use` or `tool`.
- People: `Folk.at(land, x, z)`, `.person(coat, breeches, hat, tall)`, `.say()`, `.go()`, `.turn_to()`.
  Existing ones: `m.folk("bram")`, `"tomas"`, `"pike"`, `"lad0"`, `"lad1"`.
- Purse: `m.pockets.pence`, `m.pockets.buy(cost)`.
- Places: `m.land.spot(name)`, `m.land.layout`, `m.land.height(x, z)`, `m.land.water_level(x, z)`.
- `logic/` holds rules with nothing drawn, so they can be tested. A jam's own numbers are set with `jam.tune({...})`.
- **Coming from the jams agent:** `m.place.sites[i]`, one for each jam, with `.jam` (rules), `.at` (Vector2), `.pile_at`.
  `m.place.jam` stays the one you are at, and `m.tale.jam` its number. Until it is merged there is only the first jam:
  write against this, guard with `"sites" in m.place`, and test your rules by themselves.

## Who owns what
Edit only the files your brief gives you. If you need a line in another file, write the exact change under **Requests**
in your report. `main.gd`, `tests/tour.gd`, `try.sh`, `decisions.md`, `log.md` and this folder belong to the lead.

## Check your work
```bash
bash godot/tests/run.sh
```
runs the everyday checks side by side; `bash godot/tests/run.sh mine` runs `tests/mine.gd`. It takes turns with everyone
else on this machine (4 cores, no graphics card), so use it instead of calling godot for long runs, and never start more
than one picture run at a time. Write a test for your part as `tests/<name>.gd` (`extends SceneTree`, prints `ok` or
`FAIL` lines, quits with the number of failures; copy the start of `tests/haul.gd`), under a minute long.
Pictures, slow here and without the real mist and light, but good enough for shapes and places:
```bash
flock /tmp/hydropower-look timeout 170 xvfb-run -a -s "-screen 0 960x600x24" godot --path godot --audio-driver Dummy --rendering-method gl_compatibility --windowed --resolution 960x600 -s res://tests/look_<name>.gd -- <folder>
```
Look at them with the Read tool and be critical. Fix what looks wrong.

## Style
Short plain code like what is there: typed GDScript, tabs, few comments that say why, everything procedural, no new
dependencies. Any sum over untyped values that threads share must be typed (it crashed once). Speech uses a curly ’.

## Save as you go
- Commit in your own copy after every working part, and push each time to your own branch, whose name is in your prompt.
  Nowhere else. No force-push, no pull request.
- No AI attribution lines and no model names in commits or files. The repository is public: no personal details.
- When told that something new is on `claude/practical-pascal-udkcgt`, `git fetch` and merge it.
- At the end write `handoff/reports/swarm-<name>.md`: what is there, what you decided and why, what does not work,
  **Requests**. Under 60 lines, plus up to 3 pictures as JPEG under 300 KB. Your last message is a summary of that in
  under 200 words, with the commit. Say plainly what you could not check.
