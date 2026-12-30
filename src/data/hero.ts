/** The hero's look is data, so a later customisation screen only has to write a new one of these. */
export interface HeroLook {
  name: string;
  /** sprite sheet and portrait names; the suit tier number is appended */
  sheet: string;
  portrait: string;
  tiers: 4;
  suit: string;
  hair: string;
}
export const HERO_LOOK: HeroLook = {
  name: 'Ellis',
  sheet: 'hero',
  portrait: 'hero',
  tiers: 4,
  suit: 'cream',
  hair: 'slicked back',
};

export const HERO = {
  hp: 120,
  walkX: 2.05,
  walkY: 1.35,
  runX: 3.5,
  hw: 9,
  h: 92,
  jumpV: 6.3,
  gravity: 0.36,
  dashTicks: 18,
  dashSpeed: 6.4,
  /** invulnerable from this tick to this tick of the dash */
  dashSafe: [1, 12] as const,
  dashCool: 12,
  clip: 12,
  shot: 24,
  shotRange: 460,
  shotLane: 10,
  gunfuRange: 46,
  clinchTicks: 110,
  maxKnees: 3,
} as const;
