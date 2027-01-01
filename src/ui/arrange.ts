/** Where the picture and the touch controls go for a given window. Pure, so every phone shape can be tested without one. */
export interface Layout {
  /** no controls; controls either side of the picture; or the picture above and the controls beneath it */
  mode: 'plain' | 'sides' | 'below';
  x: number;
  y: number;
  w: number;
  h: number;
  /** width of the strip on each side that the controls may use */
  gutter: number;
  /** where his messages go: over the sky, or off the picture altogether when a phone is held upright */
  note: 'in' | 'over' | 'under';
}

/** With the controls beneath: the row of small buttons under the picture, and the tallest stack of big ones. As in style.css. */
export const ROW = 74;
export const stack = (vw: number): number => 3 * Math.min(74, vw * 0.185) + 80;
/** Room for a message at reading size: two rows above the picture, or three below it. */
export const NOTE = { over: 62, under: 92 };

export function arrange(vw: number, vh: number, controls: boolean): Layout {
  const fit = (w: number, h: number): [number, number] => {
    // whole pixels across, exact 16:9 down, so the picture fills its frame with no sliver left over
    const wide = Math.floor(Math.min(w, (h * 16) / 9));
    return [wide, (wide * 9) / 16];
  };
  if (!controls) {
    const [w, h] = fit(vw, vh);
    // on a tall screen the picture sits high, leaving room for menus beneath it
    const y = vh > vw * 1.1 ? Math.max(0, Math.round((vh - h) * 0.12)) : Math.round((vh - h) / 2);
    return { mode: 'plain', x: Math.round((vw - w) / 2), y, w, h, gutter: 0, note: 'in' };
  }
  if (vh > vw * 0.86) {
    const [w, h] = fit(vw, vh * 0.56);
    const x = Math.round((vw - w) / 2);
    const high = Math.max(0, (vh - h) * 0.1);
    const spare = vh - h - ROW - stack(vw);
    if (spare - high >= NOTE.under) return { mode: 'below', x, y: Math.round(high), w, h, gutter: 0, note: 'under' };
    // a shorter screen, or one with a browser's bars on it: the picture moves down a little and the message sits above it
    if (spare >= NOTE.over) return { mode: 'below', x, y: Math.round(Math.min(spare, 78)), w, h, gutter: 0, note: 'over' };
    return { mode: 'below', x, y: Math.round(Math.max(0, Math.min(high, spare))), w, h, gutter: 0, note: 'in' };
  }
  const gutter = Math.round(Math.max(122, Math.min(190, vw * 0.155)));
  const [w, h] = fit(vw - gutter * 2, vh);
  return { mode: 'sides', x: Math.round((vw - w) / 2), y: Math.round((vh - h) / 2), w, h, gutter: Math.round((vw - w) / 2), note: 'in' };
}
