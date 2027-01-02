"""How to draw the browser version's lights on Roblox.

The browser adds a light to whatever is behind it, and then a shader gives the whole picture the street's colours. Roblox
can only lay one thing over another. So for every light on every street this puts together what is really behind it, works
out how it ought to look, and finds the one colour and strength that come closest when laid over the top.
"""
import json
import pathlib
import subprocess

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
W, H = 640, 360


def smooth(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def grade(look, c):
    """src/view/grade.ts, without what moves."""
    lift, gain, shadow, lit = (np.array(look[k]) for k in ("lift", "gain", "shadow", "light"))
    c = c * gain + lift * (1 - c)
    l = (c @ np.array([0.299, 0.587, 0.114]))[..., None]
    k = look["split"]
    c = c * (1 - k) + (shadow + (lit - shadow) * smooth(0.12, 0.85, l)) * (l + 0.18) * k
    c = ((l + (c - l) * look["sat"]) - 0.42) * look["contrast"] + 0.42
    return np.clip(c, 0, 1)


def rgb(c):
    return np.array([c >> 16 & 255, c >> 8 & 255, c & 255]) / 255


def read():
    got = subprocess.run(["npx", "vite-node", "roblox/tools/streets.ts"], cwd=ROOT, capture_output=True, text=True, check=True)
    return json.loads(got.stdout[got.stdout.index("{"):])


def over(to, im, x, y, tint=None, alpha=1.0):
    """Lay a picture on another with its top left corner at x, y."""
    x0, y0, x1, y1 = max(0, x), max(0, y), min(to.shape[1], x + im.shape[1]), min(to.shape[0], y + im.shape[0])
    if x1 <= x0 or y1 <= y0:
        return
    a = im[y0 - y:y1 - y, x0 - x:x1 - x].astype(float) / 255
    k = a[..., 3:] * alpha
    to[y0:y1, x0:x1] = to[y0:y1, x0:x1] * (1 - k) + a[..., :3] * (1 if tint is None else rgb(tint)) * k


def behind(street, pics, cam, below):
    """What is on the screen behind a light, with the camera at `cam`."""
    to = np.zeros((H, W, 3))
    veil = sum((rgb(h["color"]) * h["a"] for h in street["haze"]), np.zeros(3))
    hazed = False
    for p in sorted(street["pieces"], key=lambda p: p["z"]):
        if p["z"] >= below:
            continue
        if p["z"] > 7.5 and not hazed:
            to[:240], hazed = np.minimum(1, to[:240] + veil), True
        im = pics[p["tex"]]
        h, w = im.shape[:2]
        if p.get("flip"):
            im = im[:, ::-1]
        if "strip" in p:
            left, n = p["x"] - cam * p["sf"], p["strip"]
            first = max(0, int(-left // w))
            for i in range(first, min(int(np.ceil(n / w)), first + W // w + 2)):
                part = im[:, :max(0, min(w, n - i * w))]
                over(to, part, round(left + i * w), round(p["y"] - h), p.get("tint"), p.get("alpha", 1))
        else:
            over(to, im, round(p["x"] - w / 2 - cam * p["sf"]), round(p["y"] - h), p.get("tint"), p.get("alpha", 1))
    if not hazed:
        to[:240] = np.minimum(1, to[:240] + veil)
    if "floor" in pics:
        im = pics["floor"]
        for x in range(-int((20 + cam) % im.shape[1]), W, im.shape[1]):
            over(to, im, x, 232)
        to[236:241] *= 0.72
    return to


def fit(look, scenes, g):
    """The colour, and how many times stronger to draw it."""
    yy, xx = np.mgrid[0:H, 0:W]
    grounds, wants, falls = [], [], []
    for back, x in scenes:
        d = np.sqrt(((xx - x) / g["r"]) ** 2 + ((yy - g["y"]) / (g["r"] * g.get("ry", 1))) ** 2)
        on = d < 1
        f = (1 - d[on]) ** 2.1
        b = back[on]
        grounds.append(grade(look, b))
        wants.append(grade(look, np.minimum(1, b + g["a"] * f[:, None] * rgb(g["color"]))))
        falls.append(f)
    under, want, f = np.concatenate(grounds), np.concatenate(wants), np.concatenate(falls)[:, None]
    best = None
    for k in np.arange(0.5, 3.01, 0.1):
        s = g["a"] * k * f
        if s.max() > 1:
            break
        c = np.clip((s * (want - (1 - s) * under)).sum(0) / (s * s).sum(0), 0, 1)
        off = float((((1 - s) * under + s * c - want) ** 2).sum())
        if best is None or off < best[0]:
            best = (off, c, float(k))
    return best[1], best[2]


def far(street):
    """The pictures that stand behind the haze. It is added to these beforehand, so none of them may also stand in front."""
    back, front = ({p["tex"] for p in street["pieces"] if (p["z"] < 7.5) == side} for side in (True, False))
    assert not back & front, back & front
    return back if street["haze"] else set()


def work(streets, looks, pictures):
    """Give each street its haze, and for the light at x:y the colour and the strength to draw it with."""
    for name, street in streets.items():
        look, out = looks[name], {}
        for g in street["glows"]:
            sf = g["sf"]
            below = 100 if g.get("floor") else 1 if sf < 0.1 else 14
            scenes = []
            for off in (-170, 0, 170) if sf >= 0.1 else (0,):
                cam = max(0, (g["x"] - W / 2 + off) / sf) if off or sf >= 0.1 else 0
                scenes.append((behind(street, pictures[name], cam, below), g["x"] - cam * sf))
            c, k = fit(look, scenes, g)
            out[f"{g['x']}:{g['y']}"] = [round(float(v), 3) for v in c] + [round(k, 2)]
        look["lights"] = out
        look["haze"] = [round(float(v), 4) for v in sum((rgb(h["color"]) * h["a"] for h in street["haze"]), np.zeros(3))]
