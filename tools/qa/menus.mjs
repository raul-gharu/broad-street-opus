/** Walks every menu with real key presses and photographs each one. `node tools/qa/menus.mjs [width] [height] [touch]` */
import { open, past } from './browser.mjs';

const [w = 1280, h = 720, touch = ''] = process.argv.slice(2);
const tag = `${w}x${h}${touch ? 't' : ''}`;
const { browser, page, errors, probe, shot } = await open({ query: '?qa&px=1', viewport: { width: +w, height: +h }, ...(touch ? { hasTouch: true, isMobile: true, deviceScaleFactor: 2 } : {}) });
const key = async (k, wait = 180) => {
  await page.keyboard.press(k);
  await page.waitForTimeout(wait);
};
/** Any text cut off, or any control smaller than a fingertip, or anything off the screen. */
const audit = () =>
  page.evaluate(() => {
    const out = [];
    for (const n of document.querySelectorAll('.menus :is(button, h2, p, dt, dd, span, b, small, em, cite, input)')) {
      const r = n.getBoundingClientRect();
      if (!r.width) continue;
      const name = `${n.tagName.toLowerCase()} "${(n.textContent || n.dataset.vol || '').trim().slice(0, 28)}"`;
      if (r.left < -1 || r.right > innerWidth + 1) out.push(`${name} runs off the side`);
      if (n.scrollWidth > n.clientWidth + 2 && getComputedStyle(n).display !== 'inline') out.push(`${name} text is cut off`);
      if (n.matches('button, input') && r.height < 28) out.push(`${name} is only ${Math.round(r.height)} px tall`);
    }
    const m = document.querySelector('.menus');
    if (m.scrollHeight > m.clientHeight + 1) out.push(`needs scrolling: ${m.scrollHeight} in ${m.clientHeight}`);
    return out;
  });
const see = async (name) => {
  await shot(`${tag}-${name}`);
  const a = await audit();
  console.log(name.padEnd(10), a.length ? a.join('; ') : 'fine');
};

await page.waitForTimeout(500);
await see('title');
for (const name of ['stages', 'how', 'options']) {
  await key('ArrowDown');
  await key('Enter');
  await see(name);
  await key('Escape');
}
for (let i = 0; i < 3; i++) await key('ArrowUp');
await key('Enter', 100);
await past(page, { tap: !!touch, see: () => shot(`${tag}-tale`) });
await page.waitForTimeout(900);
if (touch) await page.locator('.t-pause').tap();
else await key('Escape', 300);
await page.waitForTimeout(300);
const { mode, tick } = await probe();
await see('pause');
console.log(mode === 'paused' && (await probe()).tick === tick ? 'pause      holds the game still' : `PAUSE FAILED: ${mode}`);
await key('Escape', 300);
console.log((await probe()).mode === 'playing' ? 'resume     works' : 'RESUME FAILED');
// the panels at the end of a fight, with the longest thing any boss says
for (const [name, stage] of [['down', 0], ['results', 4], ['results', 5], ['ending', 5]]) {
  await page.evaluate(([n, s]) => {
    document.querySelector('.menus')?.scrollTo(0, 0);
    window.__broad.show(n, s);
  }, [name, stage]);
  await page.waitForTimeout(300);
  await see(`${name}${name === 'results' ? stage + 1 : ''}`);
}
console.log('errors', errors);
await browser.close();
