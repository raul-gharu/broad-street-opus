/** The picture is drawn on a 640x360 grid and rendered at a whole multiple of it, so scrolling is smooth and pixels stay square. */
import type Phaser from 'phaser';

export const W = 640;
export const H = 360;

function pickScale(): number {
  const q = Number(new URLSearchParams(location.search).get('px'));
  if (q >= 1 && q <= 4) return Math.floor(q);
  const need = (Math.min(window.innerWidth, window.innerHeight * (W / H)) * (window.devicePixelRatio || 1)) / W;
  const phone = window.matchMedia?.('(pointer: coarse)').matches ?? false;
  return Math.max(1, Math.min(phone ? 2 : 3, Math.ceil(need - 0.15)));
}
export const PX = pickScale();

/** Point a camera at the 640x360 grid. */
export function useGrid(cam: Phaser.Cameras.Scene2D.Camera): void {
  cam.setOrigin(0, 0);
  cam.setZoom(PX);
}
/** Whole device pixels, in grid units. */
export const snap = (v: number): number => Math.round(v * PX) / PX;
export const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;
export const clamp = (v: number, a: number, b: number): number => Math.max(a, Math.min(b, v));

/** Paint order. Anything standing on the street sorts by its feet. */
export const Z = {
  sky: 0,
  floor: 30,
  wet: 31,
  pool: 32,
  stain: 33,
  mark: 34,
  mirror: 35,
  shadow: 36,
  street: 100, // + y (240..338)
  air: 600,
  haze: 640,
  rain: 650,
  front: 700,
} as const;
