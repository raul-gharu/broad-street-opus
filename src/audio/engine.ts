/** Web Audio: one sprite of effects, and music as two layers in step so a boss can bring the second one in. */
export type Track = 'title' | 'park' | 'bullring' | 'digbeth' | 'erdington' | 'ladypool' | 'broad';
interface PlayOptions { gain?: number; rate?: number; pan?: number; vary?: number; delay?: number }
interface Playing { track: Track; main: AudioBufferSourceNode; boss: AudioBufferSourceNode | null; mainGain: GainNode; bossGain: GainNode; out: GainNode }
interface LoopInfo { start: number; length: number; boss: boolean }

const DIR = 'assets/audio/';

export class Engine {
  private ctx: AudioContext | null = null;
  private master!: GainNode;
  private sfxBus!: GainNode;
  private musicBus!: GainNode;
  private lowpass!: BiquadFilterNode;
  private duckBus!: GainNode;
  private sprite: AudioBuffer | null = null;
  private map: Record<string, [number, number]> = {};
  private loops: Record<string, LoopInfo> = {};
  private files = new Map<string, Promise<AudioBuffer | null>>();
  private raw = new Map<string, Promise<ArrayBuffer | null>>();
  private now: Playing | null = null;
  private want: Track | null = null;
  private wantBoss = false;
  private last = new Map<string, number>();
  private levels = { music: 0.7, sfx: 0.85, mute: false };
  private paused = false;

  /** Start fetching straight away; decoding waits for the first press, when browsers allow sound. */
  preload(): void {
    void this.fetch('sfx.flac');
    void this.fetch('audio.json');
  }
  private fetch(name: string): Promise<ArrayBuffer | null> {
    let p = this.raw.get(name);
    if (!p) {
      p = fetch(DIR + name).then((r) => (r.ok ? r.arrayBuffer() : null)).catch(() => null);
      this.raw.set(name, p);
    }
    return p;
  }

  /** Call from a real key press, click or touch. */
  unlock(): void {
    if (this.ctx) {
      // not just 'suspended': an iPhone says 'interrupted' after a call or a notification
      if (this.ctx.state !== 'running' && !this.paused) void this.ctx.resume();
      return;
    }
    const AC = window.AudioContext ?? (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!AC) return;
    const c = new AC({ latencyHint: 'interactive' });
    this.ctx = c;
    const glue = c.createDynamicsCompressor();
    glue.threshold.value = -9;
    glue.knee.value = 6;
    glue.ratio.value = 5;
    glue.attack.value = 0.002;
    glue.release.value = 0.12;
    this.master = c.createGain();
    this.sfxBus = c.createGain();
    this.musicBus = c.createGain();
    this.duckBus = c.createGain();
    this.lowpass = c.createBiquadFilter();
    this.lowpass.type = 'lowpass';
    this.lowpass.frequency.value = 20000;
    this.sfxBus.connect(glue);
    this.musicBus.connect(this.lowpass).connect(this.duckBus).connect(glue);
    glue.connect(this.master).connect(c.destination);
    this.apply();
    void this.boot(c);
  }
  private async boot(c: AudioContext): Promise<void> {
    const [json, takes] = await Promise.all([this.fetch('audio.json'), this.fetch('sfx.flac')]);
    if (json) {
      // some hosts answer a missing file with a web page; without its index the game simply plays on in silence
      try {
        const j = JSON.parse(new TextDecoder().decode(json)) as { sfx: Record<string, [number, number]>; loops: Record<string, LoopInfo> };
        this.map = j.sfx;
        this.loops = j.loops;
      } catch {
        console.warn('Sound index could not be read; playing without sound.');
      }
    }
    if (takes) this.sprite = await c.decodeAudioData(takes.slice(0)).catch(() => null);
    if (this.want) this.music(this.want, this.wantBoss);
  }

  set(o: Partial<typeof this.levels>): void {
    Object.assign(this.levels, o);
    this.apply();
  }
  private apply(): void {
    if (!this.ctx) return;
    const t = this.ctx.currentTime;
    this.master.gain.setTargetAtTime(this.levels.mute ? 0 : 0.9, t, 0.02);
    this.sfxBus.gain.setTargetAtTime(this.levels.sfx, t, 0.02);
    this.musicBus.gain.setTargetAtTime(this.levels.music * 0.62, t, 0.05);
  }
  get ready(): boolean {
    return !!this.sprite;
  }
  get state(): { context: string; sprite: boolean; track: string | null; boss: boolean } {
    return { context: this.ctx?.state ?? 'none', sprite: !!this.sprite, track: this.now?.track ?? null, boss: this.wantBoss };
  }

  // ---------------------------------------------------------------- effects
  play(name: string, o: PlayOptions = {}): void {
    const c = this.ctx;
    const at = this.map[name];
    if (!c || !this.sprite || !at || c.state !== 'running') return;
    // the same sound twice in one frame only gets louder and harsher
    const t = c.currentTime;
    if (t - (this.last.get(name) ?? -1) < 0.028) return;
    this.last.set(name, t);
    const s = c.createBufferSource();
    s.buffer = this.sprite;
    s.playbackRate.value = (o.rate ?? 1) * (1 + (Math.random() - 0.5) * 2 * (o.vary ?? 0.05));
    const g = c.createGain();
    g.gain.value = o.gain ?? 1;
    s.connect(g);
    if (o.pan && c.createStereoPanner) {
      const p = c.createStereoPanner();
      p.pan.value = Math.max(-0.8, Math.min(0.8, o.pan));
      g.connect(p).connect(this.sfxBus);
    } else g.connect(this.sfxBus);
    s.start(t + (o.delay ?? 0), at[0], at[1]);
  }
  /** One of several takes, never the same twice running. */
  pick(base: string, n: number, o: PlayOptions = {}): void {
    let i = 1 + Math.floor(Math.random() * n);
    if (this.last.get(`${base}#`) === i) i = (i % n) + 1;
    this.last.set(`${base}#`, i);
    this.play(`${base}${i}`, o);
  }

  // ---------------------------------------------------------------- music
  private buffer(name: string): Promise<AudioBuffer | null> {
    let p = this.files.get(name);
    if (!p) {
      p = this.fetch(name).then((b) => (b && this.ctx ? this.ctx.decodeAudioData(b.slice(0)).catch(() => null) : null));
      this.files.set(name, p);
    }
    return p;
  }
  /** Fetch a stage's music ahead of time so it starts with the stage. */
  warm(track: Track): void {
    void this.fetch(`${track}.mp3`);
    if (track !== 'title') void this.fetch(`${track}-boss.mp3`);
  }
  music(track: Track | null, boss = false): void {
    this.want = track;
    this.wantBoss = boss;
    const c = this.ctx;
    if (!c || !Object.keys(this.loops).length) return;
    if (this.now && this.now.track === track) {
      this.blend(boss, 0.8);
      return;
    }
    this.stop(0.7);
    if (track) void this.start(track);
  }
  private async start(track: Track): Promise<void> {
    const c = this.ctx!;
    const info = this.loops[track];
    if (!info) return;
    const [main, boss] = await Promise.all([this.buffer(`${track}.mp3`), info.boss ? this.buffer(`${track}-boss.mp3`) : Promise.resolve(null)]);
    if (!main || this.want !== track || this.now) return;
    const out = c.createGain();
    out.connect(this.musicBus);
    const make = (b: AudioBuffer, level: number): [AudioBufferSourceNode, GainNode] => {
      const s = c.createBufferSource();
      const g = c.createGain();
      s.buffer = b;
      s.loop = true;
      s.loopStart = info.start;
      s.loopEnd = info.start + info.length;
      g.gain.value = level;
      s.connect(g).connect(out);
      return [s, g];
    };
    const [m, mg] = make(main, 1);
    const [b, bg] = boss ? make(boss, 0) : [null, c.createGain()];
    const at = c.currentTime + 0.06;
    out.gain.setValueAtTime(0, at);
    out.gain.linearRampToValueAtTime(1, at + 0.5);
    m.start(at, info.start);
    b?.start(at, info.start);
    this.now = { track, main: m, boss: b, mainGain: mg, bossGain: bg, out };
    this.blend(this.wantBoss, 0.05);
  }
  private blend(boss: boolean, secs: number): void {
    const n = this.now;
    if (!n || !this.ctx) return;
    const t = this.ctx.currentTime;
    n.mainGain.gain.setTargetAtTime(boss && n.boss ? 0.62 : 1, t, secs / 3);
    n.bossGain.gain.setTargetAtTime(boss ? 1 : 0, t, secs / 3);
  }
  private stop(secs: number): void {
    const n = this.now;
    if (!n || !this.ctx) return;
    const t = this.ctx.currentTime;
    n.out.gain.cancelScheduledValues(t);
    n.out.gain.setTargetAtTime(0, t, secs / 3);
    n.main.stop(t + secs + 0.2);
    n.boss?.stop(t + secs + 0.2);
    this.now = null;
  }
  /** Dip the music for a moment so a big hit or a line of drama reads. */
  duck(depth: number, secs: number): void {
    if (!this.ctx) return;
    const t = this.ctx.currentTime;
    const g = this.duckBus.gain;
    g.cancelScheduledValues(t);
    g.setTargetAtTime(1 - depth, t, 0.012);
    g.setTargetAtTime(1, t + secs, 0.16);
  }
  /** Muffle the music under a menu, or while he is on the floor. */
  muffle(on: boolean): void {
    if (!this.ctx) return;
    this.lowpass.frequency.setTargetAtTime(on ? 520 : 20000, this.ctx.currentTime, on ? 0.08 : 0.2);
  }
  /** The tab is hidden: stop the clock as well as the sound. */
  suspend(on: boolean): void {
    this.paused = on;
    if (!this.ctx) return;
    if (on) void this.ctx.suspend();
    else void this.ctx.resume();
  }
}
export const audio = new Engine();
