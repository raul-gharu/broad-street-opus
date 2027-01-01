/** The shape of a backdrop. `sf` is the parallax rate: 0 is fixed sky, 1 moves with the street. */
export interface Piece {
  tex: string;
  /** centre (or left edge for strips) in the layer's own space */
  x: number;
  /** ground line of the piece on screen */
  y: number;
  sf: number;
  flip?: boolean;
  /** paint order within the backdrop */
  z: number;
  alpha?: number;
  tint?: number;
  /** mirrored in the wet ground */
  wet?: number;
  /** repeats to this width */
  strip?: number;
  /** px per second of drift */
  drift?: number;
  /** a lit sign: now and then it stutters, and it dies when the power does */
  neon?: boolean;
}
export interface Glow { x: number; y: number; r: number; color: number; a: number; sf: number; flicker?: number; ry?: number; floor?: boolean }
export interface Scene2 { pieces: Piece[]; glows: Glow[]; fg: Piece[]; load: string[]; wet: boolean; haze: { color: number; a: number }[] }

/** Position for a layer at rate `sf` so the piece stands at screen x `sx` when the camera is at `cam`. */
export const at = (cam: number, sx: number, sf: number): number => sx + cam * sf;
export const seeded = (n: number): number => {
  const v = Math.sin(n * 127.1 + 311.7) * 43758.5453;
  return v - Math.floor(v);
};
