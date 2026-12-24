# figures: the new bodies in the game

**There.** `Folk.be(name)` wears `models/<name>.glb` for any name at all, else the old body (a name nobody knows gets made-up colours).
`place`, `manor`, `cottage` and `far` use it; Joan is in, at the gathering and at the mill. New files are found by themselves: nothing is
read from a figure by hand. `figure.gd` works out from the file the pace of the walk, when each foot is down, where palms and eyes point and how
elbows and knees fold, so everyone rests in a stance of their own.
- Feet stay where they are put down, walking, turning (they step round) and on slopes. The step grows up to a third with speed, then quickens.
- Eyes find you first, then head, then a little chest; they look away now and then. Mouth moves while words are up.
- `hold(thing, left, right)`, `carry(log, at, way)`, `let_go()`, `lean` (0 to 1), and the rod as before. `coat(on)`: by itself with `warmth()`,
  or by the day until that is there; each on a day of their own, only out of sight.
- Juno: a `juno.glb` plays its clips, its pace from `figures.json`. Untried, as there is no such file.

**Hovering people: it was the shadows, not the feet.** Everyone's height is within 1 cm of the ground as drawn near you, and the lowest point of the old bodies
is on it too. `weather.gd` set the shadow bias so high (0.15 and 2.6) that beyond 7 m a shadow began well away from the feet. On bare ground with the
real renderer the gap shows with the old numbers and closes with small ones (picture, above and below). Now 0.04 and 1.2, with fine shadows as far as 15 m instead
of 7. The picture below used 0.03, 1.0 and 24 m. No new speckles in the mill pictures, but those are from the other renderer: **please look on the Mac.**
Old bodies also lagged up to 4 cm behind the ground going downhill; cured.

**Textures.** Imported inside the `.scn` (Basis, with mipmaps, 1.4 MB each in memory), so nothing is written beside a `.glb`. `project.godot` makes that the default for new ones.

**Cost here, headless, one core:** fourteen before you 1.5 ms a frame, behind you 0.2, 40 m off 0.1. Drawn at 6 m: 46 more draw calls and 273,000 triangles with
shadows; at 20 m 32 and 41,000. Reading one body from the disk takes about 90 ms, so twelve add about a second to the start. Loading them on a thread crashed Godot; left out.

**Checks.** `run.sh figures`: 48 ok (old bodies, Joan, coats, crowd, the valley). Slide 0.0 cm at 1.2, 1.6 and 2.1 m/s, but by the ankle, which the code itself pins.
Pictures: `tests/look_figures.gd`, see its top.

**Not good yet**
- Only Joan could be tried. Coats were tested on a copy of her body, not on a coat.
- Her old walk (0.71 m/s) at 1.6 m/s is hurried, and a stocking shows through the skirt at the longest step. The new walk should cure both.
- Her left forearm is 15 cm and the right 24, so her left hand slides nearer on a rod. The kit should even them out.
- Faces are with the kit agent, with the user's own words.

**Requests**
1. When merging the kit: keep this `joan.glb.import`, and drop the `joan_joan_*` files that its branch still has. Then correct `figures.json`; the check compares it.
2. `cottage.gd`, `_mow`, after `f.add_child(scythe)`:
   `f.hold(scythe, [Vector3(0.27, 1.07, 0.0), Vector3(-0.06, -0.48, -0.4)], [Vector3(0.31, 0.845, -0.19), Vector3(0.12, 0.04, 0.02)])`
   and in `_hay`, beside `w.scythe.queue_free()`: `f.let_go()`. Until then modelled mowers have empty hands.
3. `weather.gd` belongs to season: three lines at `shadow_bias` changed here.
