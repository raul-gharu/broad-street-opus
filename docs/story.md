# Broad Street: story notes

**This gives the ending away.** The words themselves are all in [`src/data/story.ts`](../src/data/story.ts).

## What happens

Ellis used to collect debts for a firm called the Syndicate. He got out, on one condition: that they left his family alone.

His sister Grace gets married at noon. At five her husband, Haris, goes to fetch the car and does not come back. At twenty to seven Ellis walks out of the wedding in his good suit to find him.

An unknown number keeps texting him where to go next. Each address is right, and each has one of the Syndicate's lieutenants waiting at it. By Broad Street he has beaten all five, and it turns out that was the point. The Alderman, who runs the firm, was losing control of his own people. So he took the one thing that would bring his best collector back, and let him do the rest.

Ellis gets Haris to the wedding for the last song, and does not go in.

| Stage | Clock | What moves on |
|---|---|---|
| Handsworth Park | 18:40 | Haris was taken, and somebody wants Ellis to know it |
| The Bullring | 19:50 | He was ordered, like goods |
| Digbeth | 00:05 | The promise to leave his family alone has been broken, and not by the man who made it |
| Erdington | 01:20 | What Ellis did for a living comes back at him |
| Ladypool Road | 02:40 | Haris's own street. People who like Ellis, for once |
| Broad Street | 03:30 | Who has been sending the messages |

## Rules the writing keeps

The brief was: in the style of Persona, but minimal, with most of it before the boss, and never in the way.

- **One thing stops play:** the meeting before each boss. At most eight lines, one button to move on, one to skip.
- **Everything else slides in** while he is walking, for a few seconds, over the sky. One shout per boss in mid-fight.
- **No line is over 120 characters.** Most are under 60.
- **A flash of colour, a slanted band and one big face.** That is the nod to Persona. The layout, lettering and portraits are this game's own.
- **No voices.** Each person has their own pitch of text blip.
- **Off means off.** With dialogue off, nothing waits for anything.

`tests/story.test.ts` checks the lengths and that every stage has its part. `tools/qa/lines.mjs` checks that they fit on real screens.

## Where the method came from

| Looked at | What was used |
|---|---|
| [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios) (MIT) | A speaker named on every line, and the 120-character limit |
| [ink](https://github.com/inkle/ink), [Yarn Spinner](https://github.com/YarnSpinnerTool/YarnSpinner), [Dialogic](https://github.com/dialogic-godot/dialogic) | Keeping the script as plain data, apart from the code that shows it. They are built for branching stories. This one never branches, so none of them is installed |
| [A study of Hades](https://datafield.dev/video-game-design/part-05/chapter-21/case-study-02.html) | Short exchanges, placed where the player is already between fights |

No text was copied from any of them.

## The real Birmingham in it

- **Gauntlet's story is true.** The case came from this side of the city. In 1818 a man freed by one jury, and facing a second trial, [claimed the old right of trial by battle](https://en.wikipedia.org/wiki/Ashford_v_Thornton). His accuser would not fight and he walked free. Parliament abolished the right the next year. The case began with the death of a young woman. She was a real person, so the game leaves her out of it.
- **Tempest's story could be.** On 28 July 2005 [a tornado went through Sparkbrook and Balsall Heath](https://en.wikipedia.org/wiki/2005_Birmingham_tornado). The school at the end of Ladypool Road [lost its tower](https://en.wikipedia.org/wiki/Ladypool_Primary_School). He is invented. The missing tower is not.
- **Ladypool Road** is the middle of the [Balti Triangle](https://balti-birmingham.co.uk/past-and-present/), and as much about wedding clothes and jewellery as food. Noor's is invented.
- **Broad Street** is pubs, clubs and hotels from end to end, with [a tram down the middle](https://en.wikipedia.org/wiki/Broad_Street,_Birmingham).

Everybody in the game is made up.

## Choices worth explaining

- **Everyone you fight on Ladypool Road is brown-skinned.** So are the people on it who are on your side: Noor, who leaves food on the step, and Haris, whose family lives there. There is no religious clothing and no holy building in the fight.
- **The street's worst people are not its customers.** The ones labelled Crackhead are quick, loud and frightening, and Ellis says it himself: "They're not his soldiers. They're his customers." They turn up in three different parts of the city, and there is nothing about them that belongs to one community.
- **Nobody dies.** They go down and stay down.
