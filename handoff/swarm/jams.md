# jams: several jams you can really work
**You own** `logic/jam.gd`, `scripts/place.gd`, new `scripts/site.gd`, `scripts/solid.gd`, `tests/jam.gd`, and for this job
the functions `_heaps`, `water_level`, `_water`, `set_levels` in `scripts/land.gd` (the valley agent owns the rest).

**1. First, quickly, and pushed by itself: many jams.** `place.gd` holds one jam. Move what belongs to one jam (rules,
timber, brush, pile, packing, spill, `take`, `cut`, `stir`, `sink`, `lay_up` and so on) into `site.gd`, and let `place.gd`
keep `sites: Array`, the people and the buildings. `place.jam` and the calls others use must go on working for the site
you are at (nearest, with some slack so it does not flicker), and `m.tale.jam` must follow. Water: every jam has its own
pool and its own running or not (`main.gd` has `opened`, `shown`, `below`, `rush`, which are now per site; ask for the
exact change in `main.gd` with a patch file in your report, and apply it in your copy so you can test). Upstream water
can only run once it is let go; a jam that is open stays open. Other agents wait for this, so do it before anything else
and message the lead (`main`) when it is pushed.

**2. The first jam plays as it does now.** Same layout, same tests, no change to its ground.

**3. The second jam, in the wood at `layout.jams[1]`.** The new problem: **trunks too big for hands**, so Juno makes all
the difference and she cannot get in until Bram's way is cut (`helped {who = "bram"}`, by the thicket agent). Its own
settings with `tune`, its own layout from the search in `tests/jam.gd`: about 22 logs, four to six far too heavy even for
the lever until much has been taken from them. Doing it without Juno must be possible (lever inch by inch, or float it
out) and take at least twice as long. Target about 12 minutes of work with her.

**4. The third at `layout.jams[2]`** has a big pool under a bog: `ditches` so small that opening it floods the bog
meadow unless channels are dug (the channels agent raises `jam.ditches` and lowers the pool). Give it its layout and
settings. **The fourth at `layout.jams[3]`** may stay scenery.

**5.** `solid.gd`: the bed for timber must cover every jam to where its logs go, and its rebuild costs 5 to 9 ms in one
frame; spread it out. Each upper jam needs a pile, and somewhere its floating timber ends up.
Test: every jam holds its pool, can be opened with and without the horse, and one jam's water leaves the others alone.
