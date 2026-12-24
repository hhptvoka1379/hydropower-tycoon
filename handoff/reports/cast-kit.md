# kit: one way to build everybody, and Joan, Thomas and Pike

**There.** `tools/people/kit/` builds a person from one settings file (`joan.py`, `thomas.py`, `pike.py`). `tools/people/README.md` is the page to start from.
`make.py` builds, `look.py` takes pictures, `skull.py` shows and measures the skull, `check.py` tests every rule, `lineup.py` sets everyone side by side (not run yet).
All three are in `godot/models/` with textures inside and their walks in `figures.json`: Joan and Pike 1.4 m a second, Thomas 1.35.

**The heads are built from the bones up:** skull and jaw as solid shapes, then muscle and fat, then features, then paint. Nine sizes of each skull are measured
against living women or men (averages from memory of the usual surveys, not looked up). All are within two standard deviations but one: with the flesh
on, the jaw is broad at its corners (Joan 2.8, Thomas 2.2, Pike 2.0). `jaw=0.93` in `face` narrows it, if they look heavy there to you. `skull.py <name> bone` shows it.
Joan is no longer a copy of the first one, as agreed: about 46, tired and amused, grey-green eyes, flour, the same clothes.

**Checked.** `run.sh manor` 49 ok, `run.sh tour` 34 ok. `run.sh figures` 73 ok, 5 bad:
- Three say the walk is slower than `figures.json` (1.31 for 1.40, 1.24 for 1.35, 1.30 for 1.40). `figure.gd` times the ankle, which lags as the foot rolls; the sole, measured from the
  file, does the full speed. In the game their feet slide 0.0 cm.
- Two are a foot turning fast: Thomas setting off with the rod (67 degrees in a frame), Pike stopping (35). Joan's is cured.
`check.py`: Thomas and Pike all ok. Joan fails one: two points of petticoat come through the skirt at the longest step.

**Decided.** Up to 9,000 triangles close by, as the lead allowed (Joan 8,100, Thomas 8,900, Pike about 8,900); middle and far as light as before.
scipy was missing on this machine and is now installed for everyone here with pip (there is no brew on it).

**Not good yet**
- Fingers are stiff. Pike's face is smooth enough to look younger than 22 in some light. Joan's face is dark at noon under her cap.
- Pictures here are from the simple renderer, without the real mist and light. Please judge on the Mac.
- Leather apron, belt over a skirt, shawl, cap, beard and boots are written but nobody has worn them yet: the first to use one should look closely.

**Requests**
- `figure.gd`, `_paths`: use `number(who, "walk", k.walk)` for the pace, or `speed` (already worked out there) in place of the average.
  And ease the foot's turn when it is pinned, for people who stand with their toes out.
- `handoff/cast/COMMON.md` still says 4,000 to 6,000 triangles.

Pictures: `cast-kit-skulls.jpg`, `cast-kit-before-after.jpg` (old above, new below), `cast-kit-game.jpg`.
