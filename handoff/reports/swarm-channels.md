# channels: the water at the third jam

## What is there
- `logic/channels.gd`: three old grips west of the stream, 34 short lengths in all: one from the pool, one from under the
  bog, and the foot they share, which runs out below the jam. Water needs every length below it open. Let in too soon, it
  drops its silt: what it came down is half filled again and the shut length is three spadefuls deeper.
- `scripts/channels.gd`: rushes, wet hollows, real cuts in the ground, spoil banks, water that creeps down, a gate with
  the spade on it, and Thomas, who digs beside you, slower, talks a little and never washes it back.
- All dug, the pool stands at -0.57 instead of -0.20 and the ditches carry 0.57 instead of 0.27.
  `helped {who = "thomas"}` is told once, then. Half of it helps, but is not enough.
- **Hay time:** on days 6 to 9 Thomas puts the spade down and this part leaves him alone. You may dig without him.
  `logic/days.gd` is loaded only if it is there.
- **The spade:** `hands.lend("spade")` if `hands.gd` has it. Until then, one of my own over the lever.

## Decisions
- This jam has its own water, set by the part: `ditches = 0.27`, `leak_to = -0.35`. Prodding hardly draws the pool down.
  If `site.gd` gives this jam `rules` with those names, the site wins.
- Six spadefuls a length, seven under the bog, one every 1.1 s for you, about 4.8 s for Thomas.
- Thomas only comes when the gate is out of your sight, or you are within 30 m of it. He digs only while you are near.
- His hands hold the spade by the `rod` in `folk.gd`; nothing there was changed.
- If the jam is opened first, he says so and the digging is over for him.

## Checks
- `channels` 44 ok, `jam` 12, `body` 13, `tour` 34, `valley` 51, all with none bad. `sites` 29 ok, run one small change
  earlier (a dug length no longer lights up).
- A trial merge with `swarm-days` (df4c5a3) and `hands.gd` of `swarm-people` (7873bfb): `channels` 44 ok, `days` 50 ok, and
  the two pictures of digging were taken there. The merge was not kept.
- Pictures at 11 in the morning only, on the Mac, about 100 frames a second.

## What does not work, or was not checked
- Nobody has played it. "About eight minutes" is a sum in the test (8.1, with 1.5 minutes allowed for talk).
- The wrong end first costs only about six spadefuls more (226 against 220). You see it plainly, but it hardly hurts.
- Flood or no flood depends on the third jam's layout (108, still for trial). A new layout needs `channels` run again.
- Doing without the grips works in the rules by a careful order (252 s against 200, digging not counted). Not tried by hand.
- The highlight on the length you look at is a plain tan strip with hard edges.
- Where a dug length meets a silted one the colour changes in a straight line.
- Dawn, dusk, the look of the flood itself, and crossing the hill with grips half dug were not looked at.
- Loose timber in or across a grip was not tried.

## Requests
1. **hands.gd (people):** nothing more; merge it as it is.
2. **site.gd (jams), if you want the numbers in one place:** the third line of `HOW` becomes
   `{layout = 108, pile = [20.0, 3.5], catch = 27.0, rules = {ditches = 0.27, leak_to = -0.35}},`
   Keep `jam.full` and `jam.drains`: the grips lower the pool with `full`.
3. **Lead, on merging days:** request 2 in `swarm-days.md` is done here for `channels.gd`. Do not add the early return.
4. **Other parts that move Thomas:** he is in use here while `m.get_node("Channels").his` is `waiting`, `digging` or `done`.

Pictures: `swarm-channels-gate.jpg`, `swarm-channels-thomas.jpg`, `swarm-channels-running.jpg`.
