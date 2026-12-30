import { describe, expect, it } from 'vitest';
import { better, defaults, parse } from '../src/ui/save';

describe('saved settings and scores', () => {
  it('falls back to the defaults for nothing, nonsense or another version', () => {
    for (const raw of [null, '', '{', 'null', '7', '[]', '{"v":2,"settings":{"mute":true}}']) expect(parse(raw)).toEqual(defaults());
  });
  it('comes back exactly as it was stored', () => {
    const d = defaults();
    Object.assign(d.settings, { music: 0.25, mute: true, reduceShake: true, touch: 'on', difficulty: 'hard' });
    d.best.park = { score: 12345, grade: 'A', seconds: 200 };
    d.learned = true;
    expect(parse(JSON.stringify(d))).toEqual(d);
  });
  it('repairs one bad field without throwing the rest away', () => {
    const d = parse(JSON.stringify({ v: 1, settings: { music: 9, sfx: 'loud', mute: true, difficulty: 'impossible' }, best: { park: { score: 5, grade: 'Z' }, digbeth: { score: 5, grade: 'B', seconds: 9 }, moon: {} } }));
    expect(d.settings.music).toBe(1);
    expect(d.settings.sfx).toBe(defaults().settings.sfx);
    expect(d.settings.mute).toBe(true);
    expect(d.settings.difficulty).toBe('normal');
    expect(d.best).toEqual({ digbeth: { score: 5, grade: 'B', seconds: 9 } });
  });
  it('keeps the best score, the best grade and the best time separately', () => {
    expect(better(undefined, { score: 10, grade: 'C', seconds: 100 })).toEqual({ score: 10, grade: 'C', seconds: 100 });
    expect(better({ score: 10, grade: 'A', seconds: 100 }, { score: 20, grade: 'C', seconds: 140 })).toEqual({ score: 20, grade: 'A', seconds: 100 });
    expect(better({ score: 10, grade: 'D', seconds: 100 }, { score: 5, grade: 'S', seconds: 90 })).toEqual({ score: 10, grade: 'S', seconds: 90 });
  });
});
