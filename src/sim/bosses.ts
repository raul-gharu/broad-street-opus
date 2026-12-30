/** Three bosses, each a small script of telegraphed patterns with an opening after every big one. */
import { FOES } from '../data/foes';
import type { HitDef } from '../data/moves';
import { connects, sameLane } from './rules';
import type { Fighter } from './types';
import { EDGE, FLOOR0, FLOOR1, VIEW_W, type World } from './world';

const CHARGE: HitDef = { from: 0, to: 0, dmg: 20, weight: 'knock', x0: -10, x1: 40, z0: 10, z1: 80, lane: 17, push: 6, up: 4, stun: 0, sfx: 'slam' };
const SLAM: HitDef = { from: 0, to: 0, dmg: 18, weight: 'knock', x0: 0, x1: 0, z0: 0, z1: 14, lane: 0, push: 4.4, up: 4.4, stun: 0, sfx: 'slam' };
const DASHCUT: HitDef = { from: 0, to: 0, dmg: 7, weight: 'heavy', x0: -8, x1: 46, z0: 16, z1: 80, lane: 13, push: 2.6, stun: 24, sfx: 'baton' };
const LANDING: HitDef = { ...SLAM, dmg: 16, z1: 30, sfx: 'baton' };

const phase2 = (b: Fighter): boolean => b.hp < b.max * 0.5;

export function stepBoss(w: World, b: Fighter): void {
  if (w.phase !== 'boss') return;
  const a = b.ai;
  const h = w.hero;
  if (a.cool > 0) a.cool--;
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
  // half health: one roar, then harder patterns
  if (phase2(b) && a.phase === 0 && b.z === 0 && (b.state === 'idle' || b.state === 'walk')) {
    a.phase = 1;
    start(w, b, 'rage', b.kind === 'anvil' ? 'roar' : 'taunt');
    b.invuln = 70;
    w.events.push({ e: 'bossphase', kind: w.stage.boss, x: b.x, y: b.y });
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
  if (h.state === 'dead' || w.hero.hp <= 0) {
    drift(w, b, b.x, b.y);
    return;
  }
  if (b.kind === 'anvil') anvil(w, b);
  else if (b.kind === 'magpie') magpie(w, b);
  else sable(w, b);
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
  b.ai.cool = Math.round(rest * w.diff.rest * (b.ai.phase ? 0.8 : 1));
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
  const dx = tx - b.x;
  const dy = ty - b.y;
  b.vx = Math.abs(dx) < 4 ? 0 : Math.sign(dx) * Math.min(d.speed * rate, Math.abs(dx) * 0.12);
  b.vy = Math.abs(dy) < 2 ? 0 : Math.sign(dy) * Math.min(d.speedY * rate, Math.abs(dy) * 0.16);
  const sp = Math.hypot(b.vx, b.vy);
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
  if (b.t < m.total) return;
  // Anvil follows a backhand with the haymaker
  if (b.moveId === 'anvil.backhand' && (b.ai.phase === 1 || w.rng.chance(0.55))) {
    b.face = w.hero.x >= b.x ? 1 : -1;
    w.begin(b, 'anvil.haymaker', w.foeMove('anvil.haymaker'));
    return;
  }
  const d = FOES[b.kind as keyof typeof FOES];
  finish(w, b, w.rng.range(d.cool[0], d.cool[1]));
}
/** Everything within an ellipse on the ground is caught unless it is in the air. */
function blast(w: World, b: Fighter, hit: HitDef, rx: number, ry: number): void {
  const h = w.hero;
  const q = ((h.x - b.x) / rx) ** 2 + ((h.y - b.y) / ry) ** 2;
  if (q < 1 && h.z <= hit.z1) w.strike(b, h, hit, 'blast', { byHero: false, dir: h.x >= b.x ? 1 : -1 });
  for (const p of w.props) if (p.state < 2 && ((p.x - b.x) / rx) ** 2 + ((p.y - b.y) / ry) ** 2 < 1) w.hitProp(p, 99, Math.sign(p.x - b.x) || 1);
}
function ram(w: World, b: Fighter, hit: HitDef, key: string): void {
  const h = w.hero;
  if (!b.struck.has(key) && connects(b, hit, h) && w.strike(b, h, hit, key, { byHero: false, dir: b.face })) b.struck.add(key);
  for (const p of w.props) if (p.state < 2 && Math.abs(p.x - b.x) < p.hw + 18 && sameLane(p.y, b.y, 16)) w.hitProp(p, 99, b.face);
}

const ACTS: Record<string, (w: World, b: Fighter) => void> = {
  intro: () => {},
  rage: (w, b) => {
    const at = b.kind === 'anvil' ? 27 : 24;
    if (b.ai.tick === at) {
      w.events.push({ e: 'shake', amount: 0.5 });
      if (Math.abs(w.hero.x - b.x) < 90 && sameLane(w.hero.y, b.y, 40) && w.hero.invuln === 0 && w.hero.z === 0 && w.hero.state !== 'dash') w.fling(w.hero, (w.hero.x < b.x ? -1 : 1) * 3.4, 2.6);
      if (b.kind === 'anvil') w.pending = [{ kind: 'brawler', from: 'L', at: w.waveT + 10, lane: 0.3 }, { kind: 'brawler', from: 'R', at: w.waveT + 60, lane: 0.7 }];
      if (b.kind === 'sable') w.pending = [{ kind: 'striker', from: 'L', at: w.waveT + 10, lane: 0.6 }, { kind: 'gunman', from: 'R', at: w.waveT + 90, lane: 0.2 }];
      if (b.kind === 'magpie') w.pending = [{ kind: 'striker', from: 'L', at: w.waveT + 10, lane: 0.4 }];
    }
    if (b.ai.tick >= 66) finish(w, b, 20);
  },
  // ------------------------------------------------------------ Anvil
  scrape: (w, b) => {
    const a = b.ai;
    const wind = a.phase ? 40 : 54;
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
    b.vx = b.face * (a.phase ? 7 : 6.2);
    b.vy = 0;
    ram(w, b, CHARGE, `charge${a.step}`);
    if (a.tick % 7 === 0) w.events.push({ e: 'step', id: b.id, x: b.x, y: b.y, heavy: true });
    const edge = b.face > 0 ? b.x >= w.cam + VIEW_W - EDGE.foe : b.x <= w.cam + EDGE.foe;
    if (!edge && a.tick < 130) return;
    w.events.push({ e: 'crash', x: b.x, y: b.y }, { e: 'shake', amount: 0.55 });
    b.vx = 0;
    if (a.phase && a.step === 0) {
      a.step = 1;
      a.dir = -b.face as 1 | -1;
      start(w, b, 'scrape', 'scrape');
      return;
    }
    a.step = 0;
    a.pattern = '';
    w.set(b, 'dazed', 'dazed');
    b.t = a.phase ? 40 : 20;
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
      if (a.phase && a.step < 3) start(w, b, 'leap', 'leap');
      else {
        a.step = 0;
        a.pattern = 'recover';
        a.tick = 0;
        w.play(b, 'slam', 1, true);
      }
    }
  },
  recover: (w, b) => {
    if (b.ai.tick >= (b.ai.phase ? 58 : 66)) finish(w, b, 40);
    else if (b.ai.tick > 24 && b.anim === 'slam' && b.animT > 45) w.play(b, 'idle');
  },
  // ------------------------------------------------------------ Magpie
  ready: (w, b) => {
    const a = b.ai;
    const wind = a.phase ? 20 : 28;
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
    ram(w, b, DASHCUT, 'cut');
    if (a.tick % 2 === 0) w.events.push({ e: 'ghost', id: b.id });
    const past = b.face > 0 ? b.x >= a.tx : b.x <= a.tx;
    if (!past && a.tick < 50) return;
    b.vx = 0;
    a.step++;
    if (a.step < (a.phase ? 4 : 3)) {
      start(w, b, 'ready', 'ready');
      return;
    }
    a.step = 0;
    a.pattern = 'winded';
    a.tick = 0;
    w.play(b, 'dazed', 1, true);
  },
  winded: (w, b) => {
    if (b.ai.tick > (b.ai.phase ? 46 : 60)) finish(w, b, 24);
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
    w.begin(b, 'magpie.riposte', w.foeMove('magpie.riposte'));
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
  // ------------------------------------------------------------ both quick bosses
  slip: (w, b) => {
    // backs off out of a beating: Magpie dashes, Sable rolls
    b.invuln = 2;
    b.vx = b.ai.dir * (b.kind === 'magpie' ? 8 : 5.2) * Math.max(0.25, 1 - b.ai.tick / 34);
    b.vy = b.ai.way * 1.4;
    b.face = b.kind === 'magpie' ? (-b.ai.dir as 1 | -1) : b.ai.dir;
    if (b.ai.tick % 3 === 0) w.events.push({ e: 'ghost', id: b.id });
    if (b.ai.tick > (b.kind === 'magpie' ? 20 : 29)) {
      b.ai.n = 0;
      finish(w, b, 6);
    }
  },
  // ------------------------------------------------------------ Sable
  burst: (w, b) => {
    const a = b.ai;
    const lock = a.phase ? 30 : 38;
    b.vx = b.vy = 0;
    if (a.tick <= lock - 12) {
      b.face = w.hero.x >= b.x ? 1 : -1;
      a.aimY += Math.max(-1.6, Math.min(1.6, w.hero.y - a.aimY));
      a.aim = Math.max(40, Math.abs(w.hero.x - b.x));
    }
    if (a.tick === lock - 12) tell(w, b);
    for (let i = 0; i < 3; i++) {
      if (a.tick !== lock + i * 10) continue;
      w.play(b, 'shoot', 1, true);
      // later rounds walk towards where the hero has gone
      if (i) a.aimY += Math.max(-9, Math.min(9, w.hero.y - a.aimY));
      w.fire(b, { slope: (a.aimY - b.y) / a.aim, dmg: 7, z: 62, byHero: false, lane: 8 });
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
};
export const FAN = [-30, 0, 30] as const;

/** Where a boss is about to shoot, for the view: slopes of each line and whether they are locked. */
export function bossBeads(b: Fighter): { locked: boolean; slopes: number[] } | null {
  const a = b.ai;
  if (b.state !== 'act') return null;
  if (a.pattern === 'burst') {
    const lock = a.phase ? 30 : 38;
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

function slipAway(w: World, b: Fighter): void {
  const a = b.ai;
  const room = b.x - w.cam;
  a.dir = room < 130 ? 1 : room > VIEW_W - 130 ? -1 : b.x < w.hero.x ? -1 : 1;
  a.way = b.y > (FLOOR0 + FLOOR1) / 2 ? -1 : 1;
  start(w, b, 'slip', b.kind === 'magpie' ? 'dash' : 'roll');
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
    drift(w, b, h.x + s * (120 + 30 * Math.sin(w.tick * 0.03)), h.y + Math.sin(w.tick * 0.045) * 34, 0.95);
    return;
  }
  const r = w.rng.next();
  if (a.phase && r < 0.26 && a.last !== 'dive') {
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
    drift(w, b, h.x + s * 150, h.y + Math.sin(w.tick * 0.03) * 26, 0.85);
    return;
  }
  const r = w.rng.next();
  if (dx > 110) {
    if (a.phase && r < 0.36 && a.last !== 'fan') {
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
