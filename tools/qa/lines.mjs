/**
 * Lays out every line of the script at seven screen sizes and looks for words that spill, shrink too far or land on a face.
 *   node tools/qa/lines.mjs            all seven, or name the ones you want: node tools/qa/lines.mjs 360x560
 * Needs `npm run preview` running. Photographs the longest line of each size.
 */
import { open } from './browser.mjs';
import { createServer } from 'vite';

// the script is TypeScript, so let Vite read it
const vite = await createServer({ server: { middlewareMode: true }, appType: 'custom', logLevel: 'error' });
const { STORY } = await vite.ssrLoadModule('/src/data/story.ts');
await vite.close();
const meet = Object.values(STORY).flatMap((c) => [...c.meet, ...(c.after ?? [])]);
const notes = Object.values(STORY).flatMap((c) => c.notes.map(({ who, say }) => ({ who, say })));
const barks = Object.values(STORY).flatMap((c) => c.barks.map((say) => ({ who: c.meet.find((m) => m.who !== 'ellis').who, say })));
const longest = (l) => l.reduce((a, b) => (b.say.length > a.say.length ? b : a));

const phone = { hasTouch: true, isMobile: true, deviceScaleFactor: 2 };
const only = process.argv.slice(2);
const shapes = [[1280, 720, {}], [1920, 1080, {}], [844, 390, phone], [667, 375, phone], [390, 844, phone], [393, 660, phone], [360, 560, phone]].filter(([w, h]) => !only.length || only.includes(`${w}x${h}`));
let bad = 0;
for (const [width, height, more] of shapes) {
  const { browser, page, errors, shot } = await open({ query: '?qa&px=1', viewport: { width, height }, ...more });
  await page.evaluate(() => window.__broad.begin(0, 0));
  await page.waitForFunction(() => window.__broad.probe().mode === 'playing');
  const size = `${width}x${height}`;
  const measure = async (l, how) => {
    await page.evaluate(([line, h]) => window.__broad.read([line], h), [l, how]);
    await page.waitForTimeout(how === 'meet' ? 330 : 420);
    return page.evaluate((h) => {
      const box = (s) => document.querySelector(s).getBoundingClientRect();
      const ink = (s) => { const r = document.createRange(); r.selectNodeContents(document.querySelector(s)); return r.getBoundingClientRect(); };
      const all = box('.talk');
      const text = ink(h === 'meet' ? '.tk-say' : '.tk-note p');
      const px = parseFloat(getComputedStyle(document.querySelector(h === 'meet' ? '.tk-say' : '.tk-note p')).fontSize);
      const rows = Math.round(text.height / (px * (h === 'meet' ? 1.1 : 1.02)));
      const face = h === 'meet' ? box('.tk-cut') : null;
      // the faces have clear space round them, so only the middle of the picture counts as the person
      const over = face ? Math.min(text.right, face.right - face.width * 0.2) - Math.max(text.left, face.left + face.width * 0.2) : 0;
      const plate = h === 'meet' ? null : box('.tk-note');
      // on a phone held upright a message sits off the picture, and must not land on the thumb controls either
      const off = plate && document.documentElement.dataset.note !== 'in';
      const hit = (r) => Math.min(r.right, plate.right) - Math.max(r.left, plate.left) > 0 && Math.min(r.bottom, plate.bottom) - Math.max(r.top, plate.top) > 0;
      const on = off ? [...document.querySelectorAll('.talk, .stick, .tb, .t-pause, .hudbar button, .turn')].filter((e) => e.getBoundingClientRect().width && hit(e.getBoundingClientRect())).map((e) => e.className || e.tagName) : [];
      return { rows, px, left: text.left - all.left, right: (plate ?? all).right - text.right, foot: (plate ? plate.bottom : all.bottom) - text.bottom, top: text.top - all.top, over, drop: plate && !off ? plate.bottom - all.top : 0, tall: all.height, on, high: off && plate.top < 0 };
    }, how);
  };
  // a shout is one line on a strip with slanted ends, above the fight and clear of the combo words
  for (const l of barks) {
    await page.evaluate((line) => window.__broad.read([line], 'bark'), l);
    await page.waitForTimeout(330);
    const m = await page.evaluate(() => {
      const el = document.querySelector('.tk-bark');
      const strip = el.getBoundingClientRect();
      const all = document.querySelector('.talk').getBoundingClientRect();
      const r = document.createRange();
      r.selectNodeContents(document.querySelector('.tk-bark p'));
      const text = r.getBoundingClientRect();
      const u = all.width / 640;
      return { spare: (strip.right - text.right) / u, left: el.offsetLeft / u, right: (el.offsetLeft + el.offsetWidth) / u, tall: text.height / u };
    });
    const faults = [m.spare < 14 && `${m.spare.toFixed(0)} from the end of the strip`, m.left < 104 && 'too far left', m.right > 512 && 'over the combo words', m.tall > 30 && 'taller than the strip'].filter(Boolean);
    if (l === longest(barks)) {
      await shot(`lines-${size}-bark`);
      console.log(`${size} bark: the longest runs from ${m.left.toFixed(0)} to ${m.right.toFixed(0)} of 640, with ${m.spare.toFixed(0)} to spare`);
    }
    if (!faults.length) continue;
    bad++;
    console.log(`${size} bark: ${faults.join(', ')}: "${l.say}"`);
  }
  for (const how of ['meet', 'note']) {
    let most = { rows: 0 };
    let foot = 1e9;
    for (const l of how === 'meet' ? meet : notes) {
      const m = await measure(l, how);
      if (m.rows > most.rows) most = m;
      foot = Math.min(foot, m.foot);
      const faults = [m.foot < 3 && `${m.foot.toFixed(0)} px from the bottom`, m.left < 4 && 'off the left', m.right < 4 && 'off the right', m.over > 0 && `${m.over.toFixed(0)} px over a face`, m.px < 14 && `only ${m.px} px tall`, m.drop > m.tall * 0.42 && 'reaches down into the fight', m.on.length && `on top of ${m.on.join(', ')}`, m.high && 'off the top'].filter(Boolean);
      if (!faults.length) continue;
      bad++;
      console.log(`${size} ${how}: ${faults.join(', ')}: "${l.say}"`);
    }
    await measure(longest(how === 'meet' ? meet : notes), how);
    await page.waitForTimeout(200);
    await shot(`lines-${size}-${how}`);
    console.log(`${size} ${how}: at most ${most.rows} rows of ${most.px.toFixed(0)} px, never closer than ${foot.toFixed(0)} px to the edge below`);
  }
  if (errors.length) console.log('errors', JSON.stringify(errors));
  await browser.close();
}
console.log(`${(meet.length + notes.length + barks.length) * shapes.length} lines laid out, ${bad} with something wrong`);
