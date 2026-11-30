# BlockQuest assets

Authored game content, packaged and deployed with the game. Separate Git repository with Git LFS
for binary files (see `.gitattributes`). Text data (JSON, Lua) stays in normal Git for clean diffs.

| Folder | Contents |
|---|---|
| `data/` | `game.json`, `blocks/*.json`, `items/*.json` (recipes, classes, loot tables later) |
| `scripts/` | Lua 5.4 gameplay scripts (sandboxed, server-authoritative) |
| `stamps/<id>/` | POI stamps: `<id>.stamp.json` metadata + `<id>.bqstamp` voxel body |
| `textures/`, `models/`, `animations/`, `audio/` | art content (LFS) |
| `shaders/` | game shaders (HLSL); engine fallback shaders live in `code/shaders/` |

Schemas and conventions: `code/docs/SCHEMAS.md` and `code/docs/VFS_AND_ASSETS.md`.
