# Rules every parallel session follows

## The game
A first-person 3D Mac game in Godot 4.8 (GDScript). Rural England, 1670s. You are a jobbing labourer who
clears debris jams from a stream in return for a home. Quiet, unhurried, exploratory. The person you are
working for has strong taste: read `decisions.md` (what they decided, in their words) before anything else,
then "Now" at the top of `log.md`. History is in `docs/research/england-1670s.md`.

Their latest words, after playing it: "there's an overlay that's like dirty lens, but we need fog not a dirty
viewport", "the collisions are atrocious", "there's no walking to be done, I want it to also be exploratory",
"the river is also too narrow and deep, have you ever seen a canal?", "performance isn't the best and we're
still working of basically peanuts", "procedural logs", "everything is too close to everything else, the
terrain is still lacking textures".

Bright and cheerful by day; misty and dim at early morning and dusk. No HUD, panels, icons or on-screen text.

## Get the code
`handoff/run.sh` has already done this if it started you.

`master` is empty on purpose. Start from the work branch and make your own (its name is in your prompt):

```bash
git fetch origin claude/practical-pascal-udkcgt
```

```bash
git checkout -B YOUR-BRANCH origin/claude/practical-pascal-udkcgt
```

## Where it is going
`decisions/two-hours.md`: the shape of the whole game. Build your part so it can grow into that.

## Who owns what
Edit only the files your prompt gives you. Others are being changed at the same time.

| Owner | Files in `godot/` |
|---|---|
| 05 hauling (rules, physics, walking, collisions, current) | `logic/`, `scripts/main.gd`, `scripts/place.gd`, `scripts/player.gd`, `scripts/solid.gd`, `scripts/drift.gd`, `tests/tour.gd`, `tests/jam.gd`, `tests/body.gd`, `tests/look.gd`, `try.sh` |
| Original session (hands, people, bags) | `scripts/hands.gd`, `scripts/folk.gd`, `scripts/pockets.gd`, `scripts/shape.gd` is read-only for all |
| 01 valley | `layout.json`, `scripts/land.gd`, `scripts/buildings.gd`, `tools/make_art.cjs`, `art/map.png`, new `scripts/ground.gdshader`, `textures/` |
| 02 air | `scripts/weather.gd`, `scripts/sky.gdshader`, `scripts/water.gdshader`, `scripts/grass.gdshader`, `scripts/tree.gdshader`, `project.godot`, `scripts/paper.gdshader` |
| 03 timber (finished) | `scripts/timber.gd`, `scripts/bark.gdshader` |
| 04 map tool | `tools/map/` |

If you need a change in someone else's file, do not make it. Write it in your report as an exact request.
Views for looking at your own work go in a new file, `tests/look_<yourname>.gd`.

## Run it
Godot 4.8-stable is at https://github.com/godotengine/godot/releases/tag/4.8-stable (Mac files are
`macos.arm64.zip` and `macos.x86_64.zip`). `bash godot/try.sh` on a Mac fetches it, but also uploads pictures,
so for your own checks call Godot directly:

```bash
godot --headless --path godot --import
```

```bash
godot --headless --path godot --fixed-fps 30 -- --bare --tour .
```

```bash
godot --headless --path godot -s res://tests/jam.gd
```

```bash
godot --path godot --windowed --resolution 1440x900 -- --look /tmp/look all
```

```bash
godot --headless --path godot --fixed-fps 60 -- --bare --body
```

The middle three must end with no FAIL. The last saves pictures of set views: open them and be critical.
On a machine with no display, put `xvfb-run -a -s "-screen 0 1440x900x24"` in front.

## Finish
- Commit and push after every finished part, so nothing is lost if the session stops.
- Commit and push to your own branch only. No force-push, no pull request, never `master`.
- No AI attribution lines and no model names in commits or files. The repository is public: no personal details.
- Add what you decided and why to `handoff/reports/<yourname>.md`, with 3 to 6 pictures (JPEG, under 400 KB
  each) in the same folder, frame times measured, and anything that does not work said plainly. Do not edit
  `decisions.md` or `log.md`: the original session copies your report into them when it merges.
