# jams: the second, the third and the great one
**You own** `logic/jam.gd`, `scripts/place.gd` (not the lines that make people), `scripts/site.gd`, `scripts/solid.gd`, `tests/jam.gd`, `tests/sites.gd`, `_heaps`, `water_level`, `_water`, `set_levels` in `land.gd`, and the jam
in `scripts/far.gd` with `far.json`'s jam entry. Read `handoff/swarm/jams.md` (parts 3 to 5), `decisions/two-hours.md`, `handoff/swarm/PROGRESS.md`, and the reports `swarm-path.md`, `swarm-channels.md`, `swarm-crew.md`, `swarm-far.md`, `cast-talk.md`.
The person said yes to finishing all of them tonight, so that the story can be played to its end.
1. **The second jam,** in the wood: trunks too big for hands. With Juno, once Bram's way is cut, about 12 minutes; without her at least twice that, and possible.
2. **The third,** under the bog: its layout and water so that opening it without the channels floods the meadow and with them does not. Run `channels` after every change; its balance hangs on this layout.
3. **The great jam** on the second river (part 7, 26 m wide, target 35 minutes): everything you have learned at once, on a site of the same kind as the others so that dragging, bunches, rope, lever and horse all work there. It is taken in
   three stages, each with a rest after it: the near side, the great trunks in the middle, the far side by the ferry. A crew to place: whoever you helped or who thinks well of you turns up (`tale.has("helped", ...)`, `Name.of(tale).to(who)`), at least the two lads for
   anyone, and calls to them work as at home. A mistake costs a rush of water and time, never the game. When it is clear: `finished {jam = 4}`, which the last gathering waits for.
4. The scripted player opens each jam the good way and the hard way and prints the minutes.
5. A jam is finished only when every last loose log is out of the stream (the person was asked, and chose that). So no log may end where nobody can reach it. The river stays as dangerous as it is: rushes, lost time, never a loss.
6. Juno works all of the great jam; the talk agent has her die some days after it. The way without her must exist there too.
7. The person's last run printed an error from `land.heap`, called from `site.gd` (`array_len == 0`): probably a jam with no logs left. Find it and add the case to `tests/sites.gd`.
