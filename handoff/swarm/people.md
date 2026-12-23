# people: faces, coats, hands, bags
**You own** `scripts/folk.gd`, `scripts/body.gd`, `scripts/hands.gd`, `scripts/pockets.gd`, `scripts/prop.gdshader`, new
`tests/look_people.gd`. Someone else made these with care: improve, do not start again.
1. **Faces are dark under hat brims at midday.** They must be readable in the renderer of the air work.
2. **Coat hems kink when people walk.** Fix the skinning there.
3. **A pose for carrying the end of a log,** heavy and light, as a named pose in `hands.gd`; `main.gd` makes do in `_carry`.
   Also one for pushing with a lever, and a **ditching spade** as a tool that is only there once lent
   (`hands.lend("spade")`, `hands.take_back("spade")`), with its stroke.
4. **The satchel hanging on Pike's stall is still an old box.** Make the one in `pockets.gd` usable there and give the
   exact change for `make_satchel` in `buildings.gd` as a request.
5. **New people for the manor agent,** made only from `person()` with a kind: a woman (Joan: coif, apron, skirts),
   a steward (better coat, hat, a roll of paper), an old farmer. Let `person()` take `{kind = "woman"}` and so on as a last
   argument, with today's calls unchanged. **Push this first** and message `main`, others wait for it.
6. Small life: people look at you as you come near, shift their weight, wipe a brow after work. Cheap.
Look at every one of them close up, standing, walking and from behind.
