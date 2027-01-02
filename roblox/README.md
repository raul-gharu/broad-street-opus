# Broad Street on Roblox

The browser game, inside Roblox: the same pictures, the same six streets and bosses, the same story and the same controls. It is one file, [`Broad Street.rbxl`](<Broad Street.rbxl>).

![The same moment on Ladypool Road in Roblox and in a browser](../docs/images/roblox-same.png)

## Play it on your own computer

1. Download Roblox Studio from [create.roblox.com](https://create.roblox.com) and sign in. It is free.
2. Open `Broad Street.rbxl`. Double-clicking it works, or use **File > Open from File** in Studio.
3. Press **F5**, or the Play button at the top. Wait a few seconds for the title screen.

For a bigger picture, close the panels around the edge.

To see it as a phone would, use Studio's [Device Simulator](https://create.roblox.com/docs/studio/device-simulator). It is still a beta: open **File > Beta Features**, turn on **New Device Simulator** and restart Studio. A bar above the picture then lets you choose a phone.

Studio will print *Results are not being saved here*. That is expected until you publish.

## Put it on Roblox

**1. Give Roblox the pictures.** The artwork travels inside the file, which is fine for playing it yourself. For other people, Roblox [wants pictures uploaded](https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293) so that it can check them. One line does all 60:

- Open the file in Studio, and do not press Play.
- Press **Ctrl** and **9** for the Command Bar, paste this, and press **Enter**:

  ```lua
  require(game.ServerStorage.UploadPictures)()
  ```

- The Output window (in the **Window** menu) counts to 60 and says when it has finished. If it stops early, run the same line again and it carries on.
- It ends with one long line. **Save that line.** A new version of the game can use it to skip this step.

**2. Publish it.** Choose **File > Publish**, give it a name, a description and a picture, and press **Save**. Only [you can see it](https://create.roblox.com/docs/production/publishing/publish-games-and-places) for now.

**3. Let it colour the pictures.** Each street puts its own colours on the same artwork, and Roblox [turns that off in published games](https://create.roblox.com/docs/reference/engine/classes/EditableImage) unless you say otherwise. In Studio open **Experience Settings > Security** and turn on **Allow Mesh / Image APIs**. If you forget, the title screen reminds you, and nobody else.

**4. Set how many people share a server.** Open your game on the [Creator Dashboard](https://create.roblox.com/dashboard/creations), go to **Configurations > Places**, choose the place, then **Access**, and change **Maximum Visitor Count**. Eight is a good start, because that is two full groups of friends.

**5. Let some friends try it.** **File > Invite early testers** lets you choose [up to ten people](https://create.roblox.com/docs/production/publishing/publish-games-and-places). Roblox will ask you to check your age.

**6. Open it to everybody.** Choose **File > Publish** again and press **Continue**. Roblox asks whether the game has age-restricted content. **The answer should be No.** That question is about graphic violence, heavy realistic blood, alcohol, gambling and strong language. This game has fist fights and a little blood, which Roblox's [own table](https://create.roblox.com/docs/production/promotion/content-maturity) puts one step below. The answer goes in under your name, so play it through first and change it if you disagree. Roblox has the last word, and the two things it is likeliest to ask about are the blood and the row of clubs on Broad Street, where nothing to drink is shown or named.

That reaches players [aged 16 and over](https://create.roblox.com/docs/production/publishing/publish-games-and-places). For players from 9 to 15, Roblox [also wants](https://create.roblox.com/docs/production/publishing/kids-and-select):

- your ID checked, and two-step sign-in turned on
- a 1,000 Robux fee, which you can get back, or two months of Roblox Plus or Premium
- a hundred plays by keen players aged 16 or over within sixty days
- the full questionnaire about what is in the game. Be straight about the blood: it is pixels, but it is red and it stains his suit, and Roblox counts that as realistic. A light amount still allows players from 9

## Changing something later

Open the new file, choose **File > Publish As**, click your game, choose its start place and press **Overwrite**. Everybody keeps their scores, because those are kept by Roblox and not in the file.

Whoever makes the new file should put the long line from step 1 in `roblox/pictures.json` first. Then only artwork that has changed needs uploading again.

## Before you open it to everybody

- **Try it in Roblox Studio.** It was built and tested in [rustudio](https://github.com/rustudio-org/rustudio), an independent program that plays Roblox places, because Studio does not run where this was made. The two should agree, but that is a *should*.
- **Listen to it.** The music and sound effects come from Roblox's own free library and were chosen by name and description. Nobody has heard them in the game. To change one, find it in Studio under **StarterPlayer > StarterPlayerScripts > Client > Sounds** and swap its number for another from the Toolbox.
- **Try it on a real phone.** It was tested on copies of phone screens, not on phones. On a phone with little memory Roblox may soften the pictures a little.

## Controls

The same as in the browser.

| | Keyboard | Phone | Gamepad |
|---|---|---|---|
| Move | WASD or arrows | Left thumbstick | Left stick or D-pad |
| Light attack | J or Z | Light | X |
| Heavy kick | K or X | Heavy | Y |
| Jump | Space | Jump | A |
| Dash | Shift | Dash | B |
| Shoot, when armed | L or C | Shoot | RT or RB |
| Focus, when the gauge is full | E or Q | Focus | LT or LB |
| Next line, when people talk | Enter or an attack | Tap | A or an attack |
| Pause | P | Pause button | View |
| Sound on or off | M | Button at the top | |
| Full screen | F11 | Always | |

Roblox keeps Escape for its own menu, which also pauses a fight for one.

## Playing with friends

This part is extra. **Play with friends** on the title screen lists the fights in this server. One person starts one, up to three more join, and the host picks the street. More people means more enemies. Anybody who is knocked down gets up again when the fight moves on, and if all of you go down you get up together a few seconds later. If the host leaves, somebody else becomes the host.

![Three players in one fight](../docs/images/roblox-friends.png)

Everybody has to be in the same Roblox server. From the Roblox app, press **Join** on a friend's profile.

## What is different from the browser

The rules, the artwork, the menus and the conversations are the same code and the same pictures. These are not:

- **Sound and music** are Roblox's own, so they are not the browser's tunes.
- **Blood on the ground fades** after four seconds. In the browser it stays. Roblox limits a game with a lot of it to over-18s.
- **No drugs or drink.** Roblox [does not allow drugs](https://about.roblox.com/community-standards), and keeps drink for over-18s. "Crackhead" is "Live wire", one line of the story is different, and the cocktail bar sells mocktails.
- **Full screen is F11.** Roblox does not let a game have a button for it.
- **Lights** are laid over the street instead of added to it, so a glow can be a shade different. Street by street, the two pictures are about 1% to 2% apart.

## What it stores about people

For each player: their settings, and their best score, grade and time on each street. The record is called `player` followed by their Roblox user number, in a data store called `Players`. There are no names, messages or dates.

Players have a right to have this deleted, and Roblox sends you a message when one asks. You can have Roblox [do it for you every time](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten). Set it up once, after you publish:

1. On the Creator Dashboard open your game, then **Configurations > Data stores manager > RTBF Deletion**.
2. Choose **Create Template**, and the type **Standard Key**.
3. Enter `Players` for the data store and `player {UserId}` for the key. Type it exactly, with the space and the capital U and I.

## For programmers

| Folder | What is in it |
|---|---|
| `src/show/` | A small stand-in for Phaser, the browser game's drawing library, so that the browser's own scenes run here |
| `src/client/` | What the browser does with HTML: menus, conversations, thumb controls, lettering. Also sound, and playing with friends |
| `src/server/` | Shared fights and saved results |
| `src/shared/` | The words, the pages of artwork, and the format a shared fight is sent in |
| `src/studio/` | The picture uploader |
| `bridge/` | What the pieces above look like to TypeScript |
| `tools/` | Converts the browser's code, packs its artwork, works out the lights, and writes the place file |
| `tests/` | Checks that both languages play the same fight the same way |

Nothing is written twice. `npm run rules` converts `../src/sim/`, `../src/data/` and `../src/view/` from TypeScript to Luau, after refusing anything the two languages would disagree about. `tools/art.py` lays `../public/assets/` out again on pages small enough for Roblox. Change the browser game, run these, and the Roblox one changes with it:

```bash
npm ci && npm install --prefix roblox
python3 roblox/tools/art.py               # artwork, about a minute
npm run rules --prefix roblox             # code
lune run roblox/tools/place.luau          # writes roblox/Broad Street.rbxl
lune run roblox/tests/golden.luau normal  # the same fights in both languages, step by step
```

You need [Lune](https://github.com/lune-org/lune), and Python with the packages in `tools/requirements.txt`. In a shared fight the server plays the real one at sixty steps a second and sends each player what changed thirty times a second. Players send only which buttons are down, so there is nothing for a cheat to claim.
