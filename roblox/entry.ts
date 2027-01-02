/** Everything the Roblox version takes from the browser version: the rules, the streets, the script and nothing that draws. */
import { Rng } from '../src/sim/rng';
import { World, type WorldOptions } from '../src/sim/world';

// Roblox's language has no `new`
export const newWorld = (o: WorldOptions): World => new World(o);
export const newRng = (seed: number): Rng => new Rng(seed);

export { VIEW_W, FLOOR0, FLOOR1, EDGE, BACK_UP, laneY } from '../src/sim/street';
export { emptyPad, grade, STYLE, STYLE_AT, FOCUS, COMBO_WINDOW, GRADES } from '../src/sim/rules';
export { bead } from '../src/sim/foes';
export { bossBeads, TURNS, MASH } from '../src/sim/bosses';
export { TRAM, LINE } from '../src/sim/hazards';
export { STAGES, PROPS, PICKUPS } from '../src/data/stages';
export { STORY, PEOPLE, PROLOGUE, EPILOGUE } from '../src/data/story';
export { FOES, BOSSES, DIFFICULTY } from '../src/data/foes';
export { HERO } from '../src/data/hero';
export { HERO_MOVES } from '../src/data/moves';
