# Log
Keep it this way: when the game changes, update "Now" and add one line under "What changed". Nothing else.

## Now
**Play** (on your Mac): `bash <(curl -fsSL https://raw.githubusercontent.com/hhptvoka1379/hydropower-tycoon/claude/practical-pascal-udkcgt/godot/play.sh)`

**Keys:** W A S D walk, Shift run, click to use, I pouch, O next tool, P map (your jobs are numbered on it: press a number and you are there), U shout, 1 2 3 talk (kind, dry, rude), H key sheet, K picture, Cmd+Q quit.

**Commands:** press `\` and type, Tab finishes the word. `\skip` gets you past the opening talk. `\go mill` or `\go joan` puts you there. `\jobs`, `\next`, `\how binding`, `\time 14`, `\day 4`, `\pence 20`, `\fast`, `\clear` (this jam is done), `\where`, `\credits` (who recorded the sounds), `\help`.

**What you can do**
- Hob the gnome pops up with what to press, and when you are stuck; `\hob` calls him. A tall pole with a red rag stands by the job in hand.
- Start at the neighbours' gathering and take the work. Talk to them; what you do and say earns you one name in the valley.
- Clear the jams up your stream. You can be swept off your feet and flood the meadow.
- Get loose timber out by hand, with the lever, or with Juno the horse (click Bram to hire Juno, rope the log, shout "Pull!").
- Bind a bunch: three logs beside each other on the bank, rope in hand (O), click one. Click the bunch to tie it to Juno, then shout "Pull!" (U).
- Hire two lads (click to hear the price, click again to pay). Buy a satchel from Pike.
- Cut Bram's overgrown way to the second jam. Dig old channels with Thomas at the third.
- Earn 8d a day, sleep, patch your cottage roof, see hay time (days 6 to 9).
- After the third jam runs, news opens the way to a second valley with a village and ferry. The great jam there takes Juno and 45 to 60 minutes; after it come her last days and the ending.
- Draw your own map of the valley: double-click `godot/tools/map/index.html`.

**Missing or broken**
- The great jam with your bare hands takes about two hours and sometimes cannot be finished. Hire Juno. It has no crew and no stages yet.
- Still silent: Hob's whistle, the mill wheel, wind, owl, hooves, fire, doors, sheep.
- Juno looks poor and Joan's skin plain; both are being made again.
- Faces go dark under hat brims at midday; coats can kink when walking.
- Joan, Thomas and Pike have new heads and bodies; jaws are a little broad and fingers stiff. Everyone else has the old body.
- You are a woman in what people say.
- You chose "every last log"; a jam still counts as done with logs wedged in it.
- Jams two to four have trial layouts.
- Juno walks through the withies (willow beds). A log on the rope can snag a tree, and Bram lets it go.
- Lads cutting brush make no cutting movement, and leave the fallen boughs to you.
- The picture freezes about 3 seconds when you cross the hill.
- Smaller: the third bog never drains; digging a channel from the wrong end barely matters; the map lacks the new hedge.

**Nobody has tried** (as far as the files show)
- The new strokes, sounds and thick grass, and how fast it all runs on your Mac.
- The village and the church, and how fast they run on a Mac.
- Crossing the hill crashed twice on an overloaded machine here; not understood.
- The talking, Bram's way, the channels, the roof to its end, hay time, the valley over the hill.
- Whether it lasts two hours. Only a scripted player has been timed.

## Your runs (all 23 December)
| Played | How far | What was wrong | Fixed now? |
|---|---|---|---|
| 5 min | got a log out | hands, dirty-lens overlay, collisions, no walking, jams too easy, river, speed, logs, ground | yes, all reworked; you have not judged each one |
| 2½ min | finished the small first scene | over too fast, too little to do; log pile hung in the air | pile yes; length partly (no great jam) |
| 3½ min | you got an old version by mistake | the update had failed | yes: it now stops and says why |
| 9½ min | stream running after 1½ min; not finished | Juno painted solid yellow | yes |
| 16 min | stream running after 9½ min; not finished | binding, jobs, waypoints, few people, too much walking, straw on your shoulder unexplained | too much walking: yes. The rest: only through `\how` and `\jobs` |

## What changed (newest first)
- **One strong stroke every two seconds** with every tool: the log jumps, chips fly, and nothing takes more than four with the right tool. Clicks in between do nothing. The first jam by hand takes 127 clicks, not 254, in the same time.
- The great jam can be worked and cleared, so Juno's last days and the ending can be reached.
- Every sound is a real recording: steps by what you walk on, timber, water, robin, rope, spade, paper. Nothing made by a program is left.
- Thick grass with flowers, by kind and season. `\go` and long walks no longer make the picture stutter while grass grows.
- Loose logs stop at the jam and at people, who jump aside. Every last log can be got out and reaches the mill. Binding three logs is easier.
- A real church bell instead of the ding, rung from the church tower. More real sounds are being made.
- The village has people: six women, four men, three children, a cow, a cart. Walk into the church, where people pray (more on Sundays, days 1 and 8). Hob takes you from the straw to a whole roof. `\help` stands on its own paper.
- Hob; your jobs numbered on the map; the pole with a red rag. New Joan, Thomas and Pike. People say plainly what they want done and where. Juno's last days and the ending are in, waiting for the great jam.
- `\skip`: past the opening gathering with the work already yours, or past whatever anybody is saying.
- **Since you last played:** the year opens in a raw early spring, with bare trees, thick mist and short corn, and warms into hay time by day 6. Type `\day 6` to see the difference.
- Commands you can type, teleport, quicker walking and running. The rope binds: click a log with two others by it, click the bunch to tie it to Juno.
- Joan in her own body, looking at you as you come near. Shadows start at people's feet, so nobody seems to hover.
- Talking in three tones, a story for each neighbour, favours, your name in the valley.
- Gathering, Bram's way, channels, wages, bed, roof, hay time, second valley, lads and Juno finding their way round things.
- Meadows turn green once the water runs; a ditching spade; the map-drawing page.
- All four jams up the stream can be worked; a soft light on what you point at instead of yellow paint.
- Held at 60 frames a second, after your Mac ran hot.
- A big valley, mist and light by the hour, fallen timber, hauling, bunches and the horse.
- Solid world, a current that sweeps you away, a wider shallow river, better hands, people and bags.
- The first 3D scene: one jam, pouch, map, shout wheel.
- Before that: an old web game that played itself, a walking demo with nothing to do, and a flat one-jam test. All replaced.
