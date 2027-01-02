# Playtest notes

How the game was tested before release, what that found, and what it could not tell us.

## How it was played

| Kind of test | What it does |
|---|---|
| **Rules** (`npm run check`) | 353 checks on combat, bosses, waves, shared fights, the script, saves, screen layout, floating words and assets |
| **Robots without a screen** (`npm run soak`, `npm run balance`) | Two bots with very different habits play whole stages at top speed. The masher walks in swinging. The skilled one dodges, grabs and mixes arts |
| **Real browser, real input** (`tools/qa/playthrough.mjs`) | Presses real keys or thumbs from the title to the ending, taking a picture every few seconds and measuring whether any lettering lands on other lettering. The pictures were then looked at |
| **Screen shapes** (`tools/qa/layout.mjs`) | Starts a fight on eight phone and tablet shapes, turns the phone and back, and measures that nothing overlaps |
| **The script** (`tools/qa/lines.mjs`) | Lays out every line anybody says at seven screen sizes, and measures that it fits, stays readable and covers nobody's face |
| **Menus** (`tools/qa/menus.mjs`) | Opens every menu by keyboard and by touch at four sizes |
| **The Roblox version** | See [below](#the-roblox-version) |

## Start to finish

From the title screen to the ending, all six stages in one sitting, with no errors and no missing files. The player was a simple script, so a careful person should need fewer continues.

| How | Handsworth Park | The Bullring | Digbeth | Erdington | Ladypool Road | Broad Street |
|---|---|---|---|---|---|---|
| Keyboard, 1280 x 720 | 124 s, 1 continue | 142 s, 0 | 133 s, 1 | 144 s, 0 | 171 s, 3 | 223 s, 1 |
| Touch only, 844 x 390 | 175 s, 2 | 267 s, 3 | 250 s, 7 | 197 s, 2 | 284 s, 4 | 552 s, 12 |

The keyboard run showed 38 lines of dialogue and 314 floating words, none of them on top of other lettering.

The touch run is an older one, from before the last round of changes to how hard the enemies hit. It took far more knocks, above all on Broad Street. Its script was slow to react, partly because the test machine was busy with other work at the time, so read it as proof that the game can be finished with thumbs alone, not as a measure of how hard that is. Continuing is free and keeps your place.

## What the robots say about difficulty

On Normal, 12 runs of each stage. Both bots always finish; the difference is how battered they get. Broad Street is meant to be the longest and the hardest, and it is.

| Stage | Masher: time, times knocked down | Skilled: time, times knocked down |
|---|---|---|
| Handsworth Park | 136 s, 2.0 | 89 s, 0 |
| The Bullring | 193 s, 3.3 | 119 s, 0.3 |
| Digbeth | 185 s, 4.3 | 117 s, 0.6 |
| Erdington | 162 s, 1.8 | 119 s, 0 |
| Ladypool Road | 179 s, 2.8 | 136 s, 0.6 |
| Broad Street | 284 s, 4.5 | 185 s, 0 |

Across Easy, Normal and Hard, 864 full stages ended with none stuck.

## The Roblox version

**It has not been opened in Roblox Studio, or played on Roblox.** Studio does not run where this was made. It was played in [rustudio](https://github.com/rustudio-org/rustudio), an independent program that opens Roblox places. That program could not download Roblox's sounds, so this version has not been heard at all.

| Question | How it was asked | Answer |
|---|---|---|
| Does it look the same? | All 31 parts of the six streets photographed in both, standing in the same spot, and the two pictures subtracted. The menus, messages, boss conversations and the ending were compared by eye | About 1% to 2% apart, mostly lamps, drifting leaves and rain |
| Are the rules the same? | 72 whole fights played in both languages: six streets, two bots, two starting points, three difficulties | The same length, and everybody in the same place with the same health and pose at every step, in all 72 |
| Can it be finished? | Bots went from the title to the ending through all six streets, with the talking on: a careful one on Normal, and one that walks in swinging on Hard | Yes, no errors. The careful one was knocked down twice, the other 32 times |
| Do shared fights work? | Three bots on two streets and the ending, one of them joining late; before that, the host leaving mid-fight | Yes, no errors, and nobody was left behind |
| Does it fit a phone? | Copies of an iPhone 14 and an iPad, and windows from 1096 x 640 to 1920 x 1080. The phone was pressed with pretend thumbs, and the thumb controls were switched off and on in mid-fight | Everything fits, and the stick, the buttons and every page work |
| Will the pictures upload? | The uploader was run against a stand-in for Roblox that failed on purpose at the seventh picture, and then again with every colour slightly damaged on the way back | It carried on from the seventh. All 60 arrived unchanged, and the damaged ones still looked right |
| What if Roblox refuses to draw them? | Switched off on purpose | It says so, and says which setting to turn on |

## Faults found by playing, and fixed

- **The picture was cut off on phones.** When the thumb controls appeared, the game kept its old size, so the health bars and one edge were lost. Turning the phone had the same fault. It now measures the space first.
- **Pause opened and closed in one press.** Escape reached both the game and the menu.
- **The pistol could be picked up a fight early.** It now lies out of reach until the fight before it is over.
- **Fighters could be sliced in half by the edge of the screen.** They now stop short of it, and enemies no longer walk on the spot against it.
- **Focus and low health drowned the picture.** Both tints covered most of the Bullring's blue. They now stay at the rim.
- **Words landed on words.** "Perfect dodge", "Open", GO and damage numbers could cover the move name or each other. A first fix only handled short names, which playing the published site showed. The counter now takes two short lines instead of one long one, and every floating word looks for clear space before it appears.
- **Bosses:** Magpie's dash and counter hit too hard for a first meeting, and were eased.
- **Story text:** a boss's shout was cut short by the end of its strip, and the first message of a stage arrived on top of the stage's name. Shouts now stretch to fit, and messages wait their turn.
- **Messages covered the fight on upright phones.** The picture is small when a phone is held upright, so they now sit above or below it.
- **The results card was taller than a phone.** It is now compact enough to fit every size tried.
- **Reflections faded the wrong way.** On wet ground they were faint at the feet and strong further down. Putting the browser and Roblox pictures side by side showed it.
- **Down skipped a row on the Stages page.** The last three streets could only be reached by going right.
- **Sound:** gunshots were thin, drums were buried, and one boss roar was funny when it should not have been.

## Speed: a correction

An earlier version of these notes said the game ran at "about 50 ticks a second", so a normal device should hold 60. That was wrong. It measured the game's clock, which keeps its own time, and not the pictures being drawn. Counted properly, on a test machine with no graphics card at 1280x720, it drew 6 to 9 pictures a second.

An empty screen on the same machine draws only about 40, so most of that is the machine. The rest was the size of the picture. The game now measures itself: if it cannot draw about 44 pictures a second it draws a smaller picture and lets the browser enlarge it, which looks almost the same because the art is pixels to begin with. If that does not help, because a phone is saving its battery and caps every page at 30, it puts the detail back. On the same machine that gives 27 to 32 in the first three stages. The last three are busier and gave 13 to 23.

## Phones zooming in

Players said phones zoomed in by mistake. `node tools/qa/zoom.mjs` uses real touch events to spread fingers, pinch with both thumbs and double-tap, 32 times on four different screens. A plain web page zooms under the same test, so the test can see it happen. In this game, in Chromium, none of them did, and neither did any of the 24 tried before the fix. iPhones follow their own rules and ignore some of the usual ones, so the page now also refuses Safari's own pinch events, double taps and the long-press magnifier. **That part has not been tried on a real iPhone.**

## What has not been tested

- **Nobody has heard it.** Levels and loops were measured and an automated listener reviewed it. That is encouraging, not proof.
- **No physical phone.** Touch was tested with an emulated screen and real touch events.
- **Speed on real graphics hardware.** See "Speed" above. Nothing here was measured on a real graphics card or phone.
- **Real players.** Two bots cannot say whether it is fun.
- **Roblox itself.** See [above](#the-roblox-version). Studio, a live Roblox server, a real phone and the sound all still need a person.
