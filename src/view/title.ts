/** The title picture: Birmingham at dusk, one man in a cream suit, light moving on the wet road. */
import Phaser from 'phaser';
import { light, makeLights } from './backdrop';
import { LOOKS, addGrade, type GradeController } from './grade';
import { H, W, useGrid } from './screen';

interface Drop { im: Phaser.GameObjects.Image; x: number; y: number; v: number }

export class Title extends Phaser.Scene {
  private drops: Drop[] = [];
  private glows: { im: Phaser.GameObjects.Image; a: number; s: number }[] = [];
  private grade: GradeController | null = null;
  private logo!: Phaser.GameObjects.Image;
  private art!: Phaser.GameObjects.Image;
  private t = 0;

  constructor() {
    super('Title');
  }
  create(): void {
    makeLights(this);
    const cam = this.cameras.main;
    useGrid(cam);
    this.t = 0;
    this.art = this.add.image(0, 0, 'title').setOrigin(0);
    this.drops = [];
    this.glows = [];
    // the shop signs and street lamps, breathing on the wet
    const at: [number, number, number, number, number, number][] = [
      [110, 318, 90, 0xff3c90, 0.22, 0.4], [240, 268, 80, 0xffb060, 0.2, 0.36], [372, 316, 70, 0x40e0ff, 0.2, 0.42], [120, 214, 130, 0xffb050, 0.22, 0.6], [560, 236, 60, 0xffa040, 0.14, 0.5], [300, 238, 70, 0xffc070, 0.16, 0.4],
    ];
    for (const [x, y, r, c, a, ry] of at) this.glows.push({ im: light(this, x, y, r, c, a, ry), a, s: x * 0.7 });
    for (let i = 0; i < 46; i++) {
      const im = this.add.image(0, 0, 'fx', 'rain').setAlpha(0.2 + (i % 3) * 0.09).setTint(0xc8d8ff);
      this.drops.push({ im, x: Math.random() * (W + 80), y: Math.random() * H, v: 360 + (i % 3) * 110 });
    }
    this.logo = this.add.image(30, 26, 'logo').setOrigin(0);
    this.grade = addGrade(this, LOOKS.title);
    cam.fadeIn(500, 7, 6, 12);
  }
  override update(_now: number, delta: number): void {
    const s = Math.min(delta, 60) / 1000;
    this.t += s;
    for (const d of this.drops) {
      d.y += d.v * s;
      d.x -= d.v * 0.27 * s;
      if (d.y > H + 10) {
        d.y = -16;
        d.x = Math.random() * (W + 90);
      }
      d.im.setPosition(d.x, d.y);
    }
    for (const g of this.glows) g.im.setAlpha(g.a * (1 + 0.35 * Math.sin(this.t * 1.6 + g.s) + 0.12 * Math.sin(this.t * 9 + g.s)));
    this.logo.setY(26 + Math.round(Math.sin(this.t * 1.1) * 1.5));
    if (this.grade) this.grade.time = this.t;
    this.art.setAlpha(1);
  }
}
