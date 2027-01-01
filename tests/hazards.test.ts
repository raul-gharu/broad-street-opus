/** Things that hurt without a fist behind them. Each one has to be announced first and has to have a way out. */
import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { TRAM, falling, shock, tram, tramDue, volley } from '../src/sim/hazards';
import { FLOOR0, World, laneY } from '../src/sim/world';
import { Arena } from './arena';

const MIDDLE = laneY(0.5);

describe('a shock along the ground', () => {
  const set = (): Arena => {
    const a = new Arena();
    Object.assign(a.w.hero, { x: a.w.cam + 300, y: MIDDLE });
    shock(a.w, a.w.hero.x - 120, MIDDLE, 1, 20, 14);
    return a;
  };
  it('lights its lane up, then knocks over whoever stays in it', () => {
    const a = set();
    const early = a.run(19);
    expect(early.some((e) => e.e === 'lane')).toBe(true);
    expect(a.hits('hero')).toHaveLength(0);
    a.run(40);
    expect(a.hits('hero')).toHaveLength(1);
  });
  it('misses anyone who steps out of the lane', () => {
    const a = set();
    a.run(20, { y: 1 });
    a.run(60);
    expect(a.hits('hero')).toHaveLength(0);
  });
  it('passes under a jump', () => {
    const a = set();
    a.run(24);
    a.tap('jump', 60);
    expect(a.hits('hero')).toHaveLength(0);
  });
});

describe('a roof tile', () => {
  it('lands where it said it would, and not anywhere else', () => {
    for (const [dx, n] of [[0, 1], [90, 0]] as const) {
      const a = new Arena();
      a.w.hero.y = MIDDLE;
      falling(a.w, 'tile', a.w.hero.x + dx, MIDDLE, 50, 13);
      a.run(1);
      expect(a.log.find((e) => e.e === 'mark')).toMatchObject({ ticks: 50 });
      a.run(60);
      expect(a.hits('hero'), `${dx} px away`).toHaveLength(n);
    }
  });
  it('does not care whose side anybody is on', () => {
    const a = new Arena();
    const f = a.put('brawler', 150, 0, 200);
    falling(a.w, 'bolt', f.x, f.y, 30, 16);
    a.run(40);
    expect(f.hp).toBeLessThan(200);
  });
});

describe('a rifle on a roof', () => {
  it('fires down the lane it marked and no other', () => {
    for (const [dy, n] of [[0, 1], [34, 0]] as const) {
      const a = new Arena();
      a.w.hero.y = MIDDLE;
      volley(a.w, MIDDLE - dy, 1, 44, 13);
      a.run(43);
      expect(a.hits('hero')).toHaveLength(0);
      a.run(10);
      expect(a.hits('hero')).toHaveLength(n);
    }
  });
});

describe('the late tram', () => {
  const set = (lane: number): Arena => {
    const a = new Arena();
    a.w.hero.y = laneY(lane);
    tram(a.w, 1);
    return a;
  };
  it('rings for a second and a half before it comes', () => {
    const a = set(0);
    a.run(TRAM.bell - 2);
    expect(a.log.some((e) => e.e === 'tram' && e.stage === 'bell')).toBe(true);
    expect(a.hits('hero')).toHaveLength(0);
    expect(tramDue(a.w)).toBe(true);
    a.run(120);
    expect(a.hits('hero')).toHaveLength(1);
    expect(tramDue(a.w)).toBe(false);
  });
  it('never touches anyone in front of the rails', () => {
    const a = set(0.5);
    expect(a.w.hero.y).toBeGreaterThan(TRAM.front);
    a.run(260);
    expect(a.log.some((e) => e.e === 'tram' && e.stage === 'pass')).toBe(true);
    expect(a.hits('hero')).toHaveLength(0);
  });
  it('leaves time to walk off the rails from the very back of the street', () => {
    const a = set(0);
    a.run(TRAM.bell, { y: 1 });
    a.run(140);
    expect(a.hits('hero')).toHaveLength(0);
  });
  it('flattens his enemies too, if they cannot get out of its way', () => {
    const a = set(0.9);
    const [quick, stuck] = [a.put('thug', 100, 0, 300), a.put('thug', 220, 0, 300)];
    quick.y = stuck.y = FLOOR0 + 6;
    a.w.set(stuck, 'hurt', 'hurt1');
    stuck.stun = 400;
    a.run(TRAM.bell);
    expect(quick.y).toBeGreaterThan(TRAM.front);
    a.run(120);
    expect(quick.hp).toBe(300);
    expect(stuck.hp).toBeLessThanOrEqual(240);
  });
  it('only runs on Broad Street, and only where it is meant to', () => {
    expect(STAGES.filter((s) => s.trams).map((s) => s.id)).toEqual(['broad']);
    const stage = STAGES.at(-1)!;
    const w = new World({ stage, seed: 3, zone: 1 });
    let passes = 0;
    for (let i = 0; i < 60 * 30; i++) {
      w.hero.hp = w.hero.max;
      w.hero.y = laneY(0.9);
      w.step({ ...w.pad, x: w.phase === 'advance' ? 1 : 0, y: 0 });
      passes += w.events.filter((e) => e.e === 'tram' && e.stage === 'pass').length;
      w.events = [];
    }
    expect(passes).toBeGreaterThanOrEqual(1);
  });
  it('keeps every piece of street furniture clear of the rails', () => {
    for (const p of STAGES.at(-1)!.props) expect(laneY(p.lane), `${p.kind} at ${p.x}`).toBeGreaterThan(TRAM.front);
  });
});
