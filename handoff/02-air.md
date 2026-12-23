Real fog, real light, and speed. First read `handoff/COMMON.md` on the branch `claude/practical-pascal-udkcgt` of
`hhptvoka1379/hydropower-tycoon` and follow it. **Your branch:** `claude/air`. Best run on a Mac or any machine
with a graphics card, because half of this job is measuring.

**The problem.** The mist was faked with a scratchy layer over the whole screen. The person called it "like a dirty
lens" and it has been deleted. Never put anything over the screen again: no grain, scratches, vignette, smears.
On their M5 at 3420 by 2082 the scene averaged 93 frames a second with a worst frame of 140 ms, which is poor for
how little is in it.

**Build**
1. **Choose the renderer by measuring.** Compare `gl_compatibility` with `forward_plus` (Metal) and `mobile`.
   Volumetric fog needs `forward_plus`. Pick the one that gives real fog at 120 frames a second, and show the
   numbers. If the renderer changes, check that colours, Label3D lettering and the paper shader still look right.
2. **Fog that lies in the valley.** At dawn it pools over the water and in hollows, thins with height, drifts, and
   burns off by about nine. Trees fade one behind another. At dusk a thin low mist and a long glow. By day clear air
   with a soft blue distance. You walk into it and it opens around you. It must hang in the world, not on the lens.
3. **Light by the hour** in `weather.gd`. `show_hour(h)` runs every frame, so set only what changed. Early and late:
   dim and misty. Midday: bright and cheerful. Long shadows, warm low sun, soft edges, no flicker.
4. **Water.** Broad, slow, shallow: see the bed at your feet, sky and bank reflected further off, faint drift, foam
   only where it breaks. The present shader works out the bank by hand and shows black blotches; replace that.
   Keep the material settings `speed`, `top`, `horizon` and `light`, or tell the original session what replaces them.
5. **Wind** in grass, reeds and trees, moving in gusts across the meadow.
6. **Speed.** Render scale for very dense screens, anti-aliasing, shadow size and distance, shader warm-up so nothing
   stutters the first time it appears. Find what caused the 140 ms frame. Write `tests/bench.gd`: walks a set route,
   prints average, slowest 1% and worst frame, triangles and draw calls, so every later change can be compared.

**Pictures wanted:** the same spot at 5:30, 6:30, 8, 12, 18 and 19:30, plus one standing in the stream.
Six reference pictures are described in `decisions.md` under "Look and sound".
