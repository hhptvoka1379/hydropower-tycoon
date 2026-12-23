# guide: so that you know what to do, where, and how
**You own** `scripts/main.gd`, `scripts/paper.gd`, `scripts/paper.gdshader`, `tests/tour.gd`, new `logic/jobs.gd`, `scripts/guide.gd`, `scripts/hob.gd`, `scripts/line.gd`, `scripts/villagers.gd`, their tests, and the
sheet's text in `tools/make_art.cjs`. (The figures agent owns `folk.gd`, timber2 owns `drift.gd` and `logic/haul.gd`, the season agent `weather.gd` and the colours in `land.gd`.)

The person played 16 minutes on a Mac and wrote:
- "it's not explained to the player how the binding works. I haven't figured it out myself, there's no onscreen prompt (maybe a little gnome appears and tells me which key to press before running away"
- "there's missing npcs", "quests aren't explained", "also no waypoints", "give me \commands so I can do things"
- "teleport? spent MINUTES walking and rn the quality is nowhere near good enough to enjoy walking that long for"

Their pictures (`shots/yours-01.jpg` to `11`, log in `shots/log.txt`): they met everyone, freed logs, laid them side by side in the shallows and stood over them with the **rope**
in hand; no bunch was ever made, the stream ran after 9.5 minutes and it was never finished. This is new and stands above the older "no on-screen prompts": they want to be told.
Still no HUD, bars, icons or panels. Work in this order and push after each.

## 1. Commands and teleport, first, today
`\` (also `/`) opens a line you type on, in the game's own lettering, low in front of you; Enter does it, Escape leaves. Read the typed character, not the key's place: keyboards
differ. While it is open no other key acts and you do not walk. Up brings back the last one. A wrong word is answered with the nearest right one.
`\help` lists them all. `\go <place or person>` (jam 1 to 4, mill, cottage, village, church, crossing, stall, gate, lookout, joan, thomas, bram ...; part of a name is enough) puts you beside it, on dry
ground, facing it, with the world round you ready. `\jobs`, `\next` (goes to the next job), `\how <binding, horse, talk, ...>`, `\hob`, `\time 14`, `\day 4`, `\pence 20`, `\fast` (run much faster, again to stop), `\clear` (this jam is
done, as if you had worked it, with everything that follows from it), `\where`. All of them on the printed sheet in one line.

## 2. Binding that explains itself
They expected the rope to bind, and that is right. Rope in hand, click a loose log with two or more beside it: they are bound. Click the bunch with the rope: tied to Juno, as now. The twine goes on working.
When it cannot bind, say why at once, in words that help: too few, too far apart, still in the water, too heavy for you. Be generous: shallows where a log lies aground count as bank, and `Haul.beside`
may be looser (ask timber2 for that change). A log you carry is laid neatly alongside one already lying there when you let go near it.

## 3. The little man
Hob, knee high, in a red cap, who is never explained. He pops up close by out of the grass or from behind a log, tells you one thing with the key in it ("Three logs side by side. O till you've the rope. Click one. That's a bunch."), and runs away, towards where you ought
to go if there is somewhere. Quick, rude, funny, gone in five seconds. His words are large and stay readable, and the key always stands out. He comes when you need him: the moment you could do something new for the first time (a loose log, three on the bank, a bunch and no horse, somebody
before you and no key pressed, the map never opened, evening and no bed) and when you have got nowhere for about a minute and a half. Each thing once, once more if you still have not done it; never while someone talks, never twice in a minute. `\hob` calls him. He is as well made as you can: he is the first thing they asked for by name.

## 4. Jobs and waypoints
`logic/jobs.gd` works out from `m.tale` what there is to do now: the gathering, each jam (let the water go, then get the loose timber out), Bram's way, Thomas's channels, the roof, wages waiting, a promise made to someone, news from over the hill, the gate. Each has a few plain words
for what, one line for how, and a place. Edgar says the first one straight out when you take the work; whoever gives a job says plainly what they want, once, after their joke (send the lines to the lead, `words.gd` is his).
- **On the map** each job is inked as a number at its place, with its words written at the side in the same hand, struck through when done. **Press the number while you hold the map and you are there;** the day moves on by what the walk would have taken, at most an hour. You need not have been there before.
- **In the world** the job you chose (else the next) has a tall pole with a red rag, seen over reeds and trees from far off, more so the further you are.
- Walking: 2.5 to 3.2 m/s, running 4.4 to 7. See that the tour, body and worker checks still hold.

## 5. People
The village has one woman in it, for a church and nine houses. Six to eight more who belong there and do something you can see: a smith, a woman at the well, two old men on a bench, children chasing (plainly dressed), someone with a cow, a carter on the lane. A few dry words each when clicked, and they keep the hours of the day.
Use the old `person()` now, each through `be(name)` once figures has it, so that new bodies slip in. Cheap when far off.

## Test
`tests/guide.gd`: every command; every place reached stands on dry ground and is not inside anything; the rope binds three logs lying as roughly as in their picture; every job can be read, reached and is struck out when done; Hob comes once for each thing and goes. And play it: a scripted player who reads only Hob and the map gets through the first jam with a bunch bound and hauled by Juno.
