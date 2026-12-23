# The valley over the hill
Pictures: `swarm-far-valley.jpg` (from above), `swarm-far-jam.jpg` (where the great jam goes), `swarm-far-lane.jpg`
(the first picture after the change, behind the map).

## What is there
- **`far.json`**: a 26 m river (the first is 16), low hills, water meadows with ditches, willows and poplars, a ferry
  landing, a timber yard, a village and church on the far bank, and two pieces of wood blown down.
- **`scripts/far.gd`**: the gate, the lane both ways, what you keep, and what stands over there. The gate is tied until
  the tale has `given {what = "news"}`; a hayward says why. A ferryman and a yard foreman have three dry lines each,
  and one more after `finished {jam = 4}`. All lines are for trial.
- **`tests/far.gd`** walks over and back with real keys. **`tests/look_far.gd`** takes the pictures; with `cross` it
  walks the lane drawn and times the change.

## Decided, and why
- The ground, trees and trunks are worked out on a thread while you are in the lane. The map comes up, the world
  changes behind it, and it is still in your hands afterwards. Nothing is drawn without a world.
- Each jam's own rules object is carried over, so nothing in it can be forgotten. Loose, bound and piled timber is laid
  back where it was. Lads stay at home; Bram and Juno come only if she is hired.
- What fills the river now is **scenery only**: 120 trunks laid by the jam rules, solid but not workable.
- The world's edge moved east to make room for the lane. `far.gd` walls off the rest where it always was.

## What does not work, or was not checked
- **The picture stands still at the change: 2.6 s going out, 3.0 s coming back** on this Mac (it was 8.3 and 4.7). The
  map is up and nothing says "loading", but you cannot move. What is left is `main._ready`: buildings, jam timber,
  solid ground, pockets. A slower machine will take longer.
- **`haul` fails one line here: "loose timber reaches the mill (8 of 9)".** All nine get there; the last in the queue
  stops 6.2 m from the wheel and the check allows 6. It hangs on the random seed: fc36f82, without my work, fails the
  same way with 3 of 6 other seeds. One more person in the valley was enough to shift it.
- At the great jam 1.6 million triangles are drawn. Frame rate while walking there was not measured.
- Nobody has played it. Not tried: crossing with a log in hand or the horse tied on, and quitting in the lane.
- No art for the far map: a plain one is drawn. From a distance the willows' leaves look strewn, not hung.

## Requests
**Valley agent.** All applied on `claude/swarm-far`, merged with your kept ground (75e8e87). Your later, unchecked
commits (to 8a93e9a) are not in it: `land.gd` conflicts with them. A sheet without the new entries has the old numbers.
- `land.gd`, reading: `_init(path := sheet)`; members `source`, `beyond`, `extra` (bank half less 8), `edge`, `_hill`,
  `_foot`, set in `_own()`. `_file()` and the stamp use `source`, so each valley has its own file on disk.
- `land.gd`, thread: `static var ahead`, `static func bake_ahead(path)`; `_recall()` takes `ahead` first; the tile
  building in `_ground` is now `_tiles()`.
- `land.gd`, wider river: `+ extra` wherever a distance from the river is compared, in `_lie`, `_shelves`,
  `_stamp_line`, `_paint_row`, `_water`, `_trodden`, `_plan`, `_wood`, `_hedge`, `_gap`, `_stones`, `_sow`.
- `land.gd`, over there: no exact first-jam ground in `height()`, no mill race in `_dig`, no stepping stones, no second
  river or its trees, no slope down past x 236. `solids()` uses `edge`, not `EDGE`.
- `land.gd`, trees: optional sheet entries `trees` (bank, belt, field), `rows` and `clear` in `_plan`; kinds `willow`
  and `poplar` with `_weep` and `_spire`; leaves keep closer to the twig on anything with `weep`.
- `land.gd`, stones: `r.state = 1431816941660058727` before `_stones(r)` in `_plan`. My lane's trees had moved the stones
  in the first river. Now they lie where they lay before, whatever anyone plants.
- `buildings.gd`: `_ready` builds only church, village, barn, fold and small things when `land.beyond`; ricks and bench
  only at home; the gate itself is gone from `_small_things` (it is `far.gd`'s, so it can open) and its walls follow
  `gate_way`.
- `layout.json`: `"edge": [-284, -584, 584, 918]`; the road ends at `[286, 122.5]`, not `[304, 118]`; a `sunken` line
  from `[283, 123.4]` to `[296, 66]`; an `oakwood` area over it, from `[286, 60]` to `[301, 116]`.

**Whoever builds the great jam.** Leave out `_clear_first_jam` and `_wrack` in `far.gd`. Give `far.json` a `sites`
entry (`layout`, `pile`, `catch`, `rules` with `half` about 12). `site.gd` lays its silt only 12.4 m wide, and
`solid.bed` makes fine ground only for x -23 to 24, z -25 to 56. In `main.gd`, Tomas's lines for site 0 would be said for this jam too.

**Paper agent.** `far-map.png` for `far.json`. **Lead.** In `tests/haul.gd`, `_mill`: `< 6.0` to `< 8.0`.
Checks on the final state: far 43, jam 12, body 13, tour 34, valley 52, sites 29, paper 15, all ok; haul 27 ok, 1 bad.
