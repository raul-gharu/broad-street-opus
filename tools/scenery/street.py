"""Street furniture and ground, drawn directly at pixel scale with small fixed palettes.

Floors are 960 px tiles that wrap; everything else is a single piece the stage data can place or repeat.
"""
from __future__ import annotations

import math
import pathlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "public/assets/scenery"
W = 960
H = 128  # screen y 232..360


def hx(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def cols(*c):
    return np.array([hx(x) for x in c], np.uint8)


def noise(w, h, sx, sy, seed):
    r = np.random.default_rng(seed).random((h, w))
    n = ndimage.gaussian_filter(r, (sy, sx), mode=("nearest", "wrap"))
    lo, hi = np.percentile(n, (1, 99))
    return np.clip((n - lo) / (hi - lo), 0, 1)


def save(level, name, rgb, a=None):
    d = OUT / level
    d.mkdir(parents=True, exist_ok=True)
    if a is not None:
        rgb = np.dstack([rgb, np.where(a, 255, 0).astype(np.uint8)])
    im = Image.fromarray(rgb.astype(np.uint8), "RGBA" if rgb.shape[2] == 4 else "RGB")
    im.save(d / f"{name}.png", optimize=True)
    print(f"{level}/{name} {im.size[0]}x{im.size[1]}")


def canvas(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    return im, d


def put(level, name, im):
    d = OUT / level
    d.mkdir(parents=True, exist_ok=True)
    im.save(d / f"{name}.png", optimize=True)
    print(f"{level}/{name} {im.size[0]}x{im.size[1]}")


def rows(y0, y1, n, grow):
    """Row edges that widen towards the viewer."""
    k = np.cumsum([grow ** i for i in range(n)])
    return [round(y0 + (y1 - y0) * v / k[-1]) for v in [0, *k]]


def slabs(idx, y0, y1, n, grow, width, skew, rng, tones, joint, light=None):
    """Paving in perspective rows: joints lean with the view, each slab gets its own flat tone."""
    e = rows(y0, y1, n, grow)
    X = np.arange(W)
    for r in range(n):
        a, b = e[r], e[r + 1]
        off = (r % 2) * width // 2
        cnt = W // width
        pick = rng.choice(tones, cnt)
        for y in range(a, b):
            u = (X + off + (y - y0) * skew) % W
            idx[y] = pick[(u // width).astype(int) % cnt]
            idx[y, (u % width) < 1] = joint
            if light is not None and y > a:
                idx[y, ((u % width) >= 1) & ((u % width) < 2)] = light
        idx[a] = joint
        if light is not None and a + 1 < b:
            m = idx[a + 1] != joint
            idx[a + 1][m] = light
    return e


# ================================================================ Handsworth Park
def park():
    L = "park"
    P = cols("#3a2c3c", "#4a3946", "#58454c", "#685250", "#7c6054", "#94705a", "#b8875c", "#e0ab68", "#1c3a38", "#28503e", "#3c6c42", "#6a8c42", "#b0a04a", "#c9a06a", "#a07c58", "#e8c88c")
    rng = np.random.default_rng(3)
    idx = np.full((H, W), 2, int)
    n1, n2, g = noise(W, H, 34, 7, 1), noise(W, H, 5, 1.6, 2), rng.random((H, W))
    idx[n1 > 0.62] = 3
    idx[n1 < 0.34] = 1
    idx[(n2 > 0.84)] = 3
    idx[(n2 < 0.13)] = 1
    idx[(g > 0.990)] = 4
    idx[(g < 0.008)] = 0
    # low sun: long bars of light lying across the path between tree shadows
    X, Y = np.meshgrid(np.arange(W), np.arange(H))
    s = (X + Y * 2.1) % 480
    wob = 5 * np.sin(Y * 0.31) + 4 * np.sin(Y * 0.13 + 1) + 7 * (n2 - 0.5)
    lit = (((s + wob) > 40) & ((s + wob) < 128)) | (((s + wob) > 236) & ((s + wob) < 288)) | (((s + wob) > 372) & ((s + wob) < 398))
    dap = noise(W, H, 7, 2.4, 9) > 0.30
    sun = lit & dap & (Y > 9) & (Y < 110)
    idx[sun] = np.minimum(idx[sun] + 2, 5)
    idx[sun & (g > 0.985)] = 6
    # stone edging at the back, and the front kerb
    for y0, y1 in ((3, 8), (110, 116)):
        idx[y0:y1] = 14
        idx[y0] = 13
        idx[y1 - 1] = 0
        for x in range(0, W, 48):
            idx[y0:y1, x] = 0
        idx[y0, ::7] = 15
    idx[8] = 0
    idx[9] = 1
    # grass at the front with a blade edge and a few daisies
    top = 117 + np.round(2.2 * np.sin(np.arange(W) * 0.9) + rng.uniform(-1.6, 1.6, W)).astype(int)
    for x in range(W):
        idx[top[x]:, x] = 9
        idx[top[x], x] = 11 if (x // 3) % 4 else 12
    n3 = noise(W, H, 3, 1.2, 12)
    gr = np.arange(H)[:, None] > top[None]
    idx[gr & (n3 > 0.66)] = 10
    idx[gr & (n3 < 0.28)] = 8
    for _ in range(70):
        x, y = rng.integers(2, W - 2), rng.integers(120, 127)
        idx[y, x] = 15
    idx[:3] = 9
    idx[:3][n3[:3] > 0.6] = 11
    save(L, "floor", P[idx])

    # lawn that runs back from the path to the lake
    G = cols("#1c3a38", "#28503e", "#38663e", "#527c3e", "#7c9440", "#b8a848", "#ecc860")
    h = 44
    Y = np.arange(h)[:, None] * np.ones((1, W))
    n = noise(W, h, 22, 2.4, 21)
    f = noise(W, h, 2.2, 0.9, 22)
    v = 1.4 + n * 2.6 + (f - 0.5) * 1.1 - (Y / h) * 0.7
    lawn = np.clip(np.round(v), 0, 5).astype(int)
    s = (np.arange(W)[None] + Y * 5) % 480
    lawn[(s > 60) & (s < 150) & (f > 0.35)] += 1
    lawn = np.clip(lawn, 0, 6)
    lawn[0] = 5
    save(L, "lawn", G[lawn])

    # water: flat bands with broken glints, wraps for scrolling
    A = cols("#23424e", "#2e5660", "#4c6e6c", "#8c7c66", "#cf9258", "#f4bc68", "#ffe4a0")
    h = 34
    Y = np.arange(h)[:, None] * np.ones((1, W))
    q = noise(W, h, 16, 0.8, 31)
    r = noise(W, h, 5, 0.6, 32)
    wv = np.clip(np.round(4.6 - Y / h * 3.4 + (q - 0.5) * 3.2), 0, 5).astype(int)
    wv[(r > 0.86) & (Y < h * 0.75)] = 6
    wv[(r < 0.12)] = np.maximum(wv[r < 0.12] - 1, 0)
    save(L, "water", A[wv])

    # dark-green cast-iron railings, one 96 px bay
    im, d = canvas(96, 50)
    gd, gm, gl, au = hx("#08231f"), hx("#0f3f34"), hx("#1f6a50"), hx("#d8a23c")
    for x in range(4, 96, 8):
        d.line([(x, 7), (x, 48)], fill=gm)
        d.line([(x + 1, 7), (x + 1, 48)], fill=gd)
        d.point((x, 5), fill=au)
        d.line([(x - 1, 6), (x + 1, 6)], fill=gl)
        d.point((x, 4), fill=gl)
    for y in (11, 42):
        d.line([(0, y), (95, y)], fill=gl)
        d.line([(0, y + 1), (95, y + 1)], fill=gm)
        d.line([(0, y + 2), (95, y + 2)], fill=gd)
    for x in range(0, 96, 16):
        d.arc([x + 4, 13, x + 12, 21], 0, 360, fill=gm)
    d.rectangle([44, 3, 49, 49], fill=gm)
    d.line([(44, 3), (44, 49)], fill=gd)
    d.line([(49, 3), (49, 49)], fill=gl)
    d.ellipse([43, -3, 50, 4], fill=au)
    d.line([(44, 3), (46, 4)], fill=hx("#8a5a14"))
    put(L, "railing", im)

    # Victorian lamp post
    im, d = canvas(34, 172)
    d.rectangle([14, 40, 19, 160], fill=gm)
    d.line([(14, 40), (14, 160)], fill=gd)
    d.line([(19, 40), (19, 160)], fill=gl)
    for y, w in ((158, 12), (152, 10), (120, 8), (60, 8), (44, 9)):
        d.rectangle([17 - w // 2, y, 16 + w // 2, y + 3], fill=gm)
        d.line([(17 - w // 2, y), (16 + w // 2, y)], fill=au if y in (120, 60) else gl)
    d.rectangle([8, 161, 25, 171], fill=gm)
    d.line([(8, 161), (25, 161)], fill=gl)
    d.line([(8, 161), (8, 171)], fill=gd)
    d.line([(6, 52), (27, 52)], fill=gm)
    d.line([(6, 53), (27, 53)], fill=gd)
    d.polygon([(8, 14), (25, 14), (21, 38), (12, 38)], fill=hx("#ffdf8c"))
    d.polygon([(8, 14), (13, 14), (14, 38), (12, 38)], fill=hx("#e8a848"))
    d.rectangle([16, 18, 17, 34], fill=hx("#fffbe6"))
    d.line([(8, 14), (12, 38)], fill=gd)
    d.line([(25, 14), (21, 38)], fill=gm)
    d.rectangle([11, 38, 22, 41], fill=gm)
    d.polygon([(6, 14), (27, 14), (20, 5), (13, 5)], fill=gm)
    d.line([(6, 14), (27, 14)], fill=gd)
    d.line([(13, 5), (20, 5)], fill=gl)
    d.rectangle([16, 1, 17, 5], fill=au)
    put(L, "lamp", im)

    # clipped hedge, 160 px, wraps
    w, h = 160, 34
    r = np.random.default_rng(8)
    b = ndimage.gaussian_filter(r.random((h, w)), (1.3, 1.7), mode=("nearest", "wrap"))
    b = (b - b.min()) / (b.max() - b.min())
    C = cols("#122e2c", "#1c443a", "#2c5e3e", "#46783c", "#7c9240", "#c8ac4c")
    Y = np.arange(h)[:, None] * np.ones((1, w))
    t = np.clip(np.round(3.9 - Y / h * 3.4 + (b - 0.5) * 2.6), 0, 5).astype(int)
    edge = (3 + 2.4 * np.sin(np.arange(w) * 2 * math.pi / 40) + 1.6 * np.sin(np.arange(w) * 2 * math.pi / 16)).round().astype(int)
    save(L, "hedge", C[t], Y >= edge[None])

    # foreground foliage, near black, hangs into the top corners
    w, h = 260, 92
    X, Y = np.meshgrid(np.arange(w), np.arange(h))
    m = np.zeros((h, w), bool)
    r = np.random.default_rng(15)
    for _ in range(190):
        cx = r.uniform(0, w)
        cy = r.uniform(-8, 60 * (1 - abs(cx / w - 0.42) * 1.2))
        a = r.uniform(-0.9, 0.9) + 1.2
        u, v = (X - cx) * math.cos(a) + (Y - cy) * math.sin(a), -(X - cx) * math.sin(a) + (Y - cy) * math.cos(a)
        m |= (u / 9) ** 2 + (v / 3.4) ** 2 < 1
    m[:4] |= X[:4] > 6
    F = np.where((m & ~np.roll(m, 1, 0))[..., None], cols("#4c4a34")[0], cols("#16262c")[0])
    save(L, "leaves", F, m)


# ================================================================ The Bullring
def bullring():
    L = "bullring"
    P = cols("#141a3c", "#1c2450", "#242e62", "#2e3a76", "#3a4a8c", "#4c62ac", "#6c88d0", "#a4bcf0", "#e4eeff", "#c89058", "#f4c47c", "#8890a8", "#c4ccdc", "#5a5478")
    rng = np.random.default_rng(5)
    idx = np.full((H, W), 2, int)
    slabs(idx, 6, 112, 8, 1.24, 80, -0.62, rng, [2, 2, 3, 3, 1], 0, 4)
    X, Y = np.meshgrid(np.arange(W), np.arange(H))
    # standing water: flat glossy sheets with a bright rim, thinner towards the back
    q = noise(W, H, 40, 4.4, 7) + 0.10 * np.sin(X * 2 * math.pi / 240)
    wet = (q > 0.66) & (Y > 10) & (Y < 108)
    idx[wet] = np.clip(idx[wet] + 1, 3, 4)
    idx[wet & (noise(W, H, 14, 0.7, 8) > 0.72)] = 5
    idx[wet & ~np.roll(wet, 1, 0)] = 6
    idx[wet & ~np.roll(wet, -1, 0)] = 1
    st = noise(W, H, 9, 0.6, 11)
    idx[wet & (st > 0.90)] = 7
    # steel drainage channel and granite kerb
    idx[2:6] = 11
    idx[2] = 12
    idx[5] = 0
    idx[3:5, ::6] = 0
    idx[0:2] = 13
    idx[112:117] = 11
    idx[112] = 12
    idx[116] = 0
    for x in range(0, W, 60):
        idx[112:117, x] = 0
    # tactile paving along the front edge
    idx[117:] = 9
    for y in range(119, 128, 4):
        for x in range(2 + (y % 8 > 3) * 3, W, 6):
            idx[y:y + 2, x:x + 3] = 10
    idx[117] = 10
    idx[127] = 0
    save(L, "floor", P[idx])

    # low plinth wall with uplights, 120 px bay
    im, d = canvas(120, 30)
    st = [hx(c) for c in ("#3a3054", "#66527a", "#a07c70", "#d0a47c", "#f4d09c")]
    d.rectangle([0, 6, 119, 29], fill=st[2])
    d.rectangle([0, 0, 119, 5], fill=st[3])
    d.line([(0, 0), (119, 0)], fill=st[4])
    d.line([(0, 6), (119, 6)], fill=st[0])
    for x in range(0, 120, 40):
        d.line([(x, 6), (x, 29)], fill=st[1])
        d.polygon([(x + 12, 29), (x + 28, 29), (x + 24, 10), (x + 16, 10)], fill=st[3])
        d.polygon([(x + 15, 29), (x + 25, 29), (x + 22, 17), (x + 18, 17)], fill=st[4])
    d.line([(0, 29), (119, 29)], fill=st[0])
    put(L, "plinth", im)

    # glass balustrade, 96 px bay
    im, d = canvas(96, 46)
    gl = (108, 148, 224)
    for x in (0, 48):
        d.rectangle([x + 4, 8, x + 44, 42], fill=(*gl, 72))
        d.polygon([(x + 10, 42), (x + 20, 8), (x + 26, 8), (x + 16, 42)], fill=(190, 216, 255, 104))
        d.rectangle([x, 5, x + 2, 45], fill=hx("#8c98b4"))
        d.line([(x, 5), (x, 45)], fill=hx("#dce6f6"))
    d.rectangle([0, 3, 95, 5], fill=hx("#b4c0d8"))
    d.line([(0, 3), (95, 3)], fill=hx("#f4f8ff"))
    d.line([(0, 5), (95, 5)], fill=hx("#4c5a80"))
    put(L, "glassrail", im)

    # slim city lamp with twin heads
    im, d = canvas(64, 186)
    a, b, c = hx("#2c3658"), hx("#5a6a94"), hx("#b8c8e8")
    d.rectangle([30, 12, 34, 180], fill=b)
    d.line([(30, 12), (30, 180)], fill=c)
    d.line([(34, 12), (34, 180)], fill=a)
    d.rectangle([27, 176, 37, 185], fill=b)
    d.line([(27, 176), (37, 176)], fill=c)
    for s in (-1, 1):
        d.line([(32, 14), (32 + 24 * s, 8)], fill=b, width=2)
        x = 32 + 22 * s
        d.rectangle([x - 8, 6, x + 8, 9], fill=a)
        d.rectangle([x - 7, 10, x + 7, 11], fill=hx("#fff4d0"))
    put(L, "lamp", im)

    # canvas market stall with striped awning
    im, d = canvas(132, 96)
    for i in range(12):
        x = 4 + i * 10
        c1, c2 = (hx("#e8e4f0"), hx("#a8a8c8")) if i % 2 else (hx("#c02c54"), hx("#7c1c48"))
        d.polygon([(x + 6, 8), (x + 16, 8), (x + 10, 32), (x, 32)], fill=c1)
        d.rectangle([x, 32, x + 9, 37], fill=c2)
        d.point((x + 4, 38), fill=c2)
    d.line([(10, 8), (130, 8)], fill=hx("#fff4e0"))
    for x in (8, 118):
        d.rectangle([x, 36, x + 3, 94], fill=hx("#4a4a74"))
        d.line([(x, 36), (x, 94)], fill=hx("#8088b8"))
    d.rectangle([4, 62, 126, 94], fill=hx("#4c3450"))
    d.rectangle([4, 62, 126, 66], fill=hx("#a87858"))
    d.line([(4, 62), (126, 62)], fill=hx("#e4b07c"))
    r = np.random.default_rng(2)
    for x in range(10, 122, 5):
        c3 = [hx("#e8742c"), hx("#88a82c"), hx("#d43c3c"), hx("#f0c040"), hx("#8c4c9c")][(x // 22) % 5]
        y = 58 + int(r.integers(0, 3))
        d.ellipse([x, y - 3, x + 5, y + 3], fill=c3)
        d.point((x + 1, y - 1), fill=hx("#fff0c8"))
    d.rectangle([14, 44, 116, 46], fill=hx("#ffdf90"))
    put(L, "stall", im)

    # planter with clipped shrub
    im, d = canvas(48, 58)
    r = np.random.default_rng(6)
    m = np.zeros((58, 48), bool)
    X, Y = np.meshgrid(np.arange(48), np.arange(58))
    m |= np.hypot((X - 24) / 1.0, (Y - 20) / 1.0) < 17 + 1.6 * np.sin(np.arctan2(Y - 20, X - 24) * 11)
    b = ndimage.gaussian_filter(r.random((58, 48)), 1.4)
    b = (b - b.min()) / (b.max() - b.min())
    t = np.clip(np.round(2.6 - (Y - 6) / 30 * 2.2 - (X - 24) / 40 + (b - 0.5) * 2.4), 0, 3).astype(int)
    px = np.array(im)
    G = cols("#122c44", "#1c4a58", "#2e7070", "#58a498")
    px[m, :3] = G[t[m]]
    px[m, 3] = 255
    im = Image.fromarray(px, "RGBA")
    d = ImageDraw.Draw(im)
    d.polygon([(7, 36), (41, 36), (37, 57), (11, 57)], fill=st[2])
    d.polygon([(7, 36), (16, 36), (17, 57), (11, 57)], fill=st[3])
    d.rectangle([5, 34, 43, 37], fill=st[3])
    d.line([(5, 34), (43, 34)], fill=st[4])
    put(L, "planter", im)


# ================================================================ Digbeth
def bricks(w, h, seed, tones, mortar, course=5, length=12, arches=False):
    r = np.random.default_rng(seed)
    idx = np.zeros((h, w), int)
    for y in range(h):
        row = y // course
        off = (row % 2) * length // 2
        cnt = w // length
        rr = np.random.default_rng(seed * 1000 + row)
        pick = rr.choice(tones, cnt)
        u = (np.arange(w) + off) % w
        idx[y] = pick[u // length]
        idx[y, u % length == 0] = mortar
        if y % course == 0:
            idx[y] = mortar
    return idx


def digbeth():
    L = "digbeth"
    P = cols("#0a0c1e", "#11142c", "#181c3a", "#20264a", "#2a325c", "#364272", "#54649c", "#ff9c40", "#ffc874", "#e8347c", "#2cc8e4", "#e8d024", "#b89a18", "#26202e", "#3a2c34", "#c8d0e8")
    rng = np.random.default_rng(7)
    idx = np.full((H, W), 2, int)
    X, Y = np.meshgrid(np.arange(W), np.arange(H))
    # blue-brick setts along the back, then wet tarmac
    slabs(idx, 0, 22, 4, 1.18, 16, -0.5, rng, [3, 4, 3, 2], 0, 5)
    t = np.full((H, W), 2, int)
    a, g = noise(W, H, 26, 5, 41), rng.random((H, W))
    t[a > 0.64] = 3
    t[a < 0.32] = 1
    t[g > 0.985] = 4
    t[g < 0.012] = 1
    idx[23:] = t[23:]
    idx[22] = 0
    idx[23] = 4
    # tar seams and a trench repair
    seam = np.abs(Y - 62 - 3 * np.sin(X * 2 * math.pi / 320)) < 1
    idx[seam] = 1
    box = (X > 600) & (X < 742) & (Y > 40) & (Y < 82)
    idx[box] = np.maximum(idx[box] - 1, 1)
    for y in (40, 82):
        idx[y, 600:743] = 0
    idx[40:83, 600] = idx[40:83, 742] = 0
    # puddles hold the neon: long flat smears in the mural colours
    q = noise(W, H, 46, 4.2, 17)
    wet = (q > 0.63) & (Y > 26) & (Y < 106)
    idx[wet] = 4
    st = noise(W, H, 12, 0.7, 18)
    idx[wet & (st > 0.60)] = 5
    idx[wet & (st > 0.80)] = 6
    hue = (np.sin(X * 2 * math.pi / 320 + 0.5) + np.sin(X * 2 * math.pi / 192 + 2))
    s2 = noise(W, H, 16, 0.55, 19)
    idx[wet & (s2 > 0.74) & (hue > 0.7)] = 9
    idx[wet & (s2 > 0.74) & (hue < -0.7)] = 10
    idx[wet & (s2 > 0.80) & (np.abs(hue) < 0.35)] = 7
    idx[wet & ~np.roll(wet, 1, 0)] = 6
    idx[wet & ~np.roll(wet, -1, 0)] = 0
    # double yellow lines, worn
    wear = noise(W, H, 5, 1.0, 23)
    for y in (99, 105):
        for k in range(3):
            m = wear[y + k] > 0.24
            idx[y + k, m] = 11 if k == 0 else 12
    # kerb and gutter
    idx[110] = 0
    idx[111:117] = 5
    idx[111] = 6
    idx[116] = 1
    for x in range(0, W, 72):
        idx[111:117, x] = 0
    slabs(idx, 117, 128, 2, 1.3, 48, -0.5, rng, [3, 4, 3], 1, 5)
    # iron covers and a drain
    for cx, cy in ((300, 74), (848, 52)):
        e = ((X - cx) / 25) ** 2 + ((Y - cy) / 7.5) ** 2
        idx[e < 1] = 3
        idx[(e < 1) & (e > 0.74)] = 0
        idx[(e < 0.74) & ((X + Y * 2) % 7 < 2)] = 1
        idx[(e < 1) & (e > 0.92) & (Y < cy)] = 5
    idx[107:110, 470:500] = 0
    idx[107:110, 472:500:4] = 4
    save(L, "floor", P[idx])

    # brick wall, 192 px bay, wraps; blue below, burnt red above, soot between
    B = cols("#0e1230", "#161c42", "#1e2856", "#2a386c", "#2c1420", "#4a1c26", "#6c2828", "#8c3a2c", "#b0522e", "#e87c30", "#0a0a1c")
    w, h = 192, 150
    lo = bricks(w, h, 3, [1, 2, 2, 3, 1], 0)
    up = bricks(w, h, 4, [5, 6, 6, 7, 5], 4)
    Y = np.arange(h)[:, None] * np.ones((1, w))
    X = np.arange(w)[None] * np.ones((h, 1))
    wall = np.where(Y < 92, up, lo)
    wall[88:92] = 3
    wall[88] = 5 + 3
    wall[91] = 10
    wall[:7] = np.where((np.arange(w) % 24 == 0)[None], 4, 7)
    wall[0] = 8
    wall[6] = 4
    # sodium light washing down from a lamp in the middle of the bay
    glow = np.hypot((X - 96) / 58, (Y - 30) / 84)
    warm = (glow < 1) & (Y < 88) & (Y > 7)
    wall[warm & (wall == 6)] = 7
    wall[warm & (wall == 5)] = 6
    wall[(glow < 0.6) & warm & (wall == 7)] = 8
    wall[(glow < 0.30) & warm & (wall == 8)] = 9
    grime = noise(w, h, 9, 14, 51) > 0.80
    wall[grime & (Y > 20) & (Y < 88)] = 5
    wall[-4:] = 10
    save(L, "wall", B[wall])

    # corrugated hoarding, 128 px, with spray tags that spell nothing
    im, d = canvas(128, 84)
    for x in range(128):
        k = [0, 1, 2, 3, 2, 1][x % 6]
        d.line([(x, 4), (x, 83)], fill=[hx("#1a2444"), hx("#24325a"), hx("#324674"), hx("#465e92")][k])
    d.rectangle([0, 0, 127, 4], fill=hx("#5a72a8"))
    d.line([(0, 0), (127, 0)], fill=hx("#90a8dc"))
    d.line([(0, 48), (127, 48)], fill=hx("#141c38"))
    r = np.random.default_rng(9)
    for c, x0, y0 in ((hx("#f03c90"), 12, 30), (hx("#28d0e8"), 58, 58), (hx("#f0dc28"), 92, 26)):
        pts = [(x0, y0)]
        for i in range(7):
            pts.append((x0 + i * 5 + 3, y0 + int(r.integers(-13, 13))))
        d.line(pts, fill=c, width=3, joint="curve")
        d.line([(x, y - 1) for x, y in pts], fill=(255, 255, 255, 255) if c[0] == 240 and c[1] > 200 else tuple(min(255, v + 50) for v in c), width=1)
        for i in (2, 5):
            d.line([pts[i], (pts[i][0], pts[i][1] + int(r.integers(6, 16)))], fill=c)
    put(L, "hoarding", im)

    # sodium street lamp
    im, d = canvas(76, 196)
    a, b, c = hx("#10142c"), hx("#2c3862"), hx("#5c70a8")
    d.rectangle([12, 20, 17, 190], fill=b)
    d.line([(12, 20), (12, 190)], fill=a)
    d.line([(17, 20), (17, 190)], fill=c)
    d.rectangle([9, 140, 20, 195], fill=b)
    d.line([(20, 140), (20, 195)], fill=c)
    d.line([(9, 140), (20, 140)], fill=c)
    d.arc([12, 6, 62, 46], 180, 285, fill=b, width=4)
    d.arc([13, 6, 62, 46], 180, 285, fill=c, width=1)
    d.rectangle([40, 4, 70, 10], fill=b)
    d.line([(40, 4), (70, 4)], fill=c)
    d.rectangle([43, 11, 69, 13], fill=hx("#ffce6c"))
    d.rectangle([48, 11, 64, 12], fill=hx("#fff6d8"))
    put(L, "lamp", im)

    # commuter train: dark body, lit windows, 3 cars, wraps nowhere
    cw, h = 168, 40
    im, d = canvas(cw * 3 + 8, h)
    for i in range(3):
        x = 4 + i * cw
        d.rectangle([x, 4, x + cw - 5, 32], fill=hx("#161c3c"))
        d.rectangle([x + 2, 2, x + cw - 7, 5], fill=hx("#2c3862"))
        d.line([(x + 2, 2), (x + cw - 7, 2)], fill=hx("#5468a4"))
        d.rectangle([x, 24, x + cw - 5, 27], fill=hx("#c43c2c"))
        for k in range(11):
            wx = x + 8 + k * 14
            door = k in (3, 7)
            d.rectangle([wx, 9, wx + (7 if door else 10), 26 if door else 19], fill=hx("#ffcf74") if (k * 7 + i) % 5 else hx("#ffe9b0"))
            d.line([(wx, 9), (wx + (7 if door else 10), 9)], fill=hx("#fff6d8"))
            if not door and (k + i) % 3 == 0:
                d.rectangle([wx + 3, 13, wx + 6, 19], fill=hx("#5c3c34"))
        d.rectangle([x + 10, 33, x + 42, 37], fill=hx("#0a0c1c"))
        d.rectangle([x + cw - 48, 33, x + cw - 16, 37], fill=hx("#0a0c1c"))
        for k in (14, 32, cw - 44, cw - 26):
            d.ellipse([x + k, 32, x + k + 7, 39], fill=hx("#242c4c"))
    d.rectangle([cw * 3 - 4, 12, cw * 3 - 2, 16], fill=hx("#ffffff"))
    put(L, "train", im)

    # steam vent and pipes to break up the wall
    im, d = canvas(40, 150)
    for x, c1, c2, c3 in ((6, "#101630", "#26345c", "#4c6498"), (22, "#2a1018", "#5c2424", "#a04c34")):
        d.rectangle([x, 0, x + 8, 149], fill=hx(c2))
        d.line([(x, 0), (x, 149)], fill=hx(c1))
        d.line([(x + 6, 0), (x + 6, 149)], fill=hx(c3))
        for y in (24, 78, 130):
            d.rectangle([x - 2, y, x + 10, y + 4], fill=hx(c2))
            d.line([(x - 2, y), (x + 10, y)], fill=hx(c3))
    put(L, "pipes", im)


if __name__ == "__main__":
    park()
    bullring()
    digbeth()
