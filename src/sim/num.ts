/**
 * Arithmetic that comes out the same to the last digit in a browser and in Roblox, so one set of rules can run in both
 * and a seed still replays exactly. The languages' own sine, hypotenuse and sorting are each allowed to differ slightly.
 */
export const len = (x: number, y: number): number => Math.sqrt(x * x + y * y);

/** Which way something lies. Nothing at all counts as to the right. */
export const side = (x: number): 1 | -1 => (x < 0 ? -1 : 1);

const TAU = 6.283185307179586;
const HALF = 1.5707963267948966;
/** Good to about nine figures, which is a good deal finer than a pixel. */
export function sin(a: number): number {
  let x = a - Math.floor(a / TAU + 0.5) * TAU;
  if (x > HALF) x = TAU / 2 - x;
  else if (x < -HALF) x = -TAU / 2 - x;
  const q = x * x;
  return x * (1 + q * (-1 / 6 + q * (1 / 120 + q * (-1 / 5040 + q * (1 / 362880 + q * (-1 / 39916800 + q / 6227020800))))));
}
export const cos = (a: number): number => sin(a + HALF);

/** The low 32 bits of a product of two whole numbers below 2^32. */
export function mul32(a: number, b: number): number {
  const low = a % 65536;
  const high = (a - low) / 65536;
  return (((high * b) % 65536) * 65536 + low * b) % 4294967296;
}

/** A sorted copy. Ties stay in the order they came. */
export function ordered<T>(list: readonly T[], key: (t: T) => number): T[] {
  const out: T[] = [];
  const keys: number[] = [];
  for (const t of list) {
    const k = key(t);
    let i = out.length;
    while (i > 0 && keys[i - 1]! > k) {
      out[i] = out[i - 1]!;
      keys[i] = keys[i - 1]!;
      i--;
    }
    out[i] = t;
    keys[i] = k;
  }
  return out;
}
