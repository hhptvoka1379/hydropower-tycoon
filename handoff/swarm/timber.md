# timber: loose logs that behave
**You own** `scripts/drift.gd`, `scripts/timber.gd`, `logic/haul.gd`, `tests/haul.gd`, `tests/worker.gd`.
1. **Loose logs pass through the jam and through people.** Make them lodge against the jam and stop at people, who step
   back and say something if one comes at them. Nothing may jam in a way that cannot be got loose, or fly.
2. **Roots and stubs are not solid,** so they poke into other logs on the pile and into Juno. Cheap shapes will do.
3. **A check failed once** in the valley's merged run: the "by hand" part of `tests/haul.gd`. It passed four times since.
   Run it ten times with different timing (`--fixed-fps` 50, 60, 75, and another seed), find what goes wrong and fix the
   cause, in the game if the fault is there, never by loosening the check.
4. **Now and then a log stops just short of the mill** when you walk beside the timber. Find out why and fix it.
5. **Making a bunch is cramped** between the bank and the pile, and a long log left near the pile is rolled on to it
   though you did not mean it. Make it feel right.
6. Upper jams: loose timber from jams 2 and 3 must end somewhere sensible, not in the next jam's face for ever.
   The jams agent gives each site its pile; agree by what is in its report.
