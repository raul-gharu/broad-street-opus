/**
 * Puts the drawing code's yes-or-no questions in words that mean the same in both languages (see slippery.mjs), then
 * reads everything again. The rules have to be right as they are written: if they are not, the build stops here.
 *   node roblox/tools/truthy.mjs
 */
import { readFileSync, writeFileSync } from 'node:fs';
import { places } from './slippery.mjs';

const ours = (f) => /\/(view|roblox)\/|\/data\/scenery/.test(f.replace(/.*build\/stage/, ''));
let fixed = 0;
for (let round = 0; round < 5; round++) {
  const now = places().found.filter((p) => ours(p.file) && p.text);
  if (!now.length) break;
  const by = new Map();
  for (const p of now) by.set(p.file, [...(by.get(p.file) ?? []), p]);
  for (const [file, list] of by) {
    let text = readFileSync(file, 'utf8');
    // from the end, so that what is before stays where it was; one inside another waits for the next round
    let last = Infinity;
    for (const p of list.sort((a, b) => b.from - a.from || a.to - b.to)) {
      if (p.to > last) continue;
      text = text.slice(0, p.from) + p.text + text.slice(p.to);
      last = p.from;
      fixed++;
    }
    writeFileSync(file, text);
  }
}
const { files, found } = places();
for (const p of found) console.log(`${p.file}:${p.line}  ${p.why}  ${p.what}`);
console.log(`${files} files read, ${fixed} questions put plainly, ${found.length} places where the two languages would disagree`);
process.exitCode = found.length ? 1 : 0;
