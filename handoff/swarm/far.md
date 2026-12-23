# far: the valley over the hill
**You own** new `scripts/far.gd`, new `far.json`, new `tests/far.gd`, `tests/look_far.gd`.
Part 6 and the ground for part 7: a long walk to a second, bigger river.
1. `far.json` is a valley in the same form as `layout.json` (read `scripts/land.gd` to see what each entry does; every
   name in it must exist). A river of about 26 m across against 16, a wider flood plain, water meadows, a ferry landing,
   a timber yard, a village on the far bank, a wood that came down in the storm which made the jam. One jam place,
   `jam`, for the great jam, with room on both banks for a pile, a horse and eight people. It must look like another
   place, not the first one again: lower hills, open sky, willows and poplars.
2. **Getting there.** The road over the hill ends at `layout.gate`. Once `m.tale` has `given {what = "news"}` the gate can be
   opened; before that it is tied up and someone says why. Walking on through a sunken lane under trees you reach the
   other valley, and the same way back. The world is built again there: set `Land.sheet` and `m.tale.beyond`, keep what
   must be kept in `m.tale.kept` (purse, satchel, hour, horse hired, how you stand with each jam) and reload the scene.
   Loading takes some seconds: hide it honestly, with the map held up before you while you walk, never a loading screen.
   Work the slow part out on a thread while you walk the lane if you can.
3. Where `land.gd` is too narrow for a bigger river (its numbers are constants for the first valley), write the exact
   change as a request and apply it in your own copy.
4. The people there: a ferryman and a yard foreman, two or three dry lines each.
Do not build the jam itself. Test: every entry is there, ways are dry and not steep, you can cross both ways, nothing you
had is lost, and the first valley is as you left it.
