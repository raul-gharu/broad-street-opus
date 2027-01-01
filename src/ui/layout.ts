/** Places the 16:9 picture and the touch controls so the two never overlap, in any window. */
import { arrange } from './arrange';
import { save } from './save';

export const coarse = (): boolean => window.matchMedia('(pointer: coarse)').matches || (navigator.maxTouchPoints > 0 && !window.matchMedia('(hover: hover)').matches);
export const touchOn = (): boolean => save.settings.touch === 'on' || (save.settings.touch === 'auto' && coarse());

const root = document.documentElement;
let playing = false;
let after: () => void = () => {};

export function relayout(): void {
  // the visible part of the page, at life size whatever the zoom
  const v = window.visualViewport;
  const vw = v ? Math.round(v.width * v.scale) : window.innerWidth;
  const vh = v ? Math.round(v.height * v.scale) : window.innerHeight;
  const l = arrange(vw, vh, playing && touchOn());
  const set = (k: string, v: number): void => root.style.setProperty(k, `${v}px`);
  set('--sx', l.x);
  set('--sy', l.y);
  set('--sw', l.w);
  set('--sh', l.h);
  set('--gutter', l.gutter);
  root.style.setProperty('--u', String(l.w / 640));
  root.dataset.controls = l.mode;
  root.dataset.note = l.note;
  root.dataset.playing = String(playing);
  after();
}
export function setPlaying(v: boolean): void {
  playing = v;
  relayout();
}
export function onLayout(f: () => void): void {
  after = f;
}
window.addEventListener('resize', relayout);
window.visualViewport?.addEventListener('resize', relayout);
window.addEventListener('orientationchange', () => setTimeout(relayout, 120));
