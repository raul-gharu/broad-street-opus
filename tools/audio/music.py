"""The soundtrack. Four loops sharing one four-note idea (home, third, fifth, fourth), each with its own Birmingham in it.

  park      Steppers dub with a melodica lead: Handsworth's sound systems. The boss brings a dhol and guitars.
  bullring  Glassy electro, 124 bpm: fifteen thousand discs. The boss brings galloping guitars and strings.
  digbeth   Grime into warehouse techno, 140 bpm. The boss brings down-tuned chugs and a breakbeat.
  title     Slow keys, brushes and rain.

Every stage has a second layer, in step with the first, that the game fades in for the boss.
    python tools/audio/music.py [track ...]
"""
import json
import subprocess
import sys

import numpy as np
from scipy.io import wavfile

from synth import (Bus, ROOT, SR, loudness, adsr, bw, chord_gtr, clap, crash, decay, dhol_high, dhol_low, drive, eq, hat, hz, kick, ladder, m, noise, osc, rim, shaker, sidechain, snare, svf, t_, tom)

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
    want = sys.argv[1:] or ["title", "park", "bullring", "digbeth"]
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
