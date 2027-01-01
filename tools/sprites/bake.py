"""Bake one fighter into a packed sheet, one PNG per variant (blood tier or level colourway) and a shared JSON.

    python bake.py hero            four suits: clean, tier 1, tier 2, tier 3
    python bake.py brawler         one look per level: colours, and where cast.WAYS says so, another cut of clothes or hair
    python bake.py anvil           one sheet

Each attack also gets a motion arc, traced from where the fist, foot or weapon really travelled.
"""
from __future__ import annotations

import copy
import json
import math
import pathlib
import sys
import time

import numpy as np
from PIL import Image, ImageDraw

import cast
import moves
from fighter import ROOT, SS, Fighter, clean, colourise, downsample_index, finish, hibit, outline
from rig import CAM_ELEV, D

PPM = 54.0
OUT = ROOT / "public/assets/sprites"
WORK = ROOT / "forge-work/sprites"
C = np.array([[1, 0, 0], [0, math.cos(CAM_ELEV), -math.sin(CAM_ELEV)], [0, math.sin(CAM_ELEV), math.cos(CAM_ELEV)]])

# animation -> [(joint at the striking end, joint it swings from, width)]
ARCS = {
    "hero": dict(cross=[("wrR", "elR", 0.35)], hook=[("wrL", "elL", 0.6)], uppercut=[("wrR", "elR", 0.75)], elbow=[("elR", "shR", 0.7)], lowkick=[("anR", "knR", 0.6)],
                 roundhouse=[("anR", "knR", 0.85)], spinkick=[("anR", "knR", 0.8)], airkick=[("anR", "knR", 0.5)], airfist=[("wrR", "elR", 0.7)], flyknee=[("knR", "hipR", 0.5)],
                 knee=[("knR", "hipR", 0.5)], throw=[("wrR", "elR", 0.7)], gunfu=[("wrR", "elR", 0.6)]),
    "brawler": dict(swing=[("wrR", "elR", 0.75)], jab=[("wrL", "elL", 0.3)]),
    "striker": dict(jab=[("wrL", "elL", 0.3), ("wrR", "elR", 0.3)], frontkick=[("anR", "knR", 0.5)], jumpkick=[("anR", "knR", 0.5)]),
    "thug": dict(smash=[("tipR", "gripR", 0.8)], swing=[("tipR", "gripR", 0.8)]),
    "gunman": dict(whip=[("wrR", "elR", 0.7)]),
    "anvil": dict(backhand=[("wrL", "elL", 0.7)], haymaker=[("wrR", "elR", 0.8)], leap=[("wrR", "elR", 0.4)]),
    "magpie": dict(twin=[("tipR", "gripR", 0.9), ("tipL", "gripL", 0.9)], cross=[("tipR", "gripR", 0.95), ("tipL", "gripL", 0.95)], riposte=[("tipR", "gripR", 0.9)], dash=[("tipR", "gripR", 0.4)]),
    "fiend": dict(flail=[("wrR", "elR", 0.6), ("wrL", "elL", 0.6)], lunge=[("wrR", "elR", 0.3)]),
    "gauntlet": dict(backfist=[("wrR", "elR", 0.9)], hammer=[("wrR", "elR", 0.9)], hurl=[("wrR", "elR", 0.8)], grasp=[("wrR", "elR", 0.5)]),
    "tempest": dict(combo=[("anR", "knR", 0.8)], sweep=[("anR", "knR", 0.8)], axe=[("anR", "knR", 0.6)]),
    "alderman": dict(strike=[("tipR", "gripR", 0.7)], thrust=[("tipR", "gripR", 0.3)], riposte=[("tipR", "gripR", 0.7)], slash=[("tipR", "gripR", 0.95)], flurry=[("tipR", "gripR", 0.95)], dash=[("tipR", "gripR", 0.3)]),
    "sable": dict(string=[("wrL", "elL", 0.4), ("elR", "shR", 0.7), ("anR", "knR", 0.8)], whip=[("wrR", "elR", 0.7)]),
}
BOX = {"fiend": (196, 156, 92, 130), "gauntlet": (216, 196, 100, 142), "tempest": (200, 176, 94, 134), "alderman": (250, 226, 116, 146), "anvil": (240, 200, 108, 166), "thug": (220, 206, 106, 142), "magpie": (208, 196, 100, 138), "sable": (184, 160, 86, 130), "gunman": (184, 160, 86, 130)}
FLASH = [(255, 255, 255), (255, 244, 214), (255, 214, 140)]


def to_px(f, p, q, ox, oy):
    """World joint -> output pixel, through the same camera as the renderer."""
    c = C @ np.asarray(p, float)
    return ox + c[0] * PPM, oy - c[1] * PPM, c[2]


def trace(f, a, ox, oy):
    """Joint positions at quarter-tick steps for a whole animation."""
    from rig import lerp_pose
    pts = []
    n = len(a.seq) - 1
    for i in range(n * 4 + 1):
        t = i / 4
        k = min(int(t), n - 1)
        pose = lerp_pose(a.seq[k], a.seq[k + 1], t - k)
        f.tie_a, f.blink, f.snarl = 0, 0, 0
        f.build(pose)
        pts.append({j: to_px(f, v, pose, ox, oy) for j, v in f.joints.items()})
    return pts


def arc(pts, tick, specs, w, h):
    """Ribbon swept over the last few ticks, thick at the leading edge and thinning behind it."""
    S = 4
    ink = Image.new("L", (w * S, h * S), 0)
    d = ImageDraw.Draw(ink)
    drawn = False
    end = min(tick * 4 + 2, len(pts) - 1)
    for tip, root, width in specs:
        if tip not in pts[0]:
            continue
        tail = 15
        idx = range(max(0, end - tail), end + 1)
        P = np.array([pts[i][tip][:2] for i in idx])
        R = np.array([pts[i][root][:2] for i in idx])
        if len(P) < 4:
            continue
        travel = np.linalg.norm(np.diff(P, axis=0), axis=1).sum()
        if travel < 17:
            continue
        # push the ribbon just past the limb so it frames the strike
        ext = P + (P - R) * 0.10
        u = np.linspace(0, 1, len(P))
        inner = ext + (R - ext) * (width * u ** 1.3)[:, None]
        for lo, val in ((0.0, 90), (0.30, 170), (0.62, 255)):
            keep = u >= lo - 1e-6
            if keep.sum() < 3:
                continue
            a_ = ext[keep]
            shrink = 1.0 if lo == 0 else 0.72 if lo < 0.5 else 0.40
            b_ = ext[keep] + (inner[keep] - ext[keep]) * shrink
            poly = [tuple(p * S) for p in np.concatenate([a_, b_[::-1]])]
            d.polygon(poly, fill=val)
            drawn = True
    if not drawn:
        return None
    a = np.array(ink)
    idx = np.where(a > 200, 0, np.where(a > 130, 1, np.where(a > 40, 2, -1)))
    small = hibit.mode_downsample_blocks(idx.astype(np.int32), S, 3, coverage=0.42)
    if (small >= 0).sum() < 14:
        return None
    # the tail breaks up into speed dashes instead of ending in a hard wedge
    yy, xx = np.mgrid[0:h, 0:w]
    small = np.where((small == 2) & ((xx + yy * 2) % 5 == 0), -1, small)
    out = np.zeros((h, w, 4), np.uint8)
    for i, c in enumerate(FLASH):
        out[small == i, :3] = c
        out[small == i, 3] = 255
    return out


def trim(m):
    ys, xs = np.where(m)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def pack(sizes, width=1024, pad=2):
    order = sorted(range(len(sizes)), key=lambda i: (-sizes[i][1], -sizes[i][0]))
    x = y = pad
    shelf = 0
    pos = [None] * len(sizes)
    for i in order:
        w, h = sizes[i]
        if x + w + pad > width:
            x, y, shelf = pad, y + shelf + pad, 0
        pos[i] = (x, y)
        x += w + pad
        shelf = max(shelf, h)
    H = y + shelf + pad
    return pos, H


def main(who):
    t0 = time.time()
    spec = getattr(cast, who.upper())
    A = getattr(moves, who)()
    w, h, ox, oy = BOX.get(who, (176, 144, 80, 126))
    f = Fighter(spec)
    first = min(lv for lv in cast.WAYS if who in cast.WAYS[lv]) - 1 if any(who in w for w in cast.WAYS.values()) else 1
    if who == "hero":
        variants = [(str(t), spec, t, False) for t in range(4)]
    else:
        variants = [(str(first), spec, 0, False)]
        for lv, ways in cast.WAYS.items():
            if who not in ways:
                continue
            s2 = copy.deepcopy(spec)
            own = ways[who].get("spec", {})
            s2.ramps.update({k: v for k, v in ways[who].items() if k != "spec"})
            for k, v in own.items():
                setattr(s2, k, v)
            variants.append((str(lv), s2, 0, bool(own)))
    frames, imgs = {}, {v[0]: [] for v in variants}
    fx_imgs, fx_meta = [], []
    anims = {}
    names, seen = [], {}
    for a in A:
        f.armed = a.armed if a.armed is not None else spec.weapon
        pts = trace(f, a, ox, oy) if a.name in ARCS.get(who, {}) and a.seq else None
        ids = []
        for i, pose in enumerate(a.poses):
            key = (repr(sorted(pose.__dict__.items())), f.armed)
            if key in seen:
                ids.append(seen[key])
                continue
            base = f.frame(pose, w, h, ox, oy, PPM)
            muzzle = to_px(f, f.joints["muzzle"], pose, ox, oy) if "muzzle" in f.joints and f.armed == "pistol" else None
            name = f"{a.name}{i}"
            drawn = []
            for vn, vs, tier, own in variants:
                f.s = vs
                P, B = f.frame(pose, w, h, ox, oy, PPM) if own else base
                idx, part = f.flat(P, B, tier)
                small, _ = finish(f, idx, part, B.depth, B.who >= 0)
                drawn.append(outline(clean(colourise(f, small)), OUTLINE.get(who, (24, 16, 26))))
            f.s = spec
            # every look shares one layout, so each box has to hold the widest of them
            b = np.array([trim(d[..., 3] > 0) for d in drawn])
            x0, y0, x1, y1 = b[:, 0].min(), b[:, 1].min(), b[:, 2].max(), b[:, 3].max()
            assert x0 > 0 and y0 > 0 and x1 < w and y1 < h, f"{who} {name} touches the canvas edge {(x0, y0, x1, y1)}"
            for (vn, *_), rgba in zip(variants, drawn):
                imgs[vn].append(rgba[y0:y1, x0:x1])
            meta = dict(w=int(x1 - x0), h=int(y1 - y0), px=int(ox - x0), py=int(oy - y0))
            if muzzle:
                meta["mx"], meta["my"] = round(muzzle[0] - ox), round(muzzle[1] - oy)
            frames[name] = meta
            names.append(name)
            seen[key] = name
            ids.append(name)
        arcs = {}
        if pts:
            for i, tk in enumerate(a.at):
                im = arc(pts, tk, ARCS[who][a.name], w, h)
                if im is not None:
                    x0, y0, x1, y1 = trim(im[..., 3] > 0)
                    fx_imgs.append(im[y0:y1, x0:x1])
                    fx_meta.append(dict(w=int(x1 - x0), h=int(y1 - y0), px=int(ox - x0), py=int(oy - y0)))
                    arcs[i] = f"arc_{a.name}{i}"
                    frames[arcs[i]] = fx_meta[-1]
                    names.append(arcs[i])
                    for v in imgs.values():
                        v.append(fx_imgs[-1])
        anims[a.name] = dict(total=a.total, at=a.at, frames=ids, loop=a.loop, **({"arcs": arcs} if arcs else {}))
    pos, H = pack([(frames[n]["w"], frames[n]["h"]) for n in names], 512 if len(names) < 40 else 1024)
    W = 512 if len(names) < 40 else 1024
    for n, (x, y) in zip(names, pos):
        frames[n]["x"], frames[n]["y"] = x, y
    OUT.mkdir(parents=True, exist_ok=True)
    WORK.mkdir(parents=True, exist_ok=True)
    for vn, lst in imgs.items():
        sheet = np.zeros((H, W, 4), np.uint8)
        for im, (x, y) in zip(lst, pos):
            sheet[y:y + im.shape[0], x:x + im.shape[1]] = im
        Image.fromarray(sheet, "RGBA").save(OUT / f"{who}-{vn}.png", optimize=True)
    (OUT / f"{who}.json").write_text(json.dumps(dict(name=who, frames=frames, anims=anims), separators=(",", ":")))
    print(who, len(names), "frames", f"{W}x{H}", round(time.time() - t0, 1), "s", flush=True)


OUTLINE = {"alderman": (14, 10, 26), "gauntlet": (16, 18, 24), "magpie": (16, 16, 40), "sable": (22, 10, 34), "gunman": (18, 16, 24)}

if __name__ == "__main__":
    for who in sys.argv[1:]:
        main(who)
