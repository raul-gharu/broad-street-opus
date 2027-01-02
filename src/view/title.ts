/** The title picture: Broad Street in the rain, the last tram, and one man in what is left of a cream suit. */
import Phaser from 'phaser';
import { TITLE_GLOWS } from '../data/scenery';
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
    for (const g of TITLE_GLOWS) this.glows.push({ im: light(this, g.x, g.y, g.r, g.color, g.a, g.ry ?? 1), a: g.a, s: g.x * 0.7 });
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
