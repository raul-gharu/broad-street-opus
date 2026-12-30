/** The shape of a baked sheet's layout file, and the one rule for reading it. No Phaser, so tests can check the art against the simulation. */
export interface FrameMeta { x: number; y: number; w: number; h: number; px: number; py: number; mx?: number; my?: number }
export interface AnimMeta { total: number; at: number[]; frames: string[]; loop: boolean; arcs?: Record<string, string> }
export interface SheetData { name: string; frames: Record<string, FrameMeta>; anims?: Record<string, AnimMeta> }

/** Which drawing shows at a given tick. */
export function frameIndex(a: AnimMeta, tick: number): number {
  let t = Math.floor(tick);
  t = a.loop ? ((t % a.total) + a.total) % a.total : Math.min(t, a.total);
  let i = 0;
  while (i + 1 < a.at.length && a.at[i + 1]! <= t) i++;
  return i;
}
