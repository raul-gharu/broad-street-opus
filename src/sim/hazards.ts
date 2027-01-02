/** Everything that hurts without a fist behind it: ground shocks, falling tiles, lightning, rifles on the roofs and the late tram. */
import type { HitDef } from '../data/moves';
import { side } from './num';
import { sameLane } from './rules';
import type { Hazard } from './types';
import { FLOOR0, FLOOR1, VIEW_W } from './street';
import type { World } from './world';

const hit = (o: Partial<HitDef>): HitDef => ({ from: 0, to: 0, dmg: 12, weight: 'knock', x0: 0, x1: 0, z0: 0, z1: 40, lane: 0, push: 2.4, up: 3.6, stun: 24, sfx: 'slam', ...o });
const SHOCK = hit({ z1: 14, up: 4.2 });
const DROP = hit({ up: 3.0, push: 2 });
const ROUND = hit({ z0: 54, z1: 70, weight: 'heavy', push: 3.4, stun: 26, sfx: 'whip' });
const TRAMHIT = hit({ z1: 110, push: 7.5, up: 4.6 });

/** The rails run along the back of Broad Street. Nobody in front of `front` is ever in the way. */
export const TRAM = { front: 266, half: 350, speed: 15, bell: 92 } as const;
/** How near the line of a shock or a rifle counts as on it. */
export const LINE = 12;

function add(w: World, h: Partial<Hazard> & Pick<Hazard, 'kind' | 'x' | 'y' | 'at' | 'dmg'>): void {
  w.hazards.push({ id: w.nextId++, px: h.x, vx: 0, t: 0, r: 0, struck: new Set(), ...h });
}
const inside = (y: number): number => Math.max(FLOOR0 + 8, Math.min(FLOOR1 - 4, y));

/** A crack that leaves `x` after `wait` ticks and runs along one lane. The lane lights up first. */
export function shock(w: World, x: number, y: number, dir: 1 | -1, wait: number, dmg: number): void {
  if (y < FLOOR0 || y > FLOOR1) return;
  w.events.push({ e: 'lane', x0: x, x1: dir > 0 ? w.cam + VIEW_W : w.cam, y, ticks: wait });
  add(w, { kind: 'shock', x, y, vx: dir * 7.2, at: wait, dmg });
}
/** Something coming down on a marked spot in `wait` ticks. */
export function falling(w: World, kind: 'tile' | 'bolt', x: number, y: number, wait: number, dmg: number, r = 34): void {
  x = Math.max(w.cam + 30, Math.min(w.cam + VIEW_W - 30, x));
  y = inside(y);
  w.events.push({ e: 'mark', x, y, r, ticks: wait });
  add(w, { kind, x, y, at: wait, r, dmg });
}
/** One rifle shot down one lane, from off screen. */
export function volley(w: World, y: number, dir: 1 | -1, wait: number, dmg: number): void {
  y = inside(y);
  w.events.push({ e: 'lane', x0: w.cam, x1: w.cam + VIEW_W, y, ticks: wait });
  add(w, { kind: 'volley', x: dir > 0 ? w.cam - 20 : w.cam + VIEW_W + 20, y, vx: dir, at: wait, dmg });
}
/** The bell first, then the tram. */
export function tram(w: World, dir: 1 | -1): void {
  w.events.push({ e: 'tram', y: (FLOOR0 + TRAM.front) / 2, dir, stage: 'bell' }, { e: 'lane', x0: w.cam, x1: w.cam + VIEW_W, y: (FLOOR0 + TRAM.front) / 2, ticks: TRAM.bell });
  add(w, { kind: 'tram', x: dir > 0 ? w.cam - TRAM.half - 40 : w.cam + VIEW_W + TRAM.half + 40, y: FLOOR0 + 14, vx: dir * TRAM.speed, at: TRAM.bell, dmg: 22 });
}
/** True from the bell until the last carriage has gone. */
export const tramDue = (w: World): boolean => w.hazards.some((h) => h.kind === 'tram');

export function stepHazards(w: World): void {
  for (const z of w.hazards) {
    z.px = z.x;
    z.t++;
    if (z.kind === 'shock') {
      if (z.t <= z.at) continue;
      z.x += z.vx;
      if (z.t % 4 === 0) w.events.push({ e: 'crack', x: z.x, y: z.y, dir: side(z.vx) });
      for (const h of w.heroes)
        if (!z.struck.has(h.id) && Math.abs(h.x - z.x) < 20 && sameLane(h.y, z.y, LINE) && h.z < 14 && w.strike(null, h, { ...SHOCK, dmg: z.dmg }, 'shock', { byHero: false, dir: side(z.vx) })) z.struck.add(h.id);
      for (const p of w.props) if (p.state < 2 && Math.abs(p.x - z.x) < p.hw + 8 && sameLane(p.y, z.y, 12)) w.hitProp(p, 30, side(z.vx));
      if (!w.onScreen(z.x, 20)) z.t = 1e6;
    } else if (z.kind === 'tile' || z.kind === 'bolt') {
      if (z.t !== z.at) continue;
      w.events.push({ e: z.kind, x: z.x, y: z.y }, { e: 'shake', amount: z.kind === 'bolt' ? 0.34 : 0.16 });
      for (const f of w.fighters) {
        if (f.boss || f.z > 40) continue;
        const dx = (f.x - z.x) / z.r;
        const dy = (f.y - z.y) / (z.r * 0.46);
        if (dx * dx + dy * dy < 1) w.strike(null, f, { ...DROP, dmg: f.kind === 'hero' ? z.dmg : z.dmg * 0.7 }, z.kind, { byHero: false, dir: f.x < z.x ? -1 : 1 });
      }
      for (const p of w.props) {
        const dx = (p.x - z.x) / z.r;
        const dy = (p.y - z.y) / (z.r * 0.46);
        if (p.state < 2 && dx * dx + dy * dy < 1) w.hitProp(p, 40, side(p.x - z.x));
      }
      z.t = 1e6;
    } else if (z.kind === 'volley') {
      if (z.t !== z.at) continue;
      w.events.push({ e: 'shot', x: z.x, y: z.y, z: 62, tx: z.vx > 0 ? w.cam + VIEW_W + 20 : w.cam - 20, hero: false, dir: z.vx });
      for (const f of w.fighters) if (!f.boss && f.state !== 'enter' && sameLane(f.y, z.y, LINE)) w.strike(null, f, { ...ROUND, dmg: f.kind === 'hero' ? z.dmg : z.dmg * 0.6 }, 'rifle', { byHero: false, dir: z.vx as 1 | -1 });
      z.t = 1e6;
    } else {
      if (z.t < z.at) continue;
      if (z.t === z.at) w.events.push({ e: 'tram', y: z.y, dir: side(z.vx), stage: 'pass' });
      z.x += z.vx;
      for (const f of w.fighters) {
        if (f.y >= TRAM.front || z.struck.has(f.id) || Math.abs(f.x - z.x) > TRAM.half || f.state === 'enter') continue;
        // it does not stop for anybody, whoever they work for
        const dmg = f.kind === 'hero' ? z.dmg : f.boss ? 52 : 70;
        if (!w.strike(null, f, { ...TRAMHIT, dmg }, 'tram', { byHero: false, dir: side(z.vx) })) continue;
        z.struck.add(f.id);
        f.vy = 2.6;
        if (f.boss && f.hp > 0) w.stagger(f);
      }
      for (const p of w.props) if (p.state < 2 && p.y < TRAM.front - 6 && Math.abs(p.x - z.x) < TRAM.half) w.hitProp(p, 99, side(z.vx));
      if (z.vx > 0 ? z.x > w.cam + VIEW_W + TRAM.half + 60 : z.x < w.cam - TRAM.half - 60) z.t = 1e6;
    }
  }
  w.hazards = w.hazards.filter((z) => z.t < 1e6);
}
