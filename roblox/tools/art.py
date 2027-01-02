"""The browser version's own pictures, packed the way Roblox can take them.

Roblox allows a picture to be 1024 x 1024 at most, so every sheet is laid out again on pages of that size or less. Each page
is kept as a list of the colours in it and one number for each pixel. That is small, and it means the game can put a street's
colours on the whole cast by changing the list (see src/show/Art.luau), which is what the browser version's shader does.

    python3 roblox/tools/art.py            writes roblox/build/art
"""
import base64
import json
import pathlib
import re
import shutil
import struct
import sys
import xml.etree.ElementTree as ET

import numpy as np
import zstandard
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

import lights

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "public/assets"
OUT = ROOT / "roblox/build/art"
MOST = 1024
STREETS = ["park", "bullring", "digbeth", "erdington", "ladypool", "broad"]


def load(path):
    a = np.array(Image.open(path).convert("RGBA"))
    a[a[..., 3] == 0] = 0
    return a


# ------------------------------------------------------------------------ fitting frames on a page
class Page:
    """Frames go where they make the skyline rise least."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.line = np.zeros(w, int)

    def put(self, w, h):
        best = None
        if w > self.w:
            return None
        steps = np.unique(np.concatenate([[0], np.where(np.diff(self.line) != 0)[0] + 1]))
        for x in steps:
            for left in (x, x - w):
                if left < 0 or left + w > self.w:
                    continue
                y = int(self.line[left:left + w].max())
                if y + h > self.h:
                    continue
                waste = int((y - self.line[left:left + w]).sum())
                key = (y + h, waste, int(left))
                if best is None or key < best[0]:
                    best = (key, int(left), y)
        if best is None:
            return None
        _, x, y = best
        self.line[x:x + w] = y + h
        return x, y


def fit(sizes, gap):
    """Where each (w, h) goes: page, x, y. The smallest single page that holds them all, or else as few big ones as it takes."""
    order = sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0]))

    def lay(w, h, many):
        pages, where = [Page(w, h)], {}
        for i in order:
            fw, fh = sizes[i][0] + gap * 2, sizes[i][1] + gap * 2
            for n, p in enumerate(pages):
                at = p.put(fw, fh)
                if at:
                    break
            else:
                if not many:
                    return None
                pages.append(Page(w, h))
                n, at = len(pages) - 1, pages[-1].put(fw, fh)
                assert at, f"{sizes[i]} does not fit on a page"
            where[i] = (n, at[0] + gap, at[1] + gap)
        return [(w, int(p.line.max())) for p in pages], where

    best = None
    for w in (128, 256, 384, 512, 640, 768, 896, 1024):
        got = lay(w, MOST, False)
        if got and (best is None or got[0][0][0] * got[0][0][1] < best[0][0][0] * best[0][0][1]):
            best = got
    return best or lay(MOST, MOST, True)


# ------------------------------------------------------------------------ writing pages
index = {"sheets": {}, "keys": {}, "fonts": {}}
total = {"pages": 0, "raw": 0, "kept": 0}


def keep(name, a):
    """One page: how many colours, the colours, then a number for each pixel. No colour at all is always number 0."""
    px = a.reshape(-1, 4).copy().view(np.uint32).reshape(-1)
    u, inv = np.unique(px, return_inverse=True)
    if u[0] != 0:
        u, inv = np.concatenate([[0], u]).astype(np.uint32), inv + 1
    wide = len(u) > 256
    data = struct.pack("<HHHH", a.shape[1], a.shape[0], len(u), 2 if wide else 1) + u.astype("<u4").tobytes() + inv.astype("<u2" if wide else "u1").tobytes()
    small = zstandard.ZstdCompressor(level=22, write_content_size=True).compress(data)
    (OUT / "pages" / f"{name.replace(':', '_')}.txt").write_text(base64.b64encode(small).decode())
    total["pages"] += 1
    total["raw"] += a.shape[0] * a.shape[1] * 4
    total["kept"] += len(small)


def sheet(name, frames, looks, edge=False, far=()):
    """Lay out `frames` (name -> w, h and whatever else is known) once, and draw a set of pages for each look.

    `looks` is page-set name -> a function that gives the pixels of a frame. `edge` runs the outermost pixels of a frame on
    into the gap round it, for scenery that has to meet its neighbour without a line between. The frames in `far` have the
    first pages to themselves."""
    names, pages, where = [], [], {}
    for group in ([n for n in frames if n in far], [n for n in frames if n not in far]):
        if group:
            more, there = fit([(frames[n]["w"], frames[n]["h"]) for n in group], 1)
            where.update({len(names) + i: (p + len(pages), x, y) for i, (p, x, y) in there.items()})
            names += group
            pages += more
            hazy = len(pages) if group[0] in far else 0 if not far else hazy
    rows = {}
    for i, n in enumerate(names):
        p, x, y = where[i]
        f = frames[n]
        rows[n] = {"p": p + 1, "x": x, "y": y, **{k: f[k] for k in ("w", "h", "px", "py", "mx", "my") if k in f}}
    for look, cut in looks.items():
        sheets = [np.zeros((h, w, 4), np.uint8) for w, h in pages]
        for n in names:
            r, im = rows[n], cut(n)
            assert im.shape[:2] == (r["h"], r["w"]), (look, n, im.shape, r)
            to = sheets[r["p"] - 1]
            x, y, w, h = r["x"], r["y"], r["w"], r["h"]
            if edge:
                to[y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(im, ((1, 1), (1, 1), (0, 0)), mode="edge")
            to[y:y + h, x:x + w] = im
        for k, a in enumerate(sheets):
            keep(f"{look}.{k + 1}", a)
    index["sheets"][name] = {"pages": [[w, h] for w, h in pages], "frames": rows, **({"hazy": hazy} if hazy else {})}
    return rows


# ------------------------------------------------------------------------ what there is
def rooftile():
    """src/view/perils.ts draws this one as it goes along. Here it is a picture like the rest."""
    im = Image.new("RGBA", (16, 11), "#1c0e16")
    d = ImageDraw.Draw(im)
    for x, y, w, h, c in ((1, 1, 14, 9, "#8c4030"), (1, 1, 14, 2, "#cc7048"), (1, 8, 14, 2, "#5a2424"), (7, 3, 1, 5, "#5a2424")):
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)
    return np.array(im)


def people():
    for f in sorted((SRC / "sprites").glob("*.json")):
        d = json.loads(f.read_text())
        name = d["name"]
        looks = {}
        for p in sorted((SRC / "sprites").glob(f"{name}-*.png")) + [q for q in [SRC / "sprites" / f"{name}.png"] if q.exists()]:
            a = load(p)
            looks[p.stem] = lambda n, a=a: a[d["frames"][n]["y"]:d["frames"][n]["y"] + d["frames"][n]["h"], d["frames"][n]["x"]:d["frames"][n]["x"] + d["frames"][n]["w"]]
        if name == "props":
            tile, own = rooftile(), looks["props"]
            d["frames"]["rooftile"] = {"w": 16, "h": 11}
            looks["props"] = lambda n: tile if n == "rooftile" else own(n)
            index["keys"]["rooftile"] = {"sheet": "props", "frame": "rooftile"}
        sheet(name, d["frames"], looks)
        for look in looks:
            index["keys"][look] = {"sheet": name}
        if "anims" in d:
            index["sheets"][name]["anims"] = d["anims"]


def scenery(streets):
    """Every street's pictures, and the average colour of its buildings and of its ground."""
    means, pictures = {}, {"title": {"title": load(SRC / "ui/title.png")}}

    def mean(pics):
        px = np.concatenate([a[a[..., 3] > 200][:, :3] for a in pics]).astype(float)
        return [round(float(v) / 255, 3) for v in px.mean(0)]

    for s in STREETS:
        pics = pictures[s] = {p.stem: load(p) for p in sorted((SRC / "scenery" / s).glob("*.png"))}
        if s == "broad":
            pics["sign_bar"] = mocktails()
        # what an added light is on average added to
        means[s] = {"mean": mean([a for n, a in pics.items() if a.shape[1] > 180 and n != "floor"]), "floor": mean([pics["floor"]])}
        sheet(s, {n: {"w": a.shape[1], "h": a.shape[0]} for n, a in pics.items()}, {s: lambda n, pics=pics: pics[n]}, edge=True, far=lights.far(streets[s]))
        for n in pics:
            index["keys"][f"{s}:{n}"] = {"sheet": s, "frame": n}
    means["title"] = {k: mean(pictures["title"].values()) for k in ("mean", "floor")}
    return means, pictures


def mocktails():
    """Roblox allows nothing that sells drink, so one sign on Broad Street says something else there."""
    sys.path.insert(0, str(ROOT / "tools/scenery"))
    import night
    got = {}
    night.put = lambda level, name, im: got.setdefault(name, np.array(im))
    night.neon("broad", "sign_bar", "MOCKTAILS", "#40e0f8", px=18, size="jersey-10")
    a = got["sign_bar"]
    a[a[..., 3] == 0] = 0
    return a


def looks(means):
    """Each street's colours, out of the browser version's shader."""
    out = {}
    text = (ROOT / "src/view/grade.ts").read_text()
    for m in re.finditer(r"(\w+): \{ lift: (\[[^\]]+\]), gain: (\[[^\]]+\]), shadow: (\[[^\]]+\]), light: (\[[^\]]+\]), sat: ([\d.]+), contrast: ([\d.]+), vignette: ([\d.]+), split: ([\d.]+)", text):
        out[m[1]] = {**{k: json.loads(m[i]) for i, k in ((2, "lift"), (3, "gain"), (4, "shadow"), (5, "light"))}, "sat": float(m[6]), "contrast": float(m[7]), "vignette": float(m[8]), "split": float(m[9]), **means[m[1]]}
    assert len(out) == 7, list(out)
    return out


def lettering():
    """The four fonts of the picture, as they are, and the menus' three, which a browser draws at any size it likes."""
    cells = {}
    for f in ("f8", "f18", "f27", "f41"):
        a = load(SRC / f"ui/{f}.png")
        x = ET.parse(SRC / f"ui/{f}.xml").getroot()
        chars = {}
        for c in x.iter("char"):
            g = {k: int(c.get(k)) for k in ("id", "x", "y", "width", "height", "xoffset", "yoffset", "xadvance")}
            cells[f"{f}:{g['id']}"] = a[g["y"]:g["y"] + g["height"], g["x"]:g["x"] + g["width"]]
            chars[g["id"]] = [g["xoffset"], g["yoffset"], g["xadvance"]]
        index["fonts"][f] = {"line": int(x.find("common").get("lineHeight")), "chars": chars}
    return cells


# each font is drawn on a grid of its own, so many units to a square, and is kept at two pixels to the square
FACES = {"j10": ("jersey-10", 1400, 75), "j15": ("jersey-15", 1350, 50), "j25": ("jersey-25", 1230, 30)}
FINE = 2


def faces():
    text = "".join(chr(c) for c in range(32, 127)) + "\u2018\u2019\u201c\u201d\u00a3\u00a9\u00b7\u2013\u00d7"
    cells = {}
    for key, (face, em, square) in FACES.items():
        size = em / square * FINE
        font = ImageFont.truetype(str(ROOT / f"forge-work/fonts/{face}.ttf"), size)
        hhea = TTFont(str(ROOT / f"forge-work/fonts/{face}.ttf"))["hhea"]
        up = round(hhea.ascent / square * FINE, 3)
        top = font.getmetrics()[0]
        chars = {}
        for ch in text:
            l, t, r, b = font.getbbox(ch)
            l, t, r, b = min(l, 0), t, max(r, 1), max(b, t + 1)
            im = Image.new("L", (r - l, b - t), 0)
            ImageDraw.Draw(im).text((-l, -t), ch, font=font, fill=255)
            m = np.array(im)
            cells[f"{key}:{ord(ch)}"] = np.dstack([np.where(m > 0, 255, 0).astype(np.uint8)] * 3 + [m])
            # across, down from the line the letters stand on, and how far on the next one starts
            chars[ord(ch)] = [l, t - top, round(font.getlength(ch), 3)]
        index["fonts"][key] = {"em": round(size, 3), "up": up, "down": round(-hhea.descent / square * FINE, 3), "chars": chars}
    return cells


def soft():
    """The few things that are not made of pixels: light, the dark round the edge of the picture, and slants."""
    def white(a):
        return np.dstack([np.where(a > 0, 255, 0).astype(np.uint8)] * 3 + [np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)])

    def step(lo, hi, v):
        t = np.clip((v - lo) / (hi - lo), 0, 1)
        return t * t * (3 - 2 * t)

    def grid(w, h):
        y, x = np.mgrid[0:h, 0:w]
        return (x + 0.5) / w, (y + 0.5) / h

    u, v = grid(128, 128)
    light = np.clip(1 - np.hypot(u - 0.5, v - 0.5) * 2, 0, 1) ** 2.1
    u, v = grid(160, 90)
    # as in src/view/grade.ts
    d = 2 * ((u - 0.5) ** 2 + ((v - 0.5) * 1.12) ** 2)
    u, v = grid(64, 64)
    disc = np.clip((0.5 - np.hypot(u - 0.5, v - 0.5)) * 64 + 0.5, 0, 1)
    u, v = grid(128, 128)
    # full below a line from the bottom left corner to the top right one
    slope = np.clip((u + v - 1) * 64 + 0.5, 0, 1)
    shapes = {"light": light, "edge": step(0.16, 0.62, d), "rim": step(0.36, 0.95, d), "disc": disc, "slope": slope}
    sheet("soft", {n: {"w": a.shape[1], "h": a.shape[0]} for n, a in shapes.items()}, {"soft": lambda n: white(shapes[n])}, edge=True)
    for n in shapes:
        index["keys"][n] = {"sheet": "soft", "frame": n}


def panels():
    pics = {p.stem: load(p) for p in sorted((SRC / "ui").glob("*.png")) if not re.match(r"f\d+$", p.stem)}
    for big in ("title", "end"):
        a = pics.pop(big)
        sheet(big, {big: {"w": a.shape[1], "h": a.shape[0]}}, {big: lambda n, a=a: a}, edge=True)
        index["keys"][big] = {"sheet": big, "frame": big}
    talk = {n: pics.pop(n) for n in list(pics) if n.startswith("talk_")}
    for name, group in (("talk", talk), ("ui", {**pics, **lettering()}), ("letters", faces())):
        sheet(name, {n: {"w": a.shape[1], "h": a.shape[0]} for n, a in group.items()}, {name: lambda n, group=group: group[n]})
        for n in group:
            if ":" not in n:
                index["keys"][n] = {"sheet": name, "frame": n}


def boxes(text, face="j25", gap=1):
    """Words as the fewest plain boxes, one pixel to a square. For the loading screen, which goes up before any picture."""
    name, em, square = FACES[face]
    font = ImageFont.truetype(str(ROOT / f"forge-work/fonts/{name}.ttf"), em / square)
    out, x = [], 0
    for ch in text:
        l, t, r, b = font.getbbox(ch)
        if r > l and ch != " ":
            im = Image.new("L", (r - l, b - t), 0)
            ImageDraw.Draw(im).text((-l, -t), ch, font=font, fill=255)
            on = np.array(im) > 127
            while on.any():
                # the largest box that starts at the first square left
                y0, x0 = np.argwhere(on)[0]
                best, w = (0, 0, 0), on.shape[1] - x0
                for h in range(1, on.shape[0] - y0 + 1):
                    line = on[y0 + h - 1, x0:x0 + w]
                    w = w if line.all() else int(np.argmin(line))
                    if not w:
                        break
                    best = max(best, (w * h, w, h))
                _, w, h = best
                on[y0:y0 + h, x0:x0 + w] = False
                out.append([int(x + l + x0), int(t + y0), int(w), int(h)])
        x += round(font.getlength(ch)) + gap
    top = min(r[1] for r in out)
    return [[a, b - top, c, d] for a, b, c, d in out]


# ------------------------------------------------------------------------ and what was done with it, in Roblox's language
def lua(v, pad=""):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, list):
        return "{" + ",".join(lua(x) for x in v) + "}"
    return "{" + ",".join(f"{k}={lua(x)}" if isinstance(k, str) and re.fullmatch(r"[A-Za-z_]\w*", k) and k not in ("and", "end", "for", "in", "or", "not", "do", "if") else f"[{lua(k)}]={lua(x)}" for k, x in v.items()) + "}"


if __name__ == "__main__":
    if not (ROOT / "forge-work/fonts").exists():
        sys.path.insert(0, str(ROOT / "tools/ui"))
        import fonts
        fonts.unpack()
    shutil.rmtree(OUT, ignore_errors=True)
    (OUT / "pages").mkdir(parents=True)
    people()
    streets = lights.read()
    means, pictures = scenery(streets)
    index["looks"] = looks(means)
    lights.work(streets, index["looks"], pictures)
    panels()
    soft()
    body = ["--!nocheck", "-- Made by roblox/tools/art.py: where every drawing is on its page. Change that file, not this one.", "local S = {}"]
    for n, s in index["sheets"].items():
        body.append(f"S[{json.dumps(n)}] = {lua(s)}")
    body.append(f"return {{ sheets = S, keys = {lua(index['keys'])}, fonts = {lua(index['fonts'])}, looks = {lua(index['looks'])} }}")
    (OUT / "Sheets.luau").write_text("\n".join(body) + "\n")
    first = ROOT / "roblox/build/First"
    first.mkdir(parents=True, exist_ok=True)
    (first / "Name.luau").write_text(f"-- Made by roblox/tools/art.py. Change that file, not this one.\nreturn {lua(boxes('Broad Street'))}\n")
    for n, s in index["sheets"].items():
        print(f"{n:10s} {s['pages']}")
    print(f"{total['pages']} pages, {total['raw'] / 1e6:.0f} MB of pixels kept in {total['kept'] / 1e6:.2f} MB; index {(OUT / 'Sheets.luau').stat().st_size} characters")
