/** `npm run soak [seeds]`: hundreds of full stages at top speed, looking for a fight that can never end. */
import { STAGES } from '../../src/data/stages';
import { masher, play, skilled } from './bots';

const seeds = Number(process.argv[2] ?? 24);
let runs = 0;
let stuck = 0;
let slow = 0;
const began = Date.now();
for (const difficulty of ['easy', 'normal', 'hard'] as const)
  for (const stage of STAGES)
    for (const [name, bot] of [['masher', masher], ['skilled', skilled]] as const)
      for (let seed = 100; seed < 100 + seeds; seed++) {
        const r = play(bot, { stage, seed, difficulty, maxSeconds: 900 });
        runs++;
        if (r.won) {
          if (r.seconds > 400) slow++;
          continue;
        }
        stuck++;
        const w = r.world;
        const at = (f: { x: number; y: number }): string => `${Math.round(f.x - w.cam)},${Math.round(f.y)}`;
        console.log('STUCK', difficulty, stage.id, name, seed, w.phase, `zone ${w.zone} wave ${w.wave}`, `hero ${w.hero.state} ${at(w.hero)}`, w.foes().map((f) => `${f.kind}:${f.state}:${at(f)}:${f.hp}`).join(' '));
      }
console.log(`${runs} stages played, ${stuck} stuck, ${slow} took over 400 seconds, ${Math.round((Date.now() - began) / 1000)} s of real time`);
process.exitCode = stuck ? 1 : 0;
