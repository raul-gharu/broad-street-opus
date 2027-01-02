import { mul32 } from './num';

/** Small seeded generator (mulberry32). The whole simulation draws from one of these, so a seed replays exactly. */
export class Rng {
  private s: number;
  constructor(seed: number) {
    this.s = seed >>> 0;
  }
  next(): number {
    this.s = (this.s + 0x6d2b79f5) % 4294967296;
    let t = this.s;
    t = mul32((t ^ (t >>> 15)) >>> 0, (t | 1) >>> 0);
    t = (t ^ ((t + mul32((t ^ (t >>> 7)) >>> 0, (t | 61) >>> 0)) % 4294967296)) >>> 0;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  range(a: number, b: number): number {
    return a + (b - a) * this.next();
  }
  int(a: number, b: number): number {
    return Math.floor(this.range(a, b + 1));
  }
  chance(p: number): boolean {
    return this.next() < p;
  }
  pick<T>(list: readonly T[]): T {
    return list[Math.floor(this.next() * list.length)]!;
  }
  sign(): 1 | -1 {
    return this.next() < 0.5 ? -1 : 1;
  }
}
