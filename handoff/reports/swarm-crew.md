# crew: Bram, Juno and the lads at every jam

Files: `scripts/crew.gd`, `logic/ways.gd` (the search), `tests/crew.gd`, `tests/look_crew.gd`.

## What is there
- **Ways.** Whoever is told `go`, by any part, is led round trees, walls, piles, timber, each other and you. Sent further than
  45 m they take the pack path and the old way. A long search is spread over several frames.
- **Unpaid lads** wait 210 s, say so, walk home and are back next morning. When the stream runs they come out.
- **Juno** follows to the jam you stay at (8 s), if hired. Not to the second until `Thicket.open()`: Bram walks up to say so.
  She draws to that jam's own `pile_at`, and bears round behind the pile when a long load comes in askew.
- **Lads** come when called, cut brush, carry light logs and cut at the thickets. The crew is a list; `join(who)` adds one.

## Together with the other parts (merged with swarm-joined da1ba10)
- **Hay.** Lads called from the second jam walk by the ways (3.1 m off them at most). Afterwards they go to the jam in hand,
  not to where they stood on day 6. `wait = 0.0` in cottage.gd still means what it did.
- **Bram** is left alone while `Thicket.bringing` is true and while he is at the neighbours' last gathering.
- **Over the hill** the lads are left out. Who had gone home, and which jam was in hand, is kept in `tale.kept.crew`.
- manor.gd tells Edgar where to go in every frame, which at first froze him. Being told the same again now changes nothing.

## Decided, all for trial
- In the morning the crew is at the jam you are at, not the first, but Juno only where she can get to.
- Whoever has wet feet already wades straight out; the dry go round water if they can.
- 210 s, 8 s, all speech, and what a lad gets done in a minute are first guesses.

## Checked
On 79406ed all pass: crew 68, far 43, days 50, manor 49, thicket 27, sites 29, tour 34, channels 45, valley 52, paper 15, jam 12,
body 13, haul:horse 4, haul:bunch 5, haul:hand 4, haul:small 4, haul:mill 3. Only `look_crew.gd` changed after that.
`crew` uses a stand-in thicket, so that it can be shut and opened at will. Two trials that are not kept were run before the last
changes, not again since: nine hauls, three each at jams 2 to 4, all reached their pile; and with the real thicket.gd the lads
cut what was in the way, Bram brought Juno up, and she went to her place.

## Not working, or not checked
- **Juno walks through withies** (picture 2). They have no solid, so nobody can see them, you included. See request 2.
- The rope and a load on it are not led round trees, only she is. A log can catch on a trunk; then Bram gives it up.
- Lads cutting stand with the rod in their hands and make no stroke. `folk.gd` has no pose for it.
- Lads cut at thickets but do not shift the fallen bough. That is yours to do.
- `crew` takes about 110 s here, not under a minute. `only <part>` runs one part.
- The worst search costs 170 ms in all, spread over about 15 frames. The slowest single step in the test was 239 ms on this busy
  Mac, at four times the speed; its cause was not found, and it was not measured in play.
- Not merged with bb0204d (hands and satchel), which came later. Nobody has played any of this.

## Requests
1. **main.gd**, only once there are more than two lads: `for i in 2:` at lines 599, 615, 621, 627, 637 and 653 becomes
   `for i in place.lads.size():`, and the `[i]` after each pair of spoken lines there becomes `[i % 2]`.
2. **land.gd, `solids()`:** should withies be solid? If so, before `if girth > 0.05:` add
   `if t[0] == "withy": girth = 0.3`. It stops you as well, and `valley` and `crew` must then be run again. Not tried.
3. **cottage.gd:** nothing needed. `f.go(w.home.x, w.home.z)` at the end of `_hay` now only counts for Thomas.

## Pictures
![The two lads at the third thicket](swarm-crew-thicket.jpg)
![Juno draws a log up at the second jam, and into a withy](swarm-crew-haul.jpg)
![Juno and Bram at their place by the fourth jam](swarm-crew-jam4.jpg)
