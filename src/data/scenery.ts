/** Where every backdrop piece stands on the first three stages. The other three are in scenery-late.ts. */
import { at, seeded, type Glow, type Piece, type Scene2 } from './place';
import { broad, erdington, ladypool } from './scenery-late';

export type { Glow, Piece, Scene2 } from './place';

function park(): Scene2 {
  const p: Piece[] = [{ tex: 'sky', x: 0, y: 236, sf: 0.06, z: 0, strip: 900 }];
  for (let i = 0; i < 24; i++) p.push({ tex: `tree${1 + (i % 3)}_far`, x: -10 + i * 58 + seeded(i) * 26, y: 188 + seeded(i + 50) * 6, sf: 0.2, z: 2, flip: seeded(i + 9) > 0.5 });
  p.push({ tex: 'water', x: 420, y: 212, sf: 0.35, z: 3, strip: 1300, drift: -5 });
  p.push({ tex: 'island', x: at(1560, 330, 0.35), y: 192, sf: 0.35, z: 4 });
  p.push({ tex: 'island', x: at(2840, 90, 0.35), y: 190, sf: 0.35, z: 4, flip: true });
  p.push({ tex: 'boathouse', x: at(2100, 330, 0.5), y: 206, sf: 0.5, z: 5 });
  for (const [i, x] of [20, 150, 300, 420, 640, 760, 1010, 1130, 1720, 1850, 1960, 2080, 2240].entries()) p.push({ tex: `tree${1 + ((i * 2) % 3)}_mid`, x, y: 214, sf: 0.6, z: 6, flip: i % 2 === 0 });
  p.push({ tex: 'lawn', x: 0, y: 240, sf: 1, z: 8, strip: 3480 });
  for (const [i, x] of [745, 1395, 1690, 2015, 2700, 2905, 3425].entries()) p.push({ tex: `tree${1 + ((i + 1) % 3)}`, x, y: 232, sf: 1, z: 9, flip: i % 2 === 1 });
  p.push({ tex: 'railing', x: 700, y: 240, sf: 1, z: 10, strip: 96 * 2 }, { tex: 'railing', x: 1230, y: 240, sf: 1, z: 10, strip: 96 * 18 });
  p.push({ tex: 'hedge', x: 905, y: 240, sf: 1, z: 10, strip: 320 }, { tex: 'hedge', x: 2958, y: 238, sf: 1, z: 10, strip: 92 }, { tex: 'hedge', x: 3272, y: 238, sf: 1, z: 10, strip: 208 }, { tex: 'hedge', x: 0, y: 240, sf: 1, z: 10, strip: 200 });
  p.push({ tex: 'gate', x: 440, y: 242, sf: 1, z: 11 }, { tex: 'fountain', x: 1066, y: 240, sf: 1, z: 11 }, { tex: 'bandstand', x: 3160, y: 242, sf: 1, z: 11 });
  const g: Glow[] = [{ x: 500, y: 146, r: 150, color: 0xffb04a, a: 0.34, sf: 0.06 }];
  for (const x of [170, 700, 1262, 1580, 1900, 2210, 2540, 2850, 3320]) {
    p.push({ tex: 'lamp', x, y: 242, sf: 1, z: 12 });
    g.push({ x, y: 96, r: 46, color: 0xffc860, a: 0.5, sf: 1, flicker: 0.05 });
  }
  return {
    pieces: p, glows: g, wet: false, haze: [{ color: 0xff9a4a, a: 0.10 }],
    fg: [{ tex: 'leaves', x: 640, y: 40, sf: 1.35, z: 0 }, { tex: 'leaves', x: 1900, y: 34, sf: 1.35, z: 0, flip: true }, { tex: 'leaves', x: 2900, y: 42, sf: 1.35, z: 0 }],
    load: ['sky', 'floor', 'lawn', 'water', 'railing', 'lamp', 'hedge', 'leaves', 'gate', 'fountain', 'boathouse', 'island', 'bandstand', ...[1, 2, 3].flatMap((i) => [`tree${i}`, `tree${i}_mid`, `tree${i}_far`])],
  };
}

function bullring(): Scene2 {
  const p: Piece[] = [
    { tex: 'sky', x: 0, y: 236, sf: 0.06, z: 0, strip: 900 },
    { tex: 'rotunda', x: at(600, 330, 0.17), y: 216, sf: 0.17, z: 2 },
    { tex: 'selfridges', x: at(2700, 230, 0.36), y: 222, sf: 0.36, z: 3 },
    { tex: 'church', x: at(2840, 400, 0.52), y: 230, sf: 0.52, z: 4 },
    { tex: 'westmall', x: 452, y: 238, sf: 1, z: 6, wet: 0.2 },
    { tex: 'skyplane', x: 1110, y: 236, sf: 1, z: 6, wet: 0.2 },
    { tex: 'skyplane', x: 1758, y: 236, sf: 1, z: 6, wet: 0.2, flip: true },
    { tex: 'plinth', x: 0, y: 238, sf: 1, z: 5, strip: 246 },
    { tex: 'glassrail', x: 660, y: 238, sf: 1, z: 7, strip: 130 },
    { tex: 'plinth', x: 2082, y: 238, sf: 1, z: 7, strip: 1400, wet: 0.16 },
    { tex: 'stall', x: 2216, y: 238, sf: 1, z: 8, wet: 0.2 },
    { tex: 'nelson', x: 2440, y: 240, sf: 1, z: 8, wet: 0.18 },
    { tex: 'stall', x: 2636, y: 238, sf: 1, z: 8, wet: 0.2, flip: true },
    { tex: 'bull', x: 268, y: 246, sf: 1, z: 9, wet: 0.2 },
  ];
  for (const x of [716, 1440, 2080, 2340, 2540, 2760, 2900, 3410]) p.push({ tex: 'planter', x, y: 240, sf: 1, z: 9, wet: 0.14 });
  const g: Glow[] = [{ x: 452, y: 210, r: 120, color: 0xffb860, a: 0.22, sf: 1 }, { x: 2636, y: 196, r: 60, color: 0xffd080, a: 0.3, sf: 1 }, { x: 2216, y: 196, r: 60, color: 0xffd080, a: 0.3, sf: 1 }];
  for (const x of [900, 1110, 1330, 1560, 1758, 1980]) g.push({ x, y: 206, r: 70, color: 0xffb45c, a: 0.16, sf: 1 });
  for (const x of [90, 690, 1434, 2090, 2560, 2960, 3390]) {
    p.push({ tex: 'lamp', x, y: 242, sf: 1, z: 10, wet: 0.14 });
    g.push({ x: x - 22, y: 70, r: 34, color: 0xfff0c8, a: 0.5, sf: 1 }, { x: x + 22, y: 70, r: 34, color: 0xfff0c8, a: 0.5, sf: 1 });
    g.push({ x, y: 276, r: 112, ry: 0.36, color: 0xaec8ff, a: 0.34, sf: 1, floor: true });
  }
  return { pieces: p, glows: g, wet: true, fg: [], haze: [{ color: 0x3050c0, a: 0.08 }], load: ['sky', 'floor', 'plinth', 'glassrail', 'lamp', 'stall', 'planter', 'rotunda', 'selfridges', 'church', 'westmall', 'skyplane', 'nelson', 'bull'] };
}

function digbeth(): Scene2 {
  const p: Piece[] = [{ tex: 'sky', x: 0, y: 236, sf: 0.06, z: 0, strip: 900 }];
  for (let i = 0; i < 3; i++) p.push({ tex: 'viaduct', x: 230 + i * 592, y: 234, sf: 0.5, z: 3 });
  p.push(
    { tex: 'wall', x: -20, y: 238, sf: 1, z: 6, strip: 192 },
    { tex: 'hoarding', x: 172, y: 238, sf: 1, z: 6, strip: 128 },
    { tex: 'canal', x: at(780, 330, 0.92), y: 238, sf: 0.92, z: 5, wet: 0.2 },
    { tex: 'hoarding', x: 640, y: 238, sf: 1, z: 6, strip: 128 },
    { tex: 'wall', x: 1356, y: 238, sf: 1, z: 6, strip: 184 },
    { tex: 'mural1', x: 1764, y: 238, sf: 1, z: 7, wet: 0.24 },
    { tex: 'wall', x: 1988, y: 238, sf: 1, z: 6, strip: 250 },
    { tex: 'mural2', x: 2392, y: 238, sf: 1, z: 7, wet: 0.24 },
    { tex: 'hoarding', x: 2544, y: 238, sf: 1, z: 6, strip: 128 },
    { tex: 'wall', x: 2672, y: 238, sf: 1, z: 6, strip: 254 },
    { tex: 'custard', x: 3164, y: 240, sf: 1, z: 7, wet: 0.24 },
    { tex: 'wall', x: 3398, y: 238, sf: 1, z: 6, strip: 100 },
    { tex: 'pipes', x: 1360, y: 238, sf: 1, z: 7 }, { tex: 'pipes', x: 2020, y: 238, sf: 1, z: 7 }, { tex: 'pipes', x: 2760, y: 238, sf: 1, z: 7 },
  );
  const g: Glow[] = [{ x: 390, y: 200, r: 170, color: 0xff8a3a, a: 0.16, sf: 0.06 }];
  for (const x of [84, 470, 860, 1290, 1560, 2060, 2600, 2880, 3440]) {
    p.push({ tex: 'lamp', x, y: 242, sf: 1, z: 10, wet: 0.14 });
    g.push({ x: x + 18, y: 60, r: 40, color: 0xffa040, a: 0.6, sf: 1, flicker: x === 1290 ? 0.5 : 0.04 }, { x: x + 18, y: 150, r: 104, color: 0xff8a30, a: 0.24, sf: 1 }, { x: x + 18, y: 278, r: 128, ry: 0.4, color: 0xff9a40, a: 0.6, sf: 1, floor: true });
  }
  g.push({ x: 1764, y: 150, r: 150, color: 0xff2c90, a: 0.10, sf: 1 }, { x: 2392, y: 140, r: 120, color: 0x20d0f0, a: 0.13, sf: 1 }, { x: 2470, y: 100, r: 44, color: 0xff40a0, a: 0.4, sf: 1, flicker: 0.25 }, { x: 3164, y: 190, r: 190, color: 0xffb040, a: 0.13, sf: 1 });
  g.push({ x: 1764, y: 282, r: 190, ry: 0.32, color: 0xff2c90, a: 0.3, sf: 1, floor: true }, { x: 2392, y: 282, r: 170, ry: 0.32, color: 0x20d0f0, a: 0.28, sf: 1, floor: true }, { x: 3164, y: 286, r: 240, ry: 0.32, color: 0xffa040, a: 0.34, sf: 1, floor: true });
  return { pieces: p, glows: g, wet: true, fg: [], haze: [{ color: 0x6020a0, a: 0.07 }], load: ['sky', 'floor', 'wall', 'hoarding', 'lamp', 'train', 'pipes', 'viaduct', 'canal', 'mural1', 'mural2', 'custard'] };
}

export const SCENERY = { park: park(), bullring: bullring(), digbeth: digbeth(), erdington: erdington(), ladypool: ladypool(), broad: broad() } as const;

/** On the title: the tram's headlamps, the signs, and what the wet road makes of both. */
export const TITLE_GLOWS: Glow[] = [
  { x: 353, y: 214, r: 30, color: 0xd8f4ff, a: 0.4, sf: 0 }, { x: 393, y: 213, r: 30, color: 0xd8f4ff, a: 0.4, sf: 0 }, { x: 372, y: 292, r: 78, color: 0xbfe8ff, a: 0.2, sf: 0, ry: 0.44 },
  { x: 226, y: 143, r: 52, color: 0xff3cb0, a: 0.2, sf: 0, ry: 0.5 }, { x: 294, y: 180, r: 34, color: 0x40e0ff, a: 0.24, sf: 0, ry: 0.8 }, { x: 236, y: 302, r: 78, color: 0xff3cb0, a: 0.18, sf: 0, ry: 0.4 },
  { x: 575, y: 75, r: 44, color: 0xff3cd0, a: 0.18, sf: 0 }, { x: 572, y: 148, r: 34, color: 0x40e0ff, a: 0.2, sf: 0, ry: 0.7 }, { x: 612, y: 108, r: 52, color: 0xff4040, a: 0.16, sf: 0, ry: 0.7 }, { x: 566, y: 308, r: 80, color: 0xff3cb0, a: 0.16, sf: 0, ry: 0.4 },
];
