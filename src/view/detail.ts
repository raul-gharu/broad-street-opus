/** How finely the 640x360 grid is drawn on this device. Kept apart from the rest because the Roblox version answers these questions its own way. */
import type Phaser from 'phaser';

export const W = 640;
export const H = 360;

/** True where the haze over the far end of a street is already in its pictures. */
export const HAZED = false as boolean;

/** How long blood stays on the ground, in ticks. 0 is for as long as the street lasts. */
export const STAIN = 0 as number;

/** Set by `?px=` in the address, for tests and for anyone who wants to choose. */
export const FIXED = Number(new URLSearchParams(location.search).get('px')) || 0;
const KEEP = 'broad-street-opus:detail';

function pickDetail(): number {
  if (FIXED >= 1 && FIXED <= 4) return Math.floor(FIXED);
  try {
    // what this device settled on earlier in the same visit
    const was = sessionStorage.getItem(KEEP);
    if (was !== null && /^[0-3]$/.test(was)) return Number(was);
  } catch {
    /* storage blocked: work it out again */
  }
  const need = (Math.min(window.innerWidth, window.innerHeight * (W / H)) * (window.devicePixelRatio || 1)) / W;
  const phone = window.matchMedia?.('(pointer: coarse)').matches ?? false;
  return Math.max(1, Math.min(phone ? 2 : 3, Math.ceil(need - 0.15)));
}
/** 3, 2 or 1: screen pixels drawn for each grid pixel. 0 also leaves out reflections and half the weather. */
export let DETAIL = pickDetail();
export let PX = Math.max(1, DETAIL);
export const lite = (): boolean => DETAIL === 0;

const ACTIVE = ['Title', 'Stage', 'Hud'];
/** Redraw everything at another level of detail. Nothing on screen moves: only the size of its pixels. */
export function setDetail(game: Phaser.Game, v: number): void {
  DETAIL = Math.max(0, Math.min(4, v));
  PX = Math.max(1, DETAIL);
  try {
    sessionStorage.setItem(KEEP, String(DETAIL));
  } catch {
    /* it will be measured again next time */
  }
  if (game.scale.gameSize.width !== W * PX) game.scale.setGameSize(W * PX, H * PX);
  for (const k of ACTIVE) {
    const s = game.scene.getScene(k);
    if (s && game.scene.isActive(k)) useGrid(s.cameras.main);
  }
}

/** Point a camera at the 640x360 grid. */
export function useGrid(cam: Phaser.Cameras.Scene2D.Camera): void {
  cam.setOrigin(0, 0);
  cam.setZoom(PX);
}
/** Whole device pixels, in grid units. */
export const snap = (v: number): number => Math.round(v * PX) / PX;
