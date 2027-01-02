/** Draws everyone and everything standing on the street, from the simulation's state, between its ticks. */
import Phaser from 'phaser';
import { HERO_LOOK } from '../data/hero';
import { bossBeads } from '../sim/bosses';
import { bead } from '../sim/foes';
import type { Fighter, Pickup, Prop, Shot } from '../sim/types';
import type { World } from '../sim/world';
import type { Fx } from './fx';
import { light } from './backdrop';
import { W, Z, clamp, lerp, lite } from './screen';
import { frameIndex, place, readySheet, type SheetData } from './sheet';

const GOLD = 0xffb52e;
const RING: [number, number][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
/** Light catching the top edge of everyone, in the colour of the place. It lifts dark coats off dark streets. */
const RIM = { park: [0xffc878, 0.55], bullring: [0xa8caff, 0.6], digbeth: [0xffa25a, 0.8], erdington: [0xffbe84, 0.62], ladypool: [0xff9ccc, 0.66], broad: [0xa9b6ff, 0.76] } as const;

/** What the picture needs to know about somebody that only the fight can say. A fight with more than one hero in it answers for each of them. */
export interface Lens {
  /** which drawings to use: enemies wear a different colourway in each stage; the hero wears his night so far */
  texture(f: Fighter): string;
  /** how strongly Focus burns in him, 0 to 1 */
  focus(f: Fighter): number;
  /** his next blow is a certain critical */
  primed(f: Fighter): boolean;
  /** where a gun is pointing */
  aim(f: Fighter): { locked: boolean; slopes: readonly number[] } | null;
}
export function textureFor(f: Fighter, w: World): string {
  if (f.kind === 'hero') return `${HERO_LOOK.sheet}-${w.tier}`;
  return `${f.kind}-${f.boss ? 1 : w.stage.number}`;
}
export const lensFor = (w: World): Lens => ({
  texture: (f) => textureFor(f, w),
  focus: () => (w.focusOn() ? Math.min(1, w.focusT / 70) : 0),
  primed: () => w.primed > 0,
  aim: (f) => {
    if (f.boss) return bossBeads(f);
    const own = bead(f);
    return own && { locked: own.locked, slopes: [own.slope] };
  },
});

class Actor {
  readonly body: Phaser.GameObjects.Image;
  private shadow: Phaser.GameObjects.Image;
  private arc: Phaser.GameObjects.Image | null = null;
  private mirror: Phaser.GameObjects.Image | null = null;
  private ring: Phaser.GameObjects.Image[] = [];
  private stars: Phaser.GameObjects.Image[] = [];
  private rim: Phaser.GameObjects.Image;
  private sheet: SheetData;
  tell = 0;
  ghostT = 0;
  muzzle: { x: number; y: number } | null = null;

  constructor(private scene: Phaser.Scene, private f: Fighter, wet: boolean) {
    this.sheet = readySheet(scene, f.kind);
    this.body = scene.add.image(f.x, f.y, '__DEFAULT');
    this.rim = scene.add.image(f.x, f.y, '__DEFAULT').setTintMode(Phaser.TintModes.FILL);
    this.shadow = scene.add.image(f.x, f.y, 'fx', f.kind === 'anvil' ? 'shadowb' : 'shadow').setDepth(Z.shadow).setAlpha(0.42);
    if (wet) this.mirror = scene.add.image(f.x, f.y, '__DEFAULT').setDepth(Z.mirror).setTint(0xa8b4e0);
  }

  /** A bright line round the silhouette, for Focus, wind-ups and the counter-stance. */
  private outline(color: number, a: number): void {
    if (!this.ring.length) this.ring = RING.map(() => this.scene.add.image(0, 0, '__DEFAULT').setTintMode(Phaser.TintModes.FILL));
    const b = this.body;
    this.ring.forEach((im, i) => {
      im.setTexture(b.texture.key, b.frame.name).setOrigin(b.originX, b.originY).setFlipX(b.flipX).setPosition(b.x + RING[i]![0], b.y + RING[i]![1]);
      im.setTint(color).setAlpha(a).setDepth(b.depth - 0.2).setVisible(a > 0.02);
    });
  }

  draw(w: World, lens: Lens, a: number, k: number, now: number, calm: boolean, fx: Fx): void {
    const f = this.f;
    const hero = f.kind === 'hero';
    const x = lerp(f.px, f.x, a);
    const y = lerp(f.py, f.y, a);
    const z = lerp(f.pz, f.z, a);
    const an = this.sheet.anims![f.anim] ?? this.sheet.anims!.idle!;
    const i = frameIndex(an, f.animT);
    const name = an.frames[i]!;
    const m = this.sheet.frames[name]!;
    const flip = f.face < 0;
    const key = lens.texture(f);
    const b = this.body;
    place(b, key, name, m, flip);
    b.setPosition(x, y - z).setDepth(Z.street + y);
    this.muzzle = m.mx !== undefined ? { x: x + m.mx * f.face, y: y - z + m.my! } : null;

    // white on impact, softened when flashing is reduced
    if (f.flash > (calm ? 9 : 2)) b.setTint(0xffffff).setTintMode(Phaser.TintModes.FILL);
    else if (f.flash > 0) b.setTint(calm ? 0xffc8c0 : 0xff9a8a).setTintMode(Phaser.TintModes.MULTIPLY);
    else b.setTint(0xffffff).setTintMode(Phaser.TintModes.MULTIPLY);
    let alpha = 1;
    if (f.state === 'dead' && !hero && !f.boss) alpha = clamp((74 - f.t) / 22, 0, 1);
    else if (hero && f.invuln > 0 && f.state !== 'dash' && f.state !== 'focus' && f.state !== 'gunfu') alpha = calm ? 0.75 : Math.floor(now / 55) % 2 ? 0.55 : 1;
    b.setAlpha(alpha);
    const [rc, ra] = RIM[w.stage.id];
    this.rim.setTexture(key, name).setOrigin(b.originX, b.originY).setFlipX(flip).setPosition(b.x, b.y - 1).setDepth(b.depth - 0.1).setTint(rc).setAlpha((w.lit ? ra : 1) * alpha);

    const h = clamp(1 - z / 130, 0.45, 1);
    const lying = f.state === 'down' || f.state === 'dead' ? 1.35 : 1;
    this.shadow.setPosition(x, y + 1).setScale(h * lying, h).setAlpha(0.42 * h * alpha);
    if (this.mirror?.setVisible(!lite()).visible) {
      place(this.mirror, key, name, m, flip, true);
      this.mirror.setPosition(x, y + 1 + z).setAlpha(0.08 * alpha, 0.08 * alpha, 0.3 * alpha, 0.3 * alpha);
    }

    const arcName = an.arcs?.[String(i)];
    if (arcName) {
      this.arc ??= this.scene.add.image(0, 0, key);
      place(this.arc, key, arcName, this.sheet.frames[arcName]!, flip);
      this.arc.setPosition(x, y - z).setDepth(Z.street + y + 0.4).setAlpha(hero ? 0.92 : 0.7).setVisible(true);
      this.arc.setTint(hero ? (lens.focus(f) > 0 ? 0xffcf60 : 0xffffff) : 0xffb0a0);
    } else this.arc?.setVisible(false);

    this.marks(lens, x, y, z, k, now, calm, fx);
  }

  private marks(lens: Lens, x: number, y: number, z: number, k: number, now: number, calm: boolean, fx: Fx): void {
    const f = this.f;
    const beat = calm ? 0.7 : 0.55 + 0.45 * Math.sin(now * 0.016);
    if (this.tell > 0) this.tell -= k;
    this.ghostT -= k;
    const hero = f.kind === 'hero';
    const focus = hero ? lens.focus(f) : 0;
    if (focus > 0) {
      this.outline(GOLD, (0.5 + 0.45 * beat) * focus);
      const fast = f.vx ** 2 + f.vy ** 2 > 1 || f.state === 'attack' || f.state === 'airattack';
      if (this.ghostT <= 0 && fast) {
        this.ghostT = 4;
        fx.ghost(this.body, 0xff9a20, 0.42, 15);
      }
    } else if (f.state === 'dash') {
      this.outline(0, 0);
      if (this.ghostT <= 0) {
        this.ghostT = 3;
        fx.ghost(this.body, 0xd8ecff, 0.4, 12);
      }
    } else if (f.state === 'act' && f.ai.pattern === 'counter') this.outline(0x7fe8ff, 0.45 + 0.5 * beat);
    else if (this.tell > 0) this.outline(0xff4a2a, clamp(this.tell / 14, 0, 1));
    else if (hero && lens.primed(f)) this.outline(0xfff0c0, 0.35 + 0.35 * beat);
    else if (this.ring.length) this.outline(0, 0);

    if (f.state === 'dazed') {
      if (!this.stars.length) this.stars = [0, 1, 2].map(() => this.scene.add.image(0, 0, 'fx', 'glint1'));
      this.stars.forEach((s, i) => {
        const t = now * 0.005 + (i * Math.PI * 2) / 3;
        s.setVisible(true).setPosition(x + Math.cos(t) * 16, y - z - f.h - 6 + Math.sin(t) * 5).setDepth(Z.street + y + (Math.sin(t) > 0 ? 1 : -1));
      });
    } else for (const s of this.stars) s.setVisible(false);
  }

  destroy(): void {
    this.arc?.destroy();
    this.mirror?.destroy();
    for (const o of [this.body, this.rim, this.shadow, ...this.ring, ...this.stars]) o.destroy();
  }
}

interface PropView { im: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; mirror: Phaser.GameObjects.Image | null }
interface PickView { im: Phaser.GameObjects.Image; shadow: Phaser.GameObjects.Image; glow: Phaser.GameObjects.Image }

export class Actors {
  private map = new Map<number, Actor>();
  private props = new Map<number, PropView>();
  private picks = new Map<number, PickView>();
  private shots = new Map<number, Phaser.GameObjects.Image>();
  private lines: Phaser.GameObjects.Graphics;
  private sheet: SheetData;

  constructor(private scene: Phaser.Scene, private w: World, private fx: Fx, private wet: boolean, private lens: Lens = lensFor(w)) {
    this.sheet = readySheet(scene, 'props');
    this.lines = scene.add.graphics().setDepth(Z.air - 2);
  }

  get(id: number): Actor | undefined {
    return this.map.get(id);
  }

  /** `a`: how far between the last two ticks. `k`: real ticks since the last frame. */
  draw(a: number, k: number, now: number, calm: boolean): void {
    const { w } = this;
    const live = new Set<number>();
    for (const f of w.fighters) {
      live.add(f.id);
      let v = this.map.get(f.id);
      if (!v) this.map.set(f.id, (v = new Actor(this.scene, f, this.wet)));
      v.draw(w, this.lens, a, k, now, calm, this.fx);
    }
    for (const [id, v] of this.map)
      if (!live.has(id)) {
        v.destroy();
        this.map.delete(id);
      }
    for (const p of w.props) this.prop(p);
    this.pickups(w.pickups, a, now);
    this.tosses(w.shots, a);
    this.beads(calm, now);
  }

  private prop(p: Prop): void {
    let v = this.props.get(p.id);
    if (!v) {
      const im = this.scene.add.image(p.x, p.y, 'props');
      v = { im, shadow: this.scene.add.image(p.x, p.y, 'fx', 'shadows').setDepth(Z.shadow).setAlpha(0.4), mirror: this.wet ? this.scene.add.image(p.x, p.y, 'props').setDepth(Z.mirror).setTint(0xa8b4e0) : null };
      this.props.set(p.id, v);
    }
    const on = this.w.onScreen(p.x, 90);
    v.im.setVisible(on);
    v.shadow.setVisible(on);
    v.mirror?.setVisible(on && !lite());
    if (!on) return;
    const n = `${p.kind}${p.state}`;
    const f = this.sheet.frames[n]!;
    const dx = p.shake > 0 && p.state < 2 ? (p.shake % 4 < 2 ? 1.5 : -1.5) : 0;
    place(v.im, 'props', n, f, false);
    v.im.setPosition(p.x + dx, p.y).setDepth(Z.street + p.y - (p.state === 2 ? 9 : 0));
    v.shadow.setPosition(p.x, p.y + 1).setScale(Math.max(0.9, (p.hw * 2.3) / 26), 1);
    if (v.mirror?.visible) {
      place(v.mirror, 'props', n, f, false, true);
      v.mirror.setPosition(p.x + dx, p.y + 1).setAlpha(0.06, 0.06, 0.26, 0.26);
    }
  }

  private pickups(list: Pickup[], a: number, now: number): void {
    const live = new Set(list.map((p) => p.id));
    for (const [id, v] of this.picks)
      if (!live.has(id)) {
        v.im.destroy();
        v.shadow.destroy();
        v.glow.destroy();
        this.picks.delete(id);
      }
    for (const p of list) {
      let v = this.picks.get(p.id);
      if (!v) {
        const im = this.scene.add.image(p.x, p.y, 'props', p.kind);
        const c = p.kind === 'gun' || p.kind === 'ammo' ? 0x80c8ff : p.kind === 'pie' || p.kind === 'cob' ? 0xffb050 : 0x90ff90;
        v = { im, shadow: this.scene.add.image(p.x, p.y, 'fx', 'shadows').setDepth(Z.shadow).setAlpha(0.4), glow: light(this.scene, p.x, p.y, 30, c, 0.5, 0.45).setDepth(Z.pool) };
        const f = this.sheet.frames[p.kind]!;
        im.setOrigin(f.px / f.w, f.py / f.h);
        this.picks.set(p.id, v);
      }
      const x = lerp(p.px, p.x, a);
      const z = lerp(p.pz, p.z, a);
      const bob = z > 0.5 ? 0 : 3 + Math.sin(now * 0.005 + p.id) * 2;
      v.im.setPosition(x, p.y - z - bob).setDepth(Z.street + p.y);
      v.shadow.setPosition(x, p.y + 1);
      v.glow.setPosition(x, p.y).setAlpha(0.4 + 0.25 * Math.sin(now * 0.006 + p.id));
    }
  }

  private tosses(list: Shot[], a: number): void {
    const live = new Set(list.map((s) => s.id));
    for (const [id, im] of this.shots)
      if (!live.has(id)) {
        im.destroy();
        this.shots.delete(id);
      }
    for (const s of list) {
      let im = this.shots.get(s.id);
      if (!im) this.shots.set(s.id, (im = this.scene.add.image(s.x, s.y, 'props', 'gun').setOrigin(0.5)));
      im.setPosition(lerp(s.px, s.x, a), s.y - s.z).setDepth(Z.street + s.y + 1).setAngle(Math.floor(s.t / 2) * 45);
    }
  }

  /** Aim lines: thin while they follow him, solid and pulsing once they lock. The ground line shows the lane to leave. */
  private beads(calm: boolean, now: number): void {
    const g = this.lines.clear();
    for (const f of this.w.foes()) {
      const own = this.lens.aim(f);
      if (!own) continue;
      const m = this.get(f.id)?.muzzle ?? { x: f.x + f.face * 34, y: f.y - 60 };
      const far = f.face > 0 ? this.w.cam + W + 10 : this.w.cam - 10;
      const run = Math.abs(far - m.x);
      const pulse = calm ? 1 : Math.floor(now / 50) % 2 ? 1 : 0.55;
      for (const s of own.slopes) {
        const y1 = m.y + s * run;
        const ground = f.y + s * Math.abs(m.x - f.x);
        if (own.locked) {
          g.lineStyle(3, 0xff2a20, 0.28 * pulse).lineBetween(m.x, m.y, far, y1);
          g.lineStyle(1, 0xffd0c0, 0.95 * pulse).lineBetween(m.x, m.y, far, y1);
          g.lineStyle(3, 0xff2a20, 0.34 * pulse).lineBetween(m.x, ground, far, ground + s * run);
        } else {
          g.lineStyle(1, 0xff4438, 0.7).lineBetween(m.x, m.y, far, y1);
          g.lineStyle(1, 0xff4438, 0.3).lineBetween(m.x, ground, far, ground + s * run);
        }
      }
      g.fillStyle(0xff5040, own.locked ? pulse : 0.8).fillRect(m.x - 1, m.y - 1, 3, 3);
    }
  }

  destroy(): void {
    for (const v of this.map.values()) v.destroy();
    this.map.clear();
  }
}
