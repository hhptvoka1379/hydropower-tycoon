# Work, part 1: one stroke every two seconds

One click is one stroke of 2 s, worth about three of the old clicks. Clicks during it do nothing, not even later.
The tool bites at 0.92 s: the log jumps, chips fly and the sound comes then. Nothing the right tool can shift takes more
than four strokes. Hob's lines `bleed`, `brush`, `lever`, `pry` and `way` speak of single strokes.

## Before and after, first jam

| | before | after |
|---|---|---|
| horse and lads | 12.0 min, 100 clicks | 12.5 min, 85 clicks |
| by hand | 15.9 min, 254 clicks | 16.2 min, 127 clicks |

With horse and lads it takes half a minute longer, by hand a third of a minute, not less. `follow` takes 31 minutes for every log (29 before).

## The unhired horse

A fault of the check, not of the game. `Tale.now` is static, so the days ran on from one part of `haul` to the next. By the
horse part it was hay time: the horse costs 16 pence, the purse held 15, and the lads were mowing. The old code with that
part begun on day 6 fails in the same way; begun on day 1 it hires her. Each part now begins with a fresh tale.
The purse of 14 fits the one-penny fine for timber left in the wet; that is read from the code, not seen in a run.

## Shared files

- `main.gd`: `PARTS`, `use`, `strike`, `_loose`, `_tool`, `_prod`, `_heave`, `_turn`, `_carry`, the lean of the view in `_process`.
- `bunch.gd`: `m.hands.use()` taken out of `_tie_up`.
- `shape.gd`: `straight()` added.

## Checks changed

- `haul`: a fresh tale for each part; several parts by name; clicks printed. Limits as they were.
- `worker`: BEAT 0.9 to 0.25; it is now the pause after a stroke.
- `guide`, `tour`: a click waits out the stroke; `tour` watches for the stir during it.
- `tour`: the clock is set to noon before the hauling. The strokes made the tour longer, and in some runs Juno's day
  ended before the bunch was hitched.
- `sounds`: `main.gd` is no longer an exception.
- `work`: new.

## Not checked

- Strokes were looked at in still pictures only, never in motion. The billhook and the rope hand left the view at the
  bite; that is mended. While drawn back, the billhook and the rope are still out of view.
- Nobody has listened to the sounds.
- A whole `haul` run since the mending, all parts in one go.
