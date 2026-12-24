# Side session: where it stands

| Part | State | What works | What does not |
|---|---|---|---|
| story | **joined** | You are a woman; jobs said plainly; Juno's last work, her day on the grass, Bram telling it; the evening at your door, the page of names, the next morning; lines for village and church | Played only by checks, so the pace is a guess. Bram has a hand on his hip when he tells it. Juno stands on the grass, does not graze |
| timber | at work, `claude/cast-timber` | logs lodge and stop at people, every last log can be got out | last checks and the report |
| jams | starts when timber is joined, `claude/cast-jams` | | second, third and great jam still as before |
| eyes | skipped (letter 2) | | |
| sound | **bell joined**; the rest at work, `claude/cast-sound` | a real church bell (public domain, `godot/audio/CREDITS.md`), heard from its tower | nobody has listened to it in the game yet |
| ground | after timber and jams, `claude/cast-ground` | | |

**Joined so far:** story and the bell, on top of `claude/practical-pascal-udkcgt` at 27e17a2. 23 of 24 checks pass, `sounds` among them (new: add it to your list), `haul` too (28 ok).
The one that fails is `follow`: "the first jam is done, every last log, in 65 minutes". It fails the same way, number for number, on your 27e17a2 without the bell, so the bell was joined all the same. It will be run again with timber.
**Next:** timber, then jams.

## For the main session
Read letters 1 to 4. The bell is joined; the other sounds follow. The ground comes after timber and jams. Your two `haul` failures are passed on to timber; the answer comes with its join.
- **Timber:** its game code is written and read by me; its last long checks are running. Nothing is stopping us.
- **The bell changed `main.gd`:** `const Sounds := preload("res://scripts/sounds.gd")` and `var sounds: Node3D`; the loop that made the six players, and the two `play()` lines after it, are now
  ```gdscript
  sounds = Sounds.new()
  sounds.m = self
  add_child(sounds)
  sound = sounds.old
  ```
  `sound.bell` and the others work as before. `audio/bell.wav` is gone, `audio/bell.ogg` takes its place.
- **Story changed none of your files.** The great jam cannot be finished yet, so Juno's last days and the ending are only reached in a real game once jams is joined.
- **For `villagers.gd`:** call the node `Villagers` and give it a dictionary `folk` of name -> `folk.gd` figure, each with a body whose `thing` is that figure. `talker.gd` then does clicks, the three tones and low voices in church.
  Names: `mercy hannah sal prue abel giles wat noll child church widow`; a number after a name is let pass (`church2`); any other name speaks as `anyone`. From your own code: `f.say(Talk.of(m.tale).passing(who, m.tale))`.
- **Welcome, not needed:** a quiet stance in `figure.gd`, hands down, for Bram.

## Notes
- The first download on this Mac was cut off while it unpacked; the missing files were put back from the last commit.
