/**
 * Collects what the two versions share, ready to be turned into Roblox's language: the rules, the streets, the story and
 * the code that draws them. Sound, saving, buttons and talking work differently there, so those files are left behind and
 * roblox/bridge says what they look like from outside. The Roblox side of each is a script of the same name in roblox/src/show.
 */
import { copyFileSync, cpSync, mkdirSync, readdirSync, rmSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const root = resolve(here, '..');
const to = join(here, 'build/stage');
rmSync(to, { recursive: true, force: true });
/** everything in these folders, except what follows */
const SHARED = ['data', 'sim', 'view'];
const LEFT = ['view/boot.ts', 'view/governor.ts', 'view/grade.ts', 'view/detail.ts'];
for (const d of SHARED) cpSync(join(root, 'src', d), join(to, 'src', d), { recursive: true, filter: (f) => !LEFT.some((l) => f.endsWith(`src/${l}`)) });
mkdirSync(join(to, 'src/ui'), { recursive: true });
copyFileSync(join(root, 'src/ui/arrange.ts'), join(to, 'src/ui/arrange.ts'));
// audio_engine.d.ts stands in for src/audio/engine.ts, and so on
for (const f of readdirSync(join(here, 'bridge'))) {
  const at = join(to, 'src', f.replace('_', '/'));
  mkdirSync(dirname(at), { recursive: true });
  copyFileSync(join(here, 'bridge', f), at);
}
mkdirSync(join(to, 'tools/qa'), { recursive: true });
for (const f of ['bots.ts', 'mark.ts']) copyFileSync(join(root, 'tools/qa', f), join(to, 'tools/qa', f));
mkdirSync(join(to, 'roblox'), { recursive: true });
for (const f of ['entry.ts', 'robots.ts', 'show.ts']) copyFileSync(join(here, f), join(to, 'roblox', f));
