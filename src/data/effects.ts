/** How many drawings each baked effect has, and which chips fly off which material. */
export const EFFECT_FRAMES: Record<string, number> = { hitl: 5, hith: 6, hitc: 7, hurt: 5, block: 5, wave: 7, surge: 8, ping: 6, dust: 6, puff: 5, smoke: 6, spray: 6, gore: 5, gorb: 5, muzzle: 3, glint: 7 };
export const CHIPS: Record<string, number[]> = { wood: [0, 1], metal: [2], mixed: [2, 3], plastic: [3, 4] };
