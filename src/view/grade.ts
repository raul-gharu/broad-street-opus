/** One full-screen pass at 640x360: each stage's colour grade, the vignette, the Focus pulse and hit flashes. */
import Phaser from 'phaser';

const NODE = 'FilterBroadStreetGrade';
const FRAG = `
#pragma phaserTemplate(shaderName)
precision mediump float;
uniform sampler2D uMainSampler;
uniform vec3 uLift;
uniform vec3 uGain;
uniform vec3 uShadow;
uniform vec3 uLight;
uniform vec4 uMix;    // saturation, contrast, vignette, split strength
uniform vec4 uPulse;  // focus, its beat (0..1), low health, grey
uniform vec4 uFlash;  // rgb, amount
varying vec2 outTexCoord;
void main ()
{
    vec4 src = texture2D(uMainSampler, outTexCoord);
    vec3 c = src.rgb;
    c = c * uGain + uLift * (1.0 - c);
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    // split tone: shadows lean one way, highlights the other
    c = mix(c, mix(uShadow, uLight, smoothstep(0.12, 0.85, l)) * (l + 0.18), uMix.w);
    float focus = uPulse.x;
    float beat = uPulse.y;
    float sat = uMix.x + focus * 0.16 - uPulse.w * 0.85;
    c = mix(vec3(l), c, sat);
    c = (c - 0.42) * (uMix.y + focus * 0.07) + 0.42;
    vec2 q = outTexCoord - 0.5;
    float d = dot(q * vec2(1.0, 1.12), q * vec2(1.0, 1.12)) * 2.0;
    float edge = smoothstep(0.16, 0.62, d);
    c *= 1.0 - edge * uMix.z;
    // Focus burns gold at the rim; low health throbs crimson
    float rim = smoothstep(0.36, 0.95, d);
    c += vec3(0.95, 0.50, 0.12) * rim * focus * (0.40 + 0.16 * beat);
    c = mix(c, vec3(0.62, 0.03, 0.08), rim * uPulse.z * (0.55 + 0.25 * beat));
    c = mix(c, uFlash.rgb, uFlash.a);
    gl_FragColor = vec4(clamp(c, 0.0, 1.0), src.a);
}
`;

type V3 = [number, number, number];
export interface Look {
  lift: V3;
  gain: V3;
  shadow: V3;
  light: V3;
  sat: number;
  contrast: number;
  vignette: number;
  split: number;
}
export const LOOKS: Record<'park' | 'bullring' | 'digbeth' | 'erdington' | 'ladypool' | 'broad' | 'title', Look> = {
  // warm amber over deep teal
  park: { lift: [0.0, 0.018, 0.022], gain: [1.07, 1.0, 0.92], shadow: [0.10, 0.34, 0.36], light: [1.0, 0.74, 0.44], sat: 1.06, contrast: 1.05, vignette: 0.34, split: 0.13 },
  // electric cobalt with silver highlights
  bullring: { lift: [0.004, 0.01, 0.045], gain: [0.96, 1.0, 1.12], shadow: [0.10, 0.16, 0.62], light: [0.84, 0.93, 1.0], sat: 1.10, contrast: 1.07, vignette: 0.38, split: 0.13 },
  // sodium orange against blue-black, neon left loud
  digbeth: { lift: [0.008, 0.004, 0.03], gain: [1.06, 0.99, 1.07], shadow: [0.13, 0.09, 0.44], light: [1.0, 0.70, 0.46], sat: 1.16, contrast: 1.10, vignette: 0.44, split: 0.12 },
  // fog: the colour washed out of everything but the street lamps
  erdington: { lift: [0.022, 0.034, 0.034], gain: [0.98, 1.01, 0.98], shadow: [0.16, 0.32, 0.34], light: [1.0, 0.82, 0.58], sat: 0.82, contrast: 1.03, vignette: 0.42, split: 0.15 },
  // plum shadows, gold and pink light
  ladypool: { lift: [0.014, 0.0, 0.026], gain: [1.08, 0.99, 1.04], shadow: [0.34, 0.07, 0.42], light: [1.0, 0.78, 0.54], sat: 1.18, contrast: 1.08, vignette: 0.38, split: 0.12 },
  // black and violet, and every sign fighting it
  broad: { lift: [0.004, 0.002, 0.026], gain: [1.02, 0.98, 1.12], shadow: [0.13, 0.06, 0.46], light: [0.92, 0.86, 1.0], sat: 1.16, contrast: 1.14, vignette: 0.46, split: 0.13 },
  title: { lift: [0, 0, 0.01], gain: [1.02, 1, 1], shadow: [0.12, 0.12, 0.4], light: [1, 0.8, 0.6], sat: 1.04, contrast: 1.02, vignette: 0.32, split: 0.05 },
};

export class GradeController extends Phaser.Filters.Controller {
  look: Look = LOOKS.park;
  focus = 0;
  time = 0;
  low = 0;
  grey = 0;
  /** the street lights are out: 0 to 1 */
  dark = 0;
  flash: [number, number, number, number] = [1, 1, 1, 0];
  constructor(camera: Phaser.Cameras.Scene2D.Camera) {
    super(camera, NODE);
  }
}

class GradeNode extends Phaser.Renderer.WebGL.RenderNodes.BaseFilterShader {
  constructor(manager: Phaser.Renderer.WebGL.RenderNodes.RenderNodeManager) {
    super(NODE, manager, undefined, FRAG);
  }
  override setupUniforms(controller: Phaser.Filters.Controller): void {
    const c = controller as GradeController;
    const p = (this as unknown as { programManager: { setUniform(n: string, v: unknown): void } }).programManager;
    p.setUniform('uLift', c.look.lift);
    const on = 1 - 0.2 * c.dark;
    p.setUniform('uGain', c.look.gain.map((v, i) => v * (i === 2 ? on + 0.08 * c.dark : on)));
    p.setUniform('uShadow', c.look.shadow);
    p.setUniform('uLight', c.look.light);
    p.setUniform('uMix', [c.look.sat - 0.12 * c.dark, c.look.contrast + 0.1 * c.dark, c.look.vignette + 0.18 * c.dark, c.look.split]);
    p.setUniform('uPulse', [c.focus, 0.5 + 0.5 * Math.sin(c.time * 7), c.low, c.grey]);
    p.setUniform('uFlash', c.flash);
  }
}

/** Adds the grade to a camera. Returns null on the Canvas fallback, which simply shows the art ungraded. */
export function addGrade(scene: Phaser.Scene, look: Look): GradeController | null {
  const r = scene.game.renderer as Phaser.Renderer.WebGL.WebGLRenderer;
  if (r.type !== Phaser.WEBGL || !r.renderNodes) return null;
  if (!r.renderNodes.hasNode(NODE)) r.renderNodes.addNodeConstructor(NODE, GradeNode as never);
  const cam = scene.cameras.main;
  const g = new GradeController(cam);
  g.look = look;
  cam.filters.external.add(g);
  return g;
}
