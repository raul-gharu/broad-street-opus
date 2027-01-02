/** The big wheel on Centenary Square, turning slowly behind the last fight of the night. */
import Phaser from 'phaser';
import { WHEEL } from '../data/scenery-late';
import { Z } from './screen';

const TAU = Math.PI * 2;
/** colour of the lights along each spoke, chasing each other round */
const LEDS = [0xff3c98, 0x38d8ff, 0xffc640, 0x9a60ff];

export class Wheel {
  private g: Phaser.GameObjects.Graphics;
  private pods: Phaser.GameObjects.Image[] = [];
  private a = 0;
  private t = 0;
  private was = -1;

  constructor(scene: Phaser.Scene, pod: string) {
    this.g = scene.add.graphics().setScrollFactor(WHEEL.sf).setDepth(Z.sky + 3.4);
    for (let i = 0; i < WHEEL.pods; i++) this.pods.push(scene.add.image(0, 0, pod).setOrigin(0.5, 0.1).setScrollFactor(WHEEL.sf).setDepth(Z.sky + 3.5));
  }
  /** `power` is how brightly it is lit, 0 to 1. Off screen it costs nothing. */
  update(s: number, scrollX: number, power: number): void {
    const { x, y, r, sf, pods } = WHEEL;
    const on = Math.abs(x - scrollX * sf - 320) < 320 + r + 20;
    this.g.setVisible(on);
    for (const p of this.pods) p.setVisible(on);
    if (!on) return;
    this.t += s;
    this.a += s * 0.1;
    this.pods.forEach((p, i) => {
      const t = this.a + (i / pods) * TAU;
      p.setPosition(Math.round(x + Math.cos(t) * r), Math.round(y + Math.sin(t) * r)).setTint(power > 0.5 ? 0xffffff : 0x504870);
    });
    // the frame only needs drawing again when it has moved a little
    const step = Math.floor(this.t * 20);
    if (step === this.was) return;
    this.was = step;
    const g = this.g.clear();
    const dim = 0.25 + 0.75 * power;
    g.lineStyle(3, 0x1a1634, 1).strokeCircle(x, y, r).lineStyle(2, 0x1a1634, 1).strokeCircle(x, y, r - 7);
    g.lineStyle(5, 0x15122c, 1).lineBetween(x, y, x - 46, 236).lineBetween(x, y, x + 46, 236);
    for (let i = 0; i < pods; i++) {
      const t = this.a + (i / pods) * TAU;
      const cx = Math.cos(t);
      const cy = Math.sin(t);
      g.lineStyle(1, 0x3a3468, 1).lineBetween(x + cx * 8, y + cy * 8, x + cx * r, y + cy * r);
      if (i % 2 === 0) this.run(cx, cy, i, dim);
    }
    // and a ring that changes colour all at once
    const c = LEDS[Math.floor(this.t * 0.45) % 4]!;
    g.fillStyle(c, dim);
    for (let i = 0; i < 48; i++) {
      const t = (i / 48) * TAU + this.a;
      if ((i + step) % 3) g.fillRect(Math.round(x + Math.cos(t) * (r - 3)) - 1, Math.round(y + Math.sin(t) * (r - 3)) - 1, 2, 2);
    }
    g.fillStyle(0x15122c, 1).fillCircle(x, y, 8).fillStyle(c, dim).fillCircle(x, y, 4);
  }
  /** A run of lights going outwards along every other spoke. */
  private run(cx: number, cy: number, i: number, dim: number): void {
    const { x, y, r } = WHEEL;
    const k = (this.t * 0.5 + i * 0.13) % 1;
    this.g.fillStyle(LEDS[(i / 2) % 4]!, dim);
    for (let j = 0; j < 5; j++) {
      const d = 12 + ((k * (r - 14) + j * 15) % (r - 14));
      this.g.fillRect(Math.round(x + cx * d) - 1, Math.round(y + cy * d) - 1, 2, 2);
    }
  }
}
