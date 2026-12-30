import type { BossKind, FoeKind, PickupKind, PropKind } from '../sim/types';

export interface Spawn {
  kind: FoeKind;
  /** which side of the screen it walks in from */
  from: 'L' | 'R';
  /** ticks after the wave starts */
  at: number;
  /** 0 = back of the pavement, 1 = front kerb */
  lane: number;
}
export interface Wave {
  spawns: Spawn[];
  /** the next wave starts when this many or fewer are left standing */
  next?: number;
}
export interface Zone {
  /** where the camera locks */
  cam: number;
  name: string;
  waves: Wave[];
  gun?: boolean;
  boss?: BossKind;
}
export interface StageDef {
  id: 'park' | 'bullring' | 'digbeth';
  number: 1 | 2 | 3;
  name: string;
  time: string;
  length: number;
  boss: BossKind;
  bossName: string;
  bossTag: string;
  /** seconds for a top time grade */
  par: number;
  zones: Zone[];
  props: { kind: PropKind; x: number; lane: number; drop?: PickupKind }[];
  pickups: { kind: PickupKind; x: number; lane: number }[];
}

const s = (kind: FoeKind, from: 'L' | 'R', at: number, lane: number): Spawn => ({ kind, from, at, lane });

export const STAGES: StageDef[] = [
  {
    id: 'park', number: 1, name: 'Handsworth Park', time: 'Late golden hour', length: 3480, boss: 'anvil', bossName: 'Anvil', bossTag: 'The Bandstand Bull', par: 210,
    zones: [
      { cam: 120, name: 'Grove Lane gates', waves: [{ spawns: [s('brawler', 'R', 0, 0.5), s('brawler', 'R', 50, 0.2)] }, { spawns: [s('striker', 'R', 0, 0.6), s('brawler', 'L', 40, 0.4)] }] },
      { cam: 780, name: 'Fountain canopy', waves: [{ spawns: [s('striker', 'R', 0, 0.3), s('striker', 'L', 30, 0.7)], next: 1 }, { spawns: [s('brawler', 'R', 0, 0.5), s('brawler', 'L', 50, 0.3), s('striker', 'R', 100, 0.8)] }] },
      { cam: 1440, name: 'Broad Walk', waves: [{ spawns: [s('thug', 'R', 0, 0.5), s('brawler', 'R', 60, 0.2)], next: 1 }, { spawns: [s('striker', 'L', 0, 0.7), s('brawler', 'R', 30, 0.4), s('striker', 'R', 90, 0.1)] }] },
      { cam: 2100, name: 'Boathouse', gun: true, waves: [{ spawns: [s('gunman', 'R', 0, 0.3), s('gunman', 'R', 50, 0.8)], next: 1 }, { spawns: [s('brawler', 'L', 0, 0.5), s('gunman', 'R', 30, 0.5), s('striker', 'L', 80, 0.2)], next: 1 }, { spawns: [s('gunman', 'R', 0, 0.2), s('gunman', 'L', 40, 0.7), s('thug', 'R', 90, 0.5)] }] },
      { cam: 2840, name: 'The bandstand', boss: 'anvil', waves: [] },
    ],
    props: [
      { kind: 'bench', x: 300, lane: 0.05 }, { kind: 'bin', x: 560, lane: 0.05, drop: 'cash' }, { kind: 'bench', x: 930, lane: 0.05, drop: 'cob' }, { kind: 'bin', x: 1290, lane: 0.08, drop: 'cash' },
      { kind: 'bench', x: 1610, lane: 0.05 }, { kind: 'bin', x: 1880, lane: 0.06, drop: 'pie' }, { kind: 'crate', x: 2250, lane: 0.1, drop: 'ammo' }, { kind: 'crate', x: 2300, lane: 0.16, drop: 'cash' },
      { kind: 'crate', x: 2620, lane: 0.12, drop: 'cob' }, { kind: 'bench', x: 2930, lane: 0.04, drop: 'cob' }, { kind: 'bin', x: 3400, lane: 0.05, drop: 'pie' }, { kind: 'crate', x: 2790, lane: 0.5, drop: 'pie' },
    ],
    pickups: [{ kind: 'gun', x: 2196, lane: 0.55 }],
  },
  {
    id: 'bullring', number: 2, name: 'The Bullring', time: 'Rain-slicked dusk', length: 3480, boss: 'magpie', bossName: 'Magpie', bossTag: 'One for Sorrow', par: 230,
    zones: [
      { cam: 120, name: 'West Mall', waves: [{ spawns: [s('striker', 'R', 0, 0.3), s('brawler', 'R', 40, 0.6), s('brawler', 'L', 80, 0.4)], next: 1 }, { spawns: [s('striker', 'L', 0, 0.8), s('striker', 'R', 20, 0.2), s('brawler', 'R', 70, 0.5)] }] },
      { cam: 780, name: 'Under the SkyPlane', waves: [{ spawns: [s('thug', 'R', 0, 0.4), s('striker', 'L', 40, 0.6)], next: 1 }, { spawns: [s('brawler', 'L', 0, 0.3), s('brawler', 'R', 20, 0.7), s('thug', 'R', 80, 0.5)] }] },
      { cam: 1440, name: 'The upper walk', waves: [{ spawns: [s('striker', 'R', 0, 0.2), s('striker', 'R', 26, 0.8), s('striker', 'L', 60, 0.5)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.3), s('brawler', 'L', 30, 0.6), s('gunman', 'R', 100, 0.5)] }] },
      { cam: 2100, name: 'Nelson\u2019s corner', gun: true, waves: [{ spawns: [s('gunman', 'R', 0, 0.2), s('gunman', 'L', 30, 0.7), s('brawler', 'R', 60, 0.5)], next: 1 }, { spawns: [s('gunman', 'R', 0, 0.8), s('striker', 'L', 30, 0.4), s('gunman', 'R', 70, 0.3)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.5), s('gunman', 'L', 30, 0.2), s('gunman', 'R', 60, 0.7)] }] },
      { cam: 2840, name: 'St Martin\u2019s Square', boss: 'magpie', waves: [] },
    ],
    props: [
      { kind: 'bollard', x: 210, lane: 0.0 }, { kind: 'citybin', x: 640, lane: 0.05, drop: 'cash' }, { kind: 'table', x: 900, lane: 0.12, drop: 'cob' }, { kind: 'table', x: 1040, lane: 0.05, drop: 'cash' },
      { kind: 'bollard', x: 1330, lane: 0.0 }, { kind: 'citybin', x: 1500, lane: 0.04, drop: 'pie' }, { kind: 'table', x: 1760, lane: 0.1 }, { kind: 'market', x: 2210, lane: 0.08, drop: 'ammo' }, { kind: 'market', x: 2270, lane: 0.14, drop: 'cob' },
      { kind: 'market', x: 2660, lane: 0.1, drop: 'cash' }, { kind: 'citybin', x: 2780, lane: 0.3, drop: 'pie' }, { kind: 'bollard', x: 2900, lane: 0.0 }, { kind: 'market', x: 3390, lane: 0.06, drop: 'pie' }, { kind: 'bollard', x: 3440, lane: 0.0 },
    ],
    pickups: [{ kind: 'gun', x: 2196, lane: 0.55 }],
  },
  {
    id: 'digbeth', number: 3, name: 'Digbeth', time: 'Gritty midnight', length: 3480, boss: 'sable', bossName: 'Sable', bossTag: 'Syndicate Lieutenant', par: 240,
    zones: [
      { cam: 120, name: 'Bordesley Viaduct', waves: [{ spawns: [s('brawler', 'R', 0, 0.3), s('brawler', 'R', 30, 0.7), s('striker', 'L', 60, 0.5)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.5), s('striker', 'R', 30, 0.2), s('striker', 'L', 60, 0.8)] }] },
      { cam: 780, name: 'Canal bridge', waves: [{ spawns: [s('thug', 'R', 0, 0.3), s('thug', 'L', 50, 0.6)], next: 1 }, { spawns: [s('striker', 'R', 0, 0.8), s('striker', 'L', 20, 0.2), s('brawler', 'R', 60, 0.5), s('gunman', 'R', 120, 0.4)] }] },
      { cam: 1440, name: 'Floodgate Street', waves: [{ spawns: [s('brawler', 'L', 0, 0.4), s('striker', 'R', 20, 0.7), s('thug', 'R', 70, 0.3)], next: 1 }, { spawns: [s('gunman', 'R', 0, 0.2), s('brawler', 'R', 30, 0.6), s('striker', 'L', 50, 0.8), s('brawler', 'L', 100, 0.3)] }] },
      { cam: 2100, name: 'Gibb Street', gun: true, waves: [{ spawns: [s('gunman', 'R', 0, 0.3), s('gunman', 'R', 24, 0.8), s('gunman', 'L', 70, 0.5)], next: 1 }, { spawns: [s('striker', 'L', 0, 0.6), s('gunman', 'R', 20, 0.2), s('thug', 'R', 60, 0.6)], next: 1 }, { spawns: [s('gunman', 'L', 0, 0.3), s('gunman', 'R', 20, 0.6), s('brawler', 'R', 60, 0.8), s('striker', 'L', 90, 0.2)] }] },
      { cam: 2840, name: 'Custard Factory', boss: 'sable', waves: [] },
    ],
    props: [
      { kind: 'drum', x: 330, lane: 0.05 }, { kind: 'alleybin', x: 600, lane: 0.05, drop: 'cash' }, { kind: 'pallet', x: 880, lane: 0.06, drop: 'cob' }, { kind: 'drum', x: 1300, lane: 0.08, drop: 'cash' },
      { kind: 'brew', x: 1540, lane: 0.05, drop: 'pie' }, { kind: 'alleybin', x: 1850, lane: 0.05, drop: 'cash' }, { kind: 'brew', x: 2190, lane: 0.08, drop: 'ammo' }, { kind: 'pallet', x: 2280, lane: 0.05 },
      { kind: 'drum', x: 2640, lane: 0.1, drop: 'ammo' }, { kind: 'alleybin', x: 2770, lane: 0.4, drop: 'pie' }, { kind: 'brew', x: 2910, lane: 0.05, drop: 'cob' }, { kind: 'drum', x: 3400, lane: 0.05, drop: 'pie' },
    ],
    pickups: [{ kind: 'gun', x: 2196, lane: 0.55 }],
  },
];

export const PROPS: Record<PropKind, { hp: number; hw: number; score: number; stuff: 'wood' | 'metal' | 'mixed' | 'plastic' }> = {
  bench: { hp: 26, hw: 26, score: 50, stuff: 'wood' },
  bin: { hp: 22, hw: 10, score: 50, stuff: 'metal' },
  crate: { hp: 18, hw: 13, score: 50, stuff: 'wood' },
  table: { hp: 18, hw: 24, score: 50, stuff: 'mixed' },
  bollard: { hp: 34, hw: 6, score: 80, stuff: 'metal' },
  citybin: { hp: 24, hw: 10, score: 50, stuff: 'metal' },
  market: { hp: 18, hw: 14, score: 50, stuff: 'wood' },
  drum: { hp: 28, hw: 11, score: 60, stuff: 'metal' },
  pallet: { hp: 16, hw: 20, score: 40, stuff: 'wood' },
  brew: { hp: 16, hw: 14, score: 50, stuff: 'plastic' },
  alleybin: { hp: 28, hw: 13, score: 60, stuff: 'plastic' },
};

export const PICKUPS: Record<PickupKind, { heal?: number; score?: number; label: string }> = {
  pie: { heal: 60, label: 'Balti pie' },
  cob: { heal: 28, label: 'Bacon cob' },
  cash: { score: 500, label: 'Takings' },
  watch: { score: 1500, label: 'Jewellery Quarter watch' },
  gun: { label: 'Sidearm' },
  ammo: { label: 'Magazine' },
};
