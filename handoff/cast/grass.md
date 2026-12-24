# Cheap grass
One worker for this alone: **grass**, branch `claude/cast-grass`, new, from `claude/side-joined`. Yours: `grass.gdshader` and the grass part of `land.gd` (`SOWN`, `_tend`, `_plant`, `_sow`, `_clump`, `_blade`), better moved out into a new `godot/scripts/grass.gd`. The **ground** job
keeps paths, mud and banks and comes after you.

**What the person asked for:** "you have to figure out a cheap (processing) way to do grass man". Before that: thicker grass near you with clover and daisies, the far land as it is, "use LoD logic to keep it runnable and nice up close". It runs at 3420 x 2082 on an M5, and once ran hot.

## Why it costs what it does now
- Every 4 m walked, GDScript works out up to 1,000 tufts for each 16 m square on the processor (`_sow`), makes new MultiMeshes and throws the old ones away.
- Every tuft of up to 22 blades is drawn as real triangles out to 78 m, where a blade is thinner than a pixel.
- `grass.gdshader` works out four noises in code for every corner of every blade.

Measure each of these first (`tests/bench.gd`, with and without `--off plants`); the list is from reading, not from a clock.

## The way to try first
1. **Nothing worked out on the processor while you walk.** Make a few square tiles of blades once, at the start. A fixed set of tiles stands round the eye and jumps along in whole steps. The vertex shader puts each blade on the ground and gives it its kind, colour and height from small textures of the
   valley baked once: height, what grows there, how trodden, tint. Where nothing grows the blade is folded away to nothing. The place in the world, not the tile, decides how a blade looks, so nothing changes under your feet when a tile jumps.
2. **Three steps by distance.** 0 to 12 m: single tapering blades, thick, with clover and daisies in drifts. 12 to 35 m: a fraction of the blades, each wider, so that the cover looks the same. Beyond: no blades; the ground's own colour carries it, as the far land does now. Blades shrink into the
   ground over some metres at each step. Nothing pops, walking or running (7 m/s).
3. **Cheap to draw.** Solid blades, no cut-out textures and no `discard` (dear on Apple's chips), no shadows cast, one material, few draw calls, tiles behind you not drawn. Wind from one small repeating noise texture, read once for each blade.
4. If that turns out worse than what is there, say so with numbers and try the next cheapest way. The aim is the result, not this recipe.

## What must hold
- **At most 1.5 ms a frame for all grass on this Mac at that size, under 0.1 ms on the processor, and no frame over 17 ms because of it,** walking, running and after `\go`. Numbers before and after in the report.
- It looks better close by than now, never thinner. Pictures from eye height, same place, before and after: meadow, path edge, stream bank.
- What the grass already tells: spring to hay time (`season`), scythed swathes (`mown`), the meadows that come back when the water runs (`heal`, `parched`, `drowned`), corn in rows, reeds, no grass on paths or in the church.
- `height()` is not touched. Checks `season valley channels villagers days tour` pass, and a new `tests/grass.gd` for what grows where.

Push after each step. Report `handoff/reports/cast-grass.md`.
