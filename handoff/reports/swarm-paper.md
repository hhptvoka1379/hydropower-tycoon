# paper: the map and the sheet

## What is there
- The page takes the valley's shape from `layout.map` (now 0.64 by 0.66 m, was 0.84 by 0.63), and the art is drawn in the
  same shape, so nothing is stretched. It fits within 0.84 by 0.66 for any valley.
- `art/map-ink.png` (`far-map-ink.png` over the hill) is used instead of the made ink when present. It is taken to cover
  `layout.map` exactly, so a tool drawing's `size` must be what `map` says.
- You uncover about 52 m about you; within 16 m of the lookout's flag, about 230 m.
- `paper.mark(name, at)` (`road`, `cross`, `wave`; `at` is a `Vector2` in metres) is drawn by pen, stroke by stroke, only
  while the map is held, and shows whether or not you have walked there. The paper listens to the tale itself: news draws
  the road from the gate to a cross near the east edge, `running {jam}` a wave by that jam. Nobody has to call it.
- What you have seen and what is inked stay in `Tale.now.kept["paper:<valley>"]`, so they survive the walk over the hill.
- The sheet has a new part, "Of Timber, when it is loose": take hold, bind with twine, lever the heavy ones.
- `make_art.cjs far` reads `far.json` and draws `art/far-map.png`; a valley with no art yet shows bare paper.
- `tests/paper.gd` (15 ok), `tests/look_paper.gd`. The tour passes (34 ok).

## Decided, and why
- The small red cross for where you are is left as it was.
- Marks are in the same black ink as the map: they are your own pen.
- The far valley keeps a map of its own, blank until you walk it.

## Not done, or not checked
- `far.json` is not on GitHub yet. The far map was only tried with a stand-in made from `layout.json`.
- No `map-ink.png` from the tool was to hand, so that path is untried.
- Pictures are from the slow renderer here, without the real light; not seen on a Mac.

## Requests
1. `scripts/main.gd`, in `_process`: the page is narrower, so the hands must come in. Replace the `"map":` line with
   ```gdscript
   "map": hands.empty([Vector3(-paper.grip(), -0.24, -0.581), Vector3(45, -32, 95), 0.62], [Vector3(paper.grip(), -0.24, -0.581), Vector3(45, 32, -95), 0.62])
   ```
2. Once `far.json` is merged: `node godot/tools/make_art.cjs far`, and commit `godot/art/far-map.png` with its `.import`.
3. Whoever changes `layout.json`'s ways or places: redraw with `node godot/tools/make_art.cjs map`.

![walked](swarm-paper-map-walked.jpg)
![news](swarm-paper-map-news.jpg)
![sheet](swarm-paper-sheet.jpg)
