import Phaser from 'phaser';
import type { FrameMeta, SheetData } from './frames';

export { frameIndex, type FrameMeta, type AnimMeta, type SheetData } from './frames';

const BASE = 'assets/sprites/';
const data = new Map<string, SheetData>();

/** Queue a baked sheet. Variants (suit tiers, colourways) share one layout file. */
export function queueSheet(load: Phaser.Loader.LoaderPlugin, name: string, variants: string[] = ['']): void {
  if (!data.has(name)) load.json(`sheet:${name}`, `${BASE}${name}.json`);
  for (const v of variants) {
    const key = v ? `${name}-${v}` : name;
    if (!load.textureManager.exists(key)) load.image(key, `${BASE}${key}.png`);
  }
}

/** Cut the frames into the textures once everything has arrived. */
export function readySheet(scene: Phaser.Scene, name: string, variants: string[] = ['']): SheetData {
  let d = data.get(name);
  if (!d) {
    d = scene.cache.json.get(`sheet:${name}`) as SheetData;
    data.set(name, d);
  }
  for (const v of variants) {
    const t = scene.textures.get(v ? `${name}-${v}` : name);
    if (t.frameTotal > 1) continue;
    for (const [n, f] of Object.entries(d.frames)) t.add(n, 0, f.x, f.y, f.w, f.h);
  }
  return d;
}

/** Put a frame on an image so that its pivot lands exactly on the image's position. */
export function place(im: Phaser.GameObjects.Image, key: string, name: string, f: FrameMeta, flip: boolean, upside = false): void {
  im.setTexture(key, name);
  im.setFlip(flip, upside);
  im.setOrigin((flip ? f.w - f.px : f.px) / f.w, (upside ? f.h - f.py : f.py) / f.h);
}
