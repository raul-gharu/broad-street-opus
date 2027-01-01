import { describe, expect, it } from 'vitest';
import { arrange, NOTE, ROW, stack } from '../src/ui/arrange';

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
  it('puts a message where it covers neither the picture nor a button', () => {
    const l = arrange(vw, vh, true);
    if (l.note === 'over') expect(l.y).toBeGreaterThanOrEqual(NOTE.over);
    if (l.note === 'under') expect(vh - stack(vw) - (l.y + l.h + ROW)).toBeGreaterThanOrEqual(NOTE.under);
    // and making room for it never pushes the small buttons into the big ones
    if (l.note !== 'in') expect(l.y + l.h + ROW).toBeLessThanOrEqual(vh - stack(vw));
  });
});

it.each([['iPhone 15 in Safari', 393, 660, 'over'], ['Pixel 8 in Chrome', 412, 785, 'under'], ['iPhone 15 from the home screen', 393, 852, 'under'], ['iPhone SE in Safari', 375, 553, 'in']] as const)('%s (%i x %i) shows messages %s the picture', (_, vw, vh, where) => {
  expect(arrange(vw, vh, true).note).toBe(where);
});
