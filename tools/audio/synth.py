"""A small studio: oscillators, filters, drums, strings and a mixing desk, in numpy with the inner loops in C."""
import ctypes
import math
import pathlib
import subprocess

import numpy as np
from scipy import ndimage, signal

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SR = 44100
_so = HERE / "libdsp.so"
if not _so.exists() or _so.stat().st_mtime < (HERE / "dsp.c").stat().st_mtime:
    subprocess.run(["gcc", "-O3", "-ffast-math", "-shared", "-fPIC", str(HERE / "dsp.c"), "-o", str(_so), "-lm"], check=True)
C = ctypes.CDLL(str(_so))
_d = ctypes.POINTER(ctypes.c_double)


def _p(a):
    return a.ctypes.data_as(_d)


def arr(v, n):
    return np.ascontiguousarray(np.broadcast_to(np.asarray(v, float), (n,))).copy()


NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def m(name):
    """'F#3' -> midi number."""
    i = 1
    v = NOTE[name[0]]
    while name[i] in "#b":
        v += 1 if name[i] == "#" else -1
        i += 1
    return v + 12 * (int(name[i:]) + 1)


def hz(midi):
    return 440.0 * 2 ** ((np.asarray(midi, float) - 69) / 12)


def t_(secs):
    return np.arange(int(secs * SR)) / SR


def osc(kind, f, n, phase=0.0, pw=0.5):
    o = np.zeros(n)
    C.osc(_p(o), _p(arr(f, n)), n, ctypes.c_double(SR), ctypes.c_double(phase % 1), {"saw": 0, "pulse": 1, "tri": 2}[kind], ctypes.c_double(pw))
    return o


def ladder(x, cut, res=0.6, drive=1.0):
    x = np.ascontiguousarray(x, float).copy()
    C.ladder(_p(x), _p(arr(cut, len(x))), ctypes.c_double(res * 4), ctypes.c_double(drive), len(x), ctypes.c_double(SR))
    return x


def svf(x, cut, q=0.8, mode="low"):
    x = np.ascontiguousarray(x, float).copy()
    C.svf(_p(x), _p(arr(cut, len(x))), ctypes.c_double(q), {"low": 0, "band": 1, "high": 2}[mode], len(x), ctypes.c_double(SR))
    return x


def pluck(f, secs, loss=0.996, damp=0.4, seed=1, pick=0.13):
    n = int(secs * SR)
    o = np.zeros(n)
    C.pluck(_p(o), n, ctypes.c_double(f), ctypes.c_double(SR), ctypes.c_double(loss), ctypes.c_double(damp), ctypes.c_uint(seed), ctypes.c_double(pick))
    return o


def adsr(n, a, d, s, r, gate=None):
    """gate: samples held before release. Defaults to letting the release end with the buffer."""
    a, d, r = int(a * SR) + 1, int(d * SR) + 1, int(r * SR) + 1
    gate = max(1, n - r) if gate is None else gate
    i = np.arange(n)
    e = np.where(i < a, i / a, s + (1 - s) * np.exp(-(i - a) / (d * 0.35)))
    rel = np.where(i > gate, np.exp(-(i - gate) / (r * 0.28)), 1.0)
    return e * rel * np.clip((n - i) / 64, 0, 1)


def decay(n, secs):
    return np.exp(-np.arange(n) / SR / (secs * 0.3))


def drive(x, g):
    """Soft clipping at four times the rate, so the new harmonics do not fold back as fizz."""
    y = np.tanh(signal.resample_poly(x, 4, 1) * g)
    return signal.resample_poly(y, 1, 4)[: len(x)]


def eq(x, f, gain_db, q=1.0):
    A = 10 ** (gain_db / 40)
    w = 2 * math.pi * f / SR
    al = math.sin(w) / (2 * q)
    b = [1 + al * A, -2 * math.cos(w), 1 - al * A]
    a = [1 + al / A, -2 * math.cos(w), 1 - al / A]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x)


def shelf(x, f, gain_db, kind="low", q=0.707):
    """Lift or lower everything below (or above) a frequency."""
    A = 10 ** (gain_db / 40)
    w = 2 * math.pi * f / SR
    c, al, r = math.cos(w), math.sin(w) / (2 * q), 2 * math.sqrt(A) * math.sin(w) / (2 * q)
    k = 1 if kind == "low" else -1
    b = [A * ((A + 1) - k * (A - 1) * c + r), 2 * k * A * ((A - 1) - k * (A + 1) * c), A * ((A + 1) - k * (A - 1) * c - r)]
    a = [(A + 1) + k * (A - 1) * c + r, -2 * k * ((A - 1) + k * (A + 1) * c), (A + 1) + k * (A - 1) * c - r]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x)


def loudness(l, r):
    """How loud it sounds and not how much energy it holds (ITU-R BS.1770 weighting, ungated)."""
    f = lambda x: bw(shelf(x, 1681.97, 4.0, "high"), 38.1, "high")
    return -0.691 + 10 * math.log10(np.mean(f(l) ** 2) + np.mean(f(r) ** 2) + 1e-12)


def bw(x, f, kind="low", order=2):
    return signal.sosfilt(signal.butter(order, f, kind, fs=SR, output="sos"), x)


rng = np.random.default_rng(11)


def noise(n):
    return rng.uniform(-1, 1, n)


class Bus:
    """A stereo track two loops long. Everything is written twice, so the second loop already holds the first one's tails."""

    def __init__(self, loop):
        self.loop = loop
        self.n = loop * 2 + SR * 2
        self.l = np.zeros(self.n)
        self.r = np.zeros(self.n)

    def add(self, t, x, vol=1.0, pan=0.0):
        """t in seconds from the start of the loop."""
        a = math.cos((pan + 1) * math.pi / 4) * vol * 1.4142
        b = math.sin((pan + 1) * math.pi / 4) * vol * 1.4142
        xl, xr = x if isinstance(x, tuple) else (x, x)
        for k in range(2):
            i = int(round(t * SR)) + k * self.loop
            if i < 0:
                continue
            j = min(self.n, i + len(xl))
            self.l[i:j] += xl[: j - i] * a
            self.r[i:j] += xr[: j - i] * b
        return self

    def each(self, f):
        self.l, self.r = f(self.l), f(self.r)
        return self

    def echo(self, beats_l, beats_r, beat, fb=0.45, bright=0.35, thin=0.03, wet=0.5):
        l, r = self.l.copy(), self.r.copy()
        C.echo(_p(l), _p(r), self.n, int(beats_l * beat * SR), int(beats_r * beat * SR), ctypes.c_double(fb), ctypes.c_double(bright), ctypes.c_double(thin), ctypes.c_double(wet))
        self.l += l
        self.r += r
        return self

    def hall(self, rt=1.6, damp=0.35, wet=0.2, size=1.0, pre=0.012, low=180):
        k = int(pre * SR)
        l = np.concatenate([np.zeros(k), bw(self.l, low, "high")])[: self.n]
        r = np.concatenate([np.zeros(k), bw(self.r, low, "high")])[: self.n]
        l, r = np.ascontiguousarray(l), np.ascontiguousarray(r)
        C.hall(_p(l), _p(r), self.n, ctypes.c_double(SR), ctypes.c_double(rt), ctypes.c_double(damp), ctypes.c_double(size))
        self.l = self.l + l * wet
        self.r = self.r + r * wet
        return self

    def duck(self, g):
        self.l = self.l * g
        self.r = self.r * g
        return self

    def mix(self, other, vol=1.0):
        self.l += other.l * vol
        self.r += other.r * vol
        return self

    def master(self, target=-17.0, width=1.0, low=-4.5, high=4.0):
        """Take the second loop, balance it, glue it and bring it to a loudness that matches the other tracks."""
        a, b = self.loop, self.loop * 2
        mid, side = (self.l + self.r) / 2, (self.l - self.r) / 2 * width
        side = bw(side, 140, "high")
        l, r = mid + side, mid - side
        # phones and laptops play nothing below about 150 Hz: keep the weight, but let the tune carry
        l, r = (shelf(shelf(bw(x, 30, "high"), 95, low, "low"), 1700, high, "high") for x in (l, r))
        # the kick should not make everything else duck, so the compressor does not listen to it
        key = np.ascontiguousarray(np.maximum(np.abs(bw(l, 110, "high")), np.abs(bw(r, 110, "high"))))
        env = np.zeros(self.n)
        rms = math.sqrt(np.mean(key[a:b] ** 2)) * 0.8
        C.follow(_p(env), _p(key), self.n, ctypes.c_double(1 - math.exp(-1 / (0.008 * SR))), ctypes.c_double(1 - math.exp(-1 / (0.16 * SR))))
        th = rms * 1.7
        g = np.where(env > th, (env / th) ** (1 / 2.2 - 1), 1.0)
        l, r = l * g, r * g
        gain = 10 ** ((target - loudness(l[a:b], r[a:b])) / 20)
        l, r = limit(l * gain, r * gain)
        return l[a:b], r[a:b]


def limit(l, r, ceil=0.89):
    pk = np.maximum(np.abs(l), np.abs(r))
    need = np.minimum(1, ceil / np.maximum(pk, 1e-9))
    look = int(0.004 * SR)
    g = ndimage.minimum_filter1d(need, look * 2 + 1)
    g = ndimage.uniform_filter1d(g, look * 2 + 1)
    return l * g, r * g


# ------------------------------------------------------------------ drums
def kick(f0=50, sweep=170, secs=0.34, punch=1.7, click=0.35, knock=0.0):
    t = t_(secs)
    ph = 2 * np.pi * np.cumsum(f0 + sweep * np.exp(-t * 42) + 420 * np.exp(-t * 260)) / SR
    x = np.sin(ph) * np.exp(-t * (3.0 / secs) ** 1.12)
    c = bw(noise(len(t)), 2500, "high") * np.exp(-t * 420) * click
    d = np.sin(2 * np.pi * 1150 * t) * np.exp(-t * 330) * knock  # the beater, so it is heard on a phone
    return np.tanh((x + c + d) * punch) * np.clip((secs - t) / 0.02, 0, 1)


def snare(tone=190, secs=0.24, body=0.7, snap=1.0, bright=6500):
    t = t_(secs)
    b = np.sin(2 * np.pi * np.cumsum(tone * (1 + 0.7 * np.exp(-t * 90))) / SR) * np.exp(-t * 26) + 0.5 * np.sin(2 * np.pi * tone * 1.78 * t) * np.exp(-t * 34)
    s = bw(bw(noise(len(t)), 900, "high"), bright, "low") * (np.exp(-t * 19) * 0.8 + np.exp(-t * 120))
    return np.tanh((b * body + s * snap) * 1.25) * np.clip((secs - t) / 0.02, 0, 1)


def clap(secs=0.28):
    t = t_(secs)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 190), 0) for d in (0.0, 0.011, 0.021)) * 0.7 + np.where(t >= 0.031, np.exp(-(t - 0.031) * 21), 0)
    return np.tanh(bw(bw(noise(len(t)), 850, "high"), 5200) * e * 1.5)


def hat(secs=0.05, tone=1.0, open_=False):
    n = int((0.36 if open_ else secs * 2.4) * SR)
    f = np.array([263, 400, 421, 474, 587, 845]) * 1.9 * tone
    x = sum(osc("pulse", q, n, rng.random()) for q in f) / 6
    x = bw(x * 0.7 + noise(n) * 0.5, 7200, "high", 3)
    return x * decay(n, 0.30 if open_ else secs) * np.clip((n - np.arange(n)) / 200, 0, 1)


def rim():
    t = t_(0.09)
    return np.tanh((np.sin(2 * np.pi * 1720 * t) * np.exp(-t * 170) + np.sin(2 * np.pi * 480 * t) * np.exp(-t * 90) + noise(len(t)) * np.exp(-t * 500) * 0.4) * 1.6)


def tom(f=110, secs=0.4):
    t = t_(secs)
    return np.tanh((np.sin(2 * np.pi * np.cumsum(f * (1 + 0.6 * np.exp(-t * 28))) / SR) * np.exp(-t * 9) + bw(noise(len(t)), 1800, "high") * np.exp(-t * 160) * 0.3) * 1.5) * np.clip((secs - t) / 0.03, 0, 1)


def crash(secs=1.9):
    n = int(secs * SR)
    x = sum(osc("pulse", q, n, rng.random()) for q in (412, 587, 731, 911, 1187, 1423, 1777)) / 7
    return (bw(x, 3500, "high") * 0.6 + bw(noise(n), 4200, "high") * 0.6) * decay(n, secs * 0.75) * np.clip((n - np.arange(n)) / 4000, 0, 1)


def shaker():
    n = int(0.09 * SR)
    i = np.arange(n) / SR
    return bw(noise(n), 5200, "high") * np.exp(-((i - 0.022) / 0.018) ** 2)


def dhol_low(vel=1.0):
    """The bass side of a dhol, struck with the bent stick: the skin sags after the blow."""
    t = t_(0.5)
    f = 72 + 46 * np.exp(-t * 26) - 7 * t
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7.5) + 0.35 * np.sin(2 * np.pi * np.cumsum(f * 2.13) / SR) * np.exp(-t * 17)
    return np.tanh((x + bw(noise(len(t)), 700, "low") * np.exp(-t * 95) * 0.9) * 1.7 * vel) * np.clip((0.5 - t) / 0.05, 0, 1)


def dhol_high(vel=1.0, f=440):
    """The treble side, played with the thin cane."""
    t = t_(0.13)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 50) + 0.7 * np.sin(2 * np.pi * f * 1.59 * t) * np.exp(-t * 62) + 0.4 * np.sin(2 * np.pi * f * 2.43 * t) * np.exp(-t * 90)
    return np.tanh((x + bw(noise(len(t)), 2600, "high") * np.exp(-t * 210) * 0.8) * 1.5 * vel)


# ------------------------------------------------------------------ guitar
def chord_gtr(midis, secs, seed, mute=False, gain=9.0, bright=5200):
    """Power chord on a high-gain amp: real plucked strings into heavy clipping into a speaker cabinet."""
    n = int(secs * SR)
    x = np.zeros(n)
    for i, k in enumerate(midis):
        f = hz(k) * (1 + (((seed * 7 + i * 3) % 5) - 2) * 0.0007)
        s = pluck(f, secs, loss=0.955 if mute else 0.9972, damp=0.62 if mute else 0.32, seed=seed * 31 + i * 7 + 1, pick=0.11)
        x += s / np.max(np.abs(s) + 1e-9)
    x = bw(x, 95, "high")
    x = eq(x, 750, 4, 0.8)
    x = drive(x, gain)
    x = drive(bw(x, 7000), 1.8)
    x = bw(bw(x, 85, "high"), bright, "low", 4)
    x = bw(eq(eq(eq(x, 2100, 3, 0.9), 360, -7, 0.8), 4200, -3, 1.0), 6200, "low", 2)
    env = adsr(n, 0.001, 0.05 if mute else 0.4, 0.0 if mute else 0.85, 0.03)
    return x * env * 0.5


def sidechain(loop, hits, depth=0.6, rel=0.22):
    """Gain curve that dips on every kick, two loops long to match a Bus."""
    n = loop * 2 + SR * 2
    g = np.ones(n)
    k = int(rel * SR)
    dip = 1 - depth * (1 - np.arange(k) / k) ** 1.6
    dip[: int(0.004 * SR)] = np.linspace(1, dip[int(0.004 * SR)], int(0.004 * SR))
    for t in hits:
        for p in (0, 1):
            i = int(t * SR) + p * loop
            j = min(n, i + k)
            g[i:j] = np.minimum(g[i:j], dip[: j - i])
    return g
