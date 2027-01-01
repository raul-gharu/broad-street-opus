# Broad Street: design brief

A belt-scrolling beat 'em up in the browser. One man in a cream suit walks from Handsworth Park to Broad Street in a single night, and the suit does not survive.

## What it has to feel like

1. **Every hit lands.** Blows stop time for a moment, shake the street and leave a mark. The freeze, the shake and the sound are all bigger for a harder blow.
2. **Read, then act.** Nothing big arrives unannounced: a glint over the head, a red line on the ground, a marked lane. The answer is always a step or a dash away.
3. **Variety pays.** Chains branch between three martial arts. Repeating yourself stops scoring; mixing it up raises the style rank, fills Focus and multiplies the score.
4. **You know where you are.** Each stage has its own light, weather and landmarks, and somebody from Birmingham should name all six from a screenshot.
5. **The story stays out of the way.** It is there for anyone who wants it, and never takes the controls in the middle of a fight.

## The loop

Walk, get locked in, clear the waves, follow GO. Three fights with fists, one with a gun, then the boss. Broad Street has one more fight than the rest. A stage takes two to five minutes.

| | Light | Landmarks | New here | Boss |
|---|---|---|---|---|
| **1. Handsworth Park** | Late golden hour: amber, Victorian green, terracotta | Grove Lane gates, fountain canopy, boating lake, boathouse, bandstand | Chains, grabs, dodging | **Anvil**: bull charge, leaping ground slam |
| **2. The Bullring** | Rainy dusk: cobalt, silver, warm stone, wet indigo | Bronze bull, West Mall, Rotunda, SkyPlane, Nelson, St Martin's, Selfridges | Reading stances, crowds | **Magpie**: marked dashes, counter-stance, cross-slash |
| **3. Digbeth** | Midnight: blue brick, sodium orange, mural neon | Bordesley Viaduct and its train, canal bridge, two murals, Custard Factory | Leaving sight lines | **Sable**: burst fire, evasive rolls, close-quarters strings |
| **4. Erdington** | Fog at twenty past one: sea green, cold stone, one warm window | The flyover, Six Ways, the High Street, the library, St Barnabas | Fiends, who have no patience and do not stop for pain | **Gauntlet**: splits the road, grabs, punishes anyone who keeps hitting his guard |
| **5. Ladypool Road** | After the rain: magenta, turquoise and gold on black | Gables, an old picture house, sweet shops, a balti house, the school with no tower | Everybody quick, and slates coming off the roofs | **Tempest**: a wind that drags you in, a spin, falling tiles |
| **6. Broad Street** | A storm at half past three: purple cloud, brass, every sign lit | Five Ways, the strip, the old chapel, the tram stop, Symphony Hall, Centenary Square | Trams, and everyone you have met so far at once | **The Alderman**: three fights in one, and he owns the lights |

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
- **Anything that falls, splits or runs on rails is marked first.** The patch of road lights up, or the bell rings, and there is always a lane that is safe. It hurts enemies too.

The numbers live in `src/sim/rules.ts` and `src/data/`, and nowhere else.

## Enemies

Each enemy scores what it could do right now and takes the best option, and only a few may attack at once (one on Easy, two on Normal, three on Hard, and one more from Digbeth on). A crowd surrounds you without piling on.

| | Job | Answer |
|---|---|---|
| Brawler | Walks in, jabs, winds up a big swing | Interrupt him |
| Striker | Fast, leaps in from range | Dash as she lands |
| Enforcer | Armoured during a slow, heavy swing | Heavy blows, throws |
| Gunman | Keeps away, tracks, locks, fires | Step off the line |
| Fiend | Sprints in, flails, headbutts, leaps, and never backs off | He is light. Hit first, or throw him |

## Choices made along the way

- **Fight on a floor band, not a line.** Every blow and bullet checks reach, height and lane separately, so stepping up or down the street is always a real answer.
- **Rules first, pictures second.** The whole game runs without a screen. That is what lets tests play it from start to finish.
- **Continues are cheap.** Getting up costs score and grade, never progress. People should see all six stages.
- **The wind-up is the difficulty setting that matters.** Harder modes add attackers and shorten rests. They never hide a warning.
- **The story is a layer on top.** The fighting does not know it exists. Turn dialogue off and the same game is left, minute for minute. See [the story notes](story.md).
- **The last street is the biggest.** Broad Street is a fifth longer, has the longest fights, the tram, the storm, and a boss who changes twice.

## What is real and what has moved

The order of each walk was checked against OpenStreetMap, and the park against its Historic England entry. The pictures are original paintings of the kind of place, not copies of photographs or map imagery.

- **Handsworth Park.** You enter by the Grove Lane gates on the west side and head east past the cast-iron fountain canopy, as you would in life ([Historic England, list entry 1001473](https://historicengland.org.uk/listing/the-list/list-entry/1001473?section=overview)). One cheat: the real [bandstand](https://www.openstreetmap.org/way/136487443) comes before the [boathouse](https://www.openstreetmap.org/way/136487440) and the boating lake. Here it comes last, because it makes the best arena.
- **The Bullring.** The walk drops from the [Rotunda](https://www.openstreetmap.org/way/72875377) end to St Martin's Square, where [Selfridges](https://www.openstreetmap.org/relation/6102172) and [St Martin's](https://www.openstreetmap.org/way/72877220) really do face each other. Distances are squeezed so every landmark gets its own fight.
- **Digbeth.** Under the [Bordesley Viaduct](https://www.openstreetmap.org/way/196868031), along Floodgate Street, round to Gibb Street and into the [Custard Factory](https://www.openstreetmap.org/relation/333915). The canal bridge has been brought a few streets closer than the [Digbeth Branch](https://www.openstreetmap.org/relation/3878919) really is. The two murals are invented.

- **Erdington.** The [library](https://www.openstreetmap.org/way/103052917) and [St Barnabas](https://www.openstreetmap.org/way/102828224) both really stand on the High Street, with [Six Ways](https://www.openstreetmap.org/way/624274546) at the end of it. Two cheats: in life you pass the church before the library, and it comes last here because a churchyard makes the best arena. The flyover belongs to [Gravelly Hill](https://www.openstreetmap.org/node/206367), a mile down the road. The church was [gutted by fire in 2007 and rebuilt by 2012](https://en.wikipedia.org/wiki/St_Barnabas'_Church,_Erdington); it is shown as it stands now, with the modern hall beside it.
- **Ladypool Road.** You walk north, towards the Stratford Road, and finish at [Ladypool Primary School](https://www.openstreetmap.org/way/47915031), which really did [lose its tower](https://en.wikipedia.org/wiki/Ladypool_Primary_School) to the tornado of 2005. The map shows 36 clothes shops, 11 restaurants and 10 jewellers on that stretch, so that is the mix on screen. Every shop name is invented.
- **Broad Street.** From Five Ways to [Centenary Square](https://www.openstreetmap.org/relation/3175447), the way the tram goes. The club in [a chapel built in 1848](https://www.openstreetmap.org/way/32005713) is real; its name here is not. One cheat: the [tram stop](https://www.openstreetmap.org/node/9097748901) should come just before the chapel, not just after.

Map data is from OpenStreetMap contributors, under the Open Database Licence.
