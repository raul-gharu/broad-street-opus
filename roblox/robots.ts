/** The playtest robots and the sum that compares two runs, for roblox/tests only. They are not in the game. */
import { Mark } from '../tools/qa/mark';

export const newMark = (): Mark => new Mark();
export { fold } from '../tools/qa/mark';
export { masher, skilled } from '../tools/qa/bots';
