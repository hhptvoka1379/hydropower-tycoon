# days: pay, hay time and the cottage

Files: `logic/days.gd` (rules), `scripts/cottage.gd` (everything seen), `tests/days.gd`, `tests/look_cottage.gd`.

## What is there
- **Wage.** 8d for each day you touched a log, brush or loose timber. From 17:30, or next morning, it lies as coins on the
  cottage sill; click them. If you have met Edgar first (`tell("met", {who = "edgar"})`), he pays you instead. Never twice.
- **Evening.** From 19:00 rooks fly home and whoever is near says the light is going. Click the bed from 17:00 on and it is
  morning. Earlier than that you only lie a moment and look at your roof. Out all night: you start at 6:45, not 5:00.
- **Hay time, days 6 to 9.** Talk of the weather from day 4, Thomas with a scythe on day 5. Then Thomas and both lads mow in
  the dry meadow, swathes spread day by day, and haycocks stand from day 8 to day 11. Lads refuse, shouts do not bring them,
  and the horse is 16d. Timber loose in the stream overnight costs a word from Thomas and a penny, once a morning.
- **Roof.** Straw from the pile by the village ricks, carried on your shoulder; three hazel rods by the door, cut with the
  billhook; then the ladder. Three holes, three courses each, a click to lay and a click to peg: 18 clicks. Light falls in and
  thins with each course. `tell("given", {what = "roof"})` at the end.
- **Room.** Bed, fireplace you light, shelf that fills: cheese after the first jam, a candle (Bram), ale (Thomas), a sack of
  meal every three days once the wheel turns, three at most. The candle can be lit.

## Decided, all for trial
- The first click on a hole carries the ladder there, the next takes you up it. From the ground you reach a hole by its eaves.
- One load of straw is enough for the whole roof: the village is about 330 m off, so three trips would be a chore.
- Over ten days: a horse every day never leaves you above 23d; two lads a day and no horse peaks at 35d; hiring nobody at
  all, 95d, which is the most this wage can come to and has nothing yet to be spent on.
- All speech is trial wording.

## Checked
On this Mac, with 21 pictures in the true light: 48 to 157 frames a second in a small window.
All pass: days 50, tour 34, sites 29, body 13, jam 12, haul:horse 4 (first jam cleared with horse and lads), haul:bunch 5.
`days` also passed with the manor part (b378272) and the patch below in place. Not run: valley and the other haul parts.

## Not working, or not checked
- Nobody has played it. The test uses real clicks, but puts you in place instead of walking you from cottage to village.
- Nobody tells you that the pile by the ricks is yours to take until Thomas or Bram mentions your roof (day 2).
- What fell in lies on the floor even when the roof is whole, until the patch below is in.
- Not tried together with crew, channels or far. By reading: crew's walking lads should be fine. Channels is not (see 2).
- `cottage.gd` uses `_leafy`, `_leaf`, `_cut` and `_cell` of `land.gd`. If valley renames them, the hazel and the floor break.

## Requests
1. **buildings.gd and main.gd:** `git apply handoff/reports/swarm-days-litter.patch`. It keeps the fallen thatch and beams in
   a mesh of their own (`buildings.litter`) that is not solid; `cottage.gd` already hides it when the roof is whole.
2. **channels.gd and manor.gd:** Thomas must not dig or stand at the bog while he mows. With
   `const Days := preload("res://logic/days.gd")` at the top: start `_thomas(dt)` in channels.gd and `_troubles()` in manor.gd
   with `if Days.hay(m.tale.day): return`.
3. **tale.gd, the list of events:** `fined {pence, why}`, and for `given` also: roof, meal, cheese, candle, ale, loaf.
4. **pockets.gd:** `COUNT[pence]` fails above sixteen pence, which the wage reaches. The people branch already has the cure
   (`spoken(pence)`), so it must be joined before or together with this part.
5. **main.gd:** nothing else. The bed sets `m.hour = 20.4` and the day turns over as it always did.
