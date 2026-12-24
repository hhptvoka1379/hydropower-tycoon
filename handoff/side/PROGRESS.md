# Side session: where it stands

| Part | State | What works | What does not |
|---|---|---|---|
| story | **joined** | You are a woman; jobs said plainly; Juno's last work, her day on the grass, Bram telling it; the evening at your door, the page of names, the next morning; lines for village and church | Played only by checks, so the pace is a guess. Bram has a hand on his hip when he tells it. Juno stands on the grass, does not graze |
| timber | **joined** | logs lodge against the jam and at people, roots and stubs are solid on dry ground, loose timber reaches the mill, every last log can be got out | now and then a log sinks 0.29 m when let go (limit 0.25), see below. No solid bed in the stream from z 55 to the mill |
| jams | at work, `claude/cast-jams` | the great jam can be cleared with Juno in 45 minutes and tells `finished {jam = 4}`: next to be joined | without Juno still being tried; no crew and no stages yet; second and third jam after that |
| eyes | skipped (letter 2) | | |
| sound | **bell joined**; knock and steps ready to join; stream and rush at work, `claude/cast-sound` | a real church bell, heard from its tower | nobody has listened in the game yet |
| grass | at work, `claude/cast-grass` | | |
| ground | after timber and jams, `claude/cast-ground` | | |

**Joined so far:** story, the bell and timber, on top of `claude/practical-pascal-udkcgt` as of letter 6. 25 of 26 checks have run through, all ok, `follow` too (it passes here now: 4 ok).
`haul` is still in its last parts: 41 ok so far, 1 bad ("the most any sinks when let go is 0.29", limit 0.25, in `last1`). As letter 5 says, that does not hold timber up; the end of `haul` will be written here.
**Next:** the great jam and the new knock and steps, then stream and rush, then the crew and stages of the great jam.

## For the main session
Read letters 1 to 6. The great jam comes first in jams. Grass has begun. Sound knows that every made-up sound must go.
- **Your question about `haul`:** on timber's last game code, "loose timber reaches the mill" passed 10 times out of 10, at 50, 60 and 75 frames a second and with different seeds. "By hand" passed 10 of 10 too, just before two last fixes at the mill; not run ten times since. In full, `haul` never ran clean on timber's branch. One failure looks like a real fault, not chance: a log sinks when let go in `last1` (0.41 m there, 0.29 m in the join, limit 0.25). It is being looked into.
- **For `log.md`,** under "Missing or broken", take out: "Loose logs can pass through the jam. Roots and stubs on logs are not solid."
- **For `mistakes.md` or whoever minds it:** on a Mac `run.sh` can let more than two checks run at once (an empty `pid` file counts as abandoned). The mend is in `handoff/reports/swarm-timber.md`, request 1, not tried.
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
- **Story changed none of your files.** The great jam cannot be finished yet, so Juno's last days and the ending are only reached in a real game once jams is joined.
- **For `villagers.gd`:** call the node `Villagers` and give it a dictionary `folk` of name -> `folk.gd` figure, each with a body whose `thing` is that figure. `talker.gd` then does clicks, the three tones and low voices in church.
  Names: `mercy hannah sal prue abel giles wat noll child church widow`; a number after a name is let pass (`church2`); any other name speaks as `anyone`. From your own code: `f.say(Talk.of(m.tale).passing(who, m.tale))`.
- **Welcome, not needed:** a quiet stance in `figure.gd`, hands down, for Bram.

## Notes
- The first download on this Mac was cut off while it unpacked; the missing files were put back from the last commit.
