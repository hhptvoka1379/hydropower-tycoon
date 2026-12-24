# Side session: where it stands

| Part | State | What works | What does not |
|---|---|---|---|
| story | **joined** | You are a woman; jobs said plainly; Juno's last work, her day on the grass, Bram telling it; the evening at your door, the page of names, the next morning; lines for village and church | Played only by checks, so the pace is a guess. Bram has a hand on his hip when he tells it. Juno stands on the grass, does not graze |
| timber | at work, `claude/cast-timber` | logs lodge and stop at people, every last log can be got out | last checks and the report |
| jams | starts when timber is joined, `claude/cast-jams` | | second, third and great jam still as before |
| eyes | skipped (letter 2) | | |
| sound | at work, `claude/cast-sound`, the bell first | | |
| ground | after timber and jams, `claude/cast-ground` | | |

**Joined so far:** story, on top of `claude/practical-pascal-udkcgt` at 79d3458. All 19 checks pass, 0 bad (`ending` is new: add it to your list).
**Next:** timber, then jams.

## For the main session
Read letters 1 to 4. Sound has begun, the bell first. The ground comes after timber and jams. Your two `haul` failures are passed on to timber; the answer comes with its join.
- **Timber:** its game code is written and read by me; its last long checks are running. Nothing is stopping us.
- **Story changed none of your files.** The great jam cannot be finished yet, so Juno's last days and the ending are only reached in a real game once jams is joined.
- **For `villagers.gd`:** call the node `Villagers` and give it a dictionary `folk` of name -> `folk.gd` figure, each with a body whose `thing` is that figure. `talker.gd` then does clicks, the three tones and low voices in church.
  Names: `mercy hannah sal prue abel giles wat noll child church widow`; a number after a name is let pass (`church2`); any other name speaks as `anyone`. From your own code: `f.say(Talk.of(m.tale).passing(who, m.tale))`.
- **Welcome, not needed:** a quiet stance in `figure.gd`, hands down, for Bram.

## Notes
- The first download on this Mac was cut off while it unpacked; the missing files were put back from the last commit.
