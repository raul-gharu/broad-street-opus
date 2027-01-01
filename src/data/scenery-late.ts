/** Where every backdrop piece stands on Erdington High Street, Ladypool Road and Broad Street. */
import { at, seeded, type Glow, type Piece, type Scene2 } from './place';

/** A run of the same wall or rail between two points on the street. */
const run = (tex: string, x0: number, x1: number, y: number, z: number, extra: Partial<Piece> = {}): Piece => ({ tex, x: x0, y, sf: 1, z, strip: x1 - x0, ...extra });
/** Light from a shopfront: a soft wash on the wall and a long pool on the road. */
const shop = (g: Glow[], x: number, r: number, color: number, a: number): void => {
  g.push({ x, y: 196, r: r * 0.8, color, a: a * 0.5, sf: 1 }, { x, y: 282, r, ry: 0.34, color, a, sf: 1, floor: true });
};
const sign = (tex: string, x: number, y: number): Piece => ({ tex, x, y, sf: 1, z: 8, neon: true });

export function erdington(): Scene2 {
  const p: Piece[] = [{ tex: 'sky', x: 0, y: 236, sf: 0.06, z: 0, strip: 900 }];
  p.push({ tex: 'junction', x: 250, y: 232, sf: 0.42, z: 2 }, { tex: 'junction', x: 866, y: 232, sf: 0.42, z: 2 });
  for (let i = 0; i < 15; i++) p.push({ tex: i % 3 ? 'oak_far' : 'ash_far', x: 480 + i * 74 + seeded(i) * 40, y: 226 + seeded(i + 30) * 6, sf: 0.32, z: 3, flip: seeded(i + 7) > 0.5 });
  p.push({ tex: 'terrace', x: at(1480, 300, 0.84), y: 236, sf: 0.84, z: 4, flip: true, tint: 0xa8c0bc });
  p.push({ tex: 'church', x: at(2840, 318, 0.8), y: 232, sf: 0.8, z: 4 });
  p.push(
    run('rail', -20, 728, 240, 10), run('yard', 728, 846, 240, 6), { tex: 'corner', x: 930, y: 240, sf: 1, z: 7 }, run('yard', 1013, 1044, 240, 6),
    { tex: 'terrace', x: 1247, y: 240, sf: 1, z: 7 }, run('yard', 1450, 1524, 240, 6), { tex: 'bridge', x: 1806, y: 240, sf: 1, z: 7 }, run('yard', 2092, 2192, 240, 6),
    { tex: 'library', x: 2422, y: 240, sf: 1, z: 7 }, run('green', 2650, 3500, 240, 6), run('spears', 2760, 3500, 240, 10),
  );
  for (const x of [66, 352, 640]) p.push({ tex: 'pillar', x, y: 240, sf: 1, z: 11 });
  p.push({ tex: 'deck', x: -20, y: 62, sf: 1, z: 12, strip: 750 });
  p.push({ tex: 'oak', x: 2716, y: 238, sf: 1, z: 9 }, { tex: 'ash', x: 2846, y: 230, sf: 1, z: 8 }, { tex: 'angel', x: 2968, y: 228, sf: 1, z: 8 }, { tex: 'oak', x: 3424, y: 232, sf: 1, z: 8, flip: true });
  for (const [i, x] of [2902, 3040, 3110, 3262, 3344].entries()) p.push({ tex: i === 2 ? 'yew' : 'stones', x, y: 226 + (i % 2) * 3, sf: 1, z: 8, flip: i % 2 === 1 });
  p.push(sign('sign_cafe', 930, 176), sign('sign_chips', 1402, 186));
  const g: Glow[] = [{ x: 420, y: 176, r: 200, color: 0xffa860, a: 0.12, sf: 0.06 }];
  for (const x of [214, 500, 812, 1072, 1498, 2120, 2640, 2800, 3184, 3470]) {
    p.push({ tex: 'lamp', x, y: 242, sf: 1, z: 12 });
    g.push({ x: x - 24, y: 48, r: 46, color: 0xffb868, a: 0.62, sf: 1, flicker: x === 1498 ? 0.5 : 0.03 }, { x: x - 24, y: 132, r: 118, color: 0xff9c48, a: 0.26, sf: 1 }, { x: x - 24, y: 282, r: 126, ry: 0.36, color: 0xffa04c, a: 0.46, sf: 1, floor: true });
  }
  shop(g, 930, 90, 0xffb050, 0.3);
  shop(g, 1394, 70, 0xffc060, 0.34);
  shop(g, 2422, 220, 0xffb050, 0.28);
  return {
    pieces: p, glows: g, wet: false, fg: [], haze: [{ color: 0x88a8a4, a: 0.12 }],
    load: ['sky', 'floor', 'junction', 'corner', 'terrace', 'bridge', 'library', 'church', 'oak', 'ash', 'angel', 'stones', 'yew', 'oak_far', 'ash_far', 'pillar', 'deck', 'rail', 'spears', 'yard', 'lamp', 'green', 'fog', 'sign_cafe', 'sign_chips'],
  };
}

export function ladypool(): Scene2 {
  const wet = 0.24;
  const p: Piece[] = [{ tex: 'sky', x: 0, y: 236, sf: 0.06, z: 0, strip: 900 }];
  // the next street over, only just visible down the side alleys, and the gables of the one behind that
  for (let i = 0; i < 5; i++) p.push({ tex: 'gables', x: 150 + i * 322, y: 196, sf: 0.26, z: 2, tint: 0x3a2c66, flip: i % 2 === 1 });
  for (let i = 0; i < 18; i++) p.push({ tex: 'shut', x: 40 + i * 126, y: 206 + (i % 3) * 4, sf: 0.5, z: 3, tint: 0x4a3878, flip: i % 2 === 0 });
  p.push(
    run('alley', -20, 118, 240, 6, { wet: 0.14 }), { tex: 'gables', x: 292, y: 240, sf: 1, z: 7, wet }, { tex: 'shut', x: 532, y: 240, sf: 1, z: 6, wet: 0.14 }, { tex: 'jewel', x: 724, y: 240, sf: 1, z: 7, wet },
    { tex: 'cinema', x: 1146, y: 240, sf: 1, z: 7, wet }, run('alley', 1334, 1444, 240, 6, { wet: 0.14 }), { tex: 'sweets', x: 1578, y: 240, sf: 1, z: 7, wet }, { tex: 'gables', x: 1890, y: 240, sf: 1, z: 7, wet, flip: true },
    { tex: 'shut', x: 2244, y: 240, sf: 1, z: 6, wet: 0.14, flip: true }, { tex: 'balti', x: 2422, y: 240, sf: 1, z: 7, wet }, { tex: 'jewel', x: 2664, y: 240, sf: 1, z: 7, wet, flip: true },
    run('alley', 2792, 2906, 240, 6, { wet: 0.14 }), { tex: 'school', x: 3156, y: 240, sf: 1, z: 7, wet: 0.16 }, run('alley', 3406, 3500, 240, 6, { wet: 0.14 }),
  );
  p.push({ tex: 'festoon', x: -40, y: 70, sf: 1.06, z: 13, strip: 2990 });
  p.push(run('rail', 2068, 2180, 241, 10), run('rail', 852, 960, 241, 10), run('rail', 2906, 3098, 242, 10), run('rail', 3214, 3406, 242, 10));
  p.push(
    sign('sign_silks', 176, 168), sign('sign_cloth', 292, 168), sign('sign_shoes', 408, 168), sign('sign_gold', 664, 156), sign('sign_juice', 788, 156), sign('sign_fruit', 1146, 156), sign('sign_sweets', 1578, 167),
    sign('sign_silks', 2006, 168), sign('sign_shoes', 1774, 168), sign('sign_noor', 2422, 144), sign('sign_gold', 2724, 156), sign('sign_juice', 2600, 156),
  );
  const g: Glow[] = [{ x: 380, y: 196, r: 190, color: 0xff7aa0, a: 0.14, sf: 0.06 }];
  const shops: [number, number, number, number][] = [[176, 90, 0xb060ff, 0.4], [292, 90, 0xff4090, 0.42], [408, 90, 0x30d090, 0.4], [664, 84, 0xffb030, 0.46], [788, 84, 0x30d8e0, 0.42], [1060, 130, 0xffb850, 0.4], [1240, 130, 0x50e080, 0.34], [1520, 110, 0xffb040, 0.44], [1640, 110, 0xff50a0, 0.4], [1774, 90, 0x30d090, 0.4], [1890, 90, 0xff4090, 0.42], [2006, 90, 0xb060ff, 0.4], [2400, 150, 0xffa030, 0.6], [2600, 84, 0x30d8e0, 0.4], [2724, 84, 0xffb030, 0.44]];
  for (const [x, r, c, a] of shops) shop(g, x, r, c, a);
  g.push({ x: 3060, y: 284, r: 180, ry: 0.32, color: 0xff3c88, a: 0.26, sf: 1, floor: true }, { x: 3270, y: 284, r: 180, ry: 0.32, color: 0xffa040, a: 0.3, sf: 1, floor: true }, { x: 3156, y: 130, r: 170, color: 0xff5c70, a: 0.1, sf: 1 });
  for (const x of [36, 486, 596, 906, 1386, 1726, 2120, 2300, 2560, 2850, 3440]) {
    p.push({ tex: 'lamp', x, y: 242, sf: 1, z: 12, wet: 0.16 });
    g.push({ x, y: 78, r: 44, color: 0xffd070, a: 0.5, sf: 1, flicker: 0.05 }, { x, y: 280, r: 96, ry: 0.36, color: 0xffc060, a: 0.34, sf: 1, floor: true });
  }
  return {
    pieces: p, glows: g, wet: true, fg: [], haze: [{ color: 0xc03890, a: 0.06 }],
    load: ['sky', 'floor', 'gables', 'cinema', 'sweets', 'jewel', 'balti', 'school', 'alley', 'shut', 'lamp', 'festoon', 'rail', 'sign_noor', 'sign_sweets', 'sign_gold', 'sign_juice', 'sign_fruit', 'sign_silks', 'sign_cloth', 'sign_shoes'],
  };
}

/** Where the big wheel turns, in its own layer. The pods and the spokes are drawn by view/wheel.ts. */
export const WHEEL = { x: at(3540, 536, 0.5), y: 132, r: 96, sf: 0.5, pods: 20 };

export function broad(): Scene2 {
  const wet = 0.26;
  const p: Piece[] = [{ tex: 'sky', x: 0, y: 236, sf: 0.06, z: 0, strip: 900 }];
  p.push({ tex: 'tower', x: at(120, 560, 0.2), y: 232, sf: 0.2, z: 2 }, { tex: 'tower', x: at(2100, 560, 0.2), y: 240, sf: 0.2, z: 2, tint: 0x8880b0 });
  p.push({ tex: 'library', x: at(3540, 262, 0.82), y: 236, sf: 0.82, z: 4, wet: 0.22 });
  p.push({ tex: 'canal', x: at(2100, 330, 0.9), y: 240, sf: 0.9, z: 5 });
  p.push(
    run('granite', -20, 158, 240, 6, { wet: 0.16 }), { tex: 'pub', x: 350, y: 240, sf: 1, z: 7, wet }, run('granite', 542, 752, 240, 6, { wet: 0.16 }), { tex: 'clubs', x: 1010, y: 240, sf: 1, z: 7, wet },
    run('granite', 1268, 1488, 240, 6, { wet: 0.16 }), { tex: 'chapel', x: 1562, y: 240, sf: 1, z: 7, wet }, run('granite', 1636, 1672, 240, 6, { wet: 0.16 }), { tex: 'clubs', x: 1930, y: 240, sf: 1, z: 7, wet, flip: true },
    run('parapet', 2188, 2740, 240, 8, { wet: 0.12 }), { tex: 'shelter', x: 2424, y: 242, sf: 1, z: 9, wet: 0.14 }, run('granite', 2740, 2868, 240, 6, { wet: 0.16 }),
    { tex: 'hall', x: 3112, y: 240, sf: 1, z: 7, wet }, run('granite', 3356, 3470, 240, 6, { wet: 0.16 }), { tex: 'statue', x: 4010, y: 240, sf: 1, z: 8, wet: 0.2 },
  );
  for (const x of [812, 1128, 1792, 2070]) p.push({ tex: 'rope', x, y: 242, sf: 1, z: 9 });
  p.push(sign('sign_pub', 350, 175), sign('sign_late', 1078, 138), sign('sign_down', 812, 120), sign('sign_bar', 944, 120), sign('sign_volt', 1206, 120), sign('sign_late', 1862, 138), sign('sign_volt', 1734, 120));
  const g: Glow[] = [{ x: 330, y: 220, r: 220, color: 0xff2860, a: 0.16, sf: 0.06 }];
  const shops: [number, number, number, number][] = [[350, 190, 0xffa040, 0.4], [812, 100, 0xff2c98, 0.6], [944, 100, 0x28d8f0, 0.5], [1078, 110, 0xff3040, 0.56], [1206, 100, 0x9a50ff, 0.55], [1540, 90, 0xff2c98, 0.5], [1590, 90, 0x28d8f0, 0.46], [1734, 100, 0x9a50ff, 0.55], [1862, 110, 0xff3040, 0.56], [1996, 100, 0x28d8f0, 0.5], [2126, 100, 0xff2c98, 0.6], [2424, 130, 0x60b0ff, 0.4], [3000, 130, 0xffa040, 0.36], [3112, 180, 0x3090ff, 0.5], [3230, 130, 0xffa040, 0.36], [3700, 220, 0xffb040, 0.5], [3880, 200, 0xffb040, 0.4]];
  for (const [x, r, c, a] of shops) shop(g, x, r, c, a);
  g.push({ x: 4010, y: 130, r: 80, color: 0xffd060, a: 0.24, sf: 1 });
  for (const x of [64, 620, 1380, 1668, 2230, 2640, 2810, 3410, 3560, 3820, 4140]) {
    p.push({ tex: 'lamp', x, y: 242, sf: 1, z: 10, wet: 0.16 });
    g.push({ x, y: 40, r: 42, color: 0xb0e8ff, a: 0.5, sf: 1 }, { x, y: 280, r: 110, ry: 0.36, color: 0x80c8ff, a: 0.34, sf: 1, floor: true });
  }
  return {
    pieces: p, glows: g, wet: true, fg: [], haze: [{ color: 0x5030c0, a: 0.06 }],
    load: ['sky', 'floor', 'tower', 'clubs', 'pub', 'chapel', 'canal', 'hall', 'library', 'statue', 'tram', 'lamp', 'shelter', 'rope', 'granite', 'parapet', 'pod', 'sign_pub', 'sign_late', 'sign_down', 'sign_bar', 'sign_volt'],
  };
}
