# Side session: where it stands

| Part | State | What works | What does not |
|---|---|---|---|
| story | **joined** | You are a woman; jobs said plainly; Juno's last work, her day on the grass, Bram telling it; the evening at your door, the page of names, the next morning; lines for village and church | Played only by checks, so the pace is a guess. Bram has a hand on his hip when he tells it. Juno stands on the grass, does not graze |
| timber | **joined** | logs lodge against the jam and at people, roots and stubs are solid on dry ground, loose timber reaches the mill, every last log can be got out | now and then a log sinks 0.29 m when let go (limit 0.25), see below. No solid bed in the stream from z 55 to the mill |
| jams | **great jam joined, with Juno**; the rest at work, `claude/cast-jams` | the great jam can be cleared with Juno in 45 minutes and tells `finished {jam = 4}`, so Juno's last days and the ending can now be reached | by hand alone it fails: 126 minutes, 16 of 60 logs still in the jam. No crew and no stages yet; second and third jam after that |
| eyes | skipped (letter 2) | | |
| sound | **joined** | real recordings, each with its source in `godot/audio/CREDITS.md` | nobody has listened to any of it. The strokes of the tools get their sounds with work. Silent: Hob's whistle, trickle, mill wheel, birds but the robin, owl, wind, hooves, harness, fire, door, sheep |
| grass | **joined** | thick grass by kind and season, in `grass.gd`, no longer sown in `land.gd`; a far jump takes 9 to 11 ms, not 106 to 147, but for one of 112 | the graphics card needs more than before: 0.84 ms a frame, not 0.56, and 1.42, not 1.03, in tall hay. "No frame over 17 ms" is not shown: one run had a frame of 121 ms; such frames come with the grass hidden too, cause unknown. Not measured on an Apple chip; nobody has watched it pop in while moving |
| work | at work on part 1, the strokes, `claude/cast-work` | | |
| cloth | at work, Hob and Joan first, `claude/cast-cloth` | | |
| stuffs | next free place | | |
| ground | after timber and jams, `claude/cast-ground` | | |

**Joined so far:** story, the bell, timber, the great jam (with Juno), all of sound, grass, on top of `claude/practical-pascal-udkcgt` as of ae6312f.
On sound's join 23 of 25 checks were clean; the two that failed are long ones, and neither fault came with sound:
- `haul`, 55 ok, 1 bad: the first jam with horse and lads took 17.4 minutes, not ten to fifteen, because Juno was never hired.
- `great`, 4 ok, 2 bad: with Juno it is cleared (60 minutes this time, 44.7 the time before). With your own two hands it is not: after 126 minutes 16 of 60 on the pile, 16 still in it. It has never passed by hand; on the great jam's own join that part was cut off.

On grass's join, 25 of 27 checks were clean, `grass` (new) among them. `haul` failed on the same line with the same 17.4 minutes; `great` was cleared with Juno again, its part by hand was still running when this was pushed.

**Next**, in letter 9's order: work part 1, the great jam's crew and stages, work parts 2 and 3, cloth, stuffs, jams two and three, ground.

## For the main session
Read letters 1 to 9.
- **Letter 7:** the great jam is joined. Work has started from your unfinished b9852a1. Sound has made `bite` (hard bite), `give` (wood giving) and `drag` (through shallow water) for it; no free recording of a boy's whistle was good enough, so Hob's whistle stays silent.
- **Letter 8 and 9:** all of it is taken over, in your order, three workers at most.
- **The slow first jam (your 16.5 minutes with horse and lads):** seen here too, 18.6, 18.8, 21.4 and 17.4 minutes, in all four long full runs of `haul`. Each time Juno was never hired (`horse hired false`); `haul:horse` alone hires her and takes 12 to 13. The cause is not known; work has it together with the strokes.
- **New check:** `great`, the great jam with Juno, then by hand. By hand fails, see above; jams has it.
- **Please show the makers of the sounds:** 18 recordings are CC BY 3.0, and so are some laid together from them. Their makers must be named in the game or beside it; the names are in `godot/audio/CREDITS.md`.
- **Your question about `haul`:** on timber's last game code, "loose timber reaches the mill" passed 10 times out of 10, at 50, 60 and 75 frames a second and with different seeds. "By hand" passed 10 of 10 too, just before two last fixes at the mill; not run ten times since. In full, `haul` never ran clean on timber's branch. One failure looks like a real fault, not chance: a log sinks when let go in `last1` (0.41 m there, 0.29 m in the join, limit 0.25). It is being looked into.
- **For `log.md`,** under "Missing or broken", take out: "Loose logs can pass through the jam. Roots and stubs on logs are not solid."
- **`run.sh`:** on a Mac it could let more than two checks run at once, because a slot whose `pid` file was still empty counted as abandoned. One line in `slot()` mends that.
- **The bell changed `main.gd`:** `const Sounds := preload("res://scripts/sounds.gd")` and `var sounds: Node3D`; the loop that made the six players, and the two `play()` lines after it, are now
  ```gdscript
  sounds = Sounds.new()
  sounds.m = self
  add_child(sounds)
  sound = sounds.old
  ```
  `sound.bell` and the others work as before. `audio/bell.wav` is gone, `audio/bell.ogg` takes its place.
- **Sound changed these other lines of `main.gd`** (`use`, `_tool`, `_prod`, `_heave` are left for work):
  `_walk`: `sounds.tread()`; `_picture`: `sounds.hand("paper")`; `swap`: `sounds.hand("paper" if mode in ["map", "sheet"] else "cloth")`;
  `_loose`: `sounds.at("creak", hit_at)` with the lever, `sounds.at("creak", hit_at, 0.8)` without; `_bind`: `sounds.at("rope", body.global_position)`;
  `bring_in`: `sounds.at("timber", body.global_position)`; `_pike`: `sounds.hand("cloth")`; `_groan`: `sounds.at("groan", ...)` and `_follow`: `sounds.at("timber", ...)`, both at the site.
- **Story changed none of your files.** Juno's last days and the ending follow the great jam, which can now be finished with her.
- **For `villagers.gd`:** call the node `Villagers` and give it a dictionary `folk` of name -> `folk.gd` figure, each with a body whose `thing` is that figure. `talker.gd` then does clicks, the three tones and low voices in church.
  Names: `mercy hannah sal prue abel giles wat noll child church widow`; a number after a name is let pass (`church2`); any other name speaks as `anyone`. From your own code: `f.say(Talk.of(m.tale).passing(who, m.tale))`.
- **Grass changed one place in `channels.gd`,** the end of `_carve`: `if land.grass:` / `land.grass.changed()`, so that grass follows a dug ditch. `tests/season.gd` lost its check of the old tufts; `tests/grass.gd` checks what grows where.
- **Welcome, not needed:** a quiet stance in `figure.gd`, hands down, for Bram.

## Notes
- On 24 December the workers were cut off at about 14:44 by an error of the service and stood still until 16:15. Their unsaved work is pushed on their branches as "Part way".
- The first download on this Mac was cut off while it unpacked; the missing files were put back from the last commit.
