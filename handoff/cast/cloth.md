# Hob put right in ceramic; people in living skin; cloth for all; by code
Worker **cloth** on the other Mac, branch `claude/cast-cloth`, new, from `claude/practical-pascal-udkcgt`. Yours: `hob_body.gd`, `body.gd` (its material), materials in `figure.gd`, `villager.gd` only for its materials, `tools/people/`, new shaders. Not `hob.gd` (agent guide is in it), not `land.gd`.

**What the person said,** looking at Hob from all sides (`tests/look_guide.gd -- <folder> hob`): "you see yourself how that has issues already lol. also the texture should be more akin to ceramic and the fabric cloth which you could figure out programmatically like with procedural textures, can that be done? same goes for the other characters"
**And on seeing Joan in it, 24 December:** "I just wanted it on hob because it's a helpful gnome, people get just.. skin? which could get a bit better too but please make it procedural". So: **ceramic for Hob only.**

## 1. Hob's body
What is wrong, as I see it: running, a thigh sticks out of his coat as a dark bare tube with a gap at the hip; the coat is one stiff bell that legs come out of; the beard and hair are separate slabs with gaps, the moustache floats before his mouth; the cap's pompom is a flat star; the pouch
is a blob sunk in the coat; the pointing arm leaves its sleeve like a pipe from a hole; he has no neck and his shoulders stick out as corners. Make him one well-made little figure: closed at every joint in every pose he takes (standing, talking, pointing, running, crouching, half in the grass), a coat whose skirt swings and opens over the legs,
a beard and hair of one body with carved locks. Keep who he is: red crooked cap with feather and patch, big nose, striped hose, curly boots, cross eyebrows.

## 2. Three stuffs, made by code
- **Ceramic, for Hob and nobody else:** skin, hair, beard, eyes, buttons, boots: like a fine painted porcelain figure. Smooth, a soft clear glaze that catches the sky, colour a little deeper in the hollows where glaze gathers, faint brush strokes in cheeks and brows, a hint of crackle seen only from close by. Warm and alive, not wet plastic, not a doll that frightens: soft light through ears and
  nose helps.
- **Skin, for all people:** alive and matt, no glaze, no crackle. Pores and fine lines as relief, finest on the cheek, coarser on nose and brow, creases over knuckles and at wrist and elbow. Colour that is not even: red in cheeks, nose, ears, knuckles and elbows, paler inside the arm, sun on nose, forearms and neck, freckles and small veins where they belong,
  weathered on the old, stubble on men. Only a faint, broad sheen on brow, nose and lip, more when sweating at work. Light goes a little way in: soft at the edge of a shadow, reddish through ears and nostrils. Hair in strands, eyes and lips a little wet. All of it made by code: no photographs, no scans. Each person differs by age, sun and trade.
- **Cloth** for everything worn: you see threads. Linen plain weave, wool twill with a soft nap that lights up at the edges, knitted hose, felt for hats, leather for belts. Folds, seams with stitches, hems and worn places, no shine at all. The contrast of the two is the point.
- **How:** small repeating weave textures (relief and roughness) made by code once at the start and laid on in the shader, by the clothes' own coordinates or from three sides where there are none; stitches and wear painted by the kit. Not worked out for every dot of the screen. Threads fade out by about 6 m, everything of it by 12 m, so that nothing shimmers and it costs
  next to nothing further off.
- The same cloth and light for all; skin for Joan, Thomas, Pike, the old bodies and the villagers; ceramic for Hob. Say which part is which stuff by a mask in the texture or the point's colour. Keep eyes that look at you, blinking, coats that come off.

## Order
1. Hob whole, with both stuffs, and Joan beside him in skin and cloth: **one picture** of both close by, daylight, and one of him running. Push, tell the main session, and go on without waiting to
2. Thomas, Pike, the old bodies and the villagers.
Checks: `figures hob villagers look_people manor ending`. No frame dearer than now by more than 0.5 ms with six people near. Few pictures. Report `handoff/reports/cast-cloth.md`.
