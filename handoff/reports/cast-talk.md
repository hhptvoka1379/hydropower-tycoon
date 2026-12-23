# talk: talk you can steer

**What is there.** Face someone within 5 m and press 1 kind, 2 dry, 3 rude. Your words hang low before you and stay where you said them;
they answer, and the next key goes on from there: about the work, then their own story, then good day.
- `logic/words.gd`: every new line, plain data, with how to change it at the top.
- `logic/talk.gd`: which is said when. `logic/name.gd`: your name. `scripts/talker.gd`: the keys, who hears, who calls to you.
- Eleven people have a story of three steps, one a day (over the hill, a quarter of a day apart). The last has a good end and a bad one, by
  how you spoke in the first two. The hayward only passes the time.
- Five ask a favour. A kind answer is your word, and it is kept or broken by what you then do.
- Your name: words move it by at most 1.2 a day and 4 in all, work by up to 8. Good: a penny or two off, something on the shelf every other
  day. Bad: a penny more for lads and satchel, the lads dawdle at the first "Come here!" and leave at sundown.
  "Stand clear!" is never kept waiting. Bram's eightpence never rises: it is already a whole day's wage.
- The last gathering has a word from everyone whose story you finished, and one about your name.

**Decided here, not yet confirmed.** Perry felled the willow that started the bog. Edgar writes his master's letters himself. Will is to leave
for a wheelwright, and Dick knows. Ann was born in your cottage. A rude answer they laugh at does not harm your name. A bad name at the last
gathering gives the cottage with a grumble even if the water work was clean.

**Not checked.** Never played by a person, so the pace of reading, and how often people call to you, are guesses (`PATIENCE`, `REST`, `_reading` in
`talker.gd`). The two whole lives, kind and rude, were run by the rules alone, not walked through in the scene. No Mac, no voices.

**Requests.** None needed. `_pike` and `SATCHEL_COST` in `main.gd`: the talker now sells the satchel, so `_pike` is never reached while that part is loaded.

Checks: `bash godot/tests/run.sh talk manor`. Three conversations: `godot --headless --path godot -s res://tests/talk.gd -- --bare aloud`.
Pictures: `tests/look_talk.gd`.
