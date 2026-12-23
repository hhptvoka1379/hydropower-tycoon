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
Work in `land.gd` only, without drawing: 3.9 s at the first start, 0.8 s after that (18 MB kept in `user://valley-layout.bin`). It is made
again when `land.gd`, the sheet or Godot changes, or when the file is spoilt. It is written aside and moved into place.
A whole kept start on this iMac, with other checks running: 8.6 to 10.8 s. By part: scripts and textures 1.3 s, land 1.0 s, place 2.0 s
(buildings 0.7 of it), solid 0.6 s, weather 0.45 s, **hands 2.4 s**, pockets 0.3 s. `tests/look_start.gd` prints this.

## Decisions
- The ditches are cut deeper, to 0.16 m or more below the running stream, and end 3 to 5 m sooner, where the ground rises.
- Later hedges and cleared spots are in `_plan_late`, with their own dice, so no older tree, hedge or stone has moved. A few trees
  that stood in the ditches or on the three new things are gone.
- The first jam's ground from z -7 to 8 is the same to the last bit (compared as a checksum before and after).

## Checks
RESULTS

## What does not work, or was not checked
- The green comes in eight steps for blades of grass, a square at a time; the ground itself changes smoothly.
- The third bog does not drain when the third jam opens. Only the two meadows of the brief do.
- The ends of hedges still look like plain green boxes close to, as before; they have more leaves now.
- The heron is built of simple shapes and does not land in a pose of its own.
- The drawn map (`art/map.png`) was not made again: it lacks the new hedge and the slightly shorter ditches.
- Not measured: the M5, a walk through the whole valley, and two games starting at the same moment.

## Requests
1. **people, `hands.gd`: 2.4 s of every start**, the largest part left. Its hands could be made once and kept, as in `land.gd`.
2. **lead, joining far with this.** `swarm-joined` merges without conflict (tried at PINNED). `swarm-far` clashes in `land.gd` in
   six places. Take both sides, thus:
   - `_recall`: far's lines, but call the text `code`, not `from`.
   - `_lie`: far's `extra` line and `and not beyond`, with my `maxf(smoothstep(236.0, 420.0, x), smoothstep(276.0, 326.0, x))`.
   - `far_cx`: `return (9000.0 if beyond else 505.0) + 20.0 * sin(z * 0.011)`, and keep `far_half`.
   - the trees by that river: my line, then far's `r.state` line, only after checking that its number still gives the same stones.
   - `dead_tree`, `_spire` and `_weep`: keep all three.
   - `_sow`: far's `+ extra`, with my `land_ in [MEADOW, DRY]` and `0.42 * (1.0 - back * 0.85)`.
3. **channels:** when the third jam's bog should dry, `_paint_row` and `eased` in `land.gd` are where a third meadow goes.
