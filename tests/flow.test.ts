import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { InputBuffer, emptyPad, type Pad } from '../src/sim/rules';
import { Rng } from '../src/sim/rng';
import type { Ev } from '../src/sim/types';
import { EDGE, VIEW_W, World } from '../src/sim/world';

const walk = (w: World, ticks: number, pad: Partial<Pad> = {}, each: () => void = () => {}): Ev[] => {
  const out: Ev[] = [];
  for (let i = 0; i < ticks; i++) {
    w.step({ ...emptyPad(), ...pad });
    out.push(...w.events);
    w.events = [];
    each();
  }
  return out;
};
/** Knock out everybody on the street, so the flow can be watched without the fighting. */
const sweep = (w: World): void => {
  for (const f of w.foes()) if (f.hp > 0 && f.state !== 'enter') w.fling(Object.assign(f, { hp: 0 }), 2, 3);
  w.hero.hp = w.hero.max;
};

describe.each(STAGES)('$name', (stage) => {
  it('locks the street, sends each wave, then says GO, all the way to the boss', () => {
    const w = new World({ stage, seed: 3 });
    const seen: string[] = [];
    for (let i = 0; i < 60 * 240 && w.phase !== 'bossintro'; i++) {
      for (const e of walk(w, 1, w.phase === 'advance' ? { x: 1 } : {})) if (e.e === 'wave') seen.push(`${e.zone}.${e.wave}`);
        else if (e.e === 'go') seen.push('GO');
      if (w.phase === 'fight') sweep(w);
    }
    const want = stage.zones.slice(0, -1).flatMap((z, zi) => [...z.waves.map((_, wi) => `${zi}.${wi}`), 'GO']);
    expect(seen).toEqual(want);
    expect(w.phase).toBe('bossintro');
  });

  it('holds the camera and keeps the hero on screen while a wave is on', () => {
    const w = new World({ stage, seed: 3 });
    walk(w, 600, { x: 1 }, () => {
      // a pixel of give: two bodies shoving each other settle over a couple of ticks
      expect(w.hero.x).toBeGreaterThanOrEqual(w.cam + EDGE.hero - 1);
      expect(w.hero.x).toBeLessThanOrEqual(w.cam + VIEW_W - EDGE.hero + 1);
    });
    expect(w.phase).toBe('fight');
    expect(w.cam).toBe(stage.zones[0]!.cam);
  });

  it('has exactly one gunfight, with the sidearm lying on the way in and nowhere else', () => {
    const guns = stage.zones.filter((z) => z.gun);
    expect(guns).toHaveLength(1);
    const pick = stage.pickups.filter((p) => p.kind === 'gun');
    expect(pick).toHaveLength(1);
    // out of reach until the fight before is over, passed on the way in, and still on screen once the street locks
    const before = stage.zones[stage.zones.indexOf(guns[0]!) - 1]!;
    expect(pick[0]!.x).toBeGreaterThan(before.cam + VIEW_W);
    expect(pick[0]!.x).toBeGreaterThan(guns[0]!.cam + 24);
    expect(pick[0]!.x).toBeLessThan(guns[0]!.cam + 250);
    // and every wave of it has somebody armed
    for (const v of guns[0]!.waves) expect(v.spawns.some((s) => s.kind === 'gunman')).toBe(true);
  });

  it('uses at least three kinds of street furniture and at least four kinds of enemy', () => {
    expect(new Set(stage.props.map((p) => p.kind)).size).toBeGreaterThanOrEqual(3);
    expect(new Set(stage.zones.flatMap((z) => z.waves.flatMap((v) => v.spawns.map((s) => s.kind)))).size).toBeGreaterThanOrEqual(4);
  });

  it('starts cleanly from every zone', () => {
    stage.zones.forEach((_, zone) => {
      const w = new World({ stage, seed: 5, zone });
      const e = walk(w, 420, { x: 1 });
      expect(w.zone, `zone ${zone}`).toBe(zone);
      if (stage.zones[zone]!.gun) expect(w.armed).toBe(true);
      expect(e.some((k) => (stage.zones[zone]!.boss ? k.e === 'bossintro' : k.e === 'wave'))).toBe(true);
    });
  });

  it('brings on the boss, enrages it at half health and ends the stage when it falls', () => {
    const w = new World({ stage, seed: 5, zone: stage.zones.length - 1 });
    const log: Ev[] = [];
    const run = (n: number, pad: Partial<Pad> = {}): void => void log.push(...walk(w, n, pad));
    run(900, { x: 1 });
    expect(w.phase).toBe('boss');
    expect(w.boss!.kind).toBe(stage.boss);
    expect(log.filter((e) => e.e === 'bossstart')).toHaveLength(1);
    w.boss!.hp = Math.floor(w.boss!.max * 0.45);
    for (let i = 0; i < 900 && w.boss!.ai.phase === 0; i++) {
      w.hero.hp = w.hero.max;
      run(1);
    }
    expect(log.some((e) => e.e === 'bossphase')).toBe(true);
    for (let i = 0; i < 400 && w.boss!.invuln > 0; i++) run(1);
    w.boss!.hp = 1;
    w.boss!.invuln = 0;
    w.set(w.boss!, 'idle', 'idle');
    w.strike(w.hero, w.boss!, w.foeMove('brawler.swing').hits[0]!, 'test', { byHero: true, force: true });
    run(260);
    expect(w.phase).toBe('clear');
    expect(log.some((e) => e.e === 'clear')).toBe(true);
    expect(w.foes()).toHaveLength(0);
  });

  it('puts him back on his feet after a knock-down without losing the stage', () => {
    const w = new World({ stage, seed: 5, zone: 1 });
    walk(w, 400, { x: 1 });
    w.score = 1000;
    w.hero.hp = 1;
    w.hero.invuln = 0;
    w.set(w.hero, 'idle', 'idle');
    w.strike(w.foes()[0]!, w.hero, w.foeMove('brawler.swing').hits[0]!, 'brawler.swing', { byHero: false, force: true });
    const down = walk(w, 300);
    expect(down.some((e) => e.e === 'herodown')).toBe(true);
    expect(w.phase).toBe('down');
    const [zone, wave] = [w.zone, w.wave];
    w.revive();
    walk(w, 60);
    expect(w.phase).toBe('fight');
    expect([w.zone, w.wave]).toEqual([zone, wave]);
    expect(w.hero.hp).toBe(w.hero.max);
    expect(w.continues).toBe(1);
    expect(w.score).toBe(700);
  });
});

describe('street furniture and pickups', () => {
  it('goes from whole to damaged to wrecked and gives up what it holds', () => {
    const w = new World({ stage: STAGES[0]!, seed: 2 });
    const bin = w.props.find((p) => p.kind === 'bin' && p.drop)!;
    expect(bin.state).toBe(0);
    w.hitProp(bin, 6, 1, true);
    expect(bin.state).toBe(1);
    w.hitProp(bin, 99, 1, true);
    expect(bin.state).toBe(2);
    expect(w.pickups.some((p) => p.kind === bin.drop)).toBe(true);
    const before = w.score;
    w.hitProp(bin, 99, 1, true);
    expect(w.score).toBe(before);
  });
  it('heals him, but never past full', () => {
    const w = new World({ stage: STAGES[0]!, seed: 2 });
    w.hero.hp = 100;
    w.drop('pie', w.hero.x, w.hero.y, false);
    walk(w, 20);
    expect(w.hero.hp).toBe(w.hero.max);
    expect(w.pickups.some((p) => p.kind === 'pie')).toBe(false);
  });
});

describe('crowds', () => {
  it.each([['easy', 1], ['normal', 2], ['hard', 3]] as const)('on %s lets at most %i swing at once', (difficulty, most) => {
    const stage = { ...STAGES[0]!, pickups: [], props: [], zones: [{ cam: 2600, name: '', waves: [] }] };
    const w = new World({ stage, difficulty, seed: 9 });
    walk(w, 60, { x: 1 });
    for (let i = 0; i < 6; i++) w.fighters.push(w.make('brawler', w.hero.x + (i % 2 ? -1 : 1) * (60 + i * 20), w.hero.y + (i - 3) * 8));
    let peak = 0;
    walk(w, 1800, {}, () => {
      w.hero.hp = w.hero.max;
      peak = Math.max(peak, w.foes().filter((f) => f.ai.token).length);
    });
    expect(peak).toBe(most);
  });
});

describe('determinism', () => {
  const replay = (seed: number, inputs: number): string => {
    const w = new World({ stage: STAGES[1]!, seed });
    const r = new Rng(inputs);
    const pad = emptyPad();
    for (let i = 0; i < 3000; i++) {
      if (i % 6 === 0) Object.assign(pad, { x: r.chance(0.7) ? 1 : -1, y: r.int(-1, 1), light: r.chance(0.5), heavy: r.chance(0.3), dash: r.chance(0.1), jump: r.chance(0.06), shoot: false, focus: r.chance(0.05) });
      w.step(pad);
      w.events = [];
      if (w.phase === 'down') w.revive();
    }
    return JSON.stringify([w.tick, w.score, w.hero.hp, w.gore, w.fighters.map((f) => [f.kind, f.x, f.y, f.z, f.hp, f.state])]);
  };
  it('plays out identically from the same seed and the same presses', () => {
    expect(replay(11, 4)).toBe(replay(11, 4));
  });
  it('plays out differently from a different seed', () => {
    expect(replay(11, 4)).not.toBe(replay(12, 4));
  });
  it('never lets a held button repeat', () => {
    const i = new InputBuffer();
    let n = 0;
    for (let t = 0; t < 200; t++) {
      i.feed({ ...emptyPad(), light: true });
      if (i.take('light')) n++;
    }
    expect(n).toBe(1);
  });
});
