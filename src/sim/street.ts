/** The size of the street. On its own so that the rules and the world can both use it without asking each other. */
export const VIEW_W = 640;
/** How near the side of the screen a fighter may stand. Wide enough that nobody is ever cut in half by it. */
export const EDGE = { hero: 32, foe: 40 };
export const FLOOR0 = 240;
export const FLOOR1 = 338;
export const laneY = (l: number): number => FLOOR0 + 4 + l * (FLOOR1 - FLOOR0 - 6);
/** How long a player lies there before he gets up by himself, so long as somebody is still standing. */
export const BACK_UP = 480;
