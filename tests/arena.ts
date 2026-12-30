/** A quiet street for testing one thing at a time: no waves, no furniture, and enemies who stand where they are put. */
import { STAGES, type StageDef } from '../src/data/stages';
import { emptyPad, type Button, type Pad } from '../src/sim/rules';
import type { Ev, Fighter, Kind } from '../src/sim/types';
import { World, type WorldOptions } from '../src/sim/world';

const QUIET: StageDef = { ...STAGES[0]!, props: [], pickups: [], zones: [{ cam: 2600, name: 'Nowhere', waves: [] }] };

export class Arena {
  readonly w: World;
  /** everything that has happened so far, in order */
  readonly log: Ev[] = [];
  constructor(o: Partial<WorldOptions> & { crits?: boolean } = {}) {
    this.w = new World({ stage: QUIET, seed: 7, ...o });
    if (!o.crits) this.w.rng.chance = () => false;
    this.run(30);
    this.log.length = 0;
  }
  /** Someone `dx` px in front of the hero and `dy` px up or down the street, standing still. */
  put(kind: Kind, dx: number, dy = 0, hp?: number): Fighter {
    const f = this.w.make(kind, this.w.hero.x + dx, this.w.hero.y + dy);
    if (hp !== undefined) f.hp = f.max = hp;
    f.face = dx > 0 ? -1 : 1;
    this.still(f);
    this.w.fighters.push(f);
    return f;
  }
  /** Put someone already here back on their feet, `dx` px from the hero, ready to be hit. */
  stand(f: Fighter, dx: number): void {
    f.x = this.w.hero.x + dx;
    f.y = this.w.hero.y;
    f.z = f.vx = f.vy = f.vz = f.invuln = f.juggle = 0;
    this.w.set(f, 'idle', 'idle');
    this.still(f);
  }
  still(f: Fighter): void {
    f.ai.cool = 1e9;
    f.ai.think = 1e9;
    f.ai.goal = 'hold';
  }
  run(ticks: number, pad: Partial<Pad> = {}): Ev[] {
    const out: Ev[] = [];
    for (let i = 0; i < ticks; i++) {
      this.w.step({ ...emptyPad(), ...pad });
      out.push(...this.w.events);
      this.w.events = [];
    }
    this.log.push(...out);
    return out;
  }
  /** One press and release, then wait. */
  tap(b: Button, wait = 0, pad: Partial<Pad> = {}): Ev[] {
    return [...this.run(2, { ...pad, [b]: true }), ...this.run(wait, pad)];
  }
  until(done: () => boolean, max = 600, pad: Partial<Pad> = {}): Ev[] {
    const out: Ev[] = [];
    for (let i = 0; i < max && !done(); i++) out.push(...this.run(1, pad));
    return out;
  }
  /** Names of the moves the hero has thrown. */
  get moves(): string[] {
    return this.log.flatMap((e) => (e.e === 'swing' && e.hero ? [e.move] : []));
  }
  hits(on: 'hero' | 'foes'): Extract<Ev, { e: 'hit' }>[] {
    return this.log.filter((e): e is Extract<Ev, { e: 'hit' }> => e.e === 'hit' && e.onHero === (on === 'hero'));
  }
}
