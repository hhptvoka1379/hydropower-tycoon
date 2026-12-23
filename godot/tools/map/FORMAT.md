# The drawn map

`index.html` opens with a double-click and saves two files:

- `map.json`: everything on the sheet. It is also the file the page opens again.
- `map-ink.png`: the ink alone, black on clear, 1440 px on the long side. It covers the sheet edge to edge, so it
  lies over `size` exactly.

## Measures

Metres. **x runs east, z runs south, and the first jam is `0, 0`.** North is the top of the sheet. The game has its
first jam at `layout.json` `jam`, now `[0, -2]`, so add that to every point: `game = [x + jam[0], z + jam[1]]`.
If the first jam has not been set down yet, everything is measured from the middle of the sheet.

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

| id | what it is | in `layout.json` now |
|---|---|---|
| `jam1` | the first jam, the origin | `jam` |
| `jam2` `jam3` `jam4` | the others; `jam4` is the great jam | |
| `mill` `cottage` `church` `stall` | buildings; `stall` is the stall or shop | the same names |
| `crossing` | where the properties meet: the opening gathering | |
| `ford` `bridge` | ways over the stream | |
| `lookout` | the high place | |
| `pools` | the fish pools | |
| `horse` | where Bram's horse stands | `horse` |
| `tomas` | Thomas's meadow, the parched one below the jam | `tomas` |
| `bog` | the drowned meadow above the jam | |
| `barn` `sheepfold` `tree` | the barn, the sheepfold, the lone tree | |

There may be several of `ford`, `bridge`, `barn`, `sheepfold` and `tree`: the second is `bridge2`, then `bridge3`. Any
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
