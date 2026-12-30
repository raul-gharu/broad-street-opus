/** Loads what every scene shares, reporting progress to the loading bar in the page. */
import Phaser from 'phaser';
import { queueSheet, readySheet } from './sheet';

export class Boot extends Phaser.Scene {
  constructor() {
    super('Boot');
  }
  init(data: { onProgress?: (v: number) => void; onDone?: () => void; onError?: (f: string) => void }): void {
    this.data.set('done', data.onDone);
    this.load.on('progress', (v: number) => data.onProgress?.(v));
    this.load.on('loaderror', (f: Phaser.Loader.File) => data.onError?.(f.url as string));
  }
  preload(): void {
    this.load.image('title', 'assets/ui/title.png');
    this.load.image('logo', 'assets/ui/logo.png');
    for (const f of ['f8', 'f18', 'f27', 'f41']) this.load.bitmapFont(f, `assets/ui/${f}.png`, `assets/ui/${f}.xml`);
    for (let i = 0; i < 4; i++) this.load.image(`p_hero${i}`, `assets/ui/p_hero${i}.png`);
    queueSheet(this.load, 'hero', ['0', '1', '2', '3']);
    queueSheet(this.load, 'props');
    queueSheet(this.load, 'fx');
  }
  create(): void {
    readySheet(this, 'hero', ['0', '1', '2', '3']);
    readySheet(this, 'props');
    readySheet(this, 'fx');
    (this.data.get('done') as (() => void) | undefined)?.();
  }
}
