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


def split(level, src, names, sizes, colors=22, **g):
    """One source holding several separate objects, left to right."""
    a = load(src)
    a[..., :3] = grade(a[..., :3], **g)
    cols = (a[..., 3] > 140).any(0)
    lab, n = ndimage.label(cols)
    runs = [np.where(lab == i)[0] for i in range(1, n + 1)]
    runs = [r for r in runs if len(r) > 60]
    assert len(runs) >= len(names), f"{src}: found {len(runs)} objects"
    for nm, r in zip(names, runs):
        p = a[:, r[0]:r[-1] + 1]
        ys = np.where((p[..., 3] > 140).any(1))[0]
        p = p[ys[0]:ys[-1] + 1]
        for suffix, h, extra in sizes:
            q = p.copy()
            q[..., :3] = grade(q[..., :3], **extra)
            save(level, nm + suffix, pixelise(q, h, colors))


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


if __name__ == "__main__":
    for n in sys.argv[1:] or ["park", "bullring", "digbeth"]:
        globals()[n]()
