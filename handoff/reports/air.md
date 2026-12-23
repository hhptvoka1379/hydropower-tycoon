# Air: mist, light, water, wind, speed

Branch `claude/air`. Tour, jam and body checks end with no FAIL.
Measured on an Intel iMac with a Radeon Pro Vega 48, **not on the M5**. The M5 still has to be measured (see the end).

## Pictures
- `air-hours.jpg`: the same spot at 5:30, 6:30, 8, 12, 18 and 19:30, left to right, top to bottom
- `air-stream.jpg`: standing in the stream. `air-feet.jpg`: looking down into it. `air-pool-dawn.jpg`, `air-sun-dusk.jpg`: mist by the pool and at sundown

## Renderer: `forward_plus`
Same walk, 3420 by 2082, 1500 frames, run only while nothing else was using the graphics card.

| | average | slowest 1% | worst | triangles | draw calls |
|---|---|---|---|---|---|
| before, `gl_compatibility` | 9.4 ms (106 a second) | 71 ms | 597 ms | 1.09 M | 1720 |
| before, `mobile` | 4.8 ms (210) | 14 ms | 18 ms | 1.09 M | 862 |
| before, `forward_plus` | 8.0 ms (125) | 21 ms | 56 ms | 1.09 M | 866 |
| **now, mist at 6:00** | **7.5 ms (134)** | 15 ms | 23 ms | 0.97 M | 554 |
| **now, noon** | **6.9 ms (146)** | 15 ms | 20 ms | 0.92 M | 515 |
| **now, 5:00 to 20:00** | **7.2 ms (139)** | 15 ms | 21 ms | 0.95 M | 542 |
| now, 5120 by 2700, 5:00 to 20:00 | 8.0 ms (125) | 15 ms | 18 ms | 0.99 M | 566 |

"Before" is the scene as this job found it. "Now" also has the new hands, people and bags. Tried together with
`claude/timber`, which merges cleanly: 7.5 ms (134) at 6:00, 293 draw calls, and the bark looks right in the new light.

`mobile` is fastest but cannot draw mist that hangs in the world, so `forward_plus` it is.

## What was decided, and why
- **Mist** is a real volume (`fog.gdshader`, a new file). It reads the ground from `Land.height`, lies thickest over the
  water and in hollows, thins with height, drifts with the wind and breaks into banks before it goes at about nine.
  It is clear within 1.5 m of the eye and full at 20 m. Nothing is laid over the screen: the same view with the mist
  switched off showed the hands unchanged.
- **Light** is one table by the hour in `weather.gd`. It is worked out about eleven times a second instead of every
  frame. A second, shadowless light from overhead stands for the sky, so shade is not flat.
  Shadows do not flicker as the hour moves: measured over 40 frames at 7:00, 12:00 and 18:30.
- **Water** looks through to the real bed and reflects what is really drawn. White only at the edge of running water.
  `speed`, `top`, `horizon` and `light` are kept. `bend` is gone; nothing set it.
- **Wind** runs over reeds, grass and trees in fronts. Any shader can use it: `global uniform vec4 wind`
  (direction x and z, strength, how far the gusts have run). `sun_way` and `sun_light` are shared the same way.
- **Speed.** At most 3.4 million pixels are drawn and then enlarged with sharpening (scale 0.69 at 3420 by 2082);
  smoothing is 2x, not 4x; shadows use two steps to 70 m, not four. Each can be put back in one line.
- **Paper** is darker, because the new light made it dazzle.

## The 140 ms frame
Most likely the **K picture**. Saving one at that size takes 120 to 170 ms here: about 40 to fetch it and 80 to pack
the JPEG. Both play sessions on the M5 took pictures, and their worst frames were 140 and 135 ms. That fits, but it was
not checked on the M5 itself.

There was a second cause of stutter. The old renderer stopped the game on every launch the first time something
appeared: pouch 955 ms, a second log out 665, sheet 355, wheel 308. Everything put away is now drawn once, unseen, on
the first frames. With all caches emptied, no action after start-up took more than 24 ms, apart from K.

## Does not work, or not yet known
- **First ever launch is slow:** 20 to 33 seconds before the first picture here (about 4 before), then stalls of up to
  2 s in the first few seconds. This is `forward_plus` preparing itself; the untouched scene took 20 s with it too. Later launches take about 3 seconds. It will come back when shaders change.
- **The M5 is not measured.** The old version played at 93 and 81 a second there, and the walk ran at 106 here, so expect
  less than the table says. 120 there is likely but not proven.
- Water can only reflect what is on screen, so reflections thin out near the edges of the view and behind the hands.
- The bed is plain brown because the ground has no texture yet; that comes with the valley job.
- Thin twigs shimmer a little more than with 4x smoothing.
- The benchmark leaves out walking and collisions, and was not run on the new, larger valley.

## Requests for other files
- `main.gd`, `_picture()` (hauling job): pack the picture away from the main thread. This removes about 80 ms (not tested):
  ```gdscript
  var im := get_viewport().get_texture().get_image()
  var to := dir.path_join("yours-%02d.jpg" % pictures)
  WorkerThreadPool.add_task(func() -> void: im.save_jpg(to, 0.9))
  ```
- `land.gd` (valley): keep `layout.map` covering the whole valley, since the mist reads the ground only there and 60 m
  beyond. Plants must keep their foot at the origin of each instance, or the wind will bend them wrongly.

## Measure it on the M5
```bash
godot --path godot --windowed -s res://tests/bench.gd -- --hour 6 --wait 5
```
Add `--things` for the worst frame of each action, or `--off shade,water,plants` to see what each costs. If it falls
short of 120, lower `PIXELS` in `weather.gd` first. Pictures: `-s res://tests/look_air.gd -- --to <folder>`.
