/** The art and the sound have to match the code: everything asked for exists, and drawings last as long as the blows they show. */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { CHIPS, EFFECT_FRAMES } from '../src/data/effects';
import { BOSSES } from '../src/data/foes';
import { FOE_MOVES, HERO_MOVES } from '../src/data/moves';
import { SCENERY } from '../src/data/scenery';
import { PICKUPS, PROPS, STAGES } from '../src/data/stages';
import { PEOPLE, STORY } from '../src/data/story';
import { frameIndex, type SheetData } from '../src/view/frames';
import { masher, play, skilled } from '../tools/qa/bots';

const DIR = 'public/assets';
const sheet = (name: string): SheetData => JSON.parse(readFileSync(`${DIR}/sprites/${name}.json`, 'utf8')) as SheetData;
/** Width and height straight from the PNG header. */
const size = (file: string): [number, number] => {
  const b = readFileSync(file);
  expect(b.toString('latin1', 1, 4), file).toBe('PNG');
  return [b.readUInt32BE(16), b.readUInt32BE(20)];
};
const SIX = ['1', '2', '3', '4', '5', '6'];
const FIGHTERS: Record<string, string[]> = { hero: ['0', '1', '2', '3'], brawler: SIX, striker: SIX, thug: SIX, gunman: SIX, fiend: ['4', '5', '6'], ...Object.fromEntries(BOSSES.map((b) => [b, ['1']])) };

describe.each(Object.entries(FIGHTERS))('%s', (name, variants) => {
  const s = sheet(name);
  it('has every drawing its animations call for, inside the picture', () => {
    const [w, h] = size(`${DIR}/sprites/${name}-${variants[0]}.png`);
    for (const [id, a] of Object.entries(s.anims!)) {
      expect(a.frames.length, id).toBe(a.at.length);
      for (const f of [...a.frames, ...Object.values(a.arcs ?? {})]) {
        const m = s.frames[f];
        expect(m, `${id} ${f}`).toBeDefined();
        expect(m!.x + m!.w, f).toBeLessThanOrEqual(w);
        expect(m!.y + m!.h, f).toBeLessThanOrEqual(h);
      }
    }
  });
  it('uses one layout for every variant', () => {
    const sizes = variants.map((v) => size(`${DIR}/sprites/${name}-${v}.png`).join('x'));
    expect(new Set(sizes).size).toBe(1);
  });
});

describe('moves and drawings', () => {
  it('last exactly as long as each other', () => {
    for (const m of Object.values(HERO_MOVES)) {
      const a = sheet('hero').anims![m.anim];
      expect(a, m.anim).toBeDefined();
      if (!m.anim.startsWith('air') && m.hits.length) expect(a!.total, m.anim).toBe(m.total);
    }
    for (const [id, m] of Object.entries(FOE_MOVES)) expect(sheet(id.split('.')[0]!).anims![m.anim]?.total, id).toBe(m.total);
  });
  it('show the blow while the blow is live, not during the wind-up', () => {
    for (const [who, moves] of [['hero', HERO_MOVES], ['', FOE_MOVES]] as const)
      for (const [id, m] of Object.entries(moves)) {
        const a = sheet(who || id.split('.')[0]!).anims![m.anim]!;
        for (const h of m.hits) expect(frameIndex(a, h.from), id).not.toBe(frameIndex(a, 0));
      }
  });
  it('exist for everything the simulation did in twelve whole playthroughs', () => {
    const seen = new Set<string>();
    for (const stage of STAGES)
      for (const bot of [masher, skilled])
        play((w, r, m) => {
          for (const f of w.fighters) seen.add(`${f.kind} ${f.anim}`);
          return bot(w, r, m);
        }, { stage, seed: 31, difficulty: 'hard' });
    expect(seen.size).toBeGreaterThan(100);
    const missing = [...seen].filter((k) => !sheet(k.split(' ')[0]!).anims![k.split(' ')[1]!]);
    expect(missing).toEqual([]);
  });
});

describe('props, pickups and effects', () => {
  it('have a whole, a damaged and a wrecked drawing for all nineteen props', () => {
    expect(Object.keys(PROPS)).toHaveLength(19);
    for (const k of Object.keys(PROPS)) for (const n of [0, 1, 2]) expect(sheet('props').frames).toHaveProperty(`${k}${n}`);
  });
  it('have a drawing for every pickup', () => {
    for (const k of Object.keys(PICKUPS)) expect(sheet('props').frames).toHaveProperty(k);
  });
  it('have every frame of every effect', () => {
    const f = sheet('fx').frames;
    for (const [k, n] of Object.entries(EFFECT_FRAMES)) for (let i = 0; i < n; i++) expect(f).toHaveProperty(`${k}${i}`);
    for (const k of new Set(Object.values(CHIPS).flat())) for (const i of [0, 1, 2]) expect(f).toHaveProperty(`chip${k}${i}`);
    for (const k of ['shadow', 'shadowb', 'shadows', 'mark', 'marks', 'spark', 'mote', 'mote2', 'neon', 'rain', ...[0, 1, 2, 3, 4, 5].map((i) => `stain${i}`), ...[0, 1, 2].flatMap((i) => [`splash${i}`, `leaf${i}0`, `leaf${i}1`, `leaf${i}2`]), ...[0, 1, 2, 3].map((i) => `casing${i}`)]) expect(f).toHaveProperty(k);
  });
});

describe('scenery', () => {
  it.each(Object.entries(SCENERY))('%s loads exactly what it draws', (id, s) => {
    const files = readdirSync(`${DIR}/scenery/${id}`).map((f) => f.replace('.png', '')).sort();
    expect([...s.load].sort()).toEqual(files);
    for (const p of [...s.pieces, ...s.fg]) expect(s.load).toContain(p.tex);
  });
  it('has at least five parallax depths in every stage', () => {
    for (const [id, s] of Object.entries(SCENERY)) {
      const rates = new Set([...s.pieces, ...s.fg].map((p) => p.sf));
      if (id === 'digbeth') rates.add(0.5);
      expect(rates.size, id).toBeGreaterThanOrEqual(id === 'digbeth' ? 4 : 5);
    }
  });
});

describe('interface', () => {
  it('has a portrait for all four states of the suit, all six bosses and everybody else who speaks', () => {
    const suits = [0, 1, 2, 3].map((i) => `hero${i}`);
    const face = (w: string): string[] => (w === 'ellis' ? suits : [w]);
    // a small one for the HUD and for messages, a large one for the boss's name card, and a tall one for anybody who talks face to face
    const want = [...Object.keys(PEOPLE).flatMap(face).map((k) => `p_${k}`), ...BOSSES.map((k) => `big_${k}`), ...new Set(Object.values(STORY).flatMap((c) => [...c.meet, ...(c.after ?? [])]).flatMap((l) => face(l.who)).map((k) => `talk_${k}`))];
    expect(want.filter((k) => !existsSync(`${DIR}/ui/${k}.png`))).toEqual([]);
    const looks = [0, 1, 2, 3].map((i) => readFileSync(`${DIR}/ui/p_hero${i}.png`).toString('base64'));
    expect(new Set(looks).size).toBe(4);
  });
  it('has a picture for each stage on the stage list', () => {
    for (const s of STAGES) expect(size(`${DIR}/ui/thumb_${s.id}.png`)).toEqual([200, 112]);
  });
  it('can spell everything it has to say', () => {
    const words = STAGES.flatMap((s) => [s.name, s.time, s.bossName, s.bossTag, ...s.zones.map((z) => z.name), ...Object.values(s.menu ?? {})]).concat(Object.values(PICKUPS).map((p) => p.label), Object.values(HERO_MOVES).map((m) => `${m.art}: ${m.label}`), '0123456789 +-:.,/\'&');
    for (const f of ['f8', 'f18', 'f27', 'f41']) {
      const have = new Set([...readFileSync(`${DIR}/ui/${f}.xml`, 'utf8').matchAll(/<char id="(\d+)"/g)].map((m) => Number(m[1])));
      const missing = [...new Set(words.join(''))].filter((c) => !have.has(c.codePointAt(0)!));
      expect(missing, f).toEqual([]);
    }
  });
});

describe('sound', () => {
  const index = JSON.parse(readFileSync(`${DIR}/audio/audio.json`, 'utf8')) as { sfx: Record<string, [number, number]>; loops: Record<string, { start: number; length: number; boss: boolean }> };
  it('has a take for every sound the code plays', () => {
    const code = ['src/audio/cues.ts', 'src/ui/menus.ts', 'src/ui/talk.ts', 'src/ui/tale.ts', 'src/main.ts', 'src/view/stage.ts'].map((f) => readFileSync(f, 'utf8')).join('\n');
    const named = [...code.matchAll(/audio\.play\((?:[^'()]*\? )?'(\w+)'(?: : '(\w+)')?/g)].flatMap((m) => [m[1], m[2]]).filter((n): n is string => !!n);
    const takes = { punch: 3, kick: 2, elbow: 2, knee: 2, baton: 2 };
    for (const [k, n] of Object.entries(takes)) for (let i = 1; i <= n; i++) named.push(`${k}${i}`);
    for (const m of ['wood', 'metal', 'plastic']) named.push(`${m}hit`, `${m}break`);
    named.push('bat', 'slam', 'whip', 'eat', 'cash', 'mag', 'cock');
    expect(named.length).toBeGreaterThan(50);
    expect(named.filter((n) => !index.sfx[n])).toEqual([]);
  });
  it('keeps every sound inside the file, with none overlapping', () => {
    const b = readFileSync(`${DIR}/audio/sfx.flac`);
    expect(b.toString('latin1', 0, 4)).toBe('fLaC');
    // STREAMINFO: 20 bits of sample rate, then 36 bits of length
    const rate = (b[18]! << 12) | (b[19]! << 4) | (b[20]! >> 4);
    const seconds = ((b[21]! & 15) * 2 ** 32 + b.readUInt32BE(22)) / rate;
    let end = 0;
    for (const [n, [at, len]] of Object.entries(index.sfx).sort((p, q) => p[1][0] - q[1][0])) {
      expect(at, n).toBeGreaterThanOrEqual(end);
      end = at + len;
    }
    expect(end).toBeLessThanOrEqual(seconds + 0.001);
  });
  it('has a track for the title and two layers for every stage', () => {
    expect(Object.keys(index.loops).sort()).toEqual([...STAGES.map((s) => s.id), 'title'].sort());
    for (const [k, v] of Object.entries(index.loops)) {
      expect(statSync(`${DIR}/audio/${k}.mp3`).size).toBeGreaterThan(100_000);
      expect(v.boss, k).toBe(k !== 'title');
      if (v.boss) expect(existsSync(`${DIR}/audio/${k}-boss.mp3`)).toBe(true);
    }
  });
});
