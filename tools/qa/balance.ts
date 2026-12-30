/** `npm run balance [seeds]`: both bots through every stage and difficulty. */
import { STAGES } from '../../src/data/stages';
import { masher, play, skilled } from './bots';

const seeds = Number(process.argv[2] ?? 4);
const diffs = (process.argv[3] ?? 'normal').split(',') as ('easy' | 'normal' | 'hard')[];
for (const difficulty of diffs)
  for (const stage of STAGES)
    for (const [name, bot] of [['masher', masher], ['skilled', skilled]] as const) {
      const runs = Array.from({ length: seeds }, (_, i) => play(bot, { stage, seed: i + 1, difficulty }));
      const avg = (f: (r: (typeof runs)[number]) => number): number => Math.round((runs.reduce((a, r) => a + f(r), 0) / runs.length) * 10) / 10;
      const hits: Record<string, number> = {};
      for (const r of runs) for (const [k, v] of Object.entries(r.hits)) hits[k] = (hits[k] ?? 0) + v / runs.length;
      const top = Object.entries(hits).sort((a, b) => b[1] - a[1]).slice(0, 5).map(([k, v]) => `${k} ${Math.round(v)}`).join(', ');
      console.log(
        `${difficulty.padEnd(6)} ${stage.id.padEnd(8)} ${name.padEnd(7)} won ${runs.filter((r) => r.won).length}/${seeds} ${avg((r) => r.seconds)}s boss ${avg((r) => r.bossSeconds)}s hurt ${avg((r) => r.damage)} cont ${avg((r) => r.continues)} combo ${avg((r) => r.bestCombo)} tiers ${[1, 2, 3].map((t) => avg((r) => r.tierAt[t] ?? 0)).join('/')} focus ${avg((r) => r.focusUses)} shots ${avg((r) => r.shots)} score ${avg((r) => r.score)}\n         ${top}`,
      );
    }
