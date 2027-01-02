/** Title, pause, continue and results menus. Real HTML, so they work with keys, touch, a pad and a screen reader. */
import { audio } from '../audio/engine';
import { DIFFICULTY, type DifficultyId } from '../data/foes';
import { STAGES } from '../data/stages';
import { PEOPLE, STORY } from '../data/story';
import { installed, isFull, isPhoneOfApples } from './full';
import { save, type StageId } from './save';
import { touchOn } from './layout';

type Act = (a: string, el: HTMLElement) => void;
interface Screen { html: string; act: Act; back?: () => void; cls?: string; /** the choice that led to the next screen, so coming back lands on it */ from?: string }

export interface ResultData {
  stage: number;
  grade: string;
  score: number;
  seconds: number;
  combo: number;
  damage: number;
  continues: number;
  best: boolean;
}

const time = (s: number): string => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
const btn = (a: string, label: string, extra = ''): string => `<button type="button" class="mb" data-a="${a}" ${extra}><span>${label}</span></button>`;
const segs = (name: string, value: string, opts: [string, string][]): string =>
  `<div class="segs" role="radiogroup" aria-label="${name}">${opts.map(([v, l]) => `<button type="button" role="radio" aria-checked="${v === value}" data-a="set:${name}:${v}"><span>${l}</span></button>`).join('')}</div>`;

export class Menus {
  private el: HTMLElement;
  private stack: Screen[] = [];
  private padWas: boolean[] = [];

  constructor(parent: HTMLElement, private onSetting: (k: string) => void) {
    this.el = document.createElement('div');
    this.el.className = 'menus';
    this.el.hidden = true;
    parent.append(this.el);
    this.el.addEventListener('click', (e) => {
      const b = (e.target as HTMLElement).closest<HTMLElement>('[data-a]');
      if (b && this.el.contains(b)) this.run(b);
    });
    this.el.addEventListener('input', (e) => {
      const r = e.target as HTMLInputElement;
      if (r.dataset.vol) this.volume(r.dataset.vol as 'music' | 'sfx', Number(r.value) / 100);
    });
    this.el.addEventListener('pointerover', (e) => {
      const b = (e.target as HTMLElement).closest<HTMLElement>('button');
      if (b && e.pointerType === 'mouse') b.focus({ preventScroll: true });
    });
    this.el.addEventListener('focusin', () => audio.play('menumove', { gain: 0.35, vary: 0.02 }));
    window.addEventListener('keydown', (e) => this.key(e));
  }

  get open(): boolean {
    return this.stack.length > 0;
  }
  /** Until then, a press is left over from the fight and does not mean yes. */
  private deaf = 0;
  private settle(): void {
    this.deaf = performance.now() + 600;
  }
  private run(b: HTMLElement): void {
    if (performance.now() < this.deaf) return;
    const a = b.dataset.a!;
    audio.unlock();
    audio.play(a === 'back' ? 'menuback' : 'menuok', { gain: 0.6, vary: 0 });
    if (a === 'back') {
      this.back();
      return;
    }
    if (a.startsWith('set:')) {
      this.setting(a.slice(4), b);
      return;
    }
    const s = this.stack[this.stack.length - 1];
    if (s) s.from = a;
    s?.act(a, b);
  }
  private back(): void {
    const s = this.stack[this.stack.length - 1];
    if (this.stack.length > 1) {
      this.stack.pop();
      this.draw(this.stack[this.stack.length - 1]!.from);
    } else s?.back?.();
  }

  private key(e: KeyboardEvent): void {
    if (!this.open || e.ctrlKey || e.metaKey || e.altKey) return;
    const list = this.items();
    const i = list.indexOf(document.activeElement as HTMLElement);
    const range = document.activeElement instanceof HTMLInputElement;
    const to = (n: number): void => {
      e.preventDefault();
      list[(n + list.length) % list.length]?.focus();
    };
    switch (e.code) {
      case 'ArrowDown':
      case 'KeyS':
        to(this.near(list, i, 1));
        break;
      case 'ArrowUp':
      case 'KeyW':
        to(this.near(list, i, -1));
        break;
      case 'ArrowRight':
      case 'KeyD':
        if (!range) to(i + 1);
        break;
      case 'ArrowLeft':
      case 'KeyA':
        if (!range) to(i - 1);
        break;
      case 'KeyJ':
      case 'KeyZ':
        if (i >= 0 && !range) {
          e.preventDefault();
          list[i]!.click();
        }
        break;
      case 'Escape':
      case 'KeyP':
        e.preventDefault();
        audio.play('menuback', { gain: 0.6 });
        this.back();
        break;
      case 'Tab': {
        // keep the focus inside the open menu
        const last = e.shiftKey ? 0 : list.length - 1;
        if (i === last) to(e.shiftKey ? list.length - 1 : 0);
        break;
      }
      default:
        break;
    }
  }
  /** Up and down go to the card above or below, if there is one. Otherwise they step right over a row of side-by-side choices. */
  private near(list: HTMLElement[], i: number, dir: 1 | -1): number {
    if (i < 0) return 0;
    const row = list[i]!.closest('.segs, .cards');
    if (row?.matches('.cards')) {
      const at = list[i]!.getBoundingClientRect();
      const far = (n: number): number => {
        const r = list[n]!.getBoundingClientRect();
        return Math.abs(r.top - at.top) * 100 + Math.abs(r.left - at.left);
      };
      const ways = [...list.keys()].filter((n) => row.contains(list[n]!) && (list[n]!.getBoundingClientRect().top - at.top) * dir > 1);
      if (ways.length) return ways.reduce((a, b) => (far(b) < far(a) ? b : a));
    }
    let n = i + dir;
    while (row && list[(n + list.length) % list.length]?.closest('.segs, .cards') === row && Math.abs(n - i) < list.length) n += dir;
    return n;
  }
  private items(): HTMLElement[] {
    return [...this.el.querySelectorAll<HTMLElement>('button:not([disabled]), input, a[href]')];
  }
  /** A gamepad drives the menus too. */
  poll(): void {
    if (!this.open) return;
    const g = navigator.getGamepads?.().find((q) => q && q.connected && q.mapping === 'standard');
    if (!g) return;
    const now = [g.buttons[12]?.pressed || (g.axes[1] ?? 0) < -0.6, g.buttons[13]?.pressed || (g.axes[1] ?? 0) > 0.6, g.buttons[14]?.pressed || (g.axes[0] ?? 0) < -0.6, g.buttons[15]?.pressed || (g.axes[0] ?? 0) > 0.6, g.buttons[0]?.pressed, g.buttons[1]?.pressed].map(Boolean);
    const hit = now.map((v, i) => v && !this.padWas[i]);
    this.padWas = now;
    const list = this.items();
    const i = list.indexOf(document.activeElement as HTMLElement);
    const to = (n: number): void => list[(n + list.length) % list.length]?.focus();
    if (hit[0]) to(this.near(list, i, -1));
    if (hit[1]) to(this.near(list, i, 1));
    if (hit[2]) to(i - 1);
    if (hit[3]) to(i + 1);
    if (hit[4] && i >= 0) list[i]!.click();
    if (hit[5]) this.back();
  }

  private push(s: Screen): void {
    this.stack.push(s);
    this.draw();
  }
  private only(s: Screen): void {
    this.stack = [s];
    this.draw();
  }
  private draw(keep?: string): void {
    const s = this.stack[this.stack.length - 1];
    this.el.hidden = !s;
    document.documentElement.dataset.modal = String(!!s && s.cls !== 'title');
    if (!s) {
      this.el.innerHTML = '';
      return;
    }
    this.el.className = `menus ${s.cls ?? 'modal'}`;
    this.el.innerHTML = s.html;
    const f = (keep && this.el.querySelector<HTMLElement>(`[data-a="${keep}"]`)) || this.el.querySelector<HTMLElement>('[data-first]') || this.items()[0];
    f?.focus({ preventScroll: true });
  }
  close(): void {
    this.stack = [];
    this.draw();
  }

  private volume(k: 'music' | 'sfx', v: number): void {
    save.set(k, v);
    this.onSetting(k);
  }
  private setting(spec: string, b: HTMLElement): void {
    const [k, v] = spec.split(':') as [string, string];
    const s = save.settings;
    if (k === 'difficulty') save.set('difficulty', v as DifficultyId);
    else if (k === 'touch') save.set('touch', v as 'auto' | 'on' | 'off');
    else if (k === 'mute' || k === 'talk' || k === 'reduceShake' || k === 'reduceFlash') save.set(k, !s[k]);
    this.onSetting(k);
    if (k === 'full') return; // the browser decides, and sync() shows what it decided
    if (b.getAttribute('role') === 'switch') b.setAttribute('aria-checked', String(s[k as 'mute']));
    else for (const o of b.parentElement!.querySelectorAll('[role=radio]')) o.setAttribute('aria-checked', String(o === b));
  }

  /** Keep the switches right when something outside the menu changes them. */
  sync(now: { mute: boolean; full: boolean }): void {
    for (const k of ['mute', 'full'] as const) this.el.querySelector(`[data-a="set:${k}:x"]`)?.setAttribute('aria-checked', String(now[k]));
  }

  // ---------------------------------------------------------------- the screens
  /** For browsers that will not give a web page the whole screen. */
  fullHelp(): void {
    const steps = isPhoneOfApples()
      ? ['In Safari, tap Share. If you cannot see it, look behind the three dots or three lines by the address bar.', 'Scroll down, choose Add to Home Screen, then Add.', 'Open Broad Street from your Home Screen.']
      : ['If this opened inside another app, open it in your phone\u2019s own browser.', 'Or use your browser\u2019s menu to add it to your home screen, then open it from there.'];
    this.push({
      html: `<section class="panel small" role="dialog" aria-label="Full screen"><h2>Full screen</h2>
        <p>${isPhoneOfApples() ? 'An iPhone does not let a web page fill the screen. The Home Screen version does.' : 'This browser will not let the game fill the screen.'}</p>
        <ol class="steps">${steps.map((t) => `<li>${t}</li>`).join('')}</ol><div class="foot">${btn('back', 'Back', 'data-first')}</div></section>`,
      act: () => {},
    });
  }
  title(go: { start: () => void; stage: (i: number) => void }): void {
    this.only({
      cls: 'title',
      html: `<nav aria-label="Main menu">${btn('start', 'Start', 'data-first')}${btn('stages', 'Stages')}${btn('how', 'How to play')}${btn('options', 'Options')}</nav>
        <p class="hint">${touchOn() ? 'Touch controls on' : 'Arrow keys and Enter, or click'}</p>`,
      act: (a) => {
        if (a === 'start') go.start();
        if (a === 'stages') this.stages(go.stage);
        if (a === 'how') this.how();
        if (a === 'options') this.options();
      },
    });
  }
  stages(pick: (i: number) => void): void {
    const card = (i: number): string => {
      const s = STAGES[i]!;
      const b = save.data.best[s.id as StageId];
      return `<button type="button" class="card" data-a="stage:${i}" ${i === 0 ? 'data-first' : ''} aria-label="Stage ${s.number}, ${s.name}, ${s.time}, ${b ? `best grade ${b.grade}, ${b.score} points` : 'not yet cleared'}">
        <img src="assets/ui/thumb_${s.id}.png" width="200" height="112" alt="">
        <b>${s.name}</b><em>${b?.grade ?? ''}</em><small>${s.time}</small></button>`;
    };
    this.push({
      html: `<section class="panel wide" role="dialog" aria-label="Stages"><h2>Stages</h2><div class="cards">${STAGES.map((_, i) => card(i)).join('')}</div>
        <div class="row"><span>Difficulty</span>${segs('difficulty', save.settings.difficulty, (Object.keys(DIFFICULTY) as DifficultyId[]).map((d) => [d, DIFFICULTY[d].name]))}</div>
        <div class="foot">${btn('back', 'Back')}</div></section>`,
      act: (a) => a.startsWith('stage:') && pick(Number(a.slice(6))),
    });
  }
  how(): void {
    const keys: [string, string][] = touchOn() ? [
      ['Stick', 'Move'], ['Light', 'Jab, cross, hook, uppercut'], ['Heavy', 'High kick, or low with up or down'], ['Jump', 'Jump, then kick'], ['Dash', 'Dodge, then strike on the run'], ['Shoot', 'Fire, when armed'], ['Focus', 'When the gauge is full'],
    ] : [
      ['WASD / Arrows', 'Move'], ['J / Z', 'Light attack: jab, cross, hook, uppercut'], ['K / X', 'Heavy kick: high, or low with up or down'], ['Space', 'Jump, then kick'], ['Shift', 'Dash: dodge, then strike on the run'], ['L / C', 'Shoot, when armed'], ['E / Q', 'Focus, when the gauge is full'], ['P / Esc', 'Pause'], ['F, M', 'Full screen, sound'],
    ];
    const tips: [string, string][] = [
      ['Mix it up', 'Follow any light attack with a heavy one. Variety raises your rank.'],
      ['Grab', 'Walk into someone to hold them. Light for knees, heavy and a direction to throw.'],
      ['Read the glint', 'A flash over the head means a big swing. Dash as it lands for a certain critical.'],
      ['Get off the red', 'Red on the ground is about to hurt: a bullet, a falling slate or a tram. Step out of it.'],
    ];
    this.push({
      html: `<section class="panel wide" role="dialog" aria-label="How to play"><h2>How to play</h2><div class="cols">
        <dl class="keys">${keys.map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`).join('')}</dl>
        <dl class="tips">${tips.map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`).join('')}</dl></div>
        <div class="foot">${btn('back', 'Back', 'data-first')}</div></section>`,
      act: () => {},
    });
  }
  private optionRows(): string {
    const s = save.settings;
    const sw = (k: 'mute' | 'full' | 'talk' | 'reduceShake' | 'reduceFlash', label: string, on = k !== 'full' && s[k]): string => `<div class="row"><span id="l-${k}">${label}</span><button type="button" class="switch" role="switch" aria-labelledby="l-${k}" aria-checked="${on}" data-a="set:${k}:x"><i></i></button></div>`;
    const vol = (k: 'music' | 'sfx', label: string): string => `<label class="row"><span>${label}</span><input type="range" min="0" max="100" step="5" value="${Math.round(s[k] * 100)}" data-vol="${k}"></label>`;
    return `${installed() ? '' : sw('full', 'Full screen', isFull())}${sw('mute', 'Mute')}${vol('music', 'Music')}${vol('sfx', 'Effects')}${sw('talk', 'Dialogue')}${sw('reduceShake', 'Reduce shake')}${sw('reduceFlash', 'Reduce flashing')}
      <div class="row"><span>Touch controls</span>${segs('touch', s.touch, [['auto', 'Auto'], ['on', 'On'], ['off', 'Off']])}</div>`;
  }
  options(): void {
    this.push({
      html: `<section class="panel" role="dialog" aria-label="Options"><h2>Options</h2>${this.optionRows()}
        <div class="row"><span>Difficulty</span>${segs('difficulty', save.settings.difficulty, (Object.keys(DIFFICULTY) as DifficultyId[]).map((d) => [d, DIFFICULTY[d].name]))}</div>
        <div class="foot">${btn('back', 'Back', 'data-first')}</div></section>`,
      act: () => {},
    });
  }
  pause(go: { resume: () => void; restart: () => void; quit: () => void }): void {
    this.only({
      html: `<section class="panel duo" role="dialog" aria-label="Paused"><h2>Paused</h2><div class="stackb">${btn('resume', 'Resume', 'data-first')}${btn('restart', 'Restart stage')}${btn('how', 'How to play')}${btn('quit', 'Quit to title')}</div>${this.optionRows()}</section>`,
      act: (a) => {
        if (a === 'resume') go.resume();
        if (a === 'restart') go.restart();
        if (a === 'quit') go.quit();
        if (a === 'how') this.how();
      },
      back: go.resume,
    });
  }
  down(go: { again: () => void; restart: () => void; quit: () => void }): void {
    this.only({
      cls: 'modal thin',
      html: `<section class="panel small" role="dialog" aria-label="Knocked down"><h2 class="red">Knocked down</h2><p>Get up and the fight carries on from here. It costs some score.</p><div class="stackb">${btn('again', 'Get up', 'data-first')}${btn('restart', 'Restart stage')}${btn('quit', 'Quit to title')}</div></section>`,
      act: (a) => {
        if (a === 'again') go.again();
        if (a === 'restart') go.restart();
        if (a === 'quit') go.quit();
      },
    });
    this.settle();
  }
  results(r: ResultData, go: { next: () => void; replay: () => void; quit: () => void }): void {
    const s = STAGES[r.stage]!;
    const last = r.stage === STAGES.length - 1;
    const said = STORY[s.id].last;
    const row = (k: string, v: string | number): string => `<div><dt>${k}</dt><dd>${v}</dd></div>`;
    this.only({
      html: `<section class="panel results" role="dialog" aria-label="Stage clear"><p class="over">Stage ${s.number} clear${r.best ? '<b class="new">New best score</b>' : ''}</p><h2>${s.name}</h2>
        <div class="tally"><div class="grade g${r.grade}"><b>${r.grade}</b><span>Grade</span></div>
        <dl>${row('Score', r.score.toLocaleString('en-GB'))}${row('Time', time(r.seconds))}${row('Best combo', r.combo === 1 ? '1 hit' : `${r.combo} hits`)}${row('Damage taken', r.damage)}${row('Continues', r.continues)}</dl></div>
        ${save.settings.talk ? `<blockquote class="said"><img src="assets/ui/p_${said.who}.png" width="56" height="56" alt=""><p>\u201c${said.say}\u201d</p><cite>${PEOPLE[said.who].name}</cite></blockquote>` : ''}
        <div class="stackb side">${btn('next', last ? 'To the wedding' : `On to ${STAGES[r.stage + 1]!.name}`, 'data-first')}${btn('replay', 'Play it again')}${btn('quit', 'Title')}</div></section>`,
      act: (a) => {
        if (a === 'next') go.next();
        if (a === 'replay') go.replay();
        if (a === 'quit') go.quit();
      },
    });
    this.settle();
  }
  ending(total: number, quit: () => void): void {
    this.only({
      html: `<section class="panel results" role="dialog" aria-label="The end"><p class="over">Handsworth to Broad Street, one night</p><h2>Tara-a-bit</h2>
        <p>Grace has her husband back. The Syndicate has nobody left to run it. The suit has not survived, and the dry cleaner on Corporation Street opens at nine.</p>
        <p class="new">Night\u2019s total ${total.toLocaleString('en-GB')}</p>
        <p class="fine">Everybody in this story is made up, and so is every shop and club. The streets are real: map data &copy; OpenStreetMap contributors. Made with Phaser, Awesome GameDev Agent Skills and Agent Sprite Forge. Lettering: Jersey and Silkscreen, SIL Open Font Licence.</p>
        <div class="stackb side">${btn('quit', 'Back to the title', 'data-first')}</div></section>`,
      act: quit,
      back: quit,
    });
  }
}
