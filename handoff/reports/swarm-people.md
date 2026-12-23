# people: hands, the spade and the satchel

The job was cut down to `scripts/hands.gd` and `scripts/pockets.gd`. `folk.gd` is back as it was, and `folk.gdshader` is
gone. Faces, coats, new people and small life (points 1, 2, 5 and 6 of the brief) belong to the session making the bodies.

## What is there
- **The ditching spade.** `hands.lend("spade")` puts it in your hands, unless they are full; `hands.take_back("spade")`
  takes it. O goes past it only while it is lent. It is remembered over the hill in `tale.kept.lent`. The click that takes
  it does not dig. A stroke takes 0.95 s: up, in, back on the crutch, and a spit of earth thrown to your left.
- **The lever** goes in under, then you put your weight on it. Nothing to call: it is the stroke of `hands.use()`.
- **`hands.carry(at, r, heavy, along)`**, a log's end. `at` is the middle of the log where you hold it and `along` the way
  the rest of it lies, both as the camera sees them; `r` is how thick. Call it every frame. Light: one hand under, one on
  top. Heavy: clasped from both sides, and your arms shake. It works whichever way the log lies.
- **The satchel shut**, `Pockets.hang(node)`, in the light of the world, with its strap up to a hook.
- **The purse in words** past sixteen pence (`Pockets.spoken`), from the earlier work, already joined.

## Decided
- The spade's stroke is made for eyes turned about 33 degrees down, at the ditch. Looking level, the blade stays above ground.
- A hand on the near side of a log goes under it, and on the far side over it. Otherwise a sleeve filled the view.
- Your arms may reach 1.0 m, not 0.72 (request 1): the held end is about 0.98 m from your eyes, so the hands fell short.

## Checked
- `run.sh look_people`: 21 ok. Without a window it checks the lending, the stroke, the grips, the poses all round and the
  satchel's size. With a window it takes the pictures.
- On this branch with the changes to `main.gd` and `buildings.gd` laid in: `tour` 34, `body` 13, `haul` 28, `valley` 51,
  `sites` 29, and `thicket` 27 with the path agent's files, all ok.
- The patch applies to `swarm-joined` at 99e14d4, and this branch merges with it without conflict.

## What does not work, or was not checked
- **Nothing was run on `swarm-joined` itself**, nor the spade with the channels part. That part already calls `lend` and
  `take_back`, but its digging was not tried with this stroke.
- The poses were judged from still pictures. Nobody has felt the strokes or the shaking in play.
- On thick, ragged logs a palm can stand a few centimetres off the bark: the pose takes the log as round.
- Pointed at, the satchel goes pale yellow. A plain box there does the same: it is `glow` in `main.gd`, strong in shade.

## Requests
All three are in `swarm-people.patch`: `git apply handoff/reports/swarm-people.patch`, after joining this branch.
1. **`main.gd`, `_carry`**: the last five lines become
   ```gdscript
   var at := tip.limit_length(1.0) if tip.z < -0.25 else Vector3(0.24, -0.5, -0.8)
   hands.carry(at, float(body.get_meta("r")), Haul.pace(drift.kg(body), drift.afloat(body)) < 0.6, cam.global_basis.inverse() * body.global_basis.y * -signf(held.at.y))
   ```
   and in `_process`, before `hands.hold()`, `else:` becomes `elif not ask("grasp", []):`, so a part can hold something.
2. **`buildings.gd`**: preload `pockets.gd` as `Pockets`; `make_satchel` is only `Pockets.hang(n)`; the two rods for the
   strap become one iron hook. The strap now leaves the stall with the satchel when you buy it.
3. **`thicket.gd`, dragging a bough: yes, `hands.carry` fits**, light for a bough and heavy for the trunk. A new `grasp()`
   calls it. The end is held 1.0 m up, not 0.55, or your hands are out of sight. Tried on the first and the fourth.

## Pictures
![The spade: held, going in, and a spit on its way out](people-spade.jpg)
![A light log and a heavy one, with request 1 laid in](people-carry.jpg)
![The satchel on Pike's stall](people-satchel.jpg)
