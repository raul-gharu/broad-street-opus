/** The two rules that keep phones happy: which touches the page must ignore, and when to draw in less detail. */
import { describe, expect, it } from 'vitest';
import { DOUBLE, calls } from '../src/ui/gestures';
import { Governor, stepDown } from '../src/view/governor';

describe('accidental zoom', () => {
  it('stops every browser gesture that starts on the game', () => {
    expect(calls('start', 'game', 1, 0)).toBe(true); // magnifier, selection
    expect(calls('move', 'game', 1, 0)).toBe(true); // scroll
    expect(calls('move', 'game', 2, 0)).toBe(true); // pinch
    expect(calls('end', 'game', 0, 120)).toBe(true); // double tap
  });
  it('never takes a tap away from a button, even with a thumb on the stick or a fast second press', () => {
    for (const fingers of [1, 2, 3]) expect(calls('start', 'control', fingers, 0)).toBe(false);
    expect(calls('end', 'control', 1, 40)).toBe(false);
  });
  it('lets a long menu scroll with one finger but not pinch', () => {
    expect(calls('move', 'scroller', 1, 0)).toBe(false);
    expect(calls('move', 'scroller', 2, 0)).toBe(true);
    expect(calls('move', 'sheet', 1, 0)).toBe(true);
  });
  it('leaves slow taps alone', () => {
    expect(calls('end', 'sheet', 0, DOUBLE + 1)).toBe(false);
    expect(calls('end', 'sheet', 0, DOUBLE - 1)).toBe(true);
  });
});

describe('drawing detail', () => {
  /** Play for some seconds on a device whose speed depends on the detail. */
  const play = (speed: (detail: number) => number, seconds: number, g = new Governor(), detail = 2): { detail: number; asked: string[]; at: number } => {
    const asked: string[] = [];
    let was = detail;
    let at = 0;
    for (let t = 0; t < seconds * 1000; ) {
      const ms = 1000 / speed(detail);
      t += ms;
      const v = g.frame(ms);
      if (!v) continue;
      asked.push(v.want);
      at ||= t;
      if (v.want === 'back') detail = was;
      else if (detail > 0) {
        was = detail;
        detail = stepDown(detail, v.fps);
      }
    }
    return { detail, asked, at };
  };
  it('leaves a fast device alone', () => {
    for (const fps of [60, 90, 120, 50]) expect(play(() => fps, 20).asked).toEqual([]);
  });
  it('lowers the detail within four seconds on a slow device, and within two on a hopeless one', () => {
    const slow = play((d) => (d > 1 ? 36 : 60), 12);
    expect(slow.detail).toBe(1);
    expect(slow.at).toBeLessThan(4000);
    const awful = play((d) => (d > 1 ? 9 : 27), 2.4);
    expect(awful.detail).toBe(1);
    expect(awful.at).toBeLessThan(2100);
  });
  it('puts the detail back when a phone is only saving its battery, and does not ask again', () => {
    const r = play(() => 30, 60);
    expect(r.asked).toEqual(['less', 'back']);
    expect(r.detail).toBe(2);
  });
  it('ignores one bad second', () => {
    const g = new Governor();
    for (const [fps, s] of [[60, 4], [35, 1], [60, 6]] as const) expect(play(() => fps, s, g).asked).toEqual([]);
  });
  it('ignores a pause, a hidden tab or a phone being turned', () => {
    const g = new Governor();
    play(() => 35, 1.9, g);
    expect(g.frame(5000)).toBeNull();
    expect(play(() => 60, 5, g).asked).toEqual([]);
  });
  it('goes down in steps and stops at the bottom', () => {
    expect([stepDown(3, 40), stepDown(3, 12), stepDown(2, 12), stepDown(1, 12), stepDown(0, 12)]).toEqual([2, 1, 1, 0, 0]);
  });
});
