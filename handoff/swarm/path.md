# path: Bram's overgrown way
**You own** new `scripts/thicket.gd`, new `tests/thicket.gd`, `tests/look_thicket.gd`, and `_thickets` with the thicket part of
`solids` and `_growth` in `scripts/land.gd` (the valley agent owns the rest of that file).
The first side job that is needed for something. The old way to the second jam (`layout.lines` kind "overgrown",
`layout.thickets`, 8 of them) lets a person squeeze by but not a horse. Cut it back and Juno can work the second jam.
1. Take the thickets out of `land.gd` into your part, looking the same, each solid with its gap.
2. **Cutting is work you feel:** with the billhook, a clump falls after a few cuts, in the order you choose; stems come away
   where you cut. The bough across each has to be dragged or levered aside. About 40 seconds each, so 5 to 6 minutes in
   all with the walk. Vary them: one is only brambles, one has a fallen trunk you must cut free first, one hides an old
   waymark stone, one has a robin that comes to watch. Small things to find, nothing explained.
3. When a horse can walk the whole way, `m.tale.tell("helped", {who = "bram"})`. Bram comes along it with Juno and says
   something short. Offer `open() -> bool` and `route() -> PackedVector2Array` (the way for the horse) for the crew agent.
4. If you call "Come here!" to paid lads near a thicket they cut too (ask the crew agent's report; offer
   `next(near: Vector3) -> Node3D` and `hack(n)` for them).
Test: no horse-wide way through at first, one after the last is cut, any order works, and the event is told once.
