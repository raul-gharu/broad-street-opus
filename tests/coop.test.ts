/** Two, three and four people on one street. The browser game has one player; these rules are for the Roblox version. */
import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { Rng } from '../src/sim/rng';
import { emptyPad, type Pad } from '../src/sim/rules';
import { World } from '../src/sim/world';
import { masher, skilled } from '../tools/qa/bots';

/** Everybody plays at once. Returns the finished world, or throws if it never finishes. */
function together(players: number, stage: (typeof STAGES)[number], seed: number, each?: (w: World) => void): World {
  const w = new World({ stage, seed, players });
  const bots = Array.from({ length: players }, (_, i) => ({ bot: i % 2 ? masher : skilled, rng: new Rng(seed * 31 + i), mem: {} as Record<string, number> }));
  for (let i = 0; i < 60 * 900; i++) {
    const pads: Pad[] = bots.map((b, k) => {
      w.as(k);
      return b.bot(w, b.rng, b.mem);
    });
    w.stepAll(pads);
    each?.(w);
    if (w.events.some((e) => e.e === 'clear')) return w;
    w.events.length = 0;
    if (w.phase === 'down') w.revive();
  }
  throw new Error(`${stage.id} with ${players} never finished: ${w.phase}, zone ${w.zone}, wave ${w.wave}`);
}
const settle = (w: World): void => {
  w.as(0);
};

describe('a street shared', () => {
  for (const stage of STAGES)
    for (const players of [2, 4])
      it(`${stage.name} can be finished by ${players}`, () => {
        const w = together(players, stage, 5, (v) => {
          for (const f of v.fighters) if (!Number.isFinite(f.x + f.y + f.z + f.hp)) throw new Error(`${f.kind} is nowhere`);
          for (const h of v.heroes) if (h.x < v.cam || h.x > v.cam + 640) throw new Error('a player was left behind');
        });
        settle(w);
        // everybody did something
        for (let i = 0; i < players; i++) {
          w.as(i);
          expect(w.score).toBeGreaterThan(0);
          expect(w.hero.ai.who).toBe(i);
        }
      }, 60_000);

  it('keeps each player\'s things apart', () => {
    const w = new World({ stage: STAGES[0]!, players: 3 });
    for (let i = 0; i < 3; i++) {
      w.as(i);
      w.score = 100 * (i + 1);
      w.addGore(i * 30);
    }
    w.as(0);
    expect([w.score, w.tier]).toEqual([100, 0]);
    w.as(2);
    expect([w.score, w.tier]).toEqual([300, 1]);
    w.as(1);
    expect(w.hero).toBe(w.heroes[1]);
  });

  it('never lets one player hit another', () => {
    const w = new World({ stage: STAGES[0]!, players: 2 });
    for (let t = 0; t < 400 && w.phase === 'advance'; t++) {
      w.heroes[1]!.x = w.heroes[0]!.x + 24;
      w.heroes[1]!.y = w.heroes[0]!.y;
      w.stepAll([{ ...emptyPad(), light: t % 20 < 3, heavy: t % 90 > 84 }, emptyPad()]);
    }
    expect(w.heroes[1]!.hp).toBe(w.heroes[1]!.max);
  });

  it('gets a fallen player up again while a friend is standing, and stops when nobody is', () => {
    const w = new World({ stage: STAGES[0]!, players: 2 });
    const drop = (i: number): void => {
      w.heroes[i]!.hp = 0;
      w.set(w.heroes[i]!, 'dead', 'down');
    };
    drop(1);
    for (let t = 0; t < 470; t++) w.stepAll([emptyPad(), emptyPad()]);
    expect(w.heroes[1]!.state).toBe('dead');
    expect(w.phase).not.toBe('down');
    for (let t = 0; t < 60; t++) w.stepAll([emptyPad(), emptyPad()]);
    expect(w.heroes[1]!.hp).toBeGreaterThan(50);
    drop(0);
    drop(1);
    for (let t = 0; t < 80; t++) w.stepAll([emptyPad(), emptyPad()]);
    expect(w.phase).toBe('down');
    w.revive();
    expect(w.heroes.every((h) => h.hp === h.max)).toBe(true);
  });

  it('carries on when somebody goes home, and leaves him where he fell', () => {
    // at all sorts of moments: mid-air, holding somebody, being held, flat on his back
    const was = new Set<string>();
    for (let seed = 1; seed <= 24; seed++) {
      const stage = STAGES[seed % STAGES.length]!;
      const at = 300 + seed * 97;
      let gone = false;
      const w = together(3, stage, seed, (v) => {
        if (!gone && v.tick > at && (seed % 4 > 0 || v.boss)) {
          gone = true;
          was.add(v.heroes[1]!.state);
          v.leave(1);
        }
        if (gone && (v.heroes[1]!.hp > 0 || v.heroes[1]!.state !== 'dead')) throw new Error(`he got up again: ${v.heroes[1]!.state}`);
      });
      expect(gone).toBe(true);
      expect(w.heroes[0]!.hp > 0 || w.heroes[2]!.hp > 0).toBe(true);
      expect(w.seats.every((t) => t.held === null || t.held.state !== 'held' || t.hero.hp > 0)).toBe(true);
    }
    expect(was.size).toBeGreaterThan(4);
  }, 120_000);

  it('is not over until the last player left has fallen', () => {
    const w = new World({ stage: STAGES[0]!, players: 2 });
    w.leave(0);
    for (let t = 0; t < 600; t++) w.stepAll([emptyPad(), emptyPad()]);
    expect(w.phase).not.toBe('down');
    w.heroes[1]!.hp = 0;
    w.set(w.heroes[1]!, 'dead', 'down');
    for (let t = 0; t < 80; t++) w.stepAll([emptyPad(), emptyPad()]);
    expect(w.phase).toBe('down');
    w.revive();
    expect([w.heroes[0]!.hp, w.heroes[1]!.hp]).toEqual([0, w.heroes[1]!.max]);
  });

  it('sends more of them, and a tougher boss', () => {
    const count = (players: number): number => {
      const w = new World({ stage: STAGES[0]!, players });
      for (let t = 0; t < 200 && w.phase === 'advance'; t++) w.stepAll(Array.from({ length: players }, () => ({ ...emptyPad(), x: 1 })));
      return w.pending.length + w.foes().length;
    };
    expect(count(2)).toBeGreaterThan(count(1));
    expect(count(4)).toBeGreaterThan(count(2));
    const boss = (players: number): number => new World({ stage: STAGES[0]!, players }).make('anvil', 0, 0).max;
    expect(boss(2)).toBeGreaterThan(boss(1) * 1.5);
  });
});
