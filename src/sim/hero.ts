/** The hero's controller: turns buffered presses into moves, chains, clinches and gunplay. */
import { HERO } from '../data/hero';
import { HERO_MOVES, type HitDef } from '../data/moves';
import { cos, len as hypot, sin } from './num';
import { FOCUS, clampFocus, sameLane } from './rules';
import { BACK_UP } from './street';
import type { Fighter, State } from './types';
import type { World } from './world';

const FREE: ReadonlySet<State> = new Set<State>(['idle', 'walk', 'run', 'land']);
const KNEE: HitDef = { from: 0, to: 0, dmg: 11, weight: 'heavy', x0: 0, x1: 30, z0: 30, z1: 70, lane: 20, push: 0, stun: 40, sfx: 'knee' };
const LAST_KNEE: HitDef = { ...KNEE, dmg: 16, weight: 'knock', push: 3.4, up: 3.6 };
const THROW: HitDef = { from: 0, to: 0, dmg: 18, weight: 'knock', x0: 0, x1: 30, z0: 20, z1: 70, lane: 20, push: 6.4, up: 3.6, stun: 0, sfx: 'slam' };
const GF_ELBOW: HitDef = { from: 0, to: 0, dmg: 14, weight: 'heavy', x0: 0, x1: 40, z0: 50, z1: 80, lane: 20, push: 0.4, stun: 50, sfx: 'elbow' };
const GF_SHOT: HitDef = { from: 0, to: 0, dmg: 34, weight: 'heavy', x0: 0, x1: 40, z0: 40, z1: 70, lane: 20, push: 0.6, stun: 50, sfx: 'whip' };
const GF_LAST: HitDef = { ...GF_SHOT, dmg: 46, weight: 'knock', push: 5, up: 3.2 };

export function onHeroStruck(w: World, how: 'hit' | 'dodged'): void {
  if (how === 'dodged') {
    w.perfect = true;
    w.primed = 90;
    w.slow = Math.max(w.slow, 14);
    w.addFocus(14);
    w.addStyle(10);
    w.events.push({ e: 'perfect', x: w.hero.x, y: w.hero.y });
    return;
  }
  if (w.held) w.release();
}

/** Nearest foe that a blow thrown now could reasonably reach. */
function nearest(w: World, dir: number, reach: number, lane: number): Fighter | null {
  let best: Fighter | null = null;
  let bd = 1e9;
  for (const f of w.foes()) {
    if (f.state === 'down' || f.state === 'getup' || f.state === 'enter') continue;
    const dx = (f.x - w.hero.x) * dir;
    if (dx < -6 || dx > reach + f.hw || !sameLane(f.y, w.hero.y, lane)) continue;
    const s = dx + Math.abs(f.y - w.hero.y) * 1.6;
    if (s < bd) {
      bd = s;
      best = f;
    }
  }
  return best;
}

/** Face the threat: held direction wins, otherwise turn to someone behind if nobody is in front. */
function aim(w: World, reach: number): void {
  const h = w.hero;
  if (w.pad.x > 0.3) h.face = 1;
  else if (w.pad.x < -0.3) h.face = -1;
  const front = nearest(w, h.face, reach + 16, 20);
  if (!front && Math.abs(w.pad.x) <= 0.3) {
    const back = nearest(w, -h.face, reach + 10, 20);
    if (back) h.face = -h.face as 1 | -1;
  }
  // a little lane help, so a blow that looks right lands
  const t = nearest(w, h.face, reach + 16, 24);
  if (t) h.y += Math.max(-5, Math.min(5, t.y - h.y));
}

function go(w: World, id: string): void {
  const m = HERO_MOVES[id]!;
  aim(w, m.hits[0]?.x1 ?? 40);
  w.hero.vx = 0;
  w.hero.vy = 0;
  w.begin(w.hero, id, m);
}

function dash(w: World): void {
  const h = w.hero;
  const len = hypot(w.pad.x, w.pad.y);
  w.dashX = len > 0.3 ? w.pad.x / len : h.face;
  w.dashY = len > 0.3 ? w.pad.y / len : 0;
  if (Math.abs(w.dashX) > 0.2) h.face = w.dashX > 0 ? 1 : -1;
  w.set(h, 'dash', 'dash');
  h.invuln = HERO.dashSafe[1];
  w.perfect = false;
  w.runArmed = true;
  w.events.push({ e: 'dash', id: h.id, x: h.x, y: h.y, heavy: false });
}

function jump(w: World): void {
  const h = w.hero;
  w.set(h, 'air', 'jump');
  h.vz = HERO.jumpV;
  h.z = 1;
  h.vx = w.pad.x * (w.runArmed ? HERO.runX : HERO.walkX) * 1.05;
  h.vy = w.pad.y * HERO.walkY * 0.7;
  if (Math.abs(w.pad.x) > 0.3) h.face = w.pad.x > 0 ? 1 : -1;
  w.events.push({ e: 'jump', id: h.id, x: h.x, y: h.y, heavy: false });
}

function surge(w: World): boolean {
  if (w.focus < FOCUS.max || w.focusOn()) return false;
  w.set(w.hero, 'focus', 'focus');
  w.hero.vx = 0;
  w.hero.vy = 0;
  w.hero.invuln = 46;
  w.input.clear();
  return true;
}

function shoot(w: World): boolean {
  const h = w.hero;
  if (!w.armed) return false;
  aim(w, 60);
  h.vx = 0;
  h.vy = 0;
  if (w.ammo <= 0) {
    w.set(h, 'toss', 'toss');
    w.tag = 'Empty gun';
    w.tagArt = 'Gun-fu';
    w.events.push({ e: 'move', label: 'Empty gun', art: 'Gun-fu' });
    return true;
  }
  const close = nearest(w, h.face, HERO.gunfuRange, 16);
  if (close && !close.boss && close.z < 8 && close.state !== 'fall' && w.ammo >= 2) {
    w.set(h, 'gunfu', 'gunfu');
    h.move = null;
    w.held = close;
    w.set(close, 'held', 'held');
    close.vx = 0;
    close.vy = 0;
    close.face = -h.face as 1 | -1;
    close.y = h.y - 0.5;
    close.x = h.x + h.face * 28;
    h.invuln = 50;
    w.tag = 'Close-range finish';
    w.tagArt = 'Gun-fu';
    w.events.push({ e: 'move', label: 'Close-range finish', art: 'Gun-fu' });
    return true;
  }
  w.set(h, 'shoot', 'shoot');
  return true;
}

/** Everything that can start from a neutral stance. */
function act(w: World): boolean {
  const { input, pad } = w;
  if (input.take('focus') && surge(w)) return true;
  if (w.dashCool === 0 && input.take('dash')) {
    dash(w);
    return true;
  }
  if (input.take('jump')) {
    jump(w);
    return true;
  }
  if (input.has('shoot') && w.armed) {
    input.take('shoot');
    return shoot(w);
  }
  const running = w.hero.state === 'run';
  if (input.take('light')) {
    go(w, running ? 'elbow' : 'jab');
    return true;
  }
  if (input.take('heavy')) {
    go(w, running ? 'flyknee' : Math.abs(pad.y) > 0.5 && Math.abs(pad.x) < 0.4 ? 'lowkick' : 'roundhouse');
    return true;
  }
  return false;
}

function move(w: World): void {
  const h = w.hero;
  const { x, y } = w.pad;
  const len = hypot(x, y);
  if (len < 0.18) {
    w.runArmed = false;
    h.vx = 0;
    h.vy = 0;
    if (h.state !== 'land') {
      if (h.state !== 'idle') w.set(h, 'idle');
      w.play(h, w.armed ? 'idle_g' : 'idle');
    }
    return;
  }
  const boost = w.focusOn() ? FOCUS.speed : 1;
  const k = Math.min(1, len) / len;
  const run = w.runArmed && Math.abs(x) > 0.5;
  h.vx = x * k * (run ? HERO.runX : HERO.walkX) * boost;
  h.vy = y * k * HERO.walkY * (run ? 0.8 : 1) * boost;
  if (Math.abs(x) > 0.2) h.face = x > 0 ? 1 : -1;
  const st: State = run ? 'run' : 'walk';
  if (h.state !== st) w.set(h, st);
  if (run) w.play(h, 'run', 0.86 * boost);
  else w.play(h, w.armed ? 'walk_g' : 'walk', 1.16 * boost * Math.max(0.55, Math.min(1, len)));
}

/** Walk into someone and keep pushing to take hold of them. */
function tryClinch(w: World): void {
  const h = w.hero;
  if (h.state !== 'walk' && h.state !== 'run') {
    w.pushT = 0;
    return;
  }
  const t = w.foes().find((f) => !f.boss && f.z === 0 && (f.state === 'idle' || f.state === 'walk' || f.state === 'hurt') && f.invuln === 0 && (f.x - h.x) * h.face > 0 && Math.abs(f.x - h.x) < 24 && sameLane(f.y, h.y, 9));
  if (!t || Math.abs(w.pad.x) < 0.5) {
    w.pushT = 0;
    return;
  }
  if (++w.pushT < 7) return;
  w.pushT = 0;
  w.held = t;
  w.knees = 0;
  h.ai.tick = 0; // a fresh hold gets its full time
  w.set(h, 'clinch', 'clinch');
  w.set(t, 'held', 'held');
  h.vx = h.vy = t.vx = t.vy = 0;
  t.ai.token = false;
  t.face = -h.face as 1 | -1;
  t.y = h.y - 0.5;
  t.x = h.x + h.face * 24;
  w.events.push({ e: 'clinch', x: (h.x + t.x) / 2, y: h.y });
}

function clinch(w: World): void {
  const h = w.hero;
  const t = w.held;
  if (!t || t.state !== 'held') {
    w.set(h, 'idle', 'idle');
    return;
  }
  t.x = h.x + h.face * 24;
  t.y = h.y - 0.5;
  if (h.moveId === 'knee') {
    if (h.t === 8) {
      w.knees++;
      const last = w.knees >= HERO.maxKnees;
      if (last) w.held = null;
      w.play(t, 'heldhit', 1, true);
      const keep = w.held;
      w.held = null; // the blow itself should not break the hold
      w.strike(h, t, last ? LAST_KNEE : KNEE, 'knee', { byHero: true, force: true });
      if (!last && t.hp > 0) {
        w.held = keep;
        w.set(t, 'held');
        w.play(t, 'heldhit');
      }
    }
    if (h.t >= 15 && w.held && w.input.has('light')) {
      w.input.take('light');
      startKnee(w);
      return;
    }
    if (h.t >= 22) {
      if (w.held) {
        const age = h.ai.tick;
        w.set(h, 'clinch', 'clinch');
        h.ai.tick = age;
      } else w.set(h, 'idle', 'idle');
    }
    return;
  }
  h.ai.tick++;
  if (t.anim === 'heldhit' && t.animT > 12) w.play(t, 'held');
  if (w.input.take('light')) {
    startKnee(w);
    return;
  }
  if (w.input.take('heavy')) {
    if (Math.abs(w.pad.x) > 0.3) h.ai.dir = w.pad.x > 0 ? 1 : -1;
    else h.ai.dir = -h.face as 1 | -1;
    w.set(h, 'throw', 'throw');
    w.tag = 'Spin throw';
    w.tagArt = 'Judo';
    w.events.push({ e: 'move', label: 'Spin throw', art: 'Judo' });
    w.events.push({ e: 'throw', x: h.x, y: h.y });
    return;
  }
  if (w.input.has('dash') || w.input.has('jump') || h.ai.tick > HERO.clinchTicks) {
    h.ai.tick = 0;
    const shove = w.held;
    w.release();
    if (shove) shove.vx = h.face * 1.5;
    w.set(h, 'idle', 'idle');
  }
}
function startKnee(w: World): void {
  const h = w.hero;
  const m = HERO_MOVES.knee!;
  h.t = 0;
  h.moveId = 'knee';
  w.play(h, 'knee', 1, true);
  w.tag = m.label!;
  w.tagArt = m.art!;
  w.events.push({ e: 'swing', id: h.id, move: 'knee', heavy: true, hero: true, kind: 'hero' }, { e: 'move', label: m.label!, art: m.art! });
}

function throwing(w: World): void {
  const h = w.hero;
  const t = w.held;
  if (t && h.t < 20) {
    // he is swung round behind the hero and released
    const a = (h.t / 20) * Math.PI * (h.ai.dir === h.face ? 2 : 1);
    t.x = h.x + cos(a) * h.face * 28;
    t.y = h.y + sin(a) * 9;
    t.z = sin((h.t / 20) * Math.PI) * 10;
    t.face = (cos(a) * h.face > 0 ? -1 : 1) as 1 | -1;
  }
  if (t && h.t === 20) {
    w.held = null;
    t.x = h.x + h.ai.dir * 30;
    t.y = h.y;
    t.state = 'hurt';
    h.face = h.ai.dir;
    t.ai.who = h.ai.who;
    w.strike(h, t, THROW, 'throw', { byHero: true, dir: h.ai.dir, force: true });
    t.thrown = 44;
  }
  if (h.t >= 40) {
    h.ai.tick = 0;
    w.set(h, 'idle', 'idle');
  }
}

function gunfu(w: World): void {
  const h = w.hero;
  const t = w.held;
  const hold = (hit: HitDef, last: boolean): void => {
    if (!t || t.state === 'dead') return;
    w.held = null;
    w.strike(h, t, hit, 'gunfu', { byHero: true, dir: h.face, force: true });
    if (!last && t.hp > 0) {
      w.held = t;
      w.set(t, 'held');
      w.play(t, 'heldhit', 1, true);
      t.vx = 0;
    }
  };
  if (h.t === 8) hold(GF_ELBOW, false);
  if (h.t === 18 && w.held) {
    w.ammo--;
    w.events.push({ e: 'shot', x: h.x + h.face * 26, y: h.y, z: 48, tx: h.x + h.face * 40, hero: true, dir: h.face });
    hold(GF_SHOT, false);
  }
  if (h.t === 30 && w.held) {
    w.ammo--;
    w.events.push({ e: 'shot', x: h.x + h.face * 40, y: h.y, z: 74, tx: h.x + h.face * 70, hero: true, dir: h.face });
    hold(GF_LAST, true);
  }
  if (h.t >= 50 || (h.t > 34 && (w.input.has('light') || w.input.has('heavy') || w.input.has('dash')))) {
    w.release();
    w.set(h, 'idle', 'idle');
  }
}

export function stepHero(w: World): void {
  const h = w.hero;
  if (w.phase === 'won' || w.phase === 'clear') {
    if (FREE.has(h.state) || (h.state === 'attack' && h.t >= (h.move?.total ?? 0))) {
      h.vx = h.vy = 0;
      if (h.state !== 'win' && w.phaseT > 40) w.set(h, 'win', 'victory');
      else if (h.state !== 'win' && h.state !== 'idle') w.set(h, 'idle', 'idle');
    }
    if (h.state === 'attack' && h.move && h.t >= h.move.total) w.set(h, 'idle', 'idle');
    if (h.state === 'shoot' && h.t > 16) w.set(h, 'idle', 'idle');
    return;
  }
  if (w.phase === 'bossintro') {
    h.vx = h.vy = 0;
    if (h.state === 'walk' || h.state === 'run' || h.state === 'land') w.set(h, 'idle', w.armed ? 'idle_g' : 'idle');
    if (h.state === 'attack' && h.move && h.t >= h.move.total) w.set(h, 'idle', 'idle');
    // whatever he was in the middle of, he does not stand there holding the pose while they talk
    if (['dash', 'shoot', 'toss', 'pickup', 'clinch', 'focus'].includes(h.state) && h.t > 24) w.set(h, 'idle', w.armed ? 'idle_g' : 'idle');
    if (w.boss) h.face = w.boss.x >= h.x ? 1 : -1;
    return;
  }
  switch (h.state) {
    case 'idle':
    case 'walk':
    case 'run':
      if (!act(w)) {
        move(w);
        tryClinch(w);
      }
      break;
    case 'land':
      h.vx *= 0.7;
      if (act(w)) break;
      if (h.t >= 8) w.set(h, 'idle', 'idle');
      else if (hypot(w.pad.x, w.pad.y) > 0.3 && h.t > 3) move(w);
      break;
    case 'attack': {
      const m = h.move!;
      if (m.step && h.t >= m.step[0] && h.t < m.step[1]) h.vx = (h.face * m.step[2]) / (m.step[1] - m.step[0]);
      else h.vx = 0;
      h.vy = 0;
      const active = m.hits[0];
      const past = !active || h.t > active.from;
      // a dash cancels anything once the blow is out
      if (past && w.dashCool === 0 && w.input.take('dash')) {
        dash(w);
        break;
      }
      if (h.connected && h.moveId === 'uppercut' && w.input.take('jump')) {
        jump(w);
        h.vz = HERO.jumpV * 0.95;
        break;
      }
      const at = (m.cancel ?? m.total) + (h.connected ? 0 : 5);
      if (h.t >= at) {
        if (m.next?.light !== undefined && w.input.take('light')) {
          go(w, m.next.light);
          break;
        }
        if (m.next?.heavy !== undefined && w.input.take('heavy')) {
          go(w, m.next.heavy);
          break;
        }
        if (w.armed && w.input.take('shoot') && shoot(w)) break;
        if (w.input.has('focus') && w.focus >= FOCUS.max) {
          w.input.take('focus');
          if (surge(w)) break;
        }
      }
      if (h.t >= m.total) w.set(h, 'idle', w.armed ? 'idle_g' : 'idle');
      break;
    }
    case 'air':
      h.vx += w.pad.x * 0.06;
      h.vx = Math.max(-3.9, Math.min(3.9, h.vx));
      if (w.input.take('light')) w.begin(h, 'airfist', HERO_MOVES.airfist!, 'airattack');
      else if (w.input.take('heavy')) {
        w.begin(h, 'airkick', HERO_MOVES.airkick!, 'airattack');
        if (Math.abs(w.pad.x) > 0.3) h.face = w.pad.x > 0 ? 1 : -1;
        h.vx = h.face * Math.max(2.9, Math.abs(h.vx));
      }
      break;
    case 'airattack':
      break;
    case 'dash': {
      const k = h.t < 9 ? 1 : Math.max(0.2, 1 - (h.t - 9) / 10);
      const v = HERO.dashSpeed * k * (w.focusOn() ? 1.12 : 1);
      h.vx = w.dashX * v;
      h.vy = w.dashY * v * 0.55;
      if (h.t > 5) {
        if (w.input.take('light')) {
          go(w, 'elbow');
          break;
        }
        if (w.input.take('heavy')) {
          go(w, 'flyknee');
          break;
        }
        if (w.input.take('jump')) {
          jump(w);
          break;
        }
      }
      if (h.t >= HERO.dashTicks) {
        w.dashCool = HERO.dashCool;
        w.set(h, 'idle');
        move(w);
      }
      break;
    }
    case 'clinch':
      clinch(w);
      break;
    case 'throw':
      throwing(w);
      break;
    case 'gunfu':
      gunfu(w);
      break;
    case 'shoot':
      if (h.t === 1) {
        w.ammo--;
        w.fire(h, { slope: 0, dmg: HERO.shot, z: 62, byHero: true, lane: 19, range: HERO.shotRange });
        w.tag = 'Double tap';
        w.tagArt = 'Gun-fu';
      }
      if (h.t >= 9 && w.input.take('shoot')) {
        shoot(w);
        break;
      }
      if (h.t >= 10 && (w.input.has('light') || w.input.has('heavy') || w.input.has('dash')) && act(w)) break;
      if (h.t >= 16) w.set(h, 'idle', 'idle_g');
      break;
    case 'toss':
      if (h.t === 7) {
        w.armed = false;
        w.shots.push({ id: w.nextId++, kind: 'toss', who: w.seat, x: h.x + h.face * 40, px: h.x + h.face * 40, y: h.y, z: 70, vx: h.face * 8, t: 0 });
        w.events.push({ e: 'toss', x: h.x, y: h.y });
      }
      if (h.t >= 20) w.set(h, 'idle', 'idle');
      break;
    case 'held':
      // in Gauntlet's grip: every fresh press loosens it
      for (const b of ['light', 'heavy', 'jump', 'dash'] as const) if (w.input.take(b)) w.mash++;
      break;
    case 'focus':
      if (h.t === 22) {
        w.focus = clampFocus(FOCUS.max);
        w.focusT = FOCUS.ticks;
        w.events.push({ e: 'focus', on: true, x: h.x, y: h.y }, { e: 'shake', amount: 0.4 });
        // the surge shoves everyone close by off balance
        for (const f of w.foes()) if (!f.boss && Math.abs(f.x - h.x) < 84 && sameLane(f.y, h.y, 44) && f.state !== 'enter') w.fling(f, (f.x < h.x ? -1 : 1) * 3.6, 2.8);
      }
      if (h.t >= 46 || (h.t > 28 && (w.input.has('light') || w.input.has('heavy') || w.input.has('dash')))) w.set(h, 'idle', 'idle');
      break;
    case 'dead':
      if (w.empty[h.ai.who]) break;
      if (!w.alone(h)) {
        // somebody is holding them off: he has time to get his breath back
        if (h.t >= BACK_UP) w.rise(0.6);
      } else if (h.t >= 70 && w.phase !== 'down') {
        w.phase = 'down';
        w.phaseT = 0;
        w.events.push({ e: 'herodown', x: h.x, y: h.y });
      }
      break;
    default:
      break;
  }
}
