/** Frame data. Ticks are 60ths of a second and match the drawings baked by tools/sprites/moves.py. */
import type { Volume, Weight } from '../sim/rules';

export type Discipline = 'Kickboxing' | 'Muay Thai' | 'Taekwondo' | 'Gun-fu' | 'Judo';
export interface HitDef extends Volume {
  /** first and last active tick */
  from: number;
  to: number;
  dmg: number;
  weight: Weight;
  push: number;
  /** ticks the target reels for */
  stun: number;
  /** launch speed for launch and knock */
  up?: number;
  sfx: 'punch' | 'kick' | 'elbow' | 'knee' | 'bat' | 'baton' | 'slam' | 'whip' | 'blade';
}
export interface MoveDef {
  anim: string;
  total: number;
  label?: string;
  art?: Discipline;
  hits: HitDef[];
  /** forward travel: [from tick, to tick, px] */
  step?: [number, number, number];
  /** earliest tick the next move in a chain may start */
  cancel?: number;
  next?: { light?: string; heavy?: string };
  /** tick the wind-up is announced to the player */
  tell?: number;
  /** ticks during which light blows do not interrupt */
  armour?: [number, number];
  heavy?: boolean;
}

const H = (from: number, to: number, dmg: number, weight: Weight, x1: number, o: Partial<HitDef> = {}): HitDef => ({
  from, to, dmg, weight, x0: -6, x1, z0: 40, z1: 84, lane: 13, push: weight === 'light' ? 2.2 : 3.6, stun: weight === 'light' ? 19 : 27, sfx: 'punch', ...o,
});

export const HERO_MOVES: Record<string, MoveDef> = {
  // Kickboxing
  jab: { anim: 'jab', total: 15, label: 'Jab', art: 'Kickboxing', hits: [H(4, 6, 6, 'light', 56, { push: 1.6 })], step: [1, 5, 7], cancel: 8, next: { light: 'cross', heavy: 'lowkick' } },
  cross: { anim: 'cross', total: 17, label: 'Cross', art: 'Kickboxing', hits: [H(5, 7, 8, 'light', 60, { push: 1.8 })], step: [2, 6, 9], cancel: 9, next: { light: 'hook', heavy: 'elbow' } },
  hook: { anim: 'hook', total: 20, label: 'Hook', art: 'Kickboxing', hits: [H(6, 9, 10, 'light', 50, { lane: 16, push: 1.8, stun: 23 })], step: [2, 7, 9], cancel: 12, next: { light: 'uppercut', heavy: 'spinkick' } },
  uppercut: { anim: 'uppercut', total: 34, label: 'Uppercut', art: 'Kickboxing', heavy: true, hits: [H(8, 12, 14, 'launch', 46, { z0: 20, z1: 110, up: 6.3, push: 1.1 })], step: [5, 10, 12], cancel: 15 },
  // Muay Thai
  elbow: { anim: 'elbow', total: 30, label: 'Stepping elbow', art: 'Muay Thai', heavy: true, hits: [H(8, 12, 19, 'heavy', 46, { sfx: 'elbow', push: 4.2, stun: 38 })], step: [4, 10, 20], cancel: 17, next: { light: 'jab', heavy: 'roundhouse' } },
  lowkick: { anim: 'lowkick', total: 26, label: 'Low kick', art: 'Muay Thai', heavy: true, hits: [H(7, 11, 12, 'heavy', 54, { z0: 4, z1: 46, lane: 17, push: 1.6, stun: 32, sfx: 'kick' })], step: [3, 8, 6], cancel: 14, next: { light: 'cross', heavy: 'roundhouse' } },
  flyknee: { anim: 'flyknee', total: 32, label: 'Flying knee', art: 'Muay Thai', heavy: true, hits: [H(8, 19, 18, 'knock', 38, { sfx: 'knee', up: 3.8, push: 4.0 })], step: [5, 20, 62], cancel: 25 },
  knee: { anim: 'knee', total: 22, label: 'Clinch knee', art: 'Muay Thai', heavy: true, hits: [], cancel: 13 },
  // Taekwondo
  roundhouse: { anim: 'roundhouse', total: 36, label: 'Roundhouse', art: 'Taekwondo', heavy: true, hits: [H(10, 14, 17, 'heavy', 62, { z0: 48, z1: 100, lane: 17, sfx: 'kick', push: 4.4, stun: 32 })], step: [4, 10, 10], cancel: 18, next: { heavy: 'spinkick', light: 'cross' } },
  spinkick: { anim: 'spinkick', total: 42, label: 'Spinning back kick', art: 'Taekwondo', heavy: true, hits: [H(15, 20, 23, 'knock', 66, { lane: 18, sfx: 'kick', up: 3.4, push: 5.4 })], step: [8, 16, 16], cancel: 30 },
  airkick: { anim: 'airkick', total: 30, label: 'Flying side kick', art: 'Taekwondo', heavy: true, hits: [H(4, 60, 16, 'knock', 60, { z0: 20, z1: 76, lane: 16, sfx: 'kick', up: 3.2, push: 4.6 })] },
  airfist: { anim: 'airfist', total: 30, label: 'Diving punch', art: 'Kickboxing', hits: [H(4, 60, 11, 'heavy', 48, { z0: -10, z1: 70, lane: 15, push: 1.4, stun: 32 })] },
  // Guns
  shoot: { anim: 'shoot', total: 16, label: 'Double tap', art: 'Gun-fu', hits: [], cancel: 10 },
  gunfu: { anim: 'gunfu', total: 50, label: 'Close-range finish', art: 'Gun-fu', heavy: true, hits: [] },
  toss: { anim: 'toss', total: 20, label: 'Empty gun', art: 'Gun-fu', hits: [] },
  throw: { anim: 'throw', total: 40, label: 'Spin throw', art: 'Judo', heavy: true, hits: [] },
};

export const FOE_MOVES: Record<string, MoveDef> = {
  'brawler.jab': { anim: 'jab', total: 34, hits: [H(17, 20, 6, 'light', 50)], tell: 4, step: [12, 18, 8] },
  'brawler.swing': { anim: 'swing', total: 58, hits: [H(28, 32, 13, 'knock', 52, { up: 2.8, push: 3.4, lane: 14 })], tell: 6, step: [24, 31, 20], heavy: true },
  'striker.jab': { anim: 'jab', total: 40, hits: [H(12, 14, 4, 'light', 52), H(22, 25, 6, 'light', 54)], tell: 2, step: [8, 24, 16] },
  'striker.frontkick': { anim: 'frontkick', total: 44, hits: [H(21, 25, 9, 'heavy', 56, { sfx: 'kick' })], tell: 5, step: [18, 23, 14] },
  'striker.jumpkick': { anim: 'jumpkick', total: 60, hits: [H(26, 42, 11, 'knock', 54, { sfx: 'kick', z0: 24, z1: 76, up: 3.0 })], tell: 6, step: [22, 44, 118], heavy: true },
  'thug.swing': { anim: 'swing', total: 60, hits: [H(29, 34, 14, 'knock', 72, { sfx: 'bat', lane: 17, up: 3.0, push: 4.0 })], tell: 5, step: [26, 32, 14], armour: [8, 34], heavy: true },
  'thug.smash': { anim: 'smash', total: 74, hits: [H(34, 38, 19, 'knock', 78, { sfx: 'bat', z0: 0, z1: 100, lane: 11, up: 3.6, push: 2.6 })], tell: 6, step: [31, 36, 16], armour: [8, 38], heavy: true },
  'gunman.whip': { anim: 'whip', total: 46, hits: [H(23, 26, 9, 'heavy', 50, { sfx: 'whip' })], tell: 5, step: [20, 25, 14] },
  // the erratic ones: plenty of blows with very little behind them
  'fiend.flail': { anim: 'flail', total: 56, hits: [H(16, 19, 3, 'light', 50, { lane: 14 }), H(25, 28, 3, 'light', 50, { lane: 14 }), H(34, 38, 5, 'heavy', 52, { lane: 14, push: 2.6 })], tell: 3, step: [12, 36, 34] },
  'fiend.lunge': { anim: 'lunge', total: 72, hits: [H(24, 40, 9, 'knock', 44, { z0: 10, z1: 70, up: 2.6, push: 3.2, sfx: 'slam' })], tell: 6, step: [22, 44, 112], heavy: true },
  'fiend.headbutt': { anim: 'headbutt', total: 44, hits: [H(20, 23, 8, 'heavy', 42, { sfx: 'elbow', push: 2.8 })], tell: 4, step: [17, 22, 16] },
  'fiend.scream': { anim: 'scream', total: 60, hits: [] },
  // Anvil
  'anvil.backhand': { anim: 'backhand', total: 60, hits: [H(30, 35, 13, 'heavy', 84, { z1: 112, lane: 17, push: 4.6, sfx: 'elbow' })], tell: 5, step: [27, 33, 14], armour: [0, 60], heavy: true },
  'anvil.haymaker': { anim: 'haymaker', total: 62, hits: [H(30, 35, 19, 'knock', 82, { z1: 112, lane: 18, up: 3.6, push: 5.2, sfx: 'elbow' })], tell: 5, step: [27, 34, 26], armour: [0, 62], heavy: true },
  // Magpie
  'magpie.twin': { anim: 'twin', total: 46, hits: [H(19, 22, 8, 'light', 76, { sfx: 'baton', lane: 14 }), H(29, 33, 10, 'heavy', 76, { sfx: 'baton', lane: 14 })], tell: 4, step: [16, 31, 30] },
  'magpie.cross': { anim: 'cross', total: 64, hits: [H(34, 40, 19, 'knock', 78, { z0: 0, z1: 100, sfx: 'baton', lane: 20, up: 3.4, push: 5.0 })], tell: 4, step: [32, 38, 44], heavy: true },
  'magpie.riposte': { anim: 'riposte', total: 40, hits: [H(4, 13, 13, 'knock', 80, { sfx: 'baton', lane: 22, up: 3.2, push: 5.0 })], step: [2, 10, 34], heavy: true },
  // Sable
  'sable.string': { anim: 'string', total: 84, hits: [H(14, 17, 7, 'light', 60), H(28, 32, 11, 'heavy', 48, { sfx: 'elbow', push: 1.6 }), H(52, 58, 16, 'knock', 68, { sfx: 'kick', lane: 17, up: 3.2, push: 5.0 })], tell: 3, step: [10, 54, 58] },
  // Gauntlet
  'gauntlet.backfist': { anim: 'backfist', total: 56, hits: [H(26, 31, 15, 'knock', 80, { z1: 108, lane: 17, up: 3.0, push: 4.6, sfx: 'slam' })], tell: 4, step: [22, 29, 22], armour: [0, 56], heavy: true },
  'gauntlet.hammer': { anim: 'hammer', total: 78, hits: [H(36, 40, 20, 'knock', 66, { z0: 0, z1: 110, lane: 16, up: 4.0, push: 3.0, sfx: 'slam' })], tell: 5, step: [33, 38, 18], armour: [0, 78], heavy: true },
  // Tempest
  'tempest.combo': { anim: 'combo', total: 80, hits: [H(14, 18, 8, 'light', 64, { z0: 44, z1: 100, sfx: 'kick', lane: 15 }), H(30, 35, 10, 'heavy', 66, { sfx: 'kick', lane: 15, push: 2.0 }), H(50, 57, 15, 'knock', 70, { z0: 34, z1: 110, sfx: 'kick', lane: 18, up: 3.4, push: 5.0 })], tell: 3, step: [8, 54, 72] },
  'tempest.sweep': { anim: 'sweep', total: 52, hits: [H(22, 28, 12, 'knock', 66, { z0: 0, z1: 16, sfx: 'kick', lane: 20, up: 2.8, push: 2.0 })], tell: 4, step: [18, 25, 16], heavy: true },
  'tempest.axe': { anim: 'axe', total: 40, hits: [H(28, 34, 16, 'knock', 58, { z0: 0, z1: 110, sfx: 'kick', lane: 14, up: 2.6, push: 2.4 })], tell: 2, step: [5, 28, 60], heavy: true },
  // The Alderman: a cane, and then what was inside it
  'alderman.strike': { anim: 'strike', total: 54, hits: [H(16, 20, 9, 'light', 78, { sfx: 'baton' }), H(31, 36, 12, 'heavy', 80, { sfx: 'baton', lane: 15, push: 4.0 })], tell: 3, step: [13, 34, 34] },
  'alderman.thrust': { anim: 'thrust', total: 62, hits: [H(31, 37, 17, 'knock', 98, { z0: 44, z1: 84, sfx: 'baton', lane: 10, up: 3.0, push: 5.4 })], tell: 5, step: [28, 34, 36], heavy: true },
  'alderman.riposte': { anim: 'riposte', total: 40, hits: [H(4, 14, 13, 'knock', 88, { sfx: 'baton', lane: 20, up: 3.0, push: 5.0 })], step: [2, 11, 36], heavy: true },
  'alderman.slash': { anim: 'slash', total: 60, hits: [H(28, 33, 17, 'knock', 86, { z0: 10, z1: 104, sfx: 'blade', lane: 20, up: 3.2, push: 4.6 })], tell: 5, step: [24, 31, 32], heavy: true },
  'alderman.flurry': { anim: 'flurry', total: 88, hits: [H(19, 23, 8, 'light', 82, { sfx: 'blade', lane: 15 }), H(34, 39, 10, 'heavy', 84, { sfx: 'blade', lane: 16, push: 2.2 }), H(58, 63, 18, 'knock', 82, { z0: 0, z1: 112, sfx: 'blade', lane: 18, up: 3.8, push: 4.6 })], tell: 4, step: [14, 60, 78] },
  'sable.whip': { anim: 'whip', total: 44, hits: [H(21, 25, 11, 'heavy', 54, { sfx: 'whip' })], tell: 4, step: [18, 23, 20] },
};
