/** Which touches the page must not act on. Pure, so the rule can be tested without a phone. */
export type Spot =
  /** the picture, the thumb controls and the empty space round them */
  | 'game'
  /** something that needs its tap: a button, a slider, a link */
  | 'control'
  /** a menu that fits on the screen */
  | 'sheet'
  /** a menu taller than the screen, which has to scroll */
  | 'scroller';

/** Taps closer together than this are a double tap to a phone. */
export const DOUBLE = 350;

/** True when the browser's own response (zoom, scroll, magnifier, selection) should be stopped. */
export function calls(what: 'start' | 'move' | 'end', where: Spot, fingers: number, gap: number): boolean {
  // a press on the game: no magnifier, no selection. Pointer events still arrive, so the controls work as before.
  if (what === 'start') return where === 'game';
  // two fingers are never a scroll; one finger may scroll a long menu or drag a slider
  if (what === 'move') return fingers > 1 || where === 'game' || where === 'sheet';
  // a button keeps its tap however fast it is pressed: `touch-action` already stops it zooming
  return where !== 'control' && gap < DOUBLE;
}
