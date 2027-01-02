/** Short-lived marks on the world: impact stars, dust, blood, brass, tracers and floating words. */
import Phaser from 'phaser';
import { CHIPS, EFFECT_FRAMES } from '../data/effects';
import { readySheet, type SheetData } from './sheet';
import { light } from './backdrop';
import { STAIN, Z, clamp } from './screen';
import { CAPTION, FIELD, ink, settle, type Box, type Pull } from './settle';

export interface PlayOptions { flip?: boolean; depth?: number; scale?: number; tint?: number; add?: boolean; alpha?: number; angle?: number; rate?: number }
interface Anim { im: Phaser.GameObjects.Image; name: string; n: number; t: number; rate: number }
interface Bit { im: Phaser.GameObjects.Image; x: number; y: number; z: number; vx: number; vy: number; vz: number; t: number; life: number; spin: string[]; g: number; fade: boolean }
interface Word { tx: Phaser.GameObjects.BitmapText; t: number; life: number; vy: number; y: number; room: Box }
export interface WordOptions { font?: string; tint?: number; life?: number; vy?: number; pull?: Pull }
interface Fade { im: Phaser.GameObjects.Image | Phaser.GameObjects.Rectangle | Phaser.GameObjects.Graphics; t: number; life: number; a: number; grow?: number; sx?: number; sy?: number }

const MAX_STAINS = 110;

export class Fx {
  private anims: Anim[] = [];
  private bits: Bit[] = [];
  private words: Word[] = [];
  private fades: Fade[] = [];
  private stains: Phaser.GameObjects.Image[] = [];
  private free: Phaser.GameObjects.Image[] = [];
  private sheet: SheetData;

  constructor(private scene: Phaser.Scene) {
    this.sheet = readySheet(scene, 'fx');
  }

  private image(frame: string): Phaser.GameObjects.Image {
    const im = this.free.pop() ?? this.scene.add.image(0, 0, 'fx', frame);
    im.setVisible(true).setAlpha(1).setScale(1).setAngle(0).setTint(0xffffff).setTintMode(Phaser.TintModes.MULTIPLY).setBlendMode(Phaser.BlendModes.NORMAL).setScrollFactor(1);
    this.frame(im, frame, false);
    return im;
  }
  private frame(im: Phaser.GameObjects.Image, frame: string, flip: boolean): void {
    const f = this.sheet.frames[frame]!;
    im.setTexture('fx', frame).setFlipX(flip).setOrigin((flip ? f.w - f.px : f.px) / f.w, f.py / f.h);
  }
  private give(im: Phaser.GameObjects.Image): void {
    im.setVisible(false);
    this.free.push(im);
  }

  /** Play one of the baked effect animations. x, y are screen-plane world coordinates (y already includes height). */
  play(name: string, x: number, y: number, o: PlayOptions = {}): void {
    const im = this.image(`${name}0`);
    im.setPosition(Math.round(x), Math.round(y)).setDepth(o.depth ?? Z.air).setScale(o.scale ?? 1).setAlpha(o.alpha ?? 1).setAngle(o.angle ?? 0);
    if (o.flip) this.frame(im, `${name}0`, true);
    if (o.tint !== undefined) im.setTint(o.tint);
    if (o.add) im.setBlendMode(Phaser.BlendModes.ADD);
    this.anims.push({ im, name, n: EFFECT_FRAMES[name] ?? 1, t: 0, rate: o.rate ?? 3 });
  }

  stain(x: number, y: number, big: boolean): void {
    const n = Math.floor(Math.random() * (big ? 6 : 3));
    let im: Phaser.GameObjects.Image;
    if (STAIN > 0) im = this.image('stain0').setDepth(Z.stain);
    else if (this.stains.length >= MAX_STAINS) im = this.stains.shift()!;
    else im = this.scene.add.image(0, 0, 'fx', 'stain0').setDepth(Z.stain);
    this.frame(im, `stain${n}`, Math.random() < 0.5);
    im.setPosition(Math.round(x), Math.round(clamp(y, 243, 352))).setAlpha(0.82).setScale(1);
    if (STAIN > 0) this.fades.push({ im, t: 0, life: STAIN, a: 0.82 });
    else this.stains.push(im);
  }

  private bit(frames: string[], x: number, y: number, z: number, vx: number, vz: number, life: number, o: { g?: number; vy?: number; add?: boolean; tint?: number; fade?: boolean; depth?: number } = {}): void {
    if (this.bits.length > 160) return;
    const im = this.image(frames[0]!);
    if (o.add) im.setBlendMode(Phaser.BlendModes.ADD);
    if (o.tint !== undefined) im.setTint(o.tint);
    im.setDepth(o.depth ?? Z.street + y + 2);
    this.bits.push({ im, x, y, z, vx, vy: o.vy ?? 0, vz, t: 0, life, spin: frames, g: o.g ?? 0.3, fade: o.fade ?? true });
  }
  sparks(x: number, y: number, z: number, n: number, dir: number, tint = 0xffd070): void {
    for (let i = 0; i < n; i++) this.bit(['spark'], x, y, z, dir * (1 + Math.random() * 3.4) + (Math.random() - 0.5) * 2, 1 + Math.random() * 3, 16 + Math.random() * 14, { add: true, tint });
  }
  /** Sweat and blood: droplets that leave a mark where they land. */
  blood(x: number, y: number, z: number, dir: number, heavy: boolean): void {
    this.play(heavy ? 'gorb' : 'gore', x, y - z, { flip: dir < 0, depth: Z.street + y + 1.5, rate: 3 });
    const n = heavy ? 3 : Math.random() < 0.55 ? 1 : 0;
    for (let i = 0; i < n; i++) this.stain(x + dir * (8 + Math.random() * 46), y + (Math.random() - 0.4) * 14, heavy);
  }
  casing(x: number, y: number, z: number, dir: number): void {
    this.bit(['casing0', 'casing1', 'casing2', 'casing3'], x, y, z, -dir * (0.8 + Math.random() * 0.9), 2.4 + Math.random(), 150, { fade: false });
  }
  debris(x: number, y: number, stuff: string, dir: number, n: number): void {
    const kinds = CHIPS[stuff] ?? [0];
    for (let i = 0; i < n; i++) {
      const k = kinds[i % kinds.length]!;
      this.bit([`chip${k}0`, `chip${k}1`, `chip${k}2`, `chip${k}1`], x + (Math.random() - 0.5) * 22, y, 8 + Math.random() * 30, dir * (0.6 + Math.random() * 2.4) + (Math.random() - 0.5) * 2, 1.6 + Math.random() * 2.6, 60 + Math.random() * 40);
    }
  }

  tracer(x0: number, x1: number, y: number, z: number, hero: boolean): void {
    const w = Math.abs(x1 - x0);
    const line = this.scene.add.rectangle(Math.min(x0, x1), y - z, w, 1, hero ? 0xfff0b0 : 0xffb090).setOrigin(0, 0.5).setDepth(Z.street + y + 3).setBlendMode(Phaser.BlendModes.ADD);
    const glow = this.scene.add.rectangle(Math.min(x0, x1), y - z, w, 3, hero ? 0xffa030 : 0xff5030, 0.5).setOrigin(0, 0.5).setDepth(Z.street + y + 2.9).setBlendMode(Phaser.BlendModes.ADD);
    this.fades.push({ im: line, t: 0, life: 6, a: 1 }, { im: glow, t: 0, life: 8, a: 0.5 });
  }
  /** A bloom of light for a moment: muzzle flashes, criticals, breaking glass. */
  flare(x: number, y: number, r: number, color: number, a: number, life = 8): void {
    this.fades.push({ im: light(this.scene, x, y, r, color, a).setDepth(Z.air - 1), t: 0, life, a });
  }
  /** A still copy of a sprite, left behind and fading. */
  ghost(src: Phaser.GameObjects.Image, tint: number, a: number, life: number): void {
    const im = this.scene.add.image(src.x, src.y, src.texture.key, src.frame.name).setOrigin(src.originX, src.originY).setFlipX(src.flipX).setDepth(src.depth - 0.6);
    im.setTint(tint).setTintMode(Phaser.TintModes.FILL).setAlpha(a);
    this.fades.push({ im, t: 0, life, a });
  }
  band(x0: number, x1: number, y: number, h: number, color: number, a: number, life: number): void {
    const im = this.scene.add.rectangle(Math.min(x0, x1), y, Math.abs(x1 - x0), h, color, 1).setOrigin(0, 0.5).setDepth(Z.mark).setBlendMode(Phaser.BlendModes.ADD).setAlpha(a);
    this.fades.push({ im, t: 0, life, a });
  }
  /** The road opening up: a dark split with the light going out of it. */
  fissure(x: number, y: number, dir: number): void {
    for (let i = 0; i < 3; i++) {
      const dark = this.scene.add.rectangle(x - dir * (i * 9) + (Math.random() - 0.5) * 6, y + (Math.random() - 0.5) * 7, 10 + Math.random() * 12, 2, 0x07060c).setDepth(Z.stain + 0.5);
      const hot = this.scene.add.rectangle(dark.x, dark.y, dark.width * 0.7, 1, 0xff9a3c).setDepth(Z.stain + 0.6).setBlendMode(Phaser.BlendModes.ADD);
      this.fades.push({ im: dark, t: 0, life: 90, a: 1 }, { im: hot, t: 0, life: 26, a: 1 });
    }
    this.debris(x, y, 'mixed', dir, 2);
  }
  /** One stroke of lightning, from the top of the picture to the ground. */
  lightning(x: number, y: number): void {
    const draw = (w: number, color: number, a: number, life: number, kink: number[]): void => {
      const g = this.scene.add.graphics().setDepth(Z.air + 1).setBlendMode(Phaser.BlendModes.ADD).lineStyle(w, color, 1);
      for (let i = 1; i < kink.length; i++) g.lineBetween(x + kink[i - 1]!, ((i - 1) / (kink.length - 1)) * y, x + kink[i]!, (i / (kink.length - 1)) * y);
      this.fades.push({ im: g, t: 0, life, a });
    };
    const n = 9;
    const kink = Array.from({ length: n }, (_, i) => (i === n - 1 ? 0 : (Math.random() - 0.5) * 34 * (1 - i / n) + 12 * (1 - i / n)));
    draw(7, 0x7a5cff, 0.55, 12, kink);
    draw(3, 0xc8c0ff, 0.9, 10, kink);
    draw(1, 0xffffff, 1, 14, kink);
    // it forks once on the way down
    const fork = kink.slice(0, 5).map((k, i) => k + (i > 2 ? (i - 2) * 16 : 0));
    draw(1, 0xc8c0ff, 0.8, 8, fork);
    this.fades.push({ im: this.scene.add.ellipse(x, y, 46, 15, 0x06050c).setDepth(Z.stain + 0.4) as unknown as Phaser.GameObjects.Rectangle, t: 0, life: 110, a: 0.75 });
  }
  /** Scraps of the street dragged towards one point. */
  gust(x: number, y: number, tint: number): void {
    for (let i = 0; i < 9; i++) {
      const t = Math.random() * Math.PI * 2;
      const r = 70 + Math.random() * 70;
      this.bit(['mote2'], x + Math.cos(t) * r, y + Math.sin(t) * r * 0.34, 6 + Math.random() * 74, (-Math.cos(t) * r) / 20, 0, 20, { add: true, tint, g: 0, vy: (-Math.sin(t) * r * 0.34) / 20 });
    }
  }
  /** Ground target for something about to land. */
  mark(x: number, y: number, r: number, life: number): void {
    const small = r < 62;
    const im = this.image(small ? 'marks' : 'mark');
    im.setPosition(x, y).setDepth(Z.mark).setScale(r / (small ? 54 : 74));
    this.fades.push({ im, t: 0, life, a: 0.95, grow: -1 });
  }

  /** A word that floats up from x, y on the screen (not the street). It moves aside for anything in `taken` and for words already up. */
  word(text: string, x: number, y: number, taken: readonly Box[], o: WordOptions = {}): void {
    if (this.words.length > 14) this.words.shift()?.tx.destroy();
    const life = o.life ?? 46;
    const vy = o.vy ?? -0.55;
    const tx = this.scene.add.bitmapText(0, 0, o.font ?? 'f18', text).setOrigin(0.5, 1).setDepth(Z.air + 5).setScrollFactor(0);
    if (o.tint !== undefined) tx.setTint(o.tint);
    // it slows as it rises (see update), covering 0.52 of the distance its first speed would suggest
    const rise = Math.ceil(-vy * life * 0.52) + 1;
    const w = tx.width + 4;
    const h = tx.height + rise;
    const room = settle({ x: x - w / 2, y: y - h, w, h }, [...taken, ...this.words.map((q) => q.room)], FIELD, o.pull ?? CAPTION);
    const at = room.y + h;
    tx.setPosition(Math.round(room.x + w / 2), Math.round(at));
    this.words.push({ tx, t: 0, life, vy, y: at, room });
  }
  /** Where the floating words are right now, for the playtest. */
  boxes(): (Box & { s: string })[] {
    return this.words.map(({ tx }) => ink(tx));
  }

  /** `k` is elapsed time in ticks. Effects keep moving through hit-stop, which is what makes a freeze read as impact. */
  update(k: number): void {
    for (const a of this.anims) {
      a.t += k;
      const i = Math.floor(a.t / a.rate);
      if (i >= a.n) this.give(a.im);
      else this.frame(a.im, `${a.name}${i}`, a.im.flipX);
    }
    this.anims = this.anims.filter((a) => a.t < a.n * a.rate);
    for (const b of this.bits) {
      b.t += k;
      b.x += b.vx * k;
      b.y += b.vy * k;
      b.z += b.vz * k;
      b.vz -= b.g * k;
      if (b.z <= 0 && b.vz < 0) {
        b.z = 0;
        b.vz = -b.vz * 0.42;
        b.vx *= 0.55;
        if (b.vz < 0.6) b.vz = 0;
      }
      if (b.z > 0.5 && b.spin.length > 1) this.frame(b.im, b.spin[Math.floor(b.t / 3) % b.spin.length]!, false);
      b.im.setPosition(b.x, b.y - b.z);
      const left = 1 - b.t / b.life;
      b.im.setAlpha(b.fade ? Math.min(1, left * 2) : Math.min(1, left * 5));
      if (b.t >= b.life) this.give(b.im);
    }
    this.bits = this.bits.filter((b) => b.t < b.life);
    for (const w of this.words) {
      w.t += k;
      w.y += w.vy * k * Math.max(0.2, 1 - w.t / w.life);
      w.tx.setY(Math.round(w.y)).setAlpha(Math.min(1, (1 - w.t / w.life) * 3));
      if (w.t >= w.life) w.tx.destroy();
    }
    this.words = this.words.filter((w) => w.t < w.life);
    for (const f of this.fades) {
      f.t += k;
      const left = clamp(1 - f.t / f.life, 0, 1);
      if (f.grow) f.im.setAlpha(f.a * (0.45 + 0.55 * Math.abs(Math.sin(f.t * 0.32))));
      else f.im.setAlpha(f.a * left);
      if (f.t >= f.life) {
        if (f.im instanceof Phaser.GameObjects.Image && f.im.texture.key === 'fx') this.give(f.im);
        else f.im.destroy();
      }
    }
    this.fades = this.fades.filter((f) => f.t < f.life);
  }
}
