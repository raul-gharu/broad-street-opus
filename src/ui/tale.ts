/** A few lines on a dark screen: how the night starts, and how it ends. Any press moves it on. */
import { audio } from '../audio/engine';
import { getDevice } from './labels';

const stay = (s: string): number => 1500 + s.length * 52;
const PRESS = { keys: 'Any key', pad: 'Any button', touch: 'Tap' };

export class Tale {
  private el: HTMLElement;
  private timer = 0;
  private step: (() => void) | null = null;

  constructor(parent: HTMLElement) {
    this.el = document.createElement('div');
    this.el.className = 'tale';
    this.el.hidden = true;
    parent.append(this.el);
    this.el.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      this.step?.();
    });
    window.addEventListener('keydown', (e) => {
      if (!this.step || e.repeat || e.ctrlKey || e.metaKey || e.altKey || e.code === 'KeyF' || e.code === 'KeyM' || e.code === 'Tab') return;
      e.preventDefault();
      e.stopImmediatePropagation();
      if (e.code === 'Escape') this.end();
      else this.step();
    }, true);
  }
  get open(): boolean {
    return !!this.step;
  }
  private done: () => void = () => {};
  private held = true;
  /** A gamepad sends no events, so it is asked while the lines are up. */
  private poll = (): void => {
    if (!this.step) return;
    const on = !!navigator.getGamepads?.().some((g) => g?.buttons.some((b) => b.pressed));
    if (on && !this.held) this.step();
    this.held = on;
    requestAnimationFrame(this.poll);
  };

  /** Each line replaces the one before. With a picture, it sits above them. */
  play(lines: readonly string[], picture: string | null, done: () => void): void {
    this.el.innerHTML = `${picture ? `<img src="${picture}" alt="">` : ''}<p role="status"></p><small>${PRESS[getDevice()]}</small>`;
    this.el.classList.toggle('pic', !!picture);
    this.el.classList.remove('out');
    this.el.hidden = false;
    this.done = done;
    const p = this.el.querySelector('p')!;
    let i = -1;
    let ready = 0;
    this.step = () => {
      // the press that opened this must not also turn its first page
      if (performance.now() < ready) return;
      ready = performance.now() + 220;
      i++;
      if (i >= lines.length) {
        this.end();
        return;
      }
      p.textContent = lines[i]!;
      p.classList.remove('in');
      void p.offsetWidth;
      p.classList.add('in');
      if (i === 0) audio.play('swipe', { gain: 0.25, rate: 0.7 });
      clearTimeout(this.timer);
      this.timer = window.setTimeout(() => this.step?.(), stay(lines[i]!) + (picture && i === 0 ? 1400 : 0));
    };
    this.step();
    this.held = true;
    requestAnimationFrame(this.poll);
  }
  private end(): void {
    clearTimeout(this.timer);
    this.step = null;
    this.el.classList.add('out');
    setTimeout(() => {
      if (!this.step) this.el.hidden = true;
    }, 420);
    this.done();
  }
}
