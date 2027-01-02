/** Headless players. They only press buttons, so what they prove holds for a person too. */
import { AIM_LOCK, AIM_TRACK } from '../../src/sim/foes';
import { LINE, TRAM } from '../../src/sim/hazards';
import { len } from '../../src/sim/num';
import { Rng } from '../../src/sim/rng';
import { emptyPad, type Pad } from '../../src/sim/rules';
import type { Ev, Fighter, Pickup } from '../../src/sim/types';
import { FLOOR0, FLOOR1, World, type WorldOptions } from '../../src/sim/world';

export type Bot = (w: World, rng: Rng, mem: Record<string, number>) => Pad;

const target = (w: World): Fighter | null => {
  let best: Fighter | null = null;
  let bd = 1e9;
  for (const f of w.foes()) {
    if (f.state === 'enter' || f.hp <= 0) continue;
    const d = Math.abs(f.x - w.hero.x) + Math.abs(f.y - w.hero.y) * 1.5 + (f.state === 'down' || f.state === 'getup' ? 60 : 0);
    if (d < bd) {
      bd = d;
      best = f;
    }
  }
  return best;
};

function walkTo(w: World, p: Pad, x: number, y: number, slack = 6): void {
  const dx = x - w.hero.x;
  const dy = y - w.hero.y;
  p.x = Math.abs(dx) > slack ? Math.sign(dx) : 0;
  p.y = Math.abs(dy) > 4 ? Math.sign(dy) : 0;
}

/** Something worth picking up on the way. If a second of walking gets no nearer to it, there is a bollard in between and it can stay there. */
function loot(w: World, mem: Record<string, number>, back: number, ahead: number): Pickup | undefined {
  const h = w.hero;
  const k = w.pickups.find((q) => q.x > h.x - back && q.x < h.x + ahead && q.id !== mem.leave);
  if (!k) return undefined;
  const d = len(k.x - h.x, k.y - h.y);
  if (mem.lootId !== k.id || d < (mem.lootD ?? 1e9) - 2) Object.assign(mem, { lootId: k.id, lootD: d, lootT: w.tick });
  if (w.tick - (mem.lootT ?? 0) > 60) mem.leave = k.id;
  return k;
}

/** Walks at the nearest enemy and hammers buttons. */
export const masher: Bot = (w, rng, mem) => {
  const p = emptyPad();
  const t = target(w);
  if (w.phase === 'advance' || !t) {
    p.x = 1;
    const k = loot(w, mem, 60, 200);
    if (k) p.y = Math.abs(k.y - w.hero.y) > 5 ? Math.sign(k.y - w.hero.y) : 0;
    return p;
  }
  const side = t.x > w.hero.x ? 1 : -1;
  walkTo(w, p, t.x - side * 34, t.y, 8);
  mem.t = (mem.t ?? 0) + 1;
  if (Math.abs(t.x - w.hero.x) < 70 && Math.abs(t.y - w.hero.y) < 16 && mem.t % 7 < 3) {
    if (rng.chance(0.72)) p.light = true;
    else p.heavy = true;
  }
  if (rng.chance(0.004)) p.jump = true;
  if (rng.chance(0.01)) p.focus = true;
  if (w.armed && mem.t % 14 < 4) p.shoot = true;
  return p;
};

/** Gets out of the way of anything marked on the ground. True when that is all he can do this tick. */
function shelter(w: World, p: Pad, t: number): boolean {
  const h = w.hero;
  const mid = (FLOOR0 + FLOOR1) / 2;
  for (const z of w.hazards) {
    const dy = h.y - z.y;
    if (z.kind === 'tram') {
      if (h.y > TRAM.front + 4) continue;
      p.y = 1;
      return true;
    }
    if (z.kind === 'tile' || z.kind === 'bolt') {
      const dx = h.x - z.x;
      if (len(dx / (z.r + 8), dy / (z.r * 0.46 + 6)) > 1) continue;
      p.x = dx >= 0 ? 1 : -1;
      p.y = dy === 0 ? (h.y > mid ? -1 : 1) : Math.sign(dy);
      if (h.y + p.y * 20 > FLOOR1 || h.y + p.y * 20 < FLOOR0) p.y = 0;
      return true;
    }
    if (Math.abs(dy) > LINE + 5) continue;
    const near = (h.x - z.x) * z.vx > 0 ? Math.abs(h.x - z.x) : 1e9;
    if (z.kind === 'shock' && (near > 1e8 || near > 300)) continue;
    if (z.kind === 'shock' && z.t > z.at && near < 70) {
      p.jump = t % 2 === 0;
      return true;
    }
    p.y = dy === 0 ? (h.y > mid ? -1 : 1) : Math.sign(dy);
    if (h.y + p.y * 20 > FLOOR1 || h.y + p.y * 20 < FLOOR0) p.y = -p.y;
    return true;
  }
  return false;
}

/** Reads wind-ups, steps off sight lines, finishes chains and spends Focus well. */
export const skilled: Bot = (w, rng, mem) => {
  const p = emptyPad();
  const h = w.hero;
  const t = target(w);
  mem.t = (mem.t ?? 0) + 1;
  // in somebody's grip: every press counts
  if (h.state === 'held') {
    p.light = mem.t % 4 < 2;
    return p;
  }
  // one warning in six goes unnoticed, as it would
  if (w.hazards.length > 0 && Math.floor(w.tick / 32) % 6 !== 0 && shelter(w, p, mem.t)) return p;
  if (w.phase === 'advance' || !t) {
    p.x = 1;
    const k = loot(w, mem, 30, 220);
    if (k) walkTo(w, p, k.x, k.y, 4);
    return p;
  }
  // danger first
  for (const f of w.foes()) {
    const dx = Math.abs(f.x - h.x);
    const dy = Math.abs(f.y - h.y);
    const m = f.move;
    const hit = m && f.state === 'attack' ? m.hits.find((k) => f.t <= k.to) : null;
    const soon = hit && hit.from - f.t < 7 && dx < hit.x1 + 40 && dy < hit.lane + 8;
    const beam = f.state === 'act' && (f.ai.pattern === 'aim' ? f.ai.aim > AIM_TRACK && f.ai.aim < AIM_TRACK + AIM_LOCK : f.ai.pattern === 'burst' || f.ai.pattern === 'fan');
    const rush = f.state === 'act' && (f.ai.pattern === 'charge' || f.ai.pattern === 'cut' || f.ai.pattern === 'grasp') && dy < 26 && (h.x - f.x) * f.face > -10 && dx < 190;
    const blast = f.state === 'act' && (f.ai.pattern === 'leap' || f.ai.pattern === 'dive') && f.z > 0 && f.vz < -4 && Math.abs(h.x - f.x) < 100;
    if (f.ai.pattern === 'whirl' && f.state === 'act' && dx < 150 && dy < 60) {
      // against the wind, and a dash when it is about to win
      p.x = f.x > h.x ? -1 : 1;
      if (h.x < w.cam + 60 || h.x > w.cam + 580) p.x = -p.x;
      p.y = h.y > (FLOOR0 + FLOOR1) / 2 ? -1 : 1;
      p.dash = dx < 80 && mem.t % 2 === 0;
      return p;
    }
    if (f.ai.pattern === 'counter' && f.state === 'act' && dx < 90) {
      p.x = f.x > h.x ? -1 : 1;
      return p;
    }
    if ((soon || rush || blast) && w.dashCool === 0 && h.state !== 'dash') {
      mem.skip = (mem.skip ?? 0) + 1;
      if (mem.skip % 5 !== 0) {
        p.y = h.y > (FLOOR0 + FLOOR1) / 2 ? -1 : 1;
        p.x = rush || blast ? 0 : f.x > h.x ? -1 : 1;
        p.dash = mem.t % 2 === 0;
        return p;
      }
    }
    if (beam && dy < 60) {
      const line = f.y + ((f.ai.aimY - f.y) / Math.max(30, Math.abs((f.ai.pattern === 'aim' ? f.ai.tx : h.x) - f.x))) * dx;
      if (Math.abs(line - h.y) < 16) {
        p.y = line >= h.y ? (h.y > FLOOR0 + 20 ? -1 : 1) : h.y < FLOOR1 - 20 ? 1 : -1;
        return p;
      }
    }
  }
  if (w.focus >= 100 && !w.focusOn()) p.focus = mem.t % 2 === 0;
  // only what can be reached: while the street is locked, food past the edge of the screen has to wait
  const hungry = h.hp < h.max * 0.5 ? w.pickups.find((k) => (k.kind === 'pie' || k.kind === 'cob') && Math.abs(k.x - h.x) < 320 && w.onScreen(k.x, -14)) : undefined;
  if (hungry) {
    walkTo(w, p, hungry.x, hungry.y, 4);
    return p;
  }
  const side = t.x > h.x ? 1 : -1;
  const dx = Math.abs(t.x - h.x);
  const dy = Math.abs(t.y - h.y);
  if (w.armed && dy < 14 && dx < 380) {
    p.x = side * 0.4;
    p.shoot = mem.t % 4 < 2;
    return p;
  }
  walkTo(w, p, t.x - side * 40, t.y, 8);
  if (dx < 60 && dy < 13) {
    p.x = 0;
    const tap = mem.t % 4 < 2;
    // an iron forearm in the way: knock it aside
    if (t.ai.pattern === 'guard' && t.state === 'act' && h.state !== 'attack') {
      p.heavy = tap;
      return p;
    }
    if (h.state === 'attack') {
      // jab, cross, hook, then the spinning kick or the uppercut
      if (h.moveId === 'hook' && rng.chance(0.5)) p.heavy = tap;
      else if (h.moveId === 'roundhouse') p.heavy = tap;
      else p.light = tap;
    } else if (h.state === 'clinch') {
      if (w.knees < 2) p.light = tap;
      else {
        p.heavy = tap;
        p.x = -side;
      }
    } else if (rng.chance(0.75)) p.light = tap;
    else p.heavy = tap;
  } else if (dx > 150 && dy < 12 && rng.chance(0.06)) p.dash = true;
  return p;
};

export interface Run {
  won: boolean;
  seconds: number;
  damage: number;
  continues: number;
  bestCombo: number;
  tier: number;
  /** second each suit tier was reached */
  tierAt: number[];
  focusUses: number;
  shots: number;
  bossSeconds: number;
  score: number;
  kos: number;
  zones: number[];
  hits: Record<string, number>;
  world: World;
}

export function play(bot: Bot, o: WorldOptions & { maxSeconds?: number; continues?: number }): Run {
  const w = new World(o);
  const rng = new Rng((o.seed ?? 1) * 7919 + 17);
  const mem: Record<string, number> = {};
  const r: Run = { won: false, seconds: 0, damage: 0, continues: 0, bestCombo: 0, tier: 0, tierAt: [], focusUses: 0, shots: 0, bossSeconds: 0, score: 0, kos: 0, zones: [], hits: {}, world: w };
  const cap = (o.maxSeconds ?? 900) * 60;
  let bossFrom = 0;
  for (let i = 0; i < cap; i++) {
    w.step(bot(w, rng, mem));
    for (const e of w.events as Ev[]) {
      if (e.e === 'tier') r.tierAt[e.tier] = Math.round(w.tick / 60);
      if (e.e === 'focus' && e.on) r.focusUses++;
      if (e.e === 'shot' && e.hero) r.shots++;
      if (e.e === 'zoneclear') r.zones[e.zone] = Math.round(w.tick / 60);
      if (e.e === 'bossstart') bossFrom = w.tick;
      if (e.e === 'hit' && e.onHero) r.hits[e.move] = (r.hits[e.move] ?? 0) + e.dmg;
      if (e.e === 'ko' && e.boss) r.bossSeconds = Math.round((w.tick - bossFrom) / 60);
      if (e.e === 'clear') r.won = true;
    }
    w.events.length = 0;
    if (w.phase === 'down') {
      r.continues++;
      if (r.continues > (o.continues ?? 99)) break;
      w.revive();
    }
    if (r.won) break;
  }
  r.seconds = Math.round(w.tick / 60);
  r.damage = w.damageTaken;
  r.bestCombo = w.bestCombo;
  r.tier = w.tier;
  r.score = w.score;
  r.kos = w.kos;
  return r;
}
