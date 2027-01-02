import type { MoveDef } from '../data/moves';
import type { Tier } from './rules';

export type FoeKind = 'brawler' | 'striker' | 'thug' | 'gunman' | 'fiend';
export type BossKind = 'anvil' | 'magpie' | 'sable' | 'gauntlet' | 'tempest' | 'alderman';
export type Kind = 'hero' | FoeKind | BossKind;
export type State =
  | 'idle' | 'walk' | 'run' | 'attack' | 'air' | 'airattack' | 'land' | 'dash'
  | 'hurt' | 'fall' | 'down' | 'getup' | 'dead' | 'clinch' | 'held' | 'throw'
  | 'shoot' | 'gunfu' | 'toss' | 'focus' | 'pickup' | 'win' | 'enter' | 'dazed' | 'act';

export interface Fighter {
  id: number;
  kind: Kind;
  boss: boolean;
  x: number;
  y: number;
  z: number;
  vx: number;
  vy: number;
  vz: number;
  px: number;
  py: number;
  pz: number;
  face: 1 | -1;
  hw: number;
  h: number;
  hp: number;
  max: number;
  state: State;
  /** ticks in the current state */
  t: number;
  anim: string;
  animT: number;
  animRate: number;
  move: MoveDef | null;
  moveId: string;
  /** which targets each hit window has already struck: `${hitIndex}:${targetId}` */
  struck: Set<string>;
  connected: boolean;
  stun: number;
  invuln: number;
  juggle: number;
  hurtFlip: boolean;
  /** white flash ticks, for the view */
  flash: number;
  /** someone thrown is a weapon while this is above zero */
  thrown: number;
  bounced: boolean;
  /** added to the names of his idle and walk once he changes weapon */
  stance: '' | '2';
  /** AI scratchpad */
  ai: Ai;
  remove: boolean;
}

export interface Ai {
  /** for a hero, which player he belongs to; for anyone else, which player he is after */
  who: number;
  think: number;
  goal: 'hold' | 'approach' | 'flank' | 'retreat' | 'circle';
  gx: number;
  gy: number;
  side: 1 | -1;
  cool: number;
  token: boolean;
  aim: number;
  aimY: number;
  phase: number;
  step: number;
  tick: number;
  pattern: string;
  last: string;
  posture: number;
  n: number;
  /** ticks until a boss does the thing he is known for, whatever else is going on */
  due: number;
  tx: number;
  ty: number;
  dir: 1 | -1;
  way: number;
}

export type PropKind =
  | 'bench' | 'bin' | 'crate' | 'table' | 'bollard' | 'citybin' | 'market' | 'drum' | 'pallet' | 'brew' | 'alleybin'
  | 'trolley' | 'wheelie' | 'barrier' | 'fruit' | 'rail' | 'rope' | 'board' | 'keg';
export interface Prop {
  id: number;
  kind: PropKind;
  x: number;
  y: number;
  hp: number;
  max: number;
  /** 0 intact, 1 damaged, 2 wrecked */
  state: 0 | 1 | 2;
  hw: number;
  drop: PickupKind | null;
  shake: number;
}

export type PickupKind = 'pie' | 'cob' | 'cash' | 'watch' | 'gun' | 'ammo';
export interface Pickup {
  id: number;
  kind: PickupKind;
  x: number;
  y: number;
  z: number;
  vx: number;
  vz: number;
  t: number;
  px: number;
  pz: number;
}

export interface Shot {
  id: number;
  kind: 'toss';
  /** the player who threw it */
  who: number;
  x: number;
  y: number;
  z: number;
  px: number;
  vx: number;
  t: number;
}

/**
 * Trouble that is on its way: everything here is announced before it can hurt anyone.
 *   shock   a crack running along one lane, cleared by a jump or a step aside
 *   tile    a roof tile, or `bolt`, lightning, about to land on a marked spot
 *   volley  rifles somewhere up high, firing down one marked lane
 *   tram    the late tram, on the back lanes only
 */
export interface Hazard {
  id: number;
  kind: 'shock' | 'tile' | 'bolt' | 'volley' | 'tram';
  x: number;
  y: number;
  px: number;
  vx: number;
  t: number;
  /** tick it arrives */
  at: number;
  r: number;
  dmg: number;
  struck: Set<number>;
}

export type Ev =
  | { e: 'hit'; x: number; y: number; z: number; dir: number; weight: string; crit: boolean; ko: boolean; dmg: number; sfx: string; onHero: boolean; id: number; boss: boolean; move: string }
  | { e: 'block'; x: number; y: number; z: number; dir: number; id: number }
  | { e: 'swing'; id: number; move: string; heavy: boolean; hero: boolean; kind: Kind }
  | { e: 'move'; label: string; art: string }
  | { e: 'tell'; id: number; x: number; y: number; z: number; heavy: boolean }
  | { e: 'jump' | 'land' | 'dash' | 'bodyfall' | 'step'; id: number; x: number; y: number; heavy: boolean }
  | { e: 'perfect'; x: number; y: number }
  | { e: 'ko'; id: number; x: number; y: number; kind: Kind; boss: boolean }
  | { e: 'clinch' | 'throw'; x: number; y: number }
  | { e: 'shot'; x: number; y: number; z: number; tx: number; hero: boolean; dir: number }
  | { e: 'aim'; id: number; x: number; y: number; z: number; ticks: number }
  | { e: 'empty' | 'toss'; x: number; y: number }
  | { e: 'prop'; id: number; x: number; y: number; kind: PropKind; broke: boolean; dir: number }
  | { e: 'drop' | 'pickup'; id: number; x: number; y: number; kind: PickupKind; value: number }
  | { e: 'focus'; on: boolean; x: number; y: number }
  | { e: 'focusready' }
  | { e: 'tier'; tier: Tier }
  | { e: 'rank'; rank: number }
  | { e: 'wave'; zone: number; wave: number; gun: boolean }
  | { e: 'go' }
  | { e: 'zoneclear'; zone: number }
  | { e: 'bossintro'; kind: BossKind; id: number }
  | { e: 'bossstart'; kind: BossKind }
  | { e: 'bossphase'; kind: BossKind; turn: number; x: number; y: number }
  | { e: 'slam'; x: number; y: number; r: number }
  | { e: 'charge'; id: number; x: number; y: number; dir: number }
  | { e: 'crash'; x: number; y: number }
  | { e: 'mark'; x: number; y: number; r: number; ticks: number }
  | { e: 'lane'; x0: number; x1: number; y: number; ticks: number }
  | { e: 'counter'; id: number; x: number; y: number; on: boolean }
  | { e: 'ghost'; id: number }
  | { e: 'shake'; amount: number }
  | { e: 'crack'; x: number; y: number; dir: number }
  | { e: 'tile' | 'bolt'; x: number; y: number }
  | { e: 'seize'; on: boolean; x: number; y: number }
  | { e: 'guard'; id: number; x: number; y: number }
  | { e: 'pull'; x: number; y: number }
  | { e: 'power'; on: boolean }
  | { e: 'draw'; x: number; y: number }
  | { e: 'tram'; y: number; dir: number; stage: 'bell' | 'pass' }
  | { e: 'scream'; id: number; x: number; y: number }
  | { e: 'talk'; kind: BossKind }
  | { e: 'herodown'; x: number; y: number }
  | { e: 'revive' }
  | { e: 'clear' };
