/** Takes the stage-list pictures from the running game: `npm run build && npm run preview`, then `node tools/qa/thumbs.mjs`. */
import { execFileSync } from 'node:child_process';
import { open } from './browser.mjs';

const VIEWS = [['park', 0, 4, 2836], ['bullring', 1, 4, 2836], ['digbeth', 2, 2, 1438]];
const { browser, page, errors } = await open({ query: '?qa&px=1', viewport: { width: 640, height: 360 } });
for (const [id, stage, zone, cam] of VIEWS) {
  await page.evaluate(([s, z]) => window.__broad.begin(s, z), [stage, zone]);
  await page.waitForFunction((s) => window.__broad.probe().stage === s && window.__broad.probe().tick > 40 && window.__broad.probe().tick < 400, id);
  await page.evaluate(() => window.__broad.bare(true));
  await page.addStyleTag({ content: '.hudbar{display:none!important}' });
  await page.keyboard.down('ArrowRight');
  await page.waitForFunction((c) => window.__broad.probe().cam >= c, cam, { timeout: 60000 });
  await page.keyboard.up('ArrowRight');
  await page.evaluate(() => window.__broad.bare(true));
  await page.waitForTimeout(400);
  await page.locator('canvas').screenshot({ path: `forge-work/shots/thumb_${id}_full.png` });
}
await browser.close();
if (errors.length) console.log(errors);
execFileSync('python3', ['tools/ui/thumbs.py'], { stdio: 'inherit' });
