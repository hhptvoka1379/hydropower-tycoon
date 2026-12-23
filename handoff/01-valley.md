Make the valley a place worth walking through. First read `handoff/COMMON.md` on the branch
`claude/practical-pascal-udkcgt` of `hhptvoka1379/hydropower-tycoon` and follow it. **Your branch:** `claude/valley`.

**The problem.** The whole world is a 120 by 90 metre lawn: stall, horse, church and cottage all stand within
forty paces of the jam. There is nothing to find and no reason to walk.

**Build**
1. **Distance.** A valley about 900 m long and 450 m wide with real walks: stream to village two or three
   minutes, mill further down, cottage alone up a lane, four jam sites strung upstream with bends and trees
   between them so you find each one. Add `jams` to `layout.json`: four
   `[x, z]` sites, the first being `[0, -2]`. The second is deep in a wood on a path too overgrown for a horse, the third
   under the bog meadow. Add `crossing`, where the manor's gathering stands, and a road that leaves over the hill towards a
   second river, which is a later job. Keep the first jam at `[0, -2]` and Bram's horse within 15 m of it.
2. **Things to come upon.** Landmarks seen before they are reached (church tower, mill, a lone oak), and quiet
   finds off the path: a ford with stepping stones, a sunken lane, a sheepfold, a spring, a fallen barn, a
   withy bed, a hollow way, a lookout. Paths should invite, bend and fork. No markers, no collectables.
3. **The right river.** Broad and shallow like an old canal or lowland river: 12 to 16 m of water, gentle muddy
   banks, reeds, bars and side pools, never a trench. Below a jam only a trickle runs over a nearly bare bed;
   behind it the water stands wide and drowns the meadow edge. Keep the `stream` numbers in `layout.json` as
   the one source; you may add keys, not rename them. Keep `cx`, `height` and `water_depth` cheap.
4. **Land use from the research.** The stream waters **hay meadows** with small channels, not grain. The meadow
   above the jam is a bog, the one below is parched. Grain grows higher up and relies on rain. Hedges, gates,
   stiles, pollards. It is a dry spring: early leaf, not bare winter trees everywhere.
5. **Ground textures.** Blend grass, mud, path, gravel and ploughland in one shader, made procedurally or from
   CC0 sources whose licence you save beside them. No visible tiling, soft edges.
6. **Buildings** with real openings, thatch thickness, chimneys, yards, fences and clutter, still light to draw.
7. **The map.** Redraw `art/map.png` from `layout.json` for the new size, in the same rough woodcut hand.

**Keep working:** `Land` must still offer `layout`, `spot(name)`, `cx(z)`, `height(x, z)`, `on_path`, `in_field`,
`water_depth(x, z)`, `sky(...)`, `set_levels(pool, trickle)`, `pool_y`, `low_y`; `Buildings` must still offer
`satchel` and `mill_wheel`. Give `Land` one new function, `solids() -> Array`, listing trunks, walls, fences
and boulders as `{shape, transform}` so the original session can make them solid. The river may drop along its
length only if `cx`, `height` and `water_depth` all agree about it.

**Fast enough:** split the ground into tiles, plant in patches with nearer and farther versions, and hold 120
frames a second at 3420 by 2082 on an Apple M5. If you cannot test there, report triangles and draw calls.
