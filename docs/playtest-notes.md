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

## What has not been tested

- **Nobody has heard it.** Levels and loops were measured and an automated listener reviewed it. That is encouraging, not proof.
- **No physical phone.** Touch was tested with an emulated screen and real touch events.
- **Speed on real graphics hardware.** The test machine has no graphics card and still ran at about 50 ticks a second, so a normal phone or laptop should hold 60. Should, not does.
- **Real players.** Two bots cannot say whether it is fun.
