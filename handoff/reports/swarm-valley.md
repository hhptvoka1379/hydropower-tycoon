# Valley, second round

![The parched meadow two days after the stream runs](swarm-valley-meadow.jpg)
![From the gate: the river over the hill, and what stops it](swarm-valley-gate.jpg)
![The fallen tree below the second jam](swarm-valley-across.jpg)

## What is there
1. **The meadows come back.** Once the tale has `running {jam = 0}`, water creeps up the three ditches of the parched meadow in
   about three hours of the day (three minutes of play). The grass turns green, thicker and flowery over a day and a half. The
   drowned meadow above the jam loses its mud and rushes over two days, and the pasture down the valley greens too. The land does
   this by itself. `t.kept.ran` holds the moment, so it carries on after a walk over the hill. For pictures and tests:
   `land.heal("parched" | "drowned", 0 to 1)`. It is not called `ease`, because Godot has a function of that name.
2. **No horse to the second jam** except by the old way. It could also walk in from the west, so there is more than the river to
   close: a hedge west of the river, and two trees the storm laid across it (`layout.fallen`). You climb over them at the west
   bank, and there is 0.8 m of room above the running stream for timber.
3. **Starting.** See below.
4. `_river_shader` is gone. `water.gdshader` no longer has the words it replaced, so it did nothing.
5. **The river over the hill** is broad and pale from the gate, with a dark heap of timber across it, wide water above and a
   narrow stream below. The hill now falls away soon after the gate; before, its brow hid most of the water.
6. **By the way** (`layout.wayside`): a dead tree with a heron by the third bog, a parish bound stone on the pack way between jams
   2 and 3, three broken hurdles on the pack way south of the ford. The heron flies off when you come within 11 m and is back
   once you are 45 m away. Nothing can be clicked.

## How long a start takes
Measured by `tests/look_start.gd` on this iMac when it was fairly quiet, all joined parts in: **5.2 s** from the start of the engine to the
first picture, twice in a row, and 8.3 s when the ground has to be worked out first. With other checks running it was 8.6 to 15.4 s.
The ground, its tiles and the trees are kept in `user://valley-<sheet>.bin` (18 MB), one file for each valley. It is made again when
`land.gd`, the sheet or Godot changes, or when the file is spoilt, and is written aside and moved into place.
What is left of a kept start: land 0.5 s, place 0.8 s (buildings a third of it), **hands 0.9 s**, solid 0.3 s.

## Decisions
- The ditches are cut deeper, to 0.16 m or more below the running stream, and end 3 to 5 m sooner, where the ground rises.
- Later hedges and cleared spots are in `_plan_late`, with their own dice, so my changes moved no older tree or hedge. A few trees that
  stood in the ditches or on the new things are gone. Joining far did move trees: its new wood by the gate is planted first.
- The first jam's ground is the same to the last bit: 0 of 11,191 heights differ from before this work (z -7 to 8, x -60 to 120, every
  half metre). Elsewhere only the ditches, the ground past the gate and far's lane differ, and two stones now lie in the ditches.
- In the join, both sides of `land.gd` are kept. `far.json` got an empty `fallen` and `wayside`, as its check asks for every entry.

## Checks
On the joined game (67443e1), all passed: valley 67, far 43, tour 34, body 13, jam 12, sites 29, thicket 27, days 50, channels 45,
manor 49, kept 5, paper 15, and of haul: mill 3, bunch 5, hand 4, horse 4. New are the horse's ways to the second jam, the climb over
the fallen trees, the meadows by the tale's clock (all in valley) and `tests/kept.gd` for the file on disk.
The new views draw in 4 to 7 ms at 3420 by 2082 here.

## What does not work, or was not checked
- One full run of `haul` failed its "hand" part (6 logs on the pile) while the Mac was busy. Alone, the same part passed on the code
  from before this work and on mine. The valley's first report had the same.
- The grass thickens in eight steps, a square at a time; the ground itself changes smoothly.
- The third bog does not drain when the third jam opens. Only the two meadows of the brief do.
- The ends of hedges still look like plain green boxes close to, though with more leaves than before.
- `art/map.png` was not made again: it lacks the new hedge and the slightly shorter ditches.
- Not checked: the M5, a walk through the whole valley, two games starting at the same moment, and how well the jams still hide
  from each other now that the trees stand elsewhere (4 to 8% of jam 3 and 4 showed before).

## Requests
1. **lead:** take `claude/swarm-valley` as it is; `swarm-joined` at bb0204d is already in it. No change to `main.gd` is needed.
2. **people, `hands.gd`:** the largest part left of every start, 0.9 to 2.4 s. What it makes could be kept, as in `land.gd`.
3. **channels:** when the third jam's bog should dry, `_paint_row` and `eased` in `land.gd` are where a third meadow goes.
4. **path or crew:** the horse check in `tests/look_valley.gd` counts on the thickets standing in the way when the game starts.
