/** Settings and best results in localStorage. Versioned, validated field by field, and harmless when storage is blocked. */
import type { DifficultyId } from '../data/foes';
import type { StageDef } from '../data/stages';

export type StageId = StageDef['id'];
export interface Best { score: number; grade: string; seconds: number }
export interface Settings {
  music: number;
  sfx: number;
  mute: boolean;
  reduceShake: boolean;
  reduceFlash: boolean;
  touch: 'auto' | 'on' | 'off';
  /** the story: messages, meetings and shouting */
  talk: boolean;
  difficulty: DifficultyId;
}
export interface SaveData { v: 1; settings: Settings; best: Partial<Record<StageId, Best>>; learned: boolean; /** he has been told about trams */ trammed: boolean; finished: boolean }

const KEY = 'broad-street-opus';
const STAGES: StageId[] = ['park', 'bullring', 'digbeth', 'erdington', 'ladypool', 'broad'];
const GRADES = ['D', 'C', 'B', 'A', 'S'];

const calm = (): boolean => typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;
export const defaults = (): SaveData => ({
  v: 1,
  settings: { music: 0.7, sfx: 0.85, mute: false, reduceShake: calm(), reduceFlash: calm(), touch: 'auto', talk: true, difficulty: 'normal' },
  best: {},
  learned: false,
  trammed: false,
  finished: false,
});

const num = (v: unknown, lo: number, hi: number, d: number): number => (typeof v === 'number' && Number.isFinite(v) ? Math.max(lo, Math.min(hi, v)) : d);
const bool = (v: unknown, d: boolean): boolean => (typeof v === 'boolean' ? v : d);
const oneOf = <T extends string>(v: unknown, list: readonly T[], d: T): T => (list.includes(v as T) ? (v as T) : d);

/** Whatever was stored, return something the game can trust. */
export function parse(raw: string | null): SaveData {
  const out = defaults();
  if (!raw) return out;
  let o: Record<string, unknown>;
  try {
    o = JSON.parse(raw) as Record<string, unknown>;
  } catch {
    return out;
  }
  if (!o || typeof o !== 'object' || o.v !== 1) return out;
  const s = (o.settings ?? {}) as Record<string, unknown>;
  const d = out.settings;
  out.settings = {
    music: num(s.music, 0, 1, d.music),
    sfx: num(s.sfx, 0, 1, d.sfx),
    mute: bool(s.mute, d.mute),
    reduceShake: bool(s.reduceShake, d.reduceShake),
    reduceFlash: bool(s.reduceFlash, d.reduceFlash),
    touch: oneOf(s.touch, ['auto', 'on', 'off'], d.touch),
    talk: bool(s.talk, d.talk),
    difficulty: oneOf(s.difficulty, ['easy', 'normal', 'hard'], d.difficulty),
  };
  const best = (o.best ?? {}) as Record<string, unknown>;
  for (const id of STAGES) {
    const b = best[id] as Record<string, unknown> | undefined;
    if (b && typeof b.score === 'number' && GRADES.includes(b.grade as string)) out.best[id] = { score: num(b.score, 0, 1e9, 0), grade: b.grade as string, seconds: num(b.seconds, 0, 1e6, 0) };
  }
  out.learned = bool(o.learned, false);
  out.trammed = bool(o.trammed, false);
  out.finished = bool(o.finished, false);
  return out;
}

/** Keeps the better grade and the better score separately, so a careful run never hides a quick one. */
export function better(old: Best | undefined, now: Best): Best {
  if (!old) return now;
  return {
    score: Math.max(old.score, now.score),
    grade: GRADES.indexOf(now.grade) > GRADES.indexOf(old.grade) ? now.grade : old.grade,
    seconds: Math.min(old.seconds, now.seconds),
  };
}

class Save {
  data: SaveData;
  constructor() {
    let raw: string | null = null;
    try {
      raw = localStorage.getItem(KEY);
    } catch {
      /* private mode: play on without saving */
    }
    this.data = parse(raw);
  }
  get settings(): Settings {
    return this.data.settings;
  }
  store(): void {
    try {
      localStorage.setItem(KEY, JSON.stringify(this.data));
    } catch {
      /* nothing to do */
    }
  }
  set<K extends keyof Settings>(k: K, v: Settings[K]): void {
    this.data.settings[k] = v;
    this.store();
  }
  record(id: StageId, b: Best): boolean {
    const old = this.data.best[id];
    this.data.best[id] = better(old, b);
    if (id === STAGES[STAGES.length - 1]) this.data.finished = true;
    this.store();
    return !old || b.score > old.score;
  }
}
export const save = new Save();
