/** Words the HUD and menus share, including what each control is called on whatever the player is holding. */
import type { Kind } from '../sim/types';

export const TIER_NAME = ['Pristine', 'Marked', 'Bloodied', 'Ruined'] as const;
export const KIND_NAME: Record<Kind, string> = { hero: 'Ellis', brawler: 'Brawler', striker: 'Striker', thug: 'Enforcer', gunman: 'Gunman', fiend: 'Crackhead', anvil: 'Anvil', magpie: 'Magpie', sable: 'Sable', gauntlet: 'Gauntlet', tempest: 'Tempest', alderman: 'The Alderman' };

export type Device = 'keys' | 'touch' | 'pad';
type Action = 'move' | 'light' | 'heavy' | 'jump' | 'dash' | 'shoot' | 'focus' | 'pause';
const NAMES: Record<Device, Record<Action, string>> = {
  keys: { move: 'WASD or arrows', light: 'J', heavy: 'K', jump: 'Space', dash: 'Shift', shoot: 'L', focus: 'E', pause: 'P' },
  touch: { move: 'the stick', light: 'Light', heavy: 'Heavy', jump: 'Jump', dash: 'Dash', shoot: 'Shoot', focus: 'Focus', pause: 'Pause' },
  pad: { move: 'the left stick', light: 'X', heavy: 'Y', jump: 'A', dash: 'B', shoot: 'RT', focus: 'LB', pause: 'Start' },
};
let device: Device = 'keys';
export const setDevice = (d: Device): void => {
  device = d;
};
export const getDevice = (): Device => device;
export const say = (a: Action): string => NAMES[device][a];
