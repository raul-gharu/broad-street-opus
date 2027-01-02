/**
 * The fight as the Roblox version shows it. Alone, it is the browser's own, step for step. With friends, the fight is being
 * worked out on the server, so here it is only shown: each person in it wears his own suit and has his name over his head.
 */
import { HERO_LOOK } from '../src/data/hero';
import type { Ev, Fighter } from '../src/sim/types';
import type { World } from '../src/sim/world';
import { lensFor, type Lens } from '../src/view/actors';
import { Hud } from '../src/view/hud';
import { Stage, type StageArgs } from '../src/view/stage';
import { Title } from '../src/view/title';

export { arrange, ROW, NOTE } from '../src/ui/arrange';
export { SCENERY } from '../src/data/scenery';

/** What a shared fight also says about each person in it. */
interface Member extends Fighter { tier?: number; focusT?: number; primed?: number; sight?: { locked: boolean; slopes: number[] } | false }
/** A fight somewhere else. See roblox/src/client/Mirror.luau. */
export interface Feed {
  world: World;
  seat: number;
  names: string[];
  go(this: void, seconds: number, tick: (this: void) => void, tell: (this: void, e: Ev) => void, halted: (this: void) => boolean): number;
  talked(this: void): void;
}
export interface ShowArgs extends StageArgs { feed?: Feed }

const SIGNS = [0xf6ecd2, 0x8fd8ff, 0x7df0b0, 0xffb0e0];

export class Show extends Stage {
  private tags: Phaser.GameObjects.BitmapText[] = [];
  private floored = false;
  private get feed(): Feed | undefined {
    return (this.args as ShowArgs).feed;
  }

  override create(): void {
    this.tags = [];
    this.floored = false;
    super.create();
    const f = this.feed;
    if (!f) return;
    for (let i = 0; i < f.names.length; i++) this.tags.push(this.add.bitmapText(0, 0, 'f18', f.names[i]!).setOrigin(0.5, 1).setDepth(590).setTint(SIGNS[i] ?? 0xffffff).setVisible(false));
  }
  protected override fight(): World {
    return this.feed?.world ?? super.fight();
  }
  protected override lens(): Lens {
    const own = lensFor(this.world);
    const f = this.feed;
    if (!f) return own;
    return {
      texture: (q) => {
        if (q.kind !== 'hero') return own.texture(q);
        const seat = this.world.heroes.indexOf(q);
        return `${HERO_LOOK.sheet}-${(q as Member).tier ?? 0}${seat > 0 ? `@${seat}` : ''}`;
      },
      focus: (q) => ((q as Member).focusT ? 1 : 0),
      primed: (q) => ((q as Member).primed ?? 0) > 0,
      aim: (q) => (q as Member).sight || null,
    };
  }
  protected override play(dt: number): number {
    const f = this.feed;
    if (!f) return super.play(dt);
    return f.go(dt / 1000, () => {
      this.stats.ticks++;
    }, (e) => this.happen(e), () => this.frozen);
  }
  /** With friends about, only what happens to him and near him is his. */
  protected override his(hit: Extract<Ev, { e: 'hit' }>): boolean {
    if (!this.feed) return true;
    const h = this.world.hero;
    return hit.onHero ? hit.id === h.id : Math.abs(hit.x - h.x) < 120;
  }
  protected override talked(): void {
    const f = this.feed;
    if (!f) {
      super.talked();
      return;
    }
    f.talked();
    if (f.names.length > 1) this.hud.say('Waiting for the others', 40);
  }
  protected override draw(a: number, dt: number, now: number): void {
    super.draw(a, dt, now);
    const f = this.feed;
    if (!f || !this.tags.length) return;
    const { world: w } = this;
    const up: { x: number; y: number }[] = [];
    w.heroes.forEach((h, i) => {
      const t = this.tags[i];
      if (!t) return;
      const on = w.fighters.includes(h) && h.state !== 'dead' && w.phase !== 'bossintro';
      t.setVisible(on);
      if (!on) return;
      const x = Math.round(h.px + (h.x - h.px) * a);
      let y = Math.round(h.py + (h.y - h.py) * a - h.z - h.h - 6);
      // shoulder to shoulder, one name goes above the other
      for (const q of up) if (Math.abs(q.x - x) < 60 && Math.abs(q.y - y) < 13) y = q.y - 13;
      up.push({ x, y });
      t.setPosition(x, y);
    });
    const fallen = w.hero.state === 'dead' && w.phase !== 'down';
    if (fallen === this.floored) return;
    this.floored = fallen;
    if (fallen) this.hud.say('You get up again if a friend stays standing', 9);
    else this.hud.hush();
  }
}

export const newShow = (): Show => new Show();
export const newHud = (): Hud => new Hud();
export const newTitle = (): Title => new Title();
