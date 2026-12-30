import type { Kind } from '../sim/types';

export interface FoeDef {
  hp: number;
  hw: number;
  h: number;
  speed: number;
  speedY: number;
  /** ideal fighting distance */
  near: number;
  /** 0..1: how quickly it commits to an attack */
  nerve: number;
  /** ticks to rest between attacks */
  cool: [number, number];
  score: number;
  gore: number;
  /** attacks it can choose: distance band and base appeal */
  attacks: { move: string; min: number; max: number; lane: number; want: number }[];
  weight: number;
}

export const FOES: Record<Exclude<Kind, 'hero'>, FoeDef> = {
  brawler: {
    hp: 60, hw: 11, h: 92, speed: 1.22, speedY: 0.85, near: 40, nerve: 0.55, cool: [70, 130], score: 200, gore: 1, weight: 1,
    attacks: [{ move: 'brawler.jab', min: 0, max: 50, lane: 11, want: 0.62 }, { move: 'brawler.swing', min: 14, max: 64, lane: 12, want: 0.52 }],
  },
  striker: {
    hp: 44, hw: 9, h: 90, speed: 1.85, speedY: 1.25, near: 46, nerve: 0.7, cool: [56, 104], score: 250, gore: 1, weight: 0.85,
    attacks: [{ move: 'striker.jab', min: 0, max: 52, lane: 11, want: 0.5 }, { move: 'striker.frontkick', min: 22, max: 62, lane: 12, want: 0.55 }, { move: 'striker.jumpkick', min: 96, max: 190, lane: 10, want: 0.72 }],
  },
  thug: {
    hp: 92, hw: 13, h: 100, speed: 1.0, speedY: 0.7, near: 58, nerve: 0.5, cool: [88, 150], score: 350, gore: 1, weight: 1.3,
    attacks: [{ move: 'thug.swing', min: 10, max: 78, lane: 14, want: 0.62 }, { move: 'thug.smash', min: 24, max: 86, lane: 9, want: 0.55 }],
  },
  gunman: {
    hp: 40, hw: 10, h: 94, speed: 1.12, speedY: 0.95, near: 200, nerve: 0.6, cool: [84, 140], score: 300, gore: 1, weight: 1,
    attacks: [{ move: 'gunman.whip', min: 0, max: 48, lane: 11, want: 0.7 }],
  },
  anvil: { hp: 820, hw: 21, h: 118, speed: 1.1, speedY: 0.8, near: 62, nerve: 0.7, cool: [50, 86], score: 5000, gore: 3, weight: 9, attacks: [] },
  magpie: { hp: 720, hw: 11, h: 94, speed: 2.0, speedY: 1.5, near: 74, nerve: 0.85, cool: [36, 66], score: 6500, gore: 3, weight: 4, attacks: [] },
  sable: { hp: 860, hw: 11, h: 96, speed: 1.9, speedY: 1.4, near: 70, nerve: 0.85, cool: [34, 62], score: 8000, gore: 3, weight: 4, attacks: [] },
};

export interface Difficulty {
  name: string;
  /** damage the hero takes */
  hurt: number;
  /** enemy health */
  hp: number;
  /** how many may attack at once */
  tokens: number;
  /** multiplies rest between attacks */
  rest: number;
}
export const DIFFICULTY: Record<'easy' | 'normal' | 'hard', Difficulty> = {
  easy: { name: 'Easy', hurt: 0.6, hp: 0.85, tokens: 1, rest: 1.35 },
  normal: { name: 'Normal', hurt: 1, hp: 1, tokens: 2, rest: 1 },
  hard: { name: 'Hard', hurt: 1.35, hp: 1.15, tokens: 3, rest: 0.75 },
};
export type DifficultyId = keyof typeof DIFFICULTY;
