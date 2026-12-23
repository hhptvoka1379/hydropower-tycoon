# Timber

Branch `claude/timber`. Changed `godot/scripts/timber.gd`; added `godot/scripts/bark.gdshader` and
`godot/tests/look_timber.gd`. No rules, weights, movement or collisions were touched.

## What there is now
- `log_between(a, b, r, seed_, kind := "")`. `kind` names a wood (`oak ash alder willow birch drift`), a form
  (`root snapped cut fork hollow`) or both, as in `"oak root"`. Whatever is left out follows from the seed.
- `brush(size, r)`: crossed sticks with side shoots, reeds hanging off them, dead leaves caught on the twigs, and a
  little silt in the middle.
- `debris(area, r, lie := Callable())`: silt, sticks, leaf mats, reeds, a broken hurdle and a staved bucket, as one
  mesh. `area` is x and z in metres. `lie` is an addition: `lie(x, z) -> y` says how high it settles, because the bed
  is not flat. Without it everything lies about y = 0.
- `wet(y)`: sets the height below which all timber is drawn wet. It starts at -0.2, the first jam's full pool.

## Decided, and why
- **Everything is one shared material, with one mesh for each log or clump.** Wood, moss, mud, bare patches and end
  grain are carried in the corners of the mesh. Logs have to move on their own, so one draw each is the floor.
- **Mostly waterside trees:** alder and willow, then ash, then oak, birch and grey driftwood. Alder is orange where
  broken, as real alder is.
- **Any log thicker than 0.33 m is an oak with its root plate,** so the great log is one without a change in `place.gd`.
- **Cut ends are axe-cut, sloped, never sawn flat.**
- **Moss is fixed to the log when it is made,** so it turns with a log that rolls. Wet is by height in the world.
- **Bends are slight.** The 0.8 to 1.25 limit leaves only a few centimetres on a log 20 cm thick. The variety comes
  from lumps, knots, stubs, forks and ends instead. Truly crooked logs would need the rules to know about the bend.

## Measured
iMac with a Core i9-9900K and a Radeon Pro Vega 48, window drawn at 4632 x 2774, first jam from the stream bed at 11:00.

| | Before | Now |
|---|---|---|
| Triangles, whole jam | 35,918 (no packing) | 141,403 (logs 63,271, clumps 54,192, packing 23,940) |
| Draw calls for the jam, shadows included | 2,723 | 236 |
| Draw calls, whole scene | 3,313 | 693 |
| Time to build | 21 to 25 ms | 405 to 505 ms |
| Whole frame | 14.3 to 14.9 ms | 15.2 to 18.7 ms, mostly 15 to 16 |

**The frame did not get faster here.** Far fewer draws are balanced by a costlier surface at this very large window size.
With the new jam hidden the frame is 1 to 3.5 ms shorter. Runs differ by 2 to 3 ms, so treat these as rough.

Checks: tour 26 of 26, rules 12 of 12, body 13 of 13, no FAIL. `look_timber.gd` also checks, over 240 logs, that bark
stays between 0.80 and 1.25 of `r` and that the same call gives the same log.

```bash
godot --headless --path godot -s res://tests/look_timber.gd
```

```bash
godot --path godot --windowed --resolution 1440x900 -s res://tests/look_timber.gd -- /tmp/look
```

## Requests for the original session
1. **`scripts/place.gd`: the packing is not in the game yet,** only in the pictures. At the end of `_jam()`:

   ```gdscript
   var lie := func(px: float, pz: float) -> float: return maxf(land.height(px, pz), lerpf(-1.3, -0.5, smoothstep(z + 1.1, z - 0.7, pz)))
   packing = Timber.debris(Rect2(x - 6.2, z - 1.3, 12.4, 2.9), r, lie)
   add_child(packing)
   ```

   with `var packing: Node3D` at the top. It must also sink as the jam clears, or a bank of silt is left across an
   open stream: lower `packing.position.y` towards about -0.9 as `jam.level` falls from `FULL` to `EMPTY`.
2. **`scripts/main.gd` or `place.gd`: call `Timber.wet(y)`** with the full pool height when a jam's pool is not at
   -0.2. The first jam needs nothing.
3. **`scripts/place.gd`, `_spray()`:** the white lumps of spray now stand out badly against the bark, like pebbles.

## What does not work, or could be better
- Roots, stubs and forks stick out of the solid shape. You can walk through them and they pass through other logs.
- Each clump now draws one number from the shared generator, so clumps in the first jam have slightly different sizes
  than before, and their touch spheres with them. The tour still reaches them all.
- Very close to, moss and bark grit show small square grains, and birch bars have hard corners.
- Shaded sides are very dark at midday. That is the scene's light, not the bark.
- The wet line is one height for all timber, so a wet log dries at once when it is stacked on the bank.
- Not tried on Apple Silicon or in the packaged game.

## Pictures
Every sort, close to:
![Oak, ash, alder, willow, birch, oak with roots](timber-sorts-1.jpg)
![Forked ash, driftwood, hollow willow, alder, birch, hollow oak](timber-sorts-2.jpg)

The first jam, from the stream bed, by day and at dawn, with the packing in:
![By day](timber-jam.jpg)
![At dawn](timber-dawn.jpg)

From about two metres, and the brush:
![Near](timber-near-left.jpg)
![Brush](timber-brush.jpg)
