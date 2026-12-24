# talk, second round: Juno, the end, the village's lines

**What is there.** All words are in `logic/words.gd`.
- You are a woman in every line that speaks of you. A few people remark on it, Joan does not. The stories are as they were.
- Whoever has a job for you says once, after the joke, what they want and where.
- **Juno** (`logic/juno.gd`, `scripts/juno.gd`). Slower since the third jam, by Bram’s words alone. The great jam is her last work: after
  `finished {jam = 4}` she is not for hire. The day after the last gathering she stands on the grass behind the church with her harness off.
  The next morning she is gone, and her collar hangs on a post there.
  - Kind to Bram: he waits at your gate, tells you, asks you along and walks there. If you are not up and about by half past eleven he goes alone.
  - Otherwise you find him by her grass, and he says less. Afterwards the others have a word for her, once each.
- **The end** (`scripts/ending.gd`). After the last gathering, come home: eighteen seconds of evening at your door, then dark, Edgar’s page of names
  (what stands by each depends on how their story ended), "for whoever cleared it", and the next morning at your bed. A key brings on what is next.
- **Village and church**: ten voices in the village, two in church, each with lines before and after the water and two answers to each tone.

**For `villagers.gd`.** Give it a dictionary `folk` of name -> figure, and call the node `Villagers`. Then `talker.gd` does the rest: click, 1 2 3, and small
lettering in church. The names: `mercy hannah sal prue abel giles wat noll child church widow`. A number after a name is let pass (`church2`); any other name
speaks as `anyone`. A figure must be a `folk.gd` one, with a body whose `thing` is that figure, as in `manor.gd` `_solid`. To make them speak from your own code:

```gdscript
const Talk := preload("res://logic/talk.gd")
f.say(Talk.of(m.tale).passing(who, m.tale))              # a passing word: String
var r: Dictionary = Talk.of(m.tale).speak(who, how, m.tale)      # how: "kind", "dry", "rude"; r.you, r.them
```

**Decided here, not yet confirmed.**
- Juno waits for the last gathering, not for a number of days: put it off and she rests by Bram until then. Nothing else delays it.
- The end comes on the first evening you are home after the gathering, so going over the hill does not lose it. Going to bed that evening starts it at once.
- The page calls you a neighbour, a stranger, or "one other", by your name with Edgar.
- Clicking any villager takes the click before `villagers.gd` if that comes after `talker` in `PARTS`.

**What was mended in this round.** Going to bed on the last evening skipped the end altogether. Juno wore her collar on the day Bram says she is done with it.
The last line lay across the fold of the page.

**What does not work.** Bram tells you with a hand on his hip: the figures have no quieter way to stand. Juno stands on her grass and does not graze.
A made model `models/juno.glb` would keep its harness on.

**Not checked.** Never played by a person, so the pace of the page and the evening are guesses (`SIT`, `LINE`). The village’s lines were checked by the rules
alone: there is no `villagers.gd` on this branch. The great jam was only told as an event, not cleared.

**Requests.** None needed: no file of the main session was changed. Welcome: a quiet stance in `figure.gd`, hands down, for Bram that morning.

Checks: `bash godot/tests/run.sh ending talk`. To read it: `godot --headless --path godot -s res://tests/ending.gd -- --bare aloud`.
Pictures: `tests/look_ending.gd -- <folder>`; here `cast-talk2-names.jpg`, `cast-talk2-grass.jpg`, `cast-talk2-gate.jpg`.
