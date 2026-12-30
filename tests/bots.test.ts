/** Two pretend players press buttons through whole stages. If either gets stuck, a person could too. */
import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { masher, play, skilled } from '../tools/qa/bots';

describe.each(STAGES)('$name can be finished', (stage) => {
  it.each(['easy', 'normal', 'hard'] as const)('by a careful player on %s', (difficulty) => {
    const r = play(skilled, { stage, seed: 21, difficulty, maxSeconds: 900 });
    expect(r.won).toBe(true);
    expect(r.zones).toHaveLength(stage.zones.length - 1);
  });
  it('by somebody hammering buttons', () => {
    const r = play(masher, { stage, seed: 22, difficulty: 'normal', maxSeconds: 900 });
    expect(r.won).toBe(true);
    expect(r.continues).toBeLessThan(12);
  });
  it('and shows off what it should along the way', () => {
    const r = play(skilled, { stage, seed: 23, difficulty: 'normal' });
    expect(r.shots).toBeGreaterThan(3);
    expect(r.focusUses).toBeGreaterThan(0);
    expect(r.tier).toBe(3);
    expect(r.bestCombo).toBeGreaterThan(8);
    expect(r.bossSeconds).toBeGreaterThan(15);
  });
});
