# Prompts for parallel sessions

Start a new Claude Code cloud session on `hhptvoka1379/hydropower-tycoon` and paste one whole file as
the first message.

| File | Job | Suggested model | Writes only to |
|---|---|---|---|
| `01-research-1670s.md` | Historical check before any art | Sonnet | `docs/research/` |
| `02-valley-world.md` | **On hold.** The walkable valley (step 2) | Opus | `game/world/`, `game/player/`, `game/valley/`, `build/valley.mjs` |

The two can run at the same time: they never touch the same files. The jam rules and the playable jam
(`game/restore/`, `game/jam/`) stay with the original session.
