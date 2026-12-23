# Valley

A valley of about 900 by 570 m to walk in, with a broad shallow river, four jams, a village, a mill and a lone
cottage. The far bends hide the next jam, and the old way to the second one is overgrown. It was built in one
session, then checked by several independent testers. Most of what they proved wrong is fixed.

![The bog and the third jam from above](valley-above3.jpg)
![The overgrown way to the second jam](valley-overgrown.jpg)
![The second jam in the deep wood](valley-jam2.jpg)
![The mill and the footbridge](valley-mill.jpg)
![The ford](valley-ford.jpg)
![The map](valley-map.jpg)

The views are from the merged game, with air, timber, hauling and map-tool.

## What still fails or falls short

- **On this branch alone the tour fails one check**, "the map fills in as you walk", every time. The fault is in the
  test, which is hauling's. With `valley-for-hauling.patch` the tour passes in the merged game.
- **120 frames a second on the M5 is not tested.** The numbers from this iMac are below.
- **A horse could still reach the second jam down through the river.** The hedges close the dry ways only.
- **It takes long to start**: 13 to 20 s to the first picture on this iMac when busy. Over a third is the first draw.
- **The second river**, seen from the gate on the hill, is only a thin pale line.
- **Jam 4 still shows from the far, western bank at jam 3** (37% of its outline). From the ways it is 8%.
- **Now and then a log stops just short of the mill** when you walk beside the timber: 2 of 9 in one run of four.
- **The three ditches in the parched meadow stay dry**, also when the stream runs.
- **Jams 2 to 4 are only to look at** until hauling builds them for play. Use the seeds in `land.UPPER` then: with
  them every crest stands above the pool, under the old rules and hauling's.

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
| Two of three hay meadows had no channel, and the ditches stayed dry | Both meadows moved down to the river, and every one has a channel that holds water when the stream runs |
| Jam 3 in view from the pack way beside jam 2 | The way bends behind alders: 84% of its outline at first, 4 to 6% now |
| Logs grounded when you walked beside them | The middle 8 m of the bed is kept low: 7, 9, 9 and 9 of 9 arrive in four runs, where it was 3 of 9 |
| Jams 2 and 3 had an open end column | New seeds, whose crests all stand above the pool |
| Leaves were big flat diamonds, and tree shadows were slabs | Each piece is cut into a twig with leaves, and shadows come from a mesh of their own |
| One pool looked like a black disc | It took itself to lie among the river's reeds; pools now have their own water |
| Smaller things: a fence across the mill path, a high step on to the footbridge, a way through the horse and the stall, seams in thatch and wood | Fixed |

The valley's own check used to skip the overgrown way and any water near the river, which is how the drowned ways
were missed. It no longer skips them, and it now checks that every field has a way in.

## Checks

"Together" is valley with air a1be11c, timber 444a135, hauling 22d583d, map-tool e3def89 and
`valley-for-hauling.patch`. The branches merge with no conflicts.

| Check | Valley alone | Together |
|---|---|---|
| look_valley check | pass | pass |
| jam | pass | pass |
| body | pass | pass |
| tour | 1 FAIL (the map) | pass, 6 of 6 |
| haul, all parts | not there | all parts pass but "by hand", which fails in 3 of 11 runs, see below |

**The "by hand" part still fails now and then in the merged game**, and hauling alone passed 12 of 12. In the case that
was traced, a loose log lies pinned under one that is still part of the jam. The test's robot levered at it forever and
never freed the one on top. The patch makes it go back to the jam, and the three stuck seeds that were run again then
passed. Still open: once a log could not be levered loose, once one log was never got out, and once it took 31 minutes
where 25 are allowed. Whether a player can meet the first of these is not known. It is not the water change, and it also
happened once with valley's obstacles switched off. To repeat one: call `seed(5)` at the start of `_hand` in
`tests/haul.gd` and run `only hand`.

## Speed

iMac, i9-9900K and Radeon Pro Vega 48, vsync off, one run each, with other work on the Mac, before a last small change
to shade and hedges that did not add triangles. Views at 1440 by 900:

| View | Alone, ms | Triangles | Calls | Together, ms | Triangles | Calls |
|---|---|---|---|---|---|---|
| jam | 12.0 | 761,000 | 2,765 | 6.3 | 785,000 | 491 |
| overgrown | 11.0 | 1,761,000 | 518 | 7.1 | 1,408,000 | 457 |
| lookout | 10.8 | 1,277,000 | 1,241 | 6.2 | 1,041,000 | 484 |
| jam2 | 10.5 | 1,869,000 | 388 | 7.1 | 1,397,000 | 336 |
| above3 | 8.2 | 816,000 | 299 | 5.5 | 653,000 | 295 |
| withies | 8.2 | 701,000 | 334 | 6.3 | 601,000 | 326 |
| ford | 8.0 | 488,000 | 344 | 5.5 | 455,000 | 330 |
| jam3 | 8.0 | 916,000 | 311 | 5.5 | 735,000 | 298 |
| crossing | 6.8 | 423,000 | 280 | 4.7 | 396,000 | 264 |
| mill | 6.8 | 261,000 | 189 | 4.6 | 255,000 | 183 |
| village | 6.4 | 463,000 | 173 | 4.5 | 402,000 | 161 |

The first jam's 2,765 calls are gone once the other branches are in: they bring a new renderer, simpler logs and fewer
of them. The dearest thing at the jam is then the water, about 1.5 ms (`water.gdshader`, air).

**One walk at 3420 by 2082**, from the mill to the furthest jam and then from the stream to the village:

| Game | Average | Slowest hundredth | Worst | Most triangles | Most calls |
|---|---|---|---|---|---|
| Alone, before the last round of fixes | 8.5 ms | 12.5 ms | 169 ms | 1.81 million | 2,778 |
| Together | 5.7 ms | 7.7 ms | 98 ms | 1.68 million | 577 |

An earlier version of this report gave two rows for this walk under the wrong names. Both were the same walk, the
second with the first jam's timber hidden.

**The short stalls** come mostly from outside the game. They were as common standing still as walking, and 45 of 54
fell at the moment a separate small program was held up too. What held them up is not proven. On the quieter Mac the
last walk had two frames over 40 ms.

## Requests to the others

**1 to 3. Hauling: apply `valley-for-hauling.patch`**, which lies beside this report:
```bash
git apply handoff/reports/valley-for-hauling.patch
```
It makes five changes:
- `scripts/main.gd`: `water_at` asks the land for the water's level. Now you walk through a metre of water above the
  second jam as if it were dry.
- `tests/tour.gd`: the map check walks the new valley, not the old small one.
- `tests/tour.gd`: the logs for the bunch are laid furthest first.
- `tests/worker.gd`: the robot frees more of the jam when the loose logs left are pinned under it.
- `tests/haul.gd`: waits 360 s for the timber, because the mill is 262 m down the stream now.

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
- `handoff/check.sh` tests and times the merged game on another Mac with one command. It uploads nothing.
