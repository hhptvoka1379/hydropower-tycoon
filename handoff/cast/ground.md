# Ground up close
Comes **after timber, jams and grass are joined**. Branch `claude/cast-ground`, new, from `claude/side-joined`. Yours: `land.gd` (ground, stones; not the grass), `ground.gdshader`, and new files beside them.

**What the person asked for:** better ground up close: paths and mud with ruts, stones and puddles; thicker grass with clover and daisies; wet stream banks with pebbles. The far land stays as it is, at 60 frames a second. "use LoD logic to keep it runnable and nice up close"

## What to make
1. **Paths and mud.** Two cart ruts and a trodden middle, hoof and shoe marks where people gather, loose stones at the edges, puddles in the low places that hold the sky. Wet in the early spring, puddles shrinking day by day, dry and cracked by hay time (day 6): follow what the season already does.
2. **Grass** has a worker of its own now, see `grass.md`; only fit the ground's colour to it. What it is to become: thicker where you stand, clumps of different height, clover and daisies scattered in drifts, not evenly. Short and worn towards the paths. Meadow, bog, dry meadow, stubble and corn stay different from each other; clover and daisies in meadow and verge only.
3. **Stream banks.** A dark wet band above the water that follows its level as the jams go, pebbles thickening towards the edge, mud between, some reeds and roots.

## Near and far
- **Three steps, and no visible change from one to the next.** About 0 to 12 m: everything, with small stones and flowers as shapes. 12 to 35 m: thinner grass, stones and flowers only as colour in the ground. Beyond that: exactly what is there now.
- Fade by thinning out or dithering over some metres, never by popping. Look for it while walking and while running (7 m/s).
- Detail in the ground's shader is worked out only near the eye: leave early by distance. Scatter in the squares that already come and go (`PATCH`, `_tend`, `_plant`, `_sow`), as MultiMesh, a few squares a frame, without shadows for the small things.

## What must hold
- **`height()` stays as it is.** People, logs, water and walking all rest on it. Ruts and puddles are looks, at most 3 cm deep, and never lift the ground over somebody's feet.
- `land.gd` puts the pale spring grass into the shader by looking for a line of it (`WINTRY`); `channels.gd` finds the ground by its shader's name. Keep both working.
- **60 frames a second on this Mac,** with room to spare: it once ran hot. Run `tests/bench.gd` with the same settings before you start and after each of the three parts, and write both numbers down. A part that costs more than 1.5 ms a frame gets cheaper before it is joined.
- No downloaded textures: made in code, like the rest.
- Every check passes; `valley`, `season`, `channels` and `tour` most of all.

Push after each of the three parts. Report: `handoff/reports/cast-ground.md`, with before and after from eye height on a path, in the meadow and at the stream, on day 1 and day 7. Six pictures at most, JPEG, under 300 KB.
