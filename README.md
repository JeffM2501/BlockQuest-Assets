# BlockQuest assets

Authored game content, packaged and deployed with the game. Separate Git repository with Git LFS
for binary files (see `.gitattributes`). Text data (JSON, Lua) stays in normal Git for clean diffs.

| Folder | Contents |
|---|---|
| `data/` | `game.json`, `blocks/*.json`, `items/*.json`, `worldgen/{world,biomes}.json` (recipes, classes, loot tables later) |
| `scripts/` | Lua 5.4 gameplay scripts (sandboxed, server-authoritative) |
| `stamps/<id>/` | POI stamps: `<id>.stamp.json` (metadata + text-layer body; the Stamp Builder writes a `<id>.bqstamp` body for stamps over 32,768 cells) |
| `textures/`, `models/`, `animations/`, `audio/` | art content (LFS) |
| `shaders/` | game shaders (HLSL); engine fallback shaders live in `code/shaders/` |
| `render/` | `grading.json`: the final colour grade (client-only, not in the content hash; `code/docs/RENDERING_GRADE.md`) |

Schemas and conventions: `code/docs/SCHEMAS.md`, `code/docs/WORLDGEN.md`, `code/docs/STAMPS.md` and
`code/docs/VFS_AND_ASSETS.md`. Everything in `data/` and `stamps/` feeds the client/server content
hash: clients must run exactly the same files as the server they join.
