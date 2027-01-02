# Broad Street in Fortnite

How to turn this game into a Fortnite map, in the order to do it. Nothing here has been built yet. Facts were checked against Epic's own pages on 2 January 2027, and each one links to where it came from.

## The short version

**It can be done, but not by sending Fortnite a file.** A Fortnite map (Epic calls it an island) is made inside Epic's free editor, Unreal Editor for Fortnite, or UEFN for short. The story, the streets and the order of the fights carry over. The fighting has to be rebuilt, because Fortnite players use Fortnite's own body, camera and controls.

Three things make it a better fit than you might expect:

- Epic's editor comes with [a side-scrolling beat 'em up to take apart](https://dev.epicgames.com/documentation/fortnite/tmnt-arcade-template-in-unreal-editor-for-fortnite?lang=en-US), with locked arenas, waves, pick-ups and a boss.
- Since December 2026 an island can [put every player in your own hero's outfit](https://dev.epicgames.com/documentation/fortnite/44-00-fortnite-ecosystem-updates-and-release-notes?lang=en-US), so people could play as Ellis.
- The same update lets [Claude Code, Codex and similar assistants work inside the editor](https://dev.epicgames.com/documentation/fortnite/44-00-fortnite-ecosystem-updates-and-release-notes?lang=en-US), which is how you already like to build.

## Before you start

| You need | Detail |
|---|---|
| A Windows PC | UEFN [runs on PCs only](https://dev.epicgames.com/documentation/fortnite/install-and-launch-fortnite-creative-and-unreal-editor-for-fortnite?lang=en-US). It asks for 16 GB of memory and a GTX 960 at least, and recommends 32 GB. A laptop with a GTX 1070 and 16 GB is above the minimum, so expect it to work but load slowly |
| An Epic Games account | Free |
| To publish for everyone | You must be [18 or over, and have spent real money with Epic in the last 365 days](https://dev.epicgames.com/documentation/fortnite/fortnite-developer-program?lang=en-US): any real-money purchase on the Epic Games Store, Fab, Fortnite.com or Fortnite on PC, or at least $20 spent in Fortnite on anything. Gift cards and account balance do not count |
| To test with friends | None of that. You can [invite up to 50 adult testers](https://dev.epicgames.com/documentation/fortnite/adding-playtesters-in-fortnite-creative?lang=en-US) with a private code |

## Build one street first

Make Handsworth Park on its own, all the way to beating Anvil, before touching the other five. It will tell you whether the fighting is fun, which is the real question.

### 1. Install the tools

1. Install the Epic Games Launcher from [epicgames.com](https://www.epicgames.com).
2. In the launcher, install **Fortnite**, then **Unreal Editor for Fortnite**. You need both, because the editor uses Fortnite to test your map.

### 2. Take Epic's beat 'em up apart

1. Open UEFN and choose **Brand Templates > Arcade**. It is a Teenage Mutant Ninja Turtles level.
2. Press **Launch Session** and play it.
3. Read Epic's two short pages about [its camera and controls](https://dev.epicgames.com/documentation/fortnite/tmnt-cameras-and-controls-in-unreal-editor-for-fortnite?lang=en-US) and [its fights](https://dev.epicgames.com/documentation/fortnite/tmnt-enemy-encounters-and-obstacles-in-unreal-editor-for-fortnite?lang=en-US).

Use it to learn from, then start your own project from a blank island. Anything built with the Turtles' own pieces falls under [a separate licence](https://www.fortnite.com/news/fortnite-island-creator-rules).

### 3. Set up the view and one fight

Fortnite is built from "devices": ready-made boxes you drop into the map and link together. This table is the whole game in devices.

| In Broad Street | In Fortnite |
|---|---|
| The side-on camera | **Fixed Angle Camera**, which follows the player at one angle |
| Moving along the street | **Side Scroller Controls**. Epic's page says it is for ["side-scrolling platformers or beat 'em ups"](https://dev.epicgames.com/documentation/fortnite/using-side-scroller-controls-devices-in-fortnite-creative?lang=en-US). Turn off **Constrain Movement**, so players can also step up and down the road |
| The street locks until everybody is beaten | A **Trigger** starts it, two **Barriers** hold the player in, and a **Tracker** counts the wins and drops the barrier |
| A wave of enemies | **NPC Spawner**, or a **Guard Spawner** for something quicker |
| Falling slates, steam, the tram | **Damage Volume**, with a **VFX Spawner** for the warning |
| Food and the pistol | **Item Spawner** |
| The talk before a boss | **Conversation**, set to **Box > Two Speakers** |
| Graffiti that says where you are | **Billboard**, or your own sign |

### 4. Bring in the street

UEFN [imports 3D models](https://dev.epicgames.com/documentation/fortnite/importing-assets-in-unreal-editor-for-fortnite?lang=en-US) as FBX, OBJ, GLB, glTF or USD. Use Fortnite's own buildings, trees and lamps for the ordinary parts, and save your own models for what makes the place Birmingham: the bandstand, the Selfridges discs, the Ladypool Road shopfronts, the Library.

Keep an eye on the size. An island [cannot be published above 300 MiB of memory](https://dev.epicgames.com/documentation/fortnite/memory-management-in-unreal-editor-for-fortnite?lang=en-US). Six streets in one island may be tight, so build them as short stretches.

### 5. Put in the story

The script is in [`src/data/story.ts`](../src/data/story.ts). Each boss conversation is only a few lines, and the **Conversation** device can [show a name, reveal the words letter by letter and use your own design](https://dev.epicgames.com/documentation/fortnite/using-the-conversation-device-in-unreal-editor-for-fortnite?lang=en-US), which is most of the Persona look.

Use the Roblox version of the words where they differ ([`Words.luau`](../roblox/src/shared/Words.luau)). They already leave out drink and drugs.

### 6. Make the fighting

There are two ways. Start with the first.

- **Quick: the Melee Designer.** This device makes [a sword or hammer with combos, jump attacks, charge attacks and a dodge](https://dev.epicgames.com/documentation/fortnite/using-melee-designer-devices-in-fortnite-creative?lang=en-US), with no code. It will not be fists, but it will tell you whether the street is fun.
- **Proper: your own moves.** Fortnite can [play your own animations on a player](https://dev.epicgames.com/documentation/fortnite/use-custom-animations-on-players-and-nonplayer-characters-in-fortnite?lang=en-US) and [listen for button presses](https://dev.epicgames.com/documentation/fortnite/player-input-in-verse-in-unreal-editor-for-fortnite?lang=en-US) through its own language, Verse. Jab, cross, hook, low kick, knee and dodge are each an animation plus a few lines of code. This is the biggest job in the whole project.

### 7. Ellis and the others

- **Ellis.** Make his cream suit as a [custom outfit](https://dev.epicgames.com/documentation/fortnite/custom-fortnite-outfits-in-fortnite?lang=en-US). UEFN can now generate one from a description. Make four of them, from clean to ruined, and swap as he takes damage.
- **The catch.** If everybody is made to wear your hero's outfit, [the island earns no engagement payouts](https://dev.epicgames.com/documentation/fortnite/player-outfit-disclosure-for-engagement-payouts-in-fortnite?lang=en-US), and you have to say so when you publish. Players keep their own outfits, or you give up that money.
- **Enemies.** The NPC Spawner accepts [your own characters with your own animations](https://dev.epicgames.com/documentation/fortnite/animation-presets-in-unreal-editor-for-fortnite?lang=en-US). Putting custom *outfits* on enemies is a different, experimental feature, and [islands that use experimental features cannot be published](https://dev.epicgames.com/documentation/fortnite/44-00-fortnite-ecosystem-updates-and-release-notes?lang=en-US).

## Rules that change the game

From Epic's [island creator rules](https://www.fortnite.com/news/fortnite-island-creator-rules):

| Rule | What it means here |
|---|---|
| No reference to alcohol, tobacco or drugs "in any form" | No crackheads, drunks, pub signs or kegs. Use the Roblox version's "Live wire", and put equipment cases where the kegs are |
| No blood, real or fake, and violence "must never be realistic" | The suit gets dirty and torn, never bloodied. Keep the hits cartoonish |
| Nothing that plays on negative stereotypes about a group | On Ladypool Road, keep what the other versions do: no religious clothing or symbols among the enemies, and local people who are clearly on Ellis's side |
| No real people's photographs, and no links | Nothing from Google Street View. No web address on a poster |
| The picture that advertises it must suit everyone | No gun pointed at the viewer or at somebody's head |

## Test it, then publish it

1. **Test alone.** Press **Launch Session**. It opens your map in Fortnite.
2. **Test with friends.** In UEFN choose **Project > Publish Project**. Despite the name, this only makes a private version. In the Creator Portal, make a playtest from it and [send your testers the invitation](https://dev.epicgames.com/documentation/fortnite/adding-playtesters-in-fortnite-creative?lang=en-US).
3. **Join the Fortnite Developer Program** at [create.fortnite.com](https://create.fortnite.com), if you want strangers to play it.
4. **Create a release.** In the Creator Portal open your project, then **Publishing > Private Versions > Create release**. [Six screens](https://dev.epicgames.com/documentation/fortnite/publishing-islands-in-fortnite-creative) ask for the name and description, an age-rating questionnaire, pictures, credits and who can see it.
5. **Choose Unlisted first.** Anyone with your island code can play, but it does not appear in Fortnite's menus. Switch to Listed when you are happy.
6. **Epic checks it** twice, once for the pictures and words and once for the game itself. If something breaks a rule they say which one, and you can fix it and try again.

## What I would do

Publish the Roblox version first. It exists, and real players will tell you which street and which boss they remember. Then build only that street in Fortnite. One good street is a finished Fortnite map. Six unfinished ones are not.
