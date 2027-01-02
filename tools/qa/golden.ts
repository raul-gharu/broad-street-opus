/**
 * Same seed, same fight. Plays a spread of stages and prints one fingerprint for each, taken from everybody's position,
 * health and drawing on every tick. Run it before and after a change that should not alter how the game plays:
 *   npx vite-node tools/qa/golden.ts > before.txt
 */
import { STAGES } from '../../src/data/stages';
import { Rng } from '../../src/sim/rng';
import type { Ev } from '../../src/sim/types';
import { World } from '../../src/sim/world';
import { masher, skilled } from './bots';
import { Mark, fold } from './mark';

for (const difficulty of ['easy', 'normal', 'hard'] as const)
  for (const stage of STAGES)
    for (const [name, bot] of [['masher', masher], ['skilled', skilled]] as const)
      for (const seed of [3, 11]) {
        const w = new World({ stage, difficulty, seed });
        const rng = new Rng(seed * 7919 + 17);
        const mem: Record<string, number> = {};
        const m = new Mark();
        let won = false;
        for (let i = 0; i < 60 * 600 && !won; i++) {
          w.step(bot(w, rng, mem));
          fold(m, w);
          won = (w.events as Ev[]).some((e) => e.e === 'clear');
          w.events.length = 0;
          if (w.phase === 'down') w.revive();
        }
        console.log(difficulty, stage.id, name, seed, won ? 'won' : 'not finished', w.tick, m.v);
      }
