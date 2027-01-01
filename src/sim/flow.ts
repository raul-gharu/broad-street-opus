/** Stage flow: walk on, the street locks, waves come, GO, and a boss at the end. */
import { HERO } from '../data/hero';
import { tram, tramDue } from './hazards';
import type { World } from './world';
import { FLOOR0, FLOOR1, VIEW_W, laneY } from './world';

const HERO_AT = 250; // where on screen the hero trips a lock

export function startFlow(w: World, zone: number): void {
  w.zone = zone - 1;
  const z = w.stage.zones[zone]!;
  const from = zone === 0 ? 0 : z.cam - 260;
  w.cam = w.camPrev = w.camMin = Math.max(0, from);
  w.camMax = z.cam;
  w.hero.x = w.hero.px = w.cam + (zone === 0 ? 60 : 200);
  w.hero.y = w.hero.py = laneY(0.5);
  w.phase = 'advance';
  if (zone > 0) {
    // arriving part-way: whatever lies behind is gone
    w.props = w.props.filter((p) => p.x > w.cam);
    w.pickups = w.pickups.filter((p) => p.x > w.cam - 20);
    if (z.gun) {
      // the sidearm always lies in his path on the way in
      w.pickups = w.pickups.filter((p) => p.kind !== 'gun');
      w.drop('gun', w.hero.x + 90, w.hero.y, false);
    }
  }
}

export function stepFlow(w: World): void {
  w.phaseT++;
  camera(w);
  const next = w.stage.zones[w.zone + 1];
  switch (w.phase) {
    case 'advance':
      if (next && w.cam >= next.cam - 1.5) lock(w);
      break;
    case 'fight':
      fight(w);
      trams(w);
      break;
    case 'bossintro':
      bossIntro(w);
      break;
    case 'boss':
      if (w.boss && w.boss.hp <= 0) {
        w.phase = 'won';
        w.phaseT = 0;
        w.hazards = [];
        // the street goes quiet with its boss
        for (const f of w.foes) if (f !== w.boss && f.hp > 0) w.fling(Object.assign(f, { hp: 0 }), (f.x < w.hero.x ? -1 : 1) * 3, 3);
      } else {
        spawnDue(w);
        trams(w);
      }
      break;
    case 'won':
      if (w.phaseT === 190) {
        w.phase = 'clear';
        w.phaseT = 0;
        w.events.push({ e: 'clear' });
      }
      break;
    default:
      break;
  }
}

function lock(w: World): void {
  w.zone++;
  const z = w.stage.zones[w.zone]!;
  w.cam = z.cam;
  w.camMin = w.camMax = z.cam;
  w.phaseT = 0;
  if (z.boss) {
    w.phase = 'bossintro';
    w.boss = w.make(z.boss, w.cam + VIEW_W + 50, laneY(0.5));
    w.boss.state = 'enter';
    w.play(w.boss, 'walk');
    w.fighters.push(w.boss);
    w.events.push({ e: 'bossintro', kind: z.boss, id: w.boss.id });
    return;
  }
  w.phase = 'fight';
  w.wave = -1;
  const t = w.stage.trams;
  w.tramT = t?.zones.includes(w.zone) ? t.first : 0;
  nextWave(w);
}

/** The late tram, where there are rails. Trouble on them is the driver's problem for about a second. */
function trams(w: World): void {
  const t = w.stage.trams;
  if (!t || w.tramT <= 0 || tramDue(w) || --w.tramT > 0) return;
  tram(w, w.rng.sign() as 1 | -1);
  w.tramT = Math.round(t.every * w.rng.range(0.85, 1.25));
}

function nextWave(w: World): void {
  const z = w.stage.zones[w.zone]!;
  w.wave++;
  w.waveT = 0;
  w.pending = z.waves[w.wave]!.spawns.map((s) => ({ ...s })).sort((a, b) => a.at - b.at);
  w.events.push({ e: 'wave', zone: w.zone, wave: w.wave, gun: !!z.gun });
  // somebody on this street is on his side
  if (z.gift?.wave === w.wave) w.drop(z.gift.kind, z.gift.x, laneY(z.gift.lane));
}

function spawnDue(w: World): void {
  w.waveT++;
  while (w.pending.length && w.pending[0]!.at <= w.waveT) {
    const s = w.pending.shift()!;
    w.spawn(s.kind, s.from, s.lane);
  }
}

function fight(w: World): void {
  spawnDue(w);
  if (w.pending.length) return;
  const z = w.stage.zones[w.zone]!;
  const left = w.foes.filter((f) => f.hp > 0).length;
  const more = w.wave < z.waves.length - 1;
  if (more && left <= (z.waves[w.wave]!.next ?? 0)) {
    nextWave(w);
    return;
  }
  if (more || w.foes.length) return;
  w.phase = 'advance';
  w.phaseT = 0;
  w.waveT = 0;
  w.camMax = w.stage.zones[w.zone + 1]!.cam;
  w.hazards = [];
  w.events.push({ e: 'zoneclear', zone: w.zone }, { e: 'go' });
}

export const INTRO_TICKS = 170;
function bossIntro(w: World): void {
  const b = w.boss!;
  const at = w.cam + VIEW_W - 130;
  if (b.x > at) {
    b.vx = -1.7;
    b.face = -1;
    w.play(b, 'walk', 1.2);
  } else if (b.state === 'enter') {
    b.vx = 0;
    w.set(b, 'act', b.kind === 'anvil' ? 'roar' : 'taunt');
    b.ai.pattern = 'intro';
  } else if (b.state === 'act' && b.t > 66) w.play(b, 'idle');
  if (b.kind === 'anvil' && b.state === 'act' && b.t === 27) w.events.push({ e: 'shake', amount: 0.45 });
  if (w.talks) {
    // in his place, and the name card has gone: now they can talk
    if (w.talking) return;
    if (w.phaseT === INTRO_TICKS) {
      w.talking = true;
      w.events.push({ e: 'talk', kind: w.stage.boss });
      return;
    }
  }
  const skip = !w.talks && w.phaseT > 60 && (w.input.has('light') || w.input.has('heavy') || w.input.has('jump'));
  if (w.phaseT >= INTRO_TICKS || skip) {
    w.input.clear();
    b.x = Math.min(b.x, at + 30);
    b.vx = 0;
    b.ai.pattern = '';
    b.ai.cool = 40;
    w.set(b, 'idle', 'idle');
    w.phase = 'boss';
    w.phaseT = 0;
    w.events.push({ e: 'bossstart', kind: w.stage.boss });
  }
}

function camera(w: World): void {
  const h = w.hero;
  // lead the way he is facing, and never scroll back past ground already won
  const ahead = h.face > 0 ? 0.40 : 0.52;
  let to = h.x - VIEW_W * ahead;
  if (w.phase === 'advance') to = Math.max(to, h.x - HERO_AT);
  to = Math.max(w.camMin, Math.min(w.camMax, to));
  const d = to - w.cam;
  w.cam += Math.abs(d) < 0.4 ? d : d * 0.09;
  // the camera must always be able to keep up with a run
  const over = h.x - (w.cam + VIEW_W * 0.72);
  if (over > 0) w.cam = Math.min(w.camMax, w.cam + over);
  if (w.phase === 'advance') w.camMin = Math.max(w.camMin, w.cam - 40);
  w.cam = Math.max(0, Math.min(w.stage.length - VIEW_W, w.cam));
}

export const FLOOR = { top: FLOOR0, bottom: FLOOR1, hero: HERO.hw };
