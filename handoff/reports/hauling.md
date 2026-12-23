# Hauling

Read this first after a break. It is kept up to date as the work goes.

## Done
- Merged `claude/timber`.
- **Part 1, fault 1:** clicking on nothing just after a log came free no longer fails. The tour looks up in the instant
  a log comes free and clicks again; it failed before the fix. `_empty()` in `main.gd` clears the target and its kind together.

## Decided
- `decisions/physics.md` and `decisions/economy.md` belong to the old management game, so nothing here follows them.

## Next
1. Part 1: the pile as timber on timber, the three timber requests, the closing line.
2. Part 2: `logic/haul.gd`, loose bodies you can hold, bunches, the horse, the mill, the lads, a new layout, "done".
3. Checks: `tests/haul.gd`, the pace run, `tests/look_hauling.gd`, pictures.

## Known faults
None yet.
