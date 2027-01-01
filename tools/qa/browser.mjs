/** Shared browser start-up for the playtest scripts: a real Chromium, real key and touch events, every error collected. */
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';

const load = () => {
  try {
    return createRequire(import.meta.url)('playwright');
  } catch {
    throw new Error('Playwright is not installed. Run: npm i --no-save playwright && npx playwright install chromium');
  }
};
export const { chromium, devices } = load();

export const BASE = process.env.URL ?? 'http://127.0.0.1:4173/';
export const OUT = process.env.OUT ?? 'forge-work/shots';
mkdirSync(OUT, { recursive: true });

export async function open({ query = '', viewport = { width: 1280, height: 720 }, ...context } = {}) {
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
  const ctx = await browser.newContext({ viewport, ...context });
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(`page: ${e.message}`));
  page.on('console', (m) => (m.type() === 'error' || m.type() === 'warning') && !/GPU stall|swiftshader|GL Driver/i.test(m.text()) && errors.push(`${m.type()}: ${m.text()}`));
  page.on('response', (r) => r.status() >= 400 && errors.push(`${r.status()}: ${r.url()}`));
  page.on('requestfailed', (r) => errors.push(`failed: ${r.url()} ${r.failure()?.errorText}`));
  await page.goto(BASE + query, { waitUntil: 'load' });
  await page.waitForFunction(() => window.__broad?.probe().mode === 'title', null, { timeout: 60000 });
  const probe = () => page.evaluate(() => window.__broad.probe());
  const shot = async (name) => {
    await page.screenshot({ path: `${OUT}/${name}.png` });
    return `${OUT}/${name}.png`;
  };
  return { browser, ctx, page, errors, probe, shot };
}

/** The three lines before the first stage: read one, photograph it if asked, then press through the rest. */
export async function past(page, { tap = false, see = async () => {} } = {}) {
  const up = () => page.evaluate(() => window.__broad.probe().tale);
  await page.waitForFunction(() => ['tale', 'playing'].includes(window.__broad.probe().mode));
  await page.waitForTimeout(700);
  if (await up()) await see();
  for (let i = 0; i < 8 && (await up()); i++) {
    if (tap) await page.touchscreen.tap(200, 200);
    else await page.keyboard.press('Enter');
    await page.waitForTimeout(260);
  }
  await page.waitForFunction(() => window.__broad.probe().mode === 'playing');
}
