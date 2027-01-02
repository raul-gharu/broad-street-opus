/** Six bosses, each a small script of telegraphed patterns with an opening after every big one. */
import { FOES } from '../data/foes';
import type { HitDef } from '../data/moves';
import { choose } from './foes';
import { TRAM, falling, shock, tramDue, volley } from './hazards';
import { len, side, sin } from './num';
import { connects, sameLane } from './rules';
import type { BossKind, Fighter } from './types';
import { EDGE, FLOOR0, FLOOR1, VIEW_W } from './street';
import type { World } from './world';

const CHARGE: HitDef = { from: 0, to: 0, dmg: 20, weight: 'knock', x0: -10, x1: 40, z0: 10, z1: 80, lane: 17, push: 6, up: 4, stun: 0, sfx: 'slam' };
const SLAM: HitDef = { from: 0, to: 0, dmg: 18, weight: 'knock', x0: 0, x1: 0, z0: 0, z1: 14, lane: 0, push: 4.4, up: 4.4, stun: 0, sfx: 'slam' };
const DASHCUT: HitDef = { from: 0, to: 0, dmg: 7, weight: 'heavy', x0: -8, x1: 46, z0: 16, z1: 80, lane: 13, push: 2.6, stun: 24, sfx: 'baton' };
const LANDING: HitDef = { ...SLAM, dmg: 16, z1: 30, sfx: 'baton' };
const LUNGE: HitDef = { ...DASHCUT, dmg: 10, x1: 74, sfx: 'blade' };
const WHIRL: HitDef = { from: 0, to: 0, dmg: 5, weight: 'heavy', x0: 0, x1: 0, z0: 0, z1: 100, lane: 0, push: 3.4, stun: 20, sfx: 'kick' };
const HURL: HitDef = { from: 0, to: 0, dmg: 17, weight: 'knock', x0: 0, x1: 0, z0: 0, z1: 90, lane: 0, push: 7.5, up: 4.4, stun: 0, sfx: 'slam' };

/** Shares of full health at which each boss stops being polite. */
export const TURNS: Record<BossKind, readonly number[]> = { anvil: [0.5], magpie: [0.5], sable: [0.5], gauntlet: [0.5], tempest: [0.5], alderman: [0.66, 0.33] };
/** What each of them does when it happens, and how long it takes. */
const ROUSE: Record<BossKind, [anim: string, at: number, total: number]> = { anvil: ['roar', 27, 66], magpie: ['taunt', 24, 66], sable: ['taunt', 24, 66], gauntlet: ['taunt', 26, 66], tempest: ['call', 20, 64], alderman: ['taunt', 26, 72] };
/** Presses it takes to get out of Gauntlet's grip. */
export const MASH = 6;

export function stepBoss(w: World, b: Fighter): void {
  if (w.phase !== 'boss') return;
  const a = b.ai;
  // between moves he looks round for somebody worth his time
  if (b.state === 'idle' || b.state === 'walk') choose(w, b);
  w.as(a.who);
  const h = w.hero;
  if (a.cool > 0) a.cool--;
  if (a.due > 0) a.due--;
  if (w.tick % 90 === 0 && a.n > 0) a.n--;
  if (a.posture > 0 && b.state !== 'dazed') a.posture = Math.max(0, a.posture - 0.05);
  if (b.state === 'dazed') {
    b.vx = b.vy = 0;
    if (b.t > 130) {
      a.n = 0;
      a.cool = 20;
      w.set(b, 'idle', 'idle');
    }
    return;
  }
  if (b.state === 'fall' || b.state === 'down' || b.state === 'hurt') {
    a.pattern = '';
    return;
  }
  if (b.state === 'getup') {
    if (b.t > 28) a.cool = 14;
    return;
  }
  // enough of that: one display of temper, then harder patterns
  const turn = TURNS[b.kind as BossKind][a.phase];
  if (turn !== undefined && b.hp < b.max * turn && b.z === 0 && (b.state === 'idle' || b.state === 'walk')) {
    a.phase++;
    a.n = a.step = 0;
    const draws = b.kind === 'alderman' && a.phase === 2;
    start(w, b, draws ? 'draw' : 'rage', draws ? 'draw' : ROUSE[b.kind as BossKind][0]);
    b.invuln = draws ? 78 : 70;
    w.events.push({ e: 'bossphase', kind: w.stage.boss, turn: a.phase, x: b.x, y: b.y });
    return;
  }
  if (b.state === 'attack') {
    swing(w, b);
    return;
  }
  if (b.state === 'act') {
    a.tick++;
    ACTS[a.pattern]?.(w, b);
    return;
  }
  b.face = h.x >= b.x ? 1 : -1;
  if (h.state === 'dead' || h.hp <= 0) {
    drift(w, b, b.x, b.y);
    return;
  }
  CHOOSE[b.kind as BossKind](w, b);
}

// -------------------------------------------------------------- shared
function start(w: World, b: Fighter, pattern: string, anim: string): void {
  w.set(b, 'act', anim);
  b.ai.pattern = pattern;
  b.ai.tick = 0;
  b.vx = b.vy = 0;
}
function finish(w: World, b: Fighter, rest: number): void {
  b.ai.pattern = '';
  b.ai.cool = Math.round(rest * w.diff.rest * (b.stance !== '' ? 0.62 : b.ai.phase > 0 ? 0.8 : 1));
  b.vx = b.vy = 0;
  w.set(b, 'idle', 'idle');
}
function tell(w: World, b: Fighter, heavy = true): void {
  w.events.push({ e: 'tell', id: b.id, x: b.x, y: b.y, z: b.h - 8, heavy });
}
function drift(w: World, b: Fighter, tx: number, ty: number, rate = 1): void {
  const d = FOES[b.kind as keyof typeof FOES];
  tx = Math.max(w.cam + EDGE.foe, Math.min(w.cam + VIEW_W - EDGE.foe, tx));
  ty = Math.max(FLOOR0 + 4, Math.min(FLOOR1 - 2, ty));
  // he walks clear of the rails when the bell goes, but not out of the middle of a swing
  if (tramDue(w)) ty = Math.max(TRAM.front + 6, ty);
  const dx = tx - b.x;
  const dy = ty - b.y;
  b.vx = Math.abs(dx) < 4 ? 0 : Math.sign(dx) * Math.min(d.speed * rate, Math.abs(dx) * 0.12);
  b.vy = Math.abs(dy) < 2 ? 0 : Math.sign(dy) * Math.min(d.speedY * rate, Math.abs(dy) * 0.16);
  const sp = len(b.vx, b.vy);
  if (sp < 0.15) {
    if (b.state !== 'idle') w.set(b, 'idle');
    w.play(b, 'idle');
  } else {
    if (b.state !== 'walk') w.set(b, 'walk');
    w.play(b, 'walk', Math.max(0.6, sp / 1.3));
  }
}
function swing(w: World, b: Fighter): void {
  const m = b.move!;
  if (b.t === (m.tell ?? 0)) tell(w, b, !!m.heavy);
  if (m.step && b.t >= m.step[0] && b.t < m.step[1]) b.vx = (b.face * m.step[2]) / (m.step[1] - m.step[0]);
  else b.vx = 0;
  b.vy = b.t < m.hits[0]!.from - 10 ? Math.max(-0.5, Math.min(0.5, (w.hero.y - b.y) * 0.08)) : 0;
  if (b.moveId === 'gauntlet.hammer' && b.t === 20) {
    // the glove comes down and the road splits: one lane, or three once he is angry
    const dir = b.face;
    shock(w, b.x + dir * 50, b.y, dir, 17, 14);
    if (b.ai.phase > 0) for (const o of [-42, 42]) shock(w, b.x + dir * 50, b.y + o, dir, 27, 12);
  }
  if (b.moveId === 'gauntlet.hammer' && b.t === 36) w.events.push({ e: 'slam', x: b.x + b.face * 46, y: b.y, r: 40 }, { e: 'shake', amount: 0.45 });
  if (b.t < m.total) return;
  // Anvil follows a backhand with the haymaker
  if (b.moveId === 'anvil.backhand' && (b.ai.phase === 1 || w.rng.chance(0.55))) {
    b.face = w.hero.x >= b.x ? 1 : -1;
    w.begin(b, 'anvil.haymaker', w.foeMove('anvil.haymaker'));
    return;
  }
  // Gauntlet follows the back of his hand with the front of it
  if (b.moveId === 'gauntlet.backfist' && Math.abs(w.hero.x - b.x) < 120 && w.rng.chance(b.ai.phase > 0 ? 0.7 : 0.35)) {
    b.ai.last = 'reach';
    start(w, b, 'reach', 'reach');
    return;
  }
  const d = FOES[b.kind as keyof typeof FOES];
  finish(w, b, w.rng.range(d.cool[0], d.cool[1]));
}
/** Everything within an ellipse on the ground is caught unless it is in the air. */
function blast(w: World, b: Fighter, hit: HitDef, rx: number, ry: number): void {
  const q = (o: { x: number; y: number }): number => ((o.x - b.x) / rx) * ((o.x - b.x) / rx) + ((o.y - b.y) / ry) * ((o.y - b.y) / ry);
  for (const h of w.heroes) if (q(h) < 1 && h.z <= hit.z1) w.strike(b, h, hit, 'blast', { byHero: false, dir: h.x >= b.x ? 1 : -1 });
  w.as(b.ai.who);
  for (const p of w.props) if (p.state < 2 && q(p) < 1) w.hitProp(p, 99, side(p.x - b.x));
}
function ram(w: World, b: Fighter, hit: HitDef, key: string): void {
  for (const h of w.heroes) {
    const k = `${key}:${h.id}`;
    if (!b.struck.has(k) && connects(b, hit, h) && w.strike(b, h, hit, key, { byHero: false, dir: b.face })) b.struck.add(k);
  }
  w.as(b.ai.who);
  for (const p of w.props) if (p.state < 2 && Math.abs(p.x - b.x) < p.hw + 18 && sameLane(p.y, b.y, 16)) w.hitProp(p, 99, b.face);
}

/** Everybody too close to him when he loses his temper. */
function shove(w: World, b: Fighter): void {
  for (const h of w.heroes) if (h.hp > 0 && Math.abs(h.x - b.x) < 90 && sameLane(h.y, b.y, 40) && h.invuln === 0 && h.z === 0 && h.state !== 'dash') w.fling(h, (h.x < b.x ? -1 : 1) * 3.4, 2.6);
}

/** Someone he can get his hand on. */
const grabbable = (h: Fighter): boolean => h.invuln === 0 && h.z < 20 && !['dead', 'down', 'getup', 'fall', 'throw', 'gunfu', 'focus', 'held', 'win'].includes(h.state);
/** Keep the man he is holding at arm's length and off the floor. */
function pin(w: World, b: Fighter, lift: number): void {
  const h = w.hero;
  h.face = -b.face as 1 | -1;
  h.x = b.x + b.face * 36;
  h.y = b.y - 0.5;
  h.z = lift;
  h.vx = h.vy = h.vz = 0;
  h.invuln = 3; // nobody else gets a turn
}

const ACTS: Record<string, (w: World, b: Fighter) => void> = {
  intro: () => {},
  rage: (w, b) => {
    const [, at, total] = ROUSE[b.kind as BossKind];
    if (b.ai.tick === at) {
      w.events.push({ e: 'shake', amount: 0.5 });
      shove(w, b);
      if (b.kind === 'anvil') w.pending = [{ kind: 'brawler', from: 'L', at: w.waveT + 10, lane: 0.3 }, { kind: 'brawler', from: 'R', at: w.waveT + 60, lane: 0.7 }];
      if (b.kind === 'sable') w.pending = [{ kind: 'striker', from: 'L', at: w.waveT + 10, lane: 0.6 }, { kind: 'gunman', from: 'R', at: w.waveT + 90, lane: 0.2 }];
      if (b.kind === 'magpie') w.pending = [{ kind: 'striker', from: 'L', at: w.waveT + 10, lane: 0.4 }];
      if (b.kind === 'gauntlet') w.pending = [{ kind: 'thug', from: 'L', at: w.waveT + 10, lane: 0.6 }, { kind: 'fiend', from: 'R', at: w.waveT + 70, lane: 0.2 }];
      if (b.kind === 'tempest') w.pending = [{ kind: 'striker', from: 'L', at: w.waveT + 10, lane: 0.3 }, { kind: 'brawler', from: 'R', at: w.waveT + 80, lane: 0.7 }];
      if (b.kind === 'alderman') {
        // he owns the street, and that includes the switch
        w.lit = false;
        w.tramT = 240;
        w.events.push({ e: 'power', on: false });
        w.pending = [{ kind: 'thug', from: 'L', at: w.waveT + 40, lane: 0.7 }, { kind: 'thug', from: 'R', at: w.waveT + 130, lane: 0.4 }];
      }
    }
    if (b.ai.tick >= total) finish(w, b, 20);
  },
  // ------------------------------------------------------------ Anvil
  scrape: (w, b) => {
    const a = b.ai;
    const wind = a.phase > 0 ? 40 : 54;
    b.face = a.dir;
    if (a.tick < wind - 16) b.vy = Math.max(-0.7, Math.min(0.7, (w.hero.y - b.y) * 0.1));
    else b.vy = 0;
    if (a.tick === wind - 16) w.events.push({ e: 'lane', x0: b.x, x1: a.dir > 0 ? w.cam + VIEW_W : w.cam, y: b.y, ticks: 16 });
    if (a.tick === 6 || a.tick === 24) w.events.push({ e: 'step', id: b.id, x: b.x - b.face * 20, y: b.y, heavy: true });
    if (a.tick >= wind) {
      a.pattern = 'charge';
      a.tick = 0;
      b.struck.clear();
      w.play(b, 'charge', 1.15, true);
      w.events.push({ e: 'charge', id: b.id, x: b.x, y: b.y, dir: b.face });
    }
  },
  charge: (w, b) => {
    const a = b.ai;
    b.vx = b.face * (a.phase > 0 ? 7 : 6.2);
    b.vy = 0;
    ram(w, b, CHARGE, `charge${a.step}`);
    if (a.tick % 7 === 0) w.events.push({ e: 'step', id: b.id, x: b.x, y: b.y, heavy: true });
    const edge = b.face > 0 ? b.x >= w.cam + VIEW_W - EDGE.foe : b.x <= w.cam + EDGE.foe;
    if (!edge && a.tick < 130) return;
    w.events.push({ e: 'crash', x: b.x, y: b.y }, { e: 'shake', amount: 0.55 });
    b.vx = 0;
    if (a.phase > 0 && a.step === 0) {
      a.step = 1;
      a.dir = -b.face as 1 | -1;
      start(w, b, 'scrape', 'scrape');
      return;
    }
    a.step = 0;
    a.pattern = '';
    w.set(b, 'dazed', 'dazed');
    b.t = a.phase > 0 ? 40 : 20;
  },
  leap: (w, b) => {
    const a = b.ai;
    if (a.tick === 20) {
      a.tx = w.hero.x;
      a.ty = w.hero.y;
      w.events.push({ e: 'mark', x: a.tx, y: a.ty, r: 74, ticks: 44 });
    }
    if (a.tick === 28) {
      b.vz = 7.4;
      b.z = 1;
      b.vx = (a.tx - b.x) / 40;
      b.vy = (a.ty - b.y) / 40;
      w.events.push({ e: 'jump', id: b.id, x: b.x, y: b.y, heavy: true });
    }
    if (a.tick > 30 && b.z <= 0.01) {
      b.vx = b.vy = 0;
      b.z = 0;
      w.events.push({ e: 'slam', x: b.x, y: b.y, r: 78 }, { e: 'shake', amount: 0.62 });
      blast(w, b, SLAM, 78, 32);
      a.step++;
      if (a.phase > 0 && a.step < 3) start(w, b, 'leap', 'leap');
      else {
        a.step = 0;
        a.pattern = 'recover';
        a.tick = 0;
        w.play(b, 'slam', 1, true);
      }
    }
  },
  recover: (w, b) => {
    if (b.ai.tick >= (b.ai.phase > 0 ? 58 : 66)) finish(w, b, 40);
    else if (b.ai.tick > 24 && b.anim === 'slam' && b.animT > 45) w.play(b, 'idle');
  },
  // ------------------------------------------------------------ Magpie
  ready: (w, b) => {
    const a = b.ai;
    const wind = a.phase > 0 ? 20 : 28;
    if (a.tick < wind - 10) {
      b.vy = Math.max(-1.8, Math.min(1.8, (w.hero.y - b.y) * 0.22));
      b.face = w.hero.x >= b.x ? 1 : -1;
    } else b.vy = 0;
    if (a.tick === wind - 10) {
      const to = b.face > 0 ? Math.min(w.cam + VIEW_W - EDGE.foe, w.hero.x + 150) : Math.max(w.cam + EDGE.foe, w.hero.x - 150);
      a.tx = to;
      w.events.push({ e: 'lane', x0: b.x, x1: to, y: b.y, ticks: 12 });
      tell(w, b);
    }
    if (a.tick >= wind) {
      a.pattern = 'cut';
      a.tick = 0;
      b.struck.clear();
      w.play(b, 'dash', 1, true);
      w.events.push({ e: 'dash', id: b.id, x: b.x, y: b.y, heavy: true });
    }
  },
  cut: (w, b) => {
    const a = b.ai;
    b.vx = b.face * 11;
    b.invuln = 2;
    ram(w, b, b.kind === 'alderman' ? LUNGE : DASHCUT, 'cut');
    if (a.tick % 2 === 0) w.events.push({ e: 'ghost', id: b.id });
    const past = b.face > 0 ? b.x >= a.tx : b.x <= a.tx;
    if (!past && a.tick < 50) return;
    b.vx = 0;
    a.step++;
    if (a.step < (b.kind === 'alderman' ? 3 : a.phase > 0 ? 4 : 3)) {
      start(w, b, 'ready', 'ready');
      return;
    }
    a.step = 0;
    a.pattern = 'winded';
    a.tick = 0;
    w.play(b, 'dazed', 1, true);
  },
  winded: (w, b) => {
    if (b.ai.tick > (b.ai.phase > 0 ? 46 : 60)) finish(w, b, 24);
  },
  counter: (w, b) => {
    const a = b.ai;
    if (a.tick === 1) w.events.push({ e: 'counter', id: b.id, x: b.x, y: b.y, on: true });
    b.face = w.hero.x >= b.x ? 1 : -1;
    if (a.tick > 84) {
      w.events.push({ e: 'counter', id: b.id, x: b.x, y: b.y, on: false });
      start(w, b, 'taunt', 'taunt');
    }
  },
  taunt: (w, b) => {
    if (b.ai.tick > 52) finish(w, b, 20);
  },
  riposte: (w, b) => {
    w.events.push({ e: 'counter', id: b.id, x: b.x, y: b.y, on: false });
    b.ai.pattern = '';
    b.face = w.hero.x >= b.x ? 1 : -1;
    b.invuln = 14;
    w.begin(b, `${b.kind}.riposte`, w.foeMove(`${b.kind}.riposte`));
  },
  dive: (w, b) => {
    const a = b.ai;
    if (a.tick === 6) {
      b.vz = 8.6;
      b.z = 1;
      b.vx = b.vy = 0;
      w.events.push({ e: 'jump', id: b.id, x: b.x, y: b.y, heavy: false });
    }
    if (a.tick === 16) {
      a.tx = w.hero.x;
      a.ty = w.hero.y;
      w.events.push({ e: 'mark', x: a.tx, y: a.ty, r: 54, ticks: 36 });
    }
    if (a.tick > 16 && b.z > 0) {
      b.vx = (a.tx - b.x) * 0.12;
      b.vy = (a.ty - b.y) * 0.12;
      if (a.tick % 3 === 0) w.events.push({ e: 'ghost', id: b.id });
    }
    if (a.tick > 10 && b.z <= 0.01) {
      b.z = 0;
      b.vx = b.vy = 0;
      w.events.push({ e: 'slam', x: b.x, y: b.y, r: 54 }, { e: 'shake', amount: 0.35 });
      blast(w, b, LANDING, 56, 24);
      a.pattern = 'winded';
      a.tick = 0;
      w.play(b, 'dazed', 1, true);
    }
  },
  // ------------------------------------------------------------ everybody quick
  slip: (w, b) => {
    // backs off out of a beating: Magpie dashes, Sable rolls, Tempest runs, and the Alderman simply is not there any more
    const [, speed, ticks, turned] = SLIP[b.kind as BossKind]!;
    b.invuln = 2;
    b.vx = b.ai.dir * speed * Math.max(0.25, 1 - b.ai.tick / 34);
    b.vy = b.ai.way * 1.4;
    b.face = turned ? b.ai.dir : (-b.ai.dir as 1 | -1);
    if (b.ai.tick % 3 === 0) w.events.push({ e: 'ghost', id: b.id });
    if (b.ai.tick > ticks) {
      b.ai.n = 0;
      finish(w, b, 6);
    }
  },
  // ------------------------------------------------------------ Sable
  burst: (w, b) => {
    const a = b.ai;
    const lock = a.phase > 0 ? 30 : 38;
    b.vx = b.vy = 0;
    if (a.tick <= lock - 12) {
      b.face = w.hero.x >= b.x ? 1 : -1;
      a.aimY += Math.max(-1.6, Math.min(1.6, w.hero.y - a.aimY));
      a.aim = Math.max(40, Math.abs(w.hero.x - b.x));
    }
    if (a.tick === lock - 12) tell(w, b);
    for (let i = 0; i < 3; i++) {
      if (a.tick === lock + i * 10) {
        w.play(b, 'shoot', 1, true);
        // later rounds walk towards where the hero has gone
        if (i > 0) a.aimY += Math.max(-9, Math.min(9, w.hero.y - a.aimY));
        w.fire(b, { slope: (a.aimY - b.y) / a.aim, dmg: 7, z: 62, byHero: false, lane: 8 });
      }
    }
    if (a.tick < lock + 34) return;
    a.step++;
    if (a.step >= 2) {
      a.step = 0;
      start(w, b, 'reload', 'reload');
    } else finish(w, b, 26);
  },
  fan: (w, b) => {
    const a = b.ai;
    b.vx = b.vy = 0;
    if (a.tick === 1) {
      a.aimY = w.hero.y;
      a.aim = Math.max(60, Math.abs(w.hero.x - b.x));
    }
    if (a.tick === 26) tell(w, b);
    if (a.tick === 44) {
      w.play(b, 'shoot', 1, true);
      for (const o of FAN) w.fire(b, { slope: (a.aimY + o - b.y) / a.aim, dmg: 12, z: 62, byHero: false, lane: 7 });
      w.events.push({ e: 'shake', amount: 0.3 });
    }
    if (a.tick > 70) finish(w, b, 24);
  },
  reload: (w, b) => {
    if (b.ai.tick >= 60) finish(w, b, 10);
  },
  // ------------------------------------------------------------ Gauntlet
  guard: (w, b) => {
    const a = b.ai;
    const h = w.hero;
    const dx = Math.abs(h.x - b.x);
    b.face = h.x >= b.x ? 1 : -1;
    b.vx = dx > 62 ? b.face * 1.05 : 0;
    b.vy = Math.max(-0.7, Math.min(0.7, (h.y - b.y) * 0.1));
    // enough knocking on the door: he opens it
    const near = dx < 88 && sameLane(h.y, b.y, 15);
    if ((a.step >= 4 && near) || (a.tick > 54 && near)) {
      a.pattern = '';
      a.step = 0;
      w.begin(b, 'gauntlet.backfist', w.foeMove('gauntlet.backfist'));
      return;
    }
    if (a.tick > (a.phase > 0 ? 96 : 130)) finish(w, b, 8);
  },
  reach: (w, b) => {
    const a = b.ai;
    const wind = a.phase > 0 ? 31 : 36;
    if (a.tick < wind - 10) {
      b.face = w.hero.x >= b.x ? 1 : -1;
      b.vy = Math.max(-0.9, Math.min(0.9, (w.hero.y - b.y) * 0.12));
    } else b.vy = 0;
    if (a.tick === 8) tell(w, b);
    if (a.tick < wind) return;
    a.pattern = 'grasp';
    a.tick = 0;
    w.play(b, 'grasp', 1, true);
    w.events.push({ e: 'dash', id: b.id, x: b.x, y: b.y, heavy: true });
  },
  grasp: (w, b) => {
    const a = b.ai;
    const h = w.hero;
    b.vx = a.tick < 13 ? b.face * 7.4 : 0;
    const ahead = (h.x - b.x) * b.face;
    if (a.tick >= 2 && a.tick <= 15 && grabbable(h) && ahead > -8 && ahead < 60 && sameLane(h.y, b.y, 15)) {
      if (w.held) w.release();
      w.mash = 0;
      w.input.clear();
      w.set(h, 'held', 'seized');
      start(w, b, 'seize', 'seize');
      pin(w, b, 15);
      w.events.push({ e: 'seize', on: true, x: h.x, y: h.y }, { e: 'shake', amount: 0.25 });
      return;
    }
    // missed, and his whole weight went with it
    if (a.tick > 40) finish(w, b, 34);
  },
  seize: (w, b) => {
    const a = b.ai;
    // whoever he had hold of has gone home
    if (w.empty[w.hero.ai.who]) return finish(w, b, 40);
    b.vx = b.vy = 0;
    pin(w, b, 15 + sin(a.tick * 0.5) * 1.5);
    if (w.mash >= MASH) {
      letGo(w, b);
      w.hero.stun = 8;
      w.set(w.hero, 'hurt', 'hurt1');
      w.hero.vx = b.face * 2.6;
      w.hero.invuln = 40;
      w.stagger(b, 58);
      return;
    }
    if (a.tick < (a.phase > 0 ? 50 : 62)) return;
    a.pattern = 'hurl';
    a.tick = 0;
    w.play(b, 'hurl', 1, true);
  },
  hurl: (w, b) => {
    const a = b.ai;
    if (w.empty[w.hero.ai.who]) return finish(w, b, 40);
    if (a.tick < 10) pin(w, b, 18);
    if (a.tick === 10) {
      letGo(w, b);
      w.hero.z = 20;
      w.strike(b, w.hero, HURL, 'gauntlet.hurl', { byHero: false, dir: b.face, force: true });
    }
    if (a.tick > 46) finish(w, b, 40);
  },
  // ------------------------------------------------------------ Tempest
  coil: (w, b) => {
    const a = b.ai;
    b.face = w.hero.x >= b.x ? 1 : -1;
    b.vx = b.vy = 0;
    if (a.tick === 8) tell(w, b);
    if (a.tick < (a.phase > 0 ? 30 : 36)) return;
    a.pattern = 'whirl';
    a.tick = 0;
    b.struck.clear();
    w.play(b, 'whirl', 1, true);
    w.events.push({ e: 'pull', x: b.x, y: b.y });
  },
  whirl: (w, b) => {
    const a = b.ai;
    const h = w.hero;
    const fast = a.phase > 0 ? 2.5 : 2.05;
    const dx = h.x - b.x;
    const dy = h.y - b.y;
    b.vx = Math.max(-fast, Math.min(fast, dx * 0.05));
    b.vy = Math.max(-1.1, Math.min(1.1, dy * 0.06));
    if (a.tick % 10 === 0) w.events.push({ e: 'pull', x: b.x, y: b.y });
    for (const o of w.heroes) {
      const ox = o.x - b.x;
      const oy = o.y - b.y;
      const key = `whirl${Math.floor(a.tick / 24)}:${o.id}`;
      const near = (ox / 50) * (ox / 50) + (oy / 22) * (oy / 22) < 1;
      // the wind drags at anyone close, and dashing is the way out of it
      if (Math.abs(ox) < 210 && Math.abs(oy) < 70 && o.z < 30 && o.state !== 'dash' && o.state !== 'fall' && o.state !== 'down' && o.state !== 'getup' && o.state !== 'dead') {
        o.x -= Math.sign(ox) * (a.phase > 0 ? 0.8 : 0.6);
        o.y -= Math.sign(oy) * 0.2;
      }
      if (!b.struck.has(key) && near && o.z < 60 && w.strike(b, o, WHIRL, 'tempest.whirl', { byHero: false, dir: ox >= 0 ? 1 : -1 })) b.struck.add(key);
    }
    w.as(a.who);
    for (const p of w.props) if (p.state < 2 && Math.abs(p.x - b.x) < p.hw + 34 && sameLane(p.y, b.y, 18)) w.hitProp(p, 99, side(p.x - b.x));
    if (a.phase > 0 && a.tick % 46 === 20) falling(w, 'tile', h.x + w.rng.range(-50, 50), h.y + w.rng.range(-20, 20), 50, 11);
    if (a.tick < (a.phase > 0 ? 150 : 118)) return;
    // round and round, and then the street keeps going without him
    w.stagger(b, 16);
  },
  call: (w, b) => {
    const a = b.ai;
    const h = w.hero;
    b.vx = b.vy = 0;
    const tiles = a.phase > 0 ? 6 : 4;
    for (let i = 0; i < tiles; i++) {
      if (a.tick === 20 + i * 7) {
        // the first is for where he is; the rest are for where he might go
        const x = i === 0 ? h.x : h.x + [0, 78, -78, 30, 130, -130][i]! + w.rng.range(-16, 16);
        falling(w, 'tile', x, h.y + (i === 0 ? 0 : w.rng.range(-34, 34)), 50 + i * 3, 13);
      }
    }
    if (a.tick >= 64) finish(w, b, 26);
  },
  // ------------------------------------------------------------ The Alderman
  order: (w, b) => {
    const a = b.ai;
    b.vx = b.vy = 0;
    if (a.tick <= 12) b.face = w.hero.x >= b.x ? 1 : -1;
    if (a.tick === 12) {
      const from = (b.face > 0 ? 1 : -1) as 1 | -1;
      const y = w.hero.y;
      const lanes = a.phase > 0 ? [y, y + 32, y - 32] : [y, y + (y > (FLOOR0 + FLOOR1) / 2 ? -32 : 32)];
      lanes.forEach((l, i) => {
        if (l > FLOOR0 && l < FLOOR1) volley(w, l, from, 44 + i * 13, 13);
      });
    }
    if (a.tick >= 70) finish(w, b, 30);
  },
  draw: (w, b) => {
    const a = b.ai;
    b.vx = b.vy = 0;
    if (a.tick === 30) {
      b.stance = '2';
      w.events.push({ e: 'draw', x: b.x, y: b.y }, { e: 'shake', amount: 0.5 });
      // the street comes back on, all of it at once, and there he is
      if (!w.lit) {
        w.lit = true;
        w.events.push({ e: 'power', on: true });
      }
      shove(w, b);
    }
    if (a.tick >= 74) finish(w, b, 16);
  },
  sky: (w, b) => {
    const a = b.ai;
    const h = w.hero;
    b.vx = b.vy = 0;
    for (let i = 0; i < 5; i++) if (a.tick === 14 + i * 9) falling(w, 'bolt', i === 0 || i === 3 ? h.x : h.x + [0, 90, -90, 0, 160][i]! * (w.rng.chance(0.5) ? 1 : -1), i === 0 || i === 3 ? h.y : h.y + w.rng.range(-30, 30), 48, 16, 38);
    if (a.tick >= 70) finish(w, b, 26);
  },
};
function letGo(w: World, b: Fighter): void {
  w.hero.invuln = 0;
  w.events.push({ e: 'seize', on: false, x: w.hero.x, y: w.hero.y });
  b.vx = 0;
}
export const FAN = [-30, 0, 30] as const;

/** Where a boss is about to shoot, for the view: slopes of each line and whether they are locked. */
export function bossBeads(b: Fighter): { locked: boolean; slopes: number[] } | null {
  const a = b.ai;
  if (b.state !== 'act') return null;
  if (a.pattern === 'burst') {
    const lock = a.phase > 0 ? 30 : 38;
    if (a.tick > lock + 21 || a.aim <= 0) return null;
    return { locked: a.tick > lock - 12, slopes: [(a.aimY - b.y) / a.aim] };
  }
  if (a.pattern === 'fan' && a.tick < 45 && a.aim > 0) return { locked: a.tick > 26, slopes: FAN.map((o) => (a.aimY + o - b.y) / a.aim) };
  return null;
}

// -------------------------------------------------------------- choosing
function anvil(w: World, b: Fighter): void {
  const h = w.hero;
  const a = b.ai;
  const dx = Math.abs(h.x - b.x);
  const dy = Math.abs(h.y - b.y);
  if (a.cool > 0) {
    drift(w, b, h.x - Math.sign(h.x - b.x) * 90, h.y, 0.8);
    return;
  }
  if (dx < 84 && dy < 14 && a.last !== 'swing2') {
    a.last = a.last === 'swing' ? 'swing2' : 'swing';
    const id = w.rng.chance(0.6) ? 'anvil.backhand' : 'anvil.haymaker';
    w.begin(b, id, w.foeMove(id));
    return;
  }
  const far = dx > 150;
  const roll = w.rng.next();
  if ((far && roll < 0.62) || (!far && a.last !== 'charge' && roll < 0.35)) {
    a.last = 'charge';
    a.dir = h.x >= b.x ? 1 : -1;
    a.step = 0;
    start(w, b, 'scrape', 'scrape');
    tell(w, b);
    return;
  }
  if (roll < 0.8 || dx > 110) {
    a.last = 'leap';
    a.step = 0;
    start(w, b, 'leap', 'leap');
    tell(w, b);
    return;
  }
  a.last = '';
  drift(w, b, h.x - Math.sign(h.x - b.x) * 58, h.y);
}

/** How each quick boss gets out of trouble: drawing, speed, ticks, and whether he turns his back to do it. */
const SLIP: Partial<Record<BossKind, [anim: string, speed: number, ticks: number, turned: boolean]>> = { magpie: ['dash', 8, 20, false], sable: ['roll', 5.2, 29, true], tempest: ['run', 6.4, 24, true], alderman: ['walk', 7, 20, false] };
function slipAway(w: World, b: Fighter): void {
  const a = b.ai;
  const room = b.x - w.cam;
  a.dir = room < 130 ? 1 : room > VIEW_W - 130 ? -1 : b.x < w.hero.x ? -1 : 1;
  a.way = b.y > (FLOOR0 + FLOOR1) / 2 ? -1 : 1;
  start(w, b, 'slip', SLIP[b.kind as BossKind]![0]);
}

function magpie(w: World, b: Fighter): void {
  const h = w.hero;
  const a = b.ai;
  const dx = Math.abs(h.x - b.x);
  const dy = Math.abs(h.y - b.y);
  if (a.n >= 5) {
    slipAway(w, b);
    return;
  }
  if (a.cool > 0) {
    // prowls in a wide arc, never standing still for long
    const s = b.x < h.x ? -1 : 1;
    drift(w, b, h.x + s * (120 + 30 * sin(w.tick * 0.03)), h.y + sin(w.tick * 0.045) * 34, 0.95);
    return;
  }
  const r = w.rng.next();
  if (a.phase > 0 && r < 0.26 && a.last !== 'dive') {
    a.last = 'dive';
    start(w, b, 'dive', 'leap');
    return;
  }
  if (r < 0.5 && a.last !== 'cuts') {
    a.last = 'cuts';
    a.step = 0;
    start(w, b, 'ready', 'ready');
    return;
  }
  if (r < 0.68 && a.last !== 'counter' && dx < 170) {
    a.last = 'counter';
    start(w, b, 'counter', 'counter');
    return;
  }
  if (dx < 96 && dy < 14) {
    const id = r > 0.84 ? 'magpie.cross' : 'magpie.twin';
    a.last = id;
    w.begin(b, id, w.foeMove(id));
    return;
  }
  drift(w, b, h.x - Math.sign(h.x - b.x) * 74, h.y, 1.3);
  if (dx < 130 && dy < 10 && r > 0.95) {
    a.last = 'magpie.cross';
    w.begin(b, 'magpie.cross', w.foeMove('magpie.cross'));
  }
}

function sable(w: World, b: Fighter): void {
  const h = w.hero;
  const a = b.ai;
  const dx = Math.abs(h.x - b.x);
  const dy = Math.abs(h.y - b.y);
  // reads a big swing and rolls under it
  const threat = h.state === 'attack' && !!h.move?.heavy && h.t < 6 && dx < 90 && dy < 22;
  if (a.n >= 5 || (threat && w.rng.chance(0.1))) {
    slipAway(w, b);
    return;
  }
  if (a.cool > 0) {
    const s = b.x < h.x ? -1 : 1;
    drift(w, b, h.x + s * 150, h.y + sin(w.tick * 0.03) * 26, 0.85);
    return;
  }
  const r = w.rng.next();
  if (dx > 110) {
    if (a.phase > 0 && r < 0.36 && a.last !== 'fan') {
      a.last = 'fan';
      a.aim = 0;
      start(w, b, 'fan', 'aim');
      return;
    }
    if (r < 0.66 && dy < 60) {
      a.last = 'burst';
      a.aimY = h.y;
      a.aim = dx;
      start(w, b, 'burst', 'aim');
      return;
    }
  }
  if (dx < 74 && dy < 13) {
    const id = r < 0.62 ? 'sable.string' : 'sable.whip';
    a.last = id;
    w.begin(b, id, w.foeMove(id));
    return;
  }
  drift(w, b, h.x - Math.sign(h.x - b.x) * 62, h.y, 1.45);
}

function gauntlet(w: World, b: Fighter): void {
  const h = w.hero;
  const a = b.ai;
  const dx = Math.abs(h.x - b.x);
  const dy = Math.abs(h.y - b.y);
  const guard = (): void => {
    a.last = 'guard';
    a.n = a.step = 0;
    start(w, b, 'guard', 'guard');
  };
  // he does not run from a beating: he puts the glove up
  if (a.n >= 5) {
    guard();
    return;
  }
  if (a.cool > 0) {
    drift(w, b, h.x - Math.sign(h.x - b.x) * 104, h.y, 0.85);
    return;
  }
  const r = w.rng.next();
  // the ground has to split every so often, or nobody would remember him
  if (a.due <= 0 && dx < 330) {
    a.due = a.phase > 0 ? 330 : 430;
    a.last = 'gauntlet.hammer';
    w.begin(b, a.last, w.foeMove(a.last));
    return;
  }
  if (dx < 104 && dy < 15 && a.last !== 'reach' && r < 0.34) {
    a.last = 'reach';
    start(w, b, 'reach', 'reach');
    return;
  }
  if (dx < 92 && dy < 15) {
    const id = r < 0.7 && a.last !== 'gauntlet.backfist' ? 'gauntlet.backfist' : 'gauntlet.hammer';
    a.last = id;
    w.begin(b, id, w.foeMove(id));
    return;
  }
  if (dx > 100 && r > 0.965 && a.last !== 'guard') {
    guard();
    return;
  }
  drift(w, b, h.x - Math.sign(h.x - b.x) * 66, h.y, 1.35);
}

function tempest(w: World, b: Fighter): void {
  const h = w.hero;
  const a = b.ai;
  const dx = Math.abs(h.x - b.x);
  const dy = Math.abs(h.y - b.y);
  if (a.n >= 5) {
    slipAway(w, b);
    return;
  }
  if (a.cool > 0) {
    const s = b.x < h.x ? -1 : 1;
    drift(w, b, h.x + s * (130 + 40 * sin(w.tick * 0.04)), h.y + sin(w.tick * 0.055) * 38, 1);
    return;
  }
  const r = w.rng.next();
  // he calls the roofs down whenever it has been too quiet, from far enough off to enjoy it
  if (a.due <= 0) {
    if (dx < 84) {
      slipAway(w, b);
      return;
    }
    a.due = a.phase > 0 ? 380 : 480;
    a.last = 'call';
    start(w, b, 'call', 'call');
    tell(w, b);
    return;
  }
  if (r > (dx < 150 ? 0.9 : 0.97) && a.last !== 'coil') {
    a.last = 'coil';
    start(w, b, 'coil', 'coil');
    return;
  }
  if (dx > 72 && dx < 124 && dy < 13 && a.last !== 'tempest.axe' && r < 0.3) {
    a.last = 'tempest.axe';
    w.begin(b, a.last, w.foeMove(a.last));
    return;
  }
  if (dx < 78 && dy < 13) {
    const id = r < 0.56 ? 'tempest.combo' : 'tempest.sweep';
    a.last = id;
    w.begin(b, id, w.foeMove(id));
    return;
  }
  drift(w, b, h.x - Math.sign(h.x - b.x) * 62, h.y, 1.3);
}

function alderman(w: World, b: Fighter): void {
  const h = w.hero;
  const a = b.ai;
  const dx = Math.abs(h.x - b.x);
  const dy = Math.abs(h.y - b.y);
  const armed = a.phase >= 2;
  if (a.n >= 5) {
    slipAway(w, b);
    return;
  }
  if (a.cool > 0) {
    const s = b.x < h.x ? -1 : 1;
    drift(w, b, h.x + s * (armed ? 120 : 150), h.y + sin(w.tick * 0.035) * 24, armed ? 1.15 : 0.8);
    return;
  }
  const r = w.rng.next();
  const go = (id: string): void => {
    a.last = id;
    w.begin(b, id, w.foeMove(id));
  };
  // somebody else does his shooting for him, until the night starts doing it instead
  if (a.due <= 0) {
    if (dx < 96) {
      slipAway(w, b);
      return;
    }
    a.due = armed ? 400 : a.phase > 0 ? 360 : 440;
    a.last = armed ? 'sky' : 'order';
    start(w, b, a.last, a.last);
    tell(w, b);
    return;
  }
  if (armed) {
    if (dx > 90 && r > 0.95 && a.last !== 'cuts') {
      a.last = 'cuts';
      a.step = 0;
      start(w, b, 'ready', 'ready');
      return;
    }
    if (dx < 92 && dy < 15) {
      go(r < 0.5 ? 'alderman.flurry' : 'alderman.slash');
      return;
    }
    drift(w, b, h.x - Math.sign(h.x - b.x) * 76, h.y, 1.7);
    return;
  }
  if (dx < 150 && r > 0.94 && a.last !== 'counter') {
    a.last = 'counter';
    start(w, b, 'counter', 'counter');
    return;
  }
  if (dx < 108 && dy < 11 && r < 0.4 && a.last !== 'alderman.thrust') {
    go('alderman.thrust');
    return;
  }
  if (dx < 88 && dy < 14) {
    go('alderman.strike');
    return;
  }
  drift(w, b, h.x - Math.sign(h.x - b.x) * 74, h.y, 1.35);
}

const CHOOSE: Record<BossKind, (w: World, b: Fighter) => void> = { anvil, magpie, sable, gauntlet, tempest, alderman };
