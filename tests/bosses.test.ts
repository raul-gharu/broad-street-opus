import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { emptyPad, type Pad } from '../src/sim/rules';
import type { Ev, Fighter } from '../src/sim/types';
import { World } from '../src/sim/world';

/** Straight into a boss fight, with the boss waiting for the test to say what it does. */
function duel(stage: 0 | 1 | 2): { w: World; b: Fighter; log: Ev[]; run: (n: number, pad?: Partial<Pad>) => void; act: (pattern: string, anim: string, dx?: number) => void } {
  const w = new World({ stage: STAGES[stage]!, seed: 4, zone: 4 });
  const log: Ev[] = [];
  const run = (n: number, pad: Partial<Pad> = {}): void => {
    for (let i = 0; i < n; i++) {
      w.step({ ...emptyPad(), ...pad });
      log.push(...w.events);
      w.events = [];
    }
  };
  for (let i = 0; i < 900 && w.phase !== 'boss'; i++) run(1, w.phase === 'advance' ? { x: 1 } : {});
  const b = w.boss!;
  w.props = [];
  w.hero.x = w.cam + 200;
  const act = (pattern: string, anim: string, dx = 180): void => {
    b.x = w.hero.x + dx;
    b.y = w.hero.y;
    b.face = dx > 0 ? -1 : 1;
    w.set(b, 'act', anim);
    Object.assign(b.ai, { pattern, tick: 0, step: 0, dir: b.face, aim: Math.abs(dx), aimY: w.hero.y });
    log.length = 0;
  };
  return { w, b, log, run, act };
}
const hurt = (log: Ev[]): number => log.filter((e) => e.e === 'hit' && e.onHero).length;

describe('Anvil', () => {
  it('scrapes his foot, marks the lane, then charges and hurts whoever stays in it', () => {
    const { log, run, act } = duel(0);
    act('scrape', 'scrape');
    run(140);
    const order = log.filter((e) => e.e === 'lane' || e.e === 'charge').map((e) => e.e);
    expect(order).toEqual(['lane', 'charge']);
    expect(hurt(log)).toBeGreaterThan(0);
  });
  it('runs into the edge and is left open if you step aside', () => {
    const { b, log, run, act } = duel(0);
    act('scrape', 'scrape');
    run(39);
    run(26, { y: 1 });
    for (let i = 0; i < 200 && b.state !== 'dazed'; i++) run(1);
    expect(hurt(log)).toBe(0);
    expect(b.state).toBe('dazed');
  });
  it('shakes the ground, which a jump clears', () => {
    const stay = duel(0);
    stay.act('leap', 'leap', 60);
    stay.run(110);
    expect(stay.log.some((e) => e.e === 'mark')).toBe(true);
    expect(stay.log.some((e) => e.e === 'slam')).toBe(true);
    expect(hurt(stay.log)).toBe(1);
    const hop = duel(0);
    hop.act('leap', 'leap', 60);
    for (let i = 0; i < 200 && !hop.log.some((e) => e.e === 'slam'); i++) hop.run(1, { jump: hop.b.z > 0 && hop.b.vz < -4.6 });
    hop.run(4);
    expect(hop.log.some((e) => e.e === 'slam')).toBe(true);
    expect(hurt(hop.log)).toBe(0);
  });
  it('shrugs off light blows until they add up to a stagger', () => {
    const { w, b } = duel(0);
    const jab = w.foeMove('brawler.jab').hits[0]!;
    b.hp = b.max = 1e6;
    w.set(b, 'idle', 'idle');
    let n = 0;
    while (b.state !== 'dazed' && n < 100) {
      w.strike(w.hero, b, jab, 'jab', { byHero: true, force: true });
      n++;
    }
    expect(n).toBeGreaterThan(10);
    expect(b.state).toBe('dazed');
  });
});

describe('Magpie', () => {
  it('turns a blow aside in her counter-stance and answers it', () => {
    const { w, b, log, run, act } = duel(1);
    act('counter', 'counter', 40);
    run(3);
    expect(log.some((e) => e.e === 'counter' && e.on)).toBe(true);
    const hp = b.hp;
    w.hero.face = 1;
    run(2, { light: true });
    run(30);
    expect(log.some((e) => e.e === 'block')).toBe(true);
    expect(b.hp).toBe(hp);
    expect(hurt(log)).toBe(1);
  });
  it('gives up the stance if nobody takes the bait', () => {
    const { b, log, run, act } = duel(1);
    act('counter', 'counter', 120);
    run(86);
    expect(b.ai.pattern).toBe('taunt');
    expect(hurt(log)).toBe(0);
  });
  it('dashes in marked lanes leaving afterimages, then has to catch her breath', () => {
    const { b, log, run, act } = duel(1);
    act('ready', 'ready');
    for (let i = 0; i < 400 && b.ai.pattern !== 'winded'; i++) run(1);
    expect(log.filter((e) => e.e === 'lane')).toHaveLength(3);
    expect(log.filter((e) => e.e === 'ghost').length).toBeGreaterThan(6);
    expect(b.ai.pattern).toBe('winded');
  });
});

describe('Sable', () => {
  it('locks on, then fires three rounds', () => {
    const { log, run, act } = duel(2);
    act('burst', 'aim');
    run(26);
    expect(log.some((e) => e.e === 'shot')).toBe(false);
    expect(log.some((e) => e.e === 'tell')).toBe(true);
    run(50);
    expect(log.filter((e) => e.e === 'shot' && !e.hero)).toHaveLength(3);
  });
  it('has to reload after two bursts, which is the opening', () => {
    const { b, run, act } = duel(2);
    act('burst', 'aim');
    b.ai.step = 1;
    for (let i = 0; i < 120 && b.ai.pattern !== 'reload'; i++) run(1);
    expect(b.ai.pattern).toBe('reload');
    expect(b.invuln).toBe(0);
  });
  it('rolls out of a beating and cannot be hit while doing it', () => {
    const { w, b, log, run } = duel(2);
    b.x = w.hero.x + 60;
    b.y = w.hero.y;
    w.set(b, 'idle', 'idle');
    b.ai.n = 5;
    run(2);
    expect(b.ai.pattern).toBe('slip');
    expect(b.anim).toBe('roll');
    expect(b.invuln).toBeGreaterThan(0);
    run(6);
    expect(log.some((e) => e.e === 'ghost')).toBe(true);
  });
});
