# map-tool: the cut-off report, finished

## What is there
- `godot/tools/map/index.html`: the sheet starts at 900 by 930 m. "Open the valley as it is" takes `layout.json`, picked
  by hand, shows its river, ways, fields and houses faintly, and sets the known places down to be dragged. It can be
  hidden, and survives a reload. Nothing is fetched.
- New to drag: gate, spring, well, stile. Jams, crossing, lookout, sheepfold and ford were there already.
- `godot/tools/map/to-layout.cjs map.json [layout.json] [out.json] [--replace]` writes a changed copy of `layout.json` and
  lists what it put in, could not place, and what to look at. It refuses to write over the file it reads.
- `FORMAT.md` says what each thing becomes. The frame times are in `map-tool.md` in place of `FRAMES`.

## Decided, and why
- Drawn lines are added to the old ones. `--replace` swaps out the old of each kind drawn, but keeps the channels cut
  through the bank, which carry the meadows' water.
- The first jam never moves: the ground there was picked for it. The other jams and the mill are put on the river, so
  only how far north they were set down counts.
- A church, barn, cottage, mill, lookout or sheepfold too near the edge is refused: the game levels ground about it, and
  that would run off the end of the worked-out land.
- A stile is only confirmed where a footpath of 2 m or less goes through a hedge, since that is where the game makes one.

## Mended in what the paused session left
- The mill was written with the x it was dropped at, though the game always builds it on the west bank.
- Buildings near the edge were let through. Stiles in the hedges round fields were not recognised.
- A damaged `layout.json` could be kept as the faint valley; now the old one stays.
- `check.cjs` failed in Chromium by reading the page's canvas itself, which made the browser warn.

## Checked
- `check.cjs`: WebKit and Firefox pass, 27 of 27. **Chromium has not run the final version.** It passed 26 of 26 just
  before the last change (a damaged `layout.json` is tried on a canvas of its own, with a check for it). The rerun was
  refused by this session's permissions. Please run `node godot/tools/map/check.cjs chromium` once.
- One earlier Chromium run stopped, timed out, at "a file that is not a map". 180 tries of that step alone did not repeat
  it. The machine was very busy; the cause was not found.
- Two copies made by `to-layout.cjs` were loaded in Godot 4.8 without a window: the valley with a few things moved, and
  the test map with `--replace`. Both load. In the first the stile came within 3 m of where it was set down.
- `bash godot/tests/run.sh valley`: 51 ok, 0 bad, on the game's own `layout.json`.

## What does not work, or was not checked
- **Not placed:** a drawn stream (the game's river is a sum, one x for each z), fish pools, the bog, a second of anything,
  and which way things are turned.
- **A jam moved far does not hold right.** On the test map, jams moved 73 and 103 m stood in 0.64 and 0.93 m of water below
  instead of about 0.1, because `stream.falls` stays behind. The script warns past 20 m.
- Paths and hedges do not follow a place that is moved. The script says which places.
- Neither changed valley was walked or looked at in the game, and `look_valley.gd check` was not run on them.
- Safari itself, fingers on a real trackpad and the browser's own save window were not tried.
- WebKit is slow with a great deal of handwriting (76 ms a frame). Chrome or Firefox is better for that.

## Requests
1. **Lead, after taking a drawn map:** copy `map-ink.png` to `godot/art/map-ink.png`, which `scripts/paper.gd` uses in
   place of the made ink, and take `map` from the same `layout-from-map.json`, so the two cover the same ground.
2. **Lead or valley, if the person draws a new stream:** `cx(z)` in `scripts/land.gd` needs to read points. Until then the
   drawn stream is only ink.
3. **Valley, if a jam is moved more than 20 m:** move its entry in `stream.falls` by as much.

![The valley as it is, with a well, a jam and a stile set down over it](swarm-map-tool-valley.jpg)
