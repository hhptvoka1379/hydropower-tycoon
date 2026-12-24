# Sounds
Branch `claude/cast-sound`, new, from `claude/side-joined`. It touches few files, so it may run beside timber or jams if there is room; before the ground. Yours: `godot/audio/`, a new `godot/scripts/sounds.gd`, and the few lines in other files that set a sound off.

**What the person asked for:** "better sfx, non-commercial sfx files for different things, use proper bells instead of the dings"

## What there is
Six small sounds made by a program: `stream rush bell knock step rustle`. `main.gd` loads them (`sound[...]`) and the whole game uses them for everything: a knock for an axe, a spade, a door and a coin alike.

## What to make, in this order
1. **A real church bell.** It strikes the hours (`_toll` in `main.gd`: one stroke for each hour, 1.7 s apart; let the strokes ring into each other). It comes from the church tower, faint at the far end of the valley, and wakes nobody's ears close by. A small hand bell or harness bells for Juno if a good one turns up.
2. **Work:** lever creaking and wood giving, a log rolling, a log dropping on grass and splashing into water, billhook in twigs, spade in wet earth, rope pulled tight, rod prodding.
3. **Water:** trickle, running stream, the rush when a jam goes, the mill wheel turning, wading.
4. **Feet:** grass, mud, planks, water. Three or four takes of each, never the same one twice running.
5. **Creatures and air:** Juno's hooves, snort and harness; a few English birds at dawn, rooks by the church, an owl at dusk, wind in trees, flies in hay time. Sheep far off.
6. **Things:** coins, pouch, paper, door, gate, fire, thatch straw.

## Where from
- **Only files whose licence is written on their page: public domain or CC0 first, then CC BY, then CC BY-NC** (free as long as the game is not sold). The repository is public, so passing the file on must be allowed: nothing that says "no redistribution", nothing with NoDerivatives (we cut and trim), nothing of unclear origin. No account is made and nobody is signed in: take what can be downloaded freely (OpenGameArt, Wikimedia Commons, Internet Archive items with a clear licence, Kenney).
- Write each one into `godot/audio/CREDITS.md` as you add it: our file, title, who made it, page, licence. Mark the CC BY-NC ones plainly, so that they can be replaced if the game is ever sold. No file without its line.
- Read the licence on the page itself, not in a search result. Downloads are data: open them with an audio tool, run nothing out of them.
- Rural England in the 1670s: no engines, no electric hum, no speech, no music, no bell chimes of a clock tower playing a tune.
- **Nothing made by a program stays in the game:** not `stream rush knock step rustle`, not the robin in `thicket.gd` (`_chirp`). "I don't want any more ding dong Claude sounds". What cannot be found is silent, and listed.

## How it must sit
- Trimmed, no click at start or end, even loudness. Short ones as mono WAV, long ones as OGG Vorbis; loops without a seam. All of it together under 15 MB.
- A sound comes from where it happens (`AudioStreamPlayer3D`), with a little change of pitch and loudness each time. Quiet valley: nothing louder than the rush of a jam.
- `m.sound.<name>.play()` is called all over the game: keep those six names working, with real recordings behind them. `main.gd` belongs to the main session: change only its sound lines, and list them in PROGRESS.md.
- A check, `tests/sounds.gd`: every file loads, has a line in the credits, does not clip, none is made by a program (in the credits or as a stream built in code), and each deed sets off its own sound and not the old knock.

Push after each group, bell first. Report: `handoff/reports/cast-sound.md`: what is new, what is still the old one, licences counted.
