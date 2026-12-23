# season: cold spring into hay time
**You own** `scripts/weather.gd`, `scripts/sky.gdshader`, `grass.gdshader`, `tree.gdshader`, `water.gdshader`, and in `scripts/land.gd` only colour, growth and leaf.
The person chose: "Opens raw and misty in early spring: shawls and coats over working clothes ... By hay time it's warm and coats come off". And earlier: "it should
be bright and dandy during the day but the early morning and dusk should not be brightly lit". The game's days run 1 to about 12, hay time is day 6 to 9.
1. `warmth() -> float`, 0 on the first morning to 1 at hay time, by `m.tale.day` and the hour. Everything else follows from it.
2. Early days: thicker mist that stays longer, cooler and lower light, pale grass still flattened by winter, barley a hand high, trees in bud and blossom, breath
   in the air near people at dawn if it is cheap. Still a bright, clear midday. By hay time: warm light, tall grass and flowers in the
   meadows, full leaf, barley at the knee, midges over the water in the evening.
3. It changes between days, not while you watch. No slower than now: say what each thing costs.
4. The parched and drowned meadows (`land.ease`) keep telling their own story on top of it.
Look at the same four places on days 1, 4, 7 and 10, at dawn, noon and dusk.
