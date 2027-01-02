/**
 * Street enemies. Each one scores what it could do right now and takes the best option (utility scoring), and a
 * director hands out a limited number of attack tokens, so a crowd surrounds and pressures without piling on.
 */
import { FOES, type FoeDef } from '../data/foes';
import type { FoeKind, Fighter } from './types';
import { TRAM, tramDue } from './hazards';
import { len, ordered, sin } from './num';
import { sameLane } from './rules';
import { EDGE, FLOOR0, FLOOR1, VIEW_W } from './street';
import type { World } from './world';

const busy = (f: Fighter): boolean => f.state !== 'idle' && f.state !== 'walk';
const targetable = (h: Fighter): boolean => h.state !== 'dead' && h.state !== 'down' && h.state !== 'getup' && h.state !== 'fall' && h.state !== 'win';
/** Nearer than this a gunman cannot bring the gun up. */
const CLOSE = 74;
/** What each of them can decide to do, in the order a tie goes. */
const GOALS = ['approach', 'flank', 'circle', 'hold', 'retreat'] as const;

/** Pick somebody to go for. With one player there is nothing to pick. He sticks with the same man unless another is a good deal nearer. */
export function choose(w: World, f: Fighter): void {
  if (w.seats.length === 1) return;
  let best = 1e9;
  let who = f.ai.who;
  for (const h of w.heroes) {
    const d = Math.abs(h.x - f.x) + Math.abs(h.y - f.y) * 2 + (h.ai.who === f.ai.who ? 0 : 70) + (targetable(h) ? 0 : h.state === 'dead' ? 1e6 : 400);
    if (d >= best) continue;
    best = d;
    who = h.ai.who;
  }
  f.ai.who = who;
}

export function stepFoes(w: World): void {
  const crowd = w.foes().filter((f) => !f.boss);
  if (crowd.length === 0) return;
  direct(w, crowd);
  for (const f of crowd) {
    w.as(f.ai.who);
    stepFoe(w, f, crowd);
  }
}

/** Who gets to attack next. Closest and best rested goes first; gunmen have their own allowance, and the erratic ones wait for nobody else's turn. */
function direct(w: World, crowd: Fighter[]): void {
  if (!w.heroes.some((h) => targetable(h)) || w.phase === 'bossintro' || w.phase === 'won') {
    for (const f of crowd) f.ai.token = false;
    return;
  }
  const friends = w.seats.length - 1;
  const gap = (f: Fighter): number => Math.abs(f.x - w.heroes[f.ai.who]!.x);
  let melee = w.diff.tokens + (w.stage.number >= 3 ? 1 : 0) - (w.boss ? 1 : 0) + friends;
  let guns = Math.max(1, w.diff.tokens - (w.stage.number === 1 ? 1 : 0));
  let wild = w.diff.tokens;
  for (const f of crowd) {
    if (!f.ai.token) continue;
    if (f.kind === 'gunman') guns--;
    else if (f.kind === 'fiend') wild--;
    else melee--;
  }
  const waiting = ordered(crowd.filter((f) => !f.ai.token && f.ai.cool <= 0 && !busy(f) && targetable(w.heroes[f.ai.who]!)), (f) => gap(f) + f.ai.n * 26);
  for (const f of waiting) {
    if (f.kind === 'gunman') {
      if (guns-- <= 0) continue;
    } else if (f.kind === 'fiend') {
      if (wild-- <= 0) continue;
    } else if (melee-- <= 0) continue;
    f.ai.token = true;
    f.ai.tick = 0;
    f.ai.n++;
    f.ai.think = 0;
  }
}

function stepFoe(w: World, f: Fighter, crowd: Fighter[]): void {
  const d = FOES[f.kind as FoeKind];
  const h = w.hero;
  if (f.ai.cool > 0) f.ai.cool--;
  if (f.state === 'enter') {
    // walk in until properly on screen
    const inside = f.x > w.cam + 44 && f.x < w.cam + VIEW_W - 44;
    f.face = f.ai.side === -1 ? 1 : -1;
    f.vx = f.face * d.speed * 1.35;
    if (f.kind === 'fiend') w.play(f, 'run');
    else w.play(f, 'walk', 1.25);
    if (inside) w.set(f, 'idle', 'idle');
    return;
  }
  if (f.state === 'attack') {
    const m = f.move!;
    if (f.t === (m.tell ?? 0)) w.events.push({ e: 'tell', id: f.id, x: f.x, y: f.y, z: f.h - 8, heavy: !!m.heavy });
    if (m.step && f.t >= m.step[0] && f.t < m.step[1]) f.vx = (f.face * m.step[2]) / (m.step[1] - m.step[0]);
    else f.vx = 0;
    f.vy = 0;
    // track the hero's lane a little during the wind-up, never during the blow
    const first = m.hits[0];
    if (first && f.t < first.from - 12) f.vy = Math.max(-0.35, Math.min(0.35, (h.y - f.y) * 0.06));
    if (f.t >= m.total) rest(w, f, d);
    return;
  }
  if (f.state === 'act' && f.ai.pattern === 'aim') {
    aiming(w, f, d);
    return;
  }
  if (busy(f)) return;

  f.face = h.x >= f.x ? 1 : -1;
  if (--f.ai.think <= 0) {
    if (!f.ai.token) {
      choose(w, f);
      w.as(f.ai.who);
    }
    think(w, f, d, crowd);
  }
  if (f.ai.token && ++f.ai.tick > 200) {
    f.ai.token = false;
    f.ai.cool = 30;
  }
  if (f.ai.token && targetable(h) && tryAttack(w, f, d)) return;
  steer(w, f, d, crowd);
}

function rest(w: World, f: Fighter, d: FoeDef): void {
  f.ai.token = false;
  f.ai.cool = Math.round(w.rng.range(d.cool[0], d.cool[1]) * w.diff.rest);
  f.ai.goal = w.rng.chance(0.45) ? 'retreat' : 'hold';
  f.ai.think = 22;
  f.vx = 0;
  w.set(f, 'idle', 'idle');
}

/** Score every option and keep the winner until the next thought. */
function think(w: World, f: Fighter, d: FoeDef, crowd: Fighter[]): void {
  const h = w.hero;
  const a = f.ai;
  a.think = f.kind === 'fiend' ? w.rng.int(7, 16) : w.rng.int(14, 28);
  const dist = Math.abs(h.x - f.x);
  const side = f.x < h.x ? -1 : 1;
  const left = crowd.filter((o) => o.x < h.x).length;
  const right = crowd.length - left;
  const mine = side === -1 ? left : right;
  const other = crowd.length - mine;
  const hurt = 1 - f.hp / f.max;
  const wild = f.kind === 'fiend';
  const noise = (): number => w.rng.next() * (wild ? 0.5 : 0.18);
  const gun = f.kind === 'gunman';
  const score: Record<typeof a.goal, number> = {
    approach: (a.token && !gun ? 0.95 : 0.12) + (dist > 200 ? 0.35 : 0) + noise(),
    // close the ring when one side is crowded
    flank: (mine - other >= 2 ? 0.62 : 0.05) + (gun ? -0.2 : 0) + noise(),
    circle: (a.token ? 0.1 : 0.42) + noise(),
    hold: (a.token ? 0.05 : wild ? 0 : 0.38) + noise(),
    retreat: (dist < 62 && !a.token ? 0.5 : 0) + hurt * 0.2 + (gun && dist < 120 ? 0.7 : 0) + noise(),
  };
  if (!targetable(h)) score.retreat += 0.4;
  let best: typeof a.goal = 'hold';
  for (const k of GOALS) if (score[k] > score[best]) best = k;
  a.goal = best;
  a.side = best === 'flank' ? (-side as 1 | -1) : (side as 1 | -1);
  const wait = gun ? w.rng.range(170, 250) : w.rng.range(84, 136);
  switch (best) {
    case 'approach':
      a.gx = a.side * d.near;
      a.gy = 0;
      break;
    case 'flank':
      a.gx = a.side * wait * 0.8;
      a.gy = w.rng.sign() * w.rng.range(18, 34);
      break;
    case 'circle':
      a.gx = a.side * wait;
      a.gy = w.rng.range(-40, 40);
      break;
    case 'retreat':
      a.gx = a.side * (gun ? 230 : 150);
      a.gy = w.rng.range(-26, 26);
      break;
    default:
      a.gx = f.x - h.x;
      a.gy = f.y - h.y;
  }
  if (gun && a.token) {
    a.gx = a.side * w.rng.range(150, 230);
    a.gy = w.rng.range(-14, 14);
    // backed up against the edge of the screen there is no room to aim, so he comes forward and swings the gun instead
    const room = a.side < 0 ? h.x - w.cam - EDGE.foe : w.cam + VIEW_W - EDGE.foe - h.x;
    if (room < CLOSE + 4) {
      a.gx = a.side * 38;
      a.gy = w.rng.range(-6, 6);
    }
  }
}

function steer(w: World, f: Fighter, d: FoeDef, crowd: Fighter[]): void {
  const h = w.hero;
  const a = f.ai;
  let tx = h.x + a.gx;
  let ty = h.y + a.gy;
  if (a.goal === 'hold') {
    tx = f.x;
    ty = f.y;
  }
  const wild = f.kind === 'fiend';
  if (wild) {
    // never walks in a straight line
    tx += sin(w.tick * 0.13 + f.id * 1.7) * 44;
    ty += sin(w.tick * 0.19 + f.id * 2.9) * 30;
  }
  tx = Math.max(w.cam + EDGE.foe, Math.min(w.cam + VIEW_W - EDGE.foe, tx));
  ty = Math.max(FLOOR0 + 4, Math.min(FLOOR1 - 2, ty));
  // anyone with any sense gets off the rails when the bell goes
  if (!wild && tramDue(w)) ty = Math.max(TRAM.front + 6, ty);
  // to change sides, go round the hero and not through him
  const crossing = Math.sign(f.x - h.x) !== Math.sign(tx - h.x);
  if (crossing && Math.abs(f.x - h.x) < 60 && Math.abs(f.y - h.y) < 26) {
    ty = h.y + (f.y >= h.y ? 1 : -1) * 36;
    if (ty < FLOOR0 + 4 || ty > FLOOR1 - 2) ty = h.y - (ty - h.y);
  }
  let vx = tx - f.x;
  let vy = ty - f.y;
  // keep out of each other's way
  for (const o of crowd) {
    if (o === f || o.state === 'dead') continue;
    const ox = f.x - o.x;
    const oy = f.y - o.y;
    const q = len(ox, oy * 1.8);
    if (q < 44 && q > 0.01) {
      vx += (ox / q) * (44 - q) * 0.8;
      vy += (oy / q) * (44 - q) * 0.9;
    }
  }
  const hurry = a.token ? 1.18 : a.goal === 'retreat' ? 1.05 : 0.9;
  const sx = Math.abs(vx) < 5 ? 0 : Math.max(-1, Math.min(1, vx / 24)) * d.speed * hurry;
  const sy = Math.abs(vy) < 3 ? 0 : Math.max(-1, Math.min(1, vy / 12)) * d.speedY * hurry;
  f.vx = sx;
  f.vy = sy;
  const sp = len(sx, sy * 1.3);
  if (sp < 0.12) {
    f.vx = f.vy = 0;
    if (f.state !== 'idle') w.set(f, 'idle');
    w.play(f, 'idle');
  } else {
    if (f.state !== 'walk') w.set(f, 'walk');
    const quick = (f.kind === 'striker' || wild) && Math.abs(sx) > (wild ? 1.1 : 1.7) && Math.sign(sx) === f.face;
    w.play(f, quick ? 'run' : 'walk', quick ? 0.8 : Math.max(0.55, sp / 1.2) * (Math.sign(sx) === -f.face ? 0.9 : 1));
  }
}

function tryAttack(w: World, f: Fighter, d: FoeDef): boolean {
  const h = w.hero;
  const dist = Math.abs(h.x - f.x);
  const dy = Math.abs(h.y - f.y);
  if (f.kind === 'gunman' && dist > CLOSE && dy < 46 && w.onScreen(f.x, -20)) {
    w.set(f, 'act', 'aim');
    f.ai.pattern = 'aim';
    f.ai.aim = 0;
    f.ai.aimY = h.y;
    f.vx = f.vy = 0;
    w.events.push({ e: 'tell', id: f.id, x: f.x, y: f.y, z: f.h - 8, heavy: false }, { e: 'aim', id: f.id, x: f.x, y: f.y, z: 60, ticks: AIM_TRACK + AIM_LOCK });
    return true;
  }
  // now and then one of them forgets what he was doing and howls at the sky, which is the time to hit him
  if (f.kind === 'fiend' && dist > 50 && dist < 210 && w.rng.chance(0.012)) {
    f.vx = f.vy = 0;
    w.begin(f, 'fiend.scream', w.foeMove('fiend.scream'));
    w.events.push({ e: 'scream', id: f.id, x: f.x, y: f.y });
    return true;
  }
  let best = '';
  let bs = 0.42;
  for (const o of d.attacks) {
    if (dist < o.min || dist > o.max || dy > o.lane) continue;
    // repeat attacks lose their appeal; a grounded or airborne hero is not worth a big swing
    const s = o.want * (0.6 + d.nerve * 0.6) + w.rng.next() * 0.3 - (f.ai.last === o.move ? 0.12 : 0) - (h.z > 20 ? 0.3 : 0);
    if (s > bs) {
      bs = s;
      best = o.move;
    }
  }
  if (best === '') return false;
  f.ai.last = best;
  f.vx = f.vy = 0;
  w.begin(f, best, w.foeMove(best));
  return true;
}

export const AIM_TRACK = 30;
export const AIM_LOCK = 24;

/** Follow the hero with the bead, lock it, then fire down the locked line. Stepping off the line is the answer. */
function aiming(w: World, f: Fighter, d: FoeDef): void {
  const h = w.hero;
  const a = f.ai;
  f.vx = f.vy = 0;
  a.aim++;
  if (a.aim <= AIM_TRACK) {
    f.face = h.x >= f.x ? 1 : -1;
    a.aimY += Math.max(-1.1, Math.min(1.1, h.y - a.aimY));
    a.tx = h.x;
  }
  if (a.aim === AIM_TRACK) w.events.push({ e: 'tell', id: f.id, x: f.x, y: f.y, z: 60, heavy: true });
  if (a.aim === AIM_TRACK + AIM_LOCK) {
    w.play(f, 'shoot', 1, true);
    const run = Math.max(30, Math.abs(a.tx - f.x));
    w.fire(f, { slope: (a.aimY - f.y) / run, dmg: 12, z: 60, byHero: false, lane: 9 });
  }
  if (a.aim >= AIM_TRACK + AIM_LOCK + 26) {
    a.pattern = '';
    rest(w, f, d);
  }
}
/** The bead's far end, for the view. */
export function bead(f: Fighter): { locked: boolean; slope: number } | null {
  if (f.state !== 'act' || f.ai.pattern !== 'aim' || f.ai.aim > AIM_TRACK + AIM_LOCK) return null;
  return { locked: f.ai.aim > AIM_TRACK, slope: (f.ai.aimY - f.y) / Math.max(30, Math.abs(f.ai.tx - f.x)) };
}
export const inLane = sameLane;
