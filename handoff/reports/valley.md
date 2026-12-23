# Valley

A valley of about 900 by 570 m to walk in, with a broad shallow river, four jams, a village, a mill and a lone
cottage. The far bends hide the next jam, and the old way to the second one is overgrown. It was built in one
session, then checked by several independent testers. Most of what they proved wrong is fixed.

![The bog and the third jam from above](valley-above3.jpg)
![The overgrown way to the second jam](valley-overgrown.jpg)
![The second jam in the deep wood](valley-jam2.jpg)
![The mill and the footbridge](valley-mill.jpg)
![The hollow way from the lookout](valley-lookout.jpg)
![The map](valley-map.jpg)

## What still fails or falls short

- **The tour fails one check**, "the map fills in as you walk", every time. The fault is in the test (request 1).
- **120 frames a second on the M5 is not tested.** The numbers from this iMac are below.
- **The first jam needs about 2,770 draw calls**, against 100 to 1,240 in the other views. The most likely cause
  is its loose timber, which is not in valley's files.
- **Two of the three green hay meadows have no channel.** The one by the river has. The ditches stay dry in play,
  because the river never rises to the top of its banks.
- **Jam 3 still shows from the pack way level with jam 2**: 42% of its outline, down from 84%.
- **A horse could still reach the second jam down through the river.** The hedges close the dry ways only.
- **Logs can still ground on the bars** when you walk along beside them. That was seen with lower bars than now;
  it was not tried again. With the player at the first jam, all 9 reach the mill.
- **It takes long to start**: 13 to 20 s to the first picture on this iMac when busy. Over a third is the first draw.
- **To look at**: tree shadows are made of large slabs, leaves are big flat diamonds close up, one pool looks like
  a black disc from high up, and the second river seen from the gate on the hill is only a thin pale line.
- **Jams 2 to 4 are only to look at.** Built by the hauling branch's rules they will look lower. Jams 2 and 3 have
  an open end column, so their pools would drain once they can be played.

## What was wrong and is now fixed

| Fault | Fix |
|---|---|
| Rare crash while loading: threads raced on the first run of an untyped sum. A copy of the sum crashed in 13 of 25 runs | It runs once before the threads start: 0 of 25 |
| About 6% of trees and hedges near you were not drawn, because the near and far versions changed over at different places | All versions share the same squares and the same box |
| The pack way ran in the river for 109 m, and the overgrown way for 43 m, up to 0.9 m deep | Both moved to the bank |
| All five hedged fields were shut | 3 gates and 5 stiles, and a field path from the lane to the cottage |
| The lookout could not be climbed straight from its path | A gentler top, and the path goes up to it |
| Jam 4 in plain view from jam 3 | Withy beds in the bends: 50% of its outline before, 4% now |
| A horse could walk round the thickets on dry land | Hedges on either side of the old way |
| Woods and bogs had ruler-straight edges | Edges wander by a few metres, trees with them |
| Parched-meadow ditches climbed to 2.9 m above the river | Shortened to where a full river could reach |
| With the hauling branch, no loose log reached the mill | Bed stones sit lower, bars are lower, no bridge posts in midstream: 9 of 9 arrive |
| With the air branch, the upper jams would sway by 3 to 10 m (worked out, not seen) | Jams, gates, stiles and stones have a still material |
| Smaller things: a fence across the mill path, a high step on to the footbridge, a way through the horse and the stall, seams in thatch and wood | Fixed |

The valley's own check used to skip the overgrown way and any water near the river, which is how the drowned ways
were missed. It no longer skips them, and it now checks that every field has a way in.

## Checks

"Together" is valley with air a1be11c, timber 444a135, hauling 22d583d and map-tool e3def89. They merge with no
conflicts.

| Check | Valley | Together |
|---|---|---|
| look_valley check | pass | pass |
| jam | pass | pass |
| body | pass | pass |
| tour | 1 FAIL (the map) | 3 FAIL (the map, and two about binding a bunch) |
| haul, mill part, with request 3 | not there | pass, 9 of 9 |

The two bunch failures come and go, and were also seen on hauling alone. The other parts of the haul test passed on
an earlier merge and were not run again on this one.

## Speed

iMac, i9-9900K and Radeon Pro Vega 48, vsync off. One run each, with the Mac lightly loaded.

A walk at 3420 by 2082:

| Walk | Average | Slowest hundredth | Worst | Most triangles | Most draw calls |
|---|---|---|---|---|---|
| Mill to the furthest jam | 8.5 ms | 12.5 ms | 169 ms | 1.81 million | 2,778 |
| Stream to village | 8.3 ms | 11.0 ms | 22 ms | 1.80 million | 541 |

Views at 1440 by 900:

| View | ms | Triangles | Draw calls |
|---|---|---|---|
| jam | 11.0 | 772,000 | 2,761 |
| lookout | 10.7 | 1,314,000 | 1,243 |
| overgrown | 10.2 | 1,879,000 | 524 |
| jam2 | 10.1 | 1,868,000 | 390 |
| wood | 9.6 | 1,589,000 | 493 |
| jam3 | 8.3 | 992,000 | 328 |
| bog3 | 8.3 | 636,000 | 314 |
| above3 | 8.2 | 832,000 | 308 |
| jam4 | 7.8 | 646,000 | 234 |
| ford | 7.8 | 456,000 | 336 |
| crossing | 6.9 | 427,000 | 280 |
| mill | 6.8 | 286,000 | 194 |
| corn | 6.4 | 445,000 | 258 |
| village | 6.3 | 449,000 | 163 |
| lane | 6.1 | 476,000 | 218 |
| gate | 5.1 | 203,000 | 97 |

**The short stalls** come mostly from outside the game. They were as common standing still as walking, and 45 of 54
fell at the moment a separate small program was held up too. What held them up is not proven. On the quieter Mac the
last walk had two frames over 40 ms.

**Cheapest next cut:** two shadow splits instead of the present setting in `weather.gd` (air). It takes 400,000 to
490,000 triangles off the deep wood and was the only cut that also looked faster. Look at the shadows before keeping it.

## Requests to the others

**1. Hauling, `tests/tour.gd:102`.** The test walks the old small world. The map has 60 squares across, so each is
now 15 m, not 2 m. With these points it passes:
```diff
-	for p in [[17, 5], [21, -8], [27, -8], [19, 20], [9, 28], [9, -20]]:
+	for p in [[47, 60], [142, 108], [24, 150], [-3, -80], [24, -184], [20, -366]]:
```

**2. Hauling, `scripts/main.gd`, `water_at`.** Above the second jam you walk through a metre of water as if it were
dry. Tried, and the body test passes:
```diff
-	return shown if p.z < land.layout.jam[1] else land.low_y
+	return land.water_level(p.x, p.z)
```

**3. Hauling, `tests/haul.gd:160`.** The mill is 262 m down the stream now and logs take about 5 minutes:
```diff
-	await w.wait(150.0)
+	await w.wait(360.0)
```

**4. Hauling, later.** The horse should be 1.2 m wide and refuse the river once she walks to the second jam.
`solid.gd` builds the timber's bed only from z -25 to 55, and its rebuild every 18 m costs 5 to 9 ms in one frame.

**5. Whoever owns `scripts/paper.gd`.** The map is drawn 1.38 times too wide, because the page is 4 by 3 and the
valley is nearly square. Change the page and `make_art.cjs` together. The reveal now reaches about 124 m, where it
was 16 m; `N` in that file sets it.

**6. When air is merged.** `_river_shader()` in `land.gd` no longer does anything and can go.

The null 'position' error in the tour is a stale `target_kind` in `main.gd`. It did not come back in the merged
tours with hauling 22d583d, so there is nothing to ask for.

## Decisions

- Trees and hedges are planted in 50 m squares. Smaller ones save triangles but cost more draw calls and time.
- Textures are made by `tools/make_art.cjs`, so there is no licence to keep.
- Stepping stones lie just clear of the trickle and go under when the stream runs, so timber can float over them.
