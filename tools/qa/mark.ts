/** One number that stands for a whole fight, for golden.ts and for checking the Roblox version against this one. */
import type { World } from '../../src/sim/world';

const MOD = 2 ** 31 - 1;
/** Folds numbers into one. Small enough to stay exact in any language that has doubles. */
export class Mark {
  v = 7;
  add(n: number): void {
    this.v = (this.v * 131 + (Math.floor(n * 256) % 65521) + 65521) % MOD;
  }
  word(s: string): void {
    for (let i = 0; i < s.length; i++) this.add(s.charCodeAt(i));
  }
}
export function fold(m: Mark, w: World): void {
  m.add(w.tick);
  m.add(w.cam);
  m.add(w.score);
  m.add(w.focus);
  m.add(w.style);
  for (const f of w.fighters) {
    m.add(f.x);
    m.add(f.y);
    m.add(f.z);
    m.add(f.hp);
    m.add(f.animT);
    m.word(f.anim);
  }
  m.add(w.hazards.length * 100 + w.pickups.length * 10 + w.events.length);
}
