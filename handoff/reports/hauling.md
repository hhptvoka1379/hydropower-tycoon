# Hauling

Freeing a log is now the start of the work. Everything in `handoff/05-hauling.md` is built.

## How long it takes
A scripted player at walking and working speed, on the first jam (`tests/haul.gd`):

| | Minutes | Floods | How the logs left |
|---|---|---|---|
| With Juno and both lads (14d) | 12.3 | 0 | 10 by hand, 11 by horse |
| Alone, spending nothing | 15.6 and 16.3, in two runs | 0 | 21 by hand |

Working alone is a little over the 10 to 15 asked for. I left it, because doing without the horse should cost time.
These players know what to do. A person will stop to look about, so expect longer.

## What was decided and why
- **Four ways to move a log.** Under 330 kg you drag it. Heavier, you lever it a little at a time, tie it to Juno, or tow
  it while it floats. So no jam ever needs money.
- **The lever pushes square to a log or along it,** whichever is nearer to the way you face.
- **Loose timber creeps off at first, then goes.** While the pool drains, most of it stays near. Once the stream runs the
  water stands higher and takes whatever is left to the mill, where it lodges and stops the wheel.
- **Bunches.** Take twine out of the pouch and click a log with at least two beside it on the bank. Within about 16
  degrees and with even ends it draws up snug. Otherwise the twine holds the logs as they lie, and it slips apart once
  pulled about a metre. You can see which it is. Bram says why only after it has slipped.
- **The pile** is two poles on the bank at first, in line with the jam so that Juno pulls straight up to it. Each log
  lies on the poles or in the hollow between two others.
- **Lads:** the first click asks the price, the second pays 3d. "To work!" then sends one to the brush first and the other
  to the light logs. Unpaid, they prod the base as before.
- **Hired means until sundown.** When the day turns over, horse and lads must be paid again.
- **Layout:** 25 logs from 94 kg to 2.5 tonnes, seed 184, from `tests/jam.gd -- search`.
- **Done** is the stream running and no loose timber in it. Logs still wedged in the jam may stay: about 4 of the 25.
- `decisions/physics.md` and `decisions/economy.md` belong to the old management game, so nothing here follows them.

## Checks
- `tests/jam.gd`, `--body`, `--tour` and `tests/haul.gd` pass. The tour hauls, bundles and uses the horse with real
  clicks, and now fails if a script error stops it part way.
- Changed because the rules changed: the body check expects more than 4 logs loose, not 10, since there are fewer. The
  tour ends with the bunch on the pile, and the whole jam is played in `tests/haul.gd` instead.
- `tests/haul.gd` takes about five minutes. Add `only rules`, `small`, `bunch`, `mill`, `hand` or `horse` for one part.

## Frame times
15.2 ms on average on the iMac (i9-9900K, Vega 48) with vsync off, over the hauling views. The pictures came out 4632 x 2774,
so that is close to full screen, not 1440 x 900. The slowest frame, about 150 ms, came in the first seconds or as a view changed.

## What does not work, or could be better
- Loose logs pass through the jam and through people.
- Roots and stubs are not solid, so they poke into other logs on the pile and into Juno when she stands close.
- Space for laying a bunch between the bank and the pile is tight. A long log left near the pile is rolled on to it.
- Lads who were not paid go on standing in the stream after it runs.
- People walk in straight lines, through whatever is in the way.
- Nothing pays you a wage yet, so a second day's hire is only possible with what is left of the fifteen pence.
- Neither whole-jam player binds a bunch. Bunches are checked by themselves and in the tour.
- Not tried on Apple Silicon or in the packaged game.

## Requests for the original session
1. **The printed sheet** does not mention taking hold of a log, the twine, or the lever on heavy logs. A line for each
   would help. The picture is not mine to change.
2. **`scripts/hands.gd`:** a pose for carrying the end of a log. `main.gd` makes do with the empty hands (`_carry`).

## Pictures
![The pile](hauling-pile.jpg)
![A bunch set right, behind, and one laid crooked, in front](hauling-bunch.jpg)
![A log in the hands](hauling-held.jpg)
![Juno takes the strain](hauling-pull.jpg)
![Timber lodged under the mill wheel](hauling-mill.jpg)
