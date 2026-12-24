# Cloth: Hob, and everybody else, in ceramic and cloth

Pictures: `cast-cloth-hob-joan.jpg` (noon), `cast-cloth-run.jpg` (Hob running, and in the meadow), `cast-cloth-village.jpg` (the modelled people, the old bodies and village women, noon and dusk).

## Made
- `weave.gd`: linen, twill, knit, felt, leather and crackle, made by code once at the start (about 0.2 s).
- `people.gdshaderinc`: the light of both stuffs. `clay.gdshader` uses it for bodies made by code, `worn.gdshader` for the modelled people.
- `hob_clay.gd`, `hob_body.gd`: Hob as one skin over 18 bones; the skirt swings and opens.
- `worn.gd`: works out from the model which patch of the picture is skin, hair, linen, twill, knit or felt. No model file was changed.
- `body.gd`: points carry their stuff. `figure.gd`: five lines that put the material on.

Order 2:
- The black wedge was the dark inside of the far front skirt panel, thrown above the belt because it turned about the middle of his body. The panels now hang from the belt, and the lining is less dark.
- The glint under Joan's chin came from the normal map bending the surface away from the eye. Mended in `worn.gdshader`.
- Hob has fewer triangles from further off.
- Pike's stockings are knitted, his buckles and Thomas's and Joan's hair are glazed.
- Old bodies and villagers wear the same stuffs, with finer threads and a duller glaze on the skin: their faces have few planes, and flashed white with Hob's glaze.

## Decided
- Threads are thicker than true ones, or nobody would see them. They fade from 3 m and are gone at 8 m.
- Skin gets a pale ground under the paint and half the pores.
- Shoes are ceramic, as the brief says of boots. Straw hats are woven like linen: there is no straw among the stuffs.
- The horses keep the old material.

## Cost (graphics card)
- Six bodies made by code near, new minus old, six turns: +0.32 ms on average (+0.23 to +0.44).
- Six modelled people, five turns: about +0.05 ms (-0.14 to +0.09); at order 1 it was +0.13 (-0.08 to +0.31).
- Hob himself, shown minus hidden, five turns: 0.63 ms at 0.75 m (0.59 to 0.67), 0.26 at 2.5 m (0.03 to 0.47), 0.05 at 8 m (-0.09 to 0.26). Fewer triangles did not make him cheaper close by.
- Bench, noon, two runs: 6.23 and 6.25 ms on average. At order 1 it was 6.15 and 6.04, but sound and the new grass have been merged since, so the two cannot be compared.

## Looked at
- Hob running (front, both sides, behind, low), talking, crouching, and standing, crouching and talking in meadow, pasture and path grass: closed at every joint seen.
- Dusk (18.5 h): nothing glares.
- Shimmer: how much dots flicker while the eye slides slowly, old and new: 2.5 m 0.006 and 0.017 (threads passing), 4 m 0.010 and 0.018, 6 m 0.013 and 0.016, 9 m 0.018 and 0.020, 13 m 0.024 and 0.026. Measured from still steps, not watched in play.

## Checks
figures 78, hob 25, villagers 45, look_people 21, manor 49, ending 64: all ok.

## Not right yet
- A village woman who sits has her knees through her gown; four sit in the church. It comes from the shape and pose in `villager.gd`, which this work did not change; only the material there was mine.
- Collars and aprons of the old bodies cut into the coat or gown under them, as before.
- Thomas has a pale sliver at the elbows, where the shirt comes through the coat.
- Joan's face is dark in the shade, as it was before.
- Hob's beard locks are somewhat lumpy.

## Shared files
`folk.gd` (not on the worker's list): `_legs`, `_arms`, `_trunk` and `_head` say which stuff the next points are (`clay.kind = ...`), two constants THREAD and SATIN, and the line in `person()` that makes the skeleton. `villager.gd`: the same in `_gown` and `_hat`, and that line. No shape was changed in either.
