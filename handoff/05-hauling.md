Make freeing a log the start of the work, not the end of it. First read `handoff/COMMON.md` and
`decisions/two-hours.md` and follow them. **Your branch:** `claude/hauling`. This is the heart of the game, and the core
files are yours while you do it.

**The problem.** The person finished the whole game in 159 seconds. Every log they freed flew to the bank by itself, about
three seconds each, and they never used the horse they had hired. Their answer: "Haul and bundle".

**You own** `logic/`, `scripts/main.gd`, `scripts/place.gd`, `scripts/player.gd`, `scripts/solid.gd`, `scripts/drift.gd`,
`tests/tour.gd`, `tests/jam.gd`, `tests/body.gd`, `tests/look.gd`, `try.sh`, and new files you add for this.

## Part 1: faults first
1. Clicking just after a log came free raised `Cannot call method 'get_meta' on a null value` in `_tool` (four times in
   their run). `_follow` clears `target` but not `target_kind`, and `_find_target` returns early when both are null. Add
   the case to `tests/tour.gd` first and see it fail.
2. Freed logs pile up as a tall loose stack hanging in the air. The pile must be timber lying on timber.
3. Merge `origin/claude/timber`, which is finished. Do the three requests at the end of `handoff/reports/timber.md`: put
   its packing in the jam and sink it as the pool falls, set the wet line, and replace the white spray lumps.
4. Add to the line the game prints when it closes: minutes to the first log out, to the stream running and to finished,
   floods, times swept off your feet, and how many logs left by hand, bunch, horse and water.

## Part 2: a freed log is yours to deal with
1. **It stays where it comes loose,** as a real floating body (`drift.gd` has these). Take out `_stack`.
2. **Drag it by hand.** Click to take hold, walk, click to let go. Light ones come easily, heavy ones slow you, the biggest
   will not move. The current pulls at the log and at you. No holding a button down: they play on a trackpad.
3. **Bundle it.** Lay three or more side by side on the bank, then bind them with twine from the pouch. Laid crooked, the
   bunch slips apart when it is pulled. In their words the horse is "for big logs and bunches that are set right, not for
   anything willy nilly". You can see whether it is set right; nothing on screen says so.
4. **The horse.** Tie on a bunch or a big log, call people clear, shout "Pull!", and Juno drags it to the timber pile. She
   refuses a single small log, as she does now, and is hired for the day.
5. **Left in the water, it floats off** to the mill and lodges there. It has to be fished out before the wheel can turn.
6. **Lads** can be paid to cut brush or carry light logs: 3d a day each, asked and paid face to face, sent with the shout
   wheel that is already there.
7. **Fewer, heavier logs.** About 25 instead of 46. Find a new layout with `tests/jam.gd -- search`. Keep what makes the
   jam work: tearing at the base floods the meadow, working down without draining first floods it too, draining first is
   safe, and finding the log that holds the rest saves at least a third of the pulls. Prodding alone never opens it.
8. **Done** means the stream runs and no loose timber is left in it.

Put the rules for dragging and bunches in `logic/haul.gd`, with nothing drawn and no clock in it, like `logic/jam.gd`.

## How it should feel
Heavy, slow and satisfying, with a reason behind each choice: do I bundle these or drag them now, do I let that one go and
fetch it from the mill later, is the horse worth eight of my fifteen pence. Quiet moments between. No quest list, counters,
arrows, progress bars or on-screen text. Speech in Fell lettering above people's heads is the only writing.

## Check
- All the existing checks, changed only where the rules above changed. The tour hauls, bundles and uses the horse with real
  clicks.
- New `tests/haul.gd`: a crooked bunch slips and a straight one holds; a log too heavy cannot be dragged; every log can be
  got out both with and without the horse; loose timber reaches the mill; nothing ends up in the air or under the ground.
- **Pace.** A scripted player at human walking and working speed takes 10 to 15 minutes on the first jam. Print it.
- Look at pictures of the pile, a bunch, the horse pulling and a log lodged at the mill, and fix what looks wrong.
- Then stop. The opening and the second jam come after the person has played this.
