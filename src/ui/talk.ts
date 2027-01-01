/**
 * People talking. Messages slide in at the side and never stop play. The meeting before a boss takes the screen, and a
 * press moves it on, a press of Heavy or the Skip button ends it, and left alone it carries on by itself.
 */
import { audio } from '../audio/engine';
import { PEOPLE, type Line, type Who } from '../data/story';
import { emptyPad, type Pad } from '../sim/rules';
import type { BossKind } from '../sim/types';
import { getDevice, say } from './labels';

/** letters a second */
const TYPE = 52;
/** how long a line stays once it has been said, in milliseconds */
const linger = (s: string): number => 1900 + s.length * 58;
/** the first moment of a scene ignores buttons, because he was still running when it began */
const DEAF = 420;
/** Where each boss's eyes are in their tall portrait, in its own pixels: top left of a 104 x 28 strip. */
const EYES: Record<BossKind, [x: number, y: number]> = { anvil: [58, 55], magpie: [50, 70], sable: [58, 70], gauntlet: [50, 58], tempest: [58, 74], alderman: [58, 52] };
/** a low voice and a light one should not click the same way */
const VOICE: Partial<Record<Who, number>> = { ellis: 1, grace: 1.5, noor: 1.3, haris: 1.1, unknown: 0.62, anvil: 0.6, magpie: 1.45, sable: 0.78, gauntlet: 0.7, tempest: 1.05, alderman: 0.84 };

const esc = (s: string): string => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
/** Room on the 640x360 grid that a message covers, so that floating words can keep off it. */

export class Talk {
  private el: HTMLElement;
  private noteEl: HTMLElement;
  private barkEl: HTMLElement;
  private meetEl: HTMLElement;
  private sayEl: HTMLElement;
  private cut: HTMLImageElement;
  private notes: { who: Who; say: string; hold: number }[] = [];
  private noteT = 0;
  private barkT = 0;
  /** what each of them covers, in the picture's own units */
  private room = new Map<HTMLElement, { x: number; y: number; w: number; h: number }>();
  private lines: Line[] = [];
  private i = 0;
  /** ms since this line began, and since the scene did */
  private t = 0;
  private age = 0;
  private shown = 0;
  private was: Pad = emptyPad();
  private done: (() => void) | null = null;
  /** how his suit looks tonight */
  tier = 0;
  /** no sliding about */
  calm = false;
  /** the middle of the screen is taken by a name card, so messages hang on */
  wait = false;

  constructor(parent: HTMLElement) {
    this.el = document.createElement('div');
    this.el.className = 'talk';
    this.el.innerHTML = `
      <div class="tk-note" role="status" hidden><img alt="" width="56" height="56"><div><b></b><p></p></div></div>
      <div class="tk-bark" role="status" hidden><i></i><p></p></div>
      <section class="tk-meet" role="dialog" aria-label="Conversation" hidden>
        <div class="tk-slash"></div><div class="tk-band"></div><img class="tk-cut" alt="">
        <div class="tk-box"><b class="tk-name"></b><p class="tk-say" aria-hidden="true"></p></div>
        <p class="sr" aria-live="polite"></p>
        <div class="tk-foot"><span class="tk-keys"></span><button type="button" class="tk-skip">Skip</button></div>
      </section>`;
    parent.append(this.el);
    const q = <T extends HTMLElement>(s: string): T => this.el.querySelector<T>(s)!;
    this.noteEl = q('.tk-note');
    this.barkEl = q('.tk-bark');
    this.meetEl = q('.tk-meet');
    this.sayEl = q('.tk-say');
    this.cut = q<HTMLImageElement>('.tk-cut');
    this.meetEl.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      if ((e.target as HTMLElement).closest('.tk-skip')) this.finish();
      else if (this.age > DEAF) this.next();
    });
    q('.tk-skip').addEventListener('click', () => this.finish());
    window.addEventListener('keydown', (e) => {
      if (e.code !== 'Enter' || e.repeat || !this.open || document.documentElement.dataset.modal === 'true' || this.age < DEAF) return;
      e.preventDefault();
      this.next();
    });
  }

  /** A conversation has the screen. */
  get open(): boolean {
    return this.lines.length > 0;
  }
  /** Which parts of the picture are covered by words. */
  rooms(): { x: number; y: number; w: number; h: number }[] {
    const up = [this.noteT > 0 && this.noteEl, this.barkT > 0 && this.barkEl];
    return up.flatMap((e) => (e && this.room.get(e)) || []);
  }
  /** For the playtest. */
  state(): Record<string, unknown> {
    return { open: this.open, line: this.i, of: this.lines.length, note: this.noteT > 0 ? this.noteEl.querySelector('p')!.textContent : null, bark: this.barkT > 0 ? this.barkEl.querySelector('p')!.textContent : null };
  }

  /** Something on his phone, or on his mind. `hold` waits that long first, in milliseconds. */
  note(l: Line, hold = 0): void {
    this.notes.push({ ...l, hold });
  }
  /** Shouted across the street in the middle of a fight. */
  bark(who: BossKind, text: string): void {
    const [x, y] = EYES[who];
    this.barkEl.style.setProperty('--c', PEOPLE[who].colour);
    const i = this.barkEl.querySelector<HTMLElement>('i')!;
    i.style.backgroundImage = `url("assets/ui/talk_${who}.png")`;
    i.style.setProperty('--ex', String(-x));
    i.style.setProperty('--ey', String(-y));
    this.barkEl.querySelector('p')!.textContent = text;
    this.barkT = 2700;
    this.show(this.barkEl);
  }

  meet(lines: readonly Line[], done: () => void): void {
    this.drop();
    this.lines = [...lines];
    this.done = done;
    this.i = 0;
    this.age = 0;
    this.was = { ...emptyPad(), light: true, heavy: true, jump: true };
    const d = getDevice();
    this.meetEl.querySelector('.tk-keys')!.textContent = d === 'touch' ? 'Tap to go on' : `${say('light')} to go on, ${say('heavy')} to skip`;
    // fetched before they are needed, so that no face arrives late
    for (const who of new Set(lines.map((l) => l.who))) new Image().src = this.face(who);
    this.show(this.meetEl);
    document.documentElement.dataset.talk = 'true';
    this.line();
  }
  private face(who: Who): string {
    return `assets/ui/talk_${who === 'ellis' ? `hero${this.tier}` : who}.png`;
  }
  private line(): void {
    const l = this.lines[this.i]!;
    const p = PEOPLE[l.who];
    const before = this.lines[this.i - 1]?.who;
    this.t = 0;
    this.shown = 0;
    this.meetEl.style.setProperty('--c', p.colour);
    this.meetEl.dataset.side = l.who === 'ellis' ? 'left' : 'right';
    this.meetEl.querySelector('.tk-name')!.textContent = p.name;
    this.meetEl.querySelector('.sr')!.textContent = `${p.name}: ${l.say}`;
    this.sayEl.innerHTML = '';
    if (before !== l.who) {
      this.cut.src = this.face(l.who);
      // restart the slide-in
      this.meetEl.classList.remove('cut');
      void this.meetEl.offsetWidth;
      this.meetEl.classList.add('cut');
      audio.play('swipe', { gain: 0.5, vary: 0.05 });
    }
    if (this.calm) this.type(l.say.length);
  }
  /** Letters that have not been said yet are there but invisible, so no word ever jumps to the next row as it is typed. */
  private type(n: number): void {
    const s = this.lines[this.i]!.say;
    this.shown = Math.min(s.length, n);
    this.sayEl.innerHTML = `${esc(s.slice(0, this.shown))}<span>${esc(s.slice(this.shown))}</span>`;
    this.sayEl.classList.toggle('all', this.shown >= s.length);
  }
  private next(): void {
    const l = this.lines[this.i];
    if (!l) return;
    if (this.shown < l.say.length) {
      this.type(l.say.length);
      this.t = (l.say.length / TYPE) * 1000;
      return;
    }
    this.i++;
    if (this.i >= this.lines.length) this.finish();
    else this.line();
  }
  private finish(): void {
    if (!this.open) return;
    const f = this.done;
    this.lines = [];
    this.done = null;
    this.hide(this.meetEl);
    document.documentElement.dataset.talk = 'false';
    audio.play('swipe', { gain: 0.35, rate: 0.8 });
    f?.();
  }

  /** What the player is holding, while a conversation is open. */
  pad(p: Pad): void {
    const was = this.was;
    this.was = { ...p };
    if (!this.open || this.age < DEAF) return;
    if (p.heavy && !was.heavy) this.finish();
    else if ((p.light && !was.light) || (p.jump && !was.jump)) this.next();
  }

  /** Real milliseconds. Not called while the game is paused, so a pause never eats a line. */
  update(ms: number): void {
    if (this.open) {
      this.age += ms;
      this.t += ms;
      const l = this.lines[this.i]!;
      const want = Math.floor((this.t / 1000) * TYPE);
      if (this.shown < l.say.length && want > this.shown) {
        const was = this.shown;
        this.type(want);
        // one click for every third letter, and none for the gaps
        if (Math.floor(this.shown / 3) !== Math.floor(was / 3) && /\w/.test(l.say[this.shown - 1] ?? '')) audio.play('blip', { gain: 0.16, rate: VOICE[l.who] ?? 1, vary: 0.07 });
      } else if (this.shown >= l.say.length && this.t > (l.say.length / TYPE) * 1000 + linger(l.say)) this.next();
      return;
    }
    if (this.barkT > 0 && (this.barkT -= ms) <= 0) this.hide(this.barkEl);
    if (this.noteT > 0) {
      this.noteT -= ms;
      if (this.noteT <= 0) this.hide(this.noteEl);
      return;
    }
    const n = this.notes[0];
    if (!n) return;
    n.hold -= ms;
    if (n.hold > 0 || this.wait) return;
    this.notes.shift();
    this.put(n);
  }
  private put(n: Line): void {
    const p = PEOPLE[n.who];
    this.noteEl.style.setProperty('--c', p.colour);
    this.noteEl.dataset.who = n.who;
    this.noteEl.querySelector('img')!.src = `assets/ui/p_${n.who === 'ellis' ? `hero${this.tier}` : n.who}.png`;
    this.noteEl.querySelector('b')!.textContent = p.name;
    this.noteEl.querySelector('p')!.textContent = n.say;
    this.noteT = 2600 + n.say.length * 62;
    this.show(this.noteEl);
    if (n.who !== 'ellis') audio.play('buzz', { gain: 0.55, vary: 0 });
  }

  private show(e: HTMLElement): void {
    e.hidden = false;
    e.classList.remove('out', 'in');
    const u = this.el.offsetWidth / 640 || 1;
    this.room.set(e, { x: e.offsetLeft / u - 4, y: e.offsetTop / u - 4, w: e.offsetWidth / u + 8, h: e.offsetHeight / u + 8 });
    e.classList.add('in');
  }
  private hide(e: HTMLElement): void {
    e.classList.remove('in');
    e.classList.add('out');
    setTimeout(() => {
      if (e.classList.contains('out')) e.hidden = true;
    }, 240);
  }
  /** Messages and shouts go, whatever they were. */
  drop(): void {
    this.notes = [];
    if (this.noteT > 0) this.hide(this.noteEl);
    if (this.barkT > 0) this.hide(this.barkEl);
    this.noteT = this.barkT = 0;
  }
  /** The stage has gone, and whoever was speaking with it. */
  clear(): void {
    this.drop();
    this.lines = [];
    this.done = null;
    this.wait = false;
    for (const e of [this.noteEl, this.barkEl, this.meetEl]) e.hidden = true;
    document.documentElement.dataset.talk = 'false';
  }
}
