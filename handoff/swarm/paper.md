# paper: the map and the sheet
**You own** `scripts/paper.gd`, `scripts/paper.gdshader`, `tools/make_art.cjs`, `art/`, new `tests/look_paper.gd`.
1. **The map is drawn 1.38 times too wide:** the page is 4 by 3 and the valley nearly square. Size the page from
   `layout.map.w / layout.map.h`, for any valley, so that a drawing from the map tool fits too (`tools/map/FORMAT.md`).
   If `art/map-ink.png` is there, use it instead of the made one. Hands hold it by the edges: give the lead new numbers
   for the two hand poses in `main.gd` if the size changes.
2. **How much you uncover** is now about 124 m around you; the valley is 900 by 930 m. Make it feel like finding things:
   try 45 to 60 m, more from the lookout.
3. **Ink that comes later:** `paper.mark(name, at)` draws a small hand-drawn mark with the pen, stroke by stroke, the next time
   the map is held: the second river's road and a cross at the hill edge when `m.tale` tells `given {what = "news"}`; a tick of
   a wave where a jam runs. No arrow, no "you are here".
4. **The second valley** (`far.json`, by the far agent) needs a map of its own from the same script:
   `node godot/tools/make_art.cjs far`. Until it is there, make the script take the layout's name.
5. **The printed sheet** says nothing of taking hold of a log, the twine, or the lever on heavy logs. Add a line for
   each in the same voice, with its woodcut. The person likes the ballad-sheet look: keep it.
`make_art.cjs` needs Playwright, which works here from any folder. Look at the art large and in the hand.
