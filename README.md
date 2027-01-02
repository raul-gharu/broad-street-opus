# Broad Street

A beat 'em up set in Birmingham. One man in a cream suit walks from Handsworth Park to Broad Street in a single night, looking for the man his sister married at noon. The suit does not survive.

**[Play it in your browser](https://raul-gharu.github.io/broad-street-opus/)** on a computer or a phone. Nothing to install.

![The title screen: Ellis on Broad Street at night, his cream suit torn and a tram coming up behind him](docs/images/title.png)

| Handsworth Park | The Bullring | Digbeth |
|---|---|---|
| ![A fight at the bandstand at sunset](docs/images/park.png) | ![A fight in the rain in front of Selfridges](docs/images/bullring.png) | ![A fight at night outside the Custard Factory](docs/images/digbeth.png) |
| **Erdington** | **Ladypool Road** | **Broad Street** |
| ![A fight in the fog outside St Barnabas](docs/images/erdington.png) | ![A fight under the neon on Ladypool Road](docs/images/ladypool.png) | ![The last fight, in a storm in Centenary Square](docs/images/broad.png) |

Six stages, six bosses, and a tram that will not stop for you.

The suit keeps score. It starts each stage spotless and gets worse with every blow, on the street and in the portrait.

![Ellis's portrait in four states: pristine, marked, bloodied and ruined](docs/images/suit.png)

## The story

It is told in text messages while you walk, and face to face with each boss before the fight. Nothing else ever stops you. Any conversation can be skipped with one button, and **Options > Dialogue** turns the lot off.

![Ellis and a boss talk before the fight](docs/images/talk.png)

How it was written, and where the real Birmingham in it comes from, is in [the story notes](docs/story.md). They give the ending away.

## On Roblox, and in Fortnite

![Three players in one fight at the gates of Handsworth Park, in the Roblox version](docs/images/roblox-friends.png)

**Roblox:** the whole game is there, rebuilt in 3D, with up to four friends in one fight. It is one file to open in Roblox Studio and publish. [How to do that](roblox/README.md).

**Fortnite:** not built. [The guide](docs/fortnite.md) explains what carries over, what has to be made again, and the order to do it in.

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
| Next line, when people talk | Enter or an attack | Tap | A or an attack |
| Pause | P or Esc | Pause button | Start |
| Full screen | F | Button at the top | |
| Sound on or off | M | Button at the top | |

Touch controls appear by themselves on a phone. **Options > Touch controls** turns them on or off anywhere.

![Playing on a phone: a thumbstick on the left, six buttons on the right, nothing covering the picture](docs/images/phone.png)

**On an iPhone**, Safari does not let a web page go full screen, so the button explains the way round it: in the Share menu choose **Add to Home Screen**, then open the game from its icon.

**Six things worth knowing**

- **Mix it up.** Follow light attacks with a heavy one at any point. Variety raises your style rank and your score.
- **Directions count.** Up or down with heavy is a low kick. Straight out of a dash, light is a stepping elbow and heavy is a flying knee.
- **Grab.** Keep walking into someone to take hold. Light for knees, heavy and a direction to throw them into their friends.
- **Watch for the glint.** A flash over someone's head means a big swing. Dash through it as it lands and your next hit is a certain critical.
- **Leave anything marked on the ground.** A red line is a gunman's aim. A lit patch of road is about to be hit by something. Step up or down the street and it misses.
- **Mind the tram.** On Broad Street the back of the road is a tram line. It rings first. It hurts them as much as it hurts you.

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
| `src/data/` | The numbers you would tune: moves, enemies, waves, prop positions, the hero's look. Also the whole script, in `story.ts` |
| `src/view/` | Phaser scenes that draw what the simulation says |
| `src/ui/` | Menus, conversations, touch controls, full screen, saved settings |
| `src/audio/` | Playback, and the switch to boss music |
| `tools/` | The scripts that make every sprite, backdrop and sound, plus the playtest robots |
| `assets/` | The paintings the scenery is reduced from, and the approved copies of what ships |
| `roblox/` | The Roblox version: [the place file and its guide](roblox/README.md), and everything that makes it. Its rules are converted from `src/sim/`, not written again |
| `docs/` | [Design brief](docs/design-brief.md), [story notes](docs/story.md), [playtest notes](docs/playtest-notes.md), [Fortnite guide](docs/fortnite.md), [asset manifest](docs/asset-manifest.json) and the [master prompt](docs/master-prompt.md) |

To change how the game feels, start with `src/data/moves.ts` and `src/data/stages.ts`. To change what people say, `src/data/story.ts`.

## Checks

```bash
npm run check      # types, rules, and whole stages played without a screen
npm run soak       # 864 stages at top speed, looking for a fight that cannot end
npm run balance    # how two very different players get on
```

With `npm run preview` running:

| Script | What it does |
|---|---|
| `node tools/qa/playthrough.mjs` | Plays from the title to the ending in a real browser with real key presses. Add `--touch` for thumbs |
| `node tools/qa/layout.mjs` | Checks the picture and the controls on eight screen shapes, including turning the phone mid-fight |
| `node tools/qa/lines.mjs` | Lays out every line of the script at seven screen sizes and looks for words that spill |
| `node tools/qa/menus.mjs` | Opens every menu and measures it |
| `node tools/qa/zoom.mjs` | Tries to make the page zoom by accident, with real fingers |

Every push to `main` runs the checks, builds the site and publishes it.

## Remake the art and sound

```bash
npm run art              # everything
npm run art -- audio     # or one part: sprites, scenery, ui, audio
```

This needs Python 3.11+, gcc and ffmpeg. Fighters are 3D rigs posed in code and reduced to pixels. Landmarks, portraits and the title are AI-generated paintings reduced the same way. The music and all 83 sound effects are synthesised.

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

Built with [Phaser](https://phaser.io). The skills in `.agents/skills/` come from [Awesome GameDev Agent Skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) (Apache-2.0) and [Agent Sprite Forge](https://github.com/0x0funky/agent-sprite-forge) (MIT), and their licences are in `.agents/licenses/`. Lettering is Jersey and Silkscreen under the SIL Open Font Licence. Street layouts use map data from OpenStreetMap contributors, under the Open Database Licence. Full notices are in [`public/licences.txt`](public/licences.txt).

A work of fiction. Everybody in it is made up, and so is every shop and club. It is not connected with any business, building owner or artist whose landmark inspired it.
