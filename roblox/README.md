# Broad Street on Roblox

The whole game for Roblox: six streets, six bosses, the story, and up to four friends in one fight. It is one file, [`Broad Street.rbxl`](<Broad Street.rbxl>).

![Three players in one fight at the gates of Handsworth Park](../docs/images/roblox-friends.png)

## Play it on your own computer

1. Download Roblox Studio from [create.roblox.com](https://create.roblox.com) and sign in. It is free.
2. Open `Broad Street.rbxl`. Double-clicking it works, or use **File > Open from File** in Studio.
3. Press **F5**, or the Play button at the top. The title screen appears.

To see it as a phone would, use Studio's [Device Simulator](https://create.roblox.com/docs/studio/device-simulator). It is still a beta: open **File > Beta Features**, turn on **New Device Simulator** and restart Studio. A bar above the picture then lets you choose a phone.

Studio will print *Results are not being saved here*. That is expected until you publish.

## Put it on Roblox

1. In Studio choose **File > Publish**. Give it a name, a short description and a picture, and press **Save**. It is now on Roblox, and [only you can see it](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
2. Set how many people share a server. Open your game on the [Creator Dashboard](https://create.roblox.com/dashboard/creations), go to **Configurations > Places**, choose the place, then **Access**, and change **Maximum Visitor Count**. Eight is a good start, because that is two full groups of friends.
3. **Let some friends try it first.** **File > Invite early testers** lets you choose [up to ten people](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places). Roblox will ask you to check your age.
4. **Open it to everybody.** Choose **File > Publish** again and press **Continue**. Roblox asks whether the game has age-restricted content. It does not: no drugs, no drink, no blood, no gambling. Answer **No** and press **Publish**.

That reaches players [aged 16 and over](https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox). To reach younger players as well, Roblox also wants:

- your ID checked, and two-step sign-in turned on
- a 1,000 Robux fee, which comes back after three good months, or two months of Roblox Plus or Premium
- about a hundred keen players aged 16 or over within sixty days
- a full content rating, which Roblox's own reviewers fill in for you to check

## Before you open it to everybody

- **Listen to it.** The music and sound effects come from Roblox's own free library and were chosen by name and description. Nobody has heard them in the game. To change one, find it in Studio under **StarterPlayer > StarterPlayerScripts > Client > Sounds** and swap its number for another from the Toolbox.
- **Try it on a real phone.** It was tested on copies of phone screens, not on phones.
- **Try it in Roblox Studio.** It was built and tested in [rustudio](https://github.com/rustudio-org/rustudio), an independent program that plays Roblox places, because Studio does not run where this was made. The two should agree, but that is a *should*.

## Controls

| | Keyboard and mouse | Phone | Gamepad |
|---|---|---|---|
| Move | WASD or arrows | Left thumbstick | Left stick or D-pad |
| Light attack | J, Z or left click | Light | X |
| Heavy kick | K, X or right click | Heavy | Y |
| Jump | Space | Jump | A |
| Dash | Shift | Dash | B |
| Shoot, when armed | L or C | Shoot | RT or RB |
| Focus, when the gauge is full | E or Q | Focus | LT or LB |
| Pause | P | Pause button | View |

Roblox keeps Escape for its own menu, which also pauses a fight for one.

## Playing with friends

**Play with friends** on the title screen lists the fights in this server. One person starts one, up to three more join, and the host picks the street. More people means more enemies. Anybody who is knocked down gets up again when the fight moves on, and if all of you go down you get up together a few seconds later. If the host leaves, somebody else becomes the host.

Everybody has to be in the same Roblox server. From the Roblox app, press **Join** on a friend's profile.

## How it differs from the browser version

The rules are the same code, so a punch does the same damage in both. What is different:

- It is 3D. Ellis and everybody else are jointed figures, and the streets are built from 15,000 parts.
- **It is safe for younger players.** "Crackhead" is "Live wire", the suit gets dirty and torn instead of bloodied, and one line of the script is changed. Roblox [does not allow drugs or drink](https://about.roblox.com/community-standards) to be shown.
- The music and sound are Roblox's. Nothing was uploaded.

## What it stores about people

For each player: their settings, and their best score, grade and time on each street. The record is called `player` followed by their Roblox user number, in a data store called `Players`. There are no names, messages or dates.

Players have a right to have this deleted, and Roblox sends you a message when one asks. You can have Roblox [do it for you every time](https://create.roblox.com/docs/en-us/cloud-services/data-stores/right-to-be-forgotten). Set it up once, after you publish:

1. On the Creator Dashboard open your game, then **Configurations > Data stores manager > RTBF Deletion**.
2. Choose **Create Template**, and the type **Standard Key**.
3. Enter `Players` for the data store and `player {UserId}` for the key. Type it exactly, with the space and the capital U and I.

## For programmers

| Folder | What is in it |
|---|---|
| `src/client/` | What is on the screen: menus, the camera, fighters, effects, sound, conversations |
| `src/server/` | Shared fights and saved results |
| `src/shared/` | The fighters' bodies and poses, the words, and the format a shared fight is sent in |
| `tools/` | Turns the browser game's rules into Luau, builds the streets, and writes the place file |
| `tests/` | Checks that both languages play the same fight the same way |

The rules are not written twice. `npm run rules` converts `../src/sim/` from TypeScript to Luau, after refusing anything the two languages would disagree about.

```bash
cd roblox && npm install && npm run rules && cd ..
lune run roblox/tools/place.luau          # writes roblox/Broad Street.rbxl
lune run roblox/tests/golden.luau normal  # the same fight in both languages, step by step
```

You need [Lune](https://github.com/lune-org/lune). In a shared fight the server plays the real one at sixty steps a second and sends each player what changed thirty times a second. Players send only which buttons are down, so there is nothing for a cheat to claim.
