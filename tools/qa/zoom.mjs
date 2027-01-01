/**
 * Real fingers on an emulated phone: does the page ever zoom by accident?
 *   node tools/qa/zoom.mjs [title,tale,playing,paused]
 */
import { open, past } from './browser.mjs';
const shape = { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 };
let bad = 0, done = 0;
for (const where of (process.argv[2] ?? 'title,tale,playing,paused').split(',')) {
  const { browser, ctx, page } = await open({ query: '?px=1', ...shape });
  const cdp = await ctx.newCDPSession(page);
  const touch = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts.map(([x, y], id) => ({ x, y, id })) });
  const scale = () => page.evaluate(() => visualViewport.scale);
  if (where === 'tale') {
    await page.locator('.menus [data-first]').tap();
    await page.waitForTimeout(300);
  } else if (where !== 'title') {
    await page.locator('.menus [data-first]').tap();
    await past(page, { tap: true });
    await page.waitForTimeout(400);
  }
  if (where === 'paused') { await page.locator('.t-pause').tap(); await page.waitForTimeout(200); }
  const pinch = async ([ax, ay], [bx, by]) => {
    const at = (k) => [[ax + (422 - ax) * k * -0.25, ay], [bx + (422 - bx) * k * -0.25, by]];
    await touch('touchStart', at(0));
    for (let i = 1; i <= 10; i++) { await touch('touchMove', at(i / 2)); await page.waitForTimeout(16); }
    await touch('touchEnd', []);
  };
  const spread = async (x, y) => {
    const two = (d) => [[x - d, y], [x + d, y]];
    await touch('touchStart', two(16));
    for (let i = 1; i <= 10; i++) { await touch('touchMove', two(16 + i * 9)); await page.waitForTimeout(16); }
    await touch('touchEnd', []);
  };
  const taps = async (x, y) => { for (let i = 0; i < 2; i++) { await touch('touchStart', [[x, y]]); await touch('touchEnd', []); await page.waitForTimeout(70); } };
  const all = {
    'fingers spread on the picture': () => spread(422, 200), 'fingers spread near the top': () => spread(422, 30), 'fingers spread on the left thumb area': () => spread(90, 300),
    'both thumbs moving apart': () => pinch([120, 320], [724, 320]), 'one thumb on the stick, one on the picture': () => pinch([90, 320], [500, 200]),
    'double tap on the picture': () => taps(422, 200), 'double tap in the left margin': () => taps(40, 120), 'double tap in the right margin': () => taps(800, 120),
  };
  for (const [n, f] of Object.entries(all)) {
    await f(); await page.waitForTimeout(450); done++;
    const z = await scale();
    if (Math.abs(z - 1) > 0.01) { bad++; console.log(`ZOOMED to ${z.toFixed(2)}x: ${n} (${where})`); await cdp.send('Emulation.setPageScaleFactor', { pageScaleFactor: 1 }); await page.waitForTimeout(250); }
  }
  await browser.close();
}
console.log(`${done} gestures tried, ${bad} zoomed the page`);
