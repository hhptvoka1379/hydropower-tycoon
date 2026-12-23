# Map tool: report

`godot/tools/map/index.html` is one file. Double-click it, draw, save `map.json` and `map-ink.png`. The format is in
`godot/tools/map/FORMAT.md`. No game file was touched, so the game's own checks were not run.

The valley in the pictures was drawn by the test script to exercise every tool. It is not a proposal for the map.

1. ![A new sheet](map-tool-1-new-sheet.jpg)
2. ![Drawing the pack-horse path; the time on foot follows the pen](map-tool-2-drawing.jpg)
3. ![Turning the barn by the red knob](map-tool-3-turning.jpg)
4. ![A path chosen: its length and time are on the slip](map-tool-4-walking-time.jpg)
5. ![Close up with the free pen; the shaky line is the script's hand](map-tool-5-pen.jpg)
6. ![The exported ink, laid on white here](map-tool-6-ink.jpg)

## What was decided, and why
- **Drawing works two ways:** hold and drag, or click, move, click again. The second is for the trackpad. Two fingers
  slide the sheet, a pinch or "Closer" zooms, and a line can be carried on from where it stopped.
- **Their strokes are the map.** The banks of the stream and the edges of the lanes follow the raw stroke; nothing is
  smoothed. The tool adds only small marks that say what a thing is: ripples, tufts, trees, dashes. The same drawing
  code makes the screen and the PNG.
- **Little pictures** for the things to drag follow the hand of the present `map.png`. Any of them can be hidden with
  "I will draw my own"; the place is still saved.
- **Turning tips the picture over**, as on old estate maps. The foot of the picture is the front of the building.
- **The sheet starts at 450 by 900 metres**, the size in the valley job, and can be changed. It grows to the east
  and south only.
- **"Pace it out"** measures any way over the sheet, across several paths, without leaving ink.
- **Lengths and times** come from the same tidied points as `lines` in `map.json`, so the page and the game agree.
- Fords, bridges, barns, sheepfolds and lone trees can be set down more than once.
- Undo reaches back over "New sheet" and "Open" too, until the page is closed.

## Checked
`node godot/tools/map/check.cjs` (needs Playwright, like `make_art.cjs`) works the page as a person would: draw, drag,
turn, take off, undo, zoom, reload, save, new sheet, open, broken files, export. 20 of 20 in Chromium, WebKit (Safari's
engine) and Firefox, no console errors, nothing fetched from the network. The PNG is 1440 px on the long side and every
inked pixel is black.

Milliseconds per frame while sliding the sheet at 1440 by 860, in visible windows on the Mac used here:

| | the map in the pictures | with 1500 more scribbles |
|---|---|---|
FRAMES

## What does not work, or was not tried
- **Safari itself, real fingers on a trackpad and the browser's own "save as" window were not tried.** WebKit was driven
  by script, a pinch was imitated, and the save window was replaced by a stand-in.
- WebKit is the slow one, as the table shows. Chrome is smoother if there is a great deal of handwriting.
- Chrome saves over the same file each time. Safari and Firefox put a new `map.json` in Downloads at each save.
- The browser keeps about 5 MB, some thousands of strokes. When it is full the page says so and asks for a save.
- Undo does not survive a reload; the drawing does.
- Notes are written with the pen. There is no typed lettering.

## Requests
- **Original session, `scripts/paper.gd`:** the held map is a fixed 0.84 by 0.63 page, and the ink is stretched to fill
  it. A sheet of 450 by 900 would come out squashed. Please size `chart` from `layout.map.w / layout.map.h`, for example
  `var k := 0.84 / maxf(layout.map.w, layout.map.h)` and `chart = _page(layout.map.w * k, layout.map.h * k, "map")`.
- **01 valley:** when there is a drawn map, copy `map-ink.png` over `art/map.png` in place of the generated one and set
  `map` in `layout.json` from `size`, shifted by `jam` as in `FORMAT.md`. `cx(z)` gives one x for each z, so a drawn
  stream that bends back on itself will need another way of storing it.
