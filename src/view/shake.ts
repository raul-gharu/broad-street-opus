/**
 * Trauma-based screen shake. Hits add trauma, the shake is trauma squared, and it drains in real seconds, so it
 * keeps settling during hit-stop and slow motion. This is the only thing in the game that shakes the camera.
 */
import { snap } from './screen';

const DRAIN = 1.7; // trauma per real second
const REACH = 9;

export class Shake {
  trauma = 0;
  x = 0;
  y = 0;
  private t = 0;
  /** 1 normally, 0.2 with Reduce Shake on */
  scale = 1;

  add(v: number): void {
    this.trauma = Math.min(1, this.trauma + v);
  }
  update(realMs: number): void {
    const s = realMs / 1000;
    this.t += s;
    this.trauma = Math.max(0, this.trauma - DRAIN * s);
    const k = this.trauma * this.trauma * REACH * this.scale;
    const t = this.t * 38;
    this.x = snap(k * noise(t));
    this.y = snap(k * 0.62 * noise(t + 97.3));
  }
}
/** Smooth value noise in -1..1. */
function noise(t: number): number {
  const i = Math.floor(t);
  const f = t - i;
  const u = f * f * (3 - 2 * f);
  return (hash(i) * (1 - u) + hash(i + 1) * u) * 2 - 1;
}
function hash(n: number): number {
  const v = Math.sin(n * 127.1 + 74.7) * 43758.5453;
  return v - Math.floor(v);
}
