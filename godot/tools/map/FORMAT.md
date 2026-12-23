# The drawn map

`index.html` opens with a double-click and saves two files:

- `map.json`: everything on the sheet. It is also the file the page opens again.
- `map-ink.png`: the ink alone, black on clear, 1440 px on the long side. It covers the sheet edge to edge, so it
  lies over `size` exactly.

## Measures

Metres. **x runs east, z runs south, and the first jam is `0, 0`.** North is the top of the sheet. The game has its
first jam at `layout.json` `jam`, now `[0, -2]`, so add that to every point: `game = [x + jam[0], z + jam[1]]`.
If the first jam has not been set down, everything is measured from where it lies in the valley now, on a sheet of the
same shape. When the sheet was begun with "Open the valley as it is" there is also `"valley": true`: then `0, 0` is where
the game has its first jam, even if the first jam is dragged elsewhere.

```json
{
"size": {"x0":-236,"z0":-470,"w":450,"h":900},
"places": [
{"id":"jam1","x":0,"z":0,"turn":0},
{"id":"barn","x":174,"z":105,"turn":90}
],
"lines": [
{"kind":"stream","width":14,"points":[[14,-470],[-21,-350],[26,-220]]}
],
"areas": [
{"kind":"meadow","points":[[-218,-45],[-56,-38],[-66,120],[-214,122]]}
],
"ink": [
{"kind":"stream","width":14,"points":[[14.02,-470],[13.1,-466.4]]},
{"kind":"pen","width":1.5,"points":[[82,220],[84.5,217.3]]}
]
}
```

## size
`x0, z0` is the north-west corner, `w, h` the width and height. The same shape as `map` in `layout.json`; add `jam` to
the corner as above. All four are metres, and need not be whole numbers.

## places
`turn` is in degrees, 0 to 359, clockwise seen from above. At 0 the front faces south, at 90 west, at 180 north, at 270
east. In Godot: `rotation.y = -deg_to_rad(turn)` for a model whose front is +z. Jams, bridges and fords have no front:
at 0 they reach from west to east, across a stream that runs north to south.

| id | what it is | in `layout.json` it becomes |
|---|---|---|
| `jam1` | the first jam, the origin | `jam` and `jams[0]`, which stay where they are |
| `jam2` `jam3` `jam4` | the others going north; `jam4` is the great jam | `jams[1]` to `jams[3]`, put on the river |
| `mill` | the mill | `mill`, kept on the west bank |
| `cottage` `church` | buildings | the same names |
| `stall` | the stall or shop | `stall` |
| `crossing` | where the properties meet: the opening gathering | `crossing` |
| `gate` | the gate on the hill, looking to the next valley | `gate` |
| `ford` `bridge` | ways over the stream | `ford`, `bridge` |
| `lookout` | the high place | `lookout` |
| `spring` | the spring | `spring`, and its pool in `pools` |
| `well` | the village well | `well` |
| `stile` | a stile | nothing: the game makes one where a footpath of 2 m or less goes through a hedge |
| `horse` | where Bram's horse stands | `horse` |
| `tomas` | Thomas's meadow, the parched one below the jam | `tomas` |
| `barn` `sheepfold` | the barn, the sheepfold | the same names |
| `tree` | the lone tree | `oak` |
| `pools` | the fish pools | not placed: `pools` needs a size and a level for each |
| `bog` | the drowned meadow above the jam | not placed: it is an area in `areas` |

There may be several of `ford`, `bridge`, `stile`, `barn`, `sheepfold` and `tree`, though the game keeps one of each: the second is `bridge2`, then `bridge3`. Any
place may be missing. `"own": true` means its little picture is left out of the ink because they drew their own; the
place stands all the same.

## lines
What to build from. `kind` is `stream`, `packhorse`, `lane`, `footpath`, `hedge` or `ditch`; `width` is in metres and
`points` is the middle of the line.

- **The stream runs the way its points run**, from first to last. Other lines have no direction.
- Hand wobble under half a metre is dropped. Nothing is smoothed.
- Strokes of one kind and width whose ends lie within 12 m (on a 900 m sheet; more on a longer one) are joined into one
  line. Forks, and a stream that changes width, are separate lines.
- A stream can bend back on itself, so there may be more than one x for a z.

## areas
`kind` is `wood`, `meadow` or `grain`. `points` is the edge; the last point joins to the first and is not repeated.
An edge may cross itself if the hand did.

## ink
Every stroke as the hand made it, in the order drawn, to the centimetre. `kind` is one of the kinds above or `pen`.
Pen strokes are scribbles, notes and pictures: draw them, build nothing from them.

**When the page opens a file it reads `places` and `ink`**, and works out `lines` and `areas` again when it saves. So a
change made by hand to `lines` or `areas` is lost unless `ink` is removed; then the page takes them as the strokes.

## Into the game
`node godot/tools/map/to-layout.cjs map.json [layout.json] [out.json] [--replace]` writes `layout-from-map.json` beside the
map and says what it put in, what it could not place and what to look at. `layout.json` itself is never touched. Drawn
lines and areas are added to the old ones; with `--replace` they take the place of the old ones of that kind.

| drawn | becomes |
|---|---|
| `packhorse` `lane` `footpath` `hedge` `ditch` | `pack` `lane` `path` `hedge` `ditch` in `lines` |
| `wood` `meadow` `grain` | `oakwood` `meadow` `barley` in `areas` |
| `stream` | not placed: the river is worked out from the numbers in `stream` |
| `pen` | not placed: it is for `map-ink.png` |
