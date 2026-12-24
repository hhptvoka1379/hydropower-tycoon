# The work itself: strokes, lads, skills
Worker **work** on the other Mac, branch `claude/cast-work`, new, from `claude/practical-pascal-udkcgt`. Yours for this: the tool part of `main.gd` (`use`, `_tool`, `_prod`, `_heave`), `hands.gd`, `drift.gd` where a log is dragged, `hob.gd`, `hints.gd`, a new `logic/skill.gd`. `crew.gd` is shared with the jams worker on the
other Mac: keep your lads in a new `scripts/lend.gd` and touch `crew.gd` in as few lines as you can.

**What the person said:** "I still fear that the game is still just spam clicking (give it a cooldown) maybe one more forceful stab/poke or pull with the tools every 2s. also for the carrying, the lads should come help me along with pulling the logs to the shore where the gnome comes to nudge me"

## 1. One stroke, every two seconds, that means something
- Lever, rod, bare hands on a stuck log, billhook and rope: a click starts one stroke of about 2 s. Clicks during it do nothing at all, not even later. The spade already has its own pace: the same rule.
- You see it: the tool is drawn back, set, and thrown in with your weight; your view leans with it; at the moment it bites the log jumps, bark and drops fly, the sound comes **then**, not at the click. Then it comes back ready. That is the only sign of the wait: no bar, no ring.
- **Fewer and stronger.** A stroke does what about three clicks did, so that a jam takes as long as it does now or a little less, and no log wants more than four strokes with the right tool. Work out what a jam takes before and after, in minutes and in clicks, and write both down.
- Where you strike counts: near the end of a log it turns, near what holds it nothing gives. If `jam.gd` knows it already, show it in how the log answers; do not make new rules for it.
- What Hob says of clicking has to fit ("*click* the twigs till they're gone" does not).

## 2. The lads lend a hand
- When you take hold of a loose log that is heavy or in the water, and a lad is within earshot and not gone home, he comes, wades in, takes the other end and pulls with you to the bank. Two for a great one. It goes clearly faster, and what was too heavy for you alone comes. When you let go, so do they, and they step clear.
- **When Hob comes about a loose log, he sends for them:** he whistles, and they are already on their way when he runs off. The first time he says so.
- This help costs nothing: it is neighbourly. Their pay still buys what it does now, that they cut and fetch by themselves. Somebody who has been rude to them all along waits longer for them.
- They never stand where a log or the rush would hit them, never block you, and never pull in the wrong direction. In hay time they are mowing and do not come.
- They hold it with their hands and lean into it, as people do on the rope and rod.

## 3. A neighbour's side job teaches you something
Decided long ago and never built (`decisions.md`, Player and People): a side job gives a skill, and the skill a bonus, never a key. The favours are there already (`ASKS` in `logic/words.gd`, `talk.promised`). Add what each is worth, when it is done:
| Whose job | Teaches | What you notice |
|---|---|---|
| Joan, the wheel turns | the lever: where to set it | a stroke of the lever is stronger by half |
| Bram, his way cut | ropes | a bunch of four, and Juno draws quicker |
| Thomas, his channels dug | leading water off | the pool bleeds down with fewer strokes of the rod |
| Perry, his bog drained | reading a jam | the log that holds the others creaks and drips when you look at it |
Whoever it is shows you, in a line or two of their own when you next meet, and says plainly what is better now; Hob grumbles that he taught them. The map's line for the job says what you will learn. It is kept over the hill.

## What must hold
Every check, with the numbers of clicks and minutes in `haul`, `follow` and `hob` changed only where the new pace explains it, and `follow` still done by a player who does only what Hob says. New: `tests/work.gd` (clicking ten times a second does no more than clicking every two seconds; a lad comes, helps, leaves; each skill).
Push after each of the three parts and say so. Few pictures. Report: `handoff/reports/cast-work.md`.
