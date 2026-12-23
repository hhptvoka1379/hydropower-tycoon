# Work for parallel sessions

Each job is one session on its own branch, and they own different files, so all of them can run at once. One line in
Terminal starts a job, or picks it up again after it failed. It keeps whatever the last run left in the folder:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/hhptvoka1379/hydropower-tycoon/claude/practical-pascal-udkcgt/handoff/run.sh) valley
```

Put `air`, `map-tool` or `hauling` in place of `valley` for the others.

| Job | Branch | Best run on | State on 2026-12-23 |
|---|---|---|---|
| `01-valley.md`: a big valley to explore, a broad river, textures | `claude/valley` | anywhere | failed once, nothing pushed |
| `02-air.md`: real fog, light, water, speed | `claude/air` | the Mac, it needs the graphics card | failed once, nothing pushed |
| `03-timber.md`: procedural logs and brush | `claude/timber` | | finished |
| `04-map-tool.md`: the page for drawing your own map | `claude/map-tool` | anywhere | failed once, nothing pushed |
| `05-hauling.md`: get the timber out by hand, bunch and horse | `claude/hauling` | anywhere | new |

The original session checks each finished branch, merges it into `claude/practical-pascal-udkcgt` and updates
`decisions.md` and `log.md`. `01-research-1670s.md` is finished; its result is `docs/research/england-1670s.md`.
