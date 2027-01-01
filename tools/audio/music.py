"""The soundtrack. Seven loops sharing one four-note idea (home, third, fifth, fourth), each with its own Birmingham in it.

  park      Steppers dub with a melodica lead: Handsworth's sound systems. The boss brings a dhol and guitars.
  bullring  Glassy electro, 124 bpm: fifteen thousand discs. The boss brings galloping guitars and strings.
  digbeth   Grime into warehouse techno, 140 bpm. The boss brings down-tuned chugs and a breakbeat.
  erdington Slow, low and heavy, 84 bpm, with a church bell: this side of the city is where heavy metal comes from.
            The boss brings the riff, a choir and a gavel.
  ladypool  A garage shuffle at 132 bpm with a tumbi, a flute and tabla. The boss brings the full dhol, and the wind.
  broad     Everything, 150 bpm: each earlier street's instrument comes back in turn. The boss brings the orchestra.
  title     Slow keys, brushes and rain.

Every stage has a second layer, in step with the first, that the game fades in for the boss.
    python tools/audio/music.py [track ...]
"""
import json
import subprocess
import sys

import numpy as np
from scipy import signal
from scipy.io import wavfile

from synth import (Bus, ROOT, SR, loudness, adsr, bw, chord_gtr, clap, crash, decay, dhol_high, dhol_low, drive, eq, hat, hz, kick, ladder, limit, m, noise, osc, pluck, rim, shaker, sidechain, snare, svf, t_, tom)

OUT = ROOT / "public/assets/audio"
TMP = ROOT / "forge-work/audio"
PRE, POST = 0.25, 0.6  # spare audio either side of the loop, so an encoder's padding can never make a gap
rng = np.random.default_rng(5)
TRIAD = {"m": (0, 3, 7), "M": (0, 4, 7), "7": (0, 4, 7, 10)}


class Song:
    def __init__(self, bpm, bars):
        self.beat = 60 / bpm
        self.s = self.beat / 4
        self.bars = bars
        self.loop = int(round(bars * 4 * self.beat * SR))

    def at(self, bar, step, swing=0.0):
        """bar counts from 1, step in sixteenths."""
        return ((bar - 1) * 16 + step + (swing if int(step) % 2 else 0)) * self.s

    def bus(self):
        return Bus(self.loop)


# ------------------------------------------------------------------ voices
def dub_bass(note, secs):
    n = int((secs + 0.05) * SR)
    f = hz(note)
    x = osc("tri", f, n) * 0.8 + np.sin(2 * np.pi * f * np.arange(n) / SR) * 0.7 + osc("saw", f, n) * 0.16
    y = np.tanh(ladder(x, 240 + 520 * decay(n, 0.22), 0.25, 1.2) * 1.25)
    grit = bw(np.tanh(y * 3.2), (180, 1100), "band") * 0.22  # harmonics, so small speakers still carry the line
    return (y + grit) * adsr(n, 0.004, 0.3, 0.75, 0.05)


def organ(notes, secs, a=0.003, tone=(1, 0.6, 0.35, 0.22)):
    n = int(secs * SR)
    i = np.arange(n) / SR
    x = sum(sum(g * np.sin(2 * np.pi * hz(k) * h * i + k) for h, g in zip((1, 2, 3, 4), tone)) for k in notes)
    x += sum(osc("saw", hz(k) * 1.003, n, 0.3) for k in notes) * 0.16
    return bw(np.tanh(x * 0.45), 340, "high") * adsr(n, a, 0.09, 0.35, 0.05)


def melodica(note, secs, vib=0.006):
    n = int((secs + 0.09) * SR)
    i = np.arange(n) / SR
    v = 1 + vib * np.sin(2 * np.pi * 5.3 * i) * np.clip((i - 0.16) / 0.25, 0, 1)
    f = hz(note) * v * (1 - 0.018 * np.exp(-i * 34))
    x = osc("pulse", f, n, 0.1, 0.27) * 0.6 + osc("pulse", f * 1.0018, n, 0.6, 0.38) * 0.4 + osc("saw", f * 2, n) * 0.12
    x = ladder(x, 1500 + 1500 * np.clip(i / 0.09, 0, 1), 0.12, 0.9) + bw(noise(n), (1800, 5200), "band") * 0.03
    return x * adsr(n, 0.028, 0.5, 0.82, 0.08)


def bell(note, secs=0.5, ratio=3.5, index=2.6, vel=1.0):
    """Glass: a two-operator FM bell."""
    n = int(secs * SR)
    i = np.arange(n) / SR
    f = hz(note)
    mod = np.sin(2 * np.pi * f * ratio * i) * index * vel * np.exp(-i * 15)
    x = np.sin(2 * np.pi * f * i + mod) + 0.32 * np.sin(2 * np.pi * f * 2.002 * i + mod * 0.4) * np.exp(-i * 8)
    return x * np.exp(-i * 7.5) * np.clip(i / 0.002, 0, 1) * np.clip((secs - i) / 0.03, 0, 1) * 0.6


def pad(notes, secs, cut=1200, spread=0.006, a=0.35, r=0.5):
    n = int((secs + r) * SR)
    l, rr = np.zeros(n), np.zeros(n)
    for k in notes:
        for j, d in enumerate((-1, -0.45, 0, 0.5, 1)):
            w = osc("saw", hz(k) * (1 + d * spread), n, rng.random())
            l += w * (1 - 0.3 * j / 4)
            rr += w * (0.7 + 0.3 * j / 4)
    e = adsr(n, a, 0.6, 0.85, r)
    c = cut * (0.7 + 0.5 * np.clip(np.arange(n) / SR / (secs * 0.7), 0, 1))
    return ladder(l * 0.12, c, 0.2) * e, ladder(rr * 0.12, c, 0.2) * e


def pluck_bass(note, secs, cut=1700, res=0.45, sq=0.0):
    n = int((secs + 0.03) * SR)
    f = hz(note)
    x = osc("saw", f, n) * (1 - sq) + osc("pulse", f, n, 0, 0.42) * sq + osc("saw", f * 1.006, n, 0.4) * 0.35
    x = ladder(x, 130 + cut * np.exp(-np.arange(n) / SR * 17), res, 1.3)
    return np.tanh(x * 1.2 + np.sin(2 * np.pi * f * np.arange(n) / SR) * 0.55) * adsr(n, 0.002, 0.16, 0.5, 0.02)


def lead(note, secs, kind="saw", cut=3800, glide=None, vib=0.005, det=0.004):
    n = int((secs + 0.12) * SR)
    i = np.arange(n) / SR
    f = np.full(n, float(hz(note)))
    if glide is not None:
        f = hz(note) + (hz(glide) - hz(note)) * np.exp(-i * 38)
    f = f * (1 + vib * np.sin(2 * np.pi * 5.6 * i) * np.clip((i - 0.18) / 0.3, 0, 1))
    a = sum(osc(kind, f * (1 + d), n, rng.random(), 0.44) for d in (-det, 0, det)) / 2.3
    b = sum(osc(kind, f * (1 + d), n, rng.random(), 0.44) for d in (-det * 0.6, det * 0.4, det * 1.4)) / 2.3
    e = adsr(n, 0.01, 0.4, 0.75, 0.11)
    c = 700 + cut * (0.35 + 0.65 * np.exp(-i * 4))
    return ladder(a, c, 0.25) * e, ladder(b, c, 0.25) * e


def stab(notes, secs=0.17, cut=5200):
    """Short bowed-string stab, the sort grime borrowed from film scores."""
    n = int((secs + 0.1) * SR)
    l = sum(osc("saw", hz(k) * (1 + d), n, rng.random()) for k in notes for d in (-0.005, 0.0015, 0.006))
    r = sum(osc("saw", hz(k) * (1 + d), n, rng.random()) for k in notes for d in (-0.004, 0.0025, 0.007))
    e = adsr(n, 0.007, 0.12, 0.5, 0.09)
    k = 0.32 / len(notes)
    return bw(ladder(l * k, cut, 0.1), 170, "high") * e, bw(ladder(r * k, cut, 0.1), 170, "high") * e


def keys(notes, secs):
    """Electric piano: a tine and a soft body."""
    n = int(secs * SR)
    i = np.arange(n) / SR
    x = np.zeros(n)
    for k in notes:
        f = hz(k)
        x += np.sin(2 * np.pi * f * i + 1.1 * np.exp(-i * 3.2) * np.sin(2 * np.pi * f * i)) * np.exp(-i * 1.5)
        x += 0.13 * np.sin(2 * np.pi * f * 14 * i) * np.exp(-i * 26)
    trem = 0.22 * np.sin(2 * np.pi * 3.1 * i)
    e = np.clip(i / 0.004, 0, 1) * np.clip((secs - i) / 0.12, 0, 1) * 0.22
    return np.tanh(x * e * 1.3) * (1 + trem), np.tanh(x * e * 1.3) * (1 - trem)


def play(song, bus, voice, notes, vol=1.0, pan=0.0, **kw):
    """notes: (bar, step, steps long, name)."""
    for bar, st, ln, name in notes:
        bus.add(song.at(bar, st), voice(m(name) if isinstance(name, str) else name, ln * song.s * 0.96, **kw), vol, pan)


# ------------------------------------------------------------------ stage 1
def park():
    g = Song(108, 24)
    ch = "Am Am Dm Am Am Am G Em Am Am Dm Am F G Am Am F G Em Am F G Em E7".split()
    root = {"Am": ("A1", "m"), "Dm": ("D2", "m"), "G": ("G1", "M"), "Em": ("E1", "m"), "F": ("F1", "M"), "E7": ("E1", "7")}
    sw = 0.16
    drums, bass, skank, tune, soft = (g.bus() for _ in range(5))
    k, k2, sn, rm, sh = kick(52, 150, 0.28, 1.6, 0.35, 0.3), kick(50, 110, 0.22, 1.3, 0.15, 0.2), snare(205, 0.2, 0.6, 0.7), rim(), shaker()
    hits = []
    for b in range(1, 25):
        for st in (0, 4, 8, 12):
            drums.add(g.at(b, st), k if st in (0, 8) else k2, 0.86 if st in (0, 8) else 0.66)
            hits.append(g.at(b, st))
        drums.add(g.at(b, 8), sn, 0.52).add(g.at(b, 8), rm, 0.34, 0.15)
        if b % 4 == 0:
            for st, v in ((11, 0.3), (14, 0.42), (15, 0.3)):
                drums.add(g.at(b, st, sw), rm, v, 0.3)
        if b % 8 == 0:
            for j, st in enumerate((10, 11, 12, 13, 14)):
                drums.add(g.at(b, st), tom(170 - j * 17, 0.3), 0.36, -0.4 + j * 0.2)
        for st in range(16):
            drums.add(g.at(b, st, sw), sh, (0.30 if st % 4 == 2 else 0.15) * (0.8 + 0.4 * rng.random()), 0.35)
        for st in (2, 6, 10, 14):
            drums.add(g.at(b, st), hat(0.045), 0.26, -0.25)
        if b % 2 == 0:
            drums.add(g.at(b, 14), hat(open_=True), 0.17, -0.25)
    drums.hall(0.9, 0.5, 0.09)
    for b, c in enumerate(ch, 1):
        r, q = root[c]
        r = m(r)
        third = 3 if q == "m" else 4
        low = -1 if c == "F" else -2
        line = ((0, 3, 0), (3, 2, 0), (6, 2, third), (8, 2, 5 if q == "m" else 7), (10, 3, 7), (14, 2, low)) if b % 4 else ((0, 3, 0), (3, 2, 0), (6, 2, 12), (8, 2, 7), (10, 2, third), (12, 2, 0), (14, 2, low))
        for st, ln, iv in line:
            bass.add(g.at(b, st), dub_bass(r + iv + (12 if r + iv < 28 else 0), ln * g.s * 0.92), 0.88)
        base = r + 24 if r > 33 else r + 36 if r < 31 else r + 24
        notes = [base + iv for iv in TRIAD[q]]
        notes = [x - 12 if x > 66 else x for x in notes]
        for st in (2, 6, 10, 14):
            skank.add(g.at(b, st), organ(notes, 0.15), 0.34, -0.2)
        if b % 2 == 0:
            skank.add(g.at(b, 15, sw), organ(notes, 0.09), 0.2, -0.2)
        for st in range(0, 16, 2):
            skank.add(g.at(b, st + 1, sw), organ([notes[0] - 12, notes[1]], 0.1, tone=(1, 0.2, 0.05, 0)), 0.10, 0.35)
        if b >= 17:
            soft.add(g.at(b, 0), pad([n + 12 for n in notes], 16 * g.s, 1300), 0.34)
    skank.echo(0.75, 1.5, g.beat, 0.42, 0.28, 0.06, 0.42).hall(1.5, 0.4, 0.13)
    A = [(9, 0, 4, "E5"), (9, 4, 2, "D5"), (9, 6, 2, "C5"), (9, 8, 7, "A4"), (10, 4, 2, "A4"), (10, 6, 2, "C5"), (10, 8, 4, "D5"), (10, 12, 4, "C5"), (11, 0, 4, "F5"), (11, 4, 2, "E5"), (11, 6, 2, "D5"), (11, 8, 8, "D5"),
         (12, 0, 2, "C5"), (12, 2, 2, "D5"), (12, 4, 10, "E5"), (13, 0, 4, "A5"), (13, 4, 2, "G5"), (13, 6, 2, "F5"), (13, 8, 8, "C5"), (14, 0, 2, "B4"), (14, 2, 2, "C5"), (14, 4, 4, "D5"), (14, 8, 8, "G5"), (15, 0, 16, "E5"),
         (16, 8, 2, "A4"), (16, 10, 2, "C5"), (16, 12, 2, "E5"), (16, 14, 2, "D5")]
    B = [(17, 0, 6, "C5"), (17, 6, 2, "A4"), (17, 8, 7, "C5"), (18, 0, 6, "D5"), (18, 6, 2, "B4"), (18, 8, 7, "D5"), (19, 0, 4, "E5"), (19, 4, 4, "D5"), (19, 8, 7, "B4"), (20, 0, 2, "C5"), (20, 2, 2, "B4"), (20, 4, 11, "A4"),
         (21, 0, 6, "C5"), (21, 6, 2, "A4"), (21, 8, 7, "F5"), (22, 0, 6, "D5"), (22, 6, 2, "B4"), (22, 8, 7, "G5"), (23, 0, 14, "E5"), (24, 0, 8, "G#4"), (24, 8, 2, "B4"), (24, 10, 2, "D5"), (24, 12, 4, "E5")]
    intro = [(4, 8, 2, "A4"), (4, 10, 2, "C5"), (4, 12, 2, "E5"), (4, 14, 2, "D5"), (8, 8, 2, "G4"), (8, 10, 2, "B4"), (8, 12, 2, "D5"), (8, 14, 2, "E5")]
    play(g, tune, melodica, intro + A + B, 0.30, 0.1)
    tune.each(lambda x: bw(bw(eq(x, 2900, -4, 0.9), 5200), 160, "high")).echo(0.75, 1.5, g.beat, 0.52, 0.24, 0.05, 0.62).hall(2.6, 0.4, 0.42)
    sc = sidechain(g.loop, hits, 0.58, 0.17)
    mix = g.bus().mix(drums, 1.0).mix(bass.duck(sc), 0.78).mix(skank, 0.95).mix(tune, 0.92).mix(soft.duck(sc), 0.8)
    # evening air: a blackbird somewhere over the lake
    air = g.bus()
    for t, f in ((3.1, 2300), (11.7, 2650), (12.0, 3100), (24.4, 2450), (33.9, 2800), (34.2, 2250), (45.0, 2600)):
        n = int(0.22 * SR)
        i = np.arange(n) / SR
        air.add(t, np.sin(2 * np.pi * np.cumsum(f + 420 * np.sin(2 * np.pi * 9 * i + 1)) / SR) * np.exp(-((i - 0.1) / 0.05) ** 2), 0.05, -0.6)
    air.hall(2.6, 0.2, 0.7)
    mix.mix(air)

    boss = g.bus()
    dh = g.bus()
    lo, hi = dhol_low(), dhol_high()
    dhits = []
    for b in range(1, 25):  # chaal: the bhangra shuffle, in triplets
        for sl, w, v in ((0, "b", 1), (2, "h", 0.6), (3, "h", 0.9), (5, "h", 0.6), (6, "h", 0.95), (8, "b", 0.9), (9, "b", 0.75), (9, "h", 0.8), (11, "h", 0.65)):
            t = g.at(b, 0) + sl * g.beat / 3
            dh.add(t, lo if w == "b" else hi, v * (0.80 if w == "b" else 0.60), -0.12 if w == "b" else 0.28)
            if w == "b":
                dhits.append(t)
        if b % 4 == 0:
            for j in range(6):
                dh.add(g.at(b, 12) + j * g.beat / 6, hi, 0.3 + j * 0.06, 0.28)
    dh.hall(0.8, 0.5, 0.14)
    gt = g.bus()
    for b, c in enumerate(ch, 1):
        r = m(root[c][0])
        r = r + 12 if r < 38 else r
        p = [r, r + 7, r + 12]
        for side, sd in ((-0.85, 1), (0.85, 2)):
            if b % 2:
                gt.add(g.at(b, 0), chord_gtr(p, 6 * g.s, sd + b * 5), 0.30, side)
                for st in (6, 8, 10, 11, 12, 14):
                    gt.add(g.at(b, st), chord_gtr(p[:2], 0.13, sd + b * 5 + st, True), 0.27, side)
            else:
                for st in (0, 2, 3, 4, 6, 7):
                    gt.add(g.at(b, st), chord_gtr(p[:2], 0.12, sd + b * 5 + st, True), 0.27, side)
                gt.add(g.at(b, 8), chord_gtr(p, 7.6 * g.s, sd + b * 7), 0.30, side)
    gt.hall(0.7, 0.5, 0.06)
    fx = g.bus()
    for b in (1, 9, 17):
        fx.add(g.at(b, 0), crash(), 0.3, 0.2)
    for b in (8, 16, 24):  # the siren every sound system has
        n = int(12 * g.s * SR)
        i = np.arange(n) / SR
        f = 620 + 260 * np.sign(np.sin(2 * np.pi * i / (g.beat / 2)))
        f = np.convolve(f, np.ones(600) / 600, "same")
        fx.add(g.at(b, 2), ladder(osc("pulse", f, n), 2600, 0.2) * adsr(n, 0.02, 0.5, 0.8, 0.1), 0.10, -0.3)
    fx.echo(0.75, 1.0, g.beat, 0.5, 0.3, 0.05, 0.4)
    boss.mix(dh, 1.15).mix(gt.duck(sidechain(g.loop, dhits, 0.5, 0.15)), 0.52).mix(fx, 0.8)
    return g, mix.master(-17.0, 1.15), boss.master(-18.5, 1.1, -3.0, 2.0)


# ------------------------------------------------------------------ stage 2
def bullring():
    g = Song(124, 24)
    ch = "Em Em C C G G D D Am Am C C Em Em B B Em D C Am Em D C B".split()
    root = {"Em": ("E1", "m"), "C": ("C2", "M"), "G": ("G1", "M"), "D": ("D2", "M"), "Am": ("A1", "m"), "B": ("B1", "M")}
    drums, bass, arp, chords, tune = (g.bus() for _ in range(5))
    k, sn, cp = kick(48, 230, 0.30, 2.1, 0.5, 0.75), snare(186, 0.26, 0.7, 1.0, 9000), clap()
    hits = []
    for b in range(1, 25):
        four = b >= 9
        for st in ((0, 4, 8, 12) if four else (0, 6, 8, 11) if b % 2 else (0, 3, 8, 10)):
            drums.add(g.at(b, st), k, 1.12)
            hits.append(g.at(b, st))
        for st in (4, 12):
            drums.add(g.at(b, st), sn, 0.55).add(g.at(b, st), cp, 0.4)
        if b % 4 == 0:
            for st, v in ((13, 0.25), (14, 0.35), (15, 0.48)):
                drums.add(g.at(b, st), sn, v)
        for st in range(16):
            v = 0.34 if st % 4 == 2 else 0.2 if st % 2 == 0 else 0.13
            drums.add(g.at(b, st), hat(0.035, 1.15), v, 0.22)
        for st in (2, 6, 10, 14) if four else (14,):
            drums.add(g.at(b, st), hat(open_=True), 0.15, 0.22)
        for st in (3, 7, 10, 15):
            drums.add(g.at(b, st), bell(88 + (st * 5 + b) % 7, 0.14, 5.1, 4), 0.05, -0.6)
    drums.hall(1.0, 0.45, 0.1)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        for st, iv in ((0, 0), (2, 0), (3, 12), (4, 0), (6, 0), (7, 12), (8, 0), (10, 0), (11, 12), (12, 0), (14, 7), (15, 12)):
            bass.add(g.at(b, st), pluck_bass(r + iv, g.s * 0.9, 1500 + 500 * (b % 4) + (800 if b > 16 else 0)), 0.62)
        base = r + 36 if r < 34 else r + 24
        tri = TRIAD[q]
        steps = [base + tri[0], base + tri[1], base + tri[2], base + 12, base + 12 + tri[1], base + 12, base + tri[2], base + tri[1]]
        for st in range(16):
            arp.add(g.at(b, st), bell(steps[(st + (b % 2) * 2) % 8] + 12, 0.42, 2.0, 1.5, vel=0.7 + 0.5 * (st % 4 == 0)), 0.21, -0.55 if st % 2 else 0.55)
        chords.add(g.at(b, 0), pad([base + iv for iv in tri] + [base + 12 + tri[1]], 15.5 * g.s, 1500 if b < 9 else 2300), 0.5)
    arp.each(lambda x: bw(eq(eq(x, 3200, -5, 1.1), 5000, -4, 1.0), 7600)).echo(0.75, 0.75, g.beat, 0.4, 0.4, 0.08, 0.34).hall(2.2, 0.3, 0.22)
    chords.hall(2.0, 0.3, 0.2)
    T = [(9, 0, 6, "E5"), (9, 6, 2, "D5"), (9, 8, 8, "C5"), (10, 0, 6, "C5"), (10, 6, 2, "D5"), (10, 8, 8, "E5"), (11, 0, 6, "G5"), (11, 6, 2, "E5"), (11, 8, 8, "D5"), (12, 0, 12, "E5"), (12, 12, 4, "G5"),
         (13, 0, 6, "B5"), (13, 6, 2, "A5"), (13, 8, 8, "G5"), (14, 0, 6, "G5"), (14, 6, 2, "A5"), (14, 8, 8, "B5"), (15, 0, 8, "F#5"), (15, 8, 8, "D#5"), (16, 0, 14, "B4"),
         (17, 0, 3, "E5"), (17, 3, 3, "G5"), (17, 6, 2, "B5"), (17, 8, 8, "A5"), (18, 0, 3, "D5"), (18, 3, 3, "F#5"), (18, 6, 2, "A5"), (18, 8, 8, "G5"), (19, 0, 3, "C5"), (19, 3, 3, "E5"), (19, 6, 2, "G5"), (19, 8, 8, "F#5"),
         (20, 0, 3, "A4"), (20, 3, 3, "C5"), (20, 6, 2, "E5"), (20, 8, 8, "D5"), (21, 0, 3, "E5"), (21, 3, 3, "G5"), (21, 6, 2, "B5"), (21, 8, 8, "D6"), (22, 0, 3, "D5"), (22, 3, 3, "F#5"), (22, 6, 2, "A5"), (22, 8, 8, "B5"),
         (23, 0, 3, "C5"), (23, 3, 3, "E5"), (23, 6, 2, "G5"), (23, 8, 4, "A5"), (23, 12, 4, "G5"), (24, 0, 4, "F#5"), (24, 4, 4, "G5"), (24, 8, 8, "B5")]
    prev = None
    for b, st, ln, n in T:
        tune.add(g.at(b, st), lead(m(n), ln * g.s * 0.94, "saw", 3600, prev), 0.36)
        prev = m(n)
    tune.echo(0.75, 1.0, g.beat, 0.36, 0.4, 0.06, 0.34).hall(1.8, 0.3, 0.2)
    sc = sidechain(g.loop, hits, 0.62, 0.21)
    mix = g.bus().mix(drums, 0.95).mix(bass.duck(sc), 0.8).mix(arp, 0.85).mix(chords.duck(sc), 0.8).mix(tune, 0.85)
    # rain on the paving, far down
    rn = g.bus()
    n = rn.n
    rn.l += bw(noise(n), (1400, 9000), "band") * 0.010
    rn.r += bw(noise(n), (1400, 9000), "band") * 0.010
    a, L = g.loop, g.loop  # make the hiss itself loop
    for ch_ in (rn.l, rn.r):
        f = int(0.5 * SR)
        w = np.linspace(0, 1, f)
        ch_[a + L - f: a + L] = ch_[a + L - f: a + L] * (1 - w) + ch_[a - f: a] * w
    mix.mix(rn)

    boss, gt, st_, fx = g.bus(), g.bus(), g.bus(), g.bus()
    dk = kick(54, 160, 0.13, 2.0, 0.5)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        r = r + 12 if r < 35 else r
        p = [r, r + 7, r + 12]
        for side, sd in ((-0.88, 1), (0.88, 2)):
            gal = (0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15) if b % 4 else (0, 2, 3, 4, 6, 7)
            for s_ in gal:
                gt.add(g.at(b, s_), chord_gtr(p[:2], 0.095, sd + b * 3 + s_, True, 10), 0.28, side)
            if b % 4 == 0:
                gt.add(g.at(b, 8), chord_gtr(p, 7.7 * g.s, sd + b * 9), 0.34, side)
            elif b % 2:
                gt.add(g.at(b, 0), chord_gtr([x + 12 for x in p], 15 * g.s, sd + b * 11, gain=7), 0.13, side * 0.7)
        for s_ in (0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15):
            fx.add(g.at(b, s_), dk, 0.36)
        up = r + 36 if r < 42 else r + 24
        tri = TRIAD[q]
        for s_, iv in ((0, 12), (3, tri[2]), (6, 12), (8, 12 + tri[1]), (11, 12), (14, tri[2])):
            st_.add(g.at(b, s_), stab([up + iv, up + iv - 12]), 0.5, 0.25 if s_ % 2 else -0.25)
    for b in (1, 5, 9, 13, 17, 21):
        fx.add(g.at(b, 0), crash(), 0.26, -0.2)
    st_.hall(1.6, 0.3, 0.25)
    st_.each(lambda x: bw(x, 4200))
    boss.mix(gt.duck(sidechain(g.loop, hits, 0.45, 0.12)), 0.72).mix(st_, 0.44).mix(fx, 1.1)
    return g, mix.master(-17.0, 1.2, -3.0, 2.5), boss.master(-18.5, 1.1, -3.0, 1.0)


# ------------------------------------------------------------------ stage 3
def digbeth():
    g = Song(140, 32)
    ch = (["Fm", "Fm", "Db", "C"] * 2 + ["Fm", "Eb", "Db", "C"] * 2) + (["Fm", "Fm", "Ab", "Eb"] * 2 + ["Db", "Eb", "Fm", "C"] * 2)
    root = {"Fm": ("F1", "m"), "Db": ("Db2", "M"), "C": ("C2", "M"), "Eb": ("Eb2", "M"), "Ab": ("Ab1", "M")}
    drums, bass, strings, tune, mist = (g.bus() for _ in range(5))
    k, k4, sn, cp = kick(46, 230, 0.34, 2.1, 0.45, 0.5), kick(47, 190, 0.26, 2.2, 0.45, 0.55), snare(172, 0.3, 0.8, 1.0, 8000), clap()
    hits = []
    for b in range(1, 33):
        tech = b >= 17
        if not tech:
            for st in (0, 6, 11) if b % 2 else (0, 3, 10, 14):
                drums.add(g.at(b, st), k, 0.95)
                hits.append(g.at(b, st))
            drums.add(g.at(b, 8), sn, 0.7).add(g.at(b, 8), cp, 0.5)
            if b % 4 == 0:
                drums.add(g.at(b, 13), sn, 0.3).add(g.at(b, 15), sn, 0.4)
        else:
            for st in (0, 4, 8, 12):
                drums.add(g.at(b, st), k4, 0.95)
                hits.append(g.at(b, st))
            for st in (4, 12):
                drums.add(g.at(b, st), cp, 0.55).add(g.at(b, st), sn, 0.3)
            for st in (2, 6, 10, 14):
                drums.add(g.at(b, st), bw(hat(open_=True, tone=0.92), 9000, "high"), 0.15, 0.2)
        for st in range(0, 16, 1 if tech else 2):
            drums.add(g.at(b, st), hat(0.028, 1.35), 0.16 if st % 4 == 2 else 0.09, -0.2)
        if b % 4 == 2:
            for j in range(6):
                drums.add(g.at(b, 12) + j * g.beat / 6, hat(0.025, 1.3), 0.12 + j * 0.03, -0.2)
        for st in (3, 7, 14) if b % 2 else (2, 5, 13):  # the cold little click of a certain sort of East End record, borrowed for Floodgate Street
            drums.add(g.at(b, st), rim(), 0.2, 0.5)
    rumble = g.bus()
    for t in hits:
        rumble.add(t, k4, 0.4)
    rumble.hall(1.3, 0.75, 1.0, low=30).each(lambda x: drive(bw(x, 120), 2.2))
    drums.hall(0.9, 0.5, 0.1)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        r = r - 12 if r > 34 else r
        if b < 17:
            pat = ((0, 3, 0), (6, 2, 0), (8, 2, 12), (11, 2, 0), (14, 2, 3 if q == "m" else 4)) if b % 2 else ((0, 2, 0), (3, 2, 0), (6, 2, 7), (10, 3, 12), (13, 3, 0))
            for st, ln, iv in pat:
                n = int((ln * g.s * 0.92 + 0.03) * SR)
                i = np.arange(n) / SR
                f = hz(r + iv) * (1 + 0.9 * np.exp(-i * 70))
                x = osc("pulse", f, n, 0, 0.5) * 0.7 + np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5
                y = np.tanh(ladder(x, 420 + 1300 * np.exp(-i * 12), 0.5, 1.8) * 1.6)
                y = y + bw(np.tanh(y * 4), (200, 1600), "band") * 0.3
                bass.add(g.at(b, st), y * adsr(n, 0.003, 0.3, 0.8, 0.03), 0.5)
        else:
            for st in (2, 3, 6, 7, 10, 11, 14, 15):
                n = int(g.s * 0.95 * SR)
                i = np.arange(n) / SR
                x = osc("saw", hz(r + 12), n) + osc("saw", hz(r + 12) * 1.012, n, 0.5) + osc("saw", hz(r + 12) * 0.989, n, 0.2)
                sweep = 380 + 900 * (0.5 - 0.5 * np.cos(2 * np.pi * (b - 17) / 8)) + 700 * np.exp(-i * 20)
                bass.add(g.at(b, st), np.tanh(ladder(x * 0.42, sweep, 0.62, 1.5) * 1.7 + np.sin(2 * np.pi * hz(r) * i) * 0.3) * adsr(n, 0.002, 0.2, 0.7, 0.02), 0.5)
        up = r + 36
        tri = TRIAD[q]
        if b >= 5:
            for st, iv in ((0, 12), (3, 12), (6, 12 + tri[1]), (10, tri[2]), (12, 12)) if b % 2 else ((0, 12), (3, tri[2]), (6, 12), (8, tri[1]), (11, tri[2]), (14, 12)):
                strings.add(g.at(b, st), stab([up + iv, up + iv - 12, up + tri[2] - 12]), 0.42, -0.3 if st % 4 else 0.3)
        if b % 2:
            mist.add(g.at(b, 0), pad([up - 12, up - 12 + tri[2], up + tri[1]], 31 * g.s, 700, 0.009, 0.9, 0.9), 0.42)
    strings.hall(1.4, 0.35, 0.22)
    mist.hall(3.0, 0.3, 0.4)
    A = [(0, 0, 3, "F4"), (0, 3, 3, "Ab4"), (0, 6, 2, "C5"), (0, 8, 7, "Bb4"), (1, 0, 3, "Ab4"), (1, 3, 3, "G4"), (1, 6, 2, "F4"), (1, 8, 7, "C4"), (2, 0, 3, "F4"), (2, 3, 3, "Ab4"), (2, 6, 2, "C5"), (2, 8, 7, "Db5"), (3, 0, 4, "C5"), (3, 4, 4, "Bb4"), (3, 8, 8, "G4")]
    D = [(0, 0, 3, "F5"), (0, 3, 3, "Ab5"), (0, 6, 2, "C6"), (0, 8, 7, "Bb5"), (1, 0, 3, "Bb5"), (1, 3, 3, "G5"), (1, 6, 2, "Eb5"), (1, 8, 7, "G5"), (2, 0, 6, "Ab5"), (2, 6, 2, "G5"), (2, 8, 7, "F5"), (3, 0, 4, "E5"), (3, 4, 4, "G5"), (3, 8, 8, "C5")]
    for start, part, up, vol, kind in ((9, A, 12, 0.24, "pulse"), (13, A, 12, 0.24, "pulse"), (25, D, 0, 0.27, "pulse"), (29, D, 0, 0.27, "pulse")):
        prev = None
        for b, st, ln, n in part:
            tune.add(g.at(start + b, st), lead(m(n) + up, ln * g.s * 0.9, kind, 3000, prev, 0.006, 0.003), vol)
            prev = m(n) + up
    tune.echo(0.75, 0.5, g.beat, 0.38, 0.42, 0.06, 0.34).hall(1.8, 0.3, 0.18)
    sc = sidechain(g.loop, hits, 0.55, 0.17)
    mix = g.bus().mix(drums, 1.0).mix(bass.duck(sc), 0.86).mix(rumble.duck(sc), 0.12).mix(strings, 0.75).mix(tune, 0.9).mix(mist.duck(sc), 0.75)

    boss, gt, br, fx = g.bus(), g.bus(), g.bus(), g.bus()
    bk, bs = kick(60, 140, 0.2, 1.8, 0.5), snare(225, 0.18, 0.7, 1.1, 9000)
    for b, c in enumerate(ch, 1):
        r = m(root[c][0])
        r = r - 12 if r > 34 else r
        p = [r + 12, r + 19, r + 24]
        for side, sd in ((-0.88, 1), (0.88, 2)):
            for st in ((0, 3, 6, 8, 11, 14) if b % 2 else (0, 1, 3, 6, 7)):
                gt.add(g.at(b, st), chord_gtr([r + 12, r + 19] if st else p, 0.14 if st else 0.2, sd + b * 3 + st, st != 0, 12, 4600), 0.31, side)
            if b % 2 == 0:
                gt.add(g.at(b, 10), chord_gtr(p, 5.6 * g.s, sd + b * 13, gain=10), 0.32, side)
        for st in (0, 2, 10, 11):
            br.add(g.at(b, st), bk, 0.6)
        for st, v in ((4, 0.75), (7, 0.24), (9, 0.24), (12, 0.75), (15, 0.3)):
            br.add(g.at(b, st), bs, v * 0.7)
        for st in range(0, 16, 2):
            br.add(g.at(b, st), hat(0.05, 0.9), 0.3, 0.1)
    br.each(lambda x: np.tanh(x * 1.5) * 0.8).hall(0.6, 0.5, 0.1)
    for b in (1, 9, 17, 25):
        fx.add(g.at(b, 0), crash(), 0.3, 0.2)
    for b in (4, 20):  # a siren somewhere past the viaduct, twice and gone
        n = int(14 * g.s * SR)
        i = np.arange(n) / SR
        f = hz(m("C5")) + (hz(m("F5")) - hz(m("C5"))) * (0.5 - 0.5 * np.cos(2 * np.pi * i / (n / SR)))
        fx.add(g.at(b, 1), ladder(osc("saw", f, n) + osc("saw", f * 1.006, n, 0.5), 2200, 0.35) * adsr(n, 0.35, 0.5, 0.8, 0.5), 0.032, 0.45)
    fx.hall(2.4, 0.3, 0.4)
    cuts = [g.at(b, st) for b in range(1, 33) for st in (0, 2, 4, 10, 11, 12)]
    boss.mix(gt.duck(sidechain(g.loop, cuts, 0.62, 0.11)), 0.55).mix(br, 1.12).mix(fx)
    return g, mix.master(-17.0, 1.15, -4.0, 3.0), boss.master(-18.5, 1.1, -3.0, -1.0)


# ------------------------------------------------------------------ voices for the second half of the night
def pick(note, secs, loss=0.9972, damp=0.35, at=0.17, seed=1):
    """A clean plucked string."""
    k = m(note) if isinstance(note, str) else note
    x = pluck(hz(k), secs, loss, damp, seed=int(k * 17 + seed * 101) % 9973 + 1, pick=at)
    return x / (np.abs(x).max() + 1e-9) * adsr(len(x), 0.001, 0.8, 0.9, 0.06)


def twin(note, secs, **kw):
    """The same string twice, a hair apart, one in each ear."""
    k = m(note) if isinstance(note, str) else note
    a, b = pick(k - 0.05, secs, seed=1, **kw), pick(k + 0.05, secs, seed=2, **kw)
    return a + b * 0.25, b + a * 0.25


def tumbi(note, secs=0.3):
    """One short, bright string over a small gourd. It carries across a wedding hall, so it will carry across this."""
    k = m(note) if isinstance(note, str) else note
    x = pluck(hz(k), secs, 0.989, 0.10, seed=int(k * 29) % 9973 + 1, pick=0.05)
    x = x / (np.abs(x).max() + 1e-9)
    x = eq(eq(bw(x, 280, "high"), 2300, 7, 1.0), 980, 4, 1.4)
    return np.tanh(x * 1.9) * adsr(len(x), 0.001, 0.2, 0.6, 0.05) * 0.7


def flute(note, secs, glide=None):
    """Bamboo: nearly a sine, with the breath let in and every note arriving from the one before."""
    n = int((secs + 0.10) * SR)
    i = np.arange(n) / SR
    k = m(note) if isinstance(note, str) else note
    g = k if glide is None else glide
    f = hz(k + (g - k) * np.exp(-i * 22)) * (1 + 0.007 * np.sin(2 * np.pi * 5.1 * i) * np.clip((i - 0.2) / 0.3, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.28 * np.sin(2 * ph + 0.4) + 0.12 * np.sin(3 * ph)
    air = bw(noise(n), (hz(k) * 1.5, min(15000, hz(k) * 5)), "band") * (0.15 + 0.16 * np.exp(-i * 18))
    return (x * 0.55 + air) * adsr(n, 0.07, 0.5, 0.85, 0.09)


def church(note, secs=6.5):
    """A tower bell, three streets away. No casting is perfectly round, so every partial is really two, and they beat."""
    n = int(secs * SR)
    i = np.arange(n) / SR
    f = hz(m(note) if isinstance(note, str) else note)
    x = np.zeros(n)
    for j, (r, g, d, w) in enumerate(((0.5, 0.75, 3.4, 0.35), (1, 1.0, 2.6, 0.5), (1.189, 0.8, 2.0, 0.8), (1.506, 0.35, 1.4, 1.1), (2.0, 0.8, 1.5, 0.9), (2.51, 0.3, 0.8, 1.4), (2.66, 0.24, 0.7, 1.7), (3.01, 0.3, 0.6, 1.9), (4.1, 0.16, 0.35, 2.3))):
        x += g * (np.sin(2 * np.pi * f * r * i + j) + 0.7 * np.sin(2 * np.pi * (f * r + w) * i + j * 2)) * np.exp(-i / d) * (1 - np.exp(-i * 260 / (1 + j * 0.2)))
    clapper = bw(noise(n), (300, 1500), "band") * np.exp(-i * 70) * 0.5
    return bw(x * 0.2 + clapper, 2300) * np.clip((secs - i) / 0.8, 0, 1)


def choir(notes, secs, a=0.25, r=0.5, low=1.0):
    """Men and women holding one vowel."""
    n = int((secs + r) * SR)
    i = np.arange(n) / SR
    out = []
    for side in (0, 1):
        src = np.zeros(n)
        for k in notes:
            for _ in range(3):
                v = 1 + 0.0055 * np.sin(2 * np.pi * rng.uniform(4.6, 5.9) * i + rng.uniform(0, 6)) * np.clip(i / 0.5, 0, 1) + rng.uniform(-0.004, 0.004)
                src += osc("saw", hz(k) * v, n, rng.random())
        y = bw(src, (600, 860), "band") * 1.5 + bw(src, (1020, 1320), "band") * 1.0 + bw(src, (2450, 3100), "band") * 0.7 + bw(src, 420) * 0.35 * low + bw(noise(n), (2200, 7000), "band") * 0.05
        out.append(y / (len(notes) ** 0.5) * adsr(n, a, 0.6, 0.9, r) * 0.5)
    return tuple(out)


def tabla_low(vel=1.0):
    """The left hand: struck, then the heel of the palm pushes the note up."""
    t = t_(0.42)
    f = 74 + 44 * (1 - np.exp(-t * 11))
    return np.tanh((np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7) + 0.3 * np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * np.exp(-t * 14) + bw(noise(len(t)), 900) * np.exp(-t * 120) * 0.8) * 1.5 * vel) * np.clip((0.42 - t) / 0.05, 0, 1)


def tabla_high(f=392, vel=1.0):
    t = t_(0.24)
    x = sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d) for k, g, d in ((1, 0.7, 20), (2, 0.9, 26), (3, 0.5, 34), (4.03, 0.25, 50)))
    return np.tanh((x + bw(noise(len(t)), 2200, "high") * np.exp(-t * 260) * 0.9) * 1.2 * vel) * np.clip((0.24 - t) / 0.03, 0, 1)


def swell(secs, lo, hi, q=1.3, peak=0.6):
    """Air that arrives and leaves."""
    n = int(secs * SR)
    i = np.arange(n) / n
    e = np.where(i < peak, i / peak, (1 - i) / (1 - peak)) ** 1.6
    return svf(noise(n), lo + (hi - lo) * e, q, "band") * e


def amp(midis, secs, seed, mute=False):
    """A valve amp worked hard. The strings are squeezed before they clip, so a held chord stays up like a real one, and
    what comes out of the cabinet has a chest, a hole in the middle, a bite, and nothing above it."""
    n = int(secs * SR)
    i = np.arange(n) / SR
    x = np.zeros(n)
    for j, k in enumerate(midis):
        for d in (-0.035, 0.03):
            f = hz(k + d + 0.02 * (((seed * 5 + j * 3) % 5) - 2))
            s = pluck(f, secs, loss=0.968 if mute else 0.9982, damp=0.58 if mute else 0.40, seed=seed * 37 + j * 11 + (1 if d > 0 else 2), pick=0.09)
            x += s / (np.abs(s).max() + 1e-9)
    x = eq(bw(x, 105, "high"), 820, 7, 0.7)
    level = bw(np.abs(x), 18) + 0.02
    if not mute:
        x = x / level ** 0.75 * 0.35
    y = np.tanh(signal.resample_poly(x, 4, 1) * 9.0 + 0.28) - np.tanh(0.28)
    y = signal.resample_poly(np.tanh((y - np.mean(y)) * 2.6), 1, 4)[:n]
    y = bw(bw(y, 78, "high"), 3900, "low", 4)
    y = eq(eq(eq(eq(y, 135, 8, 0.9), 520, -4, 0.8), 1500, -1, 1.0), 2500, 1.5, 1.2)
    y = bw(y, 4800, "low", 2)
    if mute:  # the heel of the hand on the bridge
        y = y * np.exp(-i / 0.055) + np.sin(2 * np.pi * np.cumsum(hz(midis[0]) * (1 + 0.5 * np.exp(-i * 60))) / SR) * np.exp(-i / 0.045) * 0.55
    return y * np.clip(i / 0.002, 0, 1) * np.clip((secs - i) / 0.02, 0, 1) * 0.5


def hands(bus, t, x, vol, pan, loose=0.006):
    bus.add(max(0.0, t + rng.normal(0, loose)), x, vol * rng.uniform(0.88, 1.08), pan)


def reese(note, secs, cut, drv=1.7):
    n = int((secs + 0.02) * SR)
    i = np.arange(n) / SR
    k = m(note) if isinstance(note, str) else note
    x = osc("saw", hz(k + 12), n) + osc("saw", hz(k + 12) * 1.012, n, 0.5) + osc("saw", hz(k + 12) * 0.989, n, 0.2)
    return np.tanh(ladder(x * 0.42, cut, 0.55, 1.5) * drv + np.sin(2 * np.pi * hz(k) * i) * 0.4) * adsr(n, 0.002, 0.2, 0.75, 0.02)


def hiss(song, lo, hi, vol):
    """Rain or traffic under the whole loop, joined to itself."""
    b = song.bus()
    L, f = song.loop, int(0.6 * SR)
    w = np.linspace(0, 1, f)
    for side in ("l", "r"):
        x = bw(noise(b.n), (lo, hi), "band") * vol
        x[2 * L - f: 2 * L] = x[2 * L - f: 2 * L] * (1 - w) + x[L - f: L] * w
        setattr(b, side, x)
    return b


# ------------------------------------------------------------------ stage 4
def erdington():
    g = Song(84, 16)
    ch = "C#m C#m A B C#m C#m F#m G#7 C#m E B F#m C#m A F#m G#7".split()
    root = {"C#m": ("C#2", "m"), "A": ("A1", "M"), "B": ("B1", "M"), "F#m": ("F#1", "m"), "G#7": ("G#1", "7"), "E": ("E2", "M")}
    drums, bass, clean, tune, mist, toll = (g.bus() for _ in range(6))
    k, k2, sn, rm = kick(47, 230, 0.36, 2.6, 0.7, 0.9), kick(47, 130, 0.28, 1.7, 0.3, 0.3), snare(168, 0.36, 0.9, 1.0, 7200), rim()
    hits = []
    for b in range(1, 17):
        for st, v in ((0, 1.0), (6, 0.62), (10, 0.9)) if b % 2 else ((0, 1.0), (3, 0.5), (10, 0.9), (11, 0.6)):
            drums.add(g.at(b, st), k if v > 0.8 else k2, v)
            hits.append(g.at(b, st))
        drums.add(g.at(b, 8), sn, 0.92)
        for st in range(0, 16, 2):
            drums.add(g.at(b, st), hat(0.06, 0.86), 0.34 if st % 4 == 0 else 0.20, -0.3)
        for st in (3, 7, 13):
            drums.add(g.at(b, st), rm, 0.10, 0.45)
        if b % 4 == 0:
            for j, st in enumerate((10, 11, 12, 13, 14, 15)):
                drums.add(g.at(b, st), tom(150 - j * 15, 0.42), 0.62, -0.5 + j * 0.2)
        elif b % 2 == 0:
            drums.add(g.at(b, 14), hat(open_=True, tone=0.86), 0.2, -0.3)
    drums.hall(1.7, 0.4, 0.17)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        third = 3 if q == "m" else 4
        for st, ln, iv in ((0, 3, 0), (3, 1, 0), (4, 2, third), (6, 2, 0), (8, 3, 7), (11, 1, 5), (12, 2, 5), (14, 2, third)) if b % 4 else ((0, 6, 0), (6, 2, 0), (8, 2, 7), (10, 2, 5), (12, 4, third)):
            bass.add(g.at(b, st), pluck_bass(r + iv + (12 if r + iv < 29 else 0), ln * g.s * 0.96, 1250, 0.35, 0.2), 0.66)
        up = r + 24 if r > 31 else r + 36
        tri = TRIAD[q]
        for st, iv in enumerate((0, tri[1], tri[2], 14, 12 + tri[1], 12, tri[2], tri[1])):
            clean.add(g.at(b, st * 2), twin(up + iv, 1.5), 0.30 + (0.07 if st % 4 == 0 else 0), -0.3 if st % 2 else 0.3)
        if b % 2:
            mist.add(g.at(b, 0), pad([up, up + tri[2], up + 12 + tri[1]], 31 * g.s, 760, 0.008, 1.4, 1.2), 0.46)
        if b % 4 == 1:
            toll.add(g.at(b, 0), church("C#4" if b % 8 == 1 else "G#3"), 0.60, 0.35)
    clean.echo(0.75, 1.0, g.beat, 0.34, 0.3, 0.05, 0.3).hall(2.8, 0.3, 0.34)
    mist.hall(3.2, 0.3, 0.4)
    toll.hall(5.0, 0.3, 1.1, 1.0, 0.05)
    T = [(1, 8, 3, "C#5"), (1, 11, 2, "E5"), (1, 13, 3, "G#5"), (2, 0, 13, "F#5"), (3, 8, 3, "C#5"), (3, 11, 2, "E5"), (3, 13, 3, "G#5"), (4, 0, 8, "F#5"),
         (5, 0, 6, "C#5"), (5, 6, 2, "E5"), (5, 8, 8, "G#5"), (6, 0, 10, "F#5"), (6, 10, 3, "E5"), (6, 13, 3, "D#5"), (7, 0, 8, "C#5"), (7, 8, 8, "A4"), (8, 0, 14, "B#4"),
         (9, 0, 4, "G#4"), (9, 4, 4, "C#5"), (9, 8, 8, "E5"), (10, 0, 8, "G#5"), (10, 8, 4, "F#5"), (10, 12, 4, "E5"), (11, 0, 8, "D#5"), (11, 8, 8, "F#5"), (12, 0, 6, "E5"), (12, 6, 2, "D#5"), (12, 8, 8, "C#5"),
         (13, 0, 6, "C#5"), (13, 6, 2, "E5"), (13, 8, 8, "G#5"), (14, 0, 8, "A5"), (14, 8, 4, "G#5"), (14, 12, 4, "F#5"), (15, 0, 8, "C#5"), (15, 8, 8, "F#5"), (16, 0, 8, "D#5"), (16, 8, 8, "B#4")]
    prev = None
    for b, st, ln, n in T:  # one guitar on its own, held until it nearly feeds back
        l, r = lead(m(n), ln * g.s * 0.97, "saw", 1500, prev, 0.008, 0.002)
        tune.add(g.at(b, st), (drive(l, 2.0), drive(r, 2.0)), 0.21, -0.1)
        prev = m(n)
    tune.each(lambda x: bw(eq(x, 2600, -5, 0.9), 3600)).echo(1.0, 1.5, g.beat, 0.42, 0.26, 0.05, 0.42).hall(3.0, 0.3, 0.42)
    road = hiss(g, 160, 1100, 0.016)
    for t, pn in ((2.2, -0.7), (7.4, 0.6), (13.1, -0.5), (19.0, 0.7), (26.5, -0.6), (31.8, 0.5), (39.7, -0.7)):
        road.add(t, swell(3.4, 260, 900, 0.9, 0.5), 0.10, pn)  # a lorry on the flyover
    sc = sidechain(g.loop, hits, 0.5, 0.2)
    mix = g.bus().mix(drums, 1.0).mix(bass.duck(sc), 0.92).mix(clean, 0.62).mix(tune, 0.95).mix(mist.duck(sc), 0.7).mix(toll, 0.62).mix(road)

    boss, gt, dk, vox, fx = (g.bus() for _ in range(5))
    bk = kick(52, 170, 0.16, 2.1, 0.6)
    gavel = drive(sum(np.sin(2 * np.pi * f * t_(0.24)) * np.exp(-t_(0.24) * d) * v for f, d, v in ((236, 30, 1.0), (512, 44, 0.7), (1180, 80, 0.45))) + bw(noise(int(0.24 * SR)), (700, 6000), "band") * np.exp(-t_(0.24) * 150), 2.2)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        r = r + 12 if r < 33 else r
        p = [r, r + 7, r + 12]
        for side, sd in ((-0.88, 1), (0.88, 2)):
            if b % 2:  # the riff: home, held; then down to it again from the one note nobody was supposed to play
                hands(gt, g.at(b, 0), amp(p, 5.7 * g.s, sd + b * 5), 0.46, side)
                for st in (6, 7):
                    hands(gt, g.at(b, st), amp(p[:2], 0.17, sd + b * 5 + st, True), 0.50, side)
                for st, ln, iv in ((8, 2.8, 3 if q == "m" else 4), (11, 1.9, 6), (13, 2.9, 5)):
                    hands(gt, g.at(b, st), amp([r + iv, r + iv + 7], ln * g.s, sd + b * 7 + st), 0.44, side)
            else:
                for st in (0, 2, 3, 4, 6, 7):
                    hands(gt, g.at(b, st), amp(p[:2], 0.16, sd + b * 3 + st, True), 0.50, side)
                hands(gt, g.at(b, 8), amp([r + 1, r + 8], 3.8 * g.s, sd + b * 9), 0.44, side)
                hands(gt, g.at(b, 12), amp(p, 3.8 * g.s, sd + b * 11), 0.44, side)
        for st in (0, 2, 4, 6, 8, 9, 10, 11, 12, 13, 14, 15) if b % 2 == 0 else (0, 3, 6, 7, 8, 11, 14):
            dk.add(g.at(b, st), bk, 0.55)
        up = r + 12 if r > 35 else r + 24
        vox.add(g.at(b, 0), choir([up, up + 7, up + 12] + ([up + 15] if q == "m" else [up + 16]), 15.5 * g.s), 0.62)
        if b % 4 == 0:
            for st in (8, 12):
                fx.add(g.at(b, st), gavel, 0.85, 0.1)
        if b % 4 == 1:
            fx.add(g.at(b, 0), crash(2.4), 0.34, 0.2)
    gt.hall(1.1, 0.45, 0.09)
    vox.hall(3.0, 0.3, 0.5)
    fx.hall(2.6, 0.35, 0.35)
    boss.mix(gt.duck(sidechain(g.loop, hits, 0.4, 0.14)), 0.80).mix(dk, 0.9).mix(vox, 0.27).mix(fx, 0.9)
    return g, mix.master(-17.0, 1.2, -4.0, 2.5), boss.master(-18.0, 1.1, -3.0, 1.0)


# ------------------------------------------------------------------ stage 5
def ladypool():
    g = Song(132, 24)
    ch = "Gm Gm Cm D Gm Gm Eb D Gm F Eb D Gm F Cm D Cm Gm D Gm Cm Eb D D".split()
    root = {"Gm": ("G1", "m"), "Cm": ("C2", "m"), "D": ("D2", "M"), "Eb": ("Eb2", "M"), "F": ("F1", "M")}
    sw = 0.38
    drums, hand, bass, tum, tune, film, warm = (g.bus() for _ in range(7))
    k, sn, cp, rm = kick(50, 200, 0.26, 2.0, 0.45, 0.5), snare(210, 0.18, 0.6, 0.9, 8600), clap(), rim()
    hits = []
    for b in range(1, 25):
        for st, v in ((0, 1.0), (7, 0.4), (10, 0.85)) if b % 2 else ((0, 1.0), (3, 0.45), (7, 0.55), (10, 0.85), (15, 0.35)):
            drums.add(g.at(b, st, sw), k, v)
            hits.append(g.at(b, st, sw))
        for st in (4, 12):
            drums.add(g.at(b, st), sn, 0.50).add(g.at(b, st), cp, 0.42)
        # the skip is in what is left out, and in how late the in-between ones are
        for st, v in ((2, 0.26), (3, 0.17), (5, 0.10), (6, 0.24), (7, 0.18), (10, 0.25), (11, 0.19), (13, 0.10), (14, 0.26), (15, 0.16)):
            drums.add(g.at(b, st, sw) + rng.normal(0, 0.002), hat(0.03, 1.2), v * (0.85 + 0.3 * rng.random()), 0.25)
        for st in (2, 6, 10, 14):
            drums.add(g.at(b, st), hat(open_=True, tone=1.05), 0.13, 0.25)
        for st, v in ((3, 0.12), (7, 0.18), (9, 0.24), (15, 0.24)):
            drums.add(g.at(b, st, sw), rm, v, -0.45)
        for st, v in ((7, 0.13), (11, 0.10), (15, 0.16)):
            drums.add(g.at(b, st, sw), sn, v, 0.1)
        # the hands: a wedding played very quietly next door, until it is not
        for st, w, f, v in ((0, "l", 0, 0.8), (2, "h", 392, 0.5), (3, "h", 440, 0.35), (5, "h", 392, 0.55), (6, "l", 0, 0.5), (8, "h", 392, 0.6), (9, "h", 440, 0.35), (10, "l", 0, 0.75), (12, "h", 392, 0.6), (13, "h", 523, 0.3), (14, "h", 392, 0.5), (15, "h", 440, 0.4)):
            hand.add(g.at(b, st, sw), tabla_low(v) if w == "l" else tabla_high(f, v), 0.50 if w == "l" else 0.36, -0.15 if w == "l" else 0.4)
        if b % 4 == 0:
            for j in range(6):
                hand.add(g.at(b, 12) + j * g.beat / 6, tabla_high(392 + 44 * (j % 3), 0.7), 0.26 + j * 0.03, 0.4)
        if b % 8 == 0:
            for st in (8, 10, 11, 12, 14):
                drums.add(g.at(b, st), dhol_low(), 0.42, -0.1)
    drums.hall(0.8, 0.5, 0.09)
    hand.hall(1.0, 0.45, 0.14)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        tri = TRIAD[q]
        for st, ln, iv in ((0, 2, 0), (3, 1, 12), (5, 1, 0), (6, 2, tri[1]), (9, 1, 12), (10, 3, 7), (13, 1, 5), (14, 2, tri[1])) if b % 2 else ((0, 3, 0), (3, 1, 0), (6, 1, 12), (7, 2, 0), (10, 2, 7), (12, 2, 5), (14, 2, tri[1])):
            bass.add(g.at(b, st, sw), dub_bass(r + iv + (12 if r + iv < 29 else 0), ln * g.s * 0.9), 0.80)
        # tumbi: the same few notes round and round, bending to whatever chord is under them
        fig = ((0, "G5"), (2, "G5"), (3, "D5"), (5, "G5"), (6, "Bb5"), (8, "A5"), (10, "G5"), (11, "F5"), (13, "G5"), (14, "D5")) if q == "m" or c == "Eb" else ((0, "F#5"), (2, "F#5"), (3, "D5"), (5, "F#5"), (6, "A5"), (8, "G5"), (10, "F#5"), (11, "Eb5"), (13, "F#5"), (14, "D5"))
        if c == "F":
            fig = ((0, "F5"), (2, "F5"), (3, "C5"), (5, "F5"), (6, "A5"), (8, "G5"), (10, "F5"), (11, "Eb5"), (13, "F5"), (14, "C5"))
        if not 9 <= b <= 12:
            for st, n in fig:
                tum.add(g.at(b, st, sw), tumbi(n), 0.34 if st in (0, 6, 8) else 0.25, 0.2)
        up = r + 36 if r < 34 else r + 24
        warm.add(g.at(b, 0), pad([up, up + tri[1], up + tri[2]], 15.5 * g.s, 1250, 0.006, 0.12, 0.3), 0.44)
        if b >= 17:  # a film orchestra, four desks of it, answering
            line = ("G5", "Bb5", "D6", "C6", "Bb5", "A5", "G5", "F5") if q == "m" else ("F#5", "A5", "D6", "C6", "A5", "G5", "F#5", "Eb5") if c == "D" else ("G5", "Bb5", "Eb6", "D6", "Bb5", "G5", "F5", "Eb5")
            for j, n in enumerate(line):
                if b % 2 == 0 or j < 4:
                    film.add(g.at(b, 8 + j) if b % 2 == 0 else g.at(b, 8 + j * 2), stab([m(n), m(n) - 12], 0.11 if b % 2 == 0 else 0.2), 0.46, -0.35 + 0.1 * j)
            film.add(g.at(b, 0), stab([up, up + tri[1], up + tri[2], up + 12], 0.34, 3600), 0.5, -0.2)
    tum.echo(0.75, 0.5, g.beat, 0.3, 0.42, 0.08, 0.24).hall(1.2, 0.35, 0.16)
    film.hall(1.8, 0.3, 0.28)
    warm.hall(1.8, 0.3, 0.2)
    T = [(1, 8, 3, "G5"), (1, 11, 2, "Bb5"), (1, 13, 3, "D6"), (2, 0, 12, "C6"), (5, 8, 3, "G5"), (5, 11, 2, "Bb5"), (5, 13, 3, "D6"), (6, 0, 12, "C6"),
         (9, 0, 6, "G5"), (9, 6, 2, "Bb5"), (9, 8, 8, "D6"), (10, 0, 6, "C6"), (10, 6, 2, "Bb5"), (10, 8, 7, "A5"), (11, 0, 4, "Bb5"), (11, 4, 4, "G5"), (11, 8, 7, "Eb5"), (12, 0, 5, "F#5"), (12, 6, 2, "G5"), (12, 8, 8, "A5"),
         (13, 0, 6, "G5"), (13, 6, 2, "Bb5"), (13, 8, 8, "D6"), (14, 0, 6, "F6"), (14, 6, 2, "Eb6"), (14, 8, 7, "D6"), (15, 0, 8, "Eb6"), (15, 8, 4, "D6"), (15, 12, 4, "C6"), (16, 0, 4, "D6"), (16, 4, 2, "C6"), (16, 6, 2, "Bb5"), (16, 8, 8, "A5"),
         (23, 0, 8, "D6"), (23, 8, 4, "Eb6"), (23, 12, 4, "D6"), (24, 0, 4, "C6"), (24, 4, 4, "A5"), (24, 8, 8, "F#5")]
    prev = None
    for b, st, ln, n in T:
        tune.add(g.at(b, st), flute(m(n), ln * g.s * 0.95, prev), 0.25, -0.12)
        prev = m(n)
    tune.each(lambda x: bw(x, 7000)).echo(0.75, 1.0, g.beat, 0.4, 0.3, 0.06, 0.4).hall(2.6, 0.3, 0.4)
    sc = sidechain(g.loop, hits, 0.58, 0.18)
    mix = g.bus().mix(drums, 1.0).mix(hand, 0.78).mix(bass.duck(sc), 0.84).mix(tum, 0.78).mix(tune, 1.05).mix(film, 0.72).mix(warm.duck(sc), 0.7).mix(hiss(g, 1500, 8000, 0.006))

    boss, dh, low, gt, fx = (g.bus() for _ in range(5))
    lo, hi = dhol_low(), dhol_high()
    dhits = []
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        for sl, w, v in ((0, "b", 1), (2, "h", 0.6), (3, "h", 0.9), (5, "h", 0.6), (6, "h", 0.95), (8, "b", 0.9), (9, "b", 0.75), (9, "h", 0.8), (11, "h", 0.65)):
            t = g.at(b, 0) + sl * g.beat / 3
            dh.add(t, lo if w == "b" else hi, v * (0.86 if w == "b" else 0.58), -0.12 if w == "b" else 0.3)
            if w == "b":
                dhits.append(t)
        if b % 4 == 0:
            for j in range(12):
                dh.add(g.at(b, 8) + j * g.beat / 6, hi, 0.26 + j * 0.035, 0.3)
        for st in (0, 2, 3, 6, 8, 10, 11, 14):
            cut = 420 + 1100 * (0.5 - 0.5 * np.cos(2 * np.pi * ((b - 1) * 16 + st) / 32))
            low.add(g.at(b, st, sw), reese(r, g.s * 0.95, cut, 1.9), 0.44)
        gr = r + 12 if r < 35 else r
        for side, sd in ((-0.86, 1), (0.86, 2)):
            for st, mu in ((0, False), (3, True), (5, True), (6, False), (9, True), (10, False), (13, True), (14, True)) if b % 2 else ((0, True), (2, True), (3, True), (5, True), (6, True), (8, False)):
                hands(gt, g.at(b, st, sw), amp([gr, gr + 7, gr + 12] if not mu else [gr, gr + 7], (1.9 if b % 2 else 7.2) * g.s if not mu else 0.14, sd + b * 3 + st, mu), 0.34, side)
        if b % 2:
            fx.add(g.at(b, 0), swell(32 * g.s, 320, 1500, 2.4, 0.7), 0.30, -0.7 + 1.4 * ((b // 2) % 2))
        if b % 8 == 1:
            fx.add(g.at(b, 0), crash(), 0.34, 0.2)
        if b % 4 in (1, 3):  # one long bowed slide, like a shutter going in the wind
            n = int(14 * g.s * SR)
            i = np.arange(n) / n
            f = hz(m("G5") + 3 * np.sin(np.pi * i) ** 2 * (1 if b % 4 == 1 else -1))
            fx.add(g.at(b, 1), ladder(osc("saw", f, n) + osc("saw", f * 1.007, n, 0.4), 2600, 0.2) * np.sin(np.pi * i) ** 0.8, 0.06, 0.4)
    dh.hall(0.9, 0.5, 0.15)
    gt.hall(0.7, 0.5, 0.07)
    fx.hall(2.2, 0.3, 0.3)
    boss.mix(dh, 1.55).mix(low.duck(sidechain(g.loop, dhits, 0.55, 0.16)), 0.58).mix(gt.duck(sidechain(g.loop, dhits, 0.6, 0.16)), 0.19).mix(fx, 0.95)
    return g, mix.master(-17.0, 1.2, -4.0, 2.5), boss.master(-18.0, 1.1, -3.0, 1.5)


# ------------------------------------------------------------------ stage 6
def broad():
    g = Song(150, 32)
    ch = ("Dm Dm Bb C Dm Dm Gm A " + "Dm F C Gm Bb C A A " + "Bb C Dm Dm Gm Bb A A " + "Dm Bb F C Gm Bb A A").split()
    root = {"Dm": ("D2", "m"), "Bb": ("Bb1", "M"), "C": ("C2", "M"), "Gm": ("G1", "m"), "A": ("A1", "M"), "F": ("F1", "M")}
    drums, bass, arp, chords, tune, past, sky = (g.bus() for _ in range(7))
    k, sn, cp = kick(49, 220, 0.27, 2.2, 0.5, 0.7), snare(188, 0.26, 0.8, 1.0, 8800), clap()
    hits = []
    for b in range(1, 33):
        quiet = 17 <= b <= 20
        build = 21 <= b <= 24
        if b == 24:
            hits.append(g.at(b, 0))
        elif not quiet:
            for st in (0, 4, 8, 12):
                drums.add(g.at(b, st), k, 1.06)
                hits.append(g.at(b, st))
        else:
            drums.add(g.at(b, 0), k, 1.0)
            hits.append(g.at(b, 0))
            for st in (8, 11, 14) if b % 2 else (6, 8, 10, 12, 14):
                drums.add(g.at(b, st), tom(96 - st * 2, 0.5), 0.6, -0.3 + st * 0.04)
        if not quiet and not build:
            for st in (4, 12):
                drums.add(g.at(b, st), sn, 0.46).add(g.at(b, st), cp, 0.5)
            for st in (2, 6, 10, 14):
                drums.add(g.at(b, st), hat(open_=True), 0.18, 0.2)
        if b >= 25:  # a broken beat over the straight one
            for st, v in ((3, 0.3), (7, 0.5), (9, 0.28), (10, 0.5), (15, 0.4)):
                drums.add(g.at(b, st), sn, v * 0.7, -0.1)
        if build:  # twice as fast each time
            step = 4 if b == 21 else 2 if b == 22 else 1
            for st in range(0, 16 if b < 24 else 12, step):  # and then a beat of nothing at all
                drums.add(g.at(b, st), sn, 0.16 + 0.034 * ((b - 21) * 4 + st / 4))
        if not quiet:
            for st in range(16):
                drums.add(g.at(b, st), hat(0.026, 1.25), 0.20 if st % 4 == 2 else 0.11, -0.25)
        if b % 8 == 0 and not build:
            for j, st in enumerate((10, 11, 12, 13, 14, 15)):
                drums.add(g.at(b, st), tom(170 - j * 16, 0.32), 0.46, -0.5 + j * 0.2)
        if b % 8 == 1:
            drums.add(g.at(b, 0), crash(2.2), 0.3, 0.2)
        if b == 25:
            for pn in (-0.5, 0.5):
                drums.add(g.at(b, 0), crash(3.2), 0.42, pn)
            drums.add(g.at(b, 0), kick(34, 120, 1.5, 2.0, 0.4, 0.5), 1.25)
    drums.hall(1.0, 0.45, 0.1)
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        tri = TRIAD[q]
        up = r + 36 if r < 34 else r + 24
        if 17 <= b <= 20:
            bass.add(g.at(b, 0), dub_bass(r if r > 30 else r + 12, 15 * g.s), 0.8)
        elif b != 24:  # the floor goes, one bar before it comes back
            for st in (2, 3, 6, 7, 10, 11, 14, 15) if b < 25 else (1, 2, 3, 5, 6, 7, 9, 10, 11, 13, 14, 15):
                bass.add(g.at(b, st), reese(r, g.s * 0.92, 520 + 1300 * (0.5 - 0.5 * np.cos(2 * np.pi * (b - 1) / 8)) + (500 if b >= 25 else 0)), 0.46)
        steps = [up + tri[0], up + tri[1], up + tri[2], up + 12, up + 12 + tri[1], up + 12, up + tri[2], up + tri[1]]
        if b <= 16 or b >= 25:
            for st in range(16):
                arp.add(g.at(b, st), bell(steps[(st * 3 + b) % 8] + 12, 0.3, 2.0, 1.4, vel=0.6 + 0.5 * (st % 4 == 0)), 0.15, -0.6 if st % 2 else 0.6)
        chords.add(g.at(b, 0), pad([up, up + tri[1], up + tri[2], up + 12], 15.5 * g.s, 1500 if b < 25 else 2600, 0.008, 0.05 if b >= 25 else 0.3, 0.3), 0.52)
        if b >= 25 or 9 <= b <= 16:
            for st in (0, 3, 6, 10, 13):
                chords.add(g.at(b, st), stab([up, up + tri[1], up + tri[2], up + 12], 0.13, 4600), 0.34, 0.3 if st % 2 else -0.3)
    for b in range(25, 33):  # the bottom octave, held back until now
        r = m(root[ch[b - 1]][0])
        for st in (2, 6, 10, 14):
            n = int(g.s * 2 * SR)
            bass.add(g.at(b, st), np.sin(2 * np.pi * hz(r if r > 30 else r + 12) * np.arange(n) / SR) * adsr(n, 0.006, 0.2, 0.8, 0.04), 0.5)
    arp.each(lambda x: bw(eq(x, 3600, -4, 1.0), 7600)).echo(0.75, 0.5, g.beat, 0.38, 0.4, 0.08, 0.32).hall(2.0, 0.3, 0.2)
    chords.hall(1.8, 0.3, 0.2)
    # everybody he has walked past tonight has one line left to say
    dt = 0.34
    for b, st, ln, n in [(3, 8, 2, "D5"), (3, 10, 2, "F5"), (3, 12, 2, "A5"), (3, 14, 2, "G5"), (4, 0, 8, "E5"), (7, 8, 2, "D5"), (7, 10, 2, "F5"), (7, 12, 2, "A5"), (7, 14, 2, "G5"), (8, 0, 8, "C#5")]:
        past.add(g.at(b, st), melodica(m(n), ln * g.s * 0.95), 0.32, -0.3)  # Handsworth
    for b in (11, 12, 15, 16):
        for st, n in ((0, "D6"), (3, "F6"), (6, "A6"), (8, "G6"), (11, "F6"), (14, "D6")) if b % 4 != 0 else ((0, "C#6"), (3, "E6"), (6, "A6"), (8, "G6"), (11, "E6"), (14, "C#6")):
            past.add(g.at(b, st), bell(m(n), 0.7, 3.5, 2.2), 0.22, 0.4)  # the Bullring
    for b in (13, 14):
        for st in (0, 3, 6, 8, 11, 14):
            past.add(g.at(b, st), stab([m("D5") if st % 2 == 0 else m("F5"), m("D4") if st % 2 == 0 else m("F4")]), 0.5, -0.4)  # Digbeth
    for b in (17, 19):
        past.add(g.at(b, 0), church("D4" if b == 17 else "A3", 5.0), 0.55, 0.3)  # Erdington
    for b in (19, 20, 23, 24):
        for st, n in ((0, "D5"), (2, "D5"), (3, "A4"), (5, "D5"), (6, "F5"), (8, "E5"), (10, "D5"), (11, "C5"), (13, "D5"), (14, "A4")) if b < 23 else ((0, "C#5"), (2, "C#5"), (3, "A4"), (5, "C#5"), (6, "E5"), (8, "D5"), (10, "C#5"), (11, "Bb4"), (13, "C#5"), (14, "A4")):
            past.add(g.at(b, st, dt), tumbi(n), 0.34, 0.25)  # Ladypool Road
    past.echo(0.75, 1.0, g.beat, 0.36, 0.34, 0.06, 0.3).hall(2.4, 0.3, 0.3)
    A = [(9, 0, 6, "D5"), (9, 6, 2, "F5"), (9, 8, 8, "A5"), (10, 0, 12, "G5"), (10, 12, 4, "F5"), (11, 0, 6, "E5"), (11, 6, 2, "G5"), (11, 8, 8, "C6"), (12, 0, 14, "Bb5"), (13, 0, 6, "D5"), (13, 6, 2, "F5"), (13, 8, 8, "Bb5"), (14, 0, 6, "C6"), (14, 6, 2, "Bb5"), (14, 8, 8, "G5"), (15, 0, 16, "A5"), (16, 0, 8, "C#5"), (16, 8, 8, "E5"),
         (21, 0, 16, "D5"), (22, 0, 16, "F5"), (23, 0, 16, "A5"), (24, 0, 8, "A5"), (24, 8, 8, "C#6")]
    D = [(25, 0, 4, "D6"), (25, 4, 4, "F6"), (25, 8, 8, "A6"), (26, 0, 6, "G6"), (26, 6, 2, "F6"), (26, 8, 8, "D6"), (27, 0, 6, "C6"), (27, 6, 2, "D6"), (27, 8, 8, "F6"), (28, 0, 6, "E6"), (28, 6, 2, "D6"), (28, 8, 8, "C6"),
         (29, 0, 4, "Bb5"), (29, 4, 4, "D6"), (29, 8, 8, "G6"), (30, 0, 6, "F6"), (30, 6, 2, "E6"), (30, 8, 8, "D6"), (31, 0, 8, "C#6"), (31, 8, 8, "E6"), (32, 0, 4, "A6"), (32, 4, 4, "G6"), (32, 8, 4, "E6"), (32, 12, 4, "C#6")]
    prev = None
    for b, st, ln, n in A + [(b, st, ln, n) for b, st, ln, n in D]:
        big = b >= 25
        tune.add(g.at(b, st), lead(m(n) - (12 if big else 0), ln * g.s * 0.95, "saw", 4200 if big else 2800, prev, 0.006, 0.009 if big else 0.005), 0.36 if big else 0.27)
        if big:
            tune.add(g.at(b, st), lead(m(n), ln * g.s * 0.95, "saw", 3800, None, 0.006, 0.007), 0.15)
        prev = m(n) - (12 if big else 0)
    tune.echo(0.75, 1.0, g.beat, 0.34, 0.36, 0.06, 0.3).hall(2.0, 0.3, 0.22)
    sky.mix(hiss(g, 1100, 9000, 0.012))
    sky.add(g.at(17, 0), swell(3.6, 60, 220, 0.9, 0.12) * 2.2, 0.55, -0.3).add(g.at(20, 8), swell(2.4, 500, 5200, 1.2, 0.96), 0.22)
    n = int(28 * g.s * SR)
    i = np.arange(n) / n
    rise = (osc("saw", hz(50 + 24 * i ** 1.6), n) + osc("saw", hz(50.12 + 24 * i ** 1.6), n, 0.5)) * 0.3 + svf(noise(n), 400 + 7000 * i ** 2, 1.4, "band") * 0.9
    sky.add(g.at(23, 0), ladder(rise, 500 + 6500 * i ** 2, 0.2) * i ** 1.8, 0.42)
    sc = sidechain(g.loop, hits, 0.62, 0.17)
    mix = g.bus().mix(drums, 0.98).mix(bass.duck(sc), 0.80).mix(arp, 0.72).mix(chords.duck(sc), 0.74).mix(tune, 0.92).mix(past, 0.95).mix(sky)

    boss, gt, orch, brass, vox, fx = (g.bus() for _ in range(6))
    for b, c in enumerate(ch, 1):
        r, q = m(root[c][0]), root[c][1]
        tri = TRIAD[q]
        gr = r + 12 if r < 35 else r
        p = [gr, gr + 7, gr + 12]
        # one thing at a time: guitars hold where the strings run, and chug where the brass has the tune
        for side, sd in ((-0.88, 1), (0.88, 2)):
            if b % 2:
                hands(gt, g.at(b, 0), amp(p, 15 * g.s, sd + b * 11), 0.36, side)
            else:
                for st in (0, 3, 6, 8, 11, 14):
                    hands(gt, g.at(b, st), amp(p[:2], 0.15, sd + b * 3 + st, True), 0.46, side)
        up = r + 36 if r < 34 else r + 24
        run = (0, tri[1], tri[2], 12, tri[2], tri[1], 12, tri[2])
        for st in range(16):  # the strings never stop
            orch.add(g.at(b, st), stab([up + 12 + run[st % 8]], 0.07, 4200), 0.34 if st % 4 else 0.52, -0.45 if st % 2 else 0.45)
        if b % 2 == 0:  # home, third, fifth, fourth, as loud as it goes
            fig = ((0, 3, 0), (3, 3, tri[1]), (6, 2, tri[2]), (8, 8, 5)) if b % 4 else ((0, 4, 0), (4, 4, tri[1]), (8, 4, tri[2]), (12, 4, 12))
            for st, ln, iv in fig:
                for pn, sd in ((-0.35, 5), (0.35, 6)):
                    hands(brass, g.at(b, st), amp([gr + 12 + iv, gr + 24 + iv], ln * g.s * 0.97, sd + b * 13 + st), 0.5, pn, 0.004)
                fx.add(g.at(b, st), tom(62, 0.6), 0.5, 0.0)
        vox.add(g.at(b, 0), choir([up, up + tri[2], up + 12, up + 12 + tri[1]], 15.6 * g.s, 0.12, 0.35, 0.3), 0.6)
        if b % 2 == 0:
            for st in (12, 13, 14, 15):
                fx.add(g.at(b, st), tom(78, 0.5), 0.42 + 0.05 * (st - 12), -0.1)
        if b % 4 == 1:
            fx.add(g.at(b, 0), crash(2.4), 0.36, -0.2)
    gt.each(lambda x: eq(x, 480, -4, 0.8))
    orch.each(lambda x: bw(bw(x, 420, "high"), 6200)).hall(1.7, 0.3, 0.24)
    brass.each(lambda x: eq(bw(x, 210, "high"), 1300, 3, 0.9)).hall(2.2, 0.3, 0.32)
    vox.each(lambda x: bw(x, 380, "high")).hall(2.8, 0.3, 0.45)
    fx.hall(1.8, 0.35, 0.22)
    boss.mix(gt.duck(sidechain(g.loop, hits, 0.5, 0.14)), 0.58).mix(orch, 0.66).mix(brass, 0.42).mix(vox, 0.26).mix(fx, 0.95)
    # the middle really does go quiet, which is what makes the last eight bars arrive
    bar = np.arange(g.loop) / SR / (4 * g.beat) + 1
    shape = 10 ** (np.interp(bar, (1, 16.9, 17.0, 20.9, 21, 23.0, 24.9, 25.0, 33), (0, 0, -5.0, -4.0, -3.5, -2.5, -3.5, 1.0, 1.0)) / 20)
    l, r = mix.master(-16.6, 1.2, -4.0, 2.5)
    return g, limit(l * shape, r * shape, 0.92), boss.master(-17.6, 1.15, -3.0, 1.0)


# ------------------------------------------------------------------ title
def title():
    g = Song(88, 16)
    ch = [("A1", ["C4", "E4", "G4", "B4"]), ("A1", ["C4", "E4", "G4", "B4"]), ("F1", ["C4", "E4", "G4", "A4"]), ("F1", ["C4", "E4", "G4", "A4"]), ("D2", ["C4", "E4", "F4", "A4"]), ("D2", ["C4", "E4", "F4", "A4"]), ("E1", ["B3", "D4", "F4", "G#4"]), ("E1", ["B3", "D4", "E4", "G#4"])] * 2
    drums, bass, ep, tune, air = (g.bus() for _ in range(5))
    k, sh = kick(50, 90, 0.26, 1.2, 0.08), shaker()
    for b in range(1, 17):
        for st, v in ((0, 0.7), (7, 0.34), (10, 0.55)):
            drums.add(g.at(b, st, 0.2), k, v)
        for st in (4, 12):
            drums.add(g.at(b, st), rim(), 0.2, 0.1).add(g.at(b, st), bw(snare(180, 0.2, 0.3, 0.8), 4200), 0.24)
        for st in range(0, 16, 2):
            drums.add(g.at(b, st, 0.2), sh, 0.26 if st % 4 else 0.15, 0.3)
    drums.hall(1.2, 0.5, 0.16)
    for b, (r, notes) in enumerate(ch, 1):
        r = m(r)
        for st, ln, iv in ((0, 6, 0), (7, 3, 0), (10, 4, 7), (14, 2, -2 if b % 2 else 3)):
            bass.add(g.at(b, st, 0.2), dub_bass(r + iv + (12 if r + iv < 28 else 0), ln * g.s * 0.95), 0.62)
        ep.add(g.at(b, 0), keys([m(x) for x in notes], 10 * g.s), 0.8)
        ep.add(g.at(b, 11, 0.2), keys([m(x) for x in notes[1:]], 5 * g.s), 0.5)
    ep.each(lambda x: bw(x, 150, "high")).hall(2.0, 0.3, 0.26)
    T = [(1, 8, 3, "A4"), (1, 11, 2, "C5"), (1, 13, 3, "E5"), (2, 0, 14, "D5"), (3, 8, 3, "A4"), (3, 11, 2, "C5"), (3, 13, 3, "E5"), (4, 0, 6, "G5"), (4, 6, 8, "E5"), (5, 8, 3, "A4"), (5, 11, 2, "D5"), (5, 13, 3, "F5"), (6, 0, 14, "E5"), (7, 4, 4, "D5"), (7, 8, 8, "B4"), (8, 0, 12, "G#4"),
         (9, 8, 3, "A4"), (9, 11, 2, "C5"), (9, 13, 3, "E5"), (10, 0, 14, "D5"), (11, 8, 3, "A4"), (11, 11, 2, "C5"), (11, 13, 3, "E5"), (12, 0, 6, "A5"), (12, 6, 8, "G5"), (13, 0, 6, "F5"), (13, 6, 2, "E5"), (13, 8, 8, "D5"), (14, 0, 4, "C5"), (14, 4, 4, "D5"), (14, 8, 8, "A4"), (15, 0, 8, "B4"), (15, 8, 8, "D5"), (16, 0, 12, "E5")]
    play(g, tune, melodica, T, 0.19, 0.05, vib=0.008)
    tune.each(lambda x: bw(eq(bw(x, 170, "high"), 2400, -4, 0.9), 2400)).echo(0.75, 1.0, g.beat, 0.4, 0.22, 0.05, 0.4).hall(2.8, 0.3, 0.34)
    n = air.n
    for side in ("l", "r"):
        x = bw(noise(n), (900, 7000), "band") * 0.016
        L, f = g.loop, int(0.6 * SR)
        w = np.linspace(0, 1, f)
        x[2 * L - f: 2 * L] = x[2 * L - f: 2 * L] * (1 - w) + x[L - f: L] * w
        setattr(air, side, x)
    for _ in range(90):
        air.add(rng.random() * g.loop / SR, np.array([1.0, -0.6, 0.3]), 0.05 * rng.random(), rng.uniform(-0.8, 0.8))
    mix = g.bus().mix(drums, 0.8).mix(bass, 0.8).mix(ep, 1.0).mix(tune, 0.95).mix(air)
    return g, mix.master(-18.0, 1.15, -4.5, 6.0), None


# ------------------------------------------------------------------ writing
def save(name, lr, loop):
    l, r = lr
    pre, post = int(PRE * SR), int(POST * SR)
    x = np.stack([np.concatenate([c[-pre:], c, c[:post]]) for c in (l, r)], 1)
    TMP.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    wavfile.write(TMP / f"{name}.wav", SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(TMP / f"{name}.wav"), "-codec:a", "libmp3lame", "-b:a", "112k", "-joint_stereo", "1", "-map_metadata", "-1", str(OUT / f"{name}.mp3")], check=True)
    print(f"{name:14s} {loop / SR:6.2f}s peak {np.abs(x).max():.2f} loudness {loudness(l, r):.1f} LUFS {(OUT / f'{name}.mp3').stat().st_size // 1024} KB", flush=True)


if __name__ == "__main__":
    want = sys.argv[1:] or ["title", "park", "bullring", "digbeth", "erdington", "ladypool", "broad"]
    meta = OUT / "audio.json"
    loops = {}
    for name in want:
        g, main, boss = globals()[name]()
        save(name, main, g.loop)
        if boss is not None:
            save(f"{name}-boss", boss, g.loop)
        loops[name] = {"start": PRE, "length": g.loop / SR, "boss": boss is not None}
    # read as late as possible: sfx.py writes to the same file and may have run in the meantime
    info = json.loads(meta.read_text()) if meta.exists() else {"sfx": {}, "loops": {}}
    info["loops"].update(loops)
    meta.write_text(json.dumps(info, separators=(",", ":")))
