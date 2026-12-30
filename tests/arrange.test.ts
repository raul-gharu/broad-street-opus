import { describe, expect, it } from 'vitest';
import { arrange } from '../src/ui/arrange';

const SCREENS: [string, number, number][] = [
  ['desktop', 1920, 1080], ['laptop', 1366, 768], ['small window', 800, 600], ['ultrawide', 3440, 1440],
  ['iPhone SE landscape', 667, 375], ['iPhone 15 landscape', 852, 393], ['Pixel 8 landscape', 915, 412], ['Galaxy fold landscape', 884, 1104], ['iPad landscape', 1180, 820],
  ['iPhone SE portrait', 375, 667], ['iPhone 15 portrait', 393, 852], ['Pixel 8 portrait', 412, 915], ['iPad portrait', 820, 1180], ['tiny', 320, 568],
];

describe.each(SCREENS)('%s (%i x %i)', (_, vw, vh) => {
  it.each([false, true])('keeps the whole picture on screen at 16:9 (touch controls: %s)', (controls) => {
    const l = arrange(vw, vh, controls);
    expect(l.x).toBeGreaterThanOrEqual(0);
    expect(l.y).toBeGreaterThanOrEqual(0);
    expect(l.x + l.w).toBeLessThanOrEqual(vw + 1);
    expect(l.y + l.h).toBeLessThanOrEqual(vh + 1);
    expect(l.w / l.h).toBeCloseTo(16 / 9, 6);
  });
  it('leaves room for thumbs outside the picture', () => {
    const l = arrange(vw, vh, true);
    if (l.mode === 'sides') expect(l.x).toBeGreaterThanOrEqual(120);
    else {
      expect(l.mode).toBe('below');
      expect(vh - (l.y + l.h)).toBeGreaterThanOrEqual(200);
    }
  });
});
