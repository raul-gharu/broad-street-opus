/**
 * Plays the real build from the title to the ending with real input events, photographing as it goes.
 *   node tools/qa/playthrough.mjs [--touch] [--from 0] [--to 2] [--size 1280x720] [--px 1] [--every 5]
 *   ... --from 1 --zone 4 --for 25    just the last fight of the Bullring, for 25 seconds
 * Needs `npm run preview` running (or URL=https://... for the live site).
 */
import { writeFileSync } from 'node:fs';
import { OUT, open } from './browser.mjs';
import { keyboard, touch } from './pads.mjs';

const arg = (k, d) => {
  const i = process.argv.indexOf(`--${k}`);
  return i < 0 ? d : process.argv[i + 1] && !process.argv[i + 1].startsWith('--') ? process.argv[i + 1] : true;
};
const thumbs = !!arg('touch', false);
const [width, height] = String(arg('size', thumbs ? '844x390' : '1280x720')).split('x').map(Number);
const from = Number(arg('from', 0));
const to = Number(arg('to', 2));
const every = Number(arg('every', 5)) * 1000;
const zone = Number(arg('zone', 0));
const tag = arg('tag', thumbs ? 'touch' : 'keys');

const { browser, page, errors, probe, shot } = await open({ query: `?qa&px=${arg('px', 1)}`, viewport: { width, height }, ...(thumbs ? { hasTouch: true, isMobile: true, deviceScaleFactor: 2 } : {}) });
const pad = thumbs ? await touch(page) : keyboard(page);
const heap = () => page.evaluate(() => Math.round((performance.memory?.usedJSHeapSize ?? 0) / 1048576));
const notes = [];
const say = (...a) => {
  const line = a.join(' ');
  notes.push(line);
  console.log(line);
};

if (from === 0 && !zone) {
  await page.waitForTimeout(600);
  await pad.ok();
} else await page.evaluate(([i, z]) => window.__broad.begin(i, z), [from, zone]);

/** Lettering that lands on other lettering, measured on the ink itself. One pixel of shared edge is only the outline. */
const clashes = new Map();
const meet = (a, b) => Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x) > 1 && Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) > 1;
let words = 0;
let lastWords = 0;
const legible = async (s) => {
  if (s.words.length > lastWords) words += s.words.length - lastWords;
  lastWords = s.words.length;
  const all = [...s.words, ...s.labels];
  for (const [i, a] of all.entries())
    for (const b of all.slice(i + 1)) {
      const k = `${a.s} on ${b.s}`;
      if (!meet(a, b) || clashes.has(k)) continue;
      clashes.set(k, [a, b]);
      await shot(`${tag}-clash-${clashes.size}`);
    }
};

const seen = new Set();
const heard = new Set();
const once = async (name) => {
  if (seen.has(name)) return;
  seen.add(name);
  await shot(`${tag}-${name}`);
};
let stage = '';
let next = Date.now() + every;
let n = 0;
let began = Date.now();
let ticks0 = 0;
let beat = 0;
const limit = Date.now() + 1000 * Number(arg('for', 60 * 14));

while (Date.now() < limit) {
  const s = await probe();
  if (s.mode === 'down') {
    await once(`${stage}-down`);
    await pad.move(0, 0);
    await page.waitForTimeout(250);
    await pad.ok();
    pad.reset();
    await page.waitForTimeout(200);
    continue;
  }
  if (s.mode === 'results') {
    await pad.move(0, 0);
    pad.reset();
    await page.waitForTimeout(500);
    await once(`${stage}-results`);
    const secs = (Date.now() - began) / 1000;
    say(`${stage}: cleared in ${Math.round(s.tick / 60)} game seconds, ${Math.round(secs)} real, ${((s.tick - ticks0) / secs).toFixed(0)} ticks/s, music heard ${[...heard].join(', ')}, continues ${s.continues}, best combo ${s.best}, tier ${s.tier}, score ${s.score}, objects ${s.objects}, heap ${await heap()} MB, worst frame ${Math.round(s.stats.worst)} ms, frames ${s.stats.frames}`);
    const last = stage === 'digbeth';
    if (['park', 'bullring', 'digbeth'].indexOf(stage) >= to && !last) break;
    await pad.ok();
    await page.waitForTimeout(last ? 700 : 300);
    stage = '';
    continue;
  }
  if (s.mode === 'ending') {
    await once('ending');
    say('reached the ending');
    await pad.ok();
    await page.waitForTimeout(500);
    say(`back at: ${(await probe()).mode}`);
    break;
  }
  if (s.mode !== 'playing' || !s.hero) {
    await page.waitForTimeout(60);
    continue;
  }
  if (s.stage !== stage) {
    if (s.tick > 400) continue;
    stage = s.stage;
    heard.clear();
    began = Date.now();
    ticks0 = s.tick;
    say(`${stage}: started, sound ${s.audio.context}, effects ${s.audio.sprite ? 'loaded' : 'MISSING'}`);
  }
  await legible(s);
  if (Date.now() > next) {
    next = Date.now() + every;
    await shot(`${tag}-${stage}-${String(n++).padStart(2, '0')}`);
  }
  if (s.audio.track) heard.add(s.audio.track + (s.audio.boss ? ' with its boss layer' : ''));
  if (s.focusOn) await once(`${stage}-focus`);
  if (s.combo >= 12) await once(`${stage}-combo`);
  for (const t of [1, 2, 3]) if (s.tier === t) await once(`${stage}-tier${t}`);
  if (s.phase === 'bossintro' && s.tick) await once(`${stage}-intro`);
  if (s.phase === 'boss') await once(`${stage}-boss`);
  if (s.armed && s.ammo > 0 && s.phase === 'fight') await once(`${stage}-gun`);

  // ---- what a person would do
  beat++;
  const h = s.hero;
  const foes = s.foes.filter((f) => f.state !== 'enter' && f.hp > 0);
  if (s.phase === 'bossintro' || s.phase === 'won') {
    await pad.move(0, 0);
    await page.waitForTimeout(40);
    continue;
  }
  if (s.phase === 'advance' || !foes.length) {
    const loot = s.pickups.find((p) => p.x > h.x - 20 && p.x < h.x + 260);
    await pad.move(1, loot && Math.abs(loot.y - h.y) > 6 ? Math.sign(loot.y - h.y) : 0);
    await page.waitForTimeout(30);
    continue;
  }
  const near = (f) => Math.abs(f.x - h.x) + Math.abs(f.y - h.y) * 1.6 + (f.state === 'down' || f.state === 'getup' ? 70 : 0);
  const t = foes.reduce((a, b) => (near(b) < near(a) ? b : a));
  const dx = t.x - h.x;
  const dy = t.y - h.y;
  const threat = foes.find((f) => (f.state === 'attack' && Math.abs(f.x - h.x) < 96 && Math.abs(f.y - h.y) < 22 && f.t > 12 && f.t < 34) || ((f.pattern === 'charge' || f.pattern === 'cut') && Math.abs(f.y - h.y) < 26 && Math.abs(f.x - h.x) < 170));
  const poised = t.pattern === 'counter' && t.state === 'act';
  if (threat && beat % 3) {
    await pad.move(threat.pattern ? 0 : Math.sign(h.x - threat.x), h.y > 290 ? -1 : 1);
    await pad.tap('dash');
    continue;
  }
  if (s.focus >= 100 && !s.focusOn) {
    await pad.tap('focus');
    continue;
  }
  if (poised) {
    await pad.move(-Math.sign(dx), 0);
    await page.waitForTimeout(60);
    continue;
  }
  const mx = Math.abs(dx) > 48 ? Math.sign(dx) : 0;
  const my = Math.abs(dy) > 7 ? Math.sign(dy) : 0;
  await pad.move(mx, my);
  if (s.armed && Math.abs(dy) < 15 && Math.abs(dx) < 380) {
    if (Math.sign(dx) !== h.face) await pad.move(Math.sign(dx), 0);
    await pad.tap('shoot');
    continue;
  }
  if (Math.abs(dx) < 62 && Math.abs(dy) < 14) await pad.tap(h.state === 'clinch' ? (beat % 3 ? 'light' : 'heavy') : beat % 4 === 3 ? 'heavy' : 'light', 34);
  else await page.waitForTimeout(24);
}
say(`floating words: ${words}, landing on other lettering: ${clashes.size}${clashes.size ? ` (${[...clashes.keys()].join('; ')})` : ''}`);
say('errors:', JSON.stringify(errors));
writeFileSync(`${OUT}/${tag}-notes.txt`, notes.join('\n'));
await browser.close();
