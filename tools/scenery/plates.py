"""Turn the painted sources in assets/source into hi-bit plates at game scale.

Every plate goes through Agent Sprite Forge's forge_hibit: one k-means palette per object, majority-vote
downsampling (so no blended pixels) and lone-pixel clean-up. Distance haze is mixed in before the palette is
picked, so far layers use fewer, closer colours and the fighters stay the brightest things on screen.
"""
from __future__ import annotations

import json
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/skills/generate2dsprite/scripts"))
import forge_hibit as hibit  # noqa: E402

SRC = ROOT / "assets/source"
OUT = ROOT / "public/assets/scenery"


def hx(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def load(name):
    a = np.array(Image.open(SRC / f"{name}.webp").convert("RGBA"))
    m = a[..., 3] > 140
    # keep real pieces, drop the faint specks generators leave in transparent areas
    lab, n = ndimage.label(m)
    if n > 1:
        size = ndimage.sum(m, lab, range(1, n + 1))
        keep = np.isin(lab, 1 + np.where(size > max(60, size.max() * 0.0006))[0])
        a[~keep, 3] = 0
        m &= keep
    ys, xs = np.where(m)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return a


def grade(rgb, fog=None, amount=0.0, sat=1.0, gain=1.0, contrast=1.0):
    x = rgb.astype(float)
    y = (x @ np.array([0.299, 0.587, 0.114]))[..., None]
    x = y + (x - y) * sat
    x = (x - 90) * contrast + 90
    x = x * gain
    if fog is not None:
        x = x * (1 - amount) + hx(fog) * amount
    return np.clip(x, 0, 255).astype(np.uint8)


def pixelise(a, h, colors=30, clean=True):
    """RGBA source -> RGBA at height h, hard alpha, `colors` flat colours."""
    H, W = a.shape[:2]
    w = max(1, round(W * h / H))
    f = 5
    im = Image.fromarray(a, "RGBA")
    # resample to an exact multiple first so every output pixel votes over a whole block
    rgb = np.array(im.convert("RGB").resize((w * f, h * f), Image.LANCZOS))
    al = np.array(im.getchannel("A").resize((w * f, h * f), Image.LANCZOS)) > 127
    pal = hibit.kmeans_palette(rgb[al], colors, seed=3)
    idx = np.full(al.shape, -1, np.int32)
    idx[al] = hibit.index_rgb(rgb[al][None], pal)[0]
    small = hibit.mode_downsample_blocks(idx, f, len(pal), coverage=0.42)
    if clean:
        small = hibit.clean_isolated(small, pal, passes=1)
    out = np.zeros((*small.shape, 4), np.uint8)
    m = small >= 0
    out[m, :3] = pal[small[m]]
    out[m, 3] = 255
    return out


def save(level, name, a):
    d = OUT / level
    d.mkdir(parents=True, exist_ok=True)
    im = Image.fromarray(a, "RGBA")
    if (a[..., 3] == 255).all():
        im = im.convert("RGB")
    im.save(d / f"{name}.png", optimize=True)
    print(f"{level}/{name} {im.size[0]}x{im.size[1]}", flush=True)
    return im.size


def obj(level, src, name, h, colors=30, **g):
    a = load(src)
    a[..., :3] = grade(a[..., :3], **g)
    return save(level, name, pixelise(a, h, colors))


def sky(level, src, w, y0, h, colors=36, **g):
    a = np.array(Image.open(SRC / f"{src}.webp").convert("RGB"))
    a = grade(a, **g)
    H = round(a.shape[0] * w / a.shape[1])
    idx, pal = hibit.pixelize_plate(a, w, H, colors=colors)
    full = np.asarray(pal, np.uint8)[idx]
    crop = full[y0:y0 + h]
    return save(level, "sky", np.dstack([crop, np.full(crop.shape[:2], 255, np.uint8)]))


def split(level, src, names, sizes, colors=22, tall=None, apart=False, **g):
    """One source holding several separate objects, left to right."""
    a = load(src)
    a[..., :3] = grade(a[..., :3], **g)
    solid = a[..., 3] > 140
    lab, n = ndimage.label(solid.any(0))
    parts = [a[:, lab == i] for i in range(1, n + 1) if (lab == i).sum() > 60]
    if apart:  # branches overhang a neighbour: cut round each shape instead of between columns
        lab, n = ndimage.label(ndimage.binary_dilation(solid, iterations=3))
        big = [i for i in range(1, n + 1) if (lab == i).sum() > 4000]
        big.sort(key=lambda i: np.where(lab == i)[1].mean())
        parts = []
        for i in big:
            q = a.copy()
            q[lab != i, 3] = 0
            xs = np.where((q[..., 3] > 140).any(0))[0]
            parts.append(q[:, xs[0]:xs[-1] + 1])
    assert len(parts) >= len(names), f"{src}: found {len(parts)} objects"
    for nm, p in zip(names, parts):
        ys = np.where((p[..., 3] > 140).any(1))[0]
        p = p[ys[0]:ys[-1] + 1]
        for suffix, h, extra in sizes:
            q = p.copy()
            q[..., :3] = grade(q[..., :3], **extra)
            save(level, nm + suffix, pixelise(q, (tall or {}).get(nm, h), colors))


def park():
    L = "park"
    sky(L, "l1_far", 900, 206, 236, sat=1.02)
    obj(L, "l1_gate", "gate", 184, 30, sat=0.94)
    obj(L, "l1_fountain", "fountain", 172, 26, sat=0.92)
    obj(L, "l1_boathouse", "boathouse", 112, 30, sat=0.86, fog="#e09a5c", amount=0.10)
    obj(L, "l1_island", "island", 62, 24, sat=0.84, fog="#d98f58", amount=0.18)
    obj(L, "l1_bandstand", "bandstand", 212, 32, sat=0.96)
    split(L, "l1_trees", ["tree1", "tree2", "tree3"], [("", 224, dict(sat=0.88, gain=0.90)), ("_mid", 118, dict(sat=0.74, fog="#c98452", amount=0.24)), ("_far", 58, dict(sat=0.55, fog="#a96a52", amount=0.46))])


def bullring():
    L = "bullring"
    sky(L, "l2_far", 900, 214, 236)
    obj(L, "l2_rotunda", "rotunda", 212, 26, sat=0.88, fog="#2c3c78", amount=0.16)
    obj(L, "l2_westmall", "westmall", 186, 32, sat=0.92, gain=0.94)
    obj(L, "l2_bull", "bull", 112, 26)
    obj(L, "l2_skyplane", "skyplane", 158, 32, sat=0.90, gain=0.92)
    obj(L, "l2_selfridges", "selfridges", 166, 26, sat=0.92, fog="#24306c", amount=0.10)
    obj(L, "l2_church", "church", 226, 28, sat=0.92, gain=0.96, fog="#2a3470", amount=0.08)
    obj(L, "l2_nelson", "nelson", 176, 26, sat=0.95)


def digbeth():
    L = "digbeth"
    sky(L, "l3_far", 900, 216, 236)
    obj(L, "l3_viaduct", "viaduct", 182, 26, sat=0.82, gain=0.86, fog="#141a3c", amount=0.16)
    obj(L, "l3_mural", "mural1", 196, 34, sat=0.92, gain=0.88)
    obj(L, "l3_mural2", "mural2", 214, 34, sat=0.92, gain=0.88)
    obj(L, "l3_canal", "canal", 112, 28, sat=0.90, gain=0.90)
    obj(L, "l3_custard", "custard", 236, 36, sat=0.94, gain=0.92)


def erdington():
    """Freezing fog: everything fades towards one pale grey-green, and only the sodium light stays warm."""
    L = "erdington"
    sky(L, "l4_far", 900, 196, 236, sat=0.92, gain=0.94)
    obj(L, "l4_junction", "junction", 196, 26, sat=0.80, gain=1.0, fog="#8ba4a2", amount=0.34)
    obj(L, "l4_corner", "corner", 236, 32, sat=0.80, gain=0.92, fog="#7c9492", amount=0.10)
    obj(L, "l4_terrace", "terrace", 178, 34, sat=0.84, gain=0.92, fog="#7c9492", amount=0.10)
    obj(L, "l4_bridge", "bridge", 196, 30, sat=0.88, gain=0.94, fog="#7c9492", amount=0.06)
    obj(L, "l4_library", "library", 192, 34, sat=0.82, gain=0.92, fog="#7c9492", amount=0.12)
    obj(L, "l4_church", "church", 232, 34, sat=0.78, gain=0.94, fog="#86a09e", amount=0.24)
    split(L, "l4_yard", ["oak", "ash", "angel", "stones", "yew"], [("", 120, dict(sat=0.78, gain=0.86))], tall=dict(oak=212, ash=150, angel=150, stones=48, yew=76), apart=True)
    split(L, "l4_yard", ["oak", "ash"], [("_far", 96, dict(sat=0.3, fog="#90a8a6", amount=0.58))], tall=dict(oak=104, ash=74), apart=True)


def ladypool():
    """Just after rain: plum shadows, and every shopfront throwing a different colour on the road."""
    L = "ladypool"
    sky(L, "l5_far", 900, 210, 236, sat=1.04)
    obj(L, "l5_gables", "gables", 206, 40, sat=0.94, gain=0.93)
    obj(L, "l5_cinema", "cinema", 216, 40, sat=0.92, gain=0.90)
    obj(L, "l5_sweets", "sweets", 204, 38, sat=0.94, gain=0.91)
    obj(L, "l5_jewel", "jewel", 208, 36, sat=0.94, gain=0.93)
    obj(L, "l5_balti", "balti", 222, 38, sat=0.94, gain=0.94)
    obj(L, "l5_school", "school", 236, 34, sat=0.86, gain=0.88, fog="#3a1c4c", amount=0.10)


def broad():
    """The storm: black and violet, lit from below by the clubs and from above by lightning."""
    L = "broad"
    sky(L, "l6_far", 900, 194, 236, sat=1.06)
    obj(L, "l6_tower", "tower", 246, 30, sat=0.90, gain=0.86, fog="#1c1838", amount=0.20)
    obj(L, "l6_clubs", "clubs", 196, 40, sat=0.98, gain=0.94)
    obj(L, "l6_pub", "pub", 212, 36, sat=0.92, gain=0.88)
    obj(L, "l6_church", "chapel", 238, 34, sat=0.98, gain=0.96)
    obj(L, "l6_canal", "canal", 178, 36, sat=0.92, gain=0.88)
    obj(L, "l6_hall", "hall", 232, 36, sat=0.92, gain=0.90)
    obj(L, "l6_library", "library", 226, 36, sat=0.94, gain=0.95, fog="#1c1838", amount=0.06)
    obj(L, "l6_statue", "statue", 150, 26, sat=0.96)
    obj(L, "l6_tram", "tram", 206, 40, sat=0.96, gain=0.98)


if __name__ == "__main__":
    for n in sys.argv[1:] or ["park", "bullring", "digbeth", "erdington", "ladypool", "broad"]:
        globals()[n]()
