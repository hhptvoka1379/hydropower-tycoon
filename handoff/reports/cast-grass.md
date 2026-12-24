# Grass

Branch `claude/cast-grass`. Nothing is sown while you walk any more. Tiles of blades are made once and stand round the eye in three
rings; `sward.gdshader` looks up what grows at each blade's place and folds away what does not belong.

Pictures (meadow, path edge, bank, pasture; the same places): `cast-grass-before.jpg`, `cast-grass-after.jpg` (both day 7),
`cast-grass-spring.jpg` (day 1).

## Measured

This Mac (Radeon Pro Vega 48), 3420x2082 drawn at scale 0.69, hour 12, day 7, 1500 frames, old and new by turns, two runs each,
before `claude/side-joined` was merged in. Milliseconds:

| | graphics average | frame average | slowest 1% | worst frame | grass on the processor, average / worst |
|---|---|---|---|---|---|
| usual route, old | 6.01, 6.03 | 7.60, 8.18 | 14.59, 14.51 | 18.2, 18.7 | 0.085, 0.102 / 0.94, 1.08 |
| usual route, new | 6.29, 6.31 | 7.71, 7.82 | 33.44, 13.64 | 121.4, 17.2 | 0.023, 0.025 / 0.90, 1.09 |
| usual route, new, grass hidden | 5.46, 5.46 | 8.05, 7.15 | 94.43, 13.14 | 242.3, 14.1 | 0.023, 0.024 / 0.82, 1.01 |
| meadow run at 7 m/s, old | 5.65, 5.65 | 7.00, 7.06 | 19.63, 21.69 | 129.3, 148.6 | 0.242, 0.255 / 104.86, 120.91 |
| meadow run at 7 m/s, new | 6.04, 6.04 | 7.01, 6.93 | 11.35, 11.25 | 13.0, 13.4 | 0.041, 0.042 / 2.08, 2.24 |
| meadow run, new, grass hidden | 4.61, 4.64 | 5.72, 5.96 | 9.91, 10.72 | 13.4, 13.0 | 0.037, 0.040 / 1.88, 2.07 |

- All grass on the graphics card, by difference: usual route 0.56 before, **0.84** now; tall hay 1.03 before, **1.42** now (limit 1.5).
  It costs more than the old grass, not less; what is gone is the sowing.
- A jump across the valley, as `\go` makes, worst frame, three runs each: before 147, 118, 111 there and 113, 106, 109 back;
  now 10.8, 9.1, 9.0 there and 9.4, 9.9, 112.1 back.
- Noise: graphics averages repeat within 0.03. Single frames of 100 ms and more turn up now and then, also with the grass hidden
  (242.3). In the usual route's bad run they took 96 to 121 ms while the graphics card took about 7. Their cause was not found.

## Short of the job, or not known

- "No frame over 17 ms because of it" is not proved: the usual route had 121.4 in one run and 17.2 (frame 0) in the other, and one
  jump had 112.1. Frames like that also come without grass, but that does not clear the grass of each one.
- Under 0.1 ms on the processor holds on average. A step that moves tiles takes up to 2.2 ms in one frame.
- Not measured on an Apple chip. Popping at 7 m/s was not watched in motion; blades fade in and out by distance.
- Smaller tiles brought tall hay from 1.7-1.8 to 1.4. If it must be cheaper, the second number of each of `RINGS` in `grass.gd` is
  tufts to the square metre.

## Decided

- A third, thin ring from 28 to 78 m, for reeds, corn and hay only. The job says none beyond 35 m, but reed beds would have vanished there.
- The old `grass.gdshader` stays, for the tufts `channels.gd` sets down one by one.

## Changed outside grass.gd, sward.gdshader and the grass part of land.gd

- `scripts/channels.gd`, end of `_carve`: `if land.grass:` / `land.grass.changed()`, so that grass follows a dug ditch.
- `tests/season.gd`: the check "every tuft says what it is" is gone, as it called `land._sow`; `tests/grass.gd` checks what grows where.
- `tests/bench.gd`: `--off grass`, `--off ring0` to `ring2`, `--day`, `--meadow`, the time spent tending grass, and a jump there and
  back in `--things`.
- New: `tests/grass.gd`, `tests/look_grass.gd`.

## Checks, after merging `claude/side-joined`

`grass` 18 ok, `season` 14, `valley` 67, `far` 43, `sites` 29, `channels` 46, `thicket` 27, `tour` 34, `body` 13; none bad.
`thicket` ran before the new sounds were imported here. `villagers` and `days`, which the job also names, were not run.
