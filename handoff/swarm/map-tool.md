# map-tool: finish the cut-off report
**You own** `godot/tools/map/` and `handoff/reports/map-tool.md`. The session that built this was cut off: its report still
says `FRAMES` where a table should be.
1. Run `node godot/tools/map/check.cjs` and make sure all 20 checks pass here. Read the page as the person would use it.
2. Measure milliseconds per frame while sliding the sheet at 1440 by 860, for the drawn map and with 1500 more scribbles,
   in the browser there is here (Chromium). There is no graphics card, so say that these are slow numbers, and put them
   in place of `FRAMES`. If WebKit cannot be measured here, say so instead of guessing. Make the table's heads fit.
3. The sheet starts at 450 by 900 m but the valley is now 900 by 930 (`layout.map`). Start from that size, and add "Open
   the valley as it is": load `layout.json` by picking the file, showing its river, ways, fields and houses faintly to
   draw over. Nothing is fetched from the network.
4. The new things in the valley must be there to drag: four jams, gate, crossing, lookout, spring, sheepfold, well,
   ford, stiles. `FORMAT.md` says what each becomes.
5. A small script `godot/tools/map/to-layout.cjs` that puts a saved `map.json` into a copy of `layout.json` and lists what
   it could not place. Check it on the test map.
