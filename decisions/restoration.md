# Clearing the stream, rural England, 1670s: first usable arc

> This is the original design note. Newer decisions are in [`decisions.md`](../decisions.md) at the top of the repository, and where the two differ that file wins.

## Context
Nothing is usable as the game you want, and the core loop isn't fun: the old build plays itself
(classic start, no input: ~$445/day, 4/20 quests on day 1, none more by day 180), the walking demo
has nothing to do, and the Three.js build is a placeholder. The new goal replaces survival: clear the
debris jams choking a stream and restore it, while a water mill on that stream earns on its own.

## Your choices so far
- Debris jams only (no big old dam). You walk and do the work.
- A short full arc (20-30 min) first. Quiet mood, neighbours with a stake.
- Rural England, 1670s. No frostbite survival; the pull is helping others and keeping to your purpose.
- You are a jobbing labourer who took a gig and was handed a massive job, in return for a home.
- Skills come from neighbours' side jobs. Every task can be done without one, only slower and worse.
- Help comes from tools and hands. Crew planning comes later and never replaces your own work.
- The house is yours to repair, whenever you choose to spend time on it.
- The steward and the neighbours both give you the job.

## Design
**The bargain:** the steward lends you a broken-down cottage from day one. It is granted to you only
if the neighbours vouch that the water runs. (My way of joining your two answers.)

**Opening:** steward and neighbours gather on the path where their properties meet, in a dry spring.
One jam, three complaints, all in view: the meadow below it is dry (no water, no hay, no winter feed), the
meadow above it is a bog, and the mill wheel has stopped. Each says what is wrong for them.

**Valley (one, hand-built):** the path crossing, hay meadows and their water channels, grain
fields that rely on rain, the mill and its
wheel, your cottage, the pack-horse path, four jams upstream of rising difficulty, a lookout.

**People (names are placeholders):**

| Who | Their side job | What you learn |
|---|---|---|
| Ilse, miller | mend the wheel | carpentry: levers, sluice boards, wheel repair |
| Tomas, farmer | tend the ditches | ditching: relief channels that lower water before you pull |
| Wren, fisher | watch the fish pools | reading water: see which log is holding |
| Bram, pack-horse trader | clear the path so horses move faster | ropes and haulage: drag big logs with a horse |

**Mill:** runs itself with Ilse and replaces the hydropower station. While the wheel turns, a share of
the toll is your wage. The wheel wears and needs mending; kept up, it turns a grindstone (sharper bill
hook and axe). Bram brings iron for hooks once the path is clear.

**Clearing a jam (the heart of the game):**
1. Strip branches and leaves, which hide the structure.
2. Prod the compacted base with long rods, letting pooled water bleed away slowly.
3. Study the logs and stones, then pull them in the right order.
4. Haul the timber off and stake the torn banks with willow.

**Young lads:** you pay them from your wage to strip brush and prod the base, which gives the next
generation work. You direct where they stand, and call them clear before a key log goes. Later jams
add fuller crew planning.

**Neighbours' time:** they have their own fields. At sowing, haymaking and harvest they cannot come,
or their crops rot.

**Arc:**
1. Gathering and the bargain.
2. First jam, at the mill race, alone and unskilled. The wheel turns and your wage starts.
3. Open choice: side jobs, jams two and three, cottage repairs, hiring lads.
4. The great jam: everything you learned, with lads and whoever is free.
5. The gathering again: the neighbours vouch, the fish are back, the house is yours.

**Rules that make it a game:**
- Pulling fast or out of order sends a surge and silt onto ditches, fields, wheel and fish.
- Wet weather flushes silt but raises flood risk; dry spells are safe but the wheel earns less.
- Time is the real choice: stream, side jobs or your own home.
- No game over, no hunger or cold meters. Mistakes cost time and change what people say at the end.

**Time:** walking runs a slow clock; "rest until..." skips days or weeks, then shows what changed.

## Build
Dropped: electricity, market, price rules, quests, god mode, shop, bankruptcy, extra sites, the demo's
swimsuit character. `game/legacy`, `src/`, `spec/` stay untouched.

| Part | Approach |
|---|---|
| `game/restore/` (new, pure) | jam pieces and what they hold, pooled water, surge, silt, wheel wear, wage, skills, lads, seasons, fields, cottage, fish, vouching |
| Reuse | `resVol`/`resLevel` (`game/sim/reservoirs.js`) for pooled water; `climateAt` (`game/sim/climate.js`) retuned for England; wheel power is flow x fall x efficiency |
| `game/world/` (new) | Three.js valley with one height function for walking, water and placement |
| `game/player/` | port `walkerStep`, `groundY`, `planPath`, follow camera from `game/reference/freeroam/index.html` (see `game/notes/freeroam-inventory.md`); new character in period work clothes |
| `game/ui/`, `game/main.js` | **open:** to be brainstormed with the user before any UI is built; no generic HUD or card layout |
| `build/bundle.mjs`, `package.json` | extend the purity check to `game/restore`; fix `npm test` to `node --test game/tests/*.test.mjs` |
| `decisions/restoration.md` | this design; mark `FABLE_PLAN.md` superseded |

Before art: a short check of 1670s English mills, tools, dress and who was responsible for clearing
watercourses.

## Order (each step ends with something you can check)
1. Design note, test fix, jam rules, and **one jam you can play** in a plain page. You judge whether
   reading and pulling is fun before anything is built around it.
2. The valley, walkable, with crossing, fields, mill, cottage, path and jams. Page and screenshots.
3. Gathering, mill and wage, first jam in the world, one side job, lads, rest-skip.
4. Other side jobs, remaining jams, cottage repairs, seasons, ending, journal. Full arc.

Commits go to `claude/practical-pascal-udkcgt` and are pushed; no pull request. Following the repo's
handoff note, commit messages carry no AI attribution lines. Playable builds are shared as a private
page, since `dist/` is not committed.

## Verification
- `npm test`: every jam solvable with no skills; skills measurably faster and safer; rash pulls flood
  fields; do-nothing never finishes; no stuck state; same seed gives same result; existing 22 tests.
- `npm run build`, then Playwright: no console errors, walk to every place, complete the whole arc by
  clicking, screenshot each stage.
- You play it; pacing and fun are judged by you, not by the tests.

## Status
- Step 1: `game/restore/jam.js` (rules), `game/restore/solve.js` (finds the best clean run, for tuning),
  `game/jam/` (test page, `npm run build:jam`). The page's look is a throwaway, not a UI direction.
- Next: the user judges whether the jam is fun, and the UI is brainstormed.
- `master` was cleared on purpose; the old tree is on `archive/hydropower-tycoon`. Do not merge this branch
  into `master` as it stands: git would drop every file that is unchanged since the clearing.

## Changes since the plan (these win over anything above)
Decided by the user:
- A 3D game, first person, so your hands and the work are in view. Being moved to a Mac game; engine
  not chosen yet. Assets will come from Blender later.
- No clock on screen.
- P, O, I and U are action keys. I opens what you carry (pockets; a satchel must be bought at the shop).
  One key shouts and brings up a message wheel. There is a map.
- No generic typeface and no cookie-cutter UI. The UI is settled before more is built, and judged in a
  3D scene, not in HTML.
- The stream waters hay meadows, not grain. Neighbours want access to it so their land has water at all.
  Why: `docs/research/england-1670s.md`. The opening's spoken lines are still to be written, and sharp:
  nobody just says "my wheel's stopped".
  Tone not settled; samples in `decisions/opening-dialogue.md`.

Not decided: engine, what the other keys do, how the wheel, map and pockets look.
The flat jam page is only a rules test. A 3D jam needs its rules reworked for a real tangle.
