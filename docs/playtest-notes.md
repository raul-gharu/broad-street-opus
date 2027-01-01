# Playtest notes

How the game was tested before release, what that found, and what it could not tell us.

## How it was played

| Kind of test | What it does |
|---|---|
| **Rules** (`npm run check`) | 194 checks on combat, bosses, waves, saves, screen layout, floating words and assets |
| **Robots without a screen** (`npm run soak`, `npm run balance`) | Two bots with very different habits play whole stages at top speed. The masher walks in swinging. The skilled one dodges, grabs and mixes arts |
| **Real browser, real input** (`tools/qa/playthrough.mjs`) | Presses real keys or thumbs from the title to the ending, taking a picture every few seconds and measuring whether any lettering lands on other lettering. Every picture was looked at |
| **Screen shapes** (`tools/qa/layout.mjs`) | Starts a fight on eight phone and tablet shapes, turns the phone and back, and measures that nothing overlaps |
| **Menus** (`tools/qa/menus.mjs`) | Opens every menu by keyboard and by touch at three sizes |

## The published site, start to finish

Both runs went from the title screen to the ending at the public address, with no errors and no missing files. The player was a simple script, so a careful person should need fewer continues.

| How | Handsworth Park | The Bullring | Digbeth |
|---|---|---|---|
| Keyboard, 1280 x 720 | 113 s, 1 continue | 160 s, 1 continue | 143 s, 1 continue |
| Touch only, 844 x 390 | 130 s, 2 continues | 237 s, 3 continues | 228 s, 5 continues |

The keyboard run is what exposed the overlapping words described below. After the fix, all three stages were replayed by keyboard on a local build. The touch run is on the fixed, published version: 117 floating words, none on top of other lettering.

## What the robots say about difficulty

On Normal, 12 runs of each stage. Both bots always finish; the difference is how battered they get.

| Stage | Masher: time, times knocked down | Skilled: time, times knocked down |
|---|---|---|
| Handsworth Park | 131 s, 1.7 | 90 s, 0 |
| The Bullring | 180 s, 2.8 | 115 s, 0.3 |
| Digbeth | 170 s, 3.1 | 119 s, 0.6 |

Across Easy, Normal and Hard, 810 full stages ended with none stuck.

## Faults found by playing, and fixed

- **The picture was cut off on phones.** When the thumb controls appeared, the game kept its old size, so the health bars and one edge were lost. Turning the phone had the same fault. It now measures the space first.
- **Pause opened and closed in one press.** Escape reached both the game and the menu.
- **The pistol could be picked up a fight early.** It now lies out of reach until the fight before it is over.
- **Fighters could be sliced in half by the edge of the screen.** They now stop short of it, and enemies no longer walk on the spot against it.
- **Focus and low health drowned the picture.** Both tints covered most of the Bullring's blue. They now stay at the rim.
- **Words landed on words.** "Perfect dodge", "Open", GO and damage numbers could cover the move name or each other. A first fix only handled short names, which playing the published site showed. The counter now takes two short lines instead of one long one, and every floating word looks for clear space before it appears.
- **Bosses:** Magpie's dash and counter hit too hard for a first meeting, and were eased.
- **Sound:** gunshots were thin, drums were buried, and one boss roar was funny when it should not have been.

## Speed: a correction

An earlier version of these notes said the game ran at "about 50 ticks a second", so a normal device should hold 60. That was wrong. It measured the game's clock, which keeps its own time, and not the pictures being drawn. Counted properly, on a test machine with no graphics card at 1280x720, it drew 6 to 9 pictures a second.

An empty screen on the same machine draws only about 40, so most of that is the machine. The rest was the size of the picture. The game now measures itself: if it cannot draw about 44 pictures a second it draws a smaller picture and lets the browser enlarge it, which looks almost the same because the art is pixels to begin with. If that does not help, because a phone is saving its battery and caps every page at 30, it puts the detail back. On the same machine that gives 27 to 32.

## Phones zooming in

Players said phones zoomed in by mistake. `node tools/qa/zoom.mjs` uses real touch events to spread fingers, pinch with both thumbs and double-tap in 24 places. A plain web page zooms under the same test, so the test can see it happen. In this game none of the 24 did, before or after the fix, in Chromium. iPhones follow their own rules and ignore some of the usual ones, so the page now also refuses Safari's own pinch events, double taps and the long-press magnifier. **That part has not been tried on a real iPhone.**

## What has not been tested

- **Nobody has heard it.** Levels and loops were measured and an automated listener reviewed it. That is encouraging, not proof.
- **No physical phone.** Touch was tested with an emulated screen and real touch events.
- **Speed on real graphics hardware.** See "Speed" below. Nothing here was measured on a real graphics card or phone.
- **Real players.** Two bots cannot say whether it is fun.
