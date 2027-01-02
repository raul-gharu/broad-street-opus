import { describe, expect, it } from 'vitest';
import { HERO } from '../src/data/hero';
import { AIM_LOCK, AIM_TRACK } from '../src/sim/foes';
import { EDGE, VIEW_W } from '../src/sim/street';
import { FOCUS, TIER_AT } from '../src/sim/rules';
import { Arena } from './arena';

describe('chains', () => {
  it('runs jab, cross, hook, uppercut from four light presses', () => {
    const a = new Arena();
    a.put('brawler', 40, 0, 9999);
    for (let i = 0; i < 4; i++) a.tap('light', 11);
    expect(a.moves).toEqual(['jab', 'cross', 'hook', 'uppercut']);
    expect(a.hits('foes').map((h) => h.move)).toEqual(['jab', 'cross', 'hook', 'uppercut']);
  });
  it.each([
    [0, 'lowkick', 'Muay Thai'],
    [1, 'elbow', 'Muay Thai'],
    [2, 'spinkick', 'Taekwondo'],
  ])('ends a chain of %i follow-ups with %s', (lights, finish, art) => {
    const a = new Arena();
    a.put('brawler', 40, 0, 9999);
    for (let i = 0; i <= lights; i++) a.tap('light', 11);
    a.tap('heavy', 20);
    expect(a.moves.at(-1)).toBe(finish);
    expect(a.w.tagArt).toBe(art);
  });
  it('remembers a press made during the previous blow', () => {
    const a = new Arena();
    a.put('brawler', 40, 0, 9999);
    a.tap('light', 1);
    a.tap('light', 12);
    expect(a.moves).toEqual(['jab', 'cross']);
  });
  it('throws a side kick from a jump and a flying knee from a run', () => {
    const air = new Arena();
    air.tap('jump', 6);
    expect(air.w.hero.z).toBeGreaterThan(20);
    air.tap('heavy', 2);
    expect(air.moves).toEqual(['airkick']);
    const run = new Arena();
    run.tap('dash', HERO.dashTicks + 4, { x: 1 });
    expect(run.w.hero.state).toBe('run');
    run.tap('heavy', 2, { x: 1 });
    expect(run.moves).toEqual(['flyknee']);
  });
  it('misses someone in another lane', () => {
    const a = new Arena();
    a.put('brawler', 40, 34);
    a.tap('light', 14);
    expect(a.hits('foes')).toHaveLength(0);
  });
  it('turns to face someone behind when nobody is in front', () => {
    const a = new Arena();
    a.put('brawler', -40);
    a.tap('light', 10);
    expect(a.w.hero.face).toBe(-1);
    expect(a.hits('foes')).toHaveLength(1);
  });
});

describe('impact', () => {
  it('stops everybody for the length of the hit-stop, then carries on', () => {
    const a = new Arena();
    const f = a.put('brawler', 44, 0, 9999);
    a.tap('heavy');
    a.until(() => a.w.hitstop > 0);
    const [tick, x, frames] = [a.w.tick, f.x, a.w.hitstop];
    a.run(frames);
    expect(a.w.tick).toBe(tick);
    expect(f.x).toBe(x);
    a.run(1);
    expect(a.w.tick).toBe(tick + 1);
  });
  it('knocks down, lets them lie, and lets them up', () => {
    const a = new Arena();
    const f = a.put('brawler', 44, 0, 9999);
    a.tap('jump', 4);
    a.tap('heavy', 0, { x: 1 });
    a.until(() => f.state === 'fall', 60);
    expect(f.state).toBe('fall');
    a.until(() => f.state === 'down', 200);
    expect(f.state).toBe('down');
    a.until(() => f.state === 'getup', 200);
    a.until(() => f.state === 'idle', 200);
    expect(f.state).toBe('idle');
  });
  it('cannot juggle anyone for ever', () => {
    const a = new Arena();
    const f = a.put('brawler', 40, 0, 99999);
    let most = 0;
    for (let i = 0; i < 900; i++) {
      a.run(1, { light: i % 4 < 2 });
      most = Math.max(most, f.juggle);
    }
    expect(most).toBeLessThanOrEqual(5);
  });
  it('drops the combo after a pause', () => {
    const a = new Arena();
    a.put('brawler', 40, 0, 9999);
    a.tap('light', 10);
    a.tap('light', 10);
    expect(a.w.combo).toBe(2);
    a.run(120);
    expect(a.w.combo).toBe(0);
    expect(a.w.bestCombo).toBe(2);
  });
});

describe('clinch and throw', () => {
  const grab = (kind: 'brawler' | 'thug' = 'brawler') => {
    const a = new Arena();
    const f = a.put(kind, 30, 0, 9999);
    a.until(() => a.w.hero.state === 'clinch', 120, { x: 1 });
    return { a, f };
  };
  it('takes hold of someone by walking into them', () => {
    const { a, f } = grab();
    expect(a.w.hero.state).toBe('clinch');
    expect(f.state).toBe('held');
  });
  it('lands three knees and the third puts them down', () => {
    const { a, f } = grab();
    for (let i = 0; i < 3; i++) a.tap('light', 22);
    expect(a.hits('foes').map((h) => h.move)).toEqual(['knee', 'knee', 'knee']);
    expect(['fall', 'down']).toContain(f.state);
    expect(a.w.hero.state).not.toBe('clinch');
  });
  it('throws one enemy into another', () => {
    const { a, f } = grab();
    const other = a.put('brawler', 90, 0, 9999);
    a.tap('heavy', 60, { x: 1 });
    expect(f.hp).toBeLessThan(9999);
    expect(other.hp).toBeLessThan(9999);
  });
  it('lets go by itself after a while', () => {
    const { a, f } = grab();
    a.run(HERO.clinchTicks + 5);
    expect(a.w.hero.state).toBe('idle');
    expect(f.state).not.toBe('held');
  });
  it('is broken when somebody else hits him', () => {
    const { a, f } = grab();
    const b = a.put('brawler', -40);
    b.face = 1;
    a.w.begin(b, 'brawler.jab', a.w.foeMove('brawler.jab'));
    a.run(24);
    expect(a.hits('hero')).toHaveLength(1);
    expect(f.state).not.toBe('held');
    expect(a.w.held).toBeNull();
  });
});

describe('guns', () => {
  const armed = (o = {}) => {
    const a = new Arena(o);
    a.w.drop('gun', a.w.hero.x + 10, a.w.hero.y, false);
    a.run(16);
    return a;
  };
  it('arms the hero with a full clip when he picks up the sidearm', () => {
    const a = armed();
    expect(a.w.armed).toBe(true);
    expect(a.w.ammo).toBe(HERO.clip);
  });
  it('spends one round a shot and hurts whoever is first in line', () => {
    const a = armed();
    const near = a.put('brawler', 160, 0, 999);
    const far = a.put('brawler', 260, 0, 999);
    a.tap('shoot', 16);
    expect(a.w.ammo).toBe(HERO.clip - 1);
    expect(near.hp).toBeLessThan(999);
    expect(far.hp).toBe(999);
  });
  it('will not hit someone well off the line', () => {
    const a = armed();
    const f = a.put('brawler', 160, 40, 999);
    a.tap('shoot', 16);
    expect(f.hp).toBe(999);
  });
  it('becomes a close-range finisher with two rounds', () => {
    const a = armed();
    const f = a.put('brawler', 34, 0, 60);
    a.tap('shoot', 50);
    expect(a.hits('foes').filter((h) => h.move === 'gunfu').length).toBeGreaterThanOrEqual(2);
    expect(f.hp).toBeLessThanOrEqual(0);
    expect(a.w.ammo).toBeGreaterThanOrEqual(HERO.clip - 2);
  });
  it('throws the empty gun and goes back to martial arts', () => {
    const a = armed();
    for (let i = 0; i < HERO.clip; i++) a.tap('shoot', 16);
    expect(a.w.ammo).toBe(0);
    expect(a.w.armed).toBe(true);
    const f = a.put('brawler', 150, 0, 999);
    a.tap('shoot', 50);
    expect(a.w.armed).toBe(false);
    expect(f.hp).toBeLessThan(999);
    a.tap('light', 4);
    expect(a.moves.at(-1)).toBe('jab');
  });
  it('does nothing at all when he has no gun', () => {
    const a = new Arena();
    a.tap('shoot', 20);
    expect(a.log.filter((e) => e.e === 'shot' || e.e === 'toss')).toHaveLength(0);
    expect(a.w.hero.state).toBe('idle');
  });
});

describe('gunmen', () => {
  const aimed = () => {
    const a = new Arena();
    const f = a.put('gunman', 200);
    f.ai.cool = 0;
    a.until(() => f.state === 'act', 200);
    expect(f.state).toBe('act');
    return { a, f };
  };
  it('track, lock, then fire, and hit anyone still on the line', () => {
    const { a } = aimed();
    const ev = a.run(AIM_TRACK + AIM_LOCK + 2);
    expect(ev.some((e) => e.e === 'shot' && !e.hero)).toBe(true);
    expect(a.hits('hero')).toHaveLength(1);
  });
  it('miss someone who steps off the line once it has locked', () => {
    const { a } = aimed();
    a.run(AIM_TRACK + 1);
    a.run(AIM_LOCK + 2, { y: 1 });
    expect(a.log.some((e) => e.e === 'shot' && !e.hero)).toBe(true);
    expect(a.hits('hero')).toHaveLength(0);
  });
  it.each([49, 56, 64, 73])('come forward and swing when they are pinned to the edge with the hero %i away', (gap) => {
    for (const seed of [3, 7, 11]) {
      const a = new Arena({ seed });
      const { w } = a;
      // a fight holds the camera still
      w.camMin = w.camMax = w.cam;
      const edge = w.cam + VIEW_W - EDGE.foe;
      w.hero.x = edge - gap;
      const f = a.put('gunman', gap);
      f.ai.cool = 0;
      a.until(() => f.state === 'attack' || f.state === 'act', 200);
      expect(f.state, `seed ${seed}`).toBe('attack');
    }
  });
});

describe('dodging', () => {
  it('goes clean through a blow, slows time and makes the next strike critical', () => {
    const a = new Arena();
    const f = a.put('brawler', 40, 0, 9999);
    a.w.begin(f, 'brawler.swing', a.w.foeMove('brawler.swing'));
    a.run(f.move!.hits[0]!.from - 5);
    a.tap('dash', 8);
    expect(a.hits('hero')).toHaveLength(0);
    expect(a.log.some((e) => e.e === 'perfect')).toBe(true);
    expect(a.w.primed).toBeGreaterThan(0);
    a.w.rng.chance = (p) => p >= 1;
    a.until(() => a.w.hero.state === 'idle', 60);
    a.stand(f, 40);
    a.tap('light', 10);
    expect(a.hits('foes').at(-1)?.crit).toBe(true);
    expect(a.w.primed).toBe(0);
  });
  it('does not protect him for the whole dash', () => {
    const a = new Arena();
    a.tap('dash', HERO.dashSafe[1]);
    expect(a.w.hero.state).toBe('dash');
    expect(a.w.hero.invuln).toBe(0);
  });
});

describe('Focus', () => {
  it('does nothing until the gauge is full', () => {
    const a = new Arena();
    a.w.focus = 99;
    a.tap('focus', 40);
    expect(a.w.focusOn()).toBe(false);
  });
  it('fills from strikes, then buys seven seconds of harder and faster fighting', () => {
    const a = new Arena();
    const f = a.put('brawler', 44, 0, 99999);
    a.run(600);
    expect(a.w.focus).toBe(0); // it never fills by itself
    for (let i = 0; i < 3000 && a.w.focus < FOCUS.max; i++) {
      a.run(1, { light: i % 4 < 2, x: Math.abs(f.x - a.w.hero.x) > 50 ? Math.sign(f.x - a.w.hero.x) : 0 });
    }
    expect(a.log.some((e) => e.e === 'focusready')).toBe(true);
    a.until(() => a.w.hero.state === 'idle', 120);
    const plain = a.hits('foes').find((h) => h.move === 'jab')!.dmg;
    a.tap('focus', 48);
    expect(a.w.focusOn()).toBe(true);
    const x = a.w.hero.x;
    const dir = f.x > x ? -1 : 1;
    a.run(20, { x: dir });
    expect(Math.abs(a.w.hero.x - x)).toBeGreaterThan(HERO.walkX * 20);
    a.stand(f, dir * 40);
    a.log.length = 0;
    a.tap('light', 8);
    expect(a.hits('foes')[0]!.dmg).toBeGreaterThan(plain);
    a.run(FOCUS.ticks);
    expect(a.w.focusOn()).toBe(false);
    expect(a.w.focus).toBeLessThan(FOCUS.max);
  });
});

describe('the suit', () => {
  it('climbs through all four tiers as damage is dealt and taken', () => {
    const a = new Arena();
    const f = a.put('brawler', 40, 0, 1e6);
    const jab = a.w.foeMove('brawler.jab').hits[0]!;
    for (let i = 0; i < 400 && a.w.tier < 3; i++) {
      a.w.hero.hp = a.w.hero.max;
      a.w.strike(a.w.hero, f, jab, 'jab', { byHero: true, force: true });
      if (i % 3 === 0) a.w.strike(f, a.w.hero, jab, 'brawler.jab', { byHero: false, force: true });
      a.w.set(f, 'idle', 'idle');
      a.w.set(a.w.hero, 'idle', 'idle');
      a.run(1);
    }
    const seen = a.log.flatMap((e) => (e.e === 'tier' ? [e.tier] : []));
    expect(seen).toEqual([1, 2, 3]);
    expect(a.w.gore).toBeGreaterThanOrEqual(TIER_AT[3]);
  });
  it('starts the next stage clean', () => {
    expect(new Arena().w.tier).toBe(0);
  });
});
