# Sound

**Nobody has listened to any of this.** Every recording was judged by its description, length, loudness and spectrogram.

All six old sounds were made by a program; all are gone. `godot/audio` holds 111 recordings, 10.2 MB. Each has its line in `CREDITS.md`:
CC0 54, public domain mark 22, CC BY 3.0 18, laid together from two of these 17. No NC. The CC BY ones oblige us to show the credits.

`m.sounds.at("chop", where)` sounds in the valley, `m.sounds.hand("chop")` in your hands; both also take pitch and decibels.
Another take each time. `m.sound.<name>.play()` still works for stream, rush, bell, knock (= timber), step (= grass), rustle (= cloth).

## Every name in TABLE
| Name | Meant for | Set off now by |
|---|---|---|
| bite | axe or bar biting hard into a log | **nothing: for work** |
| give | wood giving: a jammed log comes free | **nothing: for work** |
| crack | a log or bough breaking through | **nothing: for work** |
| prod | pole or bar pushed into wet wood and mud | **nothing: for work** |
| drag | a log drawn through shallow water, 2.3 s | **nothing: for work or hauling** |
| chop | a lighter axe or billhook stroke | brush, thicket, kindling, the lad |
| creak | wood under strain that holds | prying loose logs, thicket trunk |
| groan | the whole jam shifting | `_groan` |
| timber | log knocking on log, wood laid down | pile, falling logs, bunch, cottage, taking up the spade |
| thud | a log landing on earth | any loose log, thicket trunk |
| roll | a log rolling on ground | any loose log |
| splash | something heavy into water | any loose log; a channel’s bank breaking |
| spade | spade into wet earth | digging, yours and Tomas’s |
| twigs | brush pulled or trodden | thicket, Hob’s place, cottage |
| rope | twine or rope drawn tight | binding, hitching, pulling |
| cloth | clothes, satchel, pockets | pockets, Pike’s satchel, talking |
| paper | map, sheet, a picture kept | the same, and the guide |
| coin | money | whenever the purse changes |
| straw | straw and hay handled | cottage |
| whet | stone on a blade | Tomas at the cottage |
| anvil | hammer on iron | Abel, within 60 m |
| gate | a gate on its hinges | the gate in `far.gd` |
| robin | a robin’s song | thicket |
| grass, mud, plank, wade | footsteps | `tread()`, by what is underfoot |

## Decided, and why
- `use`, `_tool`, `_prod`, `_heave` are left to work. They play a timber recording as `knock` until then.
- Loose logs are watched in `sounds.gd`, so timber’s files are not touched. Coins likewise follow the purse.
- `give` lays a creaking tree under breaking wood, `prod` water under wood: no single recording had both.
- The bell gets no louder nearer than 60 m, and nothing is set louder than the rush of a jam.
- The check fails if any script but `sounds.gd` and `main.gd` uses `sound.knock` or `sound.step`.

## Silent, because not found or not done
- **A boy’s whistle:** not found. The free ones were pure tones perhaps made by a program, had traffic or hum behind them, or were a bird.
- **Not done, on the lead’s word:** trickle, mill wheel, birds, owl, wind, hooves, snort, harness bells, fire, door, sheep, flies.

## What may not be right
- The three kinds of loudness (near, far, under the rush) are set by numbers only. Listen to steps, coin and `drag` first.
- `bite` 1, 2 and 5 are very short (0.12 s); `bite3` has chips falling after the stroke.

## Requests
- **work:** when the four functions no longer use `sound.knock`, take `main.gd` out of the exception in `tests/sounds.gd`.
- **main:** show `CREDITS.md`, or its makers’ names, in the game or beside it, for CC BY.
