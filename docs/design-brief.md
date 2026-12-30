# Broad Street: design brief

A belt-scrolling beat 'em up in the browser. One man in a cream suit walks from Handsworth Park to Digbeth in a single evening, and the suit does not survive.

## What it has to feel like

1. **Every hit lands.** Blows stop time for a moment, shake the street and leave a mark. The freeze, the shake and the sound are all bigger for a harder blow.
2. **Read, then act.** Nothing big arrives unannounced: a glint over the head, a red line on the ground, a marked lane. The answer is always a step or a dash away.
3. **Variety pays.** Chains branch between three martial arts. Repeating yourself stops scoring; mixing it up raises the style rank, fills Focus and multiplies the score.
4. **You know where you are.** Each stage has its own light, weather and landmarks, and somebody from Birmingham should name all three from a screenshot.

## The loop

Walk, get locked in, clear the waves, follow GO. Three fights with fists, one with a gun, then the boss. A stage takes two to four minutes.

| | Stage 1: Handsworth Park | Stage 2: The Bullring | Stage 3: Digbeth |
|---|---|---|---|
| Light | Late golden hour: amber, Victorian green, terracotta | Rainy dusk: cobalt, silver, warm stone, wet indigo | Midnight: blue brick, sodium orange, mural neon |
| Landmarks | Grove Lane gates, fountain canopy, boating lake, boathouse, bandstand | Bronze bull, West Mall, Rotunda, SkyPlane, Nelson, St Martin's, Selfridges | Bordesley Viaduct and its train, canal bridge, Floodgate Street and Gibb Street murals, Custard Factory |
| Breaks | Benches, bins, crates | Café tables, bollards, city bins, market crates | Oil drums, pallets, brewery crates, alley bins |
| Boss | **Anvil**: bull charge, leaping ground slam | **Magpie**: marked dashes, counter-stance, cross-slash | **Sable**: burst fire, evasive rolls, close-quarters strings |
| Lesson | Chains, grabs, dodging | Reading stances, crowds | Leaving sight lines, everything at once |

## The hero

Ellis: lean, slicked-back hair, a scar through the brow, cream suit, dark shirt, loose tie.

The suit has four states: pristine, marked, bloodied, ruined. Landing blows marks it a little and taking them marks it a lot. The sprite, the portrait and the badge change together, and each stage starts clean. His look is data (`src/data/hero.ts`), so a customisation screen can be added without touching the game.

## Fighting

| Art | Moves | Where they sit |
|---|---|---|
| Kickboxing | jab, cross, hook, launching uppercut | the light chain |
| Muay Thai | stepping elbow, low kick, flying knee, clinch knees | close in, off a dash, and in a hold |
| Taekwondo | roundhouse, spinning back kick, flying side kick | heavy button, chain endings and jumps |
| Gun-fu | double tap, two-shot close-range finish, thrown empty pistol | only when armed |

- A press is remembered for 150 ms, so chains do not demand perfect timing.
- **Dash** is safe for its first 0.2 seconds. Going through a blow as it lands slows time and makes the next strike a certain critical.
- **Focus** fills from landed blows, faster on a streak. Spent, it gives seven seconds of extra damage, extra criticals and extra speed.
- **Grabs**: walk into someone. Light for up to three knees, heavy to throw them, ideally into somebody else.
- **The pistol** lies on the way into one fight per stage, out of reach until the fight before is over. When it is empty he throws it and goes back to his hands.

The numbers live in `src/sim/rules.ts` and `src/data/`, and nowhere else.

## Enemies

Each enemy scores what it could do right now and takes the best option, and only a few may attack at once (one on Easy, two on Normal, three on Hard, plus one in Digbeth). A crowd surrounds you without piling on.

| | Job | Answer |
|---|---|---|
| Brawler | Walks in, jabs, winds up a big swing | Interrupt him |
| Striker | Fast, leaps in from range | Dash as she lands |
| Enforcer | Armoured during a slow, heavy swing | Heavy blows, throws |
| Gunman | Keeps away, tracks, locks, fires | Step off the line |

## Choices made along the way

- **Fight on a floor band, not a line.** Every blow and bullet checks reach, height and lane separately, so stepping up or down the street is always a real answer.
- **Rules first, pictures second.** The whole game runs without a screen. That is what lets tests play it from start to finish.
- **Continues are cheap.** Getting up costs score and grade, never progress. It is a demo; people should see all three stages.
- **The wind-up is the difficulty setting that matters.** Harder modes add attackers and shorten rests. They never hide a warning.
- **No story screens.** A name card, a boss card and an ending line.

## What is real and what has moved

The order of each walk was checked against OpenStreetMap, and the park against its Historic England entry. The pictures are original paintings of the kind of place, not copies of photographs or map imagery.

- **Handsworth Park.** You enter by the Grove Lane gates on the west side and head east past the cast-iron fountain canopy, as you would in life ([Historic England, list entry 1001473](https://historicengland.org.uk/listing/the-list/list-entry/1001473?section=overview)). One cheat: the real [bandstand](https://www.openstreetmap.org/way/136487443) comes before the [boathouse](https://www.openstreetmap.org/way/136487440) and the boating lake. Here it comes last, because it makes the best arena.
- **The Bullring.** The walk drops from the [Rotunda](https://www.openstreetmap.org/way/72875377) end to St Martin's Square, where [Selfridges](https://www.openstreetmap.org/relation/6102172) and [St Martin's](https://www.openstreetmap.org/way/72877220) really do face each other. Distances are squeezed so every landmark gets its own fight.
- **Digbeth.** Under the [Bordesley Viaduct](https://www.openstreetmap.org/way/196868031), along Floodgate Street, round to Gibb Street and into the [Custard Factory](https://www.openstreetmap.org/relation/333915). The canal bridge has been brought a few streets closer than the [Digbeth Branch](https://www.openstreetmap.org/relation/3878919) really is. The two murals are invented.

Map data is from OpenStreetMap contributors, under the Open Database Licence.
