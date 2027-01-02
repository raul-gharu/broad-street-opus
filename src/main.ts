/** Starts Phaser and joins the page (menus, touch, sound) to the scenes. */
import Phaser from 'phaser';
import './ui/style.css';
import { audio } from './audio/engine';
import { STAGES } from './data/stages';
import { EPILOGUE, PROLOGUE, STORY, type Line } from './data/story';
import { grade } from './sim/rules';
import type { World } from './sim/world';
import { canFull, installed, isFull, onFull, toggleFull } from './ui/full';
import { guard } from './ui/guard';
import { input } from './ui/input';
import { setDevice } from './ui/labels';
import { onLayout, relayout, setPlaying, touchOn } from './ui/layout';
import { Menus } from './ui/menus';
import { save } from './ui/save';
import { Tale } from './ui/tale';
import { Talk } from './ui/talk';
import { Touch } from './ui/touch';
import type { BossKind } from './sim/types';
import { Boot } from './view/boot';
import { Governor, stepDown } from './view/governor';
import { Hud } from './view/hud';
import { DETAIL, FIXED, H, PX, W, setDetail } from './view/screen';
import { Stage, type StageArgs } from './view/stage';
import { Title } from './view/title';

type Mode = 'boot' | 'title' | 'tale' | 'playing' | 'paused' | 'down' | 'after' | 'results' | 'ending';

const $ = (id: string): HTMLElement => document.getElementById(id)!;
const pix = (d: string): string => `<svg viewBox="0 0 16 16" aria-hidden="true"><path d="${d}"/></svg>`;
const SPEAKER = 'M1 6h3V5h1V4h1V3h1V2h1v12H7v-1H6v-1H5v-1H4v-1H1z';
const ICONS: Record<string, string> = {
  pause: pix('M3 2h4v12H3zM9 2h4v12H9z'),
  sound: pix(`${SPEAKER}M10 6h1v4h-1zM12 4h1v1h1v6h-1v1h-1v-2h1V6h-1z`),
  muted: pix(`${SPEAKER}M10 5h1v1h1v1h1V6h1V5h1v1h-1v1h-1v2h1v1h1v1h-1v-1h-1V9h-1v1h-1v1h-1v-1h1V9h1V7h-1V6h-1z`),
  grow: pix('M1 1h5v2H3v3H1zM10 1h5v5h-2V3h-3zM1 10h2v3h3v2H1zM13 10h2v5h-5v-2h3z'),
  shrink: pix('M4 1h2v5H1V4h3zM10 1h2v3h3v2h-5zM1 10h5v5H4v-3H1zM10 10h5v2h-3v3h-2z'),
};
const failed: string[] = [];

const game = new Phaser.Game({
  type: Phaser.WEBGL,
  width: W * PX,
  height: H * PX,
  parent: 'stage',
  backgroundColor: '#0b0a14',
  pixelArt: true,
  roundPixels: true,
  scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
  audio: { noAudio: true },
  input: { keyboard: false, mouse: false, touch: false, gamepad: false },
  render: { powerPreference: 'high-performance' },
  banner: false,
});
for (const [k, s] of [['Boot', Boot], ['Title', Title], ['Stage', Stage], ['Hud', Hud]] as const) game.scene.add(k, s);

class Game {
  mode: Mode = 'boot';
  private index = 0;
  private total = 0;
  private bar!: HTMLElement;
  /** when full screen was last switched: browsers report that as losing focus */
  private fullAt = -1e9;
  readonly governor = new Governor();
  private touch = new Touch($('ui'), () => this.pause());
  private menus = new Menus($('ui'), (k) => this.setting(k));
  private talk = new Talk($('ui'));
  private tale = new Tale($('ui'));

  constructor() {
    input.onPause = () => this.pause();
    // refresh() sizes the canvas from the last measurement it took, so measure the new space first
    onLayout(() => {
      game.scale.getParentBounds();
      game.scale.refresh();
    });
    const wake = (): void => audio.unlock();
    for (const e of ['pointerdown', 'keydown', 'touchend'] as const) window.addEventListener(e, wake, { passive: true });
    document.addEventListener('visibilitychange', () => {
      if (document.hidden && this.mode === 'playing') this.pause();
      audio.suspend(document.hidden);
    });
    window.addEventListener('blur', () => this.mode === 'playing' && performance.now() - this.fullAt > 1200 && this.pause());
    guard(relayout);
    onFull(() => {
      this.fullAt = performance.now();
      this.corner();
      // the new size arrives a moment after the event on some phones
      for (const t of [0, 250, 700]) setTimeout(relayout, t);
    });
    window.addEventListener('keydown', (e) => {
      if (e.repeat || e.ctrlKey || e.metaKey || e.altKey || this.mode === 'boot') return;
      if (e.code === 'KeyF') this.full();
      if (e.code === 'KeyM') this.mute();
    });
    this.hudbar();
    this.setting('music');
    if (touchOn()) setDevice('touch');
    let last = performance.now();
    const poll = (): void => {
      const now = performance.now();
      const ms = Math.min(100, now - last);
      last = now;
      this.menus.poll();
      if (this.mode === 'after') this.talk.pad(input.read());
      if (this.mode === 'playing' || this.mode === 'after') this.talk.update(ms);
      requestAnimationFrame(poll);
    };
    requestAnimationFrame(poll);
  }

  private get stage(): Stage {
    return game.scene.getScene('Stage') as Stage;
  }

  private hudbar(): void {
    const el = document.createElement('div');
    el.className = 'hudbar';
    el.innerHTML = ['pause', 'sound', 'full'].map((n) => `<button type="button" class="hb-${n}"></button>`).join('');
    $('ui').append(el);
    this.bar = el;
    const on = (n: string, f: () => void): void =>
      el.querySelector(`.hb-${n}`)!.addEventListener('click', (e) => {
        // give the keyboard back to the game
        (e.currentTarget as HTMLElement).blur();
        f();
      });
    on('pause', () => this.pause());
    on('sound', () => this.mute());
    on('full', () => this.full());
    this.corner();
  }
  /** Draw the corner buttons as things stand now. */
  private corner(): void {
    const put = (n: string, label: string, key: string, icon: string): void => {
      const b = this.bar.querySelector<HTMLElement>(`.hb-${n}`)!;
      b.innerHTML = ICONS[icon]!;
      b.setAttribute('aria-label', label);
      b.title = `${label} (${key})`;
    };
    put('pause', 'Pause', 'P', 'pause');
    put('sound', save.settings.mute ? 'Turn sound on' : 'Turn sound off', 'M', save.settings.mute ? 'muted' : 'sound');
    put('full', isFull() ? 'Leave full screen' : 'Full screen', 'F', isFull() ? 'shrink' : 'grow');
    // opened from the home screen, it already has the whole screen
    this.bar.querySelector<HTMLElement>('.hb-full')!.hidden = installed() && !canFull();
    this.menus.sync({ mute: save.settings.mute, full: isFull() });
  }
  private mute(): void {
    audio.unlock();
    save.set('mute', !save.settings.mute);
    this.setting('mute');
  }
  private full(): void {
    this.fullAt = performance.now();
    void toggleFull().then((done) => {
      if (done) return;
      // this browser will not do it: say what will
      if (this.mode === 'playing') this.pause();
      this.menus.fullHelp();
    });
  }

  private setting(k: string): void {
    const s = save.settings;
    if (k === 'music' || k === 'sfx' || k === 'mute') audio.set({ music: s.music, sfx: s.sfx, mute: s.mute });
    if (k === 'mute') this.corner();
    if (k === 'full') this.full();
    if (k === 'touch') {
      setDevice(touchOn() ? 'touch' : 'keys');
      this.touch.reset();
      relayout();
    }
    if ((k === 'reduceShake' || k === 'reduceFlash') && (this.mode === 'playing' || this.mode === 'paused')) this.stage.applySettings();
  }

  title(): void {
    this.mode = 'title';
    input.active = false;
    setPlaying(false);
    game.scene.stop('Stage');
    game.scene.start('Title');
    audio.muffle(false);
    audio.music('title');
    audio.warm('park');
    this.menus.title({ start: () => this.open(), stage: (i) => this.begin(i, true) });
  }

  /** From the title: three lines on a dark screen, then the first stage. */
  private open(): void {
    if (!save.settings.talk) {
      this.begin(0, true);
      return;
    }
    this.mode = 'tale';
    this.menus.close();
    this.tale.play(PROLOGUE, null, () => this.begin(0, true));
  }

  begin(i: number, fresh = false, zone = 0): void {
    if (fresh) this.total = 0;
    this.index = i;
    this.menus.close();
    game.scene.stop('Title');
    audio.muffle(false);
    audio.warm(STAGES[i]!.id);
    const args: StageArgs = {
      index: i,
      difficulty: save.settings.difficulty,
      zone,
      onReady: () => {
        this.mode = 'playing';
        input.clear();
        input.active = true;
        this.touch.reset();
      },
      onDown: () => this.down(),
      onClear: (w) => this.clear(w),
      onMeters: (w) => this.touch.state({ armed: w.armed, ammo: w.ammo, focus: w.focus >= 100 && !w.focusOn() }),
      onCine: (on) => this.cine(on),
      talk: this.talk,
    };
    this.cine(false);
    setPlaying(true);
    game.scene.stop('Stage');
    game.scene.start('Stage', args);
  }

  /** The boss's entrance has the screen to itself: the small HUD buttons step aside. */
  private cine(on: boolean): void {
    document.documentElement.dataset.cine = String(on);
  }

  private halt(m: Mode): void {
    this.mode = m;
    input.active = false;
    input.clear();
    this.touch.reset();
    this.stage.frozen = true;
  }
  private go(): void {
    this.menus.close();
    input.clear();
    input.active = true;
    this.mode = 'playing';
    this.stage.frozen = false;
    audio.muffle(this.stage.world.phase === 'bossintro');
  }
  pause(): void {
    if (this.mode !== 'playing') return;
    this.halt('paused');
    audio.muffle(true);
    audio.play('pause', { gain: 0.6, vary: 0 });
    this.menus.pause({ resume: () => this.go(), restart: () => this.begin(this.index), quit: () => this.title() });
  }
  private down(): void {
    this.halt('down');
    audio.muffle(true);
    this.menus.down({
      again: () => {
        this.stage.world.revive();
        this.go();
      },
      restart: () => this.begin(this.index),
      quit: () => this.title(),
    });
  }
  private clear(w: World): void {
    const s = STAGES[this.index]!;
    const { after } = STORY[s.id];
    if (!after || !save.settings.talk) {
      this.tally(w);
      return;
    }
    // one more thing to say before anybody counts the score
    this.halt('after');
    input.active = true;
    this.cine(true);
    this.talk.tier = w.tier;
    this.talk.meet(after, () => {
      this.cine(false);
      this.tally(w);
    });
  }
  private tally(w: World): void {
    this.halt('results');
    const s = STAGES[this.index]!;
    const seconds = w.tick / 60;
    const g = grade({ score: w.score, bestCombo: w.bestCombo, damageTaken: w.damageTaken, continues: w.continues, ticks: w.tick, par: s.par * 60 });
    this.total += w.score;
    const best = save.record(s.id, { score: w.score, grade: g, seconds });
    const next = this.index + 1;
    if (STAGES[next]) audio.warm(STAGES[next]!.id);
    this.menus.results(
      { stage: this.index, grade: g, score: w.score, seconds, combo: w.bestCombo, damage: w.damageTaken, continues: w.continues, best },
      { next: () => (STAGES[next] ? this.begin(next) : this.ending()), replay: () => this.begin(this.index), quit: () => this.title() },
    );
  }
  private ending(): void {
    this.mode = 'ending';
    audio.muffle(false);
    audio.music('title');
    const close = (): void => this.menus.ending(this.total, () => this.title());
    if (!save.settings.talk) {
      close();
      return;
    }
    this.menus.close();
    this.tale.play(EPILOGUE, 'assets/ui/end.png', close);
  }
  /** For tools/qa/menus.mjs: the panels that take a whole fight to reach. */
  show(name: 'results' | 'ending' | 'down', stage = 0): void {
    const go = (): void => this.title();
    this.halt('results');
    if (name === 'down') this.menus.down({ again: go, restart: go, quit: go });
    else if (name === 'ending') this.menus.ending(612480, go);
    else this.menus.results({ stage, grade: 'S', score: 163758, seconds: 263, combo: 126, damage: 255, continues: 2, best: true }, { next: go, replay: go, quit: go });
  }
  /** For tools/qa/lines.mjs: put words on the screen without playing up to them. */
  read(lines: Line[], how: 'meet' | 'note' | 'bark'): void {
    this.talk.clear();
    this.talk.calm = true;
    if (how === 'meet') this.talk.meet(lines, () => {});
    else if (how === 'bark') for (const l of lines) this.talk.bark(l.who as BossKind, l.say);
    else for (const l of lines) this.talk.note(l);
  }
  probe(): Record<string, unknown> {
    const on = this.mode !== 'boot' && this.mode !== 'title';
    return { mode: this.mode, failed, px: PX, detail: DETAIL, audio: audio.state, fps: Math.round(this.governor.fps), talk: this.talk.state(), tale: this.tale.open, ...(on && this.stage.world ? this.stage.probe() : {}) };
  }
}

const app = new Game();
relayout();

// how fast pictures are really drawn, whatever scene is up; menus and hidden tabs do not count
let seen = 0;
let was = DETAIL;
game.events.on(Phaser.Core.Events.POST_RENDER, () => {
  const now = performance.now();
  const gap = now - seen;
  seen = now;
  if (app.mode !== 'playing' && app.mode !== 'title') return app.governor.reset();
  const v = app.governor.frame(gap);
  if (!v || FIXED) return;
  if (v.want === 'back') setDetail(game, was);
  else if (DETAIL > 0) {
    was = DETAIL;
    setDetail(game, stepDown(DETAIL, v.fps));
  }
});
audio.preload();
const bar = document.querySelector<HTMLElement>('#boot i')!;
game.events.once(Phaser.Core.Events.READY, () => {
  // Close to life size, hard-edged scaling drops or doubles whole columns of pixels and eats thin letters, so there the
  // browser blends the last fraction. Exactly at life size, or well above it, hard edges are right.
  const smooth = (): void => {
    const k = (game.canvas.getBoundingClientRect().width * (window.devicePixelRatio || 1)) / game.canvas.width;
    game.canvas.style.imageRendering = k > 1.5 || Math.abs(k - 1) < 0.01 ? 'pixelated' : 'auto';
  };
  game.scale.on('resize', smooth);
  setTimeout(smooth, 50);
  void document.fonts?.load('20px "Jersey 15"');
  game.scene.start('Boot', {
    onProgress: (v: number) => (bar.style.width = `${Math.round(v * 100)}%`),
    onError: (f: string) => failed.push(f),
    onDone: () => {
      game.scene.stop('Boot');
      $('boot').classList.add('done');
      app.title();
    },
  });
});

// read-only window for the playtest scripts
declare global {
  interface Window { __broad?: { probe: () => Record<string, unknown>; begin?: (i: number, zone?: number) => void; bare?: (on: boolean) => void; read?: (lines: Line[], how: 'meet' | 'note' | 'bark') => void; show?: (name: 'results' | 'ending' | 'down', stage?: number) => void; game?: Phaser.Game } }
}
window.__broad = { probe: () => app.probe() };
if (new URLSearchParams(location.search).has('qa')) {
  window.__broad.game = game;
  window.__broad.begin = (i, zone = 0) => app.begin(i, true, zone);
  window.__broad.read = (lines, how) => app.read(lines, how);
  window.__broad.show = (name, stage) => app.show(name, stage);
  window.__broad.bare = (on) => void game.scene.getScene('Hud').scene.setVisible(!on);
}
