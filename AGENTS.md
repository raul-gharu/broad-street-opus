For gameplay, engine code, design, playtesting, and publishing, load the `router` skill first and follow the skill it points to.
For generating, keying, animating, or exporting 2D sprites, sprite sets, and painted maps, use Agent Sprite Forge (`generate2dsprite`, `video2dsprite`, `generate2dmap`) and record outputs in `asset-manifest.json`.

## Project notes for agents

- `src/sim/` is the game: pure TypeScript, no Phaser, 60 ticks a second, seeded. Change rules here and cover them in `tests/`.
- `src/view/` draws what the sim says and never decides an outcome. `src/ui/` is the DOM layer (menus and touch controls).
- `src/data/` holds everything a designer would tune: moves, enemies, waves, stages, hero look.
- Art is baked, not hand-placed: `npm run art` rebuilds `public/assets` from `tools/`. Drafts stay in `forge-work/` (ignored).
- Before a commit: `npm run check` (types, unit tests, headless playthroughs, asset check) and `npm run build`.
- Extra skills added on top of the brief's list: `shader-programming`, `ai-behavior-trees-utility-ai`, `physics-tuning`, `save-systems`, `fps-shooter`, `game-docs`.
