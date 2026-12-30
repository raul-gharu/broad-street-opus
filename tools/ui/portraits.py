"""HUD portraits: hero in four suit states and three bosses, at two sizes, through forge_hibit."""
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/scenery"))
sys.path.insert(0, str(ROOT / ".agents/skills/generate2dsprite/scripts"))
import forge_hibit as hibit  # noqa: E402

SRC = ROOT / "assets/source"
OUT = ROOT / "public/assets/ui"
# crop as (x, y, side) fractions of the square source: tight on the face for the small size
SMALL = {"hero0": (0.10, 0.05, 0.90), "anvil": (0.16, 0.06, 0.80), "magpie": (0.10, 0.05, 0.80), "sable": (0.13, 0.05, 0.80)}


def scar(rgb, box, S):
    """The brow scar, drawn on the source at the place the eyebrow really is, so every size shows it."""
    x, y, side = box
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


def bake(name, src, box, size, colors, tag):
    a = np.array(Image.open(SRC / f"{src}.webp").convert("RGB"))
    S = a.shape[0]
    if name.startswith("hero"):
        a = scar(a.copy(), box, S)
    if name == "hero1":
        a = spatter(a, S)
    x, y, side = box
    x0, y0, n = int(x * S), int(y * S), int(side * S)
    a = a[y0:min(S, y0 + n), x0:min(S, x0 + n)]
    f = 6
    big = np.array(Image.fromarray(a).resize((size * f, size * f), Image.LANCZOS))
    pal = hibit.kmeans_palette(big.reshape(-1, 3), colors, seed=1)
    idx = hibit.index_rgb(big, pal)
    small = hibit.mode_downsample_blocks(idx.astype(np.int32), f, len(pal), coverage=0.0)
    small = hibit.clean_isolated(small, pal, passes=1)
    Image.fromarray(np.asarray(pal, np.uint8)[small], "RGB").save(OUT / f"{tag}{name}.png", optimize=True)


for i in range(4):
    bake(f"hero{i}", f"p_hero{i}", SMALL["hero0"], 56, 30, "p_")
    bake(f"hero{i}", f"p_hero{i}", (0.06, 0.0, 0.94), 148, 40, "big_")
for n in ("anvil", "magpie", "sable"):
    bake(n, f"p_{n}", SMALL[n], 56, 30, "p_")
    bake(n, f"p_{n}", (0.0, 0.0, 1.0), 148, 40, "big_")
print("portraits done")
