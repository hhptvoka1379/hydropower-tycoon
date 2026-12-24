# Juno made again: a proper cart horse
One worker on the other Mac: **horse**, branch `claude/cast-horse`, new, from `claude/side-joined`. Yours: Juno's body in `folk.gd` (`be("juno")` and what it builds), her harness, a new `scripts/horse_body.gd` or `tools/people/juno.py` with its model, and **her fur** (part 1 of `stuffs.md`, horse only; stuffs begins with the cow).

**What the person said** about the picture `cast-cloth-hob-joan.jpg`, where she stands behind: "the horse is still bad". She pulls the great logs, she is the only way through the great jam, and her last days are meant to touch you. She has to be worth it.

## What is wrong, as I see it
- The body is one smooth sausage: no withers, no shoulder blade, no hip bone, no ribs, no chest between the forelegs.
- The mane is a row of flat separate tabs, the tail a hard spike.
- Legs have no real knees, hocks or fetlocks; the feathering is a white sleeve that ends in a jagged edge; hooves are blocks.
- The head is a plain wedge: no cheek, no jaw line, no nostrils to speak of, small eyes set flat, ears too thin.
- The collar is a flat ring that sticks up behind her neck; the trace is a stiff rod through the air; the girth is a band painted round her.
- One flat brown everywhere.

## What she should be
- **A working mare of the 1670s:** about 15 hands, heavy but not a modern show Shire. Bay, black mane and tail, some white on the legs and a small mark on the brow. Not young: a slight dip in the back, a little grey round the eyes, a rubbed place under the collar. Kind.
- **Bones first,** as with the people (`tools/people/README.md`): skull, spine, shoulder blade, pelvis and leg joints in their true places and lengths, checked against measured cart horses; then muscle; then skin. Look at it in clay from front, side, behind and three-quarter before any colour.
- **Fur by code:** short hair lying the way it lies on a horse, a soft sheen that moves with her, darker when wet or sweating, long strands for mane, forelock, tail and feathers. No stored or downloaded pictures of fur, no ready-made horse.
- **Harness that hangs on her:** a stuffed leather collar that sits on the shoulders, wooden hames, a back band, chain or rope traces that sag when slack and go straight when she pulls.
- **She moves like one:** a four-beat walk with the head nodding, feet that do not slide; leaning into the collar with bent hocks for a pull; standing with one hind foot rested, ears that turn, tail that swishes, a shake of the head; and head down to graze for her day on the grass (`juno.gd` wants that and has not got it).
- At most 12,000 triangles close by, about 3,000 and 700 further off.

## How it is checked
Keep what others use: `horse.go`, `speed`, `facing`, hitching (`crew.gd`, `drift.gd`, `bunch.gd`), taking the harness off (`juno.gd`). Checks: `crew haul:horse great ending villagers tour`, and a new part in `figures` or a `tests/horse.gd`: feet stand still on the ground, nothing pokes through the harness, she grazes.
**First push:** one picture of her from the side and one three-quarter in harness, in daylight at 3 m, for the person. Then go on without waiting. Report `handoff/reports/cast-horse.md`.
