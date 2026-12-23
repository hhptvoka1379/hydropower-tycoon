# Bram's overgrown way

The eight thickets are out of `land.gd` and in `scripts/thicket.gd`. A person can squeeze by each; a horse cannot, until
the brambles in her line are cut and the fallen wood is out of it.

## What is there
- **Cutting:** with the billhook a clump falls after six cuts, or three where it is not in the way. Stems come away where
  the hook lands, drop, and are left trodden flat at the side. Any order.
- **The bough:** lever it round in a few heaves, or take an end in your hands and walk it off. Click again to let go.
- **Eight, each its own:** a plain bough, a robin that comes to watch, brambles alone with berries, a trunk bound with old
  growth that must be cut first, a sunken cart wheel, a waymark stone, last year's nest, a shoe on a post.
- **When it is open:** `helped {who = "bram"}` is told once. Bram walks Juno up the way to you and says one thing.
- **For others:** `open()`, `route()`, `next(near)`, `hack(n)`, and `bringing`, true while Bram has Juno on the way.
- What was cut is kept in `tale.kept`, so it stays cut when the world is built again.

## What was decided and why
- With a scripted player's clicks each takes 29 to 45 s, 291 s for all eight without the walk between them.
- Fallen wood that is nearly out rolls the rest of the way. Before, it could look clear and still not count, with the end
  you needed hidden in the brambles.
- Bram and Juno set out only where you cannot see them. If you go off meanwhile, he keeps his words until you come up to him.
- `land.thickets` still says where each one is, because `tests/look_valley.gd` asks. Its first entry is now null.

## Checks
- On the finished code: `thicket` 27 ok, `tour` 34 ok, `valley` 51 ok, nothing bad. `jam` 12 ok and `body` 13 ok ran just before
  the last changes to `thicket.gd`. The long `haul` and the `sites` checks were not run.
- By hand with real clicks, in a trial that is not kept: all eight. The kept test does two so, and the rest by `hack`.
- Pictures of all eight, before, half cut, open and cleared, with the true light: `tests/look_thicket.gd`.

## What does not work, or was not checked
- **The second jam's pile lies on the horse's way** (request 1). `open()` does not know of it.
- Paid lads were tried only through `next` and `hack`, not together with the crew agent's branch.
- Lads cut but do not shift the bough. That is left to you.
- A way left half cut and then built again was not tested, only one that is finished.
- Your hands show the tool you hold while you drag a bough, as there is no pose for it.
- Nobody has played it. The times are a script's, and how the cutting feels and sounds is for a person to judge.

## Requests
1. **jams agent, `scripts/site.gd`, `HOW`:** the second pile's middle is 0.0 m from the way, beside the fourth thicket.
   ```gdscript
   {layout = 136, pile = [15.5, 2.5], catch = 26.0},      # now
   {layout = 136, pile = [24.0, 1.0], catch = 26.0},      # leaves 4.6 m, on dry ground with no tree in it
   ```
   Measured for a pile 7 m by 3.4 m. How timber is drawn up to the new place was not tried. `tests/thicket.gd` prints the
   distance as a `note`.
2. **crew agent, `scripts/crew.gd`:** leave Bram and Juno alone while the part named "Thicket" has `bringing` true. That
   branch does not mention `bringing`, so its following could pull them off the way.

## Pictures
![The trunk, bound with old growth](path-trunk.jpg)
![The waymark stone](path-stone.jpg)
![Bram and Juno come up the way. The poles across it are the second jam's pile](path-bram.jpg)
