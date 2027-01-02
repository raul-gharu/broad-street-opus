/** Runs the simulation at a fixed 60 steps a second and turns everything it reports into pictures and sound. */
import Phaser from 'phaser';
import { cue } from '../audio/cues';
import { audio } from '../audio/engine';
import type { DifficultyId } from '../data/foes';
import { PICKUPS, PROPS, STAGES, type StageDef } from '../data/stages';
import { STORY } from '../data/story';
import { TICK } from '../sim/rules';
import type { BossKind, Ev } from '../sim/types';
import { World } from '../sim/world';
import { input } from '../ui/input';
import { say } from '../ui/labels';
import { save } from '../ui/save';
import type { Talk } from '../ui/talk';
import { Actors, lensFor, type Lens } from './actors';
import { Backdrop, dropScenery, makeLights, queueScenery } from './backdrop';
import { Fx, type WordOptions } from './fx';
import { LOOKS, addGrade, type GradeController } from './grade';
import { Hud } from './hud';
import { Perils } from './perils';
import { PX, W, Z, clamp, lerp, useGrid } from './screen';
import { NUMBER } from './settle';
import { queueSheet, readySheet } from './sheet';
import { Shake } from './shake';

export interface StageArgs { index: number; difficulty: DifficultyId; zone?: number; seed?: number; onDown: () => void; onClear: (w: World) => void; onReady: () => void; onMeters: (w: World) => void; onCine: (on: boolean) => void; talk: Talk }

/** Everybody who works this street. The erratic ones only turn up north of the river, and after one in the morning. */
const foesOn = (d: StageDef): string[] => ['brawler', 'striker', 'thug', 'gunman', ...(d.number >= 4 ? ['fiend'] : [])];
/** The colour each boss leaves behind when they move too fast to see. */
const TRAIL: Record<BossKind, number> = { anvil: 0xff8a50, magpie: 0x50a0ff, sable: 0xb060ff, gauntlet: 0x9fd8d0, tempest: 0x40e090, alderman: 0xffd060 };

/** A point in the story: the start of the street, the end of a stretch of it, or one wave of people on it. */
type Place = 'start' | number | readonly [number, number];
const placeKey = (at: Place): string => (typeof at === 'object' ? `${at[0]},${at[1]}` : `${at}`);

export class Stage extends Phaser.Scene {
  world!: World;
  protected def!: StageDef;
  protected args!: StageArgs;
  private back!: Backdrop;
  protected fx!: Fx;
  protected actors!: Actors;
  private perils!: Perils;
  /** how the last stretch of street was told to him */
  private told = new Set<string>();
  /** how far the picture is between the last step of the fight and the next, 0 to 1 */
  private between = 1;
  private grade: GradeController | null = null;
  private shake = new Shake();
  protected hud!: Hud;
  private acc = 0;
  private last = 0;
  private flash = 0;
  private lesson = 0;
  /** ticks the current hint has been up */
  private lessonT = 0;
  private done = false;
  /** set while a menu is open */
  frozen = false;
  /** real frames drawn and simulated ticks, for the playtest */
  stats = { frames: 0, ticks: 0, worst: 0 };

  constructor() {
    super('Stage');
  }
  init(args: StageArgs): void {
    this.args = args;
    this.def = STAGES[args.index]!;
  }
  preload(): void {
    const n = String(this.def.number);
    for (const f of foesOn(this.def)) queueSheet(this.load, f, [n]);
    queueSheet(this.load, this.def.boss, ['1']);
    this.load.image(`p_${this.def.boss}`, `assets/ui/p_${this.def.boss}.png`);
    this.load.image(`big_${this.def.boss}`, `assets/ui/big_${this.def.boss}.png`);
    queueScenery(this.load, this.def.id);
  }

  create(): void {
    const n = String(this.def.number);
    for (const f of foesOn(this.def)) readySheet(this, f, [n]);
    readySheet(this, this.def.boss, ['1']);
    makeLights(this);
    const cam = this.cameras.main;
    useGrid(cam);
    cam.setBackgroundColor('#0b0a14');
    this.world = this.fight();
    this.back = new Backdrop(this, this.def.id, this.def.length);
    this.fx = new Fx(this);
    this.actors = new Actors(this, this.world, this.fx, this.back.wet, this.lens());
    this.perils = new Perils(this, this.world, this.def.trams ? `${this.def.id}:tram` : null);
    this.told.clear();
    this.grade = addGrade(this, LOOKS[this.def.id]);
    this.acc = 0;
    this.last = 0;
    this.flash = 0;
    this.done = false;
    this.frozen = false;
    this.shake.trauma = 0;
    this.lesson = this.def.number === 1 && !save.data.learned && !this.args.zone ? 1 : 0;
    this.back.onTrain = () => audio.play('train', { gain: 0.35, vary: 0 });
    this.back.onThunder = (near) => audio.play('thunder', { gain: 0.25 + 0.4 * near, rate: 0.8 + 0.3 * near, delay: 0.25 + (1 - near) * 1.3 });
    this.scene.launch('Hud', { world: this.world });
    this.hud = this.scene.get('Hud') as Hud;
    this.applySettings();
    this.draw(1, 0, 0);
    cam.fadeIn(450, 7, 6, 12);
    audio.music(this.def.id, false);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => this.tidy());
    this.time.delayedCall(250, () => this.hud.card(`Stage ${this.def.number}`, this.def.name, this.def.time, 2500));
    // once the name of the street has had its say
    if (!this.args.zone) this.tell('start', 2500);
    this.args.onReady();
  }
  /** The fight to show. The Roblox version can be given one that is being played somewhere else. */
  protected fight(): World {
    return new World({ stage: this.def, difficulty: this.args.difficulty, seed: this.args.seed ?? Date.now() % 65536, zone: this.args.zone, talks: save.settings.talk });
  }
  protected lens(): Lens {
    return lensFor(this.world);
  }
  private tidy(): void {
    this.scene.stop('Hud');
    this.actors.destroy();
    this.perils.destroy();
    this.args.talk.clear();
    // the next stage brings its own scenery; let go of this one's
    dropSoon(this, this.def.id);
  }
  applySettings(): void {
    const s = save.settings;
    this.shake.scale = s.reduceShake ? 0.18 : 1;
    this.hud.calm = s.reduceFlash;
    this.back.calm = s.reduceFlash;
    this.args.talk.calm = s.reduceShake;
  }

  /** Whatever the story has to say at this point, once each time through. Nothing waits for it. */
  private tell(at: Place, hold: number): void {
    if (!save.settings.talk) return;
    const key = placeKey(at);
    if (this.told.has(key)) return;
    this.told.add(key);
    const { talk } = this.args;
    talk.tier = this.world.tier;
    for (const n of STORY[this.def.id].notes) if (placeKey(n.at) === key) talk.note(n, hold);
  }

  // ---------------------------------------------------------------- the loop
  override update(now: number): void {
    if (!this.last) this.last = now;
    let dt = Math.min(100, now - this.last);
    this.last = now;
    // a 60 Hz screen never reports exactly 16.667 ms; rounding stops the odd doubled or missed step
    if (Math.abs(dt - TICK) < 1.6) dt = TICK;
    this.stats.frames++;
    this.stats.worst = Math.max(this.stats.worst, dt);
    this.args.talk.wait = this.hud.carded;
    if (this.frozen) {
      this.draw(this.between, 0, now);
      return;
    }
    this.between = this.play(dt);
    this.teach();
    this.args.onMeters(this.world);
    this.draw(this.between, dt, now);
  }

  /** Take the fight on by `dt` milliseconds. Returns how far the picture then is between one step and the next. */
  protected play(dt: number): number {
    this.acc += dt * this.world.timeScale();
    while (this.acc >= TICK) {
      this.acc -= TICK;
      const pad = input.read();
      if (this.world.talking) this.args.talk.pad(pad);
      this.world.step(pad);
      this.stats.ticks++;
      const list = this.world.events;
      this.world.events = [];
      for (const e of list) this.happen(e);
      if (this.frozen) break;
    }
    return this.acc / TICK;
  }
  /** Something happened: let it be heard and seen. */
  protected happen(e: Ev): void {
    cue(e, this.world);
    this.show(e);
  }
  /** Whether a blow was his to feel, or his to count. */
  protected his(_hit: Extract<Ev, { e: 'hit' }>): boolean {
    return true;
  }
  /** The talking is over, and the fight can start. */
  protected talked(): void {
    this.world.endTalk();
  }

  protected draw(a: number, dt: number, now: number): void {
    const { world: w, shake } = this;
    const calm = save.settings.reduceFlash;
    const k = (dt / TICK) * (w.slow > 0 ? 0.4 : 1);
    shake.update(dt);
    const x = lerp(w.camPrev, w.cam, a);
    this.cameras.main.setScroll(Math.round(x * PX) / PX + shake.x, shake.y);
    const b = w.boss;
    // the wind gets up with him, and harder once he stops holding back
    this.back.gale = this.def.boss === 'tempest' && b && b.hp > 0 && w.phase !== 'bossintro' ? (b.ai.pattern === 'whirl' ? 1 : b.ai.phase ? 0.7 : 0.35) : 0;
    this.back.mains = w.lit;
    this.back.update(dt, x);
    this.actors.draw(a, k, now, calm);
    this.perils.draw(a, now, calm);
    this.fx.update(k);
    const g = this.grade;
    if (!g) return;
    const s = dt / 1000;
    const h = w.hero;
    const near = (from: number, to: number, rate: number): number => from + (to - from) * Math.min(1, s * rate);
    g.time = calm ? 0 : now / 1000;
    g.focus = near(g.focus, w.focusOn() ? 1 : 0, 6);
    g.low = near(g.low, clamp((0.32 - h.hp / h.max) / 0.32, 0, 1) * (w.phase === 'won' || w.phase === 'clear' ? 0 : 1), 5);
    g.dark = near(g.dark, w.lit ? 0 : 1, 7);
    g.grey = near(g.grey, h.state === 'dead' || w.phase === 'down' ? 0.9 : 0, 3);
    this.flash = Math.max(0, this.flash - s * 5.5);
    g.flash[3] = this.flash;
  }
  /** A word at a place on the street, moved aside if the HUD or another word is already there. */
  private word(text: string, x: number, y: number, o: WordOptions): void {
    const { world: w } = this;
    // big words come with fighting, so the combo counter is about to need its corner even if it is empty now
    this.fx.word(text, x - w.cam, y, [...this.hud.busy(w.combo > 0 || o.font === 'f27'), ...this.args.talk.rooms()], o);
  }
  private burn(r: number, g: number, b: number, a: number): void {
    if (!this.grade) return;
    // with Reduce Flashing the whole-screen flash is dropped; the marks on the fighters still tell the story
    this.flash = save.settings.reduceFlash ? 0 : a;
    this.grade.flash = [r, g, b, this.flash];
  }

  // ---------------------------------------------------------------- events into pictures
  private show(e: Ev): void {
    const { fx, world: w, hud } = this;
    const wet = this.back.wet;
    const dust = wet ? 'spray' : 'dust';
    switch (e.e) {
      case 'hit': {
        const sy = e.y - e.z;
        const depth = Z.street + e.y + 4;
        const heavy = e.weight !== 'light';
        const turn = 90 * Math.floor(Math.random() * 4);
        if (e.crit) {
          fx.play('hitc', e.x, sy, { depth, rate: 2.6, angle: turn });
          fx.flare(e.x, sy, 110, 0xff8a20, 0.75, 14);
          this.word(`${e.dmg}`, e.x, sy - 20, { font: 'f27', tint: 0xffd24a, life: 40, vy: -0.9, pull: NUMBER });
          this.burn(1, 0.42, 0.16, 0.2);
        } else if (e.onHero) fx.play('hurt', e.x, sy, { depth, rate: 2.6, angle: turn, scale: heavy ? 1.25 : 1 });
        else fx.play(heavy ? 'hith' : 'hitl', e.x, sy, { depth, rate: heavy ? 2.4 : 2, angle: turn });
        if (heavy) {
          fx.sparks(e.x, e.y, e.z, e.crit ? 10 : 5, e.dir, e.onHero ? 0xff7060 : 0xffd070);
          fx.flare(e.x, sy, 46, e.onHero ? 0xff4030 : 0xffc060, 0.4, 7);
        }
        if (heavy || e.ko || Math.random() < 0.35) fx.blood(e.x, e.y, e.z, e.dir, e.ko || e.crit);
        if (e.ko) fx.play('ping', e.x, sy, { depth: depth - 0.5, rate: 2.4, scale: e.boss ? 1.8 : 1.1 });
        if (e.ko && e.boss) this.burn(1, 1, 1, 0.75);
        if (!this.his(e)) break;
        if (e.onHero) hud.heroHurt();
        else {
          hud.comboUp();
          const f = w.fighters.find((q) => q.id === e.id);
          if (f) hud.struck(f);
        }
        break;
      }
      case 'block':
        fx.play('block', e.x, e.y - e.z, { depth: Z.street + e.y + 4, rate: 2.6 });
        fx.sparks(e.x, e.y, e.z, 8, -e.dir, 0x9fe8ff);
        // off a forearm it only needs saying once; the spark says it after that
        if (w.boss?.ai.pattern !== 'guard') this.word('Countered', e.x, e.y - 100, { tint: 0x9fe8ff });
        else if (w.boss.ai.step === 1) this.word('Blocked', e.x, e.y - 112, { tint: 0x9fd8d0 });
        break;
      case 'guard':
        fx.play('block', e.x, e.y - 66, { depth: Z.air, rate: 2.4, scale: 1.5 });
        fx.sparks(e.x, e.y, 66, 14, 1, 0xffe0a0);
        fx.sparks(e.x, e.y, 66, 14, -1, 0xffe0a0);
        this.word('Guard broken', e.x, e.y - 112, { font: 'f27', tint: 0xffd24a, life: 54 });
        break;
      case 'tell': {
        const a = this.actors.get(e.id);
        if (a && e.heavy) a.tell = 16;
        fx.play('glint', e.x + (a?.body.flipX ? -6 : 6), e.y - e.z - 8, { depth: Z.air, rate: 2.6, tint: e.heavy ? 0xff7a5a : 0xffffff, scale: e.heavy ? 1.3 : 0.9 });
        break;
      }
      case 'jump':
        fx.play(e.heavy ? dust : 'puff', e.x, e.y, { depth: Z.street + e.y - 1, scale: e.heavy ? 1.3 : 1 });
        break;
      case 'land':
        fx.play(wet ? 'spray' : 'puff', e.x - 8, e.y, { depth: Z.street + e.y - 1, flip: true });
        fx.play(wet ? 'spray' : 'puff', e.x + 8, e.y, { depth: Z.street + e.y - 1 });
        break;
      case 'dash':
        fx.play(dust, e.x - Math.sign(w.dashX || 1) * 12, e.y, { depth: Z.street + e.y - 1, flip: w.dashX < 0 });
        break;
      case 'bodyfall':
        fx.play(dust, e.x - 14, e.y, { depth: Z.street + e.y + 1, flip: true });
        fx.play(dust, e.x + 14, e.y, { depth: Z.street + e.y + 1 });
        if (e.heavy) this.shake.add(0.1);
        break;
      case 'step':
        fx.play(dust, e.x, e.y, { depth: Z.street + e.y - 1 });
        this.shake.add(0.05);
        break;
      case 'perfect':
        fx.play('ping', e.x, e.y - 50, { depth: Z.air, rate: 3, scale: 1.6, tint: 0xbfeaff });
        this.word('Perfect dodge', e.x, e.y - 104, { font: 'f27', tint: 0xbfeaff, life: 54 });
        this.burn(0.5, 0.8, 1, 0.13);
        break;
      case 'clinch':
        fx.play('puff', e.x, e.y - 60, { depth: Z.street + e.y + 1 });
        break;
      case 'shot': {
        const id = this.shooter(e.x, e.y, e.hero);
        const m = id?.muzzle ?? { x: e.x, y: e.y - e.z };
        fx.play('muzzle', m.x, m.y, { depth: Z.street + e.y + 3, flip: e.dir < 0, rate: 1.6 });
        fx.flare(m.x, m.y, 90, 0xffb040, 0.85, 6);
        fx.tracer(m.x, e.tx, e.y, e.y - m.y, e.hero);
        fx.casing(m.x - e.dir * 16, e.y, e.y - m.y, e.dir);
        fx.play('puff', m.x + e.dir * 6, m.y, { depth: Z.street + e.y + 2, alpha: 0.6 });
        this.shake.add(e.hero ? 0.14 : 0.08);
        break;
      }
      case 'prop': {
        const stuff = PROPS[e.kind].stuff;
        fx.debris(e.x, e.y, stuff, e.dir, e.broke ? 11 : 3);
        if (stuff === 'metal') fx.sparks(e.x, e.y, 26, e.broke ? 9 : 4, e.dir);
        fx.play('hitl', e.x - e.dir * 6, e.y - 28, { depth: Z.street + e.y + 3 });
        if (e.broke) fx.play('smoke', e.x, e.y - 12, { depth: Z.street + e.y + 2, rate: 4 });
        break;
      }
      case 'pickup': {
        const d = PICKUPS[e.kind];
        const label = this.def.menu?.[e.kind] ?? d.label;
        const good = e.kind === 'gun' || e.kind === 'ammo' ? 0x9fd4ff : d.heal ? 0x7df0b0 : 0xffd24a;
        fx.play('glint', e.x, e.y - 20, { depth: Z.air, scale: 1.4, tint: good });
        this.word(d.heal ? `${label} +${d.heal}` : d.score ? `${label} +${d.score}` : label, e.x, e.y - 104, { tint: good, life: 70 });
        if (e.kind === 'gun') hud.say(`${say('shoot')} to fire. Up close it becomes a finisher. When it is empty, throw it.`, 6);
        break;
      }
      case 'focus':
        if (!e.on) break;
        fx.play('surge', e.x, e.y, { depth: Z.mark, rate: 2.6 });
        fx.play('surge', e.x, e.y - 40, { depth: Z.air, rate: 2.2, alpha: 0.8, add: true });
        fx.flare(e.x, e.y - 46, 200, 0xffa030, 0.9, 22);
        fx.sparks(e.x, e.y, 40, 12, 1);
        fx.sparks(e.x, e.y, 40, 12, -1);
        this.burn(1, 0.75, 0.3, 0.3);
        hud.hush();
        break;
      case 'focusready':
        fx.play('ping', w.hero.x, w.hero.y - 48, { depth: Z.air, rate: 2.6, tint: 0xffd060 });
        break;
      case 'tier':
        if (e.tier > 0) fx.play('gorb', w.hero.x, w.hero.y - 58, { depth: Z.street + w.hero.y + 1, rate: 3.4 });
        break;
      case 'rank':
        hud.rankUp();
        break;
      case 'wave':
        hud.goOn = false;
        if (e.wave === 0) {
          const z = this.def.zones[e.zone]!;
          hud.card('', z.name, '', 1500, undefined, this.args.talk.rooms());
        }
        this.tell([e.zone, e.wave], 900);
        break;
      case 'zoneclear':
        this.tell(e.zone, 700);
        break;
      case 'go':
        hud.goOn = true;
        break;
      case 'bossintro':
        hud.goOn = false;
        hud.hush();
        this.args.talk.drop();
        hud.bossCard(e.kind, this.def.bossName, this.def.bossTag, 2700);
        this.args.onCine(true);
        // the music drops to the far end of the street while they talk, and comes back with everything when they stop
        audio.muffle(true);
        break;
      case 'bossstart':
        hud.endCine();
        this.args.onCine(false);
        audio.muffle(false);
        audio.music(this.def.id, true);
        if (w.boss) hud.setBoss(w.boss);
        break;
      case 'talk': {
        const { talk } = this.args;
        talk.tier = w.tier;
        hud.uncard();
        talk.meet(STORY[this.def.id].meet, () => this.talked());
        break;
      }
      case 'bossphase':
        if (save.settings.talk) this.args.talk.bark(e.kind, STORY[this.def.id].barks[e.turn - 1] ?? '');
        fx.play('wave', e.x, e.y, { depth: Z.mark, scale: 1.4, tint: 0xff8070 });
        fx.flare(e.x, e.y - 60, 220, 0xff3020, 0.7, 24);
        this.burn(1, 0.2, 0.15, 0.24);
        break;
      case 'slam':
        fx.play('wave', e.x, e.y, { depth: Z.mark, scale: e.r / 96 + 0.25, rate: 2.6 });
        for (let i = 0; i < 8; i++) {
          const t = (i / 8) * Math.PI * 2;
          fx.play(dust, e.x + Math.cos(t) * e.r * 0.7, e.y + Math.sin(t) * e.r * 0.28, { depth: Z.street + e.y + Math.sin(t) * 20, flip: Math.cos(t) < 0, scale: 1.2 });
        }
        fx.debris(e.x, e.y, 'mixed', 0, 8);
        break;
      case 'charge':
        fx.play(dust, e.x - e.dir * 24, e.y, { depth: Z.street + e.y - 1, scale: 1.4, flip: e.dir < 0 });
        break;
      case 'crash':
        fx.play('hith', e.x, e.y - 60, { depth: Z.street + e.y + 4 });
        fx.play('smoke', e.x, e.y - 30, { depth: Z.street + e.y + 3, scale: 1.5, rate: 4 });
        fx.debris(e.x, e.y, 'mixed', 0, 8);
        if (w.boss?.state === 'dazed' || w.phase === 'boss') this.word('Open', e.x, e.y - 126, { font: 'f27', tint: 0xffffff, life: 60 });
        break;
      case 'mark':
        fx.mark(e.x, e.y, e.r, e.ticks);
        break;
      case 'lane':
        fx.band(e.x0, e.x1, e.y, 26, 0xff2a20, 0.5, e.ticks + 10);
        break;
      case 'counter':
        if (e.on) fx.play('glint', e.x, e.y - 62, { depth: Z.air, scale: 2, rate: 4, tint: 0x9fe8ff });
        break;
      case 'ghost': {
        const a = this.actors.get(e.id);
        if (a) fx.ghost(a.body, TRAIL[this.def.boss], 0.5, 16);
        break;
      }
      case 'crack':
        fx.fissure(e.x, e.y, e.dir);
        fx.play(dust, e.x - e.dir * 10, e.y, { depth: Z.street + e.y - 1, flip: e.dir < 0 });
        fx.flare(e.x, e.y - 4, 34, 0xff9a3c, 0.5, 8);
        break;
      case 'tile':
        fx.play('hitl', e.x, e.y - 6, { depth: Z.street + e.y + 2 });
        fx.play(dust, e.x - 10, e.y, { depth: Z.street + e.y + 1, flip: true });
        fx.play(dust, e.x + 10, e.y, { depth: Z.street + e.y + 1 });
        fx.debris(e.x, e.y, 'mixed', 0, 7);
        break;
      case 'bolt':
        fx.lightning(e.x, e.y);
        fx.flare(e.x, e.y - 10, 200, 0xb8a8ff, 0.9, 14);
        fx.sparks(e.x, e.y, 6, 10, 1, 0xd8d0ff);
        fx.sparks(e.x, e.y, 6, 10, -1, 0xd8d0ff);
        this.burn(0.8, 0.76, 1, 0.24);
        break;
      case 'seize':
        if (e.on) {
          fx.play('hith', e.x, e.y - 70, { depth: Z.street + e.y + 4 });
          hud.say(`Tap ${say('light')} to break his grip`, 4);
        } else hud.hush();
        break;
      case 'pull':
        fx.gust(e.x, e.y, 0xbfffe0);
        break;
      case 'scream':
        fx.play('ping', e.x, e.y - 82, { depth: Z.air, rate: 3, scale: 0.8, tint: 0xffb0c0 });
        break;
      case 'power':
        // everything electric, all at once
        this.shake.add(e.on ? 0.3 : 0.2);
        if (e.on) this.burn(1, 0.9, 1, 0.3);
        break;
      case 'draw':
        fx.play('wave', e.x, e.y, { depth: Z.mark, scale: 1.6, tint: 0xffe0a0 });
        fx.play('glint', e.x + (w.boss?.face ?? 1) * 20, e.y - 110, { depth: Z.air, scale: 2.4, rate: 4 });
        fx.flare(e.x, e.y - 70, 240, 0xffd080, 0.9, 30);
        fx.lightning(e.x + (w.boss?.face ?? 1) * 18, e.y - 104);
        this.back.strike(1);
        break;
      case 'tram':
        if (e.stage === 'pass') this.shake.add(0.35);
        else if (!save.data.trammed) {
          save.data.trammed = true;
          save.store();
          hud.say('Tram. Get off the rails at the back of the street', 4);
        }
        break;
      case 'shake':
        this.shake.add(e.amount);
        break;
      case 'herodown':
        this.args.onDown();
        break;
      case 'clear':
        if (!this.done) {
          this.done = true;
          hud.hideBoss();
          this.args.onClear(w);
        }
        break;
      default:
        break;
    }
    if (e.e === 'ko' && e.boss) {
      audio.music(null);
      this.args.talk.drop();
    }
  }
  /** Whoever fired this shot, so the flash comes out of their gun and not out of thin air. */
  private shooter(x: number, y: number, hero: boolean): { muzzle: { x: number; y: number } | null } | undefined {
    if (hero) return this.actors.get(this.world.hero.id);
    const f = this.world.fighters.filter((q) => (q.kind === 'gunman' || q.kind === 'sable') && Math.abs(q.y - y) < 1).sort((a, b) => Math.abs(a.x - x) - Math.abs(b.x - x))[0];
    return f && this.actors.get(f.id);
  }

  // ---------------------------------------------------------------- first-time lessons, one at a time
  private teach(): void {
    if (!this.lesson) return;
    const { world: w, hud } = this;
    const step = (at: number, when: boolean, text: string): boolean => {
      if (this.lesson !== at || !when) return false;
      hud.say(text, 60);
      this.lesson = at + 0.5;
      this.lessonT = w.tick;
      return true;
    };
    const next = (at: number, when: boolean): void => {
      // done, or ignored for long enough that it is only in the way
      if (this.lesson === at + 0.5 && (when || w.tick - this.lessonT > 60 * 11)) {
        hud.hush();
        this.lesson = at + 1;
      }
    };
    step(1, w.tick > 170, `Move with ${say('move')}`);
    next(1, w.hero.x > 210);
    step(2, w.foes().some((f) => w.onScreen(f.x, -60)), `${say('light')} to strike. Keep going and it chains`);
    next(2, w.combo >= 3);
    step(3, true, `${say('heavy')} kicks. End a chain with one`);
    next(3, w.recent.some((m) => ['spinkick', 'elbow', 'lowkick', 'roundhouse', 'flyknee', 'airkick'].includes(m)));
    step(4, w.phase === 'fight' && w.wave > 0, `${say('dash')} dodges. Do it just as a blow lands`);
    next(4, w.hero.state === 'dash');
    step(5, w.zone === 1 && w.phase === 'fight', 'Walk into someone to grab them');
    next(5, w.hero.state === 'clinch');
    step(6, true, `${say('light')} for knees, ${say('heavy')} to throw`);
    next(6, w.hero.state === 'throw' || w.knees > 0 || w.zone > 1);
    step(7, w.focus >= 100, `Focus is full. ${say('focus')} to let go`);
    next(7, w.focusOn());
    if (this.lesson >= 8 || w.zone >= 3) {
      if (this.lesson < 8) hud.hush();
      this.lesson = 0;
      save.data.learned = true;
      save.store();
    }
  }

  /** What the playtest can see. */
  probe(): Record<string, unknown> {
    const w = this.world;
    const h = w.hero;
    return {
      stage: w.stage.id, phase: w.phase, zone: w.zone, wave: w.wave, cam: Math.round(w.cam), tick: w.tick, focus: Math.floor(w.focus), focusOn: w.focusOn(), combo: w.combo, best: w.bestCombo, rank: w.rank, tier: w.tier, gore: Math.round(w.gore), score: w.score,
      armed: w.armed, ammo: w.ammo, continues: w.continues, hero: { x: Math.round(h.x), y: Math.round(h.y), z: Math.round(h.z), hp: h.hp, state: h.state, anim: h.anim, face: h.face },
      foes: w.foes().map((f) => ({ id: f.id, kind: f.kind, x: Math.round(f.x), y: Math.round(f.y), z: Math.round(f.z), hp: f.hp, state: f.state, anim: f.anim, move: f.moveId, t: f.t, pattern: f.ai.pattern, tick: f.ai.tick })),
      props: w.props.map((p) => p.state).join(''), pickups: w.pickups.map((p) => ({ kind: p.kind, x: Math.round(p.x), y: Math.round(p.y) })), lit: w.lit,
      hazards: w.hazards.map((z) => ({ kind: z.kind, x: Math.round(z.x), y: Math.round(z.y), vx: z.vx, r: z.r, live: z.t >= z.at })), stats: { ...this.stats }, objects: this.children.length, words: this.fx.boxes(), labels: this.hud.boxes(),
    };
  }
}
/** Free the scenery once its scene has really gone. */
function dropSoon(scene: Phaser.Scene, id: StageDef['id']): void {
  const { game } = scene;
  setTimeout(() => {
    const live = game.scene.getScene('Stage') as Stage;
    if (live.scene.isActive() && live.world?.stage.id === id) return;
    dropScenery(live, id);
  }, 60);
}
export const VIEW = W;
