"""Every sound effect, synthesised, packed end to end into one file with a table of where each begins.

    python tools/audio/sfx.py
"""
import json
import subprocess

import numpy as np
from scipy.io import wavfile

from synth import ROOT, SR, adsr, bw, chord_gtr, crash, dhol_low, drive, eq, hz, ladder, limit, m, noise, osc, svf, t_

OUT = ROOT / "public/assets/audio"
TMP = ROOT / "forge-work/audio"
RATE = 32000
rng = np.random.default_rng(3)
S = {}


def put(name, x, peak=0.9):
    x = bw(np.asarray(x, float) - np.mean(x), 32, "high", 2)  # nothing down there but wasted headroom
    n = min(len(x), int(0.004 * SR))
    x[-n:] *= np.linspace(1, 0, n)
    S[name] = x / max(1e-9, np.abs(x).max()) * peak


def sweep(f0, f1, secs, k=1.0):
    t = t_(secs)
    f = f1 + (f0 - f1) * np.exp(-t / secs * 5 * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(secs, d, a=0.001):
    t = t_(secs)
    return np.clip(t / a, 0, 1) * np.exp(-t / d) * np.clip((secs - t) / 0.01, 0, 1)


def nz(secs, lo, hi):
    return bw(noise(int(secs * SR)), (lo, hi), "band")


def pad_to(x, secs):
    return np.concatenate([x, np.zeros(max(0, int(secs * SR) - len(x)))])


def add(*xs):
    n = max(len(x) for x in xs)
    return sum(np.concatenate([x, np.zeros(n - len(x))]) for x in xs)


def late(x, secs):
    return np.concatenate([np.zeros(int(secs * SR)), x])


# ------------------------------------------------------------------ blows: a crack, a body and some cloth
def smack(crack, lo, body_f, body_d, secs=0.2, wet=0.35, dirt=1.6):
    secs = max(secs, 0.24)
    snap = nz(secs, 2500, 15000) * env(secs, 0.0035)  # the first few milliseconds, which is where the hit is
    c = nz(secs, lo, min(15000, lo * 5)) * env(secs, crack * 0.8)
    b = sweep(body_f * 2.6, body_f, secs, 4) * env(secs, body_d)
    thump = sweep(190, 58, secs, 4) * env(secs, 0.055)
    crunch = np.sign(nz(secs, 500, 2600)) * env(secs, 0.013) * 0.32
    w = nz(secs, 300, 1300) * env(secs, 0.03, 0.003)
    return drive(snap * 0.9 + c * 0.75 + b * 0.8 + thump * 1.05 + crunch + w * wet * 0.6, dirt * 1.15)


for i, (lo, f) in enumerate(((2100, 150), (2500, 170), (1800, 138)), 1):
    put(f"punch{i}", smack(0.016, lo, f, 0.045, 0.16), 0.8)
for i, (lo, f) in enumerate(((1500, 112), (1300, 100)), 1):
    put(f"kick{i}", smack(0.026, lo, f, 0.075, 0.24, 0.6, 1.9), 0.9)
for i, (lo, f) in enumerate(((2900, 175), (3300, 160)), 1):  # elbows are bone: brighter and drier
    x = add(smack(0.020, lo, f, 0.05, 0.2, 0.3, 2.2), np.sin(2 * np.pi * 860 * t_(0.05)) * env(0.05, 0.010) * 0.5)
    put(f"elbow{i}", x, 0.92)
for i, f in enumerate((84, 92), 1):  # knees are weight
    put(f"knee{i}", smack(0.018, 900, f, 0.12, 0.3, 0.8, 2.2), 0.95)
put("bat", add(smack(0.02, 1500, 95, 0.10, 0.32, 0.6, 2.4), drive(sweep(150, 44, 0.3, 3) * env(0.3, 0.09), 1.8) * 0.8, np.sin(2 * np.pi * 540 * t_(0.12)) * env(0.12, 0.024) * 0.7, np.sin(2 * np.pi * 1270 * t_(0.08)) * env(0.08, 0.014) * 0.4), 0.92)
for i, f in enumerate((1850, 2140), 1):
    ring = sum(np.sin(2 * np.pi * f * k * t_(0.3)) * env(0.3, 0.06 / k ** 0.5) * g for k, g in ((1, 0.5), (1.51, 0.36), (2.76, 0.24)))
    put(f"baton{i}", add(smack(0.014, 2600, 165, 0.04, 0.2, 0.2, 1.8), ring * 0.7), 0.85)
put("whip", add(smack(0.02, 2200, 140, 0.05, 0.2, 0.3, 2.0), np.sin(2 * np.pi * 1450 * t_(0.09)) * env(0.09, 0.016) * 0.5), 0.88)
put("slam", add(smack(0.03, 700, 66, 0.16, 0.42, 0.9, 2.4), nz(0.42, 90, 420) * env(0.42, 0.10) * 0.9), 0.98)
put("body", drive(sweep(170, 58, 0.24, 3) * env(0.24, 0.07) + nz(0.24, 120, 700) * env(0.24, 0.03) * 0.5, 1.8), 0.8)
crit = sum(np.sin(2 * np.pi * f * t_(0.6)) * env(0.6, d) * g for f, d, g in ((1318, 0.13, 0.5), (1976, 0.11, 0.4), (2637, 0.09, 0.32), (3951, 0.07, 0.24), (5274, 0.05, 0.16)))
put("crit", add(drive(nz(0.2, 1800, 12000) * env(0.2, 0.022) + sweep(900, 90, 0.2, 4) * env(0.2, 0.05), 2.4), crit * 0.75, late(crit * 0.25, 0.09)), 0.9)
put("ko", add(drive(sweep(220, 36, 0.75, 2.4) * env(0.75, 0.24) * 1.2 + nz(0.75, 200, 2400) * env(0.75, 0.05), 2.2), late(nz(0.5, 80, 500) * env(0.5, 0.12) * 0.5, 0.05)), 0.98)
put("hurt", drive(sweep(260, 88, 0.22, 2) * env(0.22, 0.06) + nz(0.22, 250, 1100) * env(0.22, 0.05, 0.004), 1.8), 0.8)
put("block", add(drive(sweep(240, 82, 0.2, 3) * env(0.2, 0.05), 2) * 0.8, sum(np.sin(2 * np.pi * f * t_(0.5)) * env(0.5, 0.12) * g for f, g in ((1180, 0.5), (1763, 0.5), (2519, 0.4), (3890, 0.3), (5231, 0.2))), nz(0.1, 3000, 14000) * env(0.1, 0.012)), 0.85)
put("grab", add(nz(0.16, 400, 2400) * env(0.16, 0.035, 0.012), late(sweep(150, 80, 0.12, 2) * env(0.12, 0.04) * 0.8, 0.03)), 0.7)


# ------------------------------------------------------------------ air
def whoosh(secs, f0, f1, q=1.4):
    n = int(secs * SR)
    i = np.arange(n) / n
    shape = np.exp(-((i - 0.42) / 0.2) ** 2)
    return svf(noise(n), f0 + (f1 - f0) * shape, q, "band") * shape


put("whoosh", whoosh(0.16, 700, 2600), 0.6)
put("whooshbig", whoosh(0.27, 380, 1700, 1.8), 0.75)
put("dash", add(whoosh(0.3, 900, 4200, 1.1), late(whoosh(0.2, 500, 1500) * 0.5, 0.05)), 0.7)
put("jump", add(whoosh(0.2, 500, 1500), sweep(150, 260, 0.1) * env(0.1, 0.05) * 0.25), 0.55)
put("land", drive(sweep(140, 60, 0.16, 3) * env(0.16, 0.04) + nz(0.16, 300, 2200) * env(0.16, 0.022) * 0.5, 1.5), 0.6)
put("fall", drive(sweep(130, 46, 0.36, 3) * env(0.36, 0.09) + nz(0.36, 150, 1400) * env(0.36, 0.05) * 0.8 + pad_to(late(nz(0.2, 200, 1600) * env(0.2, 0.03) * 0.5, 0.07), 0.36)[: int(0.36 * SR)], 1.9), 0.85)
put("stomp", drive(sweep(110, 42, 0.26, 3) * env(0.26, 0.08) + nz(0.26, 90, 700) * env(0.26, 0.04), 2), 0.85)
t = t_(0.75)
shim = sum(np.sin(2 * np.pi * f * t + i) * np.exp(-t * 6) for i, f in enumerate((1568, 2093, 2637, 3136))) * 0.22
put("perfect", add(whoosh(0.4, 3000, 600, 1.2) * 0.8, late(shim, 0.05), sweep(1300, 160, 0.4, 1.2) * env(0.4, 0.14) * 0.35), 0.8)


# ------------------------------------------------------------------ guns
def shot(body, tail, crack):
    # a blast wave, a chest-high thump, the slap back off the brickwork, then the slide
    L = 0.85
    x = nz(L, 1000, 15000) * env(L, crack) * 1.5 + nz(L, 140, 1100) * env(L, 0.06) * 1.3 + sweep(520, body, L, 6) * env(L, 0.095) * 1.7
    x += sweep(130, 36, L, 3) * env(L, 0.13) * 1.1
    y = nz(L, 160, 2200) * env(L, tail, 0.012) * 0.4
    slap = late(nz(0.3, 300, 3000) * env(0.3, 0.05, 0.004) * 0.3, 0.085)
    slide = late(add(nz(0.05, 1800, 8000) * env(0.05, 0.007), np.sin(2 * np.pi * 2350 * t_(0.05)) * env(0.05, 0.010) * 0.6) * 0.16, 0.10)
    return add(drive(x + y, 3.0), slap[: int(L * SR)], slide)


put("shot", shot(62, 0.17, 0.014), 0.95)
put("shotfoe", bw(shot(80, 0.14, 0.012), 6500), 0.8)
put("dry", add(nz(0.05, 2400, 9000) * env(0.05, 0.005), late(nz(0.05, 1500, 6000) * env(0.05, 0.007) * 0.6, 0.035)), 0.6)


def metal(fs, d, secs=0.4):
    return sum(np.sin(2 * np.pi * f * t_(secs) + i) * env(secs, d / (1 + i * 0.3)) / (1 + i * 0.4) for i, f in enumerate(fs))


put("casing", add(metal((4100, 6230, 8900), 0.05, 0.2) * 0.8, late(metal((4400, 6600), 0.035, 0.14) * 0.5, 0.10), late(metal((4700, 7000), 0.025, 0.1) * 0.3, 0.17)), 0.5)
put("cock", add(nz(0.06, 1500, 8000) * env(0.06, 0.010), metal((1900, 3100), 0.012, 0.05) * 0.4, late(add(nz(0.08, 900, 7000) * env(0.08, 0.014), metal((1300, 2500, 3900), 0.02, 0.08) * 0.6), 0.13)), 0.8)
put("mag", add(nz(0.05, 1800, 9000) * env(0.05, 0.009), late(add(nz(0.07, 700, 5000) * env(0.07, 0.012), metal((1500, 2700), 0.02, 0.07) * 0.5), 0.09)), 0.75)
put("aim", add(*[late(np.sin(2 * np.pi * (1500 + i * 130) * t_(0.05)) * env(0.05, 0.016), i * 0.085) for i in range(4)]), 0.45)

# ------------------------------------------------------------------ street furniture
wood = lambda f, d: sum(np.sin(2 * np.pi * f * k * t_(0.2)) * env(0.2, d / k) / k for k in (1, 2.3, 3.7))
put("woodhit", drive(wood(310, 0.03) + nz(0.2, 800, 5000) * env(0.2, 0.014), 1.7), 0.75)
put("woodbreak", add(drive(wood(240, 0.05) + nz(0.2, 600, 6000) * env(0.2, 0.03), 2.2), *[late((wood(rng.uniform(300, 760), 0.02) * 0.4 + nz(0.2, 1500, 7000) * env(0.2, 0.012) * 0.6) * rng.uniform(0.3, 0.8), rng.uniform(0.02, 0.26)) for _ in range(9)]), 0.9)
put("metalhit", add(drive(metal((420, 690, 1130, 1820, 2700), 0.10), 1.4), nz(0.08, 1500, 9000) * env(0.08, 0.010)), 0.75)
k_ = t_(0.42)
screech = np.sin(2 * np.pi * np.cumsum(1500 - 900 * k_ / 0.42 + 260 * np.sin(2 * np.pi * 61 * k_)) / SR) * env(0.42, 0.12, 0.02)
put("metalbreak", add(drive(sweep(210, 60, 0.4, 3) * env(0.4, 0.09), 2.2), drive(metal((233, 410, 667, 1130, 1810, 2690, 3730), 0.24, 0.8), 2.6) * 0.9, drive(screech, 2.4) * 0.3, nz(0.3, 700, 9000) * env(0.3, 0.05) * 0.9, *[late(metal((rng.uniform(600, 1500), rng.uniform(1600, 3600)), 0.05, 0.2) * 0.4, rng.uniform(0.08, 0.4)) for _ in range(5)]), 0.9)
put("plastichit", drive(sweep(420, 180, 0.12, 3) * env(0.12, 0.025) + nz(0.12, 700, 3800) * env(0.12, 0.014), 1.6), 0.7)
put("plasticbreak", add(drive(sweep(300, 110, 0.3, 3) * env(0.3, 0.06) + nz(0.3, 500, 5000) * env(0.3, 0.035), 1.9), *[late(metal((rng.uniform(2200, 5200), rng.uniform(4000, 7600)), 0.03, 0.12) * 0.35, rng.uniform(0.03, 0.3)) for _ in range(8)]), 0.88)
put("crash", add(drive(sweep(150, 40, 0.8, 2) * env(0.8, 0.18) + nz(0.8, 150, 3000) * env(0.8, 0.09), 2.4), *[late(nz(0.12, 300, 4000) * env(0.12, 0.03) * rng.uniform(0.2, 0.6), rng.uniform(0.05, 0.5)) for _ in range(10)]), 0.95)
put("quake", drive(sweep(120, 28, 1.0, 1.8) * env(1.0, 0.32) * 1.3 + nz(1.0, 60, 380) * env(1.0, 0.24) + nz(1.0, 700, 4000) * env(1.0, 0.03), 2.2), 0.98)


# ------------------------------------------------------------------ pickups, meters, menus
def tone(note, secs, d, kind="pulse", pw=0.25, cut=5200):
    n = int(secs * SR)
    return ladder(osc(kind, hz(m(note)), n, 0, pw), cut, 0.1) * env(secs, d, 0.003)


def run(notes, gap, secs=0.2, d=0.07, **k):
    return add(*[late(tone(n, secs, d, **k), i * gap) for i, n in enumerate(notes)])


put("eat", add(run(("A3", "C4", "E4", "A4"), 0.055, 0.28, 0.09, kind="tri"), nz(0.07, 500, 2600) * env(0.07, 0.016) * 0.6), 0.55)
put("cash", bw(add(metal((1318, 1976, 2637), 0.06, 0.3) * 0.7, late(metal((1568, 2349, 3136), 0.09, 0.4), 0.07), late(nz(0.05, 900, 4000) * env(0.05, 0.010) * 0.5, 0.02)), 4200), 0.45)
put("ready", add(run(("A4", "E5", "A5"), 0.07, 0.4, 0.14, kind="saw", cut=3600), late(metal((3520, 5274), 0.12, 0.4) * 0.3, 0.14)), 0.65)
i = t_(1.25)
rise = np.sin(2 * np.pi * np.cumsum(90 + 520 * np.clip(i / 0.32, 0, 1) ** 2.2) / SR) * np.clip(i / 0.3, 0, 1) * np.where(i < 0.34, 1, 0)
boom = np.concatenate([np.zeros(int(0.33 * SR)), drive(sweep(300, 38, 0.92, 2) * env(0.92, 0.28) + nz(0.92, 400, 9000) * env(0.92, 0.09), 2.2)])
put("surge", add(rise * 0.5 + svf(noise(len(i)), 400 + 6000 * np.clip(i / 0.33, 0, 1) ** 2, 1.2, "band") * np.clip(i / 0.33, 0, 1) ** 2 * (i < 0.34) * 0.6, boom, late(run(("A3", "E4", "A4", "C#5"), 0.0, 0.8, 0.28, kind="saw", cut=3000) * 0.3, 0.33)), 0.95)
put("focusend", add(sweep(620, 130, 0.5, 1.2) * env(0.5, 0.2) * 0.6, whoosh(0.5, 2600, 400) * 0.5), 0.55)
put("tier", add(nz(0.2, 500, 3200) * env(0.2, 0.05, 0.008), late(nz(0.12, 700, 2600) * env(0.12, 0.02), 0.08), run(("E3", "Bb3"), 0, 0.5, 0.18, kind="saw", cut=1400) * 0.5), 0.65)
put("rank", run(("E5", "A5", "B5"), 0.045, 0.22, 0.08), 0.5)
put("go", add(run(("E5", "E5", "A5"), 0.11, 0.24, 0.10), run(("E4", "E4", "A4"), 0.11, 0.24, 0.10, kind="saw") * 0.6), 0.7)
put("tell", add(np.sin(2 * np.pi * 2637 * t_(0.14)) * env(0.14, 0.035), late(np.sin(2 * np.pi * 3520 * t_(0.12)) * env(0.12, 0.03) * 0.7, 0.03)), 0.5)
put("tellbig", bw(add(sweep(420, 980, 0.24, 0.6) * env(0.24, 0.10, 0.012) * 0.7, metal((880, 1318, 1760), 0.11, 0.35) * 0.7), 3400), 0.55)
put("glint", add(metal((2093, 3136, 4186, 6272), 0.20, 0.8), whoosh(0.5, 2000, 7000) * 0.3), 0.6)
put("menumove", tone("A5", 0.06, 0.016, "tri"), 0.4)
put("menuok", run(("E5", "A5"), 0.05, 0.16, 0.05), 0.5)
put("menuback", run(("A4", "E4"), 0.05, 0.16, 0.05), 0.5)
put("pause", run(("A4", "D4"), 0.07, 0.24, 0.09, kind="tri"), 0.55)

# ------------------------------------------------------------------ bosses and endings
# a roar with nothing human in it: broken, breathy growl over a falling floor
n = int(1.5 * SR)
i = np.arange(n) / SR
flut = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * np.cumsum(29 + 9 * np.sin(2 * np.pi * 1.7 * i)) / SR))
flut = bw(flut, 160)
f = 46 + 16 * np.sin(np.pi * np.clip(i / 1.2, 0, 1)) + 5 * bw(noise(n), 40) * 20
growl = osc("saw", f, n) + osc("saw", f * 1.5 + 3, n, 0.4) * 0.7 + osc("pulse", f * 0.5, n, 0.2) * 0.8
air = bw(noise(n), (240, 3200), "band") * 1.5
swell = np.sin(np.pi * np.clip(i / 1.25, 0, 1)) ** 0.6
v = svf((growl + air) * flut, 240 + 620 * swell, 1.2, "low") + svf(air * flut, 900 + 700 * swell, 1.6, "band") * 0.7
put("roar", add(drive(v * adsr(n, 0.05, 0.6, 0.85, 0.55) * 1.2, 2.8), drive(sweep(120, 27, 1.4, 1.2) * env(1.4, 0.45), 2) * 0.9), 0.95)
put("charge", drive(add(*[late(dhol_low() * (0.6 + j * 0.09), j * 0.105) for j in range(5)]) + 0, 1.4), 0.8)
g1, g2 = chord_gtr([28 + 12, 35 + 12, 40 + 12], 1.9, 3), chord_gtr([28 + 12, 35 + 12, 40 + 12], 1.9, 4)
put("sting", add(drive(sweep(200, 34, 1.4, 2) * env(1.4, 0.4) + nz(1.4, 300, 6000) * env(1.4, 0.05), 2.2) * 0.9, (g1 + g2) * 0.7, crash(1.8) * 0.5), 0.95)
put("down", add(run(("A3", "G3", "F3", "E3"), 0.17, 0.7, 0.26, kind="saw", cut=1500), drive(sweep(140, 34, 1.0, 2) * env(1.0, 0.3), 1.6) * 0.7), 0.85)
# stage clear: two low hits and a held minor chord, not a fanfare
def hitg(k, d, sd):
    return (chord_gtr([k, k + 7, k + 12], d, sd) + chord_gtr([k, k + 7, k + 12], d, sd + 1)) * 0.5
low = lambda d: drive(sweep(180, 40, d, 2.4) * env(d, d * 0.3), 2.0)
put("clear", add(add(hitg(41, 0.3, 5), low(0.4)), late(add(hitg(43, 0.3, 7), low(0.4)), 0.27), late(add(hitg(45, 1.9, 9), low(0.9), crash(1.7) * 0.45), 0.54),
                 late(add(*[late(tone(k, 1.3, 0.42, "saw", cut=2400), j * 0.09) for j, k in enumerate(("A4", "C5", "E5", "D5"))]) * 0.42, 0.62)), 0.9)
# a late train: joints under the wheels, a low engine and a two-tone horn that drops as it goes by
n = int(3.6 * SR)
i = np.arange(n) / SR
by = np.exp(-((i - 1.8) / 0.95) ** 2)
clack = np.zeros(n)
for k in range(8):
    for d, v in ((0, 1.0), (0.09, 0.75), (0.21, 0.9), (0.30, 0.65)):
        p = int((0.18 + k * 0.43 + d) * SR)
        x = drive(sweep(260, 88, 0.12, 3) * env(0.12, 0.028) * 1.2 + nz(0.12, 700, 3800) * env(0.12, 0.012) * 0.8, 2.0) * v
        if p < n:
            clack[p:p + len(x)] += x[: n - p]
dop = 1.05 - 0.10 / (1 + np.exp(-(i - 1.8) * 5))
eng = osc("saw", 55 * dop, n) * 0.4 + osc("saw", 82.4 * dop, n, 0.3) * 0.3
horn = sum(osc("saw", hz(m(k)) * dop, n, 0.2) for k in ("D4", "F#4")) * np.where((i > 0.5) & (i < 1.35), 1, 0)
horn = ladder(np.convolve(horn, np.ones(300) / 300, "same") * 0.35, 1100, 0.1)
put("train", (clack * 1.0 + ladder(eng, 420, 0.2) * 0.7 + bw(noise(n), (90, 500), "band") * 0.35 + horn * 0.55) * by, 0.7)

# ------------------------------------------------------------------ pack
from scipy.signal import resample_poly  # noqa: E402

where, chunks, at = {}, [], 0
gap = np.zeros(int(0.03 * RATE))
for name, x in S.items():
    y = np.clip(resample_poly(x, 320, 441), -1, 1)
    loud = np.where(np.abs(y) > 0.0022)[0]  # drop the inaudible end of each tail
    y = y[: loud[-1] + 1] if len(loud) else y
    fade = min(len(y), int(0.006 * RATE))
    y[-fade:] *= np.linspace(1, 0, fade)
    where[name] = [round(at / RATE, 5), round(len(y) / RATE, 5)]
    chunks += [y, gap]
    at += len(y) + len(gap)
OUT.mkdir(parents=True, exist_ok=True)
TMP.mkdir(parents=True, exist_ok=True)
wavfile.write(TMP / "sfx.wav", RATE, (np.concatenate(chunks) * 32000).astype(np.int16))
# FLAC and not MP3: lossless and sample-exact, so every sound starts where the index says it does
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(TMP / "sfx.wav"), "-c:a", "flac", "-compression_level", "12", "-map_metadata", "-1", str(OUT / "sfx.flac")], check=True)
(OUT / "sfx.wav").unlink(missing_ok=True)
meta = OUT / "audio.json"
info = json.loads(meta.read_text()) if meta.exists() else {"sfx": {}, "loops": {}}
info["sfx"] = where
meta.write_text(json.dumps(info, separators=(",", ":")))
print(len(S), "sounds", round(at / RATE, 1), "s", (OUT / "sfx.flac").stat().st_size // 1024, "KB")
