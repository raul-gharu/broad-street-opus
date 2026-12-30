/** One pad out of three devices. The simulation never knows which one is being used. */
import { emptyPad, type Pad } from '../sim/rules';
import { setDevice, type Device } from './labels';

type Hold = keyof Omit<Pad, 'x' | 'y'>;
const KEYS: Record<string, Hold> = {
  KeyJ: 'light', KeyZ: 'light', KeyK: 'heavy', KeyX: 'heavy', KeyL: 'shoot', KeyC: 'shoot', Space: 'jump', ShiftLeft: 'dash', ShiftRight: 'dash', KeyE: 'focus', KeyQ: 'focus',
};
const DIRS: Record<string, [number, number]> = {
  KeyW: [0, -1], ArrowUp: [0, -1], KeyS: [0, 1], ArrowDown: [0, 1], KeyA: [-1, 0], ArrowLeft: [-1, 0], KeyD: [1, 0], ArrowRight: [1, 0],
};

export class Input {
  /** keys held right now, by physical position, so the layout works on any keyboard */
  private down = new Set<string>();
  /** pressed since the last read: a tap shorter than a frame still counts */
  private tapped = new Set<Hold>();
  readonly touch = emptyPad();
  private touchTaps = new Set<Hold>();
  private pauseWas = false;
  active = false;
  onPause: () => void = () => {};
  onDevice: (d: Device) => void = () => {};
  private device: Device = 'keys';

  constructor() {
    window.addEventListener('keydown', (e) => {
      if (e.ctrlKey || e.metaKey || e.altKey) return;
      if (!this.active) return;
      if (e.code === 'KeyP' || e.code === 'Escape') {
        e.preventDefault();
        // the menu that opens listens for the same key, to close: it must not hear this press too
        e.stopImmediatePropagation();
        if (!e.repeat) this.onPause();
        return;
      }
      const b = KEYS[e.code];
      if (!b && !DIRS[e.code]) return;
      e.preventDefault();
      this.use('keys');
      if (!e.repeat && b) this.tapped.add(b);
      this.down.add(e.code);
    });
    window.addEventListener('keyup', (e) => this.down.delete(e.code));
    window.addEventListener('blur', () => this.clear());
  }

  private use(d: Device): void {
    if (d === this.device) return;
    this.device = d;
    setDevice(d);
    this.onDevice(d);
  }
  press(b: Hold, on: boolean): void {
    this.use('touch');
    this.touch[b] = on;
    if (on) this.touchTaps.add(b);
  }
  stick(x: number, y: number): void {
    if (x || y) this.use('touch');
    this.touch.x = x;
    this.touch.y = y;
  }
  clear(): void {
    this.down.clear();
    this.tapped.clear();
    this.touchTaps.clear();
    Object.assign(this.touch, emptyPad());
  }

  /** Call once per simulated tick. */
  read(): Pad {
    const p = emptyPad();
    for (const c of this.down) {
      const d = DIRS[c];
      if (d) {
        p.x += d[0];
        p.y += d[1];
      }
      const b = KEYS[c];
      if (b) p[b] = true;
    }
    p.x = Math.max(-1, Math.min(1, p.x));
    p.y = Math.max(-1, Math.min(1, p.y));
    for (const b of this.tapped) p[b] = true;
    this.tapped.clear();

    const t = this.touch;
    if (t.x || t.y) {
      p.x = t.x;
      p.y = t.y;
    }
    for (const b of ['light', 'heavy', 'jump', 'dash', 'shoot', 'focus'] as const) if (t[b] || this.touchTaps.has(b)) p[b] = true;
    this.touchTaps.clear();
    this.gamepad(p);
    return p;
  }

  private gamepad(p: Pad): void {
    const g = navigator.getGamepads?.().find((q) => q && q.connected && q.mapping === 'standard');
    if (!g) return;
    const on = (i: number): boolean => !!g.buttons[i]?.pressed;
    let x = g.axes[0] ?? 0;
    let y = g.axes[1] ?? 0;
    if (Math.hypot(x, y) < 0.24) x = y = 0;
    if (on(14)) x = -1;
    if (on(15)) x = 1;
    if (on(12)) y = -1;
    if (on(13)) y = 1;
    const used = x || y || g.buttons.some((b) => b.pressed);
    if (used) this.use('pad');
    if (x || y) {
      p.x = x;
      p.y = y;
    }
    if (on(0)) p.jump = true;
    if (on(1)) p.dash = true;
    if (on(2)) p.light = true;
    if (on(3)) p.heavy = true;
    if (on(5) || on(7)) p.shoot = true;
    if (on(4) || on(6)) p.focus = true;
    const start = on(9);
    if (start && !this.pauseWas && this.active) this.onPause();
    this.pauseWas = start;
  }
}
export const input = new Input();
