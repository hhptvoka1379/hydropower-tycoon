A small web page where the person draws the game's valley. First read `handoff/COMMON.md` on the branch
`claude/practical-pascal-udkcgt` of `hhptvoka1379/hydropower-tycoon` and follow it. **Your branch:** `claude/map-tool`.

**What they asked for:** "later I want to draw the map, make a little webui where I can drag items on a thing and draw the
different elements that we know are gonna have to exist so we have both a map and my spin on it".

**Build** one offline HTML file, `godot/tools/map/index.html`, that opens with a double-click and works with a trackpad
(no right-click, nothing that needs a middle button).
- **Drag on, move, turn, delete:** four jams, mill, cottage, church, stall or shop, crossing where the properties meet,
  ford, bridge, lookout, fish pools, where the horse stands, Thomas's meadow, the bog meadow, barn, sheepfold, lone tree.
- **Draw by hand:** the stream and its width, pack-horse path, lanes, footpaths, hedges, ditches, woods, meadows, grain.
- **Drawn by them, not tidied away.** Keep their actual strokes. They will be the ink of the map held in the player's
  hands, so also export a transparent PNG, black ink only, 1440 px on the long side. Offer a free pen for scribbles, notes
  and little pictures that are part of the map but mean nothing to the game.
- **Scale they can feel:** a scale bar, and the walking time along any path at 2.5 metres a second.
- **Nothing lost:** undo and redo, autosave in the browser, save to and open from one file.
- **Saves `map.json`:** size in metres; `places` as `{id, x, z, turn}`; `lines` as `{kind, width, points: [[x, z], ...]}`;
  `areas` as `{kind, points}`; `ink` as raw strokes. x runs east, z runs south, and the first jam is the origin. Write
  the format down in `godot/tools/map/FORMAT.md` so the valley can be built from it.
- It should look like a sheet of paper on a table, plain and quiet, not like an app. Lettering: the Fell fonts in
  `godot/fonts/`, embedded in the file.

Test in a real browser: draw, reload, save, open, export, with no console errors. Include pictures of it in use.
