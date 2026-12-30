/** Floating words must never cover the HUD or each other, wherever the fight is. */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { FOE_MOVES, HERO_MOVES } from '../src/data/moves';
import { STYLE } from '../src/sim/rules';
import { CAPTION, COUNTER, FIELD, GO, NUMBER, TOP, ink, meets, settle, type Box } from '../src/view/settle';

const busy = [...TOP, COUNTER, GO];
const inside = (a: Box, b: Box): boolean => a.x >= b.x && a.y >= b.y && a.x + a.w <= b.x + b.w && a.y + a.h <= b.y + b.h;
/** Text width straight from the bitmap font the game ships. */
const measure = (font: string): ((s: string) => number) => {
  const xml = readFileSync(`public/assets/ui/${font}.xml`, 'utf8');
  const adv = new Map([...xml.matchAll(/<char id="(\d+)"[^>]*xadvance="(\d+)"/g)].map((m) => [Number(m[1]), Number(m[2])]));
  return (s) => [...s].reduce((n, c) => n + adv.get(c.codePointAt(0)!)!, 0);
};

describe('floating words', () => {
  it.each([['a caption', 160, 43, CAPTION], ['a damage number', 30, 47, NUMBER]] as const)('%s always finds clear space, anywhere on the street', (_, w, h, pull) => {
    for (let x = -40; x <= 680; x += 8)
      for (let y = 60; y <= 330; y += 6) {
        const at = settle({ x: x - w / 2, y: y - h, w, h }, busy, FIELD, pull);
        expect(inside(at, FIELD), `${x},${y}`).toBe(true);
        for (const b of busy) expect(meets(at, b), `${x},${y}`).toBe(false);
      }
  });
  it('stays exactly where it was asked to be when nothing is in the way', () => {
    const want = { x: 200, y: 160, w: 160, h: 43 };
    expect(settle(want, busy, FIELD, CAPTION)).toEqual(want);
  });
  it('fans out a burst of critical hits instead of stacking them', () => {
    const up: Box[] = [];
    for (let i = 0; i < 6; i++) up.push(settle({ x: 545, y: 160, w: 30, h: 47 }, [...busy, ...up], FIELD, NUMBER));
    for (const [i, a] of up.entries()) for (const b of [...busy, ...up.slice(i + 1)]) expect(meets(a, b)).toBe(false);
    for (const a of up) expect(Math.hypot(a.x - 545, a.y - 160)).toBeLessThan(150);
  });
  it('gives up gracefully when the whole screen is taken', () => {
    expect(inside(settle({ x: 900, y: -50, w: 60, h: 40 }, [{ x: 0, y: 0, w: 640, h: 360 }], FIELD, CAPTION), FIELD)).toBe(true);
  });
});

describe('the combo counter', () => {
  const small = measure('f18');
  const big = measure('f27');
  const room = 630 - COUNTER.x;
  const moves = [...Object.values(HERO_MOVES), ...Object.values(FOE_MOVES)];
  it('has room for every move name and every martial art', () => {
    const names = moves.flatMap((m) => [m.label, m.art]).filter((s): s is string => !!s);
    expect(names.length).toBeGreaterThan(20);
    for (const s of [...names, 'Empty gun', 'Close-range finish', 'Spin throw', 'Double tap', 'Gun-fu', 'Judo']) expect(small(s), s).toBeLessThanOrEqual(room);
  });
  it('never lets one line touch the next, even at full pop', () => {
    const line = (font: string, x: number, y: number, h: number, w: number, scaleY = 1, originY = 0) => ink({ text: '', font, x, y, originX: 1, originY, displayWidth: w * scaleY, displayHeight: h * scaleY, scaleY });
    const stack = [line('f41', 597, 66, 42, 59, 1.22), line('f27', 630, 122, 27, 90, 1.18, 0.5), line('f18', 630, 133, 20, 82), line('f18', 630, 149, 20, 137)];
    for (const [i, a] of stack.entries()) for (const b of stack.slice(i + 1)) expect(meets(a, b), `${i}`).toBe(false);
    for (const a of stack) expect(inside(a, COUNTER)).toBe(true);
  });
  it('has room for every style rank, even while it is popping', () => {
    for (const s of STYLE) expect(big(s) * 1.18, s).toBeLessThanOrEqual(room);
  });
});
