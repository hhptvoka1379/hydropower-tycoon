# Hauling

Read this first after a break. It is kept up to date as the work goes.

## Done
- Merged `claude/timber`.
- **Part 1, fault 1:** clicking on nothing just after a log came free no longer fails. The tour looks up in the instant
  a log comes free and clicks again; it failed before the fix. `_empty()` in `main.gd` clears the target and its kind together.

- **Part 1, the rest:** the pile is timber on timber (`logic/haul.gd`, `stack`), silt packing that sinks with the pool,
  the wet line, soft spray, and the fuller closing line.
- **Layout:** 25 heavier logs, seed 184, found with `tests/jam.gd -- search`. The jam checks pass.
- **Part 2, written:** loose bodies, dragging, the lever for what is too heavy, twine and bunches, the horse, paid lads,
  lodging at the mill, "finished". Horse and lads are in `scripts/crew.gd`.
- `tests/haul.gd` (parts: rules, small, bunch, mill, hand, horse) and `tests/worker.gd`, a player at human speed.
  Rules, small and mill pass.

## Decided
- Loose timber drifts off slowly until the stream runs, then the water stands higher and takes whatever is left.
- A log too heavy to drag can be levered along the ground, so no horse is ever needed.
- Three pence for a lad: the first click asks, the second pays.
- Commits carry no attribution lines, because `handoff/COMMON.md` forbids them.
- `decisions/physics.md` and `decisions/economy.md` belong to the old management game, so nothing here follows them.

## Next
1. Read the results of `tests/haul.gd` for bunch, hand and horse, and fix what they show. Get the pace to 10 to 15 minutes.
2. Rewrite `tests/tour.gd` for the new rules: haul, bundle and use the horse with real clicks. Rerun body and jam.
3. Pictures with `tests/look_hauling.gd`: pile, bunch, horse pulling, a log at the mill. Frame times.
4. Finish this report, then stop.

## Known faults
- The tour still checks the old rules and will not pass.
- Bunches, the horse and the lads are not yet proven by a passing check.
