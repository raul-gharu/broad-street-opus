/**
 * The game itself: fighters, props, pickups and the camera lock, advanced 60 times a second. No Phaser in here.
 *
 * Up to four people can share a street. Everything that belongs to one player rather than to the street (MINE, below)
 * sits on the world for whoever's turn it is, and `as` changes the turn. With one player it never does anything.
 */
import { BOSSES, DIFFICULTY, FOES, type Difficulty, type DifficultyId } from '../data/foes';
import { HERO } from '../data/hero';
import type { HitDef, MoveDef } from '../data/moves';
import { FOE_MOVES } from '../data/moves';
import { PICKUPS, PROPS, type StageDef } from '../data/stages';
import { stepBoss } from './bosses';
import { startFlow, stepFlow } from './flow';
import { stepFoes } from './foes';
import { stepHazards } from './hazards';
import { onHeroStruck, stepHero } from './hero';
import { side } from './num';
import { Rng } from './rng';
import {
  COMBO_WINDOW, FOCUS, InputBuffer, clampFocus, connects, critChance, damage, emptyPad, focusGain, goreDealt, goreTaken, hitStop, juggleScale, sameLane, scoreMult, styleGain, styleRank, suitTier, trauma,
  type Pad, type Tier, type Weight,
} from './rules';
import { EDGE, FLOOR0, FLOOR1, VIEW_W, laneY } from './street';
import type { Ai, Ev, Fighter, Hazard, Kind, Pickup, PickupKind, Prop, Shot, State } from './types';

export { BACK_UP, EDGE, FLOOR0, FLOOR1, VIEW_W, laneY } from './street';

export type Phase = 'advance' | 'fight' | 'bossintro' | 'boss' | 'won' | 'clear' | 'down';

const newAi = (): Ai => ({ who: 0, think: 0, goal: 'approach', gx: 0, gy: 0, side: 1, cool: 0, token: false, aim: 0, aimY: 0, phase: 0, step: 0, tick: 0, pattern: '', last: '', posture: 0, n: 0, due: 240, tx: 0, ty: 0, dir: 1, way: 0 });

export interface WorldOptions {
  stage: StageDef;
  difficulty?: DifficultyId;
  seed?: number;
  /** start at this zone (used by continues, tests and the stage select) */
  zone?: number;
  /** hold each boss at the door until somebody calls `endTalk`. Off for tests and bots, who have nothing to say. */
  talks?: boolean;
  /** one to four */
  players?: number;
}

/** One player's own things. */
export interface Seat {
  hero: Fighter;
  input: InputBuffer;
  pad: Pad;
  focus: number;
  focusT: number;
  combo: number;
  comboT: number;
  bestCombo: number;
  style: number;
  rank: number;
  recent: string[];
  gore: number;
  tier: Tier;
  armed: boolean;
  ammo: number;
  score: number;
  damageTaken: number;
  continues: number;
  kos: number;
  primed: number;
  perfect: boolean;
  dashCool: number;
  dashX: number;
  dashY: number;
  held: Fighter | null;
  knees: number;
  pushT: number;
  runArmed: boolean;
  mash: number;
  tag: string;
  tagArt: string;
}
const MINE: readonly (keyof Seat)[] = [
  'hero', 'input', 'pad', 'focus', 'focusT', 'combo', 'comboT', 'bestCombo', 'style', 'rank', 'recent', 'gore', 'tier', 'armed', 'ammo', 'score', 'damageTaken',
  'continues', 'kos', 'primed', 'perfect', 'dashCool', 'dashX', 'dashY', 'held', 'knees', 'pushT', 'runArmed', 'mash', 'tag', 'tagArt',
];
const newSeat = (hero: Fighter): Seat => ({
  hero, input: new InputBuffer(), pad: emptyPad(), focus: 0, focusT: 0, combo: 0, comboT: 0, bestCombo: 0, style: 0, rank: 0, recent: [], gore: 0, tier: 0, armed: false, ammo: 0, score: 0,
  damageTaken: 0, continues: 0, kos: 0, primed: 0, perfect: false, dashCool: 0, dashX: 0, dashY: 0, held: null, knees: 0, pushT: 0, runArmed: false, mash: 0, tag: '', tagArt: '',
});

/** How little of a throw each heavy body takes: along the street, and off the ground. */
const HEFT: Partial<Record<Kind, [number, number]>> = { anvil: [0.45, 0.7], gauntlet: [0.62, 0.85], thug: [0.8, 1], fiend: [1.15, 1.05] };

export class World {
  readonly rng: Rng;
  readonly stage: StageDef;
  readonly diff: Difficulty;
  /** everybody's hero, in the order they joined */
  readonly heroes: Fighter[] = [];
  /** everybody's own things. The one at `seat` is out of date: his are on the world itself. */
  readonly seats: Seat[] = [];
  seat = 0;
  /** seats whose player has gone home */
  readonly empty: boolean[] = [];
  tick = 0;
  nextId = 1;
  fighters: Fighter[] = [];
  props: Prop[] = [];
  pickups: Pickup[] = [];
  shots: Shot[] = [];
  hazards: Hazard[] = [];
  events: Ev[] = [];

  // camera and progress
  cam = 0;
  camPrev = 0;
  camMin = 0;
  camMax = 0;
  zone = -1;
  wave = 0;
  waveT = 0;
  pending: { kind: Kind; from: 'L' | 'R'; at: number; lane: number }[] = [];
  phase: Phase = 'advance';
  phaseT = 0;
  boss: Fighter | null = null;
  /** the street lights are on */
  lit = true;
  /** ticks until the next tram, on a street that has one */
  tramT = 0;
  readonly talks: boolean;
  /** a conversation is holding the fight up */
  talking = false;

  // time
  hitstop = 0;
  slow = 0;

  // whoever's turn it is
  hero: Fighter;
  input: InputBuffer;
  pad: Pad;
  focus = 0;
  focusT = 0;
  combo = 0;
  comboT = 0;
  bestCombo = 0;
  style = 0;
  rank = 0;
  recent: string[] = [];
  gore = 0;
  tier: Tier = 0;
  armed = false;
  ammo = 0;
  score = 0;
  damageTaken = 0;
  continues = 0;
  kos = 0;
  /** the next blow is a certain critical, earned by a perfect dodge */
  primed = 0;
  perfect = false;
  dashCool = 0;
  dashX = 0;
  dashY = 0;
  held: Fighter | null = null;
  knees = 0;
  pushT = 0;
  runArmed = false;
  /** presses made while somebody has hold of him */
  mash = 0;
  /** what the player last did, for the move tag */
  tag = '';
  tagArt = '';

  constructor(o: WorldOptions) {
    this.rng = new Rng(o.seed ?? 1);
    this.stage = o.stage;
    this.talks = !!o.talks;
    this.diff = DIFFICULTY[o.difficulty ?? 'normal'];
    for (let i = 0; i < Math.max(1, Math.min(4, o.players ?? 1)); i++) {
      const h = this.make('hero', 70, laneY(0.5));
      h.ai.who = i;
      this.heroes.push(h);
      this.seats.push(newSeat(h));
      this.empty.push(false);
      this.fighters.push(h);
    }
    const first = this.seats[0]!;
    this.hero = first.hero;
    this.input = first.input;
    this.pad = first.pad;
    for (const p of o.stage.props) {
      const d = PROPS[p.kind];
      this.props.push({ id: this.nextId++, kind: p.kind, x: p.x, y: laneY(p.lane), hp: d.hp, max: d.hp, state: 0, hw: d.hw, drop: p.drop ?? null, shake: 0 });
    }
    for (const p of o.stage.pickups) this.drop(p.kind, p.x, laneY(p.lane), false);
    startFlow(this, o.zone ?? 0);
  }

  // ---------------------------------------------------------------- making things
  make(kind: Kind, x: number, y: number): Fighter {
    const d = kind === 'hero' ? { hp: HERO.hp, hw: HERO.hw, h: HERO.h } : FOES[kind];
    const boss = (BOSSES as readonly Kind[]).includes(kind);
    // a boss has more of himself to go round when there is a crowd to see it
    const hp = kind === 'hero' ? d.hp : Math.round(d.hp * this.diff.hp * (boss ? 1 + 0.65 * (this.seats.length - 1) : 1));
    return {
      id: this.nextId++, kind, boss, x, y, z: 0, vx: 0, vy: 0, vz: 0, px: x, py: y, pz: 0, face: kind === 'hero' ? 1 : -1, hw: d.hw, h: d.h, hp, max: hp,
      state: 'idle', t: 0, anim: 'idle', animT: 0, animRate: 1, move: null, moveId: '', struck: new Set(), connected: false, stun: 0, invuln: 0, juggle: 0, hurtFlip: false,
      flash: 0, thrown: 0, bounced: false, stance: '', ai: newAi(), remove: false,
    };
  }
  spawn(kind: Kind, from: 'L' | 'R', lane: number): Fighter {
    const f = this.make(kind, from === 'L' ? this.cam - 34 : this.cam + VIEW_W + 34, laneY(lane));
    f.face = from === 'L' ? 1 : -1;
    f.state = 'enter';
    f.anim = 'walk';
    f.ai.side = from === 'L' ? -1 : 1;
    f.ai.cool = this.rng.int(20, 60);
    this.fighters.push(f);
    return f;
  }
  drop(kind: PickupKind, x: number, y: number, pop = true): Pickup {
    const p: Pickup = { id: this.nextId++, kind, x, y, z: pop ? 18 : 0, vx: pop ? this.rng.range(-0.7, 0.7) : 0, vz: pop ? 3.4 : 0, t: 0, px: x, pz: 0 };
    this.pickups.push(p);
    if (pop) this.events.push({ e: 'drop', id: p.id, x, y, kind, value: 0 });
    return p;
  }

  // ---------------------------------------------------------------- queries
  foes(): Fighter[] {
    return this.fighters.filter((f) => f.kind !== 'hero' && f.state !== 'dead');
  }
  /** Make it player `i`'s turn. */
  as(i: number): void {
    if (i === this.seat) return;
    const world = this as unknown as Record<string, unknown>;
    const from = this.seats[this.seat]! as unknown as Record<string, unknown>;
    const to = this.seats[i]! as unknown as Record<string, unknown>;
    for (const k of MINE) {
      from[k] = world[k];
      world[k] = to[k];
    }
    this.seat = i;
  }
  /** Nobody else is still on his feet. */
  alone(h: Fighter): boolean {
    return this.heroes.every((o) => o === h || o.state === 'dead');
  }
  focusOn(): boolean {
    return this.focusT > 0;
  }
  timeScale(): number {
    return this.slow > 0 ? 0.32 : 1;
  }
  onScreen(x: number, m = 0): boolean {
    return x > this.cam - m && x < this.cam + VIEW_W + m;
  }

  // ---------------------------------------------------------------- state helpers
  set(f: Fighter, state: State, anim?: string, rate = 1): void {
    f.state = state;
    f.t = 0;
    f.move = null;
    f.moveId = '';
    if (anim !== undefined) this.play(f, anim, rate, true);
  }
  play(f: Fighter, anim: string, rate = 1, restart = false): void {
    if (f.stance !== '' && (anim === 'idle' || anim === 'walk' || anim === 'dazed')) anim += f.stance;
    if (f.anim !== anim || restart) {
      f.anim = anim;
      f.animT = 0;
    }
    f.animRate = rate;
  }
  begin(f: Fighter, id: string, move: MoveDef, state: State = 'attack'): void {
    f.state = state;
    f.t = 0;
    f.move = move;
    f.moveId = id;
    f.struck.clear();
    f.connected = false;
    this.play(f, move.anim, 1, true);
    this.events.push({ e: 'swing', id: f.id, move: id, heavy: !!move.heavy, hero: f.kind === 'hero', kind: f.kind });
    if (move.label !== undefined) {
      this.tag = move.label;
      this.tagArt = move.art ?? '';
      this.events.push({ e: 'move', label: move.label, art: move.art ?? '' });
    }
  }

  // ---------------------------------------------------------------- one tick
  step(pad: Pad): void {
    this.stepAll([pad]);
  }
  /** One pad for each player. */
  stepAll(pads: readonly Pad[]): void {
    for (const f of this.fighters) {
      f.px = f.x;
      f.py = f.y;
      f.pz = f.z;
      if (f.flash > 0) f.flash--;
    }
    for (const p of this.pickups) {
      p.px = p.x;
      p.pz = p.z;
    }
    for (const s of this.shots) s.px = s.x;
    this.camPrev = this.cam;
    const frozen = this.hitstop > 0;
    for (let i = 0; i < this.seats.length; i++) {
      this.as(i);
      this.pad = pads[i] ?? emptyPad();
      this.input.feed(this.pad, frozen);
    }
    if (frozen) {
      this.hitstop--;
      return;
    }
    this.tick++;
    if (this.slow > 0) this.slow--;
    for (let i = 0; i < this.seats.length; i++) {
      this.as(i);
      this.meters();
    }
    stepFlow(this);
    for (let i = 0; i < this.seats.length; i++) {
      this.as(i);
      stepHero(this);
    }
    stepFoes(this);
    if (this.boss && this.boss.state !== 'dead') stepBoss(this, this.boss);
    if (this.hazards.length > 0) stepHazards(this);
    for (const f of this.fighters) this.body(f);
    this.swings();
    this.separate();
    this.stepShots();
    this.stepPickups();
    for (const p of this.props) if (p.shake > 0) p.shake--;
    if (this.fighters.some((f) => f.remove)) this.fighters = this.fighters.filter((f) => !f.remove);
  }

  private meters(): void {
    if (this.comboT > 0 && --this.comboT === 0) {
      this.combo = 0;
      this.recent.length = 0;
    }
    if (this.style > 0) this.addStyle(this.comboT > 0 ? -0.035 : -0.16);
    if (this.primed > 0) this.primed--;
    if (this.dashCool > 0) this.dashCool--;
    if (this.focusT > 0) {
      this.focusT--;
      this.focus = (this.focusT / FOCUS.ticks) * FOCUS.max;
      if (this.focusT === 0) {
        this.focus = 0;
        this.events.push({ e: 'focus', on: false, x: this.hero.x, y: this.hero.y });
      }
    }
  }
  addStyle(v: number): void {
    this.style = Math.max(0, Math.min(100, this.style + v));
    const r = styleRank(this.style);
    if (r !== this.rank) {
      const up = r > this.rank;
      this.rank = r;
      if (up) this.events.push({ e: 'rank', rank: r });
    }
  }
  addFocus(v: number): void {
    if (this.focusOn()) return;
    const was = this.focus;
    this.focus = clampFocus(this.focus + v);
    if (was < FOCUS.max && this.focus >= FOCUS.max) this.events.push({ e: 'focusready' });
  }
  addGore(v: number): void {
    this.gore += v;
    const t = suitTier(this.gore);
    if (t !== this.tier) {
      this.tier = t;
      this.events.push({ e: 'tier', tier: t });
    }
  }

  // ---------------------------------------------------------------- bodies
  private body(f: Fighter): void {
    const hero = f.kind === 'hero';
    if (hero) this.as(f.ai.who);
    f.t++;
    f.animT += f.animRate * (hero && this.focusOn() && f.state !== 'attack' ? 1.1 : 1);
    if (f.invuln > 0) f.invuln--;
    if (f.thrown > 0) f.thrown--;
    f.x += f.vx;
    f.y += f.vy;
    const airborne = f.state === 'fall' || f.state === 'air' || f.state === 'airattack' || (f.boss && f.z > 0);
    if (airborne) {
      f.z += f.vz;
      f.vz -= HERO.gravity;
      if (f.z <= 0) this.touchdown(f);
    } else if (f.state !== 'held') f.z = 0;
    this.reactions(f);
    f.y = Math.max(FLOOR0 + 2, Math.min(FLOOR1, f.y));
    if (hero) f.x = Math.max(this.cam + EDGE.hero, Math.min(this.cam + VIEW_W - EDGE.hero, f.x));
    else if (f.state !== 'enter') {
      const lo = this.cam + EDGE.foe;
      const hi = this.cam + VIEW_W - EDGE.foe;
      // a body thrown against the edge of the screen bounces back into play
      if (f.state === 'fall' && (f.x < lo || f.x > hi)) f.vx *= -0.35;
      f.x = Math.max(lo, Math.min(hi, f.x));
    }
  }

  private touchdown(f: Fighter): void {
    f.z = 0;
    if (f.state === 'fall') {
      const hard = f.vz < -2.6;
      this.events.push({ e: 'bodyfall', id: f.id, x: f.x, y: f.y, heavy: hard });
      f.thrown = 0;
      if (hard && !f.bounced) {
        f.bounced = true;
        f.vz = 2.1;
        f.vx *= 0.5;
        return;
      }
      f.vx = 0;
      f.vz = 0;
      f.juggle = 0;
      if (f.hp <= 0) {
        this.set(f, 'dead', 'down');
        return;
      }
      this.set(f, 'down', 'down');
      f.invuln = f.kind === 'hero' ? 40 : 26;
      return;
    }
    if (f.kind === 'hero' && (f.state === 'air' || f.state === 'airattack')) {
      f.vz = 0;
      f.vx *= 0.3;
      f.vy = 0;
      this.set(f, 'land', 'land');
      this.events.push({ e: 'land', id: f.id, x: f.x, y: f.y, heavy: false });
      return;
    }
    f.vz = 0;
  }

  private reactions(f: Fighter): void {
    if (f.state === 'hurt') {
      f.vx *= 0.82;
      f.vy *= 0.8;
      if (f.t >= f.stun) {
        f.vx = 0;
        f.vy = 0;
        if (f.kind === 'hero') f.invuln = Math.max(f.invuln, 16);
        this.set(f, 'idle', 'idle');
      }
    } else if (f.state === 'down') {
      f.vx = 0;
      f.vy = 0;
      if (f.t >= (f.kind === 'hero' ? 22 : f.boss ? 24 : 34)) {
        this.set(f, 'getup', 'getup');
        f.invuln = Math.max(f.invuln, 34);
      }
    } else if (f.state === 'getup') {
      if (f.t >= 32) {
        f.invuln = f.kind === 'hero' ? 50 : f.boss ? 10 : 0;
        this.set(f, 'idle', 'idle');
      }
    } else if (f.state === 'dead') {
      f.vx = 0;
      f.vy = 0;
      if (f.kind !== 'hero' && f.t > (f.boss ? 100000 : 74)) f.remove = true;
    } else if (f.state === 'fall') {
      f.vy *= 0.9;
      // someone thrown takes the others with them, and whoever threw him gets the credit
      if (f.thrown > 0 && f.kind !== 'hero' && Math.abs(f.vx) > 1.6) {
        this.as(f.ai.who);
        for (const o of this.foes()) {
          if (o === f || o.state === 'fall' || o.state === 'down' || o.invuln > 0 || o.boss) continue;
          if (Math.abs(o.x - f.x) < 22 && sameLane(o.y, f.y, 18)) this.strike(f, o, THROWN, 'throw', { byHero: true, dir: side(f.vx) });
        }
        for (const p of this.props) if (p.state < 2 && Math.abs(p.x - f.x) < p.hw + 12 && sameLane(p.y, f.y, 16)) this.hitProp(p, 30, side(f.vx));
      }
    }
  }

  /** Two people in the same spot shuffle apart. */
  private part(a: Fighter, b: Fighter): void {
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    const rx = (a.hw + b.hw) * 0.8;
    const ry = 9;
    const q = (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry);
    if (q >= 1) return;
    const hero = a.kind === 'hero' ? a : b.kind === 'hero' ? b : null;
    if (hero && (hero.state === 'dash' || hero.state === 'gunfu' || a.kind === b.kind)) return;
    const push = (1 - Math.sqrt(q)) * 1.4;
    const sx = dx === 0 ? (a.id < b.id ? 1 : -1) : Math.sign(dx);
    const sy = dy === 0 ? (a.id < b.id ? 1 : -1) : Math.sign(dy);
    const wa = a.kind === 'hero' ? 0.25 : a.boss ? 0.1 : 0.75;
    const wb = b.kind === 'hero' ? 0.25 : b.boss ? 0.1 : 0.75;
    a.x -= sx * push * wa;
    b.x += sx * push * wb;
    a.y -= sy * push * 0.8 * wa;
    b.y += sy * push * 0.8 * wb;
  }

  /** Fighters do not stand inside each other or inside street furniture. */
  private separate(): void {
    const list = this.fighters.filter((f) => f.z === 0 && f.state !== 'dead' && f.state !== 'down' && f.state !== 'held' && f.state !== 'clinch' && f.state !== 'throw' && f.state !== 'fall');
    for (let i = 0; i < list.length; i++) for (let j = i + 1; j < list.length; j++) this.part(list[i]!, list[j]!);
    for (const f of list) {
      if (f.state === 'dash' || f.boss) continue;
      for (const p of this.props) {
        if (p.state === 2) continue;
        const dx = f.x - p.x;
        const dy = f.y - p.y;
        const rx = p.hw + 5;
        const ry = 8;
        const q = (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry);
        if (q >= 1) continue;
        f.y += (dy >= 0 ? 1 : -1) * (1 - q) * 1.9;
        f.x += (dx >= 0 ? 1 : -1) * (1 - q) * 0.5;
      }
      f.y = Math.max(FLOOR0 + 2, Math.min(FLOOR1, f.y));
    }
  }

  // ---------------------------------------------------------------- blows
  private swings(): void {
    for (const a of this.fighters) {
      if (!a.move || a.state === 'hurt' || a.state === 'fall') continue;
      a.move.hits.forEach((h, i) => {
        if (a.t < h.from || a.t > h.to) return;
        const heroSide = a.kind === 'hero';
        if (heroSide) this.as(a.ai.who);
        for (const t of this.fighters) {
          if (t === a || heroSide === (t.kind === 'hero')) continue;
          const key = `${i}:${t.id}`;
          if (a.struck.has(key)) continue;
          if (!connects(a, h, t)) continue;
          if (this.strike(a, t, h, a.moveId, { byHero: heroSide })) {
            a.struck.add(key);
            a.connected = true;
          }
        }
        for (const p of this.props) {
          const key = `${i}:p${p.id}`;
          if (p.state === 2 || a.struck.has(key)) continue;
          if (!heroSide && h.weight === 'light') continue;
          if (!connects(a, { ...h, z0: 0, lane: h.lane + 3 }, { x: p.x, y: p.y, z: 0, hw: p.hw, h: 46 })) continue;
          a.struck.add(key);
          if (heroSide) a.connected = true;
          this.hitProp(p, h.dmg, a.face, heroSide);
        }
      });
    }
  }

  /** One blow landing on one target. Returns false when it could not land. */
  strike(att: Fighter | null, t: Fighter, h: HitDef, move: string, o: { byHero: boolean; dir?: 1 | -1; scale?: number; force?: boolean }): boolean {
    const hero = t.kind === 'hero';
    this.as(hero ? t.ai.who : att ? att.ai.who : this.seat);
    if (hero && t.state === 'dash' && t.invuln > 0 && !this.perfect) {
      onHeroStruck(this, 'dodged');
      return false;
    }
    if (t.invuln > 0 && !o.force) return false;
    if (t.state === 'dead' || t.state === 'down' || t.state === 'getup' || t.state === 'enter' || t.state === 'win') return false;
    if (hero && t.state === 'held' && !o.force) return false;
    if (hero && (t.state === 'throw' || t.state === 'gunfu' || t.state === 'focus')) return false;
    const dir: 1 | -1 = o.dir ?? (att ? att.face : ((-t.face) as 1 | -1));

    // a poised duellist turns the blow aside
    if (t.ai.pattern === 'counter' && t.state === 'act' && o.byHero) {
      this.events.push({ e: 'block', x: t.x + (att && att.x < t.x ? -14 : 14), y: t.y, z: 62, dir, id: t.id });
      t.ai.pattern = 'riposte';
      t.ai.tick = 0;
      if (att && att.kind === 'hero') {
        t.face = att.x < t.x ? -1 : 1;
        this.hitstop = Math.max(this.hitstop, 6);
      }
      return true;
    }

    // an iron forearm: light blows ring off the front of it, and a heavy one knocks it aside
    if (t.ai.pattern === 'guard' && t.state === 'act' && o.byHero && att && (att.x - t.x) * t.face > 0) {
      if (h.weight === 'light') {
        this.events.push({ e: 'block', x: t.x + t.face * 18, y: t.y, z: 66, dir, id: t.id });
        this.hitstop = Math.max(this.hitstop, 3);
        t.ai.step++;
        return true;
      }
      this.events.push({ e: 'guard', id: t.id, x: t.x, y: t.y });
      this.stagger(t, 62);
    }

    const crit = o.byHero && this.rng.chance(critChance(this.focusOn(), this.primed > 0 && !!att));
    if (crit) this.primed = 0;
    const heavy = h.weight !== 'light';
    let scale = o.scale ?? 1;
    if (t.state === 'fall') scale *= juggleScale(t.juggle);
    if (!o.byHero && hero) scale *= this.diff.hurt;
    if (t.boss && t.state === 'dazed') scale *= 1.3;
    const dmg = damage(h.dmg, { focus: o.byHero && this.focusOn(), crit, scale });
    t.hp -= dmg;
    t.flash = 5;
    const ko = t.hp <= 0;
    const armoured = !ko && !hero && this.armoured(t, h.weight, crit);
    const hz = Math.max(18, Math.min(t.h - 12, (h.z0 + h.z1) / 2 + (att ? att.z - t.z : 0)));
    this.events.push({ e: 'hit', x: t.x - dir * t.hw * 0.5, y: t.y, z: t.z + hz, dir, weight: h.weight, crit, ko, dmg, sfx: h.sfx, onHero: hero, id: t.id, boss: t.boss, move });
    this.hitstop = Math.max(this.hitstop, hitStop(h.weight, crit, ko));
    this.events.push({ e: 'shake', amount: trauma(h.weight, crit, ko) * (hero ? 1.25 : 1) });

    if (o.byHero) this.credit(move, dmg, heavy, crit, ko, t);
    if (hero) {
      this.damageTaken += dmg;
      this.addGore(goreTaken(dmg));
      this.addStyle(-22);
      this.addFocus(2.5);
      onHeroStruck(this, 'hit');
    }
    this.loosen(t);
    if (ko) return this.knockOut(t, h, dir);
    if (armoured) return true;
    this.react(t, h, dir, crit);
    return true;
  }

  private armoured(t: Fighter, weight: Weight, crit: boolean): boolean {
    if (t.boss) {
      if (t.state === 'dazed' || t.state === 'fall') return false;
      t.ai.posture += weight === 'light' ? 3.2 : crit ? 17 : 11;
      if (t.ai.posture >= 100 && t.state !== 'act') {
        this.stagger(t);
        return true;
      }
      if (t.kind === 'anvil') return true;
      // quick bosses flinch a few times, then slip away
      t.ai.n += weight === 'light' ? 1 : 2;
      return !!t.move || t.state === 'act' || t.ai.n > 5;
    }
    const a = t.move?.armour;
    return !!a && t.state === 'attack' && weight === 'light' && !crit && t.t >= a[0] && t.t <= a[1];
  }

  /** Leave a boss wide open. `spent` shortens it. */
  stagger(t: Fighter, spent = 0): void {
    t.ai.posture = 0;
    t.ai.pattern = '';
    t.vx = t.vy = 0;
    t.z = 0;
    this.set(t, 'dazed', 'dazed');
    t.t = spent;
    this.events.push({ e: 'crash', x: t.x, y: t.y });
  }

  private react(t: Fighter, h: HitDef, dir: 1 | -1, crit: boolean): void {
    t.move = null;
    t.ai.token = false;
    if (t.kind !== 'hero') t.ai.cool = Math.max(t.ai.cool, 30);
    if (t.state === 'fall') {
      t.juggle++;
      if (t.juggle >= 5) t.invuln = 60;
      t.vz = h.weight === 'light' ? 2.9 : h.weight === 'launch' ? 4.6 : 3.4;
      t.vx = dir * (h.weight === 'knock' ? h.push : 1.0);
      t.bounced = false;
      this.play(t, 'fall', 1, true);
      return;
    }
    const knock = h.weight === 'knock' || h.weight === 'launch' || (crit && h.weight === 'heavy' && !t.boss);
    if (knock) {
      this.fling(t, dir * h.push, h.up ?? 3.2);
      return;
    }
    t.face = -dir as 1 | -1;
    this.set(t, 'hurt', t.hurtFlip || h.z1 < 60 ? 'hurt2' : 'hurt1');
    t.hurtFlip = !t.hurtFlip;
    t.stun = t.kind === 'hero' ? Math.min(h.stun, 24) : h.stun;
    t.vx = dir * h.push * (t.boss ? 0.5 : 1);
    t.vy = 0;
    t.vz = 0;
  }

  /** Knock someone off their feet. */
  fling(t: Fighter, vx: number, vz: number): void {
    if (vx !== 0) t.face = -side(vx) as 1 | -1;
    this.set(t, 'fall', 'fall');
    const [along, up] = HEFT[t.kind] ?? [1, 1];
    t.vx = vx * along;
    t.vz = vz * up;
    t.vy = 0;
    t.z = Math.max(t.z, 1);
    t.bounced = false;
    t.juggle = Math.max(t.juggle, 1);
  }

  private knockOut(t: Fighter, h: HitDef, dir: 1 | -1): boolean {
    t.hp = 0;
    t.ai.token = false;
    this.fling(t, dir * Math.max(3.6, h.push), Math.max(3.4, h.up ?? 0));
    this.events.push({ e: 'ko', id: t.id, x: t.x, y: t.y, kind: t.kind, boss: t.boss });
    if (t.kind !== 'hero') {
      this.kos++;
      const last = this.foes().every((f) => f.hp <= 0) && this.pending.length === 0;
      if (t.boss) this.slow = 46;
      else if (last && this.phase === 'fight') this.slow = 16;
      this.loot(t);
    } else this.slow = 40;
    return true;
  }

  private loot(t: Fighter): void {
    if (t.boss) return;
    const gunZone = !!this.stage.zones[this.zone]?.gun;
    if (t.kind === 'gunman' && this.rng.chance(gunZone ? 0.7 : 0.4)) this.drop(this.armed || !gunZone ? 'ammo' : 'gun', t.x, t.y);
    else if (this.hero.hp < this.hero.max * 0.45 && this.rng.chance(0.3)) this.drop('cob', t.x, t.y);
    else if (this.rng.chance(0.14)) this.drop(this.rng.chance(0.2) ? 'watch' : 'cash', t.x, t.y);
  }

  private credit(move: string, dmg: number, heavy: boolean, crit: boolean, ko: boolean, t: Fighter): void {
    this.combo++;
    this.comboT = COMBO_WINDOW;
    this.bestCombo = Math.max(this.bestCombo, this.combo);
    this.addStyle(styleGain(move, this.recent, heavy) + (ko ? 4 : 0) + (crit ? 2 : 0));
    this.recent.push(move);
    if (this.recent.length > 6) this.recent.shift();
    this.addFocus(focusGain(heavy, this.combo));
    this.addGore(goreDealt(dmg, ko));
    this.score += Math.round(dmg * 10 * scoreMult(this.rank));
    if (ko && t.kind !== 'hero') this.score += Math.round(FOES[t.kind].score * scoreMult(this.rank));
  }

  hitProp(p: Prop, dmg: number, dir: number, byHero = false): void {
    if (p.state === 2) return;
    p.hp -= dmg;
    p.shake = 8;
    const broke = p.hp <= 0;
    p.state = broke ? 2 : p.hp <= p.max * 0.6 ? 1 : p.state;
    if (!broke && p.state === 0 && p.hp < p.max) p.state = 1;
    this.events.push({ e: 'prop', id: p.id, x: p.x, y: p.y, kind: p.kind, broke, dir });
    this.events.push({ e: 'shake', amount: broke ? 0.16 : 0.05 });
    if (byHero) this.hitstop = Math.max(this.hitstop, broke ? 3 : 1);
    if (broke) {
      if (byHero) this.score += PROPS[p.kind].score;
      if (p.drop) this.drop(p.drop, p.x, p.y + 6);
    }
  }

  // ---------------------------------------------------------------- guns
  /** A bullet travels its whole path in one tick. `slope` is lane drift per px of travel. */
  fire(from: Fighter, o: { slope: number; dmg: number; z: number; byHero: boolean; lane: number; range?: number }): void {
    const dir = from.face;
    const range = o.range ?? 700;
    const x0 = from.x + dir * 38;
    let best: Fighter | null = null;
    let bestD = range;
    for (const t of this.fighters) {
      if (t === from || t.state === 'dead' || t.state === 'down' || t.state === 'getup' || t.state === 'enter') continue;
      if (o.byHero && t.kind === 'hero') continue;
      const d = (t.x - from.x) * dir;
      if (d < 4 || d > bestD || !this.onScreen(t.x, 10)) continue;
      if (!sameLane(from.y + o.slope * d * 1, t.y, o.lane + t.hw * 0.25)) continue;
      if (o.z < t.z || o.z > t.z + t.h) continue;
      // the hero rolls through a bullet; it carries on to whoever is behind him
      if (t.kind === 'hero' && t.invuln > 0) {
        this.as(t.ai.who);
        if (t.state === 'dash' && !this.perfect) onHeroStruck(this, 'dodged');
        continue;
      }
      best = t;
      bestD = d;
    }
    let prop: Prop | null = null;
    for (const p of this.props) {
      const d = (p.x - from.x) * dir;
      if (p.state === 2 || d < 4 || d > bestD || !sameLane(from.y + o.slope * d, p.y, 6)) continue;
      prop = p;
      bestD = d;
      best = null;
    }
    this.as(from.ai.who);
    const tx = from.x + dir * (best || prop ? bestD : range);
    this.events.push({ e: 'shot', x: x0, y: from.y, z: o.z, tx, hero: o.byHero, dir });
    if (prop) this.hitProp(prop, 14, dir, o.byHero);
    if (best) {
      const friendly = !o.byHero && best.kind !== 'hero';
      const h: HitDef = { from: 0, to: 0, dmg: o.dmg * (friendly ? 0.6 : 1) * (best.boss ? 0.55 : 1), weight: 'heavy', x0: 0, x1: 0, z0: o.z - 8, z1: o.z + 8, lane: 0, push: 3.2, stun: 30, sfx: 'whip' };
      this.strike(from, best, h, o.byHero ? 'shoot' : 'bullet', { byHero: o.byHero, dir });
    }
  }

  private stepShots(): void {
    for (const s of this.shots) {
      s.x += s.vx;
      s.t++;
      this.as(s.who);
      for (const t of this.foes()) {
        if (t.state === 'down' || t.state === 'enter' || !sameLane(t.y, s.y, 14) || Math.abs(t.x - s.x) > t.hw + 6) continue;
        if (this.strike(this.hero, t, TOSSED, 'toss', { byHero: true, dir: side(s.vx) })) s.t = 999;
        break;
      }
      if (!this.onScreen(s.x, 30)) s.t = 999;
    }
    this.shots = this.shots.filter((s) => s.t < 90);
  }

  // ---------------------------------------------------------------- pickups
  private stepPickups(): void {
    for (const p of this.pickups) {
      p.t++;
      if (p.z > 0 || p.vz > 0) {
        p.z += p.vz;
        p.vz -= 0.25;
        p.x += p.vx;
        if (p.z <= 0) {
          p.z = 0;
          p.vz = p.vz < -1.4 ? -p.vz * 0.35 : 0;
          p.vx *= 0.4;
        }
      }
      if (p.t < 12) continue;
      for (let i = 0; i < this.seats.length && p.t >= 0; i++) {
        this.as(i);
        this.collect(p);
      }
    }
    this.pickups = this.pickups.filter((p) => p.t >= 0);
  }
  /** The hero whose turn it is takes it, if he is standing on it. */
  private collect(p: Pickup): void {
    const h = this.hero;
    if (h.state === 'dead' || h.state === 'fall' || h.z > 26) return;
    if (Math.abs(p.x - h.x) > 20 || !sameLane(p.y, h.y, 13)) return;
    const d = PICKUPS[p.kind];
    if (p.kind === 'ammo' && !this.armed && this.ammo === 0) {
      // a spare magazine is no use without the pistol: count it as takings
      this.score += 300;
    }
    h.hp = Math.min(h.max, h.hp + (d.heal ?? 0));
    this.score += d.score ?? 0;
    if (p.kind === 'gun') {
      this.armed = true;
      this.ammo = Math.min(24, this.ammo + HERO.clip);
    }
    if (p.kind === 'ammo' && this.armed) this.ammo = Math.min(24, this.ammo + 8);
    this.events.push({ e: 'pickup', id: p.id, x: p.x, y: p.y, kind: p.kind, value: d.heal ?? d.score ?? 0 });
    p.t = -1;
  }

  // ---------------------------------------------------------------- clinch and continue
  release(): void {
    const t = this.held;
    this.held = null;
    if (t && t.state === 'held') this.set(t, 'idle', 'idle');
  }
  /** Somebody has just been hit: whoever had hold of him has lost him. */
  private loosen(t: Fighter): void {
    if (t === this.held) this.release();
    for (let i = 0; i < this.seats.length; i++) if (i !== this.seat && this.seats[i]!.held === t) this.seats[i]!.held = null;
  }
  /** The conversation is over. */
  endTalk(): void {
    this.talking = false;
    this.calm();
  }
  /** Forget any buttons pressed early. */
  calm(): void {
    this.input.clear();
    for (const s of this.seats) s.input.clear();
  }
  /** Back on his feet, with some breathing room. */
  revive(): void {
    this.hazards = [];
    for (let i = 0; i < this.seats.length; i++)
      if (!this.empty[i]) {
        this.as(i);
        this.rise(1);
      }
    const h = this.hero;
    this.phase = this.boss && this.boss.hp > 0 ? 'boss' : this.pending.length > 0 || this.foes().length > 0 || (this.zone >= 0 && this.wave >= 0 && this.waveT > 0) ? 'fight' : 'advance';
    for (const f of this.foes()) {
      f.ai.token = false;
      f.ai.cool = 90;
      if (f.boss) {
        f.ai.pattern = '';
        f.vx = 0;
        if (f.state !== 'dazed') this.set(f, 'idle', 'idle');
      } else if (f.state !== 'enter') this.fling(f, (f.x < h.x ? -1 : 1) * 4, 3);
    }
    this.events.push({ e: 'revive' });
  }
  /** Player `i` has gone home. His hero lets go of anybody he was holding, and does not get up again. */
  leave(i: number): void {
    const h = this.heroes[i];
    if (!h || this.empty[i]) return;
    this.empty[i] = true;
    this.as(i);
    if (this.held) this.release();
    h.hp = 0;
    h.x = h.px = Math.max(this.cam, Math.min(this.cam + VIEW_W, h.x));
    h.z = h.pz = 0;
    this.set(h, 'dead', 'down');
  }
  /** One player gets back on his feet, with this much of his health. */
  rise(share: number): void {
    const h = this.hero;
    this.continues++;
    this.score = Math.floor(this.score * 0.7);
    h.hp = Math.round(h.max * share);
    this.set(h, 'getup', 'getup');
    h.invuln = 150;
    this.focus = 60;
    this.combo = 0;
    this.comboT = 0;
  }

  foeMove(id: string): MoveDef {
    const m = FOE_MOVES[id];
    if (!m) throw new Error(`unknown move ${id}`);
    return m;
  }
}

export const THROWN: HitDef = { from: 0, to: 0, dmg: 14, weight: 'knock', x0: 0, x1: 0, z0: 10, z1: 60, lane: 16, push: 3.2, stun: 20, up: 2.8, sfx: 'slam' };
export const TOSSED: HitDef = { from: 0, to: 0, dmg: 16, weight: 'heavy', x0: 0, x1: 0, z0: 50, z1: 80, lane: 12, push: 3, stun: 40, sfx: 'whip' };
