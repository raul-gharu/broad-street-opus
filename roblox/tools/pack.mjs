/** Renames the converted rules the way Roblox finds its scripts, and leaves the playtest robots out of the game. */
import { mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const from = join(here, 'build/lua');
const out = { game: join(here, 'build/Rules'), test: join(here, 'build/Robots') };
for (const d of Object.values(out)) {
  rmSync(d, { recursive: true, force: true });
  mkdirSync(d, { recursive: true });
}
const walk = (d) => readdirSync(d).flatMap((f) => (statSync(join(d, f)).isDirectory() ? walk(join(d, f)) : [join(d, f)]));
/** src.sim.world is called sim_world, and the way in is called Main */
const named = (path) => (path === 'roblox.entry' ? 'Main' : path === 'roblox.robots' ? 'Robots' : path.replace(/^src\.|^tools\.qa\./, '').replaceAll('.', '_'));
const isRobot = (path) => path.startsWith('tools.') || path === 'roblox.robots';
let most = 0;
for (const f of walk(from)) {
  const path = relative(from, f).replace(/\.lua$/, '').replaceAll('/', '.');
  const robot = isRobot(path);
  const text = readFileSync(f, 'utf8').replace(/require\("([^"]+)"\)/g, (_, p) => {
    if (isRobot(p) && !robot) throw new Error(`${path} needs ${p}, which is not in the game`);
    return robot && !isRobot(p) ? `require(script.Parent.Parent.Rules.${named(p)})` : `require(script.Parent.${named(p)})`;
  });
  const file = `--!nocheck\n--!nolint\n--!optimize 2\n--!native\n-- Made by roblox/tools/pack.mjs from ${path.replaceAll('.', '/')}.ts. Change that file, not this one.\n${text}`;
  most = Math.max(most, file.length);
  writeFileSync(join(robot ? out.test : out.game, `${named(path)}.luau`), file);
}
// Roblox will not open a script longer than this
if (most > 190000) throw new Error(`a script is ${most} characters long`);
console.log(`rules packed, longest ${most} characters`);
