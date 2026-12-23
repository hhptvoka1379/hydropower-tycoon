Logs that look like they came down in a flood. First read `handoff/COMMON.md` on the branch
`claude/practical-pascal-udkcgt` of `hhptvoka1379/hydropower-tycoon` and follow it. **Your branch:** `claude/timber`.

**The problem.** Every log is a straight, smooth pole with a flat disc on each end. They should each be different,
because the player spends the game reading a tangle of them from a metre away.

**Build**, in `scripts/timber.gd`
1. `static func log_between(a: Vector3, b: Vector3, r: float, seed_: int) -> Node3D`: a log from `a` (thick end) to `b`.
   Same call, same node placement (at the middle, y along the log), same seed gives the same log. Add an optional
   last argument, `kind := ""`, for the sorts below. The rules treat a log as a straight capsule of radius `r`, so bark
   must stay within about 0.8 to 1.25 of `r` along the line from `a` to `b`; only roots and snapped branches stick out.
2. **Sorts of timber:** oak, ash, alder, willow, birch; whole trunks with a root plate; snapped ends with splinters;
   axe-cut ends; forked limbs; old grey driftwood; a rotten hollow one. Slight bends, taper, swellings, knots, stubs.
3. **Bark in a shader** (`bark.gdshader`), with no picture files if you can: plates and furrows by species, moss on the
   upper side, wet and dark below a `wet_line` height set from outside, mud, pale torn wood at breaks, growth rings.
4. `static func brush(size: float, r: RandomNumberGenerator) -> Node3D`: a clump that reads as twigs, dead leaves, reeds
   and mud caught together, not blobs. It has to look like something you would hack through with a billhook.
5. `static func debris(area: Rect2, r: RandomNumberGenerator) -> Node3D`: small stuff that packs the gaps in a jam
   (sticks, leaf mats, silt, a broken hurdle, a lost bucket), as one or two batches.
6. **Speed:** a jam holds about 50 logs, 15 clumps and the packing. Aim for under 150,000 triangles and as few draw calls
   as you can for the whole jam, built in under a second. Share materials; vary through vertex colours or instance values.

Do not change how logs move, what they weigh or what they collide with. That belongs to the original session.
Write `tests/look_timber.gd` with a line-up of every sort close to, the first jam from the stream bed at `[0.8, 4.2]`, and
the same jam at dawn. Print triangles, draw calls and build time.
