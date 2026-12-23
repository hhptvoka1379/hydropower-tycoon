# days: pay, hay time and the cottage
**You own** new `logic/days.gd`, new `scripts/cottage.gd`, new `tests/days.gd`, `tests/look_cottage.gd`.
Money and daylight are short; that is part 3 of the two hours. Read topics 3 and 4 of the history.
1. **The wage:** 8d for each day you did some work in the stream, from Edgar the steward, given at evening or next morning
   when you meet him or at the cottage door as coins on the sill (trial number). Working the second day must always be
   possible: horse 8d, lads 3d each, so choices stay tight. `tell("paid", {pence, why})`. Once the wheel turns Joan adds
   a peck of meal each few days, which you see on your shelf.
2. **The day ends.** `main.gd` jumps from 20:24 to 5:00. Make evening mean something without stopping the game: dusk
   warns, and going to bed at the cottage (click it) brings morning. Being out late costs a slow next morning, no more.
   Ask the lead for exactly what you need in `main.gd`.
3. **Hay time:** from day 6 to day 9 the neighbours mow and nobody comes to help (Thomas, lads; Bram asks double).
   It is seen coming: talk of the weather, scythes out, mown swathes in the meadow. Timber left lying in the wet at
   those times costs you a word and a penny.
4. **The cottage** (`layout.cottage`, built hollow in `buildings.gd`): the roof leaks. Patch it with straw from the
   village and hazel pegs you cut, a hole at a time, from a ladder, with real clicks; light falls through the holes and
   goes as you close them. A bed, a hearth you can light, a shelf that fills with what people give you for what you
   did: meal, a cheese, a candle. Quiet and slow. `tell("given", {what = "roof"})` when it is whole.
Rules in `logic/days.gd` with nothing drawn. Test: a whole game's money never leaves you stuck and never makes you rich,
hay time comes and goes, the wage is paid once a day, and the roof can be finished.
