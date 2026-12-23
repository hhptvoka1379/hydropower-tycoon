# manor: the opening gathering, the people, the closing gathering
**You own** new `scripts/manor.gd`, new `logic/talk.gd`, new `tests/manor.gd`, `tests/look_manor.gd`.
Read `decisions/opening-dialogue.md` and topic 2 of the history. Trial tone: its last section, dry humour with one quiet
line breaking through (Joan still wakes to listen for the wheel). Trial names: Thomas (dry meadow, the existing `tomas`),
Perry (bogged meadow), Joan (miller), Edgar (the steward). Bram and Pike stay. All of it is a trial: keep every line
in `talk.gd` as plain data so it can be rewritten without touching code.

1. **The opening,** where the paths cross (`layout.crossing`), at early morning in a dry spring. You begin at its edge
   (tell the lead the spot and the way to face). They talk among themselves; it goes on by itself and can be walked
   away from. By custom they all owe this work and none has done it. Then they look at you. Edgar offers: the
   cottage to live in while you work, yours for life if they can say at the next gathering that the water runs. You say yes
   by clicking him, or by calling "To work!" from the wheel. No menu. Then `tell("work")` and they walk to their own places.
   About 3 minutes, never locked: a person who walks straight to the jam can still play, and Edgar finds them there.
2. **They notice.** Each of them reacts to what has really happened (`m.tale`): a flood, the water running, the wheel,
   timber left lying, days gone by, a jam done well. Two or three lines each for each case, never the same twice running.
   Some of it said as you pass, most of it when you click. Thomas now says fixed lines from `main.gd`; take these over.
3. **They have their own problem before you know of the help:** at the second jam Bram says why Juno cannot come; at the
   third Thomas looks at the bog and mentions the channels his father dug. Tell nobody what to do; let them grumble.
4. **Word from over the hill:** after the third jam runs, Edgar comes with news of the great jam; `tell("given", {what =
   "news"})`. The paper agent inks it on the map.
5. **The closing gathering,** same place, after the great jam (`finished {jam = 4}`): the neighbours say, one by one,
   what you did, well or badly, from the real events. The cottage is yours or it is yours with a grumble. Then it is
   evening and quiet, and you can go on walking.
Joan stands at the mill (`layout.mill`), Perry by his bog above the first jam. Test the talk rules by themselves: after a flood
other things are said than without, nothing repeats at once, every case has a line, and the opening reaches "work".
