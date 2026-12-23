# talk: talk you can steer
**You own** `logic/talk.gd`, new `logic/name.gd`, new `scripts/talker.gd`, `scripts/manor.gd`, the speech in `crew.gd`, `far.gd`, `cottage.gd`, `channels.gd`, `thicket.gd`,
`tests/manor.gd`, new `tests/talk.gd`, and the sheet's text in `tools/make_art.cjs`. The figures agent changes the lines that make people; leave those.
The person: "include more open ended dialogue options like rdr2". They chose: **three tones on keys**, nothing shown until you say it; **one name** for you
in the whole valley, "like honour in Red Dead 2. Word gets round".
1. Face someone within about 5 m and press 1 kind, 2 dry, 3 rude. `main.gd` calls `tone(how, kind, thing)` on the parts; answer it in `talker.gd`. What
   you say depends on who, what just happened (`m.tale`, `Talk.moods`), your name, and what was said before. Your words appear in the world, low in front of you, in the
   lettering `folk.say` uses, never fixed to the screen; then they answer.
2. **It goes on.** Up to four exchanges. Their answer leaves something open and the next key takes it further. Walk off or say nothing and they notice.
   Business stays on the click, shouts on the wheel. Nothing locks you, no key is ever needed to finish the game.
3. **Threads.** Everyone has one that opens a step at a time over days, by any tone, though each tone finds another side of them: Joan and the wheel at four in
   the morning, and her husband; Thomas and his father's channels; Perry, who jokes because the bog is his fault; Edgar and the master who
   never comes; Bram and Juno, who is getting old; Pike's barrel of hooks and the London he has never seen; Will and Dick; Ann with the straw; the ferryman; the
   foreman. Rude can be funny, and can hurt. A thread can end badly and that is an end too.
4. **They start as well.** Someone calls to you, asks you something, waits a moment for a key, and makes do without.
5. `logic/name.gd`: one number nobody ever sees. Words move it a little, work a lot (floods, timber left lying, a promise kept, helping). People in earshot know at once,
   the rest next morning. It changes greetings, what they call you, prices by a penny or two, whether the lads come when called and stay after sundown, small
   gifts on the shelf, and the last gathering. A bad name costs time and pence and never the ending: prices stay payable from a day's wage (`logic/days.gd`).
6. **The words.** 1670s without costume talk: short, dry, exact, then now and then one quiet line that lands. Nobody explains. No modern idiom, no "ye olde", no
   swearing beyond the period's own. You are a jobbing labourer with a tongue in your head. About 500 lines, plain data that can be rewritten without
   touching code. Kind is not soft, dry is not cold, rude is not stupid. Read them aloud in your head; cut every one that only fills a gap.
7. A line on the printed sheet for the three keys, in its own voice.
Test: every person answers every tone in every case, nothing twice running, no dead ends, a kind and a rude player end with different names, prices and
last gatherings, both can finish. In your report, copy out three whole conversations so the person can hear them.
