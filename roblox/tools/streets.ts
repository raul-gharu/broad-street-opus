/** Tells art.py where everything stands on each street, and where its lights are. */
import { SCENERY, TITLE_GLOWS } from '../../src/data/scenery';

const streets = Object.fromEntries(Object.entries(SCENERY).map(([id, s]) => [id, { pieces: s.pieces, glows: s.glows, haze: s.haze }]));
process.stdout.write(JSON.stringify({ ...streets, title: { pieces: [{ tex: 'title', x: 320, y: 360, sf: 0, z: 0 }], glows: TITLE_GLOWS, haze: [] } }));
