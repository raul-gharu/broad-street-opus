"""Crops the stage-list pictures out of full in-game frames and halves them the way pixel art should be halved: the commonest colour wins."""
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
CROPS = {"park": (112, 62), "bullring": (104, 40), "digbeth": (136, 40), "erdington": (150, 62), "ladypool": (150, 62), "broad": (200, 62)}

for name, (x, y) in CROPS.items():
    if sys.argv[1:] and name not in sys.argv[1:]:
        continue
    im = Image.open(ROOT / f"forge-work/shots/thumb_{name}_full.png").convert("RGB")
    im = im.crop((x, y, x + 400, y + 224))
    q = im.quantize(64, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    a = np.asarray(q).reshape(112, 2, 200, 2).transpose(0, 2, 1, 3).reshape(112, 200, 4)
    # the most frequent of the four; ties go to the darker, so outlines survive
    pal = np.asarray(q.getpalette()).reshape(-1, 3)
    lum = pal @ [0.3, 0.59, 0.11]
    n = (a[..., None] == a[..., None, :]).sum(-1) * 1000 - lum[a]
    out = np.take_along_axis(a, n.argmax(-1)[..., None], -1)[..., 0].astype(np.uint8)
    t = Image.fromarray(out, "P")
    t.putpalette(q.getpalette())
    t.convert("RGB").quantize(64, dither=Image.Dither.NONE).save(ROOT / f"public/assets/ui/thumb_{name}.png", optimize=True)
    print(name, (ROOT / f"public/assets/ui/thumb_{name}.png").stat().st_size, "bytes")
