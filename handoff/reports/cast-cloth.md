# Cloth: Hob whole, and Joan beside him

Pictures: `cast-cloth-hob-joan.jpg` (both at noon), `cast-cloth-run.jpg` (Hob running).

## Made
- `weave.gd`: linen, twill, knit, felt, leather and crackle, made by code once at the start (about 0.2 s).
- `people.gdshaderinc`: the light of both stuffs. `clay.gdshader` uses it for bodies made by code, `worn.gdshader` for the modelled people.
- `hob_clay.gd`, `hob_body.gd`: Hob as one skin over 18 bones; the skirt swings and opens.
- `worn.gd`: works out from the model which patch of the picture is skin, hair, linen, twill, knit or felt. No model file was changed.
- `body.gd`: points carry their stuff. `figure.gd`: five lines that put the material on.

## Decided
- Threads are thicker than true ones, or nobody would see them. They fade from 3 m and are gone at 8 m.
- Skin gets a pale ground under the paint and half the pores.
- Thomas and Pike share `figure.gd`, so they already wear the new stuffs. They were seen in one picture only and not tuned.

## Cost
- Six modelled people near, old and new material in turn, five turns in one run: graphics card +0.13 ms on average (-0.08 to +0.31).
- Bench, noon, two runs each: graphics card average 6.21 and 6.21 ms before, 6.15 and 6.04 after. Whole-frame times cannot be compared: other work was loading the machine.
- Hob has 103 thousand triangles and takes 3 to 6 s to sculpt on this loaded machine. His own cost close by was not measured apart.

## Checks
figures 78, hob 25, villagers 45, look_people 21, manor 49, ending 64: all ok. There is no check named `pass`.

## Not right yet
- A small white glint under Joan's chin when the sun is behind her; the old material does not have it.
- Joan's face is dark in the shade, as it was before.
- Hob's beard locks are somewhat lumpy.

## Not looked at
Hob talking and half in grass; shimmer in motion; morning and dusk.

## Shared files
None touched outside the worker's own list.
