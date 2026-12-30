/** Two ways of holding the controls, both through real browser events: a keyboard, and thumbs on the glass. */
const KEYS = { light: 'j', heavy: 'k', jump: ' ', dash: 'Shift', shoot: 'l', focus: 'e' };

export function keyboard(page) {
  const down = new Set();
  const hold = async (k, on) => {
    if (on === down.has(k)) return;
    if (on) down.add(k);
    else down.delete(k);
    await (on ? page.keyboard.down(k) : page.keyboard.up(k));
  };
  return {
    name: 'keyboard',
    async move(x, y) {
      await hold('ArrowRight', x > 0);
      await hold('ArrowLeft', x < 0);
      await hold('ArrowDown', y > 0);
      await hold('ArrowUp', y < 0);
    },
    async tap(b, ms = 30) {
      await page.keyboard.down(KEYS[b]);
      await page.waitForTimeout(ms);
      await page.keyboard.up(KEYS[b]);
    },
    async pause() {
      await page.keyboard.press('Escape');
    },
    async ok() {
      await page.keyboard.press('Enter');
    },
    reset: () => down.clear(),
  };
}

export async function touch(page) {
  const cdp = await page.context().newCDPSession(page);
  const fingers = new Map();
  const send = async (type) => {
    if (fingers.size) await cdp.send('Input.dispatchTouchEvent', { type, touchPoints: [...fingers].map(([id, p]) => ({ id, x: p.x, y: p.y })) });
    else await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
  };
  const centre = (sel) =>
    page.evaluate((s) => {
      const r = document.querySelector(s).getBoundingClientRect();
      return { x: r.left + r.width / 2, y: r.top + r.height / 2, r: r.width / 2 };
    }, sel);
  let last = '';
  return {
    name: 'touch',
    async move(x, y) {
      if (`${x},${y}` === last) return;
      last = `${x},${y}`;
      const c = await centre('.stick');
      if (!x && !y) {
        if (fingers.delete(1)) await send('touchMove');
        return;
      }
      const fresh = !fingers.has(1);
      if (fresh) {
        fingers.set(1, { x: c.x, y: c.y });
        await send('touchStart');
      }
      const n = Math.hypot(x, y);
      fingers.set(1, { x: c.x + (x / n) * c.r * 0.7, y: c.y + (y / n) * c.r * 0.7 });
      await send('touchMove');
    },
    async tap(b, ms = 40) {
      const c = await centre(`.tb-${b}`);
      fingers.set(2, { x: c.x, y: c.y });
      await send('touchStart');
      await page.waitForTimeout(ms);
      fingers.delete(2);
      await send('touchMove');
    },
    async pause() {
      await page.locator('.t-pause').tap();
    },
    async ok() {
      await page.locator('.menus [data-first]').tap();
    },
    reset: () => {
      fingers.clear();
      last = '';
    },
  };
}
