/** The arcade HUD, drawn over the graded picture so it always stays legible. */
import Phaser from 'phaser';
import { HERO } from '../data/hero';
import { TURNS } from '../sim/bosses';
import { FOCUS, STYLE, COMBO_WINDOW } from '../sim/rules';
import type { BossKind, Fighter } from '../sim/types';
import type { World } from '../sim/world';
import { KIND_NAME, TIER_NAME, say } from '../ui/labels';
import { H, W, clamp, useGrid } from './screen';
import { COUNTER, GO, TOP, ink, type Box } from './settle';
import { place, readySheet } from './sheet';

type Text = Phaser.GameObjects.BitmapText;
const INK = 0x0c0a14;
const CREAM = 0xf6ecd2;
const MINT = 0x46dba4;
const GOLD = 0xffbe3c;
const CRIMSON = 0xe0384a;
const RANK_TINT = [0xb8b4c8, 0x8fd8ff, 0x7df0b0, 0xffc640, 0xff5a6a];
const BAR_X = 76;
const BAR_W = 168;

interface Banner { box: Phaser.GameObjects.Container; t: number; life: number; room: Box }

export class Hud extends Phaser.Scene {
  private w!: World;
  private g!: Phaser.GameObjects.Graphics;
  private portrait!: Phaser.GameObjects.Image;
  private name!: Text;
  private score!: Text;
  private badge!: Text;
  private focusText!: Text;
  private ammo!: Text;
  private ammoIcon!: Phaser.GameObjects.Image;
  private comboN!: Text;
  private comboL!: Text;
  private rankT!: Text;
  private art!: Text;
  private tag!: Text;
  private foeName!: Text;
  private bossPic!: Phaser.GameObjects.Image;
  private bossName!: Text;
  private bossTag!: Text;
  private goBox!: Phaser.GameObjects.Container;
  private hint!: Phaser.GameObjects.Container;
  private hintText!: Text;
  private bars: Phaser.GameObjects.Rectangle[] = [];
  private banners: Banner[] = [];
  private lag = 1;
  private bossLag = 1;
  private foe: Fighter | null = null;
  private foeT = 0;
  private foeLag = 1;
  private shown = 0;
  private bump = 0;
  private rankBump = 0;
  private tierBump = 0;
  private lastTier = -1;
  private hurt = 0;
  private boss: Fighter | null = null;
  private cine = 0;
  private cineTo = 0;
  private hintT = 0;
  calm = false;
  goOn = false;

  constructor() {
    super('Hud');
  }

  create(data: { world: World }): void {
    this.w = data.world;
    useGrid(this.cameras.main);
    this.banners = [];
    this.bars = [];
    this.boss = this.foe = null;
    this.lag = this.bossLag = 1;
    this.lastTier = -1;
    this.shown = 0;
    this.cine = this.cineTo = 0;
    this.goOn = false;
    this.hintT = 0;
    const text = (x: number, y: number, font: string, s = ''): Text => this.add.bitmapText(x, y, font, s);

    for (let i = 0; i < 2; i++) this.bars.push(this.add.rectangle(0, i ? H : 0, W, 40, 0x000000).setOrigin(0, i ? 0 : 1).setDepth(20));
    this.g = this.add.graphics();
    this.portrait = this.add.image(10, 10, 'p_hero0').setOrigin(0);
    this.name = text(BAR_X, 1, 'f18', 'Ellis').setTint(CREAM);
    this.score = text(BAR_X + BAR_W, 1, 'f18').setOrigin(1, 0).setTint(0xd8d0e8);
    this.badge = text(38, 70, 'f8').setOrigin(0.5, 0);
    this.focusText = text(BAR_X + BAR_W / 2, 44, 'f8').setOrigin(0.5, 0);
    this.ammoIcon = this.add.image(BAR_X + 12, 66, 'props', 'gun').setVisible(false);
    this.ammo = text(BAR_X + 30, 55, 'f18').setTint(CREAM);
    // the counter keeps to its own corner (COUNTER): 12 hits / Bostin' / Taekwondo / Spinning back kick
    this.comboN = text(597, 66, 'f41').setOrigin(1, 0);
    this.comboL = text(630, 84, 'f18', 'hits').setOrigin(1, 0).setTint(CREAM);
    this.rankT = text(630, 122, 'f27').setOrigin(1, 0.5);
    this.art = text(630, 133, 'f18').setOrigin(1, 0).setTint(0xc8b8d8);
    this.tag = text(630, 149, 'f18').setOrigin(1, 0).setTint(CREAM);
    this.foeName = text(632, 1, 'f18').setOrigin(1, 0).setTint(CREAM);
    this.bossPic = this.add.image(574, 10, 'p_hero0').setOrigin(0).setVisible(false);
    this.bossName = text(564, 1, 'f18').setOrigin(1, 0).setTint(CREAM);
    this.bossTag = text(564, 40, 'f8').setOrigin(1, 0).setTint(0xc8b8d8);

    const arrow = this.add.image(0, 0, 'fx', 'arrow');
    place(arrow, 'fx', 'arrow', readySheet(this, 'fx').frames.arrow!, false);
    this.goBox = this.add.container(560, 202, [text(-34, -24, 'f41', 'GO').setOrigin(1, 0).setTint(GOLD), arrow]).setVisible(false).setDepth(5);

    this.hintText = text(0, 0, 'f18').setOrigin(0.5, 0.5).setTint(CREAM);
    this.hint = this.add.container(W / 2, 349, [this.add.rectangle(0, 0, 10, 20, INK, 0.8), this.hintText]).setVisible(false).setDepth(6);
  }

  // ---------------------------------------------------------------- things the stage tells it
  struck(f: Fighter): void {
    if (f.boss) return;
    if (this.foe !== f) this.foeLag = clamp(f.hp / f.max + 0.2, 0, 1);
    this.foe = f;
    this.foeT = 150;
  }
  comboUp(): void {
    this.bump = 1;
  }
  rankUp(): void {
    this.rankBump = 1;
  }
  heroHurt(): void {
    this.hurt = 1;
  }
  setBoss(f: Fighter): void {
    this.boss = f;
    this.bossLag = 0;
  }
  hideBoss(): void {
    this.boss = null;
  }
  say(text: string, seconds = 5): void {
    this.hintText.setText(text);
    (this.hint.list[0] as Phaser.GameObjects.Rectangle).setSize(this.hintText.width + 22, 20);
    this.hint.setVisible(true);
    this.hintT = seconds * 1000;
  }
  hush(): void {
    this.hintT = Math.min(this.hintT, 250);
  }

  /** Centred card: small line, big line, small line. A new card always takes the place of the one before, and goes beneath a message that is already `up`. */
  card(top: string, big: string, low: string, life = 2600, tint = CREAM, up: Box[] = []): void {
    for (const n of this.banners) n.life = Math.min(n.life, n.t + 160);
    const parts: Phaser.GameObjects.GameObject[] = [];
    const main = !!(top || low);
    const b = this.add.bitmapText(0, 0, main ? 'f41' : 'f27', big).setOrigin(0.5, 0.5).setTint(tint);
    const w = main ? Math.max(260, b.width + 90) : b.width + 60;
    const h = main ? 52 : 32;
    parts.push(this.add.rectangle(0, 2, w, h, INK, 0.66), this.add.rectangle(0, 1 - h / 2, w, 2, tint, 0.9), this.add.rectangle(0, 3 + h / 2, w, 2, tint, 0.9), b);
    if (top) parts.push(this.add.bitmapText(0, -38, 'f18', top).setOrigin(0.5, 0.5).setTint(GOLD));
    if (low) parts.push(this.add.bitmapText(0, 42, 'f18', low).setOrigin(0.5, 0.5).setTint(CREAM));
    const x = (W - w) / 2;
    const half = main ? 52 : 18;
    let cy = main ? 132 : 104;
    for (const r of up) if (r.x < x + w && x < r.x + r.w && r.y < cy + half && cy - half < r.y + r.h + 4) cy = Math.round(r.y + r.h + 4 + half);
    this.banners.push({ box: this.add.container(W / 2, cy, parts).setDepth(10), t: main || !this.banners.length ? 0 : -180, life, room: { x, y: cy - half, w, h: half * 2 + 4 } });
  }
  /** Letterbox, a big portrait and a name. */
  bossCard(kind: BossKind, name: string, tag: string, life: number): void {
    this.cineTo = 1;
    for (const n of this.banners) n.life = Math.min(n.life, n.t + 160);
    const pic = this.add.image(-118, 0, `big_${kind}`).setOrigin(0.5).setFlipX(true);
    const frame = this.add.rectangle(-118, 0, 154, 154, CRIMSON);
    const big = this.add.bitmapText(-24, -32, 'f41', name).setTint(CREAM);
    // the panel runs from behind the picture to just past the name, however long that is
    const wide = Math.max(262, big.width + 50);
    const mid = wide / 2 - 57;
    const box = this.add.container(W / 2 - 40 - (wide - 262) / 2, 152, [
      this.add.rectangle(mid, 2, wide, 74, INK, 0.72), this.add.rectangle(mid, -36, wide, 2, CRIMSON), this.add.rectangle(mid, 40, wide, 2, CRIMSON), frame, pic,
      big, this.add.bitmapText(-22, 12, 'f18', tag).setTint(GOLD),
    ]);
    this.banners.push({ box: box.setDepth(21), t: 0, life, room: { x: 80, y: 72, w: 420, h: 160 } });
  }
  get carded(): boolean {
    return this.banners.length > 0;
  }
  /** Somebody is about to speak: whatever is written across the middle goes. */
  uncard(): void {
    for (const n of this.banners) n.life = Math.min(n.life, n.t + 160);
  }
  /** Screen space that floating words have to keep off. `counter` holds the combo's corner even while it is empty. */
  busy(counter: boolean): Box[] {
    return [...TOP, ...(counter ? [COUNTER] : []), ...(this.goOn ? [GO] : []), ...this.banners.map((n) => n.room)];
  }
  /** Where the counter's lettering is right now, for the playtest. */
  boxes(): (Box & { s: string })[] {
    if (!this.sys.isActive()) return [];
    return [this.comboN, this.comboL, this.rankT, this.art, this.tag].filter((t) => t.visible && t.text).map((t) => ink(t));
  }
  endCine(): void {
    this.cineTo = 0;
  }

  // ---------------------------------------------------------------- drawing
  private bar(x: number, y: number, w: number, h: number, v: number, lag: number, color: number, back = 0x2a2436): void {
    const { g } = this;
    g.fillStyle(INK, 1).fillRect(x - 2, y - 2, w + 4, h + 4);
    g.fillStyle(back, 1).fillRect(x, y, w, h);
    g.fillStyle(0xfff0e0, 1).fillRect(x, y, Math.round(w * clamp(lag, 0, 1)), h);
    const n = Math.round(w * clamp(v, 0, 1));
    g.fillStyle(color, 1).fillRect(x, y, n, h);
    g.fillStyle(0xffffff, 0.38).fillRect(x, y, n, Math.max(1, Math.floor(h * 0.28)));
    g.fillStyle(0x000000, 0.24).fillRect(x, y + h - Math.max(1, Math.floor(h * 0.3)), n, Math.max(1, Math.floor(h * 0.3)));
  }

  override update(now: number, delta: number): void {
    const { w, g } = this;
    if (!w) return;
    const s = Math.min(delta, 100) / 1000;
    const beat = this.calm ? 1 : 0.5 + 0.5 * Math.sin(now * 0.012);
    const h = w.hero;
    g.clear();

    // letterbox
    this.cine += (this.cineTo - this.cine) * Math.min(1, s * 7);
    this.bars[0]!.setY(Math.round(34 * this.cine));
    this.bars[1]!.setY(H - Math.round(34 * this.cine));
    const show = 1 - this.cine;
    g.setAlpha(show);
    for (const o of [this.portrait, this.name, this.score, this.badge, this.focusText]) o.setAlpha(show);

    // ---- hero
    this.hurt = Math.max(0, this.hurt - s * 3.4);
    const jolt = this.hurt > 0 && !this.calm ? Math.round(Math.sin(now * 0.09) * 3 * this.hurt) : 0;
    if (this.lastTier !== w.tier) {
      if (this.lastTier >= 0 && w.tier > this.lastTier) this.tierBump = 1;
      this.lastTier = w.tier;
      this.portrait.setTexture(`p_hero${w.tier}`);
      this.badge.setText(TIER_NAME[w.tier]).setTint([CREAM, 0xffb0a0, 0xff7a70, 0xff4a58][w.tier]!);
    }
    this.tierBump = Math.max(0, this.tierBump - s * 1.6);
    const edge = this.tierBump > 0 ? CRIMSON : w.focusOn() ? GOLD : 0x5a4c66;
    g.fillStyle(INK, 1).fillRect(6 + jolt, 6, 64, 64);
    g.fillStyle(edge, 1).fillRect(8 + jolt, 8, 60, 60);
    this.portrait.setX(10 + jolt);
    // suit badge: a drop for each step the suit has gone
    g.fillStyle(INK, 0.86).fillRect(6, 69, 64, 19);
    for (let i = 0; i < 3; i++) this.drop(24 + i * 12, 83, i < w.tier ? CRIMSON : 0x4a4256);

    const hp = clamp(h.hp / h.max, 0, 1);
    this.lag = this.lag > hp ? Math.max(hp, this.lag - s * 0.5) : hp;
    this.bar(BAR_X, 21, BAR_W, 10, hp, this.lag, hp < 0.3 ? (beat > 0.5 ? 0xff5a5a : CRIMSON) : MINT);
    const full = w.focus >= FOCUS.max || w.focusOn();
    this.bar(BAR_X, 36, BAR_W, 6, w.focus / FOCUS.max, w.focus / FOCUS.max, w.focusOn() ? 0xff9a20 : full ? (beat > 0.5 ? 0xffe08a : GOLD) : 0xc98a2a);
    for (let i = 1; i < 4; i++) g.fillStyle(INK, 0.7).fillRect(BAR_X + Math.round((BAR_W * i) / 4), 36, 1, 6);
    this.focusText.setText(w.focusOn() ? 'In focus' : full ? `Focus ready: ${say('focus')}` : 'Focus').setTint(full ? 0xffe08a : 0xb0a8bc);
    this.shown = this.shown < w.score ? Math.min(w.score, this.shown + Math.max(7, (w.score - this.shown) * s * 6)) : w.score;
    this.score.setText(String(Math.round(this.shown)).padStart(6, '0'));

    // ---- ammunition, only when it matters
    const gun = w.armed && show > 0.5;
    this.ammoIcon.setVisible(gun);
    this.ammo.setVisible(gun);
    if (gun) {
      this.ammo.setText(w.ammo > 0 ? `${w.ammo}` : `Empty: ${say('shoot')} to throw`).setTint(w.ammo > 3 ? CREAM : 0xff8a70);
      const n = Math.min(24, w.ammo);
      for (let i = 0; i < n; i++) g.fillStyle(i < HERO.clip ? 0xe8b850 : 0xb8c4d8, 1).fillRect(BAR_X + 52 + i * 5, 60, 3, 9);
    }

    // ---- combo and style
    this.bump = Math.max(0, this.bump - s * 7);
    this.rankBump = Math.max(0, this.rankBump - s * 3);
    const on = w.combo >= 2 && show > 0.5;
    for (const o of [this.comboN, this.comboL, this.rankT, this.art, this.tag]) o.setVisible(on);
    if (on) {
      const tint = RANK_TINT[w.rank]!;
      this.comboN.setText(String(w.combo)).setTint(tint).setScale(1 + this.bump * 0.22);
      const left = w.comboT / COMBO_WINDOW;
      g.fillStyle(INK, 0.8).fillRect(560, 104, 70, 4);
      g.fillStyle(tint, 1).fillRect(560 + Math.round(70 * (1 - left)), 105, Math.round(70 * left), 2);
      this.rankT.setText(STYLE[w.rank]!).setTint(tint).setScale(1 + this.rankBump * 0.18);
      this.art.setText(w.tag ? w.tagArt : '');
      this.tag.setText(w.tag);
    }

    // ---- whoever he hit last
    const f = this.foe;
    if (this.foeT > 0) this.foeT -= s * 60;
    const target = !this.boss && f && this.foeT > 0 && show > 0.5;
    this.foeName.setVisible(!!target);
    if (target) {
      const v = clamp(f.hp / f.max, 0, 1);
      this.foeLag = this.foeLag > v ? Math.max(v, this.foeLag - s * 0.9) : v;
      this.foeName.setText(KIND_NAME[f.kind]);
      this.bar(500, 21, 132, 7, v, this.foeLag, CRIMSON);
    }

    // ---- boss
    const b = this.boss;
    const bossOn = !!b && show > 0.3;
    this.bossPic.setVisible(bossOn);
    this.bossName.setVisible(bossOn);
    this.bossTag.setVisible(bossOn);
    if (b && bossOn) {
      const v = clamp(b.hp / b.max, 0, 1);
      this.bossLag = this.bossLag < v && this.bossLag < 0.999 && b.hp === b.max ? Math.min(1, this.bossLag + s * 1.3) : this.bossLag > v ? Math.max(v, this.bossLag - s * 0.4) : v;
      this.bossPic.setTexture(`p_${b.kind}`);
      g.fillStyle(INK, 1).fillRect(570, 6, 64, 64);
      g.fillStyle(b.ai.phase ? CRIMSON : 0x7a3040, 1).fillRect(572, 8, 60, 60);
      this.bossName.setText(w.stage.bossName);
      this.bossTag.setText(w.stage.bossTag);
      // small letters need something plain behind them
      g.fillStyle(INK, 0.66).fillRect(564 - this.bossTag.width - 4, 40, this.bossTag.width + 8, this.bossTag.height + 1);
      const bw = 196;
      this.bar(564 - bw, 21, bw, 10, Math.min(v, this.bossLag), this.bossLag, b.ai.phase ? 0xff5a30 : CRIMSON);
      // a notch for each time there is worse to come
      for (const t of TURNS[b.kind as BossKind]) g.fillStyle(INK, 0.8).fillRect(564 - bw + Math.round(bw * t), 21, 1, 10);
      // the stagger bar: fill it and he is open
      this.bar(564 - bw, 35, bw, 2, b.state === 'dazed' ? 1 : b.ai.posture / 100, 0, b.state === 'dazed' ? 0xffffff : 0x7fc8ff);
    }

    // ---- prompts
    this.goBox.setVisible(this.goOn && show > 0.5 && (this.calm || Math.floor(now / 260) % 3 < 2));
    this.goBox.setX(560 + (this.calm ? 0 : Math.round(Math.abs(Math.sin(now * 0.006)) * 9)));
    if (this.hintT > 0) {
      this.hintT -= s * 1000;
      this.hint.setAlpha(clamp(this.hintT / 250, 0, 1) * show);
      if (this.hintT <= 0) this.hint.setVisible(false);
    }
    for (const n of this.banners) {
      n.t += s * 1000;
      if (n.t < 0) {
        n.box.setAlpha(0);
        continue;
      }
      const inn = clamp(n.t / 260, 0, 1);
      const out = clamp((n.life - n.t) / 260, 0, 1);
      const e = 1 - (1 - inn) ** 3;
      n.box.setAlpha(Math.min(e, out));
      n.box.x = Math.round(n.box.x);
      n.box.setData('x', n.box.getData('x') ?? n.box.x);
      n.box.setX(Math.round((n.box.getData('x') as number) + (1 - e) * 60 - (1 - out) * 40));
      if (n.t >= n.life) n.box.destroy();
    }
    this.banners = this.banners.filter((n) => n.t < n.life);
  }

  /** A small blood drop, drawn in whole pixels. */
  private drop(x: number, y: number, color: number): void {
    const { g } = this;
    g.fillStyle(color, 1).fillRect(x - 1, y - 4, 2, 2).fillRect(x - 2, y - 2, 4, 2).fillRect(x - 3, y, 6, 3).fillRect(x - 2, y + 3, 4, 1);
  }
}
