# channels: the water at the third jam
**You own** new `logic/channels.gd`, new `scripts/channels.gd`, new `tests/channels.gd`, `tests/look_channels.gd`.
The third jam (`layout.jams[2]`, `m.place.sites[2]`) holds a big pool under a bog. Prodding cannot drain it, and opening it
floods the meadow. Thomas's father cut channels once; they have silted up. Dig them out with him and the water has
somewhere to go.
1. Rules in `logic/channels.gd`: a few channels, each made of short lengths. Water runs in a length only when every
   length between it and the pool is open, and only downhill. An open channel lowers how high the pool stands and raises
   how much sudden water the ditches carry (`jam.ditches`, and a lower pool by a new `jam` setting: ask the jams agent
   through your report, and until then work it out in your own rules). Digging the last length by the pool first lets
   water on to you and washes silt back in: start from the low end. That is the thing to learn, by seeing it.
2. In the world: silted lines you can pick out by the rushes and wet ground. Digging with the billhook or the rod is
   wrong; Thomas lends you a **ditching spade**, leaning on a gate. Until `hands.gd` has it (request it, with a pose), use
   an existing tool. Each length takes a few clicks, spoil heaps beside it, then water creeps along it.
3. Thomas digs too, slower than you, and talks a little. Work side by side: about 8 minutes for the whole.
4. `m.tale.tell("helped", {who = "thomas"})` once enough is open to take the pool safely.
Lay the channels on the real ground of the valley (`land.height`), west of the stream, from the pool to below the jam.
Test: with no channels opening the jam floods, with them it does not, order matters, and doing without is still possible
by taking the jam down very slowly.
