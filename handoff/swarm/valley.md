# valley: what the valley session left
**You own** `scripts/land.gd` (but `_heaps`, `water_level`, `_water`, `set_levels` belong to the jams agent, `_thickets`
to the path agent: leave these alone), `scripts/buildings.gd`, `scripts/ground.gdshader`, `layout.json`,
`tests/look_valley.gd`. Read `handoff/reports/valley.md` first.
1. **The three ditches in Thomas's parched meadow stay dry even when the stream runs.** The meadow filling again is the
   reward for the first jam: water must creep into them and the grass turn green over the next day or two.
   The drowned meadow above the jam should drain and dry the same way. Listen to `m.tale` or offer `land.ease(which, how_far)`
   and tell the lead where to call it.
2. **A horse can reach the second jam up the river.** Close it with something natural that lets a person and timber by.
3. **It takes long to start** (13 to 20 s on a busy iMac, over a third the first draw). Measure `_ready` by part here and
   make the largest ones cheaper, without changing how it looks. Baked ground kept on disk is fine if it is made
   on first launch, not committed.
4. `_river_shader()` does nothing since the air work and can go, after checking.
5. The old way of `far_cx`: a second river seen from the gate as a pale line. Make it look like a broad river with a
   dark mark across it, the great jam, so that you wonder about it from the first day.
6. In the bends, find three dull stretches of ways longer than 80 m and put something small worth stopping for in each
   (a dead tree with a heron, a boundary stone, a broken sheep hurdle). Nothing that asks to be collected.
The first jam's ground (z -7 to 8) must not change by a hair. All `valley` checks stay green.
