> **ON HOLD, do not run.** The game is moving to first person and a Mac engine, so this prompt is out of
> date. It will be rewritten once the UI and engine are settled.

Build the walkable valley for my game: step 2 of the design. Work through to the end, then commit and
push.

## Get the code
`master` in this repository is intentionally empty. Everything is on the branch
`claude/practical-pascal-udkcgt`:

```bash
git fetch origin claude/practical-pascal-udkcgt
```

```bash
git checkout -B claude/practical-pascal-udkcgt origin/claude/practical-pascal-udkcgt
```

```bash
npm ci
```

## Read first
- `decisions/restoration.md`: the design. It replaces `FABLE_PLAN.md`, which is reference only.
- `game/notes/freeroam-inventory.md` and `game/reference/freeroam/index.html`: a working walking demo.
  Port `walkerStep`, `groundY`, `planPath`, the follow camera and input. Do not reuse its character
  or valley.
- `game/notes/render-port-map.md`: notes on moving to Three.js (the single height sampler matters).
- `docs/research/england-1670s.md` if it exists.

## Build
A hand-built (not seeded) low-poly valley in Three.js r187, one faceted style, calm colours:
- the path crossing where the neighbours' properties meet, with people standing there;
- fields fed by irrigation ditches off the stream;
- the mill with a turning water wheel, and the labourer's broken-down cottage;
- the pack-horse path with debris on it;
- four places for debris jams up the stream, of rising size, with water visibly backed up behind them;
- a lookout.

The player is a labourer in period work clothes. Walk with WASD or arrows, drag to look, wheel to zoom,
double-click or tap to walk there. Standing near a place shows its name as plain text. No game rules yet:
those are being built separately.

Do not design a UI. No panels, HUD, cards, menus or styling beyond that plain text: I am working out the
UI separately and do not want a generic one.

## Interface the rules will plug into
`game/world/index.js` exports `createValley(scene)` returning:
- `heightAt(x, z)`: the only source of ground height, used by walking, water, placement and picking;
- `waterDepth(x, z)`;
- `places`: `[{ id, name, x, z, radius }]` with ids `crossing`, `fields`, `mill`, `cottage`, `path`,
  `jam1`, `jam2`, `jam3`, `jam4`, `lookout`;
- `setJam(id, { water, cleared })`: water 0 to 1, cleared 0 to 1;
- `setWheel(turning)`;
- `update(dt)`.

## Files
Write only in `game/world/`, `game/player/`, `game/valley/` (the page's entry point) and
`build/valley.mjs`, which builds `dist/valley.html` as one offline file (see `build/bundle.mjs` for how
Three is inlined). Do not edit `game/restore/`, `game/jam/`, `build/bundle.mjs` or `package.json`.

## Check your work
Build it, open it with Playwright, confirm there are no console errors, walk to every place, and look
at screenshots. Fix what looks wrong. Tell me plainly anything that does not work. If you can publish a
private artifact page, do, so I can play it.

## Commit and push
You have my permission to push to `claude/practical-pascal-udkcgt`. No force-push, no pull request,
no other branch, and do not merge `master` into it. No AI attribution lines in commit messages.
Another session is pushing to the same branch, so run this before pushing:

```bash
git pull --no-rebase origin claude/practical-pascal-udkcgt
```

```bash
git push origin claude/practical-pascal-udkcgt
```

If the push is refused with a 403, retry once, then tell me. Finish by telling me the commit hash.
