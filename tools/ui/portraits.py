"""Faces: HUD portraits at two sizes, small ones for messages on his phone, and the tall cut-ins for talking. Through forge_hibit."""
import pathlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/scenery"))
sys.path.insert(0, str(ROOT / ".agents/skills/generate2dsprite/scripts"))
import forge_hibit as hibit  # noqa: E402

SRC = ROOT / "assets/source"
OUT = ROOT / "public/assets/ui"
# crop as (x, y, side) fractions of the square source: tight on the face for the small size
SMALL = {"hero0": (0.10, 0.05, 0.90), "anvil": (0.16, 0.06, 0.80), "magpie": (0.10, 0.05, 0.80), "sable": (0.13, 0.05, 0.80),
         "gauntlet": (0.14, 0.0, 0.74), "tempest": (0.10, 0.0, 0.76), "alderman": (0.18, 0.0, 0.72), "grace": (0.14, 0.02, 0.74), "noor": (0.14, 0.02, 0.78), "haris": (0.14, 0.02, 0.74)}
BOSSES = ("anvil", "magpie", "sable", "gauntlet", "tempest", "alderman")
WALL = (37, 28, 47)  # the plain dark ground behind every face in the HUD
TALL = 212  # height of a cut-in, in game pixels


def scar(rgb, S):
    """The brow scar, drawn on the source at the place the eyebrow really is, so every size shows it."""
    a = np.array([0.500, 0.300]) * S
    b = np.array([0.556, 0.432]) * S
    yy, xx = np.mgrid[0:rgb.shape[0], 0:rgb.shape[1]]
    p = np.stack([xx, yy], -1).astype(float)
    d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    dist = np.linalg.norm(p - (a + t[..., None] * d), axis=-1)
    rgb[dist < 0.0052 * S] = (246, 206, 176)
    edge = (dist >= 0.0052 * S) & (dist < 0.0095 * S) & (xx < a[0] + t * d[0])
    rgb[edge] = (168, 96, 74)
    return rgb


# tier 1 is meant to be cuffs and lapels: (x, y, radius) splashes on the 1024 px source
LAPELS = [(338, 872, 30), (300, 806, 18), (366, 930, 34), (322, 930, 15), (706, 904, 30), (690, 852, 17), (736, 946, 24), (758, 826, 13), (776, 880, 12)]


def spatter(rgb, S):
    yy, xx = np.mgrid[0:rgb.shape[0], 0:rgb.shape[1]]
    k = S / 1024
    for i, (x, y, r) in enumerate(LAPELS):
        ang = np.arctan2(yy - y * k, xx - x * k)
        ragged = r * k * (1 + 0.22 * np.sin(ang * 5 + i) + 0.14 * np.sin(ang * 9 + 2 * i))
        d = np.hypot(xx - x * k, yy - y * k)
        cream = rgb.astype(int).sum(-1) > 380  # only the cloth, never the shirt or tie
        rgb[(d < ragged) & cream] = (184, 30, 44)
    lip = (np.abs(xx - 546 * k) < 9 * k) & (yy > 578 * k) & (yy < 646 * k)
    rgb[lip] = (172, 26, 38)
    return rgb


def source(src):
    """Colour, and how solid each pixel is. The older paintings have a flat ground instead of a cut-out edge, so it is flooded away from the sides."""
    im = Image.open(SRC / f"{src}.webp")
    if im.mode == "RGBA":
        a = np.array(im)
        return a[..., :3], a[..., 3] / 255.0
    rgb = np.array(im.convert("RGB"))
    ground = np.median(np.concatenate([rgb[:40].reshape(-1, 3), rgb[200:600, :12].reshape(-1, 3)]), axis=0)
    near = np.abs(rgb.astype(int) - ground).max(-1) < 15
    lab, _ = ndimage.label(ndimage.binary_opening(near, iterations=1))
    edge = np.unique(np.concatenate([lab[0], lab[:, 0], lab[:, -1]]))
    out = np.isin(lab, edge[edge > 0])
    solid = ndimage.binary_opening(~ndimage.binary_dilation(out, iterations=1), iterations=2)
    return rgb, ndimage.gaussian_filter(solid.astype(float), 1.0)


def prepare(name, src):
    rgb, a = source(src)
    S = rgb.shape[0]
    if name.startswith("hero"):
        rgb = scar(rgb.copy(), S)
    if name == "hero1":
        rgb = spatter(rgb, S)
    return rgb, a


def shrink(rgb, w, h, colors, seed=1):
    f = 6
    big = np.array(Image.fromarray(rgb).resize((w * f, h * f), Image.LANCZOS))
    pal = hibit.kmeans_palette(big.reshape(-1, 3), colors, seed=seed)
    small = hibit.mode_downsample_blocks(hibit.index_rgb(big, pal).astype(np.int32), f, len(pal), coverage=0.0)
    small = hibit.clean_isolated(small, pal, passes=1)
    return np.asarray(pal, np.uint8)[small]


def bake(name, src, box, size, colors, tag):
    """A square portrait on the plain ground."""
    rgb, al = prepare(name, src)
    rgb = (rgb * al[..., None] + np.array(WALL) * (1 - al[..., None])).astype(np.uint8)
    S = rgb.shape[0]
    x, y, side = box
    x0, y0, n = int(x * S), int(y * S), int(side * S)
    a = rgb[y0:min(S, y0 + n), x0:min(S, x0 + n)]
    Image.fromarray(shrink(a, size, size, colors), "RGB").save(OUT / f"{tag}{name}.png", optimize=True)


def cutin(name, src):
    """The whole bust with nothing behind it, edged in cream like something cut out of a magazine."""
    rgb, al = prepare(name, src)
    S = rgb.shape[0]
    ys = np.where((al > 0.5).any(1))[0]
    top = max(0, ys.min() - 4)
    rgb, al = rgb[top:], al[top:]
    h = TALL
    w = round(S * h / rgb.shape[0])
    rgb = np.where(al[..., None] > 0.5, rgb, 24).astype(np.uint8)
    px = shrink(rgb, w, h, 46)
    solid = np.array(Image.fromarray((al * 255).astype(np.uint8)).resize((w, h), Image.BOX)) > 128
    solid = ndimage.binary_fill_holes(solid) if name not in ("magpie",) else solid
    # four pixels of room all round except underneath, where it runs off the bottom of the panel
    P = 5
    canvas = np.zeros((h + P, w + 2 * P, 4), np.uint8)
    m = np.zeros(canvas.shape[:2], bool)
    m[P:, P:-P] = solid
    disc = lambda r: np.hypot(*np.mgrid[-r:r + 1, -r:r + 1]) <= r + 0.3
    grown = np.pad(m, ((0, 8), (0, 0)), mode="edge")
    cream = ndimage.binary_dilation(grown, disc(3))[:-8]
    dark = ndimage.binary_dilation(grown, disc(4))[:-8]
    canvas[dark] = (16, 11, 22, 255)
    canvas[cream] = (246, 236, 210, 255)
    inner = np.zeros((h + P, w + 2 * P, 3), np.uint8)
    inner[P:, P:-P] = px
    canvas[m, :3] = inner[m]
    canvas[m, 3] = 255
    im = Image.fromarray(canvas, "RGBA")
    im.quantize(64, Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(OUT / f"talk_{name}.png", optimize=True)
    return canvas.shape[1]


def stranger():
    """Whoever keeps texting him: a shape, a collar and nothing else."""
    rgb, al = source("p_alderman")
    S = al.shape[0]
    x, y, side = SMALL["alderman"]
    x0, y0, n = int(x * S), int(y * S), int(side * S)
    a = np.array(Image.fromarray((al[y0:y0 + n, x0:x0 + n] * 255).astype(np.uint8)).resize((56, 56), Image.BOX)) > 128
    out = np.zeros((56, 56, 3), np.uint8)
    yy, xx = np.mgrid[0:56, 0:56]
    out[:] = (92, 20, 40)
    out[(xx + yy) % 8 < 2] = (112, 26, 48)
    rim = ndimage.binary_dilation(a, iterations=1) & ~a
    out[a] = (16, 11, 22)
    out[rim] = (224, 56, 74)
    Image.fromarray(out, "RGB").save(OUT / "p_unknown.png", optimize=True)


if __name__ == "__main__":
    for i in range(4):
        bake(f"hero{i}", f"p_hero{i}", SMALL["hero0"], 56, 30, "p_")
        cutin(f"hero{i}", f"p_hero{i}")
    for n in BOSSES:
        bake(n, f"p_{n}", SMALL[n], 56, 30, "p_")
        bake(n, f"p_{n}", (0.0, 0.0, 1.0), 148, 40, "big_")
        cutin(n, f"p_{n}")
    for n in ("grace", "noor", "haris"):
        bake(n, f"p_{n}", SMALL[n], 56, 30, "p_")
    cutin("haris", "p_haris")
    stranger()
    print("portraits done")
