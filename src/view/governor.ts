/** Watches how fast pictures are really being drawn and asks for less detail when a device cannot keep up. Pure, so it can be tested. */
export interface Verdict {
  /** `less`: draw less. `back`: that made no difference, so the detail was not the problem. Put it back. */
  want: 'less' | 'back';
  fps: number;
}

const WINDOW = 1100; // ms of play per measurement
const SETTLE = 700; // ms ignored after a start or a change, while textures upload
const SLOW = 44; // pictures a second below which the detail is worth giving up
const STRIKES = 2; // measurements in a row, so one hiccup never counts
const WORTH = 1.12; // how much faster it must get for the change to stay

export class Governor {
  private ms = 0;
  private n = 0;
  private rest = SETTLE;
  private strikes = 0;
  /** the speed before the last change, while its effect is being judged */
  private before = 0;
  /** some phones cap every page at 30 to save the battery: once that is clear, stop asking */
  private settled = false;
  /** pictures a second over the last full window, for the playtest */
  fps = 0;

  /** A menu, a hidden tab or a new scene: whatever came before says nothing about now. */
  reset(): void {
    this.ms = this.n = this.strikes = 0;
    this.rest = SETTLE;
  }

  /** Feed it the true time since the last picture. Returns a verdict when something should change, otherwise null. */
  frame(ms: number): Verdict | null {
    // a gap this long is the tab waking up or the phone turning, not the game being slow
    if (ms > 900) {
      this.reset();
      return null;
    }
    if (this.rest > 0) {
      this.rest -= ms;
      return null;
    }
    this.ms += ms;
    this.n++;
    if (this.ms < WINDOW) return null;
    const fps = (this.fps = (this.n * 1000) / this.ms);
    this.ms = this.n = 0;
    if (this.settled) return null;
    if (this.before) {
      const helped = fps > this.before * WORTH;
      this.before = 0;
      if (!helped) {
        this.settled = true;
        return { want: 'back', fps };
      }
    }
    // hopeless is hopeless: no need to wait for a second opinion
    this.strikes = fps < SLOW ? this.strikes + (fps < SLOW / 2 ? STRIKES : 1) : 0;
    if (this.strikes < STRIKES) return null;
    this.strikes = 0;
    this.rest = SETTLE;
    this.before = fps;
    return { want: 'less', fps };
  }
}

/** The next level down. A device at half speed or worse goes straight to the small picture. */
export const stepDown = (detail: number, fps: number): number => (detail > 1 && fps < 30 ? 1 : Math.max(0, detail - 1));
