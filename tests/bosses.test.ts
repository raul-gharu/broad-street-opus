import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { MASH, TURNS } from '../src/sim/bosses';
import { emptyPad, type Pad } from '../src/sim/rules';
import type { Ev, Fighter } from '../src/sim/types';
import { World } from '../src/sim/world';

/** Straight into a boss fight, with the boss waiting for the test to say what it does. */
function duel(stage: 0 | 1 | 2 | 3 | 4 | 5): { w: World; b: Fighter; log: Ev[]; run: (n: number, pad?: Partial<Pad>) => void; act: (pattern: string, anim: string, dx?: number) => void } {
  const w = new World({ stage: STAGES[stage]!, seed: 4, zone: STAGES[stage]!.zones.length - 1 });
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

describe('Gauntlet', () => {
  it('splits the road down one lane, or three once he has lost his temper', () => {
    for (const [phase, lanes] of [[0, 1], [1, 3]] as const) {
      const { w, b, log, run } = duel(3);
      b.x = w.hero.x + 200;
      b.y = w.hero.y = 290;
      b.face = -1;
      b.ai.phase = phase;
      w.begin(b, 'gauntlet.hammer', w.foeMove('gauntlet.hammer'));
      log.length = 0;
      run(100);
      expect(log.filter((e) => e.e === 'lane'), `phase ${phase}`).toHaveLength(lanes);
      expect(log.some((e) => e.e === 'crack')).toBe(true);
      expect(hurt(log)).toBeGreaterThan(0);
    }
  });
  it('takes hold of him and throws him, unless he fights his way out of it', () => {
    const held = duel(3);
    held.act('reach', 'reach', 90);
    held.run(160);
    expect(held.log.some((e) => e.e === 'seize' && e.on)).toBe(true);
    expect(hurt(held.log)).toBe(1);

    const free = duel(3);
    free.act('reach', 'reach', 90);
    for (let i = 0; i < 160 && free.b.ai.pattern !== 'seize'; i++) free.run(1);
    for (let i = 0; i < MASH * 2 + 2; i++) free.run(2, { light: i % 2 === 0 });
    expect(hurt(free.log)).toBe(0);
    expect(free.log.some((e) => e.e === 'seize' && !e.on)).toBe(true);
    expect(free.b.state).toBe('dazed');
  });
  it('grabs at nothing if the hero has gone, and leaves himself open', () => {
    const { w, b, log, run, act } = duel(3);
    act('reach', 'reach', 90);
    run(25);
    w.hero.y = 250;
    b.y = 320;
    run(20);
    expect(log.some((e) => e.e === 'seize')).toBe(false);
    expect(b.ai.pattern).toBe('grasp');
  });
  it('blocks what is thrown at his guard, and answers once he has had enough', () => {
    const { w, b, run, act } = duel(3);
    act('guard', 'guard', 50);
    const hp = b.hp;
    const jab = w.foeMove('brawler.jab').hits[0]!;
    w.hero.face = 1;
    for (let i = 0; i < 5 && b.ai.pattern === 'guard'; i++) {
      w.strike(w.hero, b, jab, `jab${i}`, { byHero: true });
      run(6);
    }
    expect(hp - b.hp).toBeLessThan(jab.dmg * 5 * 0.5);
    run(8);
    expect(b.moveId).toBe('gauntlet.backfist');
  });
});

describe('Tempest', () => {
  it('spins himself dizzy, and drags anybody near him in', () => {
    const { w, b, log, run, act } = duel(4);
    act('coil', 'coil', 150);
    w.hero.hp = w.hero.max = 1e6;
    for (let i = 0; i < 400 && b.state !== 'dazed'; i++) run(1);
    expect(log.some((e) => e.e === 'pull')).toBe(true);
    expect(hurt(log)).toBeGreaterThan(0);
    expect(b.state).toBe('dazed');
  });
  it('brings the roofs down where the hero is standing and where he might go', () => {
    const { log, run, act } = duel(4);
    act('call', 'call', 200);
    run(130);
    const marks = log.filter((e) => e.e === 'mark').length;
    expect(marks).toBe(4);
    expect(log.filter((e) => e.e === 'tile')).toHaveLength(marks);
  });
});

describe('The Alderman', () => {
  it('has somebody else do his shooting: two marked lanes, and two shots', () => {
    const { log, run, act } = duel(5);
    act('order', 'order', 200);
    run(43);
    expect(log.filter((e) => e.e === 'lane')).toHaveLength(2);
    expect(log.some((e) => e.e === 'shot')).toBe(false);
    run(40);
    expect(log.filter((e) => e.e === 'shot' && !e.hero)).toHaveLength(2);
  });
  it('turns the street off at the first turn, and draws the sword at the second', () => {
    const { w, b, log, run } = duel(5);
    const turn = (share: number, phase: number): void => {
      b.hp = Math.floor(b.max * share) - 1;
      b.invuln = 0;
      w.set(b, 'idle', 'idle');
      b.ai.pattern = '';
      for (let i = 0; i < 1200 && b.ai.phase < phase; i++) {
        w.hero.hp = w.hero.max;
        run(1);
      }
      for (let i = 0; i < 80; i++) {
        w.hero.hp = w.hero.max;
        run(1);
      }
    };
    expect(w.lit).toBe(true);
    expect(b.stance).toBe('');
    turn(TURNS.alderman[0]!, 1);
    expect(w.lit).toBe(false);
    expect(b.stance).toBe('');
    turn(TURNS.alderman[1]!, 2);
    expect(w.lit).toBe(true);
    expect(b.stance).toBe('2');
    expect(log.filter((e) => e.e === 'bossphase').map((e) => (e.e === 'bossphase' ? e.turn : 0))).toEqual([1, 2]);
    expect(log.some((e) => e.e === 'draw')).toBe(true);
  });
  it('calls lightning down on marked ground once he is armed', () => {
    const { b, log, run, act } = duel(5);
    b.ai.phase = 2;
    b.stance = '2';
    act('sky', 'sky', 200);
    run(120);
    expect(log.filter((e) => e.e === 'mark')).toHaveLength(5);
    expect(log.filter((e) => e.e === 'bolt')).toHaveLength(5);
  });
});

describe('everybody', () => {
  it.each(STAGES)('$bossName waits for the meeting to end before the fight starts', (stage) => {
    const w = new World({ stage, seed: 4, zone: stage.zones.length - 1, talks: true });
    const seen: string[] = [];
    const run = (n: number): void => {
      for (let i = 0; i < n; i++) {
        w.step({ ...emptyPad(), x: w.phase === 'advance' ? 1 : 0 });
        for (const e of w.events) if (e.e === 'talk' || e.e === 'bossstart') seen.push(e.e);
        w.events = [];
      }
    };
    run(1200);
    expect(seen).toEqual(['talk']);
    expect(w.phase).toBe('bossintro');
    w.endTalk();
    run(4);
    expect(seen).toEqual(['talk', 'bossstart']);
    expect(w.phase).toBe('boss');
  });
});
