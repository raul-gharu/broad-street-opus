"""Bitmap fonts from three open-licence pixel families (SIL OFL), each at the size its own grid was drawn for.

White face, darker lower half, near-black outline: tinting colours the face and leaves the outline dark.
Reads the .ttf files unpacked into forge-work/fonts from the @fontsource packages.
"""
import pathlib
from xml.sax.saxutils import quoteattr

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "public/assets/ui"
CH = "".join(chr(c) for c in range(32, 127)) + "\u2019\u00a3\u00b7\u2013\u2192\u2605"
FONTS = [("f8", "silkscreen", 8, 0), ("f18", "jersey-10", 18, 1), ("f27", "jersey-15", 27, 1), ("f41", "jersey-25", 41, 2)]
SPARE = {"\u2192": "->", "\u2605": "*"}


def unpack():
    from fontTools.ttLib import TTFont
    d = ROOT / "forge-work/fonts"
    d.mkdir(parents=True, exist_ok=True)
    for f in (ROOT / "node_modules/@fontsource").glob("*/files/*-latin-400-normal.woff2"):
        t = TTFont(f)
        t.flavor = None
        t.save(d / f.name.replace("-latin-400-normal.woff2", ".ttf"))


def bake(key, face, size, spread):
    font = ImageFont.truetype(str(ROOT / f"forge-work/fonts/{face}.ttf"), size)
    asc, desc = font.getmetrics()
    cells = []
    for ch in CH:
        s = SPARE.get(ch, ch)
        adv = round(font.getlength(s))
        im = Image.new("L", (adv + 12, asc + desc + 8), 0)
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        d.text((5, 3), s, font=font, fill=255)
        cells.append((ch, adv, np.array(im) > 127))
    W = 512
    x = y = 1
    rows = 0
    place = []
    for ch, adv, m in cells:
        o = ndimage.binary_dilation(m, np.ones((3, 3)))
        ys, xs = np.where(o) if o.any() else (np.array([0]), np.array([0]))
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        w, h = x1 - x0, y1 - y0
        if x + w + 1 > W:
            x, y, rows = 1, y + rows + 1, 0
        place.append((ch, adv, m[y0:y1, x0:x1], o[y0:y1, x0:x1], x, y, x0 - 5, y0 - 3))
        x += w + 1
        rows = max(rows, h)
    H = y + rows + 1
    sheet = np.zeros((H, W, 4), np.uint8)
    lines = []
    cap = font.getbbox("H")
    mid = (cap[1] + cap[3]) / 2 + 3
    for ch, adv, m, o, px, py, ox, oy in place:
        h, w = m.shape
        cell = sheet[py:py + h, px:px + w]
        cell[o] = (18, 12, 24, 255)
        yy = np.arange(h)[:, None] + oy + 3
        cell[m] = (255, 255, 255, 255)
        if size > 8:
            cell[m & (yy >= mid)] = (214, 208, 224, 255)
        lines.append(f'<char id="{ord(ch)}" x="{px}" y="{py}" width="{w}" height="{h}" xoffset="{ox}" yoffset="{oy}" xadvance="{adv + spread}" page="0" chnl="15"/>')
    Image.fromarray(sheet, "RGBA").save(OUT / f"{key}.png", optimize=True)
    xml = f'<?xml version="1.0"?><font><info face={quoteattr(key)} size="{size}"/><common lineHeight="{asc + desc}" base="{asc}" scaleW="{W}" scaleH="{H}" pages="1"/><pages><page id="0" file="{key}.png"/></pages><chars count="{len(lines)}">{"".join(lines)}</chars></font>'
    (OUT / f"{key}.xml").write_text(xml)
    print(key, W, H, "line", asc + desc)


if __name__ == "__main__":
    unpack()
    for f in FONTS:
        bake(*f)
