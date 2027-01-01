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
  /** something left out for him when this wave begins */
  gift?: { wave: number; kind: PickupKind; x: number; lane: number };
}
export interface StageDef {
  id: 'park' | 'bullring' | 'digbeth' | 'erdington' | 'ladypool' | 'broad';
  number: 1 | 2 | 3 | 4 | 5 | 6;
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
  /** what the food is called round here */
  menu?: Partial<Record<PickupKind, string>>;
  /** a street with tram rails along the back of it: where trams run, and how many ticks apart */
  trams?: { zones: number[]; first: number; every: number };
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
  {
    id: 'erdington', number: 4, name: 'Erdington', time: 'Fog, twenty past one', length: 3480, boss: 'gauntlet', bossName: 'Gauntlet', bossTag: 'Trial by Combat', par: 255,
    zones: [
      { cam: 120, name: 'Under the flyover', waves: [{ spawns: [s('fiend', 'R', 0, 0.5), s('brawler', 'R', 46, 0.2), s('fiend', 'R', 90, 0.8)], next: 1 }, { spawns: [s('fiend', 'L', 0, 0.3), s('striker', 'R', 24, 0.7), s('fiend', 'R', 70, 0.4), s('brawler', 'L', 110, 0.8)] }] },
      { cam: 780, name: 'Six Ways', waves: [{ spawns: [s('thug', 'R', 0, 0.4), s('fiend', 'L', 40, 0.7), s('fiend', 'R', 70, 0.2), s('striker', 'R', 120, 0.6)], next: 1 }, { spawns: [s('striker', 'R', 0, 0.3), s('brawler', 'L', 30, 0.6), s('fiend', 'R', 70, 0.8), s('fiend', 'L', 110, 0.2)] }] },
      { cam: 1440, name: 'The High Street', waves: [{ spawns: [s('brawler', 'R', 0, 0.3), s('striker', 'L', 24, 0.7), s('gunman', 'R', 80, 0.5), s('striker', 'R', 130, 0.2)], next: 1 }, { spawns: [s('fiend', 'R', 0, 0.2), s('fiend', 'R', 16, 0.5), s('fiend', 'R', 32, 0.8), s('thug', 'L', 110, 0.5)] }] },
      { cam: 2100, name: 'The library', gun: true, waves: [{ spawns: [s('gunman', 'R', 0, 0.3), s('gunman', 'R', 30, 0.8), s('fiend', 'L', 70, 0.5), s('brawler', 'L', 110, 0.3)], next: 1 }, { spawns: [s('gunman', 'L', 0, 0.2), s('gunman', 'R', 20, 0.6), s('fiend', 'R', 60, 0.4), s('fiend', 'L', 90, 0.8)], next: 1 }, { spawns: [s('gunman', 'R', 0, 0.3), s('striker', 'L', 30, 0.6), s('gunman', 'L', 60, 0.8), s('thug', 'R', 90, 0.5)] }] },
      { cam: 2840, name: 'St Barnabas churchyard', boss: 'gauntlet', waves: [] },
    ],
    props: [
      { kind: 'trolley', x: 300, lane: 0.1 }, { kind: 'barrier', x: 560, lane: 0.06, drop: 'cash' }, { kind: 'wheelie', x: 830, lane: 0.04, drop: 'cob' }, { kind: 'wheelie', x: 868, lane: 0.08 },
      { kind: 'barrier', x: 1180, lane: 0.05, drop: 'cash' }, { kind: 'trolley', x: 1430, lane: 0.12, drop: 'cob' }, { kind: 'wheelie', x: 1640, lane: 0.05, drop: 'pie' }, { kind: 'bin', x: 1960, lane: 0.05, drop: 'cash' },
      { kind: 'crate', x: 2250, lane: 0.1, drop: 'ammo' }, { kind: 'bin', x: 2340, lane: 0.05, drop: 'cob' }, { kind: 'trolley', x: 2640, lane: 0.14, drop: 'ammo' }, { kind: 'bench', x: 2800, lane: 0.42, drop: 'pie' },
      { kind: 'bench', x: 2944, lane: 0.03, drop: 'cob' }, { kind: 'bin', x: 3400, lane: 0.05, drop: 'pie' },
    ],
    pickups: [{ kind: 'gun', x: 2196, lane: 0.55 }],
  },
  {
    id: 'ladypool', number: 5, name: 'Ladypool Road', time: 'Neon after the rain', length: 3480, boss: 'tempest', bossName: 'Tempest', bossTag: 'Eye of the Storm', par: 265, menu: { cob: 'Chicken roll', pie: 'Noor\u2019s balti pie' },
    zones: [
      { cam: 120, name: 'The gables', waves: [{ spawns: [s('striker', 'R', 0, 0.3), s('brawler', 'R', 36, 0.7), s('brawler', 'L', 80, 0.4)], next: 1 }, { spawns: [s('striker', 'L', 0, 0.7), s('striker', 'R', 20, 0.3), s('thug', 'R', 80, 0.5)] }] },
      { cam: 780, name: 'The old picture house', waves: [{ spawns: [s('thug', 'R', 0, 0.4), s('striker', 'L', 30, 0.7), s('brawler', 'R', 70, 0.2)], next: 1 }, { spawns: [s('brawler', 'L', 0, 0.3), s('brawler', 'R', 20, 0.7), s('fiend', 'R', 60, 0.5), s('gunman', 'R', 110, 0.3)] }] },
      { cam: 1440, name: 'Sweet corner', waves: [{ spawns: [s('striker', 'R', 0, 0.2), s('striker', 'R', 20, 0.8), s('striker', 'L', 50, 0.5)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.3), s('thug', 'L', 40, 0.7), s('fiend', 'R', 80, 0.5), s('brawler', 'R', 120, 0.2)] }] },
      { cam: 2100, name: 'Noor\u2019s', gun: true, gift: { wave: 1, kind: 'pie', x: 2422, lane: 0.1 }, waves: [{ spawns: [s('gunman', 'R', 0, 0.2), s('gunman', 'R', 30, 0.7), s('brawler', 'L', 60, 0.5)], next: 1 }, { spawns: [s('gunman', 'L', 0, 0.3), s('gunman', 'R', 24, 0.8), s('striker', 'R', 60, 0.5), s('brawler', 'L', 100, 0.6)], next: 1 }, { spawns: [s('gunman', 'R', 0, 0.5), s('thug', 'R', 30, 0.3), s('gunman', 'L', 60, 0.7), s('striker', 'L', 100, 0.4)] }] },
      { cam: 2840, name: 'The school with no tower', boss: 'tempest', waves: [] },
    ],
    props: [
      { kind: 'rail', x: 250, lane: 0.08, drop: 'cash' }, { kind: 'rail', x: 420, lane: 0.05 }, { kind: 'board', x: 640, lane: 0.06, drop: 'cob' }, { kind: 'fruit', x: 950, lane: 0.06, drop: 'cob' },
      { kind: 'fruit', x: 1330, lane: 0.08, drop: 'cash' }, { kind: 'brew', x: 1480, lane: 0.05, drop: 'pie' }, { kind: 'board', x: 1690, lane: 0.05 }, { kind: 'rail', x: 1990, lane: 0.06, drop: 'cash' },
      { kind: 'brew', x: 2260, lane: 0.08, drop: 'ammo' }, { kind: 'board', x: 2330, lane: 0.05 }, { kind: 'fruit', x: 2640, lane: 0.1, drop: 'ammo' }, { kind: 'fruit', x: 2790, lane: 0.44, drop: 'pie' },
      { kind: 'wheelie', x: 2910, lane: 0.04, drop: 'cob' }, { kind: 'wheelie', x: 3410, lane: 0.05, drop: 'pie' },
    ],
    pickups: [{ kind: 'gun', x: 2196, lane: 0.55 }],
  },
  {
    id: 'broad', number: 6, name: 'Broad Street', time: 'The storm, half past three', length: 4180, boss: 'alderman', bossName: 'The Alderman', bossTag: 'He owns the street', par: 345, trams: { zones: [1, 3, 5], first: 380, every: 900 },
    zones: [
      { cam: 120, name: 'Five Ways', waves: [{ spawns: [s('brawler', 'R', 0, 0.3), s('striker', 'R', 24, 0.7), s('fiend', 'L', 60, 0.5), s('brawler', 'L', 110, 0.8)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.5), s('striker', 'L', 30, 0.3), s('brawler', 'R', 70, 0.8), s('fiend', 'R', 110, 0.2)] }] },
      { cam: 780, name: 'The strip', waves: [{ spawns: [s('thug', 'R', 0, 0.6), s('thug', 'L', 30, 0.5), s('fiend', 'R', 70, 0.8), s('striker', 'R', 120, 0.4)], next: 1 }, { spawns: [s('striker', 'R', 0, 0.4), s('striker', 'L', 16, 0.7), s('brawler', 'R', 50, 0.6), s('gunman', 'R', 110, 0.5)], next: 1 }, { spawns: [s('fiend', 'L', 0, 0.3), s('fiend', 'R', 14, 0.8), s('thug', 'R', 60, 0.5), s('brawler', 'L', 100, 0.6)] }] },
      { cam: 1440, name: 'The old chapel', waves: [{ spawns: [s('fiend', 'R', 0, 0.2), s('fiend', 'L', 14, 0.5), s('fiend', 'R', 28, 0.8), s('fiend', 'L', 60, 0.3)], next: 1 }, { spawns: [s('thug', 'L', 0, 0.4), s('thug', 'R', 24, 0.7), s('striker', 'R', 70, 0.2), s('gunman', 'L', 110, 0.6), s('striker', 'L', 160, 0.5)] }] },
      { cam: 2100, name: 'The tram stop', gun: true, waves: [{ spawns: [s('gunman', 'R', 0, 0.4), s('gunman', 'R', 24, 0.8), s('gunman', 'L', 70, 0.6)], next: 1 }, { spawns: [s('gunman', 'L', 0, 0.5), s('gunman', 'R', 20, 0.7), s('thug', 'R', 60, 0.5), s('fiend', 'L', 90, 0.8)], next: 1 }, { spawns: [s('gunman', 'R', 0, 0.4), s('striker', 'L', 20, 0.6), s('gunman', 'L', 50, 0.8), s('thug', 'R', 80, 0.5), s('fiend', 'R', 120, 0.3)] }] },
      { cam: 2800, name: 'Symphony Hall', waves: [{ spawns: [s('brawler', 'R', 0, 0.3), s('brawler', 'L', 16, 0.7), s('striker', 'R', 50, 0.5), s('gunman', 'R', 100, 0.2), s('fiend', 'L', 140, 0.5)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.3), s('thug', 'L', 24, 0.6), s('striker', 'L', 60, 0.8), s('fiend', 'R', 90, 0.5), s('fiend', 'L', 130, 0.2)], next: 1 }, { spawns: [s('thug', 'R', 0, 0.5), s('striker', 'L', 16, 0.3), s('gunman', 'R', 50, 0.7), s('brawler', 'L', 80, 0.5), s('fiend', 'R', 110, 0.2)] }] },
      { cam: 3540, name: 'Centenary Square', boss: 'alderman', waves: [] },
    ],
    props: [
      { kind: 'board', x: 250, lane: 0.3, drop: 'cash' }, { kind: 'keg', x: 560, lane: 0.3, drop: 'cob' }, { kind: 'rope', x: 812, lane: 0.28 }, { kind: 'rope', x: 1128, lane: 0.28, drop: 'cash' }, { kind: 'citybin', x: 1330, lane: 0.28, drop: 'pie' },
      { kind: 'keg', x: 1480, lane: 0.3, drop: 'cob' }, { kind: 'rope', x: 1800, lane: 0.28, drop: 'cash' }, { kind: 'board', x: 2010, lane: 0.3 }, { kind: 'citybin', x: 2260, lane: 0.3, drop: 'ammo' }, { kind: 'citybin', x: 2420, lane: 0.28, drop: 'cob' },
      { kind: 'keg', x: 2660, lane: 0.3, drop: 'ammo' }, { kind: 'bollard', x: 2900, lane: 0.27 }, { kind: 'citybin', x: 3050, lane: 0.28, drop: 'pie' }, { kind: 'bollard', x: 3340, lane: 0.27, drop: 'cash' },
      { kind: 'keg', x: 3490, lane: 0.5, drop: 'pie' }, { kind: 'citybin', x: 3640, lane: 0.3, drop: 'cob' }, { kind: 'citybin', x: 4110, lane: 0.3, drop: 'pie' },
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
  trolley: { hp: 26, hw: 20, score: 60, stuff: 'metal' },
  wheelie: { hp: 26, hw: 12, score: 50, stuff: 'plastic' },
  barrier: { hp: 18, hw: 28, score: 50, stuff: 'plastic' },
  fruit: { hp: 20, hw: 26, score: 60, stuff: 'wood' },
  rail: { hp: 18, hw: 26, score: 60, stuff: 'metal' },
  rope: { hp: 16, hw: 24, score: 60, stuff: 'metal' },
  board: { hp: 14, hw: 12, score: 40, stuff: 'wood' },
  keg: { hp: 32, hw: 22, score: 80, stuff: 'metal' },
};

export const PICKUPS: Record<PickupKind, { heal?: number; score?: number; label: string }> = {
  pie: { heal: 60, label: 'Balti pie' },
  cob: { heal: 28, label: 'Bacon cob' },
  cash: { score: 500, label: 'Takings' },
  watch: { score: 1500, label: 'Jewellery Quarter watch' },
  gun: { label: 'Sidearm' },
  ammo: { label: 'Magazine' },
};
