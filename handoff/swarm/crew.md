# crew: the horse and the lads
**You own** `scripts/crew.gd`, new `logic/ways.gd` if you want one, new `tests/crew.gd`.
1. **Nobody walks through things.** People and Juno go in straight lines now. Give them a way round trees, walls, piles,
   loose timber, each other and you, and dry ground for whoever does not wade. A small grid search over
   `land.height`, `land.water_depth` and the physics space near them is enough. The moving itself is in `folk.gd`
   (`go`, `goal`), which the people agent owns: feed it one point after another instead of changing it.
2. **Unpaid lads leave.** They stand prodding for ever now. They give you a while, say so, and go home to the village;
   next morning they are back to be asked. When the stream runs they come out of the water.
3. **Juno goes to the jam you are at.** To the second only by the way the path agent opens (`m.parts` named "Thicket":
   `open()`, `route()`), being 1.2 m wide and refusing the river deeper than her knees and any bank steeper than 1 in 2.
   Bram says so when she cannot. She draws timber to `m.place.sites[i].pile_at`: `LANE`, `PATH` and `CLEAR` are the first
   jam's numbers and must come from the site. Hired for the day wherever you are.
4. **Lads at every jam:** follow to the one you are at when called, cut brush, carry light logs, and cut at the
   thickets if `Thicket` offers `next` and `hack`.
5. Later, for the great jam with more people: keep a crew as a list with a job each, not two fixed lads.
All existing checks must stay green, `haul:horse` above all. Test: Juno reaches jam 1 from anywhere on her side, does
not reach jam 2 before the way is open and does after, never crosses deep water, and an unpaid lad goes home.
