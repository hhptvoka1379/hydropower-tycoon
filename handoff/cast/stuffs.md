# Fur, wood, stone and the rest: every surface its own, made by code
One worker on the other Mac: **stuffs**, branch `claude/cast-stuffs`, new, from `claude/side-joined`. Yours: the materials in `buildings.gd`, `shape.gd`, `timber.gd` with `bark.gdshader`, `cottage.gd`, `channels.gd`, `thicket.gd`, `pockets.gd` with `prop.gdshader`, Juno's and the cow's coats (`folk.gd`, `villagers.gd`: the material and how it is laid on, not the shape),
a new `scripts/stuff.gd` and its shaders. Not yours: people, Hob and their clothes (`handoff/cast/cloth.md`), Juno (`handoff/cast/horse.md`), `hands.gd` (busy; its tools come last, ask first), grass and ground.

**What the person said,** after asking for ceramic skin and real cloth made by code: "same goes for the furs and the other materials, they don't have the textures they should have, they should all be procedural"

## What to make, in this order
1. **Fur.** Juno's is made by the worker horse; use the same for the cow and the rest. For her: a short summer coat lying the way hair lies on a horse (down the neck, back along the flank, whorls at chest and flank), a sheen that moves as she does, darker where she sweats under harness, mane and tail in strands, feathered hooves. Then the cow, and any fur or fleece people wear or that lies about. A strand texture along the coat does most of it; a few thin shells only within about 5 m, if they are cheap enough.
2. **Wood:** oak beams with grain along the beam and end grain on the ends, axe marks, silvered outside, darker within; planks, doors, handles worn smooth where hands go; bark by kind of tree; wet logs dark and shining, dry ones not.
3. **Building:** thatch in straws and layers, lime plaster with hand marks and damp at the foot, flint and stone with mortar, brick, slate or tile, cobbles, the mill wheel's green slime.
4. **Small things:** leather (satchel, pouch, harness, belts), iron with rust and a bright edge, brass, horn, rope and twine with their strands, straw, bread, paper, clay pots, wicker.

## How
- Repeating textures of colour, relief and roughness made by code once while the game starts (on threads, under a second in all, kept small), laid on by the thing's own direction or from three sides. No downloaded or stored pictures. Nothing worked out dot by dot on the screen that a texture can hold.
- By distance: full detail to about 8 m, plain relief to 25 m, beyond that the mean colour as now. No shimmer.
- One look for everything: English daylight, a little worn, nothing shines that should not. Only Hob is ceramic, on purpose.
- At most 1 ms a frame more than now, all together, at 3420 x 2082 with the village in view (`tests/bench.gd` before and after each group). A group that costs more gets cheaper first.
- `channels.gd`, `cottage.gd` and `thicket.gd` change colours as the game goes (wet, repaired, cut): keep that.

Push after each group, fur first, with one picture before and after from about 2 m. Checks: `villagers crew sites thicket channels days paper tour valley` and a new `tests/stuffs.gd` (every stuff is made, none falls back to a plain colour close by). Report `handoff/reports/cast-stuffs.md`.
