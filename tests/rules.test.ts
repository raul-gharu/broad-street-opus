import { describe, expect, it } from 'vitest';
import { HERO_MOVES } from '../src/data/moves';
import {
  BUFFER, FOCUS, InputBuffer, TIER_AT, connects, critChance, damage, emptyPad, focusGain, goreDealt, goreTaken, grade, hitStop, juggleScale, ms, sameLane, scoreMult, styleGain, styleRank, suitTier, trauma, type Volume,
} from '../src/sim/rules';

const blow: Volume = { x0: -6, x1: 50, z0: 40, z1: 84, lane: 13 };
const body = { x: 40, y: 0, z: 0, hw: 10, h: 92 };

describe('lanes and reach', () => {
  it('connects in front, in the same lane and at the right height', () => {
    expect(connects({ x: 0, y: 0, z: 0, face: 1 }, blow, body)).toBe(true);
  });
  it('does not connect behind the attacker', () => {
    expect(connects({ x: 0, y: 0, z: 0, face: -1 }, blow, body)).toBe(false);
    expect(connects({ x: 80, y: 0, z: 0, face: -1 }, blow, body)).toBe(true);
  });
  it('misses once the target is more than the lane tolerance away up or down the street', () => {
    expect(connects({ x: 0, y: 13, z: 0, face: 1 }, blow, body)).toBe(true);
    expect(connects({ x: 0, y: 14, z: 0, face: 1 }, blow, body)).toBe(false);
    expect(sameLane(10, 23, 13)).toBe(true);
    expect(sameLane(10, 23.5, 13)).toBe(false);
  });
  it('passes under someone who has jumped over it', () => {
    expect(connects({ x: 0, y: 0, z: 0, face: 1 }, { ...blow, z0: 0, z1: 40 }, { ...body, z: 50 })).toBe(false);
  });
});

describe('impact', () => {
  it('freezes heavy blows for 30 to 70 ms and holds longer on criticals and knock-outs', () => {
    expect(ms(hitStop('light', false, false))).toBeGreaterThanOrEqual(30);
    for (const w of ['heavy', 'launch', 'knock'] as const) {
      expect(ms(hitStop(w, false, false))).toBeGreaterThanOrEqual(45);
      expect(ms(hitStop(w, false, false))).toBeLessThanOrEqual(60);
    }
    expect(hitStop('heavy', true, false)).toBeGreaterThan(hitStop('knock', false, false));
    expect(hitStop('heavy', false, true)).toBeGreaterThan(hitStop('heavy', true, false));
  });
  it('shakes the screen more the harder the blow', () => {
    const v = [trauma('light', false, false), trauma('heavy', false, false), trauma('knock', false, false), trauma('heavy', true, false), trauma('heavy', false, true)];
    expect([...v].sort((a, b) => a - b)).toEqual(v);
    expect(Math.max(...v)).toBeLessThan(1);
  });
  it('multiplies damage for Focus and criticals, and never rounds down to nothing', () => {
    expect(damage(20, {})).toBe(20);
    expect(damage(20, { focus: true })).toBe(27);
    expect(damage(20, { crit: true })).toBe(35);
    expect(damage(20, { focus: true, crit: true })).toBe(47);
    expect(damage(1, { scale: 0.1 })).toBe(1);
  });
  it('pays less for each further hit of a juggle, down to a floor', () => {
    expect(juggleScale(0)).toBe(1);
    expect(juggleScale(2)).toBeLessThan(juggleScale(1));
    expect(juggleScale(50)).toBe(0.4);
  });
});

describe('Focus', () => {
  it('fills faster for heavy blows and for longer streaks', () => {
    expect(focusGain(true, 1)).toBeGreaterThan(focusGain(false, 1));
    expect(focusGain(false, 20)).toBeCloseTo(focusGain(false, 0) * 2);
    expect(focusGain(false, 500)).toBe(focusGain(false, 20));
  });
  it('raises the chance of a critical, and a perfect dodge makes one certain', () => {
    expect(critChance(true, false)).toBeGreaterThan(critChance(false, false) * 4);
    expect(critChance(false, true)).toBe(1);
    expect(FOCUS.damage).toBeGreaterThan(1);
    expect(FOCUS.speed).toBeGreaterThan(1);
  });
});

describe('style', () => {
  it('climbs five ranks', () => {
    expect([0, 18, 40, 66, 90].map(styleRank)).toEqual([0, 1, 2, 3, 4]);
    expect(styleRank(17.9)).toBe(0);
    expect(scoreMult(4)).toBe(2);
  });
  it('rewards variety and stops rewarding repetition', () => {
    const fresh = styleGain('jab', [], false);
    expect(styleGain('jab', ['jab'], false)).toBeLessThan(fresh);
    expect(styleGain('jab', ['jab', 'jab', 'jab', 'jab'], false)).toBeLessThan(fresh * 0.15);
    expect(styleGain('elbow', ['jab', 'jab', 'jab'], true)).toBeGreaterThan(fresh);
  });
});

describe('the suit', () => {
  it('has four tiers with clear steps between them', () => {
    expect([0, TIER_AT[1] - 0.1, TIER_AT[1], TIER_AT[2], TIER_AT[3], 9999].map(suitTier)).toEqual([0, 0, 1, 2, 3, 3]);
  });
  it('is marked far more by blows taken than by blows landed', () => {
    expect(goreTaken(10)).toBeGreaterThan(goreDealt(10, false) * 5);
    expect(goreDealt(10, true)).toBeGreaterThan(goreDealt(10, false));
  });
});

describe('input buffer', () => {
  const press = (b: 'light' | 'heavy') => ({ ...emptyPad(), [b]: true });
  it('remembers a press for 150 ms and no longer', () => {
    const i = new InputBuffer();
    i.feed(press('light'));
    for (let t = 1; t < BUFFER; t++) i.feed(emptyPad());
    expect(i.has('light')).toBe(true);
    i.feed(emptyPad());
    expect(i.has('light')).toBe(false);
  });
  it('counts one press however long it is held', () => {
    const i = new InputBuffer();
    i.feed(press('light'));
    expect(i.take('light')).toBe(true);
    for (let t = 0; t < 30; t++) i.feed(press('light'));
    expect(i.take('light')).toBe(false);
  });
  it('keeps a press alive through hit-stop', () => {
    const i = new InputBuffer();
    i.feed(press('heavy'));
    for (let t = 0; t < 40; t++) i.feed(emptyPad(), true);
    expect(i.take('heavy')).toBe(true);
  });
  it('hands a press over only once', () => {
    const i = new InputBuffer();
    i.feed(press('light'));
    expect(i.take('light')).toBe(true);
    expect(i.take('light')).toBe(false);
  });
});

describe('stage grade', () => {
  const clean = { score: 0, bestCombo: 45, damageTaken: 20, continues: 0, ticks: 100, par: 200 };
  it('gives S for a clean, quick, stylish run and D for a poor one', () => {
    expect(grade(clean)).toBe('S');
    expect(grade({ ...clean, bestCombo: 3, damageTaken: 400, continues: 3, ticks: 900 })).toBe('D');
  });
  it('drops with every continue', () => {
    expect('DCBAS'.indexOf(grade({ ...clean, continues: 1 }))).toBeLessThan('DCBAS'.indexOf(grade(clean)));
  });
});

describe('move list', () => {
  it('covers all three martial arts plus gun-fu', () => {
    const arts = new Set(Object.values(HERO_MOVES).map((m) => m.art));
    for (const a of ['Kickboxing', 'Muay Thai', 'Taekwondo', 'Gun-fu']) expect(arts).toContain(a);
  });
  it('has sane frame data: every blow starts after its wind-up and ends before the move does', () => {
    for (const [id, m] of Object.entries(HERO_MOVES))
      for (const h of m.hits) {
        expect(h.from, id).toBeGreaterThan(2);
        expect(h.to, id).toBeGreaterThanOrEqual(h.from);
        if (!id.startsWith('air')) expect(h.to, id).toBeLessThan(m.total);
        if (m.cancel) expect(m.cancel, id).toBeGreaterThan(h.from);
      }
  });
  it('only chains into moves that exist', () => {
    for (const m of Object.values(HERO_MOVES)) for (const n of [m.next?.light, m.next?.heavy]) if (n) expect(HERO_MOVES).toHaveProperty(n);
  });
});
