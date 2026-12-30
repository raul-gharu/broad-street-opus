/** Starts Phaser and joins the page (menus, touch, sound) to the scenes. */
import Phaser from 'phaser';
import './ui/style.css';
import { audio } from './audio/engine';
import { STAGES } from './data/stages';
import { grade } from './sim/rules';
import type { World } from './sim/world';
import { input } from './ui/input';
import { setDevice } from './ui/labels';
import { onLayout, relayout, setPlaying, touchOn } from './ui/layout';
import { Menus } from './ui/menus';
import { save } from './ui/save';
import { Touch } from './ui/touch';
import { Boot } from './view/boot';
import { Hud } from './view/hud';
import { H, PX, W } from './view/screen';
import { Stage, type StageArgs } from './view/stage';
import { Title } from './view/title';

type Mode = 'boot' | 'title' | 'playing' | 'paused' | 'down' | 'results' | 'ending';

const $ = (id: string): HTMLElement => document.getElementById(id)!;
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
  private touch = new Touch($('ui'), () => this.pause());
  private menus = new Menus($('ui'), (k) => this.setting(k));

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
    window.addEventListener('blur', () => this.mode === 'playing' && this.pause());
    this.hudbar();
    this.setting('music');
    if (touchOn()) setDevice('touch');
    const poll = (): void => {
      this.menus.poll();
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
    el.innerHTML = `<button type="button" class="hb-pause" aria-label="Pause"><svg viewBox="0 0 10 10"><path d="M1 0h3v10H1zM6 0h3v10H6z"/></svg></button>
      <button type="button" class="hb-touch" aria-label="Turn touch controls on or off"><svg viewBox="0 0 12 12"><path d="M4 0h4v4h4v4H8v4H4V8H0V4h4z"/></svg></button>`;
    $('ui').append(el);
    el.querySelector('.hb-pause')!.addEventListener('click', (e) => {
      (e.currentTarget as HTMLElement).blur();
      this.pause();
    });
    el.querySelector('.hb-touch')!.addEventListener('click', (e) => {
      (e.currentTarget as HTMLElement).blur();
      save.set('touch', touchOn() ? 'off' : 'on');
      this.setting('touch');
    });
  }

  private setting(k: string): void {
    const s = save.settings;
    if (k === 'music' || k === 'sfx' || k === 'mute') audio.set({ music: s.music, sfx: s.sfx, mute: s.mute });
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
    this.menus.title({ start: () => this.begin(0, true), stage: (i) => this.begin(i, true) });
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
      onMeters: (w) => this.touch.state({ armed: w.armed, ammo: w.ammo, focus: w.focus >= 100 && !w.focusOn }),
      onCine: (on) => this.cine(on),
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
    audio.muffle(false);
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
    audio.music('title');
    this.menus.ending(this.total, () => this.title());
  }
  probe(): Record<string, unknown> {
    const on = this.mode !== 'boot' && this.mode !== 'title';
    return { mode: this.mode, failed, px: PX, audio: audio.state, fps: Math.round(game.loop.actualFps), ...(on && this.stage.world ? this.stage.probe() : {}) };
  }
}

const app = new Game();
relayout();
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
  interface Window { __broad?: { probe: () => Record<string, unknown>; begin?: (i: number, zone?: number) => void; bare?: (on: boolean) => void } }
}
window.__broad = { probe: () => app.probe() };
if (new URLSearchParams(location.search).has('qa')) {
  window.__broad.begin = (i, zone = 0) => app.begin(i, true, zone);
  window.__broad.bare = (on) => void game.scene.getScene('Hud').scene.setVisible(!on);
}
