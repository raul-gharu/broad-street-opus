"""Effects sheet: impacts, dust, blood, muzzle flash, markers. Hard edges, few tones, no blending.

Each shape is drawn four times too large as flat tone indices, then majority-voted down like everything else.
"""
from __future__ import annotations

import json
import math
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/skills/generate2dsprite/scripts"))
import forge_hibit as hibit  # noqa: E402

OUT = ROOT / "public/assets/sprites"
S = 4
frames, ims = {}, []


def hx(*c):
    return [tuple(int(x[i:i + 2], 16) for i in (1, 3, 5)) for x in c]


def grid(w, h):
    y, x = np.mgrid[0:h * S, 0:w * S]
    return (x + 0.5) / S - w / 2, (y + 0.5) / S - h / 2


def put(name, idx, pal, px=None, py=None):
    small = hibit.mode_downsample_blocks(idx.astype(np.int32), S, len(pal), coverage=0.5)
    m = small >= 0
    if not m.any():
        small[small.shape[0] // 2, small.shape[1] // 2] = 0
        m = small >= 0
    h, w = small.shape
    im = np.zeros((h, w, 4), np.uint8)
    im[m, :3] = np.array(pal, np.uint8)[small[m]]
    im[m, 3] = 255
    ys, xs = np.where(m)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    ims.append(im[y0:y1, x0:x1])
    frames[name] = dict(w=int(x1 - x0), h=int(y1 - y0), px=int((w // 2 if px is None else px) - x0), py=int((h // 2 if py is None else py) - y0))


def star(x, y, r, spikes, inner, seed, stretch=1.0):
    """Jagged burst: distance limit that swings between inner and outer radius."""
    rng = np.random.default_rng(seed)
    a = np.arctan2(y, x * stretch)
    n = spikes
    k = (a / (2 * math.pi) + 0.5) * n
    i = np.floor(k).astype(int) % n
    f = k - np.floor(k)
    lens = rng.uniform(0.62, 1.0, n)
    lens[:: max(1, n // 4)] = 1.0
    peak = 1 - np.abs(f - 0.5) * 2
    lim = r * (inner + (lens[i] - inner) * peak ** 1.6)
    return np.hypot(x * stretch, y) < lim


def burst(name, w, h, n, rad, spikes, pal, seed, stretch=1.0, hole=0.45):
    X, Y = grid(w, h)
    for i in range(n):
        t = i / (n - 1)
        r = rad * (0.55 + 0.45 * math.sin(min(1, t * 1.9) * math.pi / 2))
        idx = np.full(X.shape, -1)
        idx[star(X, Y, r, spikes, 0.42, seed, stretch)] = 2
        idx[star(X, Y, r * 0.78, spikes, 0.44, seed, stretch)] = 1
        idx[star(X, Y, r * (0.55 if t < 0.5 else 0.40), spikes, 0.5, seed, stretch)] = 0
        # it empties from the middle and breaks into shards
        if t > hole:
            u = (t - hole) / (1 - hole)
            idx[np.hypot(X, Y) < r * (0.25 + 0.70 * u)] = -1
        put(f"{name}{i}", idx, pal)


def ring(name, w, h, n, r0, r1, pal, squash=1.0, thick=7):
    X, Y = grid(w, h)
    d = np.hypot(X, Y / squash)
    a = np.arctan2(Y / squash, X)
    for i in range(n):
        t = i / (n - 1)
        r = r0 + (r1 - r0) * (1 - (1 - t) ** 2.2)
        th = thick * (1 - t * 0.8)
        idx = np.full(X.shape, -1)
        idx[np.abs(d - r) < th] = 2
        idx[np.abs(d - r - th * 0.2) < th * 0.62] = 1
        idx[np.abs(d - r - th * 0.3) < th * 0.28] = 0
        if t > 0.45:
            idx[np.sin(a * 9 + i) > 1.35 - t * 1.25] = -1
        put(f"{name}{i}", idx, pal)


def puffs(name, w, h, n, pal, seed, count=6, rise=6, base=True):
    X, Y = grid(w, h)
    rng = np.random.default_rng(seed)
    c = [(rng.uniform(-0.6, 0.6), rng.uniform(0.0, 1.0), rng.uniform(0.6, 1.0)) for _ in range(count)]
    for i in range(n):
        t = i / (n - 1)
        idx = np.full(X.shape, -1)
        for tone, dx, dy, k in ((2, 0.7, 0.8, 1.0), (1, 0, 0, 0.92), (0, -0.8, -1.2, 0.60)):
            for cx, cy, r in c:
                x0 = cx * w * 0.5 * (0.45 + 0.55 * t)
                y0 = (h * 0.32 if base else 0) - cy * rise * (0.4 + t)
                rr = r * h * 0.26 * math.sin(min(1, 0.35 + t * 0.75) * math.pi) * k + (0.6 if t < 0.85 else 0)
                idx[np.hypot(X - x0 - dx, Y - y0 - dy) < rr] = tone
        put(f"{name}{i}", idx, pal)


def blood_spray(name, n, seed):
    X, Y = grid(60, 44)
    rng = np.random.default_rng(seed)
    dots = [(rng.uniform(0.25, 1.0), rng.uniform(-0.75, 0.55), rng.uniform(0.8, 2.6)) for _ in range(15)]
    pal = hx("#e0444c", "#b01c2c", "#6a0e1c")
    for i in range(n):
        t = i / (n - 1)
        idx = np.full(X.shape, -1)
        for sp, an, r in dots:
            d = sp * 25 * (1 - (1 - t) ** 2)
            cx, cy = -14 + math.cos(an) * d, math.sin(an) * d + 13 * t * t
            rr = r * (1.05 - 0.75 * t)
            lx = 1.7 if t < 0.6 else 1
            q = np.hypot((X - cx) / lx, Y - cy)
            idx[q < rr + 0.4] = 2
            idx[q < rr] = 1
            idx[np.hypot((X - cx + 0.5) / lx, Y - cy + 0.6) < rr * 0.45] = 0
        put(f"{name}{i}", idx, pal, 16, 22)


def decal(name, seed, w):
    h = 14
    X, Y = grid(w + 8, h + 4)
    rng = np.random.default_rng(seed)
    idx = np.full(X.shape, -1)
    f = np.zeros(X.shape)
    for _ in range(9):
        cx, cy, r = rng.normal(0, w * 0.19), rng.normal(0, h * 0.16), rng.uniform(1.2, w * 0.15)
        f = np.maximum(f, r - np.hypot(X - cx, (Y - cy) * 2.3) + 0.5 * np.sin(X * 1.3 + Y * 2 + seed))
    idx[f > 0] = 1
    idx[f > 1.6] = 0
    idx[(f > 0) & (np.roll(f, -5, 0) <= 0)] = 2
    put(name, idx, hx("#8a1424", "#6a0e1c", "#460914"))


def flash(name, seed, L):
    X, Y = grid(64, 40)
    X = X + 26
    rng = np.random.default_rng(seed)
    idx = np.full(X.shape, -1)
    for tone, k in ((2, 1.0), (1, 0.76), (0, 0.48)):
        cone = (X > -1) & (X < L * k) & (np.abs(Y) < (3.0 + 5.5 * np.sin(np.clip(X / (L * k), 0, 1) * math.pi)) * k)
        idx[cone] = tone
        for an in (-0.95, 0.95, -0.45, 0.45):
            c, s = math.cos(an + rng.uniform(-0.1, 0.1)), math.sin(an)
            u, v = X * c + Y * s, -X * s + Y * c
            ln = L * 0.62 * k
            idx[(u > 0) & (u < ln) & (np.abs(v) < 2.6 * k * (1 - u / ln))] = tone
    put(name, idx, hx("#fffdf0", "#ffdc6c", "#ff8a2c"), 6, 20)


def glint(name, n):
    X, Y = grid(30, 30)
    for i in range(n):
        t = i / (n - 1)
        r = 13 * math.sin(math.pi * (0.15 + 0.85 * t))
        a = 0.5 * t
        x, y = X * math.cos(a) - Y * math.sin(a), X * math.sin(a) + Y * math.cos(a)
        idx = np.full(X.shape, -1)
        for tone, k in ((2, 1.0), (1, 0.72), (0, 0.42)):
            q = np.abs(x) ** 0.55 + np.abs(y) ** 0.55
            idx[q < (max(0.5, r * k)) ** 0.55] = tone
        put(f"{name}{i}", idx, hx("#ffffff", "#ffe9a0", "#ff9c3c"))


def aura(n):
    """Tongues of light rising round the hero while Focus burns."""
    X, Y = grid(74, 116)
    Y = Y - 50
    for i in range(n):
        ph = i / n * 2 * math.pi
        idx = np.full(X.shape, -1)
        up = -Y / 100
        for tone, k in ((2, 1.0), (1, 0.80)):
            edge = 30 * k * (1 - np.clip(up, 0, 1) ** 1.7) + 4.2 * np.sin(up * 15 + ph) + 3.0 * np.sin(up * 26 - ph * 2)
            band = (np.abs(X) < edge) & (np.abs(X) > edge - (5.0 if tone == 2 else 2.4)) & (up > 0.0) & (up < 1.02 * k)
            idx[band] = tone
        put(f"aura{i}", idx, hx("#fffbe4", "#ffd75a", "#ff9430"), 37, 108)


def oval(name, w, h, cols, ringy=False, dash=0):
    X, Y = grid(w + 4, h + 4)
    q = np.hypot(X / (w / 2), Y / (h / 2))
    idx = np.full(X.shape, -1)
    if ringy:
        idx[(q < 1) & (q > 1 - 5.0 / h)] = 0
        idx[(q < 1 - 10 / h) & (q > 1 - 13 / h)] = 1
        if dash:
            a = np.arctan2(Y / h, X / w)
            idx[(q > 1 - 5.0 / h) & (np.sin(a * dash) > 0.55)] = -1
    else:
        idx[q < 1] = 0
        idx[q < 0.72] = min(1, len(cols) - 1)
    put(name, idx, cols)


def arrow():
    X, Y = grid(46, 34)
    idx = np.full(X.shape, -1)
    shaft = (X > -20) & (X < 2) & (np.abs(Y) < 6)
    head = (X >= 0) & (X < 20) & (np.abs(Y) < 14 - X * 0.7)
    a = shaft | head
    from scipy import ndimage
    idx[ndimage.binary_dilation(a, iterations=8)] = 3
    idx[a] = 1
    idx[a & (Y < -1)] = 0
    idx[a & (Y > 5)] = 2
    put("arrow", idx, hx("#fff6d8", "#ffcf4a", "#e07c1c", "#1a0e1c"))


def small():
    X, Y = grid(8, 8)
    for i in range(4):
        a = i * math.pi / 4
        x, y = X * math.cos(a) + Y * math.sin(a), -X * math.sin(a) + Y * math.cos(a)
        idx = np.full(X.shape, -1)
        idx[(np.abs(x) < 2.6) & (np.abs(y) < 1.1)] = 1
        idx[(np.abs(x) < 2.2) & (y < -0.1) & (y > -0.9)] = 0
        put(f"casing{i}", idx, hx("#fff0a8", "#d89a2c"))
    for n, pal, r in (("spark", hx("#ffffff", "#ffd45c"), 1.4), ("mote", hx("#ffe9a8"), 0.7), ("mote2", hx("#ffd27a"), 1.1), ("neon", hx("#ffffff"), 1.0)):
        idx = np.full(X.shape, -1)
        q = np.abs(X - 0.5) + np.abs(Y - 0.5)
        idx[q < r * 1.5] = len(pal) - 1
        idx[q < r * 0.8] = 0
        put(n, idx, pal)
    for i, pal in enumerate((hx("#f0a840", "#b8641c"), hx("#d8742c", "#94401a"), hx("#7c9c34", "#4c6c20"))):
        for j in range(3):
            a = 0.5 + j * 0.9
            x, y = X * math.cos(a) + Y * math.sin(a), -X * math.sin(a) + Y * math.cos(a)
            idx = np.full(X.shape, -1)
            q = np.hypot(x / 3.2, y / (1.7 - 0.5 * j))
            idx[q < 1] = 1
            idx[(q < 1) & (y < 0)] = 0
            put(f"leaf{i}{j}", idx, pal)
    for i, k in enumerate((("#b06a38", "#6e3a1e"), ("#d8a868", "#8f6238"), ("#a8b4c4", "#5c687c"), ("#7ec4e0", "#2c6a94"), ("#e8504a", "#8c1a22"))):
        for j in range(3):
            a = 0.3 + j * 1.1
            x, y = X * math.cos(a) + Y * math.sin(a), -X * math.sin(a) + Y * math.cos(a)
            idx = np.full(X.shape, -1)
            idx[(np.abs(x) < 3.2 - j * 0.6) & (np.abs(y) < 1.4)] = 1
            idx[(np.abs(x) < 2.8 - j * 0.6) & (np.abs(y + 0.5) < 0.6)] = 0
            put(f"chip{i}{j}", idx, hx(*k))
    for i in range(3):
        X2, Y2 = grid(14, 8)
        idx = np.full(X2.shape, -1)
        q = np.hypot(X2 / (2.2 + i * 1.7), Y2 / (0.9 + i * 0.6))
        idx[(q < 1) & (q > 0.55)] = 0
        put(f"splash{i}", idx, hx("#c8dcff"))
    X3, Y3 = grid(6, 14)
    idx = np.full(X3.shape, -1)
    idx[np.abs(X3 + Y3 * 0.24) < 0.5] = 0
    put("rain", idx, hx("#a8c0f0"))


GOLD = hx("#ffffff", "#ffe07a", "#ff9a34")
burst("hitl", 44, 44, 5, 17, 9, hx("#ffffff", "#fff0b8", "#ffc05c"), 3)
burst("hith", 76, 76, 6, 31, 12, GOLD, 5)
burst("hitc", 124, 124, 7, 54, 14, hx("#fffbe0", "#ffcf3c", "#c81e34"), 9)
burst("hurt", 60, 60, 5, 24, 10, hx("#ffffff", "#ff9c8c", "#c42633"), 11)
burst("block", 60, 60, 5, 25, 8, hx("#ffffff", "#a8ecff", "#2c9cdc"), 13)
ring("wave", 200, 84, 7, 18, 94, hx("#fff8e0", "#f0c890", "#9c7458"), 0.40, 8)
ring("surge", 210, 120, 8, 12, 98, hx("#ffffff", "#ffe07a", "#ff8a2c"), 0.55, 11)
ring("ping", 60, 60, 6, 6, 26, hx("#ffffff", "#ffe9a0", "#ff9c3c"), 1.0, 4)
puffs("dust", 44, 26, 6, hx("#f4e4cc", "#c8b094", "#8c7868"), 21)
puffs("puff", 24, 18, 5, hx("#f4e4cc", "#c8b094", "#8c7868"), 5, 4, 4)
puffs("smoke", 28, 30, 6, hx("#d8d4e0", "#9c98ac", "#64607a"), 9, 5, 12)
puffs("spray", 44, 26, 6, hx("#e8f4ff", "#9cc0ec", "#5478b4"), 25)
for k in range(2):
    blood_spray("gore" if k == 0 else "gorb", 5, 31 + k)
for k, w in enumerate((18, 24, 30, 36, 14, 42)):
    decal(f"stain{k}", 40 + k, w)
flash("muzzle0", 1, 34)
flash("muzzle1", 2, 26)
flash("muzzle2", 3, 14)
glint("glint", 7)
aura(6)
oval("shadow", 40, 11, hx("#000000"))
oval("shadowb", 64, 16, hx("#000000"))
oval("shadows", 26, 8, hx("#000000"))
oval("mark", 148, 60, hx("#ff5a4a", "#ffb84a"), True, 14)
oval("marks", 108, 44, hx("#ff5a4a", "#ffb84a"), True, 12)
arrow()
small()

sys.path.insert(0, str(ROOT / "tools/sprites"))


def pack(sizes, width, pad=2):
    order = sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0]))
    x = y = pad
    shelf = 0
    pos = [None] * len(sizes)
    for i in order:
        w, h = sizes[i]
        if x + w + pad > width:
            x, y, shelf = pad, y + shelf + pad, 0
        pos[i] = (x, y)
        x += w + pad
        shelf = max(shelf, h)
    return pos, y + shelf + pad


pos, H = pack([(i.shape[1], i.shape[0]) for i in ims], 1024)
sheet = np.zeros((H, 1024, 4), np.uint8)
for (n, m), im, (x, y) in zip(frames.items(), ims, pos):
    sheet[y:y + im.shape[0], x:x + im.shape[1]] = im
    m["x"], m["y"] = x, y
Image.fromarray(sheet, "RGBA").save(OUT / "fx.png", optimize=True)
(OUT / "fx.json").write_text(json.dumps(dict(name="fx", frames=frames), separators=(",", ":")))
print("fx", len(ims), sheet.shape)
