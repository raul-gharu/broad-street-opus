# Broad Street

A beat 'em up set in Birmingham. One man in a cream suit walks from Handsworth Park to the Bullring to Digbeth in a single evening. The suit does not survive.

**[Play it in your browser](https://raul-gharu.github.io/broad-street-opus/)** on a computer or a phone. Nothing to install.

![The title screen: Ellis in a cream suit on a wet Birmingham street at dusk](docs/images/title.png)

| Handsworth Park | The Bullring | Digbeth |
|---|---|---|
| ![A fight at the bandstand at sunset](docs/images/park.png) | ![A fight in the rain in front of Selfridges](docs/images/bullring.png) | ![A fight at night outside the Custard Factory](docs/images/digbeth.png) |

The suit keeps score. It starts each stage spotless and gets worse with every blow, on the street and in the portrait.

![Ellis's portrait in four states: pristine, marked, bloodied and ruined](docs/images/suit.png)

## Controls

| | Keyboard | Phone | Gamepad |
|---|---|---|---|
| Move | WASD or arrows | Left thumbstick | Left stick or D-pad |
| Light attack | J or Z | Light | X |
| Heavy kick | K or X | Heavy | Y |
| Jump | Space | Jump | A |
| Dash | Shift | Dash | B |
| Shoot, when armed | L or C | Shoot | RT or RB |
| Focus, when the gauge is full | E or Q | Focus | LB or LT |
| Pause | P or Esc | Pause button | Start |

Touch controls appear by themselves on a phone. The **+** at the top of the screen turns them on or off anywhere.

![Playing on a phone: a thumbstick on the left, six buttons on the right, nothing covering the picture](docs/images/phone.png)

**Five things worth knowing**

- **Mix it up.** Follow light attacks with a heavy one at any point. Variety raises your style rank and your score.
- **Directions count.** Up or down with heavy is a low kick. Straight out of a dash, light is a stepping elbow and heavy is a flying knee.
- **Grab.** Keep walking into someone to take hold. Light for knees, heavy and a direction to throw them into their friends.
- **Watch for the glint.** A flash over someone's head means a big swing. Dash through it as it lands and your next hit is a certain critical.
- **Leave the red line.** That is a gunman's aim. Step up or down the street and he misses.

## Run it yourself

You need [Node.js](https://nodejs.org) 20.19 or newer.

```bash
npm ci
npm run dev        # play while you edit
npm run build      # the finished site, in dist/
npm run preview    # try the finished site
```

## How it is put together

| Folder | What is in it |
|---|---|
| `src/sim/` | The game itself: fighting, enemies, bosses, stage flow. No graphics, so tests can play it at full speed |
| `src/data/` | The numbers you would tune: moves, enemies, waves, prop positions, the hero's look |
| `src/view/` | Phaser scenes that draw what the simulation says |
| `src/ui/` | Menus, touch controls, saved settings |
| `src/audio/` | Playback, and the switch to boss music |
| `tools/` | The scripts that make every sprite, backdrop and sound, plus the playtest robots |
| `assets/` | The paintings the scenery is reduced from, and the approved copies of what ships |
| `docs/` | [Design brief](docs/design-brief.md), [playtest notes](docs/playtest-notes.md), [asset manifest](docs/asset-manifest.json) and the [master prompt](docs/master-prompt.md) |

To change how the game feels, start with `src/data/moves.ts` and `src/data/stages.ts`.

## Checks

```bash
npm run check      # types, rules, and whole stages played without a screen
npm run soak       # 810 stages at top speed, looking for a fight that cannot end
npm run balance    # how two very different players get on
```

With `npm run preview` running, `node tools/qa/playthrough.mjs` plays from the title to the ending in a real browser with real key presses. Add `--touch` for thumbs. `node tools/qa/layout.mjs` checks the picture and the controls on eight screen shapes, including turning the phone mid-fight.

Every push to `main` runs the checks, builds the site and publishes it.

## Remake the art and sound

```bash
npm run art              # everything
npm run art -- audio     # or one part: sprites, scenery, ui, audio
```

This needs Python 3.11+, gcc and ffmpeg. Fighters are 3D rigs posed in code and reduced to pixels. Landmarks, portraits and the title are AI-generated paintings reduced the same way. The music and all 64 sound effects are synthesised.

## Putting it on a phone as an app

The build uses only relative paths, so [Capacitor](https://capacitorjs.com/docs/getting-started) can wrap `dist/` as it is:

```bash
npm i @capacitor/core && npm i -D @capacitor/cli
npx cap init "Broad Street" com.example.broadstreet --web-dir dist
npm i @capacitor/android && npx cap add android
npm run build && npx cap sync
```

This step is prepared for, not done: no app has been built or tested yet.

## Credits

Built with [Phaser](https://phaser.io). The skills in `.agents/skills/` come from [Awesome GameDev Agent Skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) (Apache-2.0) and [Agent Sprite Forge](https://github.com/0x0funky/agent-sprite-forge) (MIT), and their licences are in `.agents/licenses/`. Lettering is Jersey and Silkscreen under the SIL Open Font Licence. Full notices are in [`public/licences.txt`](public/licences.txt).

A work of fiction. It is not connected with any business, building owner or artist whose landmark inspired it.
