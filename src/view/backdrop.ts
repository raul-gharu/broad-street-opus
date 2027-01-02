/** Everything behind and in front of the fight: parallax layers, the wet floor, lamplight, weather and the night train. */
import Phaser from 'phaser';
import { SCENERY, type Glow, type Piece } from '../data/scenery';
import type { StageDef } from '../data/stages';
import { H, HAZED, W, Z, clamp, lite } from './screen';
import { Wheel } from './wheel';

type Id = StageDef['id'];
interface Placed { im: Phaser.GameObjects.Image | Phaser.GameObjects.TileSprite; x0: number; x1: number; sf: number; /** its colour while the power is on */ tint: number; /** a reflection, which a slow device does without */ extra?: boolean; neon?: boolean }
interface Lit { im: Phaser.GameObjects.Image; g: Glow; seed: number; x0: number; x1: number }
interface Sign { im: Phaser.GameObjects.Image; seed: number }
interface Bank { im: Phaser.GameObjects.TileSprite; sf: number; v: number; x: number }
interface Bit { im: Phaser.GameObjects.Image; x: number; y: number; vx: number; vy: number; t: number; life: number; s: number }

const key = (id: Id, tex: string): string => `${id}:${tex}`;
/** How each wet street gets wet. Speeds are px a second; `slant` is how far a drop travels sideways for each px down. */
const RAIN: Partial<Record<Id, { drops: number; near: number; far: number; slant: number; a: number; tint: number; splash: number }>> = {
  bullring: { drops: 84, near: 620, far: 430, slant: 0.274, a: 0.5, tint: 0xc8dcff, splash: 26 },
  ladypool: { drops: 46, near: 520, far: 350, slant: 0.16, a: 0.38, tint: 0xffe0ee, splash: 18 },
  broad: { drops: 118, near: 780, far: 560, slant: 0.34, a: 0.5, tint: 0xc8ccff, splash: 34 },
};
/** What a darkened building looks like hanging upside down in a puddle. */
const MIRROR: Partial<Record<Id, number>> = { bullring: 0xb8c8ff, ladypool: 0xffc0dc, broad: 0xb0b0ff };
const KERB: Partial<Record<Id, number>> = { park: 0x2a2028, erdington: 0x141c20 };
/** What is left of each colour once the street is dark: mostly the blue. */
const NIGHT = [0.25, 0.26, 0.44];
const shade = (c: number, on: number): number => [65536, 256, 1].reduce((v, place, i) => v + Math.round((Math.floor(c / place) % 256) * (NIGHT[i]! + (1 - NIGHT[i]!) * on)) * place, 0);
const LIGHTS = [32, 64, 128, 256];
/** Once a texture has a cut-out frame, Phaser uses that by default, so ask for the full picture by name. */
const WHOLE = '__BASE';

export function queueScenery(load: Phaser.Loader.LoaderPlugin, id: Id): void {
  for (const t of SCENERY[id].load) if (!load.textureManager.exists(key(id, t))) load.image(key(id, t), `assets/scenery/${id}/${t}.png`);
}
export function dropScenery(scene: Phaser.Scene, id: Id): void {
  for (const t of SCENERY[id].load) scene.textures.remove(key(id, t));
}

/** Soft round lights, made once. These are the only smooth textures in the game: light is not made of pixels. */
export function makeLights(scene: Phaser.Scene): void {
  for (const r of LIGHTS) {
    const k = `light${r}`;
    if (scene.textures.exists(k)) continue;
    const c = scene.textures.createCanvas(k, r * 2, r * 2)!;
    const g = c.context.createRadialGradient(r, r, 0, r, r, r);
    for (let i = 0; i <= 10; i++) g.addColorStop(i / 10, `rgba(255,255,255,${(1 - i / 10) ** 2.1})`);
    c.context.fillStyle = g;
    c.context.fillRect(0, 0, r * 2, r * 2);
    c.refresh();
    c.setFilter(Phaser.Textures.FilterMode.LINEAR);
  }
}
export function light(scene: Phaser.Scene, x: number, y: number, r: number, color: number, a: number, ry = 1): Phaser.GameObjects.Image {
  const size = LIGHTS.find((s) => s >= r) ?? 256;
  return scene.add.image(x, y, `light${size}`).setScale(r / size, (r * ry) / size).setTint(color).setAlpha(a).setBlendMode(Phaser.BlendModes.ADD);
}

export class Backdrop {
  private placed: Placed[] = [];
  private lit: Lit[] = [];
  private bits: Bit[] = [];
  private splashes: Bit[] = [];
  private mist: Bit[] = [];
  private train: Phaser.GameObjects.Image[] = [];
  private trainX = -900;
  private trainWait = 4;
  private water: Phaser.GameObjects.TileSprite[] = [];
  private signs: Sign[] = [];
  private banks: Bank[] = [];
  private cars: { im: Phaser.GameObjects.Image; x: number; v: number; y: number }[] = [];
  private scraps: Bit[] = [];
  private wheel: Wheel | null = null;
  private sheet: Phaser.GameObjects.Rectangle | null = null;
  private sheetT = 9;
  private nextFlash = 5;
  /** how much of the street's electricity is on, and how much there should be */
  private power = 1;
  private drawn = 1;
  mains = true;
  /** 0 to 1: how hard the wind is blowing, on the street that has one */
  gale = 0;
  private wind = 0;
  /** no lightning, no stutter */
  calm = false;
  readonly wet: boolean;
  /** seconds, for flicker and drift */
  private t = 0;
  /** half the weather, on a device that needs it */
  private few = false;
  onTrain: (() => void) | null = null;
  onThunder: ((near: number) => void) | null = null;

  constructor(private scene: Phaser.Scene, readonly id: Id, private length: number) {
    const s = SCENERY[id];
    this.wet = s.wet;
    for (const p of s.pieces) this.put(p, Z.sky + p.z);
    this.floor();
    for (const g of s.glows) this.glow(g);
    for (const p of s.fg) this.put(p, Z.front, true);
    this.weather();
    if (id === 'digbeth') this.makeTrain();
    if (id === 'broad') {
      this.wheel = new Wheel(scene, key(id, 'pod'));
      // the whole sky, for a moment
      this.sheet = scene.add.rectangle(0, 0, W, 240, 0xb8a8ff).setOrigin(0).setScrollFactor(0).setDepth(Z.sky + 0.6).setBlendMode(Phaser.BlendModes.ADD).setAlpha(0);
    }
    // in Roblox this is in the pictures already
    if (!HAZED) for (const h of s.haze) scene.add.rectangle(0, 0, W, 240, h.color, h.a).setOrigin(0).setScrollFactor(0).setDepth(Z.sky + 7.5).setBlendMode(Phaser.BlendModes.ADD);
  }

  private put(p: Piece, depth: number, front = false): void {
    const { scene, id } = this;
    const src = scene.textures.get(key(id, p.tex)).getSourceImage() as HTMLImageElement;
    const tall = p.sf < 0.1 ? 0 : p.sf;
    let im: Placed['im'];
    let x0: number;
    let x1: number;
    if (p.strip) {
      const ts = scene.add.tileSprite(p.x, p.y, p.strip, src.height, key(id, p.tex), WHOLE).setOrigin(0, 1);
      if (p.drift) this.water.push(ts);
      im = ts;
      x0 = p.x;
      x1 = p.x + p.strip;
    } else {
      im = scene.add.image(Math.round(p.x), p.y, key(id, p.tex), WHOLE).setOrigin(0.5, front ? 0 : 1);
      if (front) im.setY(-6);
      x0 = p.x - src.width / 2;
      x1 = p.x + src.width / 2;
    }
    im.setScrollFactor(p.sf, tall).setDepth(depth);
    if (p.flip) im.setFlipX(true);
    if (p.alpha !== undefined) im.setAlpha(p.alpha);
    const tint = front ? (id === 'park' ? 0x2a3428 : 0x202030) : (p.tint ?? 0xffffff);
    im.setTint(tint);
    if (p.neon) this.signs.push({ im: im as Phaser.GameObjects.Image, seed: p.x * 0.31 });
    this.placed.push({ im, x0, x1, sf: p.sf, tint, neon: p.neon });
    if (p.wet) this.mirror(p, src, x0, x1);
  }

  /** The lower part of a building, upside down in the wet, fading as it nears the camera. */
  private mirror(p: Piece, src: HTMLImageElement, x0: number, x1: number): void {
    const { scene, id } = this;
    const k = key(id, p.tex);
    const deep = Math.min(src.height, 112);
    const t = scene.textures.get(k);
    if (!t.has('foot')) t.add('foot', 0, 0, src.height - deep, src.width, deep);
    let im: Placed['im'];
    if (p.strip) im = scene.add.tileSprite(p.x, 240, p.strip, deep, k, 'foot').setOrigin(0, 0);
    else im = scene.add.image(Math.round(p.x), 240, k, 'foot').setOrigin(0.5, 0);
    im.setFlip(!!p.flip, true).setScrollFactor(p.sf, p.sf).setDepth(Z.wet + p.z * 0.01);
    const a = p.wet!;
    // upside down, so the corners it counts as the bottom two are the ones against the kerb
    im.setAlpha(0, 0, a * 1.5, a * 1.5);
    const tint = MIRROR[id] ?? 0xc8b8ff;
    im.setTint(tint);
    this.placed.push({ im, x0, x1, sf: p.sf, tint, extra: true });
  }

  private floor(): void {
    const { scene, id, length } = this;
    const k = key(id, 'floor');
    scene.add.tileSprite(-20, 232, length + 40, 128, k).setOrigin(0).setDepth(Z.floor);
    // covers the sliver the camera shake can uncover under the kerb
    scene.add.rectangle(-20, 360, length + 40, 14, KERB[id] ?? 0x0c0e1c).setOrigin(0).setDepth(Z.floor);
    // a little shade where the street meets the buildings
    scene.add.rectangle(-20, 236, length + 40, 5, 0x05060f, 0.28).setOrigin(0).setDepth(Z.floor + 0.5);
  }

  private glow(g: Glow): void {
    const im = light(this.scene, g.x, g.y, g.r, g.color, g.a, g.ry ?? 1);
    im.setScrollFactor(g.sf, g.sf < 0.1 ? 0 : g.sf).setDepth(g.floor ? Z.pool : g.sf < 0.1 ? Z.sky + 1 : Z.sky + 14);
    this.lit.push({ im, g, seed: g.x * 0.37, x0: g.x - g.r, x1: g.x + g.r });
  }

  // ---------------------------------------------------------------- weather
  private bit(frame: string, depth: number): Bit {
    const im = this.scene.add.image(0, 0, 'fx', frame).setScrollFactor(0).setDepth(depth);
    return { im, x: Math.random() * (W + 80) - 40, y: Math.random() * H, vx: 0, vy: 0, t: Math.random() * 10, life: 0, s: Math.random() };
  }
  private weather(): void {
    const { scene, id } = this;
    if (id === 'park') {
      for (let i = 0; i < 46; i++) {
        const b = this.bit(i % 3 ? 'mote' : 'mote2', i % 2 ? Z.haze : Z.sky + 13);
        b.im.setBlendMode(Phaser.BlendModes.ADD).setTint(i % 4 ? 0xffd488 : 0xfff0c0);
        b.y = 40 + Math.random() * 300;
        this.bits.push(b);
      }
      for (let i = 0; i < 9; i++) {
        const b = this.bit(`leaf${i % 3}0`, Z.haze);
        b.life = 1; // marks a leaf
        this.bits.push(b);
      }
    }
    const wet = RAIN[id];
    if (wet) {
      for (let i = 0; i < wet.drops; i++) {
        const near = i % 3 === 0;
        const b = this.bit('rain', near ? Z.rain : Z.sky + 13);
        b.vy = near ? wet.near : wet.far;
        b.im.setAlpha(near ? wet.a : wet.a * 0.6).setScale(1, near ? 1.25 : 0.9).setTint(wet.tint);
        this.bits.push(b);
      }
      for (let i = 0; i < wet.splash; i++) {
        const b = this.bit('splash0', Z.shadow - 0.5);
        b.y = 244 + Math.random() * 108;
        b.im.setAlpha(0.55).setTint(wet.tint);
        this.splashes.push(b);
      }
    }
    if (id === 'ladypool')
      for (let i = 0; i < 16; i++) {
        // leaves, receipts and carrier bags, which only leave the ground when the wind gets up
        const b = this.bit(i % 3 ? `leaf${i % 3}0` : 'chip30', i % 2 ? Z.haze : Z.sky + 13.5);
        b.y = 60 + Math.random() * 270;
        b.im.setVisible(false);
        this.scraps.push(b);
      }
    if (id === 'erdington') {
      // three banks of fog: behind the rooftops, along the shopfronts, and the thinnest one in front of everybody
      for (const [y, sf, a, v, depth] of [[226, 0.3, 0.62, 6, Z.sky + 3.6], [262, 0.86, 0.42, -10, Z.sky + 13.6], [392, 1.2, 0.2, 15, Z.haze]] as const)
        this.banks.push({ im: scene.add.tileSprite(0, y, W, 132, key(id, 'fog')).setOrigin(0, 1).setScrollFactor(0).setDepth(depth).setAlpha(a), sf, v, x: Math.random() * 640 });
      for (let i = 0; i < 9; i++) {
        // the motorway never stops: white one way, red the other
        const away = i % 2;
        this.cars.push({ im: light(scene, 0, 0, 9, away ? 0xff4030 : 0xfff0c8, 0.9).setScrollFactor(0.42).setDepth(Z.sky + 2.6), x: i * 150, v: (away ? -1 : 1) * (52 + (i % 3) * 14), y: away ? 84 : 88 });
      }
      for (let i = 0; i < 18; i++) {
        const b = this.bit('mote', i % 2 ? Z.haze : Z.sky + 13);
        b.im.setTint(0xc8dcd8);
        b.y = 70 + Math.random() * 270;
        this.bits.push(b);
      }
    }
    if (id === 'digbeth') {
      const tints = [0xff2c90, 0x28c8f0, 0x8a50ff, 0xff8a30];
      for (let i = 0; i < 9; i++) {
        const im = light(scene, 0, 0, 120 + Math.random() * 60, tints[i % 4]!, 0.085, 0.34).setScrollFactor(0).setDepth(i % 3 ? Z.sky + 13.5 : Z.haze);
        this.mist.push({ im, x: Math.random() * 900 - 130, y: 214 + Math.random() * 96, vx: 5 + Math.random() * 9, vy: 0, t: Math.random() * 9, life: 0, s: Math.random() });
      }
      for (let i = 0; i < 26; i++) {
        const b = this.bit('neon', i % 2 ? Z.haze : Z.sky + 13);
        b.im.setBlendMode(Phaser.BlendModes.ADD).setTint(tints[i % 4]!);
        b.y = 90 + Math.random() * 250;
        this.bits.push(b);
      }
    }
  }

  private makeTrain(): void {
    for (let i = 0; i < 2; i++) this.train.push(this.scene.add.image(0, 0, key('digbeth', 'train')).setOrigin(0, 1).setScrollFactor(0.5).setDepth(Z.sky + 2.5));
  }

  // ---------------------------------------------------------------- every frame
  update(dt: number, scrollX: number): void {
    const s = dt / 1000;
    this.t += s;
    const few = lite();
    for (const p of this.placed) {
      const x = scrollX * p.sf;
      p.im.visible = p.x1 > x - 12 && p.x0 < x + W + 12 && !(few && p.extra);
    }
    if (few !== this.few) {
      this.few = few;
      [...this.bits, ...this.splashes, ...this.mist].forEach((b, i) => (b.im.visible = !few || i % 2 === 0));
    }
    for (const w of this.water) w.tilePositionX -= s * 5;
    for (const l of this.lit) {
      const x = scrollX * l.g.sf;
      l.im.visible = l.x1 > x && l.x0 < x + W;
      if (!l.im.visible) continue;
      // lamps and shop windows share the street's supply; the sky has its own
      const on = this.power < 1 && l.g.sf > 0.1 ? this.surge(l.seed) : 1;
      if (!l.g.flicker) {
        l.im.setAlpha(l.g.a * on);
        continue;
      }
      const n = Math.sin(this.t * 11 + l.seed) * Math.sin(this.t * 23.7 + l.seed * 2);
      const drop = l.g.flicker > 0.2 && Math.sin(this.t * 2.3 + l.seed) > 0.72 && n > 0 ? 0.35 : 1;
      l.im.setAlpha(l.g.a * on * drop * (1 + n * Math.min(0.12, l.g.flicker)));
    }
    this.current(s);
    this.wind += (this.gale - this.wind) * Math.min(1, s * 1.4);
    if (this.id === 'park') this.drift(s, scrollX);
    else if (this.id === 'digbeth') this.neon(s, scrollX);
    else if (this.id === 'erdington') this.fog(s, scrollX);
    else this.rain(s, scrollX);
    if (this.id === 'broad') this.storm(s);
    this.wheel?.update(s, scrollX, this.power);
  }

  /** Signs and lamps, and what happens to them when somebody throws the switch. */
  private current(s: number): void {
    const want = this.mains ? 1 : 0;
    if (this.power !== want) {
      this.power += Math.sign(want - this.power) * Math.min(Math.abs(want - this.power), s * (want ? 1.1 : 2.4));
    }
    if (this.power !== this.drawn) {
      // the buildings go with the signs, each one in its own time
      this.drawn = this.power;
      for (const p of this.placed) if (p.sf > 0.1 && !p.neon) p.im.setTint(shade(p.tint, (this.surge(p.x0 * 0.31) - 0.1) / 0.9));
    }
    for (const g of this.signs) {
      if (!g.im.visible) continue;
      const n = Math.sin(this.t * 31 + g.seed * 5) * Math.sin(this.t * 17.3 + g.seed);
      // most of the time a sign is just on; now and then one of them has a bad second
      const bad = !this.calm && Math.sin(this.t * 0.7 + g.seed * 3) > 0.93 && n > 0.1;
      g.im.setAlpha(this.surge(g.seed) * (bad ? 0.35 : 1));
    }
  }
  /** Brightness of one light. Going off or coming on, each one stutters in its own time. */
  private surge(seed: number): number {
    const p = this.power;
    if (p >= 1) return 1;
    if (p <= 0) return 0.1;
    if (this.calm) return 0.1 + 0.9 * p;
    return p > 0.5 + 0.45 * Math.sin(seed * 7.7) ? (Math.sin(this.t * 52 + seed * 9) > -0.3 ? 1 : 0.15) : 0.1;
  }

  private fog(s: number, scrollX: number): void {
    for (const b of this.banks) {
      b.x += b.v * s;
      b.im.tilePositionX = Math.round(b.x + scrollX * b.sf);
    }
    for (const c of this.cars) {
      c.x += c.v * s;
      if (c.x > 1300) c.x = -60;
      if (c.x < -60) c.x = 1300;
      c.im.setPosition(c.x, c.y);
    }
    for (const b of this.bits) {
      b.t += s;
      b.x += s * (3 + b.s * 6);
      b.y += Math.sin(b.t * 0.7 + b.s * 9) * 0.1;
      b.im.setPosition(this.wrap(b, scrollX, 0.5 + b.s * 0.7), b.y).setAlpha(0.12 + 0.2 * Math.abs(Math.sin(b.t * 0.8 + b.s * 6)));
    }
  }

  private storm(s: number): void {
    const r = this.sheet!;
    this.sheetT += s;
    const t = this.sheetT;
    // two quick flashes and an afterglow; one slow one if flashing is turned down
    const a = this.calm ? Math.max(0, 0.14 - Math.abs(t - 0.4) * 0.35) : t < 0.05 ? 0.5 : t < 0.1 ? 0.08 : t < 0.17 ? 0.72 : t < 0.7 ? 0.5 * (1 - (t - 0.17) / 0.53) : 0;
    r.setAlpha(a);
    this.nextFlash -= s;
    if (this.nextFlash > 0) return;
    // with the lamps out, the storm is most of the light there is
    this.nextFlash = this.mains ? 7 + Math.random() * 11 : 2.5 + Math.random() * 3;
    this.strike(Math.random());
  }
  /** Light the sky up. `near` is how close it was, 0 to 1, which is how soon the thunder follows. */
  strike(near: number): void {
    this.sheetT = 0;
    this.onThunder?.(near);
  }

  private wrap(b: Bit, scrollX: number, depth: number): number {
    const x = (((b.x - scrollX * depth) % (W + 80)) + W + 80) % (W + 80);
    return x - 40;
  }

  private drift(s: number, scrollX: number): void {
    for (const b of this.bits) {
      b.t += s;
      if (b.life) {
        b.x -= s * (16 + b.s * 16);
        b.y += s * (13 + b.s * 10) + Math.sin(b.t * 2.2) * 0.22;
        if (b.y > H + 8) {
          b.y = -10;
          b.x = Math.random() * (W + 80);
        }
        b.im.setFrame(`leaf${Math.floor(b.s * 2.99)}${Math.floor(b.t * 5) % 3}`);
        b.im.setPosition(this.wrap(b, scrollX, 1.1), b.y);
      } else {
        b.x += s * (4 + b.s * 7);
        b.y += Math.sin(b.t * 0.8 + b.s * 9) * 0.12 - s * 2;
        if (b.y < 20) b.y = 340;
        b.im.setPosition(this.wrap(b, scrollX, 0.5 + b.s * 0.7), b.y).setAlpha(0.35 + 0.5 * Math.abs(Math.sin(b.t * 0.9 + b.s * 6)));
      }
    }
  }

  private rain(s: number, scrollX: number): void {
    const wet = RAIN[this.id]!;
    const slant = wet.slant + this.wind * 0.62;
    for (const b of this.bits) {
      b.y += b.vy * s;
      b.x -= b.vy * slant * s;
      if (this.wind > 0.02) b.im.setAngle(this.wind * 22);
      if (b.y > H + 12) {
        b.y = -20;
        b.x = Math.random() * (W + 80);
      }
      b.im.setPosition(this.wrap(b, scrollX, b.vy === wet.near ? 1 : 0.6), b.y);
    }
    for (const b of this.splashes) {
      b.t += s;
      const k = b.t / (0.24 + b.s * 0.1);
      if (k >= 1) {
        b.t = 0;
        b.x = Math.random() * (W + 80);
        b.y = 244 + Math.random() * 108;
      }
      b.im.setFrame(`splash${Math.min(2, Math.floor(clamp(k, 0, 0.99) * 3))}`).setPosition(this.wrap(b, scrollX, 1), b.y);
    }
    for (const b of this.scraps) {
      b.im.visible = this.wind > 0.08;
      if (!b.im.visible) continue;
      b.t += s;
      b.x -= s * (150 + b.s * 190) * this.wind;
      b.y += (Math.sin(b.t * 3.1 + b.s * 9) * 1.3 - 0.1) * this.wind;
      if (b.y > 336 || b.y < 40) b.y = 80 + Math.random() * 220;
      b.im.setPosition(this.wrap(b, scrollX, 1), b.y).setAngle(Math.floor(b.t * 9) * 45);
    }
  }

  private neon(s: number, scrollX: number): void {
    for (const m of this.mist) {
      m.t += s;
      m.x += m.vx * s;
      const span = W + 400;
      const x = (((m.x - scrollX * 0.8) % span) + span) % span;
      m.im.setPosition(x - 200, m.y + Math.sin(m.t * 0.4) * 6);
      m.im.setAlpha(0.06 + 0.04 * Math.sin(m.t * 0.6 + m.s * 6));
    }
    for (const b of this.bits) {
      b.t += s;
      b.x += s * (6 + b.s * 10);
      b.y -= s * (3 + b.s * 5);
      if (b.y < 60) b.y = 344;
      b.im.setPosition(this.wrap(b, scrollX, 0.7 + b.s * 0.4), b.y).setAlpha(0.25 + 0.5 * Math.abs(Math.sin(b.t * 1.3 + b.s * 7)));
    }
    // the late train over the viaduct
    if (this.trainWait > 0) {
      this.trainWait -= s;
      if (this.trainWait <= 0) {
        this.trainX = scrollX * 0.5 - 1060;
        this.onTrain?.();
      }
    } else {
      this.trainX += s * 205;
      if (this.trainX > scrollX * 0.5 + W + 60) this.trainWait = 13 + Math.random() * 9;
    }
    this.train.forEach((t, i) => t.setPosition(this.trainX + i * 511, TRAIN_Y).setVisible(this.trainWait <= 0));
  }
}
const TRAIN_Y = 62;
