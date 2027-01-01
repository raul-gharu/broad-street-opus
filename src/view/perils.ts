/** Draws what is on its way: tiles off a roof, lightning about to land, a crack in the road, rifle sights, wind and the late tram. */
import Phaser from 'phaser';
import { TRAM } from '../sim/hazards';
import type { Hazard } from '../sim/types';
import { FLOOR0, type World } from '../sim/world';
import { light } from './backdrop';
import { W, Z, lerp } from './screen';

const TAU = Math.PI * 2;
const RAIL = (FLOOR0 + TRAM.front) / 2;
/** ticks a tile takes to come down, once it is in sight */
const DROP = 20;

/** One clay roof tile, drawn once. */
function tileTexture(scene: Phaser.Scene): void {
  if (scene.textures.exists('rooftile')) return;
  const c = scene.textures.createCanvas('rooftile', 16, 11)!;
  const q = c.context;
  const box = (x: number, y: number, w: number, h: number, f: string): void => {
    q.fillStyle = f;
    q.fillRect(x, y, w, h);
  };
  box(0, 0, 16, 11, '#1c0e16');
  box(1, 1, 14, 9, '#8c4030');
  box(1, 1, 14, 2, '#cc7048');
  box(1, 8, 14, 2, '#5a2424');
  box(7, 3, 1, 5, '#5a2424');
  c.refresh();
}

export class Perils {
  private g: Phaser.GameObjects.Graphics;
  /** lines on the ground, under everybody's feet */
  private low: Phaser.GameObjects.Graphics;
  private tiles = new Map<number, Phaser.GameObjects.Image>();
  private tram: Phaser.GameObjects.Image | null = null;
  private beam: Phaser.GameObjects.Image[] = [];

  constructor(private scene: Phaser.Scene, private w: World, tram: string | null) {
    tileTexture(scene);
    this.g = scene.add.graphics().setDepth(Z.air - 3);
    this.low = scene.add.graphics().setDepth(Z.mark + 0.5);
    if (!tram) return;
    this.tram = scene.add.image(0, 0, tram).setOrigin(0.5, 1).setDepth(Z.street + TRAM.front - 2).setVisible(false);
    for (const [r, a, ry] of [[120, 0.9, 0.5], [256, 0.5, 0.42]] as const) this.beam.push(light(scene, 0, 0, r, 0xe8f2ff, a, ry).setDepth(Z.street + TRAM.front - 1).setVisible(false));
  }

  draw(a: number, now: number, calm: boolean): void {
    const { w } = this;
    const g = this.g.clear();
    const low = this.low.clear();
    const live = new Set<number>();
    let tram: Hazard | null = null;
    for (const z of w.hazards) {
      const t = z.t + a;
      const left = z.at - t;
      if (z.kind === 'tram') tram = z;
      else if (z.kind === 'tile') {
        live.add(z.id);
        this.tile(z, left);
      } else if (z.kind === 'bolt') {
        // the air goes thin and bright above the spot
        const k = Math.max(0, 1 - left / z.at);
        const n = calm ? 1 : 0.6 + 0.4 * Math.sin(now * 0.05 + z.id);
        g.fillStyle(0xc8b8ff, 0.12 * k * n).fillRect(z.x - 7, 0, 14, z.y).fillStyle(0xffffff, 0.3 * k * n).fillRect(z.x - 1, 0, 2, z.y);
      } else if (z.kind === 'volley') {
        const locked = left < 15;
        const pulse = calm ? 1 : Math.floor(now / 50) % 2 ? 1 : 0.5;
        const y = z.y - 60;
        g.lineStyle(1, locked ? 0xffd0c0 : 0xff4438, locked ? pulse : 0.6).lineBetween(w.cam, y, w.cam + W, y);
        if (locked) g.lineStyle(3, 0xff2a20, 0.28 * pulse).lineBetween(w.cam, y, w.cam + W, y);
        low.lineStyle(1, 0xff4438, locked ? 0.9 * pulse : 0.45).lineBetween(w.cam, z.y, w.cam + W, z.y);
      } else if (z.kind === 'shock' && left <= 0) {
        const x = lerp(z.px, z.x, a);
        low.fillStyle(0xffb050, 0.7).fillRect(x - 12, z.y - 2, 24, 4).fillStyle(0xfff0c8, 0.9).fillRect(x - 5, z.y - 1, 10, 2);
      }
    }
    for (const [id, im] of this.tiles)
      if (!live.has(id)) {
        im.destroy();
        this.tiles.delete(id);
      }
    this.wind(low, g, now, calm);
    this.line(tram, a, now, calm);
  }

  private tile(z: Hazard, left: number): void {
    let im = this.tiles.get(z.id);
    if (!im) this.tiles.set(z.id, (im = this.scene.add.image(0, 0, 'rooftile').setVisible(false)));
    if (left > DROP) return;
    im.setVisible(true).setPosition(z.x + left * (z.id % 2 ? 1.3 : -1.3), z.y - 4 - left * 15).setDepth(Z.street + z.y + 2).setAngle(Math.floor(left / 2) * 45);
  }

  /** Rings of wind round Tempest while he spins. */
  private wind(low: Phaser.GameObjects.Graphics, g: Phaser.GameObjects.Graphics, now: number, calm: boolean): void {
    const b = this.w.boss;
    if (!b || b.state !== 'act' || (b.ai.pattern !== 'whirl' && b.ai.pattern !== 'coil')) return;
    const coil = b.ai.pattern === 'coil';
    const k = coil ? Math.min(1, b.ai.tick / 30) : 1;
    const spin = (calm ? 0.35 : 1) * now * 0.012 * (coil ? 0.5 : 1);
    for (let i = 0; i < 5; i++) {
      const up = i * 21 + 5;
      const r = (coil ? 62 - 20 * k : 44) + i * 5 + Math.sin(now * 0.006 + i) * 3;
      const from = spin + i * 1.9;
      const out = i === 0 ? low : g;
      out.lineStyle(i % 2 ? 1 : 2, i % 2 ? 0xffffff : 0x8cf0cc, (i % 2 ? 0.75 : 0.55) * k);
      let px = 0;
      let py = 0;
      for (let j = 0; j <= 12; j++) {
        const t = from + (j / 12) * TAU * 0.62;
        const x = b.x + Math.cos(t) * r;
        const y = b.y - up + Math.sin(t) * r * 0.3;
        if (j) out.lineBetween(px, py, x, y);
        px = x;
        py = y;
      }
    }
  }

  private line(z: Hazard | null, a: number, now: number, calm: boolean): void {
    const t = this.tram;
    if (!t) return;
    const coming = !!z && z.t >= z.at;
    t.setVisible(coming);
    for (const b of this.beam) b.setVisible(!!z);
    if (!z) return;
    const dir = Math.sign(z.vx);
    const x = lerp(z.px, z.x, a);
    if (coming) t.setPosition(Math.round(x), TRAM.front - 2).setFlipX(dir < 0);
    // its lights come round the corner well before it does
    const nose = coming ? x + dir * (TRAM.half + 4) : dir > 0 ? this.w.cam - 30 : this.w.cam + W + 30;
    const k = coming ? 1 : Math.min(1, z.t / z.at) * (calm ? 0.9 : 0.8 + 0.2 * Math.sin(now * 0.02));
    this.beam.forEach((b, i) => b.setPosition(nose + dir * (i ? 120 : 20), RAIL - 24 + i * 16).setAlpha((i ? 0.5 : 0.9) * k));
  }

  destroy(): void {
    for (const im of this.tiles.values()) im.destroy();
    this.tiles.clear();
  }
}
