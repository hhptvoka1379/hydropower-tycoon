# manor: the two gatherings and the neighbours

Files: `scripts/manor.gd`, `logic/talk.gd` (every word, as plain data), `tests/manor.gd`, `tests/look_manor.gd`.

## What is there
- **First gathering**, where the paths cross. Edgar, Thomas, Perry and Joan talk among themselves for nearly three minutes, then all turn
  to you, and Edgar offers the cottage. Yes is a click on him, or "To work!" from the wheel. Then `tell("work")` and they walk home.
- **Never locked.** Walk off and Edgar finds you, up to twice if you leave again. Get the stream running without a word and he takes that for yes.
- **They notice.** Nine cases (waiting, working, flood, running, done well, the wheel, timber lying, days gone by, and Thomas on
  a flood further up), two or three lines for each person in each. Most on a click, some called out as you pass. Never the same line twice running.
- **Their own troubles.** Bram grumbles about the way to the second jam; Thomas looks at the bog by the third.
- **News.** About 25 seconds after the third jam runs, Edgar walks up with it, then `given {what = "news"}`.
- **Last gathering**, after `finished {jam = 4}`, once you are back in this valley. They say what you did from the real events; two floods or
  three logs lost down the river make it "with a grumble". Then `given {what = "cottage"}`, and it stays evening until you sleep.

## Changed since the pause
- At the first gathering they turned to whoever was speaking instead of to you, and Edgar made his offer looking away. Mended.
- Thomas shouted "my meadow" for a flood at any jam. Now only for the first; the last gathering counts the others apart.
- The part gives way to others: Thomas while `Channels` has him, Bram while `Thicket` has him or he has a load on. With the
  channels part joined, Thomas's bog lines here stay silent, because that part has its own.

- **Hay time, days 6 to 9** (`Days.hay`, only if `logic/days.gd` is there): nothing here moves Thomas. `_troubles()` does not return early as the
  days report asks, since that would silence Bram too; the guard is on Thomas alone, wherever this part would move him.
- **Edgar's wage fits.** Every click on him tells `met {who = "edgar"}`, and so does saying yes. `cottage.gd` only listens for that; it never looks for
  him. He says nothing about the money, only his usual remark.

## Decided, and open to change
- Names, lines and tone are all a trial: dry, with Joan's line about the wheel as the quiet one.
- Edgar stands by the crossing during the work, Joan at the mill, Perry by the bog above the first jam.
- `met` and `helped` say `thomas`; `main.gd` and `channels.gd` say `tomas` in `met`. Nothing listens for either yet.

## Checks
All on this Mac, none failed: manor 49, tour 34; and before the hay time change body 13, jam 12, valley 51.
With the days part's files (df4c5a3) laid in for one run: manor 49, days 50. Nine pictures taken in a window with the true mist and light;
that short run drew 134 frames a second at 4632 x 2774.

## Does not work, or not checked
- If the last gathering falls in hay time, Thomas stays mowing and says his piece from the meadow, about 40 m off. Not looked at.
- Not tried together with the path, channels and far parts: I only read their code on their branches.
- The return over the hill to the last gathering was not walked. The test tells the event in this valley.
- Nobody has played it at true speed. Whether three minutes of talk is too long is for the person to say.
- Bram and Pike do not walk to the last gathering; they are put there, even if you are looking.
- Joan is a man in a red coat until there are new bodies.

## Requests
1. `main.gd`, `_ready`: begin at the gathering's edge, facing west over the stream. Replace the lines that set `st`, `pos` and `yaw`:
   ```gdscript
   var st: Vector2 = land.spot("start") if tale.has("work") or tale.beyond else land.spot("crossing") + Vector2(4.6, 0.6)
   pos = Vector3(st.x, land.height(st.x, st.y), st.y)
   yaw = 0.36 if tale.has("work") or tale.beyond else PI * 0.5
   ```
   Without this you begin by the first jam, 18 m off, and see them from there. `tests/tour.gd` may count on the old place.
2. `main.gd`: the manor now says Thomas's lines. These can go: the `"tomas"` case in `use()`, and `place.tomas.say(...)` in `_timber`,
   `_follow`, `_water` (twice) and `shout`. Harmless if left: his new line is said over the old one in the same frame.
3. **Bodies:** Joan, the miller: a woman of about fifty, linen cap, apron, flour to the elbow. Edgar, the steward: spare, black coat, a book
   under his arm. Perry: stout, muddy to the knee. Thomas: lean and weathered, straw hat.

Pictures: `swarm-manor-noticed.jpg`, `swarm-manor-close.jpg`, `swarm-manor-evening.jpg` (the words in the last are left over from my script's jump).
