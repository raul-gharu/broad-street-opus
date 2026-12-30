/** Every combat rule that has a number in it, as pure functions. Nothing here knows about Phaser, time or input. */

export const TICK = 1000 / 60;
export const ms = (ticks: number): number => ticks * TICK;

// ------------------------------------------------------------------ hit volumes and lanes
export interface Volume {
  /** reach in front of the attacker, in px */
  x0: number;
  x1: number;
  /** height band above the attacker's feet */
  z0: number;
  z1: number;
  /** how far up or down the street the blow still connects */
  lane: number;
}
export interface Bodyish {
  x: number;
  y: number;
  z: number;
  hw: number;
  h: number;
}

export const sameLane = (ya: number, yb: number, tolerance: number): boolean => Math.abs(ya - yb) <= tolerance;

export function connects(a: { x: number; y: number; z: number; face: number }, v: Volume, t: Bodyish): boolean {
  if (!sameLane(a.y, t.y, v.lane)) return false;
  const lo = a.face > 0 ? a.x + v.x0 : a.x - v.x1;
  const hi = a.face > 0 ? a.x + v.x1 : a.x - v.x0;
  if (hi < t.x - t.hw || lo > t.x + t.hw) return false;
  const z0 = a.z + v.z0;
  const z1 = a.z + v.z1;
  return z1 >= t.z && z0 <= t.z + t.h;
}

// ------------------------------------------------------------------ Focus
export const FOCUS = {
  max: 100,
  ticks: 420, // seven seconds
  damage: 1.35,
  crit: 0.25,
  speed: 1.2,
} as const;

/** A strike feeds the gauge; a streak feeds it faster, up to double. */
export function focusGain(heavy: boolean, combo: number): number {
  const base = heavy ? 3.4 : 2.0;
  return base * (1 + Math.min(combo, 20) / 20);
}
export const clampFocus = (v: number): number => Math.max(0, Math.min(FOCUS.max, v));

// ------------------------------------------------------------------ damage
export const CRIT_BASE = 0.06;
export const CRIT_MULT = 1.75;
export const critChance = (focus: boolean, primed: boolean): number => (primed ? 1 : CRIT_BASE + (focus ? FOCUS.crit : 0));

export function damage(base: number, o: { focus?: boolean; crit?: boolean; scale?: number }): number {
  const d = base * (o.focus ? FOCUS.damage : 1) * (o.crit ? CRIT_MULT : 1) * (o.scale ?? 1);
  return Math.max(1, Math.round(d));
}

/** Long juggles pay less and less, so a launch is a bonus and never an infinite. */
export const juggleScale = (hits: number): number => Math.max(0.4, 1 - hits * 0.15);

// ------------------------------------------------------------------ hit-stop, in ticks
export type Weight = 'light' | 'heavy' | 'launch' | 'knock';
export function hitStop(weight: Weight, crit: boolean, ko: boolean): number {
  if (ko) return 8; // 133 ms
  if (crit) return 6; // 100 ms
  return weight === 'light' ? 2 : 3; // 33 or 50 ms
}
export function trauma(weight: Weight, crit: boolean, ko: boolean): number {
  if (ko) return 0.42;
  if (crit) return 0.36;
  return weight === 'light' ? 0.07 : weight === 'heavy' ? 0.2 : 0.3;
}

// ------------------------------------------------------------------ combo and style
export const COMBO_WINDOW = 96;
export const STYLE = ['Scrappy', 'Tidy', 'Solid', 'Yampy', "Bostin'"] as const;
export const STYLE_AT = [0, 18, 40, 66, 90] as const;

export function styleRank(points: number): number {
  let r = 0;
  for (let i = 0; i < STYLE_AT.length; i++) if (points >= STYLE_AT[i]!) r = i;
  return r;
}
/** Variety scores; repeating yourself does not. `recent` holds the last few move names. */
export function styleGain(move: string, recent: readonly string[], heavy: boolean): number {
  const seen = recent.filter((m) => m === move).length;
  return (heavy ? 7 : 4) * [1, 0.55, 0.25, 0.1][Math.min(seen, 3)]!;
}
export const scoreMult = (rank: number): number => 1 + rank * 0.25;

// ------------------------------------------------------------------ the suit
export const TIER_AT = [0, 24, 70, 128] as const;
export type Tier = 0 | 1 | 2 | 3;
export function suitTier(gore: number): Tier {
  let t: Tier = 0;
  for (let i = 1; i < 4; i++) if (gore >= TIER_AT[i]!) t = i as Tier;
  return t;
}
/** Landing blows marks the suit a little; taking them marks it a lot. */
export const goreDealt = (dmg: number, ko: boolean): number => dmg * 0.028 + (ko ? 1.6 : 0);
export const goreTaken = (dmg: number): number => dmg * 0.42;

// ------------------------------------------------------------------ input buffer
export type Button = 'light' | 'heavy' | 'jump' | 'dash' | 'shoot' | 'focus';
export const BUTTONS: readonly Button[] = ['light', 'heavy', 'jump', 'dash', 'shoot', 'focus'];
export interface Pad {
  x: number;
  y: number;
  light: boolean;
  heavy: boolean;
  jump: boolean;
  dash: boolean;
  shoot: boolean;
  focus: boolean;
}
export const emptyPad = (): Pad => ({ x: 0, y: 0, light: false, heavy: false, jump: false, dash: false, shoot: false, focus: false });

export const BUFFER = 9; // 150 ms: early presses still count

/** Remembers presses for a moment, so a button pressed late in one move starts the next. */
export class InputBuffer {
  private held: Record<Button, boolean> = { light: false, heavy: false, jump: false, dash: false, shoot: false, focus: false };
  private left: Record<Button, number> = { light: 0, heavy: 0, jump: 0, dash: 0, shoot: 0, focus: 0 };
  /** Call once per simulated tick. `frozen` keeps presses alive through hit-stop. */
  feed(pad: Pad, frozen = false): void {
    for (const b of BUTTONS) {
      if (pad[b] && !this.held[b]) this.left[b] = BUFFER;
      else if (!frozen && this.left[b] > 0) this.left[b]--;
      this.held[b] = pad[b];
    }
  }
  has(b: Button): boolean {
    return this.left[b] > 0;
  }
  take(b: Button): boolean {
    if (this.left[b] <= 0) return false;
    this.left[b] = 0;
    return true;
  }
  isHeld(b: Button): boolean {
    return this.held[b];
  }
  clear(): void {
    for (const b of BUTTONS) this.left[b] = 0;
  }
}

// ------------------------------------------------------------------ results
export interface Tally {
  score: number;
  bestCombo: number;
  damageTaken: number;
  continues: number;
  ticks: number;
  par: number;
}
export const GRADES = ['D', 'C', 'B', 'A', 'S'] as const;
export function grade(t: Tally): (typeof GRADES)[number] {
  let p = 0;
  p += t.bestCombo >= 40 ? 3 : t.bestCombo >= 25 ? 2 : t.bestCombo >= 12 ? 1 : 0;
  p += t.damageTaken <= 60 ? 3 : t.damageTaken <= 140 ? 2 : t.damageTaken <= 240 ? 1 : 0;
  p += t.ticks <= t.par ? 2 : t.ticks <= t.par * 1.35 ? 1 : 0;
  p -= t.continues * 2;
  return GRADES[p >= 7 ? 4 : p >= 5 ? 3 : p >= 3 ? 2 : p >= 1 ? 1 : 0]!;
}
