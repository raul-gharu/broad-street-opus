/**
 * Two busy thumbs look like a pinch to a phone, and quick taps look like a double tap. This tells the browser they are
 * neither. It never traps anyone: if the page is already zoomed in, every gesture is let through so it can be zoomed out.
 */
import { calls, type Spot } from './gestures';

const ZOOMED = 1.02;
export const zoomed = (): boolean => (window.visualViewport?.scale ?? 1) > ZOOMED;

const stop = (e: Event): void => {
  if (e.cancelable && !zoomed()) e.preventDefault();
};
const spot = (t: EventTarget | null): Spot => {
  const el = t instanceof Element ? t : null;
  if (el?.closest('button, input, a, label')) return 'control';
  const sheet = el?.closest<HTMLElement>('.menus.modal');
  return sheet ? (sheet.scrollHeight > sheet.clientHeight + 1 ? 'scroller' : 'sheet') : 'game';
};

/** Asking for the same viewport again makes the browser drop back to life size. */
function unzoom(): void {
  const m = document.querySelector<HTMLMetaElement>('meta[name=viewport]');
  if (!m) return;
  const was = m.content;
  m.content = was.replace('initial-scale=1', 'initial-scale=1.001');
  requestAnimationFrame(() => (m.content = was));
}

export function guard(onChange: () => void): void {
  const opts = { passive: false } as const;
  // Safari's own pinch events. An iPhone listens to these even when it ignores the viewport tag.
  for (const n of ['gesturestart', 'gesturechange', 'gestureend', 'dblclick']) document.addEventListener(n, stop, opts);
  let last = 0;
  document.addEventListener('touchstart', (e) => calls('start', spot(e.target), e.touches.length, 0) && stop(e), opts);
  document.addEventListener('touchmove', (e) => calls('move', spot(e.target), e.touches.length, 0) && stop(e), opts);
  document.addEventListener('touchend', (e) => {
    const gap = e.timeStamp - last;
    last = e.timeStamp;
    if (calls('end', spot(e.target), e.touches.length, gap)) stop(e);
  }, opts);
  document.addEventListener('contextmenu', (e) => spot(e.target) !== 'control' && e.preventDefault());

  let was = false;
  window.visualViewport?.addEventListener('resize', () => {
    const now = zoomed();
    if (now === was) return;
    was = now;
    document.documentElement.dataset.zoomed = String(now);
    if (now) unzoom();
    onChange();
  });
}
