/** Which sound each simulation event makes. */
import { PROPS } from '../data/stages';
import type { BossKind, Ev } from '../sim/types';
import type { World } from '../sim/world';
import { audio } from './engine';

const LIGHT = { punch: 'punch', kick: 'kick', elbow: 'elbow', knee: 'knee', bat: 'bat', baton: 'baton', slam: 'slam', whip: 'whip', blade: 'blade' } as const;
const TAKES: Record<string, number> = { punch: 3, kick: 2, elbow: 2, knee: 2, bat: 1, baton: 2, slam: 1, whip: 1, blade: 2 };
/** How low each of them growls. The Alderman does not raise his voice: the lights go out instead. */
const ROAR: Partial<Record<BossKind, number>> = { anvil: 0.85, magpie: 1.3, sable: 1.15, gauntlet: 0.78, tempest: 1.08 };

export function cue(ev: Ev, w: World): void {
  const pan = 'x' in ev ? ((ev.x as number) - w.cam - 320) / 520 : 0;
  switch (ev.e) {
    case 'hit': {
      const base = LIGHT[ev.sfx as keyof typeof LIGHT] ?? 'punch';
      const heavy = ev.weight !== 'light';
      const o = { pan, gain: heavy ? 1 : 0.8, vary: 0.07 };
      if (TAKES[base]! > 1) audio.pick(base, TAKES[base]!, o);
      else audio.play(base, o);
      if (heavy) audio.play('body', { pan, gain: 0.7, vary: 0.1 });
      if (ev.crit) audio.play('crit', { pan, gain: 0.85 });
      if (ev.ko) {
        audio.play('ko', { pan, gain: ev.boss ? 1 : 0.8, vary: 0.06 });
        audio.duck(ev.boss ? 0.8 : 0.35, ev.boss ? 0.9 : 0.12);
      }
      if (ev.onHero) audio.play('hurt', { gain: 0.8, pan });
      break;
    }
    case 'block':
      // a guard made of plate steel rings differently from a pair of forearms
      audio.play(w.boss?.kind === 'gauntlet' && ev.id === w.boss.id ? 'clank' : 'block', { pan });
      break;
    case 'guard':
      audio.play('guardbreak', { pan, gain: 1, vary: 0 });
      audio.duck(0.5, 0.3);
      break;
    case 'swing':
      if (ev.kind === 'thug' || ev.kind === 'magpie' || ev.kind === 'gauntlet' || ev.kind === 'alderman') audio.play('whooshbig', { gain: 0.34, vary: 0.1, delay: 0.2 });
      else audio.play(ev.heavy ? 'whooshbig' : 'whoosh', { gain: ev.hero ? 0.4 : 0.22, vary: 0.14, delay: ev.hero ? 0.02 : 0.18 });
      break;
    case 'tell':
      audio.play(ev.heavy ? 'tellbig' : 'tell', { pan, gain: ev.heavy ? 0.6 : 0.3 });
      break;
    case 'jump':
      audio.play('jump', { pan, gain: ev.heavy ? 0.9 : 0.5, rate: ev.heavy ? 0.7 : 1 });
      break;
    case 'land':
      audio.play('land', { pan, gain: 0.5 });
      break;
    case 'dash':
      audio.play('dash', { pan, gain: 0.6, rate: ev.heavy ? 1.25 : 1 });
      break;
    case 'bodyfall':
      audio.play('fall', { pan, gain: ev.heavy ? 0.9 : 0.5, vary: 0.1 });
      break;
    case 'step':
      audio.play('stomp', { pan, gain: 0.55, vary: 0.1 });
      break;
    case 'perfect':
      audio.play('perfect', { gain: 0.9, vary: 0 });
      audio.duck(0.5, 0.25);
      break;
    case 'clinch':
      audio.play('grab', { pan, gain: 0.7 });
      break;
    case 'throw':
      audio.play('whooshbig', { pan, gain: 0.6, rate: 0.85 });
      break;
    case 'shot':
      audio.play(ev.hero ? 'shot' : 'shotfoe', { pan, gain: ev.hero ? 0.9 : 0.75, vary: 0.04 });
      if (ev.hero) audio.play('casing', { pan, gain: 0.34, vary: 0.12, delay: 0.34 });
      break;
    case 'aim':
      audio.play('aim', { pan, gain: 0.5, vary: 0 });
      break;
    case 'toss':
      audio.play('whoosh', { pan, gain: 0.6, rate: 0.8 });
      break;
    case 'empty':
      audio.play('dry', { gain: 0.7 });
      break;
    case 'prop': {
      const s = PROPS[ev.kind].stuff;
      const m = s === 'metal' ? 'metal' : s === 'wood' ? 'wood' : 'plastic';
      audio.play(ev.broke ? `${m}break` : `${m}hit`, { pan, gain: ev.broke ? 0.9 : 0.6, vary: 0.09 });
      break;
    }
    case 'pickup':
      audio.play(ev.kind === 'gun' ? 'cock' : ev.kind === 'ammo' ? 'mag' : ev.kind === 'pie' || ev.kind === 'cob' ? 'eat' : 'cash', { gain: 0.8, vary: 0 });
      break;
    case 'focus':
      audio.play(ev.on ? 'surge' : 'focusend', { gain: ev.on ? 1 : 0.6, vary: 0 });
      if (ev.on) audio.duck(0.55, 0.35);
      break;
    case 'focusready':
      audio.play('ready', { gain: 0.7, vary: 0 });
      break;
    case 'tier':
      if (ev.tier > 0) audio.play('tier', { gain: 0.7, vary: 0 });
      break;
    case 'rank':
      if (ev.rank >= 2) audio.play('rank', { gain: 0.5, vary: 0, rate: 0.84 + ev.rank * 0.12 });
      break;
    case 'go':
      audio.play('go', { gain: 0.8, vary: 0 });
      break;
    case 'bossintro':
      audio.play('sting', { gain: 0.95, vary: 0 });
      break;
    case 'bossphase':
      if (ROAR[ev.kind]) audio.play('roar', { gain: 1, vary: 0, rate: ROAR[ev.kind] });
      audio.duck(0.6, 0.6);
      break;
    case 'power':
      audio.play(ev.on ? 'powerup' : 'powerdown', { gain: 1, vary: 0 });
      audio.duck(0.7, ev.on ? 0.3 : 0.9);
      break;
    case 'draw':
      audio.play('unsheathe', { pan, gain: 0.95, vary: 0 });
      break;
    case 'crack':
      audio.play('crack', { pan, gain: 0.5, vary: 0.14 });
      break;
    case 'tile':
      audio.play('tile', { pan, gain: 0.75, vary: 0.12 });
      break;
    case 'bolt':
      audio.play('bolt', { pan, gain: 0.95, vary: 0.06 });
      audio.duck(0.45, 0.2);
      break;
    case 'tram':
      if (ev.stage === 'bell') audio.play('trambell', { pan: -ev.dir * 0.6, gain: 0.8, vary: 0 });
      else audio.play('trampass', { gain: 0.9, vary: 0.02 });
      break;
    case 'seize':
      if (ev.on) {
        audio.play('grab', { pan, gain: 0.9 });
        audio.play('clank', { pan, gain: 0.5, rate: 0.8 });
      }
      break;
    case 'pull':
      audio.play('wind', { pan, gain: 0.5, vary: 0.12 });
      break;
    case 'scream':
      audio.pick('rasp', 2, { pan, gain: 0.95, vary: 0.14 });
      break;
    case 'charge':
      audio.play('charge', { pan, gain: 0.8 });
      break;
    case 'slam':
      audio.play('quake', { pan, gain: 1 });
      break;
    case 'crash':
      audio.play('crash', { pan, gain: 0.9 });
      break;
    case 'counter':
      if (ev.on) audio.play('glint', { pan, gain: 0.8, vary: 0 });
      break;
    case 'herodown':
      audio.play('down', { gain: 0.9, vary: 0 });
      break;
    case 'revive':
      audio.play('surge', { gain: 0.7, vary: 0, rate: 1.1 });
      break;
    case 'clear':
      audio.play('clear', { gain: 0.95, vary: 0 });
      break;
    default:
      break;
  }
}
