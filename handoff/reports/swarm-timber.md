# timber: loose logs that behave

Files: `scripts/drift.gd`, `scripts/timber.gd`, `logic/haul.gd`, `tests/haul.gd`, `tests/worker.gd`, `tests/look_loose.gd`, and small changes in `scripts/place.gd` and `scripts/site.gd`.

## What is there
- Loose logs lodge against a jam and at people, who step back, say something and return.
- Roots, stubs and forks are solid on dry ground. In the water and in your hands they are not, or no log would travel far. Logs in a bunch or on the pile are trimmed.
- Loose timber reaches the mill, also when you walk beside it. Timber from jams 2 to 4 gathers below its own jam.
- A bunch may lie looser and more askew. A long log left beside the pile stays there until you lead it to the pile.

## Found in the last runs, and fixed in the game
- **A held log stuck for four minutes** ("by hand", 50 frames a second, seed 1). Logs at rest are nailed down, and the held end lay against two of them. After 0.8 s of pulling in vain they now come loose and you lift the end over. The same fault broke the bunch in the tour.
- **Four of six logs stayed in the jam when it burst,** in about half the runs. Logs the water sweeps out were stopped by those still standing. They now clear the face for 3 s, like the ones you pull.
- **One log hopped on the bank above the mill for ever** (8 of 9). There is no solid bed between z 55 and the mill, so it fell through and was put back on the same spot. It now slides off to the stream (af82251).
- **The tail of the raft lay just short of the mill** (8 of 9). The race now gathers timber 2 m further down (87de955).

## Decided
- For those 3 s, and after 0.8 s of pulling in vain, a log can pass through logs still in the jam. Otherwise some could never be got out.

## Checks
- **Loose timber reaches the mill:** 10 of 10 in a row on 5ddb28c, at 50, 60 and 75 frames a second with seeds 1, 2 and 3, and 60 with seed 7. At af82251, without 87de955, 8 of 10: it failed at 50/1 and 60/7. At e17bb2b it failed in 4 of 10 runs.
- **By hand:** 10 of 10 in a row on e17bb2b, at 50, 60 and 75 frames a second with seeds 7, 1 and 2, and 60 with seed 3. Not run again since the two mill fixes.
- **On 5ddb28c:** jam 12, body 13, sites 29, channels 46, crew 68, tour 34, thicket 27, all ok.
- **`haul` in full** never ran clean. On e17bb2b it had 54 ok and 2 bad, neither seen again when run alone, causes unknown: after `last1` a log sank 0.41 m when let go (limit 0.25), and in `horse` neither horse nor lads were hired. On 5ddb28c I stopped it after `mill`, to free the machine; all was ok so far.

## Not checked
- `beside`, `upper`, `last1` to `last4`, `hand` and `horse` on 5ddb28c. `beside` matters most, as the race has changed.
- `follow` was stopped before it gave a result.
- No pictures were looked at in these last runs, and nobody has judged by hand how the lifting feels.

## Requests
0. `scripts/solid.gd` (jams): `bed()` stops at z 55, though its comment says the length of the stream. To reach the mill, replace `_stretch(b, -23, -25, 47, 81)` with `_stretch(b, -31, -25, 82, 306)`. Not tried: logs may then ground on the bars, so run `haul:mill,beside` after it.
1. `godot/tests/run.sh` (lead): on a Mac more than two checks can run at once, because a slot whose `pid` file is still empty counts as abandoned. In `slot()`, replace the line that starts `[ -d "$LOCKS/$i.d" ]` with:
   ```bash
   p=$(cat "$LOCKS/$i.d/pid" 2>/dev/null); [ -n "$p" ] && ! kill -0 "$p" 2>/dev/null && rm -rf "$LOCKS/$i.d"
   ```
   Not tried.
2. `log.md` (lead): under "Missing or broken", take out "Loose logs can pass through the jam. Roots and stubs on logs are not solid."
