/**
 * Does the picture always fill its frame, and do the thumb controls always stay clear of it?
 * Opens a match on each phone shape, then turns the phone and changes the controls while the fight is running.
 *   node tools/qa/layout.mjs
 */
import { open } from './browser.mjs';

const SHAPES = [[844, 390], [932, 430], [667, 375], [740, 360], [390, 844], [360, 640], [768, 1024], [1024, 768]];
let bad = 0;

const measure = (page) =>
  page.evaluate(() => {
    const box = (e) => {
      const b = e.getBoundingClientRect();
      return { x: b.left, y: b.top, r: b.right, b: b.bottom, w: b.width, h: b.height };
    };
    const shown = (e) => e.offsetParent !== null || getComputedStyle(e).position === 'fixed';
    const touch = document.documentElement.dataset.controls !== 'plain';
    const pic = box(document.querySelector('canvas'));
    const frame = box(document.querySelector('#stage'));
    const parts = [...document.querySelectorAll('.stick, .tb, .t-pause, .hudbar button')].filter((e) => touch && shown(e) && e.getBoundingClientRect().width > 0).map((e) => ({ name: e.className, ...box(e) }));
    return { pic, frame, parts, vw: innerWidth, vh: innerHeight };
  });

function judge(name, m) {
  const faults = [];
  for (const k of ['x', 'y', 'r', 'b']) if (Math.abs(m.pic[k] - m.frame[k]) > 1.5) faults.push(`picture ${k} is ${Math.round(m.pic[k])}, frame is ${Math.round(m.frame[k])}`);
  if (m.pic.x < -1 || m.pic.y < -1 || m.pic.r > m.vw + 1 || m.pic.b > m.vh + 1) faults.push('picture runs off the screen');
  for (const p of m.parts) {
    if (p.x < 0 || p.y < 0 || p.r > m.vw || p.b > m.vh) faults.push(`${p.name} runs off the screen`);
    const over = Math.min(p.r, m.pic.r) - Math.max(p.x, m.pic.x);
    const down = Math.min(p.b, m.pic.b) - Math.max(p.y, m.pic.y);
    if (over > 1 && down > 1) faults.push(`${p.name} covers the picture by ${Math.round(over)}x${Math.round(down)}`);
    if (Math.min(p.w, p.h) < 40) faults.push(`${p.name} is only ${Math.round(p.w)}x${Math.round(p.h)}`);
    for (const q of m.parts) {
      if (q === p || q.name < p.name) continue;
      const d = Math.hypot((p.x + p.r - q.x - q.r) / 2, (p.y + p.b - q.y - q.b) / 2);
      if (d < (p.w + q.w) / 2 - 1) faults.push(`${p.name} touches ${q.name}`);
    }
  }
  bad += faults.length;
  console.log(`${faults.length ? 'FAULT' : 'ok   '} ${name.padEnd(30)} picture ${Math.round(m.pic.w)}x${Math.round(m.pic.h)}, ${m.parts.length} controls${faults.length ? `\n        ${faults.join('\n        ')}` : ''}`);
}

for (const [width, height] of SHAPES) {
  const { browser, page, errors, shot } = await open({ query: '?qa&px=1', viewport: { width, height }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 });
  await page.locator('.menus [data-first]').tap();
  await page.waitForFunction(() => window.__broad.probe().mode === 'playing');
  await page.waitForTimeout(250);
  judge(`${width}x${height}`, await measure(page));
  await shot(`layout-${width}x${height}`);
  await page.setViewportSize({ width: height, height: width });
  await page.waitForTimeout(700);
  judge(`  turned to ${height}x${width}`, await measure(page));
  await page.setViewportSize({ width, height });
  await page.waitForTimeout(700);
  judge('  and back', await measure(page));
  await page.locator('.t-pause').tap();
  await page.locator('[data-a="set:touch:off"]').tap();
  await page.locator('[data-a=resume]').tap();
  await page.waitForTimeout(200);
  judge('  controls switched off', await measure(page));
  if (errors.length) {
    bad += errors.length;
    console.log(errors);
  }
  await browser.close();
}
console.log(bad ? `${bad} faults` : 'every shape is clean');
process.exitCode = bad ? 1 : 0;
