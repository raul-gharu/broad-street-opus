/** People talking. In Roblox: src/client/Talk.luau, by way of src/show/ui_talk.luau */
import type { Line } from '../data/story';
import type { Pad } from '../sim/rules';
import type { BossKind } from '../sim/types';
export interface Talk {
  tier: number;
  calm: boolean;
  wait: boolean;
  note(l: Line, hold?: number): void;
  bark(who: BossKind, text: string): void;
  meet(lines: readonly Line[], done: (this: void) => void): void;
  pad(p: Pad): void;
  rooms(): { x: number; y: number; w: number; h: number }[];
  drop(): void;
  clear(): void;
}
