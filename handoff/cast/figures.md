# figures: the new bodies in the game
**You own** `scripts/folk.gd`, `scripts/body.gd`, new `scripts/figure.gd`, new `tests/figures.gd`, `tests/look_figures.gd`, `godot/models/figures.json`, and only
the lines that make a person in `place.gd`, `manor.gd`, `far.gd`, `cottage.gd`.
1. `Folk` keeps every call others use: `at`, `person(...)`, `horse`, `say`, `go`, `goal`, `speed`, `turn_to`, `facing`, `moving`, `wade`, `give_rod`, `habit`, `talk`, `look`.
   New: `be(name)`. If `res://models/<name>.glb` is there it wears that; if not, the old body with the old colours, so nothing waits. Names:
   joan, thomas, perry, edgar, bram, pike, will and dick (the lads), ann (the woman with the straw), ferryman, foreman, juno.
2. `figure.gd`: loads it, faces it the game's way (-Z), sets the three distances, plays idle, walk and talk with blends, the walk's
   pace following how fast they really go (people move at 1.2 to 2.1 m/s; feet must not slide), mouth moving while words are up.
   On top of that, worked out on the bones: eyes then head then a little chest turn to you as you come near; holding the rod in both hands
   and prodding; wading; carrying a log's end; leaning into work. Every body rests in its own stance, so work from the rest pose, never from fixed angles.
3. `coat(on)`: off in hay time and when it is warm (`weather.gd` will offer `warmth()`, 0 to 1; until then by `m.tale.day`), with each person
   changing on their own day. Never while you look at them.
4. Up to 14 of them at once must be cheap: measure skeletons and draw calls, stop animating who is far off or behind you.
5. Joan first, at the mill and at the gathering. Look at her there from 1, 3, 10 and 30 m, at morning, noon and dusk.
Test every call on every figure there is, and the feet.
