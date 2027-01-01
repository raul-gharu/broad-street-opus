"""Hair, armour, faces and weapons used only by the later stages' fighters. Called from fighter.py with the Fighter as `f`."""
from __future__ import annotations

import math

import numpy as np

from rig import Rpitch, unit


def hair(f, P, H, at, Rh, h, k, q) -> None:
    if H == "wild":
        # patchy, unwashed and standing up in clumps; the clumps shiver with the pose
        P.ell(at(-0.022, 0.142, 0), Rh, (0.104 * h, 0.094 * h, 0.088 * h), 45, 0.02 * k, "hair", "hair", 9)
        r = np.random.default_rng(4)
        for i in range(15):
            a, b = r.uniform(-1.9, 1.5), r.uniform(-1.1, 1.1)
            d = np.array([-math.sin(a) * math.cos(b), math.cos(a) * math.cos(b), math.sin(b)])
            d[0] -= 0.25
            root = np.array([-0.020, 0.140, 0]) + d * np.array([0.085, 0.080, 0.075])
            tip = root + unit(d + r.uniform(-0.5, 0.5, 3) + np.array([-q.tail * 0.012, 0.1, 0])) * r.uniform(0.055, 0.115)
            P.cone(at(*root), at(*tip), 0.026 * h, 0.006 * h, 45, 0.012 * k, "hair", "hair", 9)
    elif H == "tied":
        # swept back hard and knotted low, with two strands that got away
        P.ell(at(-0.030, 0.150, 0), Rh, (0.100 * h, 0.088 * h, 0.089 * h), 45, 0.03 * k, "hair", "hair", 9)
        P.cone(at(0.060, 0.212, 0), at(-0.100, 0.180, 0), 0.020 * h, 0.040 * h, 45, 0.03 * k, "hair", "hair", 9, scale=(1, 1, 1.8))
        a = at(-0.110, 0.100, 0)
        t = Rh @ Rpitch(-q.tail * 1.1 - 6)
        P.cone(a, a - t @ np.array([0.05 * h, 0.14 * h, 0]), 0.030 * h, 0.036 * h, 46, 0.02 * k, "hair", "hair", 9)
        P.cone(a - t @ np.array([0.05 * h, 0.14 * h, 0]), a - t @ np.array([0.06 * h, 0.32 * h, 0]), 0.036 * h, 0.010 * h, 46, 0.02 * k, "hair", "hair", 9)
        for sd in (-1, 1):
            P.cone(at(0.070, 0.190, 0.060 * sd), at(0.072, 0.050, 0.082 * sd), 0.011 * h, 0.005 * h, 45, 0.004 * k, "hair", "hair", 9)
    elif H == "curls":
        # long and loose on top, shaved at the sides, blown back
        P.ell(at(-0.026, 0.152, 0), Rh, (0.092 * h, 0.080 * h, 0.080 * h), 45, 0.02 * k, "hair", "hair", 9)
        r = np.random.default_rng(11)
        for i in range(17):
            u = i / 16
            x, z = 0.100 - 0.190 * u, r.uniform(-0.055, 0.055)
            y = 0.212 + 0.026 * math.sin(u * math.pi) + r.uniform(-0.008, 0.020) - 0.04 * max(0, u - 0.7)
            P.ell(at(x - q.tail * 0.0005 * u, y, z), Rh, (r.uniform(0.024, 0.036) * h,) * 3, 45, 0.006 * k, "hair", "hair", 9)
        for z in (-0.04, 0.0, 0.045):
            P.cone(at(0.085, 0.214, z), at(0.118, 0.168 + abs(z) * 0.4, z * 1.25), 0.022 * h, 0.010 * h, 45, 0.006 * k, "hair", "hair", 9)
    elif H == "balding":
        for sd in (-1, 1):
            P.ell(at(-0.050, 0.110, 0.058 * sd), Rh, (0.060 * h, 0.052 * h, 0.032 * h), 45, 0.02 * k, "hair", "hair", 9)
        P.ell(at(-0.075, 0.112, 0), Rh, (0.046 * h, 0.056 * h, 0.070 * h), 45, 0.02 * k, "hair", "hair", 9)


def gauntlet(f, P, el, wr, Rf, c, a, h, k, g, hint) -> None:
    """One steel glove to the elbow: a flared cuff, three overlapping plates and a fist like a brick."""
    d = wr - el
    P.cone(el + d * 0.06, el + d * 0.30, 0.104 * a, 0.082 * a, g + 1, 0.008 * k, "plate", "steel", 8, hint=hint)
    P.cone(el + d * 0.26, el + d * 0.62, 0.086 * a, 0.074 * a, g + 1, 0.004 * k, "plate", "steel", 8, hint=hint)
    P.cone(el + d * 0.58, el + d * 0.98, 0.078 * a, 0.066 * a, g + 1, 0.004 * k, "plate", "steel", 8, hint=hint)
    P.box(c, Rf, (0.080 * h, 0.076 * h, 0.074 * h), 0.024 * h, g + 2, 0.008 * k, "plate", "steel", 8)
    for z in (-0.034, 0.0, 0.034):
        P.ell(c + Rf @ np.array([0.050 * h, 0.062 * h, z * 1.25 * h]), Rf, (0.028 * h, 0.027 * h, 0.022 * h), g + 2, 0.004 * k, "plate", "steel", 8)


def weapon(f, P, held, side, c, Rf, k, g) -> bool:
    if side != "R" or held not in ("cane", "sword"):
        return False
    at = lambda x, y=0.0, z=0.0: c + Rf @ np.array([x * k, y * k, z * k])
    if held == "cane":
        a, b = at(-0.09), at(0.80)
        P.cone(a, b, 0.0165 * k, 0.0130 * k, g + 4, 0, "cane", "cane", 8)
        P.ell(a, Rf, (0.034 * k, 0.030 * k, 0.030 * k), g + 4, 0.004 * k, "knob", "steel", 8)
        P.cone(at(0.76), b, 0.0165 * k, 0.0150 * k, g + 5, 0, "knob", "steel", 8)
    else:
        a, b = at(-0.10), at(0.90)
        P.cone(a, at(0.03), 0.0165 * k, 0.0165 * k, g + 4, 0, "cane", "cane", 8)
        P.ell(a, Rf, (0.030 * k, 0.028 * k, 0.028 * k), g + 4, 0.004 * k, "knob", "steel", 8)
        P.ell(at(0.04), Rf, (0.012 * k, 0.040 * k, 0.040 * k), g + 4, 0.002 * k, "knob", "steel", 8)
        P.cone(at(0.05), b, 0.0150 * k, 0.0060 * k, g + 5, 0, "blade", "blade", 8, scale=(1, 1, 0.7))
    f.joints["tip" + side], f.joints["grip" + side] = b, a
    return True


def wild_eyes(f, fr, X, Y, Z, mm, tt, mi) -> None:
    """Eyes wide open all the way round, pinprick pupils, sunken sockets, and a mouth with gaps in it."""
    for sd in (-1, 1):
        zc = 0.038 * sd
        q = np.hypot((Y - 0.106) / 0.027, (Z - zc) / 0.027)
        sock = fr & (q < 1.35)
        tt[sock] = np.minimum(tt[sock], 1)
        eye = fr & (q < 0.96)
        if f.blink < 0.5:
            mm[eye] = mi["eye"]
            tt[eye] = 3
            pupil = fr & (np.hypot((Y - 0.106) / 0.0125, (Z - zc - 0.002) / 0.0120) < 1)
            mm[pupil] = mi["eye"]
            tt[pupil] = 0
        else:
            tt[eye] = 0
    wide = 0.014 if f.snarl < 0.5 else 0.030
    mouth = fr & (np.abs(Y - 0.030) < wide) & (np.abs(Z) < 0.040)
    mm[mouth] = mi["eye"]
    tt[mouth] = 0
    teeth = mouth & (Y > 0.030 + wide * 0.35) & (np.sin(Z * 260 + 1.2) > -0.1)
    tt[teeth] = 3


def chain(f, role, u, v, front, mm, tt, mi) -> None:
    """The gold chain of office: a U of links across the chest with a badge at the bottom."""
    if role not in ("chest", "waist") or "gold" not in mi:
        return
    y = -0.050 + 0.150 * np.clip(np.abs(u) / 0.118, 0, 1.3) ** 1.7
    link = front & (np.abs(v - y) < 0.0135)
    mm[link] = mi["gold"]
    tt[link] = np.where(np.sin(u[link] * 210) > -0.2, 3, 1)
    badge = front & (np.hypot(u / 0.030, (v + 0.070) / 0.034) < 1)
    mm[badge] = mi["gold"]
    tt[badge] = np.where(np.hypot(u[badge] / 0.030, (v[badge] + 0.070) / 0.034) < 0.55, 4, 2)


def bomber(f, role, u, v, front, mm, tt, mi) -> None:
    """A bomber jacket worn open over a vest."""
    w = np.interp(v, [-0.20, 0.00, 0.14], [0.040, 0.058, 0.084])
    op = front & (np.abs(u) < w)
    mm[op] = mi["shirt"]
    bare = op & (v > 0.060) & (np.abs(u) < (v - 0.045) * 0.9)
    mm[bare] = mi["skin"]
    e = front & ~op & (np.abs(u) < w + 0.020)
    mm[e] = mi["trim"]
    tt[e] = np.maximum(tt[e], 2)


def plates(l, n, tt, k) -> None:
    """Dents, seams and a hard shine on steel."""
    seam = np.abs(np.sin(l[:, 1] / k * 46)) < 0.12
    tt[seam] = np.minimum(tt[seam], 1)
    hot = n[:, 1] > 0.72
    tt[hot] = np.minimum(tt[hot] + 1, 4)
