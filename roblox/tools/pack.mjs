/**
 * Renames the converted code the way Roblox finds its scripts, and sorts it: the rules, which the server needs as well;
 * the drawing code, which only players need; and the playtest robots, which are left out of the game.
 */
import { mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const from = join(here, 'build/lua');
const out = { rules: join(here, 'build/Rules'), show: join(here, 'build/Show'), robots: join(here, 'build/Robots') };
for (const d of Object.values(out)) {
  rmSync(d, { recursive: true, force: true });
  mkdirSync(d, { recursive: true });
}
const walk = (d) => readdirSync(d).flatMap((f) => (statSync(join(d, f)).isDirectory() ? walk(join(d, f)) : [join(d, f)]));
const ENTRY = { 'roblox.entry': 'Main', 'roblox.robots': 'Robots', 'roblox.show': 'Show' };
/** src.sim.world is called sim_world */
const named = (path) => ENTRY[path] ?? path.replace(/^src\.|^tools\.qa\./, '').replace(/[.-]/g, '_');
const kind = (path) => {
  if (path.startsWith('tools.') || path === 'roblox.robots') return 'robots';
  if (/^src\.(view|ui|audio)\.|^src\.data\.(scenery|scenery-late|place|effects)$|^roblox\.show$|^phaser$/.test(path)) return 'show';
  return 'rules';
};
/** Where one of each kind finds one of another. The rules stand alone. */
const way = (self, path) => {
  const k = kind(path);
  if (k === self) return 'script.Parent';
  if (k === 'rules') return self === 'robots' ? 'script.Parent.Parent.Rules' : 'game:GetService("ReplicatedStorage").Rules';
  return null;
};
/** "../audio/engine", seen from src.view.stage, is src.audio.engine */
const whole = (path, p) => (p.startsWith('.') ? resolve('/', dirname(path.replaceAll('.', '/')), p).slice(1).replaceAll('/', '.') : p);
/** The few things a browser has lying about that the drawing code picks up */
const LENT = {
  setTimeout: 'local function setTimeout(_, f, ms)\n    return task.delay(ms / 1000, f)\nend\n',
  Date: 'local Date = { now = function()\n    return math.floor(os.clock() * 1000)\nend }\n',
};
let most = 0;
for (const f of walk(from)) {
  const path = relative(from, f).replace(/\.lua$/, '').replaceAll('/', '.');
  const self = kind(path);
  let text = readFileSync(f, 'utf8').replace(/require\("([^"]+)"\)/g, (_, p) => {
    const to = whole(path, p);
    const at = way(self, to);
    if (!at) throw new Error(`${path} needs ${to}, which is not there for it`);
    return `require(${at}.${named(to)})`;
  });
  // Roblox keeps nothing of its own in _G
  text = text.replace(/\b_G\.(rawget|rawset|getmetatable)\b/g, '$1');
  text = text.replaceAll('Date:now()', 'Date.now()').replaceAll('Date.now(Date)', 'Date.now()');
  for (const [word, body] of Object.entries(LENT)) if (new RegExp(`\\b${word}[.(]`).test(text)) text = body + text;
  const file = `--!nocheck\n--!nolint\n--!optimize 2\n--!native\n-- Made by roblox/tools/pack.mjs from ${path.replaceAll('.', '/')}.ts. Change that file, not this one.\n${text}`;
  most = Math.max(most, file.length);
  writeFileSync(join(out[self], `${named(path)}.luau`), file);
}
// Roblox will not open a script longer than this
if (most > 190000) throw new Error(`a script is ${most} characters long`);
console.log(`packed, longest ${most} characters`);
