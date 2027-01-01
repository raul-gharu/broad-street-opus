/** The script keeps to its own rules: short lines, short meetings, and nobody speaks who is not in the story. */
import { describe, expect, it } from 'vitest';
import { STAGES } from '../src/data/stages';
import { EPILOGUE, PEOPLE, PROLOGUE, STORY, type Line } from '../src/data/story';
import { TURNS } from '../src/sim/bosses';

const spoken = (c: (typeof STORY)['park']): Line[] => [...c.notes, ...c.meet, c.last, ...(c.after ?? [])];

describe.each(STAGES)('the story on $name', (stage) => {
  const c = STORY[stage.id];
  it('never asks anybody to read more than 120 characters at once, or sit through more than eight lines', () => {
    for (const l of spoken(c)) expect(l.say.length, l.say).toBeLessThanOrEqual(120);
    for (const b of c.barks) expect(b.length, b).toBeLessThanOrEqual(40);
    expect(c.meet.length).toBeGreaterThanOrEqual(4);
    expect(c.meet.length).toBeLessThanOrEqual(8);
    expect(c.after?.length ?? 0).toBeLessThanOrEqual(4);
  });
  it('saves most of the talking for the meeting before the boss', () => {
    const words = (l: readonly { say: string }[]): number => l.reduce((n, x) => n + x.say.split(/\s+/).length, 0);
    expect(words(c.meet)).toBeGreaterThan(words(c.notes));
    expect(c.notes.length).toBeLessThanOrEqual(3);
  });
  it('is a meeting between Ellis and the boss of this street, who has something to shout at every turn', () => {
    expect(new Set(c.meet.map((l) => l.who))).toEqual(new Set(['ellis', stage.boss]));
    expect(c.barks).toHaveLength(TURNS[stage.boss].length);
  });
  it('only sends messages when there is a fight to walk to', () => {
    for (const { at } of c.notes) {
      if (at === 'start') continue;
      if (typeof at === 'number') expect(stage.zones[at]?.boss, `after zone ${at}`).toBeUndefined();
      else expect(stage.zones[at[0]]?.waves[at[1]], `wave ${at.join('.')}`).toBeDefined();
    }
    expect(c.notes[0]!.at).toBe('start');
  });
  it('points to the next street when the boss goes down', () => {
    const next = STAGES[stage.number];
    if (next) expect(`${c.last.say} ${STORY[next.id].notes[0]!.say}`).toMatch(new RegExp(next.name.replace(/^The /, '')));
    else expect(c.after).toBeDefined();
  });
});

describe('the script as a whole', () => {
  const all = [...PROLOGUE, ...EPILOGUE, ...Object.values(STORY).flatMap((c) => [...spoken(c).map((l) => l.say), ...c.barks])];
  it('opens and closes in three lines each', () => {
    expect(PROLOGUE).toHaveLength(3);
    expect(EPILOGUE).toHaveLength(3);
    for (const l of [...PROLOGUE, ...EPILOGUE]) expect(l.length).toBeLessThanOrEqual(120);
  });
  it('gives every speaker a name and a colour, and everybody named something to say', () => {
    const who = new Set(Object.values(STORY).flatMap((c) => spoken(c).map((l) => l.who)));
    expect([...who].sort()).toEqual(Object.keys(PEOPLE).sort());
    for (const p of Object.values(PEOPLE)) expect(p.colour).toMatch(/^#[0-9a-f]{6}$/);
  });
  it('is set in letters the pixel faces have, and typed with proper apostrophes', () => {
    for (const s of all) expect(s, s).toMatch(/^[A-Za-z0-9 .,?!:\u2019-]+$/);
  });
  it('never says the same thing twice', () => {
    expect(new Set(all).size).toBe(all.length);
  });
  it('mentions no drug by name', () => {
    for (const s of all) expect(s).not.toMatch(/\b(crack|drugs?|cocaine|heroin|meth|spice|weed|pills?)\b/i);
  });
});
