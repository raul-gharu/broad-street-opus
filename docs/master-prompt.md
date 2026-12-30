# Master Prompt: Broad Street (3-Level Birmingham 2.5D Beat 'Em Up)

Build **Broad Street**, a modern-era 2D side-scrolling beat 'em up (classic 2.5D belt-scroller in the style of Streets of Rage fused with John Wick action) set across three recognisable Birmingham, UK locations. Treat this as a AAA title: take your time, execute every stage end-to-end, verify visual quality and gameplay with real-input browser playtesting, upload the completed project to a public GitHub repository named `<REPO_NAME>` (replace with your chosen name, for example `broad-street-<model>`), and deploy it live on GitHub Pages with a verified working URL.

Keep backstory minimal for this demo; focus on tight, responsive combat feel, distinctive per-level colour grading, authentic Birmingham landmarks, and clean, modular architecture.

---

## 1. Project Setup and Dual-Repository Agent Skills

Create a dedicated project folder (for example `RPG/` or `<REPO_NAME>/`) containing:
- `src/` — game source code and scenes.
- `assets/` and `public/assets/` — approved final sprites, parallax plates, portraits, props, and audio shipped with the game.
- `forge-work/` — temporary staging directory for draft art runs (added to `.gitignore` alongside `.forge/`, `.game-loop/`, `node_modules/`, and `dist/`).
- `docs/` — design brief, `asset-manifest.json`, and playtest notes.
- `.agents/skills/` — project-local AI agent skills (keep all skills strictly inside the project folder rather than installing globally).

### Required Skill Repositories

Pull and follow skills from both of these complementary open-source GitHub repositories (open `SKILL.md` Agent Skills format):

1. **Awesome GameDev Agent Skills** (`https://github.com/gamedev-skills/awesome-gamedev-agent-skills`, Apache-2.0)
   - **Role:** Game engineering, Phaser architecture, combat/game-feel design, `asset-manifest.json` + raster QA (`scripts/asset_report.py`, `scripts/build_preview_sheet.py`), real-input browser playtesting (`web-game-playtest`), iterative refinement (`game-loop`), and release preparation.
   - **What to install into `.agents/skills/`:** Install a tailored project-local subset rather than all 82 skills (avoiding skill-listing context limits): `router`, `phaser-core`, `phaser-arcade-physics`, `web-game-playtest`, `create-game-assets`, `game-feel`, `game-visuals`, `input-systems`, `camera-systems`, `game-ui-ux`, `audio-design`, `game-ai`, `level-design`, `performance-optimization`, `game-loop`, `prototype-fast`, and `itch-publish`.
   - **Key standards to enforce:** Keep core rules (combat state, combos, blood-tier logic, Focus maths, Z-lane checks) in Phaser-free modules verified by automated unit tests; use trauma-based screen shake decaying on real wall-clock time; use single-owner hit-stop; and set `pixelArt: true` and `roundPixels: true`.

2. **Agent Sprite Forge** (`https://github.com/0x0funky/agent-sprite-forge`, MIT)
   - **Role:** 2D character sprites, animations, portraits, destructible props, and layered parallax plates using deterministic Python processing (`numpy`, `Pillow`, `scipy`).
   - **What to install into `.agents/skills/`:** Keep all five skill folders installed together in `.agents/skills/` because their scripts call sibling skills by relative path: `generate2dsprite`, `video2dsprite`, `generate2dmap`, `generate2dmedia`, and `codeart2d`.
   - **Required Visual Finish — Hi-Bit (`forge_hibit.py`):** Never settle for raw blurry AI dumps or fake painted transparency. Produce clean, flat, lineless 3-tone cel-shaded source art (or 4x supersampled cel-shaded animation frames), then quantise and outline through `forge_hibit.py` (k-means++ luminance-weighted palette, majority-vote mode downsampling with no colour blending, isolated-pixel cleanup, and a crisp 1 px dark outline derived from the sprite's dominant hue). Keep all draft runs inside `forge-work/`, validate final exports with `asset_report.py` and contact-sheet inspection, and copy only approved files into `assets/` and `public/assets/`.

### Mandatory `AGENTS.md` Routing File

Create `AGENTS.md` at the root of the project folder with this exact routing split so the two repositories never clash:

```text
For gameplay, engine code, design, playtesting, and publishing, load the `router` skill first and follow the skill it points to.
For generating, keying, animating, or exporting 2D sprites, sprite sets, and painted maps, use Agent Sprite Forge (`generate2dsprite`, `video2dsprite`, `generate2dmap`) and record outputs in `asset-manifest.json`.
```

---

## 2. Tech Stack and Platform

- **Engine:** Phaser (latest stable 4.x or pinned 3.90 — check installed major version and follow its renderer APIs strictly) + TypeScript + Vite (`base: './'` so static builds work identically locally, on GitHub Pages under `/<REPO_NAME>/`, and when wrapped for mobile).
- **Target:** Smoothly playable in both desktop and mobile web browsers (responsive scaling via `Phaser.Scale.FIT`, fixed 60 FPS gameplay loop, keyboard + responsive mobile touch controls), structured cleanly so the web build can later be wrapped into a mobile app via Capacitor.
- **Movement Plane:** Classic 2.5D belt-scroller (X horizontal travel + constrained Y street-depth floor band), Y-sorted sprite depth (`setDepth(y)`), pinned oval ground shadows under every fighter and prop (with separate Z height elevation for jumps), and explicit Z-lane tolerance checks for melee and projectile hits.

---

## 3. Hero Design and Blood-Reactive Cream Suit

- **Demo Scope:** Fixed default hero (no character customisation UI in the demo, though hero visual config must remain data-driven so customisation can be added later).
- **Default Appearance:** A lean, muscular master martial artist with a memorable silhouette: sharp slicked-back dark hair, a subtle brow scar, a tailored cream-coloured suit over a dark shirt with a loosened dark tie.
- **Dynamic Blood-Reactive Suit (4 Tiers):** Implement a 4-tier visual state system on the hero sprite and HUD portrait:
  - Tier 0: Pristine cream
  - Tier 1: Light crimson cuffs and lapels
  - Tier 2: Heavy combat splatter across jacket and trousers
  - Tier 3: Battle-worn crimson-streaked suit
  Advance the suit tier dynamically as combat hits land and damage is exchanged during a stage, updating both the live in-game sprite sheet and the HUD portrait in real time, then reset the suit clean to Tier 0 at the start of the next level.

---

## 4. Combat System (Martial Arts Primary, Guns Secondary)

- **Martial Arts Core:** Design an expressive, snappy melee kit blending three disciplines:
  - **Muay Thai:** Close-range clinch knees, heavy stepping elbows, and low shin kicks.
  - **Kickboxing:** Crisp jab-cross-hook boxing combos and launching uppercuts.
  - **Taekwondo:** High roundhouse kicks, spinning back kicks, and flying jump kicks.
- **Combat Feel:** Light and heavy combo chains with input buffering, directional attacks, aerial kicks, dodge/dash with brief invulnerability frames and afterimages, grab/clinch throws, hit-stop freeze frames (30–60 ms on heavy impacts, longer on crits/KO), trauma-based screen shake, impact sparks, floor blood decals, and enemy knockdowns.
- **Situational Gun-Fu Sections:** Melee is the primary loop. Guns are secondary and tied to specific combat set-pieces in each level: place a clear sidearm/ammo pickup immediately before designated gun-play encounters so the hero can engage armed waves with limited ammo (tactical pistol shots with muzzle flash, tracers, and brass casings, plus close-range gun-fu finishers), then seamlessly return to martial arts when empty.
- **Adrenaline / Focus Gauge:** A meter that fills as the hero lands strikes and sustains combo streaks. When full, the player can activate a timed power-up state granting increased attack damage, higher critical-hit chance (with distinct golden-crimson crit flashes), and faster movement speed, paired with a speed-trail aura and heightened colour-grade pulse.

---

## 5. Visual Direction and Birmingham Levels

- **Art Style:** Fusion of traditional crisp pixel art (**Hi-Bit** finish) with bold, cinematic colour grading unique to each level so every stage feels immediately distinct and memorable.
- **Environment Approach:** Do not pull live imagery from Google Maps. Use OpenStreetMap layout cues and real Birmingham architectural landmarks as visual inspiration to create original, stylised multi-layer 2D parallax backdrops that players instantly recognise as Birmingham without being literal replicas.
- **Level Flow:** Each level consists of wave-locked street combat zones ("GO ->" arcade prompts), varied street enemies (brawlers, agile strikers, weapon thugs, and gunmen with telegraphed aim lines during gun sections), destructible props (intact + damaged states, dropping health pickups or score), one scripted gun-play stretch, and a distinct end-of-level boss fight with telegraphed attacks and boss HUD portrait.

### Level 1: Handsworth Park (Late Golden Hour)
- **Colour Grading:** Warm sunset amber, rich Victorian emerald green, terracotta brick, and deep teal shadows, with drifting golden dust motes.
- **Parallax Landmarks:** Grove Lane-style red-brick and carved-stone gate piers with wrought-iron gates, broad tree-lined tarmac promenades ("Broad Walk"), dark-green cast-iron railings, the wide ornamental boating lake with its central island and restored boathouse, the octagonal cast-iron fountain canopy, leading to the Grade II ornate Victorian octagonal bandstand (brick drum base, cast-iron columns, ogee-domed roof with weathervane) as the boss arena.
- **Destructible Props:** Wooden park benches, cast-iron litter bins, boathouse wooden crates.
- **Boss:** Heavy brawler boss at the Bandstand with telegraphed bull charge and seismic ground-slam attacks.

### Level 2: The Bullring (Rain-Slicked Dusk)
- **Colour Grading:** Electric cobalt blue, shimmering aluminium silver highlights, warm sandstone, bronze accents, and rain-wet indigo reflections, with falling slanted rain streaks.
- **Parallax Landmarks:** West Mall entrance beside Laurence Broderick's 2.2m bronze charging Bull statue ("The Guardian"), the circular Rotunda tower on the skyline, the sweeping SkyPlane glass roof and warm pale-stone mall fronts, descending into St Martin's Square with Admiral Nelson's bronze statue and the neo-Gothic stone spire of St Martin in the Bull Ring church framed directly against the cobalt-and-silver Selfridges facade (15,000 shimmering aluminium discs) and overhead curved Parametric Bridge.
- **Destructible Props:** Outdoor café tables and chairs, street bollards, city bins, Bull Ring market crates.
- **Boss:** Agile dual-baton/blade enforcer in St Martin's Square using rapid afterimage dashes, counter-stance glints, and cross-slashes.

### Level 3: Digbeth (Gritty Midnight)
- **Colour Grading:** Deep Staffordshire blue and burnt red engineering brick, pools of warm sodium-orange streetlight, and electric magenta, cyan, and acid-yellow street-art highlights, with drifting neon mist.
- **Parallax Landmarks:** Towering 19th-century red-and-blue brick railway viaduct arches (Bordesley Viaduct) with an animated silhouetted train crossing overhead, rain-slicked roads and canal bridge glimpses, warehouse chimneys and water towers on the skyline, vivid multi-storey street-art murals across Floodgate Street and Gibb Street brickwork, culminating inside the brightly painted Custard Factory courtyard complex.
- **Destructible Props:** Steel oil drums, wooden pallets, brewery crates, alley bins.
- **Boss:** Tactical gun-fu syndicate lieutenant in the Custard Factory courtyard combining martial arts strings with telegraphed burst fire and evasive rolls.

---

## 6. Controls, HUD and Audio

- **Desktop Controls:** WASD or Arrow keys to move (X/Y), J/Z Light Attack, K/X Heavy/Taekwondo Kick, L/C Gun/Shoot (when armed), Space Jump, Shift Dash/Dodge, E/Q Activate Focus Power-Up, P/Esc Pause.
- **Mobile Touch Controls:** Auto-detect touch devices (plus a HUD/title toggle) and render a clean, responsive virtual thumbstick on the left and ergonomic action buttons (Light, Heavy, Jump, Dash, Shoot, Focus) on the right with no overlap over core gameplay.
- **Arcade HUD:** Hero portrait reflecting live blood-suit tier, suit-tier badge, health bar, Focus gauge, active combo counter with style rank and discipline/move tag, ammo count (shown during gun sections), enemy health indicator, boss portrait and boss health bar, plus a Pause menu with Restart, Mute, Reduce Shake, and Reduce Flashing options.
- **Audio:** Punchy Web Audio / retro-modern SFX (crisp martial arts hits, heavy Muay Thai impacts, gunshots, breaking props, pickups, power-up surge) and mood-matched dark electronic/synth tracks tailored to each stage (with boss intensity shift).

---

## 7. Staged Execution, Verification and GitHub Pages Delivery

Execute all stages completely without stopping at prototypes:

1. **Stage 1 — Foundation, Skills and Core Engine:** Set up the project folder, install the tailored project-local skills from both repositories into `.agents/skills/`, write `AGENTS.md` and `docs/asset-manifest.json`, scaffold Phaser + TypeScript + Vite, implement the decoupled combat rules with automated unit tests, and build the complete 3-level playable loop.
2. **Stage 2 — Hi-Bit Art Pipeline (Agent Sprite Forge):** Produce all key art, 3 Birmingham parallax plates, 4 blood-reactive hero portraits, 3 boss portraits, 4 blood-reactive hero animation sheets, 4 enemy sheets, 3 boss sheets, 11 destructible props, and pickups in `forge-work/`, quantise through `forge_hibit.py`, run `asset_report.py` and visually inspect contact sheets for any artefacts, then export approved assets to `assets/` and `public/assets/`.
3. **Stage 3 — Integration, Colour Grading, Browser Playtesting and Deployment:**
   - Wire all Hi-Bit assets, per-level colour grading, and atmospheric effects into Phaser.
   - Run unit tests, TypeScript typecheck (`tsc --noEmit`), and Vite production build (`npm run build`) with zero errors.
   - Launch the built app in a real browser and run real-input playtesting across the Title screen, all 3 Birmingham stages, active melee combos, blood-suit tier progression, and mobile touch controls; inspect every screenshot for text clipping, overlaps, contrast, or broken assets and fix any defects before shipping.
   - Push the complete repository to GitHub under `<REPO_NAME>`, configure automated GitHub Pages deployment (via GitHub Actions building and publishing to `gh-pages`), and verify that the live GitHub Pages URL loads cleanly with HTTP 200 and zero missing game assets.
