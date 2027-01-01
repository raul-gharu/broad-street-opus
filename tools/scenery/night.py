"""Ground, street furniture and shop signs for the three late stages: Erdington, Ladypool Road and Broad Street.

Same rules as street.py: small fixed palettes, whole pixels, floors that wrap at 960 px.
"""
from __future__ import annotations

import math
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

from street import H, ROOT, W, bricks, canvas, cols, hx, noise, put, save, slabs


def grid(w=W, h=H):
    return np.meshgrid(np.arange(w), np.arange(h))


def puddles(idx, seed, level, edge, rim, glints, hue_periods, y0=26, y1=106, size=46):
    """Standing water with long flat smears of coloured light. `glints` is a list of palette indexes, used in turn along the road."""
    X, Y = grid()
    q = noise(W, H, size, 4.2, seed)
    wet = (q > edge) & (Y > y0) & (Y < y1)
    idx[wet] = level
    st = noise(W, H, 12, 0.7, seed + 1)
    idx[wet & (st > 0.62)] = level + 1
    hue = np.sin(X * 2 * math.pi / hue_periods[0] + 0.5) + np.sin(X * 2 * math.pi / hue_periods[1] + 2)
    band = np.clip(((hue + 2) / 4 * len(glints)).astype(int), 0, len(glints) - 1)
    s2 = noise(W, H, 16, 0.55, seed + 2)
    for i, g in enumerate(glints):
        idx[wet & (s2 > 0.72) & (band == i)] = g
    idx[wet & ~np.roll(wet, 1, 0)] = rim
    idx[wet & ~np.roll(wet, -1, 0)] = 0
    return wet


def cover(idx, cx, cy, face, dark, light):
    X, Y = grid()
    e = ((X - cx) / 25) ** 2 + ((Y - cy) / 7.5) ** 2
    idx[e < 1] = face
    idx[(e < 1) & (e > 0.74)] = dark
    idx[(e < 0.74) & ((X + Y * 2) % 7 < 2)] = dark
    idx[(e < 1) & (e > 0.92) & (Y < cy)] = light


def neon(level, name, text, color, size="jersey-15", px=27, core="#ffffff", pad=5):
    """Bent-tube lettering: a white-hot core, a coloured tube and a dark bracket behind."""
    font = ImageFont.truetype(str(ROOT / f"forge-work/fonts/{size}.ttf"), px)
    w = math.ceil(font.getlength(text)) + pad * 2
    asc, desc = font.getmetrics()
    im, d = canvas(w, asc + desc + pad * 2)
    d.fontmode = "1"
    d.text((pad, pad), text, font=font, fill=(255, 255, 255, 255))
    m = np.array(im)[..., 3] > 127
    ys, xs = np.where(m)
    m = np.pad(m[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 3)
    tube = ndimage.binary_dilation(m, np.ones((3, 3)))
    back = np.roll(np.roll(tube, 1, 0), 1, 1)
    out = np.zeros((*m.shape, 4), np.uint8)
    c = np.array(hx(color), float)
    out[back] = (*(c * 0.22).astype(int), 255)
    out[tube] = (*(c * 0.78).astype(int), 255)
    out[tube & ~np.roll(tube, 1, 0)] = (*c.astype(int), 255)
    out[m] = (*np.clip(c * 0.42 + np.array(hx(core), float) * 0.58, 0, 255).astype(int), 255)
    out[m & ~np.roll(m, 1, 0)] = (*hx(core), 255)
    put(level, name, Image.fromarray(out, "RGBA"))


def column(d, x0, x1, y0, y1, dark, mid, light):
    """A round post: shade on the left, a lit line on the right."""
    d.rectangle([x0, y0, x1, y1], fill=hx(mid))
    d.line([(x0, y0), (x0, y1)], fill=hx(dark))
    d.line([(x1, y0), (x1, y1)], fill=hx(light))


# ================================================================ Erdington
def erdington():
    L = "erdington"
    P = cols("#1c282c", "#28363a", "#344448", "#415257", "#4f6266", "#62777a", "#7e9496", "#a6bcba", "#d4e4de", "#c8783c", "#f0b060", "#a89038", "#d0bc58", "#5a4038", "#70524a", "#3a2c2c")
    rng = np.random.default_rng(41)
    idx = np.full((H, W), 2, int)
    X, Y = grid()
    # brindled block paving at the back, then a cold road
    slabs(idx, 0, 24, 5, 1.16, 24, -0.5, rng, [13, 14, 13, 3, 4], 15, None)
    a, g, f = noise(W, H, 28, 5, 61), rng.random((H, W)), noise(W, H, 6, 1.3, 62)
    t = np.full((H, W), 2, int)
    t[a > 0.60] = 3
    t[a < 0.30] = 1
    t[g > 0.984] = 4
    t[g < 0.010] = 1
    idx[27:] = t[27:]
    idx[24:27] = np.array([6, 4, 0])[:, None]
    for x in range(0, W, 60):
        idx[24:27, x] = 1
    # frost: pale crystals that gather in streaks and along the kerbs
    frost = noise(W, H, 30, 2.2, 63)
    edge = np.minimum(np.abs(Y - 26), np.abs(Y - 110)) / 40
    fr = (frost - edge * 0.5 > 0.52) & (f > 0.58) & (Y > 26)
    idx[fr] = 5
    idx[fr & (f > 0.78)] = 6
    idx[fr & (g > 0.955)] = 8
    # a slick of ice here and there
    q = noise(W, H, 44, 3.6, 64)
    ice = (q > 0.76) & (Y > 34) & (Y < 100)
    idx[ice] = 4
    st = noise(W, H, 15, 0.6, 65)
    idx[ice & (st > 0.60)] = 5
    idx[ice & (st > 0.82)] = 7
    idx[ice & (st < 0.16)] = 9
    idx[ice & ~np.roll(ice, 1, 0)] = 7
    idx[ice & ~np.roll(ice, -1, 0)] = 1
    # worn double yellow lines
    wear = noise(W, H, 5, 1.0, 66)
    for y in (97, 103):
        for k in range(3):
            idx[y + k, wear[y + k] > 0.30] = 12 if k == 0 else 11
    for cx, cy in ((212, 62), (700, 84)):
        cover(idx, cx, cy, 3, 0, 5)
    idx[109] = 0
    idx[110:116] = 5
    idx[110] = 7
    idx[115] = 1
    for x in range(0, W, 72):
        idx[110:116, x] = 1
    slabs(idx, 116, 128, 2, 1.3, 48, -0.5, rng, [3, 4, 3], 1, 5)
    save(L, "floor", P[idx])

    # concrete flyover column, seen from the pavement: as thick as a van
    w, h = 92, 236
    X, Y = grid(w, h)
    C = cols("#2c3a3e", "#3e4e52", "#54666a", "#6e8284", "#8ca09f", "#b0c2be", "#c07c48", "#e8aa68")
    u = (X - w / 2) / (w / 2 - 4)
    flare = np.where(Y < 44, 1 + ((44 - Y) / 44) ** 2 * 0.12, 1.0)
    m = np.abs(u) < flare * 0.90
    shade = 2.1 + u * 1.9 + (noise(w, h, 7, 20, 71) - 0.5) * 1.1
    v = np.clip(np.round(shade), 0, 5).astype(int)
    streak = noise(w, h, 2.2, 40, 72) > 0.80
    v[streak & (Y > 30)] = np.maximum(v[streak & (Y > 30)] - 1, 0)
    for y in range(56, h, 46):
        v[y] = np.maximum(v[y] - 1, 0)
        v[y + 1] = np.minimum(v[y + 1] + 1, 5)
    lamp = np.hypot((X - w * 0.60) / 24, (Y - 206) / 88) + (noise(w, h, 2, 3, 73) - 0.5) * 0.16
    v[(lamp < 1.0) & (v == 2)] = 3
    v[(lamp < 0.94) & (v >= 3)] = 6
    v[(lamp < 0.52) & (v == 6)] = 7
    v[-6:] = 0
    im = C[v]
    save(L, "pillar", im, m)

    # the underside of the road overhead: beams, a drip stain, and a strip of bridge lights
    im, d = canvas(320, 64)
    dk, md, lt, ed = "#1a2428", "#2a383c", "#3c4e52", "#5a6e70"
    d.rectangle([0, 0, 319, 44], fill=hx(dk))
    for x in range(0, 320, 40):
        d.polygon([(x + 3, 0), (x + 27, 0), (x + 24, 50), (x + 6, 50)], fill=hx(md))
        d.line([(x + 6, 50), (x + 24, 50)], fill=hx(lt))
        d.line([(x + 24, 48), (x + 27, 0)], fill=hx(lt))
    d.rectangle([0, 50, 319, 60], fill=hx(md))
    d.line([(0, 50), (319, 50)], fill=hx(lt))
    d.line([(0, 60), (319, 60)], fill=hx(ed))
    d.line([(0, 61), (319, 61)], fill=hx(dk))
    for x in (70, 230):
        d.rectangle([x, 61, x + 22, 63], fill=hx("#f8c070"))
    put(L, "deck", im)

    # galvanised crossing rail, 96 px bay
    im, d = canvas(96, 40)
    for x in range(3, 96, 7):
        d.line([(x, 8), (x, 34)], fill=hx("#6c8082"))
        d.line([(x + 1, 8), (x + 1, 34)], fill=hx("#2e3c40"))
    for y in (5, 33):
        d.rectangle([0, y, 95, y + 2], fill=hx("#849898"))
        d.line([(0, y), (95, y)], fill=hx("#c4d4ce"))
        d.line([(0, y + 2), (95, y + 2)], fill=hx("#3a4a4e"))
    for x in (0, 48):
        column(d, x, x + 3, 2, 39, "#3a4a4e", "#849898", "#c4d4ce")
    put(L, "rail", im)

    # churchyard wall: squared stone with iron spears, 120 px bay
    im, d = canvas(120, 58)
    r = np.random.default_rng(12)
    d.rectangle([0, 28, 119, 57], fill=hx("#2c3638"))
    y = 29
    for hh in (9, 10, 9):
        x = -int(r.integers(0, 12))
        while x < 120:
            ww = int(r.integers(13, 26))
            c = ["#5c6a68", "#6c7a76", "#7c8a84", "#68706a"][int(r.integers(0, 4))]
            d.rectangle([x, y, x + ww - 2, y + hh - 2], fill=hx(c))
            d.line([(x, y), (x + ww - 2, y)], fill=hx("#9cb0aa"))
            x += ww
        y += hh
    d.rectangle([0, 24, 119, 28], fill=hx("#84948e"))
    d.line([(0, 24), (119, 24)], fill=hx("#c0d2cc"))
    d.line([(0, 28), (119, 28)], fill=hx("#2c3638"))
    for x in range(5, 120, 10):
        d.line([(x, 4), (x, 24)], fill=hx("#1e2a2e"))
        d.point((x + 1, 6), fill=hx("#708486"))
        d.line([(x - 1, 4), (x + 1, 4)], fill=hx("#3e5054"))
        d.point((x, 2), fill=hx("#94a8a6"))
    d.line([(0, 10), (119, 10)], fill=hx("#3e5054"))
    put(L, "spears", im)

    # old yard wall with torn posters, 192 px bay
    B = cols("#22201e", "#3a2c2a", "#4c3632", "#5e443c", "#745448", "#8c6a58", "#98aca8", "#1a2224")
    w, h = 192, 112
    wall = bricks(w, h, 21, [2, 3, 3, 4, 2], 1)
    Xg, Yg = grid(w, h)
    wall[:6] = np.where((np.arange(w) % 24 == 0)[None], 1, 5)
    wall[0] = 6
    wall[5] = 0
    glow = np.hypot((Xg - 96) / 70, (Yg - 40) / 70) < 0.8
    wall[glow & (wall == 3)] = 4
    wall[glow & (wall == 4) & (noise(w, h, 3, 2, 22) > 0.6)] = 5
    wall[-3:] = 7
    im = B[wall]
    for k, (x, y, ww, hh, c1, c2) in enumerate(((22, 34, 26, 36, "#8ca49c", "#3c5450"), (52, 38, 22, 32, "#b88448", "#5a3c28"), (128, 32, 30, 40, "#a4b4ac", "#7c3434"))):
        im[y:y + hh, x:x + ww] = hx(c1)
        im[y + 4:y + hh // 2, x + 3:x + ww - 3] = hx(c2)
        for j in range(3):
            im[y + hh // 2 + 4 + j * 4, x + 4:x + ww - 4 - j * 3] = hx(c2)
        cut = np.random.default_rng(k).integers(0, 7, ww)
        for i in range(ww):
            im[y + hh - cut[i]:y + hh, x + i] = B[wall][y + hh - cut[i]:y + hh, x + i]
    save(L, "yard", im)

    # street lamp with a long straight arm
    im, d = canvas(78, 206)
    column(d, 58, 63, 14, 200, "#2a383c", "#4e6266", "#8aa09e")
    column(d, 55, 66, 150, 205, "#2a383c", "#4e6266", "#8aa09e")
    d.line([(55, 150), (66, 150)], fill=hx("#a8bcb8"))
    d.line([(60, 16), (16, 8)], fill=hx("#4e6266"), width=3)
    d.line([(60, 15), (16, 7)], fill=hx("#8aa09e"))
    d.polygon([(4, 6), (26, 5), (28, 10), (4, 12)], fill=hx("#3c4e52"))
    d.rectangle([6, 11, 25, 13], fill=hx("#ffc878"))
    d.rectangle([10, 11, 21, 12], fill=hx("#fff4d8"))
    put(L, "lamp", im)

    # frosted grass bank behind the library and the churchyard
    G = cols("#26383a", "#31484a", "#3e5a58", "#527068", "#738e82", "#a4bcae", "#d0e0d4")
    h = 30
    Y2 = np.arange(h)[:, None] * np.ones((1, W))
    n, f2 = noise(W, h, 20, 2.2, 81), noise(W, h, 2.0, 0.9, 82)
    v = np.clip(np.round(2.0 + n * 2.0 + (f2 - 0.5) * 2.4 - Y2 / h * 1.2), 0, 5).astype(int)
    v[(f2 > 0.90) & (n > 0.5)] = 6
    v[0] = 5
    save(L, "green", G[v])

    # fog bank: flat steps of one pale colour, wraps at 640
    w, h = 640, 132
    n = np.zeros((h, w))
    for sx, sy, k, s in ((60, 12, 1.0, 91), (26, 6, 0.55, 92), (11, 3, 0.25, 93)):
        rr = np.random.default_rng(s).random((h, w))
        q = ndimage.gaussian_filter(rr, (sy, sx), mode=("nearest", "wrap"))
        n += (q - q.mean()) / q.std() * k
    n = (n - n.min()) / (n.max() - n.min())
    fall = np.sin(np.clip(np.arange(h) / (h - 1), 0, 1) * math.pi)[:, None] ** 0.8
    a = np.clip((n - 0.30) * 1.9, 0, 1) * fall
    a = np.round(a * 9) / 9
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = hx("#b4c8c4")
    out[..., 3] = (a * 215).astype(np.uint8)
    put(L, "fog", Image.fromarray(out, "RGBA"))

    neon(L, "sign_cafe", "CAFE", "#f0a040", px=18, size="jersey-10")
    neon(L, "sign_chips", "CHIPS", "#3cd0b8", px=18, size="jersey-10")


# ================================================================ Ladypool Road
def ladypool():
    L = "ladypool"
    P = cols("#120a20", "#1c1230", "#281a40", "#342450", "#443062", "#5c447c", "#8068a4", "#f0a83c", "#ffd880", "#f03c94", "#20c48c", "#28c4dc", "#c8a428", "#f4dc60", "#5a2430", "#743440", "#8c4848", "#e8d8f0")
    rng = np.random.default_rng(51)
    idx = np.full((H, W), 2, int)
    # red block paving laid in rows, a granite kerb, then a soaked road
    slabs(idx, 0, 24, 5, 1.16, 18, -0.5, rng, [14, 15, 15, 16, 14], 1, None)
    a, g = noise(W, H, 26, 5, 101), rng.random((H, W))
    t = np.full((H, W), 2, int)
    t[a > 0.62] = 3
    t[a < 0.32] = 1
    t[g > 0.985] = 4
    t[g < 0.012] = 1
    idx[28:] = t[28:]
    idx[24:28] = np.array([6, 5, 4, 0])[:, None]
    for x in range(0, W, 48):
        idx[24:28, x] = 1
    wet = puddles(idx, 103, 3, 0.52, 6, [7, 9, 10, 11, 8], (300, 174), y0=30, y1=108, size=50)
    st = noise(W, H, 9, 0.6, 107)
    idx[wet & (st > 0.95)] = 17
    wear = noise(W, H, 5, 1.0, 108)
    for y in (98, 104):
        for k in range(3):
            idx[y + k, wear[y + k] > 0.20] = 13 if k == 0 else 12
    for cx, cy in ((420, 70), (812, 50)):
        cover(idx, cx, cy, 3, 0, 6)
    idx[109] = 0
    idx[110:116] = 5
    idx[110] = 6
    idx[115] = 1
    for x in range(0, W, 72):
        idx[110:116, x] = 0
    slabs(idx, 116, 128, 2, 1.3, 36, -0.5, rng, [14, 15, 16], 1, None)
    save(L, "floor", P[idx])

    # side-alley wall, 192 px bay: dark brick, a pipe, and layered gig-style posters with no words
    B = cols("#14091c", "#2a1226", "#3e1a30", "#54243a", "#6e3040", "#8c4044", "#b0564a", "#5c447c")
    w, h = 192, 150
    wall = bricks(w, h, 31, [2, 3, 3, 4, 2], 1)
    Xg, Yg = grid(w, h)
    wall[:7] = np.where((np.arange(w) % 24 == 0)[None], 1, 5)
    wall[0] = 7
    wall[6] = 0
    glow = np.hypot((Xg - 96) / 66, (Yg - 46) / 80)
    for lim, lo in ((1.0, 2), (0.8, 3), (0.5, 4)):
        wall[(glow < lim) & (wall == lo) & (Yg > 7)] = lo + 1
    wall[-4:] = 0
    im = B[wall]
    r = np.random.default_rng(33)
    for x, y, ww, hh, c1, c2, c3 in ((14, 62, 30, 42, "#e8b040", "#a02c50", "#fff0b0"), (47, 66, 26, 38, "#28a088", "#103c50", "#f0e8a0"), (76, 60, 28, 44, "#d83878", "#4c1850", "#ffd0a0"), (150, 64, 30, 42, "#f0e0c0", "#1c4c6c", "#e87038")):
        im[y:y + hh, x:x + ww] = hx(c1)
        cx, cy = x + ww / 2, y + hh * 0.42
        for yy in range(y + 3, y + hh - 10):
            for xx in range(x + 3, x + ww - 3):
                q = math.hypot(xx - cx, yy - cy)
                an = math.atan2(yy - cy, xx - cx)
                if q < 9 + 3 * math.cos(an * 8):
                    im[yy, xx] = hx(c3 if q < 5 else c2)
        im[y + hh - 7:y + hh - 4, x + 5:x + ww - 5] = hx(c2)
    save(L, "alley", im)

    # shuttered shop that fills the gaps, 128 px wide
    im, d = canvas(128, 176)
    d.rectangle([0, 12, 127, 175], fill=hx("#54243a"))
    im2 = np.array(im)
    bk = bricks(132, 86, 35, [2, 3, 3, 4], 1)[:, :128]
    im2[12:98, :, :3] = B[bk]
    im2[12:98, :, 3] = 255
    im = Image.fromarray(im2, "RGBA")
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 127, 11], fill=hx("#241a48"))
    d.line([(0, 0), (127, 0)], fill=hx("#5c58a0"))
    d.rectangle([0, 10, 127, 13], fill=hx("#c88c70"))
    for x in (18, 78):
        d.rectangle([x, 30, x + 32, 76], fill=hx("#e8c8a8"))
        d.rectangle([x + 3, 33, x + 29, 74], fill=hx("#1a1840"))
        d.rectangle([x + 3, 33, x + 29, 50], fill=hx("#2c2c64"))
        d.line([(x + 16, 33), (x + 16, 74)], fill=hx("#e8c8a8"))
        d.line([(x + 3, 53), (x + 29, 53)], fill=hx("#e8c8a8"))
        d.rectangle([x - 2, 77, x + 34, 80], fill=hx("#e8c8a8"))
    d.rectangle([0, 92, 127, 112], fill=hx("#1c5c6c"))
    d.line([(0, 92), (127, 92)], fill=hx("#50b0b8"))
    d.rectangle([4, 96, 123, 108], fill=hx("#123c50"))
    d.rectangle([4, 113, 123, 175], fill=hx("#3c3468"))
    for y in range(114, 174, 4):
        d.line([(4, y), (123, y)], fill=hx("#5c549c"))
        d.line([(4, y + 1), (123, y + 1)], fill=hx("#2a2450"))
    for x in (0, 124):
        d.rectangle([x, 112, x + 3, 175], fill=hx("#1c5c6c"))
    put(L, "shut", im)

    # black and gold lamp post, in the style the council put up here
    im, d = canvas(44, 192)
    column(d, 20, 24, 44, 184, "#0c0a18", "#2a2444", "#6c60a0")
    for y, ww in ((182, 14), (176, 12), (132, 9), (62, 8)):
        d.rectangle([22 - ww // 2, y, 22 + ww // 2, y + 3], fill=hx("#2a2444"))
        d.line([(22 - ww // 2, y), (22 + ww // 2, y)], fill=hx("#e8b448"))
    d.rectangle([13, 184, 31, 191], fill=hx("#1c1832"))
    d.line([(13, 184), (31, 184)], fill=hx("#6c60a0"))
    d.line([(8, 52), (36, 52)], fill=hx("#2a2444"), width=2)
    d.polygon([(12, 16), (32, 16), (28, 42), (16, 42)], fill=hx("#ffe09c"))
    d.polygon([(12, 16), (18, 16), (19, 42), (16, 42)], fill=hx("#f0a848"))
    d.rectangle([21, 20, 23, 38], fill=hx("#fffbe8"))
    d.line([(12, 16), (16, 42)], fill=hx("#0c0a18"))
    d.line([(32, 16), (28, 42)], fill=hx("#2a2444"))
    d.rectangle([15, 42, 29, 45], fill=hx("#2a2444"))
    d.polygon([(9, 16), (35, 16), (26, 6), (18, 6)], fill=hx("#1c1832"))
    d.line([(9, 16), (35, 16)], fill=hx("#e8b448"))
    d.rectangle([21, 1, 23, 6], fill=hx("#e8b448"))
    put(L, "lamp", im)

    # festoon lights slung across the road: three sagging wires to a 384 px bay
    im, d = canvas(384, 54)
    bulbs = ["#ffd468", "#ff5ca8", "#48e8b0", "#58dcf8"]
    n = 0
    for k, (x0, x1, dip, y0) in enumerate(((0, 192, 30, 4), (192, 384, 26, 4), (96, 288, 38, 6))):
        last = None
        for x in range(x0, x1 + 1):
            u = (x - x0) / (x1 - x0)
            y = y0 + dip * 4 * u * (1 - u)
            if last is not None:
                d.line([(x - 1, last), (x, y)], fill=hx("#1a1230"))
            last = y
            if 6 < x - x0 and (x - x0) % 16 == 8:
                c = bulbs[(n + k) % 4]
                n += 1
                d.rectangle([x - 1, y + 1, x + 1, y + 2], fill=hx("#2c2448"))
                d.rectangle([x - 2, y + 3, x + 2, y + 6], fill=hx(c))
                d.rectangle([x - 1, y + 7, x + 1, y + 7], fill=hx(c))
                d.rectangle([x - 1, y + 3, x, y + 4], fill=hx("#fffdf0"))
    put(L, "festoon", im)

    # pavement railing with hanging baskets
    im, d = canvas(96, 34)
    for x in range(4, 96, 8):
        d.line([(x, 6), (x, 30)], fill=hx("#2a2444"))
        d.line([(x + 1, 6), (x + 1, 30)], fill=hx("#0c0a18"))
    for y in (4, 29):
        d.rectangle([0, y, 95, y + 1], fill=hx("#3c3460"))
        d.line([(0, y), (95, y)], fill=hx("#7c70b0"))
    for x in (0, 48):
        column(d, x, x + 3, 1, 33, "#0c0a18", "#2a2444", "#6c60a0")
        d.rectangle([x, 0, x + 3, 1], fill=hx("#e8b448"))
    put(L, "rail", im)

    neon(L, "sign_noor", "NOOR'S BALTI", "#f0a030", px=27)
    neon(L, "sign_sweets", "SWEET CENTRE", "#ff4c9c", px=27)
    neon(L, "sign_gold", "GOLD", "#f0c040", px=18, size="jersey-10")
    neon(L, "sign_juice", "JUICE BAR", "#ff5cae", px=18, size="jersey-10")
    neon(L, "sign_fruit", "FRUIT & VEG", "#50e088", px=27)
    neon(L, "sign_silks", "SILKS", "#c878ff", px=18, size="jersey-10")
    neon(L, "sign_cloth", "FABRICS", "#ff70b0", px=18, size="jersey-10")
    neon(L, "sign_shoes", "SHOES", "#48e0a0", px=18, size="jersey-10")


# ================================================================ Broad Street
def broad():
    L = "broad"
    P = cols("#07060f", "#0e0c1e", "#16132c", "#201b3c", "#2c264e", "#403868", "#6a5c98", "#f02c8c", "#28d8f0", "#f03040", "#ffb040", "#a8b8e8", "#e8f0ff", "#585c80", "#8c94b8", "#30344c")
    rng = np.random.default_rng(61)
    idx = np.full((H, W), 2, int)
    X, Y = grid()
    # tram bed at the back: granite setts with two steel rails; then a broad granite pavement
    slabs(idx, 0, 42, 7, 1.10, 20, -0.5, rng, [3, 4, 3, 2, 4], 1, None)
    for y in (12, 32):
        idx[y - 2] = 1
        idx[y - 1:y + 2] = 14
        idx[y - 1] = 12
        idx[y + 1] = 13
        idx[y + 2:y + 4] = 0
    shine = noise(W, H, 30, 0.6, 121)
    for y in (11, 31):
        idx[y, shine[y] > 0.70] = 8
        idx[y, shine[y] < 0.24] = 7
    idx[42:47] = np.array([1, 14, 13, 13, 0])[:, None]
    for x in range(0, W, 60):
        idx[43:46, x] = 1
    # tactile studs: the last warning before the rails
    idx[47:54] = 15
    for y in (48, 51):
        for x in range(2 + (y == 51) * 4, W, 8):
            idx[y:y + 2, x:x + 3] = 5
    slabs(idx, 54, 128, 6, 1.24, 64, -0.62, rng, [2, 3, 3, 4, 2], 1, 5)
    wet = puddles(idx, 123, 3, 0.50, 6, [7, 8, 9, 10, 8, 7], (340, 190), y0=56, y1=120, size=52)
    st = noise(W, H, 9, 0.6, 127)
    idx[wet & (st > 0.94)] = 12
    idx[wet & (st < 0.05)] = 11
    idx[127] = 0
    save(L, "floor", P[idx])

    # slim white light mast with a bright blade
    im, d = canvas(46, 214)
    column(d, 20, 24, 8, 208, "#201b3c", "#585c80", "#b8c4ec")
    d.rectangle([16, 204, 28, 213], fill=hx("#403868"))
    d.line([(16, 204), (28, 204)], fill=hx("#8c94b8"))
    for s in (-1, 1):
        x0 = 22 + 3 * s
        d.polygon([(x0, 10), (x0 + 17 * s, 5), (x0 + 17 * s, 9), (x0, 15)], fill=hx("#2c264e"))
        d.line([(x0 + 2 * s, 14), (x0 + 17 * s, 10)], fill=hx("#e8f4ff"))
        d.line([(x0 + 2 * s, 15), (x0 + 16 * s, 11)], fill=hx("#90e8ff"))
    put(L, "lamp", im)

    # tram shelter: glass roof, bench, timetable and a lit route board
    im, d = canvas(188, 128)
    fr, fl, gl = hx("#3c4468"), hx("#9cacd8"), (120, 200, 255)
    d.rectangle([8, 34, 180, 118], fill=(*gl, 40))
    d.polygon([(30, 118), (64, 34), (84, 34), (50, 118)], fill=(200, 236, 255, 66))
    d.polygon([(118, 118), (152, 34), (160, 34), (126, 118)], fill=(200, 236, 255, 66))
    for x in (8, 64, 122, 178):
        d.rectangle([x, 30, x + 2, 126], fill=fr)
        d.line([(x + 2, 30), (x + 2, 126)], fill=fl)
    d.rectangle([0, 24, 187, 31], fill=hx("#2048c0"))
    d.line([(0, 24), (187, 24)], fill=hx("#70a8ff"))
    d.line([(0, 31), (187, 31)], fill=hx("#0c1848"))
    d.rectangle([18, 92, 110, 96], fill=hx("#5c6490"))
    d.line([(18, 92), (110, 92)], fill=hx("#b8c8f0"))
    for x in (28, 98):
        d.rectangle([x, 96, x + 3, 120], fill=fr)
    d.rectangle([134, 48, 166, 104], fill=hx("#e8f0ff"))
    d.rectangle([136, 50, 164, 62], fill=hx("#2048c0"))
    for y in range(66, 102, 4):
        d.line([(138, y), (138 + 8 + (y * 7) % 17, y)], fill=hx("#6a7098"))
    d.rectangle([40, 4, 148, 22], fill=hx("#0c0a18"))
    d.rectangle([40, 4, 148, 5], fill=hx("#585c80"))
    font = ImageFont.truetype(str(ROOT / "forge-work/fonts/silkscreen.ttf"), 8)
    d.fontmode = "1"
    d.text((46, 8), "TRAM   2 MIN", font=font, fill=hx("#ffb040"))
    put(L, "shelter", im)

    # rope barrier outside a club, 96 px bay
    im, d = canvas(96, 40)
    for x in (4, 52):
        column(d, x, x + 2, 6, 37, "#8c6420", "#e8b448", "#fff0b0")
        d.rectangle([x - 1, 3, x + 3, 6], fill=hx("#ffe090"))
        d.rectangle([x - 4, 36, x + 6, 39], fill=hx("#a87828"))
    for x0, x1 in ((7, 51), (55, 99)):
        for x in range(x0, x1 + 1):
            u = (x - x0) / (x1 - x0)
            y = 10 + 52 * u * (1 - u)
            d.line([(x, y), (x, y + 2)], fill=hx("#c01c44"))
            d.point((x, y), fill=hx("#ff6080"))
    put(L, "rope", im)

    # dark granite wall with a light strip, 160 px bay: fills in between the landmarks
    w, h = 160, 124
    G = cols("#0c0a1a", "#181430", "#221c42", "#2e2656", "#40366e", "#28d8f0", "#a8f4ff", "#f02c8c")
    r = np.random.default_rng(8)
    v = np.full((h, w), 2, int)
    for y in range(0, h, 20):
        off = (y // 20 % 2) * 20
        for x in range(-off, w, 40):
            v[y:y + 20, max(0, x):x + 40] = int(r.choice([1, 2, 2, 3]))
    gr = np.random.default_rng(9).random((h, w))
    v[gr > 0.97] = np.minimum(v[gr > 0.97] + 1, 4)
    for y in range(0, h, 20):
        v[y] = 0
        off = (y // 20 % 2) * 20
        for x in range(-off, w, 40):
            if x >= 0:
                v[y:y + 20, x] = 0
    v[0:3] = 4
    v[88:90] = 5
    v[88, ::3] = 6
    v[90:92] = 1
    v[92:] = np.maximum(v[92:] - 1, 0)
    save(L, "granite", G[v])

    # iron bridge parapet over the canal, 120 px bay
    im, d = canvas(120, 46)
    for x in range(0, 120, 20):
        d.line([(x, 10), (x + 20, 38)], fill=hx("#403868"), width=2)
        d.line([(x + 20, 10), (x, 38)], fill=hx("#403868"), width=2)
        d.line([(x, 10), (x + 20, 38)], fill=hx("#6a5c98"))
        d.ellipse([x + 7, 21, x + 13, 27], fill=hx("#585c80"))
        d.point((x + 9, 22), fill=hx("#e8f0ff"))
    for y in (6, 38):
        d.rectangle([0, y, 119, y + 4], fill=hx("#2c264e"))
        d.line([(0, y), (119, y)], fill=hx("#a8b8e8"))
        d.line([(0, y + 4), (119, y + 4)], fill=hx("#0e0c1e"))
    for x in (0, 60):
        column(d, x, x + 5, 2, 45, "#16132c", "#403868", "#a8b8e8")
    put(L, "parapet", im)

    # one pod for the big wheel, which the game turns
    im, d = canvas(13, 15)
    d.line([(6, 0), (6, 3)], fill=hx("#8c94b8"))
    d.rectangle([1, 3, 11, 13], fill=hx("#2c264e"))
    d.rectangle([2, 5, 10, 9], fill=hx("#ffe0a0"))
    d.line([(1, 3), (11, 3)], fill=hx("#e8f0ff"))
    d.line([(6, 5), (6, 9)], fill=hx("#2c264e"))
    d.line([(2, 13), (10, 13)], fill=hx("#6a5c98"))
    put(L, "pod", im)

    neon(L, "sign_pub", "THE CRUCIBLE", "#f0a030", px=27)
    neon(L, "sign_late", "OPEN TIL 4", "#f83c50", px=27)
    neon(L, "sign_down", "BASEMENT", "#ff4cb0", px=18, size="jersey-10")
    neon(L, "sign_bar", "COCKTAILS", "#40e0f8", px=18, size="jersey-10")
    neon(L, "sign_volt", "KARAOKE", "#b070ff", px=18, size="jersey-10")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["erdington", "ladypool", "broad"]:
        globals()[n]()
