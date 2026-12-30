/** Thumbstick and buttons for touch screens. They live beside or below the picture, never on it. */
import { emptyPad } from '../sim/rules';
import { input } from './input';

type Btn = 'light' | 'heavy' | 'jump' | 'dash' | 'shoot' | 'focus';
const BUTTONS: { id: Btn; label: string }[] = [
  { id: 'shoot', label: 'Shoot' }, { id: 'focus', label: 'Focus' }, { id: 'dash', label: 'Dash' }, { id: 'jump', label: 'Jump' }, { id: 'light', label: 'Light' }, { id: 'heavy', label: 'Heavy' },
];

export class Touch {
  readonly el: HTMLElement;
  private knob: HTMLElement;
  private stick: HTMLElement;
  private stickId = -1;
  private btns = new Map<Btn, HTMLElement>();
  private held = new Map<number, Btn>();

  constructor(parent: HTMLElement, onPause: () => void) {
    this.el = document.createElement('div');
    this.el.className = 'touch';
    this.el.innerHTML = `
      <div class="t-left"><div class="stick" role="img" aria-label="Movement stick"><div class="ring"></div><div class="knob"></div></div></div>
      <div class="t-right">${BUTTONS.map((b) => `<div class="tb tb-${b.id}" data-b="${b.id}" role="button" aria-label="${b.label}"><span>${b.label}</span></div>`).join('')}</div>
      <button class="t-pause" type="button" aria-label="Pause"><i></i><i></i></button>`;
    parent.append(this.el);
    this.stick = this.el.querySelector('.stick')!;
    this.knob = this.el.querySelector('.knob')!;
    for (const n of this.el.querySelectorAll<HTMLElement>('.tb')) this.btns.set(n.dataset.b as Btn, n);
    this.el.querySelector('.t-pause')!.addEventListener('click', onPause);

    const left = this.el.querySelector<HTMLElement>('.t-left')!;
    left.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      if (this.stickId >= 0) return;
      this.stickId = e.pointerId;
      left.setPointerCapture(e.pointerId);
      this.move(e);
    });
    left.addEventListener('pointermove', (e) => e.pointerId === this.stickId && this.move(e));
    const drop = (e: PointerEvent): void => {
      if (e.pointerId !== this.stickId) return;
      this.stickId = -1;
      input.stick(0, 0);
      this.knob.style.transform = '';
      this.stick.classList.remove('on');
    };
    left.addEventListener('pointerup', drop);
    left.addEventListener('pointercancel', drop);

    // sliding from one button to the next works, as it does on a real pad
    const right = this.el.querySelector<HTMLElement>('.t-right')!;
    right.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      right.setPointerCapture(e.pointerId);
      this.slide(e);
    });
    right.addEventListener('pointermove', (e) => this.held.has(e.pointerId) && this.slide(e));
    const up = (e: PointerEvent): void => {
      const b = this.held.get(e.pointerId);
      this.held.delete(e.pointerId);
      if (b) this.set(b, false);
    };
    right.addEventListener('pointerup', up);
    right.addEventListener('pointercancel', up);
    this.el.addEventListener('contextmenu', (e) => e.preventDefault());
  }

  private move(e: PointerEvent): void {
    const r = this.stick.getBoundingClientRect();
    const reach = r.width * 0.36;
    let x = (e.clientX - (r.left + r.width / 2)) / reach;
    let y = (e.clientY - (r.top + r.height / 2)) / reach;
    const len = Math.hypot(x, y);
    if (len > 1) {
      x /= len;
      y /= len;
    }
    this.knob.style.transform = `translate(${x * reach}px, ${y * reach}px)`;
    this.stick.classList.add('on');
    const dead = 0.2;
    if (Math.hypot(x, y) < dead) input.stick(0, 0);
    else input.stick(x, y);
  }
  private slide(e: PointerEvent): void {
    let hit: Btn | null = null;
    let best = 1e9;
    for (const [id, n] of this.btns) {
      const r = n.getBoundingClientRect();
      const d = Math.hypot(e.clientX - (r.left + r.width / 2), e.clientY - (r.top + r.height / 2));
      if (d < r.width * 0.68 && d < best) {
        best = d;
        hit = id;
      }
    }
    const was = this.held.get(e.pointerId);
    if (hit === was) return;
    if (was) this.set(was, false);
    if (hit) {
      this.held.set(e.pointerId, hit);
      this.set(hit, true);
      navigator.vibrate?.(8);
    }
  }
  private set(b: Btn, on: boolean): void {
    input.press(b, on);
    this.btns.get(b)!.classList.toggle('on', on);
  }
  /** Light up what matters now: the gun when he has one, Focus when it is full. */
  state(o: { armed: boolean; ammo: number; focus: boolean }): void {
    this.btns.get('shoot')!.classList.toggle('dim', !o.armed);
    this.btns.get('shoot')!.classList.toggle('hot', o.armed && o.ammo > 0);
    this.btns.get('focus')!.classList.toggle('dim', !o.focus);
    this.btns.get('focus')!.classList.toggle('hot', o.focus);
  }
  reset(): void {
    this.held.clear();
    this.stickId = -1;
    this.knob.style.transform = '';
    this.stick.classList.remove('on');
    for (const n of this.btns.values()) n.classList.remove('on');
    Object.assign(input.touch, emptyPad());
  }
}
