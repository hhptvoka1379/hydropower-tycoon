# models: people who look like people
**You own** `scripts/folk.gd`, `scripts/body.gd`, new `models/`, new `tools/people/`, new `tests/look_models.gd`. The people agent
keeps `hands.gd` and `pockets.gd` until you are ready for the hands.
The person has turned the people down three times: "less sausage or bean shapes", then "the models are still atrocious, I bet
you can mesh something more realistic", then **"the human models should be better, try making a woman, that way you can see
at first glance if she looks good or not"** and "still light to run meshes and verts wise".
The old way, bodies made of tubes in GDScript, has reached its end. Do not improve it: replace it.

**Tools, all working on this machine:** Blender as a Python module (`python3 -c "import bpy"`), with Cycles on the processor for
pictures. MakeHuman's human base mesh with its shape targets, rig, weights and skins (github.com/makehumancommunity,
reachable by git and by raw.githubusercontent.com). Read its licence yourself first: use only what is CC0, and write source
and licence in `models/LICENCES.md`. Keep downloads out of the repository; keep the script that makes the models in it.

## 1. One woman, Joan the miller, about 45
A widow who runs a mill: strong forearms, tired, dry humour, flour on her. Grown and fully dressed: linen coif, kerchief at the neck,
a laced bodice over a shift with sleeves pushed up, a full wool skirt with a petticoat showing, an apron, latchet shoes.
`docs/research/england-1670s.md` and period pictures as you know them. Muted plant-dyed wool and undyed linen.
- **The face first.** A real person, not a doll and not a beauty: uneven, weathered, with proper eyes, lids, brows and mouth, readable
  from 2 m in daylight and in shade. Compare it with your idea of a good modern game character and be harsh.
- Body proportions and stance from the base mesh. Weight on one leg, shoulders loose. No T-pose stiffness.
- Clothes with thickness and folds: cut from the body's surface, draped with Blender's cloth simulation, then simplified, the
  fine folds baked into a normal map. Nothing pokes through when she walks.
- **Light to run:** about 8,000 triangles near, 2,500 from 12 m, 600 from 35 m; one skeleton of about 25 bones shared by everyone;
  one material and one 1024 texture set a person; the file under 2 MB. Measure it.
- In the game she stands, breathes, shifts her weight, looks at you, blinks, talks a little when she speaks, walks and carries.
  Keep the calls others use: `Folk.at`, `person(...)`, `say`, `go`, `turn_to`, `moving`, `facing`, `wade`, `give_rod`, `habit`.
Make pictures of her in the game (`COMMON.md` says how): face close up, whole figure front, side and back, mid stride, beside the mill,
in morning and midday light. Look at each with the Read tool. Go round again until you would be proud to show it: at least three
rounds, and write down what was wrong each time. Then push, and send `main` the paths of the four best pictures. Go on without waiting.

## 2. Everyone else, from the same script
Each a different person in face, build, age and stance, never one body in different colours: Thomas (dry, thin, 50s), Perry (stout,
red in the face), Edgar the steward (neat, better coat, a roll of paper), Bram (broad, weather-beaten, leather apron), Pike the pedlar, and the two
lads, who are thin youths in cut-down clothes. Men in felt hats, shirts, waistcoats or coats, breeches, stockings.
Then Juno, a heavy work horse with real weight in her, in collar and harness.

## 3. Your own hands
The hands in front of you, from the same base mesh: real knuckles, nails, dirt, a rolled linen sleeve. They must hold every tool in
`hands.gd` in the poses that are there. Agree the change with the people agent's report.
