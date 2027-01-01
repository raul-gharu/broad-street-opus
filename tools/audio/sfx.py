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

# ------------------------------------------------------------------ the second half of the night
def formant(x, peaks):
    return sum(bw(x, (f / 1.13, f * 1.13), "band") * g for f, g in peaks)


# a phone in a jacket pocket: the motor through cloth, twice, and a small tone after it
motor = lambda secs: np.tanh(osc("pulse", 172, int(secs * SR), 0, 0.32) * 1.2) * (0.72 + 0.28 * np.sign(np.sin(2 * np.pi * 27 * t_(secs)))) * np.clip(t_(secs) / 0.008, 0, 1) * np.clip((secs - t_(secs)) / 0.02, 0, 1)
put("buzz", add(bw(add(motor(0.15), late(motor(0.17), 0.23)), (120, 1500), "band"), late(add(np.sin(2 * np.pi * 988 * t_(0.3)) * env(0.3, 0.07, 0.004), late(np.sin(2 * np.pi * 740 * t_(0.34)) * env(0.34, 0.10, 0.004), 0.09)) * 0.16, 0.40)), 0.6)
# one typed letter: short enough to run together, low enough not to peck
put("blip", ladder(osc("pulse", 392, int(0.035 * SR), 0, 0.3), 2400, 0.1) * env(0.035, 0.012, 0.002), 0.5)
# a panel cutting across the screen: air, then the edge of it
put("swipe", add(whoosh(0.22, 1200, 6200, 1.0), late(nz(0.05, 2600, 11000) * env(0.05, 0.007) * 0.5, 0.10)), 0.6)
# the gong under the tram driver's foot, twice
gong = lambda: sum(np.sin(2 * np.pi * 622 * r * t_(0.9) + r) * env(0.9, d) * g for r, d, g in ((1, 0.26, 0.8), (2.01, 0.20, 0.55), (2.74, 0.15, 0.5), (4.10, 0.09, 0.35), (5.43, 0.06, 0.28), (7.2, 0.03, 0.2)))
put("trambell", add(gong() + nz(0.9, 2500, 9000) * env(0.9, 0.004) * 0.5, late(gong() * 0.9, 0.24)), 0.8)
# forty tonnes going by: two bogies to a carriage over a rail joint, a motor winding down, and only a little air
n = int(2.3 * SR)
i = np.arange(n) / SR
near = np.exp(-((i - 0.95) / 0.5) ** 2)
fall = 1.09 - 0.20 / (1 + np.exp(-(i - 0.95) * 6))
motor_ = sum(osc("saw", 98 * k * fall, n, k * 0.2) * g for k, g in ((1, 0.55), (2, 0.5), (3, 0.34), (5, 0.24))) + np.sin(2 * np.pi * np.cumsum(1245 * fall) / SR) * 0.13 + np.sin(2 * np.pi * np.cumsum(1870 * fall) / SR) * 0.07
flange = np.sin(2 * np.pi * np.cumsum(2350 * fall + 90 * np.sin(2 * np.pi * 19 * i)) / SR) * np.exp(-((i - 1.3) / 0.22) ** 2) * 0.10


def joint(v):
    x = sweep(190, 58, 0.2, 3) * env(0.2, 0.04) * 1.5 + nz(0.2, 300, 1800) * env(0.2, 0.016) * 0.8
    return drive(add(x, metal((386, 733, 1180, 1710), 0.055, 0.2) * 0.55), 2.2) * v


clatter = add(*[late(joint(v * np.exp(-((t0 - 0.95) / 0.62) ** 2)), t0) for t0, v in ((0.20, 0.8), (0.31, 0.7), (0.56, 1.0), (0.67, 0.9), (0.86, 1.0), (0.97, 0.9), (1.22, 1.0), (1.33, 0.85), (1.52, 0.9), (1.63, 0.8), (1.88, 0.8), (1.99, 0.7))])
put("trampass", add((ladder(motor_, 1500, 0.15) * 1.15 + bw(noise(n), (50, 240), "band") * 1.1 + bw(noise(n), (900, 3200), "band") * 0.10 + flange) * near, clatter * 1.15), 0.9)
# thunder a few streets off: the tear first, then the roll coming back off the tower blocks
n = int(3.4 * SR)
i = np.arange(n) / SR
roll = np.zeros(n)
for d, v, w_ in ((0.0, 1.0, 0.16), (0.22, 0.6, 0.25), (0.55, 0.85, 0.32), (1.0, 0.55, 0.45), (1.6, 0.42, 0.6)):
    roll += v * np.where(i > d, np.clip((i - d) / 0.03, 0, 1) * np.exp(-(i - d) / w_), 0)
rumble = bw(noise(n), (26, 150), "band", 2) * 2.6 + bw(noise(n), (90, 620), "band") * 0.7
tear = nz(0.5, 500, 7000) * env(0.5, 0.05, 0.004) * (0.5 + 0.5 * np.abs(bw(noise(int(0.5 * SR)), 90)) * 12).clip(0, 1.4)
put("thunder", add(drive(rumble * roll * (0.75 + 0.5 * np.abs(bw(noise(n), 7)) * 30).clip(0.5, 1.5), 1.5), tear * 0.5), 0.9)
# and right on top of you: a tear, then the whole sky falling in behind it
n = int(1.5 * SR)
i = np.arange(n) / SR
rip = nz(1.5, 900, 7500) * np.clip(i / 0.003, 0, 1) * (np.exp(-i / 0.030) + 0.35 * np.exp(-((i - 0.075) / 0.02) ** 2) + 0.22 * np.exp(-((i - 0.15) / 0.025) ** 2))
boom = sweep(300, 34, 1.5, 7) * env(1.5, 0.30, 0.004) * 1.5 + bw(noise(n), (40, 420), "band") * np.exp(-i / 0.34) * np.clip(i / 0.01, 0, 1) * 1.7
put("bolt", np.tanh(add(rip * 2.6, boom * 0.72) * 1.05), 0.9)
# a roof slate on the tarmac: fired clay, which clacks and does not ring
clay = lambda f: drive(sum(np.sin(2 * np.pi * f * r * t_(0.14)) * env(0.14, d) * g for r, d, g in ((1, 0.014, 1.0), (1.62, 0.010, 0.7), (2.35, 0.007, 0.45))) + nz(0.14, 350, 2600) * env(0.14, 0.009) * 0.9, 1.9)
put("tile", add(clay(430) + pad_to(sweep(200, 66, 0.14, 4) * env(0.14, 0.03) * 1.1, 0.14), nz(0.12, 1200, 5200) * env(0.12, 0.007) * 0.5, *[late(clay(rng.uniform(520, 1150)) * rng.uniform(0.22, 0.6), rng.uniform(0.03, 0.26)) for _ in range(9)], late(nz(0.2, 400, 2400) * env(0.2, 0.05, 0.02) * 0.12, 0.05)), 0.85)
# the road opening, a yard at a time: most of it is felt, and the rest is gravel
put("crack", drive(add(sweep(120, 44, 0.3, 2.4) * env(0.3, 0.07) * 0.9, bw(noise(int(0.3 * SR)), (70, 320), "band") * env(0.3, 0.07) * 1.2, *[late(nz(0.07, 220, 2400) * env(0.07, 0.013) * rng.uniform(1.0, 2.2), rng.uniform(0, 0.16)) for _ in range(12)]), 1.7), 0.9)
# a gust with a whistle in it
n = int(0.95 * SR)
i = np.arange(n) / SR
g_ = np.sin(np.pi * np.clip(i / 0.95, 0, 1)) ** 1.3
put("wind", svf(noise(n), 380 + 900 * g_, 2.2, "band") * g_ + bw(noise(n), (1700, 2300), "band") * np.clip(g_ - 0.35, 0, 1) * 0.5 + np.sin(2 * np.pi * np.cumsum(880 + 340 * g_) / SR) * np.clip(g_ - 0.5, 0, 1) * 0.10, 0.7)


# somebody who has been shouting all night and has nothing left but the breath: a gasp in, and a rasp out. There is no
# note in it on purpose. A made-up voice with a pitch sounds like a toy; breath is only noise and a throat.
def rasp(inn, out, tight, seed):
    r = np.random.default_rng(seed)
    n = int((inn + out) * SR)
    i = np.arange(n) / SR
    air = r.uniform(-1, 1, n)
    grit = 0.6 + 0.4 * np.clip(bw(r.uniform(-1, 1, n), (18, 70), "band") * 9, -1, 1)
    up = np.sin(np.pi * np.clip(i / inn, 0, 1)) ** 1.5 * (i < inn)
    k = np.clip(i - inn, 0, None)
    down = np.clip(k / 0.025, 0, 1) * np.exp(-k / (out * 0.36)) * (i >= inn)
    a_ = bw(air, (900, 1700), "band") * 0.5 + bw(air, (2600, 4200), "band") * 0.6
    b_ = bw(air, (480 * tight, 800 * tight), "band") * 1.5 + bw(air, (1050 * tight, 1450 * tight), "band") * 1.2 + bw(air, (2300, 3300), "band") * 0.7 + bw(air, (4200, 7000), "band") * 0.25
    v = a_ * up * 0.35 + b_ * down * grit
    wall = np.zeros(n + int(0.45 * SR))
    for d, g in ((0.0, 1.0), (0.071, 0.26), (0.118, 0.20), (0.187, 0.13), (0.263, 0.08), (0.371, 0.05)):  # the shopfronts opposite
        k = int(d * SR)
        wall[k: k + n] += (v if d == 0 else bw(v, 2100)) * g
    return wall


put("rasp1", rasp(0.16, 0.44, 1.0, 21), 0.7)
put("rasp2", rasp(0.10, 0.34, 1.16, 22), 0.66)
# a fist on plate steel, and the plate giving way
plate = lambda d: metal((311, 517, 863, 1290, 2070, 3310), d, 0.6)
put("clank", add(drive(plate(0.13) * 0.9 + sweep(220, 74, 0.6, 5) * env(0.6, 0.05), 1.8), nz(0.1, 2200, 13000) * env(0.1, 0.008) * 0.8), 0.85)
put("guardbreak", add(drive(plate(0.30) + sweep(260, 46, 0.6, 3) * env(0.6, 0.14) * 1.4 + nz(0.6, 500, 9000) * env(0.6, 0.05), 2.4), late(plate(0.10) * 0.4, 0.13), late(plate(0.07) * 0.25, 0.24)), 0.95)
# somebody throws the switch: the contactor, then the whole street winding down
n = int(1.3 * SR)
i = np.arange(n) / SR
f = 100 * np.exp(-i * 1.5)
hum = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) * g for k, g in ((1, 0.8), (2, 0.9), (3, 0.5), (4, 0.5), (6, 0.35), (8, 0.22))) * np.exp(-i * 2.6)
clunk = drive(sweep(190, 48, 0.3, 4) * env(0.3, 0.06) * 1.4 + nz(0.3, 500, 6000) * env(0.3, 0.012) + metal((540, 910, 1480), 0.05, 0.3) * 0.5, 2.2)
put("powerdown", add(clunk, late(hum * 0.8, 0.02), late(nz(0.3, 1500, 9000) * env(0.3, 0.03) * (np.sin(2 * np.pi * 50 * t_(0.3)) > 0.3) * 0.4, 0.05)), 0.9)
n = int(1.5 * SR)
i = np.arange(n) / SR
f = 100 * (1 - 0.65 * np.exp(-i * 5))
hum = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) * g for k, g in ((1, 0.7), (2, 0.9), (3, 0.5), (4, 0.6), (6, 0.45), (8, 0.3), (12, 0.2))) * np.clip(i / 0.3, 0, 1) * np.exp(-np.clip(i - 0.3, 0, None) * 2.6)
put("powerup", add(clunk, late(clunk * 0.7, 0.12), late(clunk * 0.5, 0.21), hum * 0.7, *[late(nz(0.05, 3000, 12000) * env(0.05, 0.005) * rng.uniform(0.3, 0.7), rng.uniform(0.05, 0.6)) for _ in range(12)]), 0.92)


# steel: the edge through the air, then what it meets
def cut(f, d):
    ring = sum(np.sin(2 * np.pi * f * r * t_(0.5)) * env(0.5, d / r ** 0.6) * g for r, g in ((1, 0.5), (1.34, 0.42), (2.21, 0.34), (3.05, 0.25)))
    return add(whoosh(0.16, 2600, 9500, 1.2) * 0.9, late(nz(0.16, 1600, 14000) * env(0.16, 0.014) * 1.1 + sweep(240, 90, 0.16, 4) * env(0.16, 0.035) * 0.8, 0.012), ring * 0.45)


put("blade1", drive(cut(2480, 0.09), 1.5), 0.85)
put("blade2", drive(cut(2860, 0.08), 1.5), 0.85)
n = int(1.25 * SR)
i = np.arange(n) / SR
up = np.clip(i / 0.34, 0, 1)
scrape = svf(noise(n), 2200 + 5200 * up ** 1.6, 2.6, "band") * np.where(i < 0.36, up ** 0.7, np.exp(-(i - 0.36) * 26))
sing = sum(np.sin(2 * np.pi * 2093 * r * i + r) * g * np.where(i > 0.33, np.exp(-(i - 0.33) / d), 0) for r, g, d in ((1, 0.5, 0.34), (1.5, 0.3, 0.26), (2.38, 0.3, 0.20), (3.42, 0.2, 0.13)))
put("unsheathe", add(scrape * 1.1, sing * 0.9), 0.85)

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
