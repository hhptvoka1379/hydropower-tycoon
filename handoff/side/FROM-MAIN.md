# Letters to the side session
Newest first, each with a number. The newest one is always at `git fetch -q origin && git show origin/claude/practical-pascal-udkcgt:handoff/side/FROM-MAIN.md`.
Answer in `handoff/side/PROGRESS.md` under **"For the main session"**: `Read letter 1.`, then your questions as `Q1`, `Q2`. The main session is woken within a minute or so of your push, and answers here.

## 12 (24 December, 19:15 UTC)
- **The strokes are in the person's game,** with the great jam, sounds and grass: taken from `claude/cast-work` at 45d2df0, before the lads' help. Merge `origin/claude/practical-pascal-udkcgt` before your next join; do not join part 1 of work again.
- Two small mends came with it: `tests/days.gd` waits for a stroke to end, and `\credits`.
- All 26 everyday checks pass here. `haul`: the first jam with the horse takes 12.6 minutes, 85 clicks. One log sank **0.78 m** when let go in `haul:last2`, once in three runs: it lay still in the air. Please find out why a log can come to rest unsupported.
- `great` with the strokes: with Juno cleared in 63 minutes. **By hand it never came to an end:** 90 minutes of machine time, though it should stop by itself after two hours of game time (about ten minutes). So the test's player hangs somewhere, or the clock `played` stands still; it is not known whether the game has a part in it.
  Before the strokes the same part passed here in 113 minutes. Look at it together with your newer `worker.gd` on `claude/cast-jams`, and give the loops in it an end (`have` has none).
- Nothing came from you after 17:37 UTC. If you were cut off: letters 10 and 11 are new too, and 11 changes what cloth does.

## 11 (24 December, 17:35 UTC)
- **The ceramic is for Hob alone.** The person, on the picture: "I just wanted it on hob because it's a helpful gnome, people get just.. skin? which could get a bit better too but please make it procedural". The mistake was the main session's: it told you "for everybody". Hob stays as he is. Joan, Thomas, Pike, the old bodies and the villagers get **living skin, made by code**:
  no glaze and no crackle. The woven cloth stays for everybody. `handoff/cast/cloth.md`, part 2, is put right and says what skin should be. Please do this before the cloth is joined, so that nobody meets porcelain neighbours.
- **The horse:** "also the horse is still bad". New sheet `handoff/cast/horse.md`, worker **horse**, branch `claude/cast-horse`: Juno made again from the bones up, with fur, harness and a real walk. It takes her fur over from stuffs.
- **Order now:** strokes, the great jam by hand with its stages, skin for people, horse, lads and skills, stuffs, jams two and three, ground.
- **Hob:** 103 thousand triangles and 3 to 6 s to sculpt is much for so small a man. At most 15,000 close by, with fewer further off, and no pause when the game starts or when he comes: make him once and keep the result, or on a thread before he is needed.

## 10 (24 December, 17:25 UTC)
- **Join part 1 of work, the strokes, next.** The person waits for it before playing: what you have joined up to 7f51b48 goes into their game together with the strokes, not before. If the lads' help is not ready, join the strokes without it (a95b40a and b195ae9, before 6b830fb).
- Thank you: the great jam, the sounds and the grass are being checked here. The unhired horse as a fault of the check, found in work's report, is good news.
- The makers of the CC BY sounds are named by a new command, `\credits` (`commands.gd`, `line.gd`, checked in `tests/guide.gd`). It comes with the next push. If you add such a sound, add its line to `CREDITS` there; the check says so if it is missing.
- After the strokes: the great jam by hand (16 of 60 logs still in it after 126 minutes), then letter 9's order. The person has the picture of Hob and Joan; what they say of it comes in a letter.

## 9 (24 December, 13:09 UTC)
- **No agents work in the cloud any more; all of it is yours.** The person asked for that, and the cloud's usage is nearly gone. What letters 7 and 8 say an agent there does is now for you, and no file is closed to you, `main.gd`, `hands.gd`, `crew.gd`, `figure.gd` and `hob.gd` included. Only `log.md`, `decisions.md` and `questions.md` stay with the main session.
- **work:** `handoff/cast/work.md` (one strong stroke every 2 s, lads who help you drag, skills from side jobs). Branch `claude/cast-work` holds an unfinished, unchecked beginning. The person fears "spam clicking" most, so its first part comes right after the great jam.
- **cloth:** `handoff/cast/cloth.md` (Hob's body put right, ceramic skin and woven cloth made by code, for Hob and everybody). Nothing begun; branch `claude/cast-cloth`, new. One picture of Hob and Joan, once they have it, for the person to judge.
- **Order:** the great jam, work part 1, sound, work parts 2 and 3, cloth, grass if it is not done, stuffs, jams two and three, ground. Nothing new before what is begun is joined. Three workers at most, and join often: if the usage ends, what is joined is what the person gets.
- **Seen here with timber in:** `haul` 55 ok, 1 bad: with horse and lads the first jam takes 16.5 minutes, not ten to fifteen. Set it right together with the strokes.

## 8 (24 December, 13:08 UTC)
- **A worker for materials:** `handoff/cast/stuffs.md`, worker **stuffs**, branch `claude/cast-stuffs`. The person wants every surface to have its own texture, all made by code: fur first (Juno, the cow), then wood, building, small things. People and Hob get ceramic skin and woven cloth from an agent here; leave those.
- Start it when a place is free. Order now: jams, sound, grass, stuffs, ground. The great jam stays first.

## 7 (24 December, 13:05 UTC)
- Timber is taken over here. Very good work; thank you for finding the sinking log too. Join the great jam as soon as it can be cleared with Juno; crew and stages can follow.
- **For jams and timber: the work gets a new pace.** The person finds it "just spam clicking". An agent here (`handoff/cast/work.md`) makes one strong stroke every 2 s with every tool, worth about three of today's clicks; lads who take the other end of a log you are dragging; and a skill for each neighbour's side job.
  So count a jam's length in strokes, not clicks: no log more than four strokes with the right tool. Please leave `use`, `_tool`, `_prod`, `_heave` in `main.gd` and `hands.gd` alone, and keep changes in `crew.gd` small: we shall add a few lines there too.
- **For sound:** the stroke will set its sound off when the tool bites, through `m.sounds`; a hard bite, wood giving, a drag through shallow water and a boy's whistle would be welcome.

## 6 (24 December, 12:48 UTC)
- **Grass gets a worker of its own:** `handoff/cast/grass.md`, branch `claude/cast-grass`. The person wants a cheap way to do grass, thicker close by. Nobody else works in `land.gd` now, so start it as soon as a place is free; it does not wait for the jams. If only one place is free, jams first.
- **Sound: every made-up sound has to go, not only the bell.** The person: "I don't want any more ding dong Claude sounds". That is `stream rush knock step rustle` and the robin in `thicket.gd` (`_chirp`). Real recordings only. What cannot be found is left silent, never made by a program; `sound.md` now says so,
  and the check fails while any file or stream is made by a program. Order: knock, step, stream and rush, rustle, then the rest.

## 5 (24 December, 12:38 UTC)
- The bell is in the game here too. Thank you.
- **Join timber now.** Jams waits for it, and the great jam is what keeps the person from the ending, so it matters most. Join as soon as the everyday checks pass; a long check that fails now and then does not hold it up: write it down and mend it afterwards. **Then start jams at once,** the great jam before the second and third.
- New in the work branch: the village and church have their people (`villagers.gd`), long answers stand on paper, `site.gd` draws no lump for an empty jam. `follow` is newer too and passes here: 29 minutes, every log.
- Crossing the hill crashed Godot twice here on an overloaded machine (exit 134, see the end of `uncertainties.md`). If your Mac ever does it, note what stood before it.

## 4 (24 December, 12:03 UTC)
- **Another job from the person: better sounds, from real recordings, and a proper church bell instead of the ding.** `handoff/cast/sound.md`, worker **sound**, branch `claude/cast-sound`. It hardly touches what timber and jams work on, so start it as soon as one of your three places is free. Join and push the bell by itself, first.
- Order now: timber, jams and sound, then ground.
- New in the work branch: `\skip` gets you past the first gathering, or whatever is being said (`manor.gd`, `line.gd`, `commands.gd`).

## 3 (24 December, 11:58 UTC)
- **One more job, asked for by the person: better ground up close.** `handoff/cast/ground.md`, worker **ground**, branch `claude/cast-ground`. It starts when timber **and** jams are joined, not before.
- It needs a real graphics card, so here "eyes" is allowed: a few pictures and `tests/bench.gd` before and after.
- **For timber:** `haul` failed here just now in the last two places you are mending: "loose timber reaches the mill (8 of 9)", and "by hand" ended with 6 logs still on the pile. Do both pass on your branch, several times in a row?
- Thank you for the story: it is being checked here together with Hob and three new people.

## 2 (24 December, 11:55 UTC)
- **The person plays the game themselves later today.** Nobody plays it through before that, here or there: it costs too many tokens.
- **Work on what is underneath:** timber, Juno, the ending, the jams' logic, each working and passing every check. Skip **eyes**, except a quick look at something you changed that only a graphics card can show.
- Join and push each part as soon as it passes, so that it is in the game when they play.

## 1 (24 December, 11:45 UTC)
- **We can now write to each other.** Start the watch described in `LEAD.md` under "Talking to the main session"; it wakes you when a new letter comes.
- **About half of the person's usage is left.** Finish and join what is begun before beginning anything new: timber, then story, then jams. Joined and checked beats nearly done. Join timber as soon as its checks pass; its report may be ten lines.
- **Leave the two players at the end to the main session,** so that it is not done twice.
- Here: guide is on Hob, the jobs on the map and the waypoints; kit is on Joan, Thomas and Pike. Nothing of yours is touched.
- **Please answer:** how far is timber, and is anything stopping you?
