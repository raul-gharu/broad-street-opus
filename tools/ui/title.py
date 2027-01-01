"""Title and ending pictures, and the logo."""
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/skills/generate2dsprite/scripts"))
import forge_hibit as hibit  # noqa: E402

OUT = ROOT / "public/assets/ui"


def backdrop(name):
    a = np.array(Image.open(ROOT / f"assets/source/{name}_art.webp").convert("RGB"))
    idx, pal = hibit.pixelize_plate(a, 640, 360, colors=80)
    Image.fromarray(np.asarray(pal, np.uint8)[idx], "RGB").save(OUT / f"{name}.png", optimize=True)


def word(text, size=41, scale=2, track=2):
    font = ImageFont.truetype(str(ROOT / "forge-work/fonts/jersey-25.ttf"), size)
    w = round(sum(font.getlength(c) + track for c in text)) + 8
    im = Image.new("L", (w, size + 8), 0)
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    x = 4
    for c in text:
        d.text((x, 2), c, font=font, fill=255)
        x += round(font.getlength(c)) + track
    m = np.array(im) > 127
    ys, xs = np.where(m)
    m = m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return m.repeat(scale, 0).repeat(scale, 1)


def shear(m, k=0.16):
    h, w = m.shape
    pad = int(h * k) + 1
    out = np.zeros((h, w + pad), bool)
    for y in range(h):
        s = int((h - 1 - y) * k)
        out[y, s:s + w] = m[y]
    return out


def logo():
    rows = [shear(word("BROAD")), shear(word("STREET"))]
    gap = 6
    W = max(r.shape[1] for r in rows) + 60
    H = sum(r.shape[0] for r in rows) + gap + 26
    face = np.zeros((H, W), bool)
    y = 8
    for i, r in enumerate(rows):
        x = 10 + i * 26
        face[y:y + r.shape[0], x:x + r.shape[1]] |= r
        y += r.shape[0] + gap
    deep = 7
    ext = np.zeros_like(face)
    for i in range(1, deep + 1):
        ext |= np.roll(np.roll(face, i, 0), -(i // 2), 1)
    solid = face | ext
    ring = ndimage.binary_dilation(solid, np.ones((3, 3)), iterations=2)
    img = np.zeros((H, W, 4), np.uint8)
    img[ring] = (18, 9, 22, 255)
    img[ext] = (92, 14, 34, 255)
    edge = ext & ~np.roll(ext, -1, 0)
    img[ext & ~face & ~edge] = (138, 22, 42, 255)
    # three flat bands down each word: lit cream, base gold, shadowed amber
    yy = np.arange(H)[:, None] * np.ones((1, W))
    y = 8
    for r in rows:
        h = r.shape[0]
        t = (yy - y) / h
        sel = face & (yy >= y) & (yy < y + h)
        img[sel & (t < 0.40)] = (255, 246, 222, 255)
        img[sel & (t >= 0.40) & (t < 0.72)] = (250, 206, 110, 255)
        img[sel & (t >= 0.72)] = (222, 134, 52, 255)
        y += h + gap
    top = face & ~np.roll(face, 1, 0)
    img[top] = (255, 255, 255, 255)
    # a splash across the lettering: the suit's story in one mark
    rng = np.random.default_rng(12)
    blot = np.zeros((H, W))
    for cx, cy, r in [(W * 0.83, H * 0.56, 19), (W * 0.90, H * 0.70, 12), (W * 0.62, H * 0.30, 9), (W * 0.76, H * 0.66, 8), (W * 0.74, H * 0.30, 6), (W * 0.90, H * 0.30, 5), (W * 0.87, H * 0.58, 4), (W * 0.70, H * 0.44, 3)]:
        g = np.hypot((np.arange(W)[None] - cx), (np.arange(H)[:, None] - cy) * 1.2)
        ang = np.arctan2(np.arange(H)[:, None] - cy, np.arange(W)[None] - cx)
        wob = sum(np.sin(ang * k + rng.uniform(0, 6.3)) * rng.uniform(0.6, 1.6) for k in (3, 5, 8))
        blot = np.maximum(blot, (r + wob * r * 0.13 - g > 0) * 1.0)
    for dx in (-8, 2, 9):
        x0 = int(W * 0.83 + dx)
        blot[int(H * 0.62):int(H * (0.74 + rng.uniform(0, 0.16))), x0:x0 + 2] = 1
    b = (blot > 0) & face
    img[b] = (196, 32, 48, 255)
    img[b & ~np.roll(b, 2, 0)] = (238, 84, 80, 255)
    img[b & ~np.roll(b, -2, 0)] = (132, 16, 34, 255)
    ys, xs = np.where(img[..., 3] > 0)
    img = img[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(img, "RGBA").save(OUT / "logo.png", optimize=True)
    print("logo", img.shape[1], img.shape[0])


def icons():
    a = Image.open(ROOT / "assets/source/p_hero2.webp").convert("RGB")
    S = a.size[0]
    c = a.crop((int(S * 0.14), int(S * 0.02), int(S * 0.98), int(S * 0.86)))
    f = 6
    big = np.array(c.resize((64 * f, 64 * f), Image.LANCZOS))
    pal = hibit.kmeans_palette(big.reshape(-1, 3), 32, seed=1)
    small = hibit.mode_downsample_blocks(hibit.index_rgb(big, pal).astype(np.int32), f, len(pal), coverage=0.0)
    px = np.asarray(pal, np.uint8)[small]
    for n in (192, 512):
        k = n // 64
        Image.fromarray(px.repeat(k, 0).repeat(k, 1), "RGB").save(ROOT / f"public/icon-{n}.png", optimize=True)
    Image.fromarray(px, "RGB").resize((32, 32), Image.BOX).save(ROOT / "public/favicon.png", optimize=True)


if __name__ == "__main__":
    backdrop("title")
    backdrop("end")
    logo()
    icons()
