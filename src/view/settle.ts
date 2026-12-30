/** Finds room for floating words on a busy screen. Pure, so every position can be tested without one. */
export interface Box { x: number; y: number; w: number; h: number }
/** How much a pixel of movement counts in each direction: a caption would rather slide, a damage number would rather drop. */
export interface Pull { side: number; up: number; down: number }

export const meets = (a: Box, b: Box): boolean => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

const hold = (v: number, lo: number, hi: number): number => Math.max(lo, Math.min(hi, v));

/** The nearest spot to `want`, inside `area`, that covers none of `taken`. The best answer always touches an edge, so only edges are tried. */
export function settle(want: Box, taken: readonly Box[], area: Box, pull: Pull): Box {
  const xs = [want.x];
  const ys = [want.y];
  for (const b of taken) {
    xs.push(b.x - want.w, b.x + b.w);
    ys.push(b.y - want.h, b.y + b.h);
  }
  const put = (x: number, y: number): Box => ({ x: hold(x, area.x, area.x + area.w - want.w), y: hold(y, area.y, area.y + area.h - want.h), w: want.w, h: want.h });
  let best: Box | null = null;
  let least = Infinity;
  for (const x of xs)
    for (const y of ys) {
      const at = put(x, y);
      const dy = at.y - want.y;
      const cost = Math.abs(at.x - want.x) * pull.side + (dy < 0 ? -dy * pull.up : dy * pull.down);
      if (cost >= least || taken.some((b) => meets(at, b))) continue;
      best = at;
      least = cost;
    }
  return best ?? put(want.x, want.y);
}

/** Rows of each font that actually carry ink, outline included; the rest of the line is air. */
const INK: Record<string, [number, number]> = { f8: [3, 10], f18: [4, 18], f27: [5, 26], f41: [7, 34] };
interface Lettering { text: string; font: string; x: number; y: number; originX: number; originY: number; displayWidth: number; displayHeight: number; scaleY: number }
/** The space a piece of lettering really covers. */
export function ink(t: Lettering): Box & { s: string } {
  const [top, end] = INK[t.font] ?? [0, t.displayHeight / t.scaleY];
  return { s: t.text, x: t.x - t.displayWidth * t.originX, y: t.y - t.displayHeight * t.originY + top * t.scaleY, w: t.displayWidth, h: (end - top) * t.scaleY };
}

/** The corner that belongs to the combo counter: hits, style and the name of the move. */
export const COUNTER: Box = { x: 490, y: 70, w: 150, h: 100 };
export const GO: Box = { x: 496, y: 176, w: 144, h: 54 };
/** Health bars, portraits and the pause buttons. */
export const TOP: readonly Box[] = [{ x: 0, y: 0, w: 250, h: 92 }, { x: 250, y: 0, w: 390, h: 71 }];
export const FIELD: Box = { x: 6, y: 30, w: 628, h: 306 };
export const CAPTION: Pull = { side: 1, up: 1.5, down: 5 };
export const NUMBER: Pull = { side: 1, up: 1.5, down: 1 };
