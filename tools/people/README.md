# People

Everyone in the valley is built by code from one small file: `joan.py`, `thomas.py`, `pike.py`. No ready-made humans.
Needs Python with bpy, numpy, scipy and Pillow (`python3 -m pip install --no-deps scipy` if it is missing).

```bash
python3 tools/people/kit/skull.py  thomas bone   # the skull in clay, measured against living people. Then: flesh, then face
python3 tools/people/kit/make.py   thomas        # paints and builds godot/models/thomas.glb, and puts the walk in figures.json
python3 tools/people/kit/look.py   thomas face   # quick pictures into tools/people/out/ (needs the paint: make.py thomas paint)
python3 tools/people/kit/check.py  thomas        # ok or FAIL for every rule in handoff/cast/COMMON.md
python3 tools/people/kit/lineup.py               # everyone, side by side, sun and shade
```
`CAST_OUT=/some/folder` keeps your trials out of the game. `look.py` takes several at once: `whole,face,form,close,arms,legs,walk,poses,lod,bare`.

## How to make the next one
1. Copy the file of whoever is nearest. Write one line on who they are. Set `sex`, `height`, `age`.
2. **Bones first.** Only `face`, only `skull.py`. Front, three-quarter, side, from above and below, in clay. Do not go on until it is a person.
3. `body` and `stance`: say where hands and feet are; elbows and knees find themselves. Weight on one leg. Look at `clay_whole`.
4. `wear`, then dyes, then mends, dirt and age. Last, `brow_up`, `frown`, `mouth.corners`: what they are thinking.
5. `make.py`, `check.py` until nothing says FAIL, `lineup.py` beside the others.

## The settings
All of them, with what they do, are at the top of `kit/person.py`; a wrong name tells you the right one. Only write what differs.
- `face` the skull (`long wide jaw jaw_low cheek hollow chin brow slope deep head_long head_wide`), flesh (`fat jowl folds`), features (`nose eyes mouth ears`).
  1 or 0 is ordinary. A little goes far: 5% on a length and 2 mm on a bone is a different person.
- `skin` tone, sun, red, `lines` (from age if left out), stubble, dirt under the nails, `smudge` of a dye.
- `hair` style `short long curled thin tucked none`, colour, grey, length (mm below the eyes), volume, curl.
- `body` build, and `muscle` 0 to 1.2: forearms, wrists, calves, chest and neck, seen through the shirt too.
- `stance`, `moves`: `walk` in metres a second and `step` in seconds for two steps; the feet cannot slide, whatever you put.
- `wear` one line per garment; each is a function `garment_<name>` in `kit/clothes.py` (men) or `kit/womens.py`, with its settings in its
  first lines: shirt breeches stockings shoes boots jerkin coat leather_apron belt; shift bodice skirt petticoat apron kerchief shawl; on the head hat cap coif beard.
  `coat` and `shawl` come off in the game and are a mesh of their own.
- Dyes are names in `DYE` in `kit/paint.py`, or `(r,g,b)`. `mends=[dict(at=(x,y,z),size=,shade=)]` sews on a patch at a point of the body.
- Something nobody else has: `def extra(level):` in their file, using `grid`, `tube`, `ribbon` from `kit/body.py` and `Paint`.
- Body lengths are metres on a body 1.6 m tall, scaled to `height` at the end. +x is their left, -y is forward.

## What went wrong, and the cure
- **Faces looked deformed however they were painted.** The skull was wrong. It is now bone, then flesh, then features (`kit/bones.py`), and measured.
- **Dark nicks under the eyes.** The eyeball stood 8 mm proud of the cheek. Print the depths before changing paint.
- **Jagged outlines.** Up to 9,000 triangles close by, coat and all; about 1,500 and 400 further off. Put columns where the outline is (hat, cap, shoulders); inside the outline the relief carries the form, so save there.
- **Under-clothes showing through.** Two layers must have their columns at the same angles and follow the same bones. Give the outer one 6 mm or more. Do not bend one garment's neckline alone: cut them all to the same trunk.
- **Loose sheets over the shoulders** left black gaps. A kerchief or shawl is one piece laid over a measured outline (`over_all`).
- **Feet that snap when they stop.** The game pins the ankle, so the toe may not lift much over 20 degrees.
- **Sliding feet.** The sole rolls heel, flat, ball at ground speed; the hips ride as high as the leg allows.
- **Blinks came out of the exporter as nothing.** `rig.export` writes the true values into the file itself.
