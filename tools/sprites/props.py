"""Nineteen destructible props (intact, damaged, wrecked) and six pickups, modelled with the same renderer, light and
hi-bit finish as the fighters so they sit in the same world.

    python props.py            -> public/assets/sprites/props.png + props.json
"""
from __future__ import annotations

import json
import math

import numpy as np
from PIL import Image

from bake import OUT, pack, trim
from fighter import SS, Fighter, Spec, clean, colourise, finish, outline, ramp
from rig import Pose, Prims, Rpitch, Rroll, Ryaw, raster

PPM = 54.0
R = dict(
    wood=ramp("#3a1d14", "#69381f", "#a5653a", "#cf9358", "#ecbd84"), pale=ramp("#5a3a22", "#8f6238", "#c99a5c", "#e8c488", "#fbe3b4"),
    green=ramp("#06201c", "#0c3a30", "#155a45", "#2b8262", "#5cb088"), gold=ramp("#4e2e0c", "#8a5a14", "#cf9a2c", "#f4cc5c", "#fff0a8"),
    iron=ramp("#101018", "#1e1f2a", "#343644", "#565a6c", "#8a90a2"), steel=ramp("#38404e", "#5e6a7c", "#97a6b8", "#d2dde8", "#ffffff"),
    bronze=ramp("#2c160c", "#5a3216", "#935a28", "#cc8c44", "#f4c47c"), cobalt=ramp("#0c1c52", "#143080", "#1f4cb8", "#4a80e4", "#90b8ff"),
    blue=ramp("#0c2238", "#143c5c", "#1f6088", "#3e8cb4", "#7cc0dc"), rust=ramp("#2c1008", "#58220e", "#8c3c18", "#c0622c", "#e89454"),
    red=ramp("#3c0a10", "#6c1218", "#a82026", "#d8443c", "#f48068"), yellow=ramp("#4e3406", "#8c640a", "#d8a414", "#f8d43c", "#fff090"),
    bin=ramp("#0c1410", "#18281e", "#28402f", "#426148", "#688a6c"), rubber=ramp("#08080c", "#101016", "#1c1c26", "#30303e", "#4a4a5c"),
    orange=ramp("#5a2006", "#9c4208", "#e47a14", "#ffa83c", "#ffd48c"), apple=ramp("#2c3a08", "#4e6a10", "#86a820", "#b8d44c", "#e4f090"),
    dark=ramp("#07060a", "#0c0a10", "#141118", "#1e1a24", "#2a2430"), cream=ramp("#8a6a50", "#bf9c78", "#ecd8b0", "#fff2d4", "#ffffff"),
    crust=ramp("#5c280c", "#94501a", "#d08a34", "#f0b85c", "#ffe09c"), curry=ramp("#6a1c06", "#a43c0a", "#e06c14", "#ff9c34", "#ffcc78"),
    glass=ramp("#1c2c14", "#2e4a1e", "#4a7430", "#7cac50", "#c4e490"), paper=ramp("#8c8890", "#bcb8bc", "#eae4dc", "#ffffff", "#ffffff"),
    notes=ramp("#12341c", "#1e5a30", "#34884a", "#64b872", "#a8e4a8"), bacon=ramp("#5c1418", "#96282a", "#d05048", "#f08c78", "#ffc4b0"),
    gun=ramp("#0c0c12", "#1c1d26", "#3a3d4a", "#747a8a", "#c4ccd8"), pink=ramp("#4c0c38", "#861658", "#cc2c86", "#f468b0", "#ffb8dc"), violet=ramp("#240c48", "#421a80", "#6c34b8", "#9c64e4", "#d0a4ff"),
)
I = np.eye(3)


class Thing(Fighter):
    def __init__(self):
        super().__init__(Spec(ramps=R))
        self.tie_a = self.blink = self.snarl = 0

    def decal(self, *a):
        pass


F = Thing()


def shoot(P, w, h, ox, oy, ppm=PPM, line=(24, 16, 26)):
    rows = P.camera_rows()
    P.now = rows
    B = raster(P, rows, w, h, ox, oy, ppm, SS)
    idx, part = F.flat(P, B)
    small, _ = finish(F, idx, part, B.depth, B.who >= 0)
    return outline(clean(colourise(F, small)), line)


class Kit:
    """Collects parts, then knocks them about."""

    def __init__(self):
        self.parts = []

    def box(self, c, h, mat, rot=(0, 0, 0), rnd=0.006, g=None):
        self.parts.append(["box", np.array(c, float), Ryaw(rot[0]) @ Rpitch(rot[1]) @ Rroll(rot[2]), h, mat, rnd])
        return self

    def tube(self, a, b, r1, r2, mat):
        self.parts.append(["tube", np.array(a, float), np.array(b, float), (r1, r2), mat, 0])
        return self

    def cyl(self, c, h, r1, r2, mat, rot=(0, 0, 0), rnd=0.008, sc=(1, 1, 1)):
        self.parts.append(["cyl", np.array(c, float), Ryaw(rot[0]) @ Rpitch(rot[1]) @ Rroll(rot[2]), (h, r1, r2), mat, rnd, sc])
        return self

    def ball(self, c, r, mat):
        self.parts.append(["ball", np.array(c, float), I, (r, r, r) if np.isscalar(r) else r, mat, 0])
        return self

    def prims(self, shift=None):
        P = Prims()
        for i, p in enumerate(self.parts):
            g, part = i, 100 + i
            d, T = (np.zeros(3), I) if shift is None else shift(i, p)
            if T is None:
                continue
            if p[0] == "box":
                P.box(p[1] + d, T @ p[2], p[3], min(p[5], min(p[3]) * 0.95), g, 0, "x", p[4], part)
            elif p[0] == "tube":
                m = (p[1] + p[2]) / 2
                P.cone(m + d + T @ (p[1] - m), m + d + T @ (p[2] - m), *p[3], g, 0, "x", p[4], part)
            elif p[0] == "cyl":
                P.frustum(p[1] + d, T @ p[2], p[3][0], p[3][1], p[3][2], p[5], p[6], g, 0, "x", p[4], part)
            else:
                P.ell(p[1] + d, T, p[3], g, 0, "x", p[4], part)
        return P

    def damaged(self, seed, loose=0.35, throw=0.05, turn=16):
        r = np.random.default_rng(seed)
        pick = r.random(len(self.parts)) < loose
        off = r.normal(0, throw, (len(self.parts), 3))
        rot = r.normal(0, turn, (len(self.parts), 3))

        def f(i, p):
            if not pick[i]:
                return np.zeros(3), I
            o = off[i].copy()
            o[1] = -abs(o[1]) * 0.4
            return o, Ryaw(rot[i, 0]) @ Rpitch(rot[i, 1]) @ Rroll(rot[i, 2] * 0.6)
        return self.prims(f)

    def wrecked(self, seed, spread=1.0, lose=0.2, flat=0.10):
        r = np.random.default_rng(seed)
        n = len(self.parts)
        gone = r.random(n) < lose

        def f(i, p):
            if gone[i]:
                return np.zeros(3), None
            c = p[1] if p[0] != "tube" else (p[1] + p[2]) / 2
            o = np.array([c[0] * 0.5 * spread + r.normal(0, 0.12 * spread), -c[1] + flat * r.random() + 0.03, r.normal(0, 0.08) - c[2] * 0.4])
            return o, Ryaw(r.uniform(-70, 70)) @ Rpitch(r.choice([0, 90]) + r.normal(0, 14)) @ Rroll(r.normal(0, 20))
        return self.prims(f)


def bench():
    k = Kit()
    for i in range(4):
        k.box((0, 0.43 + 0.006 * i, 0.17 - i * 0.105), (0.60, 0.016, 0.042), "wood")
    for i in range(3):
        k.box((0, 0.56 + i * 0.12, -0.20 - i * 0.03), (0.60, 0.045, 0.014), "wood", (0, 0, -12))
    for s in (-1, 1):
        x = 0.52 * s
        k.tube((x, 0.0, 0.20), (x, 0.42, 0.17), 0.024, 0.022, "green").tube((x, 0.0, -0.22), (x, 0.44, -0.16), 0.024, 0.022, "green").tube((x, 0.44, -0.17), (x, 0.86, -0.28), 0.022, 0.018, "green")
        k.tube((x, 0.62, 0.17), (x, 0.62, -0.20), 0.022, 0.022, "green").tube((x, 0.42, 0.18), (x, 0.62, 0.18), 0.018, 0.018, "green").ball((x, 0.62, 0.19), 0.034, "gold")
    return k


def bin_():
    k = Kit()
    k.cyl((0, 0.04, 0), 0.04, 0.17, 0.16, "green").cyl((0, 0.38, 0), 0.30, 0.150, 0.185, "green")
    for a in range(-80, 81, 20):
        t = math.radians(a + 90)
        k.tube((math.cos(t) * 0.158, 0.10, math.sin(t) * 0.158), (math.cos(t) * 0.192, 0.64, math.sin(t) * 0.192), 0.013, 0.013, "green")
    k.cyl((0, 0.54, 0), 0.030, 0.200, 0.204, "gold").cyl((0, 0.70, 0), 0.028, 0.215, 0.205, "green").cyl((0, 0.735, 0), 0.010, 0.165, 0.165, "dark").ball((0.05, 0.74, 0.02), (0.06, 0.05, 0.05), "paper")
    return k


def crate(w=0.30, h=0.27, mat="pale", y=0.0, x=0.0):
    k = Kit()
    k.box((x, y + h, 0), (w * 0.93, h * 0.95, w * 0.80), "wood")
    for i in range(4):
        k.box((x, y + h * (0.24 + i * 0.505), w * 0.82), (w, h * 0.20, 0.014), mat)
    for s in (-1, 1):
        k.box((x + s * w * 0.88, y + h, w * 0.86 + 0.030), (0.034, h, 0.016), mat)
    k.box((x, y + h, w * 0.87 + 0.052), (w * 1.05, 0.034, 0.012), mat, (0, 40, 0))
    k.box((x, y + 2 * h, 0), (w * 1.02, 0.016, w * 0.88), mat)
    return k


def table():
    k = Kit()
    k.cyl((0, 0.70, 0), 0.014, 0.30, 0.30, "steel").tube((0, 0.03, 0), (0, 0.69, 0), 0.026, 0.022, "iron").cyl((0, 0.018, 0), 0.016, 0.17, 0.15, "iron")
    k.cyl((0.10, 0.76, 0.05), 0.042, 0.030, 0.036, "paper").cyl((-0.08, 0.755, 0.08), 0.034, 0.028, 0.032, "red")
    for s in (-1, 1):
        x = 0.50 * s
        k.box((x, 0.43, 0), (0.17, 0.014, 0.17), "cobalt").box((x + 0.17 * s, 0.72, 0), (0.014, 0.12, 0.17), "cobalt", (0, -8 * s, 0))
        for dx in (-0.14, 0.14):
            for dz in (-0.14, 0.14):
                k.tube((x + dx * 1.12, 0, dz * 1.1), (x + dx, 0.42, dz), 0.013, 0.013, "steel")
        for dz in (-0.15, 0.15):
            k.tube((x + 0.15 * s, 0.42, dz), (x + 0.18 * s, 0.86, dz), 0.013, 0.013, "steel")
    return k


def bollard():
    k = Kit()
    k.cyl((0, 0.05, 0), 0.05, 0.115, 0.105, "iron").tube((0, 0.10, 0), (0, 0.80, 0), 0.078, 0.070, "steel").cyl((0, 0.66, 0), 0.030, 0.092, 0.092, "bronze").cyl((0, 0.20, 0), 0.022, 0.095, 0.092, "bronze").ball((0, 0.87, 0), (0.088, 0.075, 0.088), "bronze")
    return k


def citybin():
    k = Kit()
    k.box((0, 0.42, 0), (0.18, 0.38, 0.17), "steel", rnd=0.03).box((0, 0.83, 0), (0.20, 0.035, 0.19), "iron", rnd=0.02).box((0, 0.68, 0.172), (0.12, 0.050, 0.012), "dark").box((0, 0.46, 0.174), (0.17, 0.040, 0.010), "cobalt").box((0, 0.03, 0), (0.17, 0.03, 0.16), "iron")
    k.box((0.02, 0.70, 0.17), (0.05, 0.03, 0.03), "paper", (10, 14, 0))
    return k


def market():
    k = crate(0.31, 0.15, "pale")
    k.parts = k.parts[:-2]
    r = np.random.default_rng(4)
    for i in range(16):
        k.ball((r.uniform(-0.24, 0.24), 0.31 + r.uniform(0, 0.07), r.uniform(-0.16, 0.2)), 0.058, "orange" if i % 5 else "apple")
    k2 = crate(0.27, 0.13, "pale", 0.40, 0.03)
    k.parts += k2.parts[:-2]
    for i in range(12):
        k.ball((0.03 + r.uniform(-0.20, 0.20), 0.68 + r.uniform(0, 0.06), r.uniform(-0.14, 0.18)), 0.052, "apple" if i % 4 else "red")
    return k


def drum():
    k = Kit()
    k.cyl((0, 0.43, 0), 0.42, 0.205, 0.205, "blue")
    for y in (0.02, 0.29, 0.57, 0.85):
        k.cyl((0, y, 0), 0.020, 0.222, 0.222, "blue")
    k.cyl((0, 0.868, 0), 0.006, 0.185, 0.185, "iron").box((0, 0.43, 0.20), (0.075, 0.075, 0.012), "yellow", (0, 45, 0)).box((-0.10, 0.70, 0.185), (0.05, 0.05, 0.012), "rust", (-24, 20, 0)).box((0.12, 0.16, 0.175), (0.05, 0.06, 0.012), "rust", (30, 10, 0))
    return k


def pallet():
    k = Kit()
    for j in range(4):
        y = 0.045 + j * 0.145
        tx = [0.0, 0.03, -0.02, 0.05][j]
        for x in (-0.40, 0, 0.40):
            k.box((x + tx, y, 0.0), (0.050, 0.040, 0.26), "wood")
        for z in (0.24, 0.0, -0.24):
            k.box((tx, y + 0.056, z), (0.47, 0.014, 0.055), "pale")
    return k


def pop():
    """Crates of pop. They stand outside the balti houses too, and Roblox keeps anything that looks like beer for over-18s."""
    k = Kit()
    for j, m in enumerate(("red", "yellow")):
        y = 0.16 + j * 0.34
        x = [0, 0.03][j]
        k.box((x, y, 0), (0.27, 0.145, 0.20), m, rnd=0.02).box((x, y + 0.03, 0.202), (0.10, 0.030, 0.010), "dark").box((x, y - 0.10, 0.204), (0.27, 0.020, 0.010), m).box((x, y + 0.115, 0.204), (0.27, 0.020, 0.010), m)
        for bx in (-0.18, -0.06, 0.06, 0.18):
            for bz in (-0.09, 0.09):
                if j == 1 or bz > 0:
                    k.tube((x + bx, y + 0.12, bz), (x + bx, y + 0.235, bz), 0.030, 0.018, "pink")
                    k.ball((x + bx, y + 0.245, bz), 0.020, "paper")
    return k


def alleybin():
    k = Kit()
    k.box((0, 0.50, 0), (0.215, 0.36, 0.22), "bin", (0, 0, 0), rnd=0.03).box((0, 0.92, -0.01), (0.235, 0.040, 0.245), "bin", (0, 0, 6), rnd=0.02).box((0, 0.86, 0.23), (0.225, 0.022, 0.012), "bin")
    for s in (-1, 1):
        k.cyl((0.20 * s, 0.10, -0.12), 0.030, 0.095, 0.095, "rubber", (0, 90, 0))
    k.box((0, 0.60, 0.222), (0.09, 0.07, 0.008), "paper").ball((0.27, 0.13, 0.15), (0.15, 0.13, 0.13), "rubber").ball((-0.27, 0.10, 0.17), (0.12, 0.10, 0.11), "rubber")
    return k


# ---------------------------------------------------------------- Erdington, Ladypool Road and Broad Street
def trolley():
    k = Kit()
    for z in (-0.17, 0.17):
        k.tube((-0.30, 0.16, z), (0.30, 0.16, z), 0.014, 0.014, "steel").tube((-0.34, 0.78, z * 1.25), (0.36, 0.70, z * 1.1), 0.016, 0.016, "steel").tube((-0.30, 0.16, z), (-0.40, 0.90, z * 1.2), 0.016, 0.016, "steel")
        k.tube((-0.28, 0.40, z * 1.1), (0.30, 0.36, z), 0.012, 0.012, "steel")
        for i in range(7):
            x = -0.27 + i * 0.096
            k.tube((x, 0.38, z * 1.08), (x + 0.02, 0.76 - i * 0.008, z * 1.2), 0.009, 0.009, "steel")
        for x in (-0.27, 0.27):
            k.cyl((x, 0.06, z), 0.020, 0.058, 0.058, "rubber", (0, 90, 90), 0.006)
    for i in range(4):
        k.tube((0.31, 0.40 + i * 0.10, -0.18), (0.33, 0.40 + i * 0.10, 0.18), 0.009, 0.009, "steel")
    k.tube((-0.41, 0.91, -0.24), (-0.41, 0.91, 0.24), 0.026, 0.026, "red").ball((0.02, 0.50, 0.0), (0.16, 0.12, 0.13), "rubber").ball((-0.14, 0.55, 0.03), (0.11, 0.13, 0.11), "blue").box((0.16, 0.52, 0.02), (0.07, 0.11, 0.09), "pale", (20, 12, 0))
    return k


def wheelie():
    k = Kit()
    k.box((0, 0.48, 0), (0.185, 0.36, 0.19), "bin", rnd=0.03).box((0, 0.90, 0.0), (0.205, 0.035, 0.215), "red", (0, 0, 5), rnd=0.02).box((0, 0.84, 0.19), (0.195, 0.020, 0.012), "bin").tube((-0.17, 0.90, -0.22), (0.17, 0.90, -0.22), 0.018, 0.018, "rubber")
    for s in (-1, 1):
        k.cyl((0.17 * s, 0.09, -0.13), 0.026, 0.088, 0.088, "rubber", (0, 90, 0))
    k.box((0, 0.56, 0.192), (0.075, 0.085, 0.006), "paper")
    for j, y in enumerate((0.60, 0.52)):
        k.box((-0.01, y, 0.198), (0.045, 0.016, 0.006), "dark", (0, 8 - j * 14, 0))
    return k


def barrier():
    k = Kit()
    for y in (0.40, 0.74):
        for i in range(6):
            k.box((-0.50 + i * 0.20, y, 0), (0.10, 0.075, 0.018), "orange" if i % 2 else "paper", rnd=0.008)
    for s in (-1, 1):
        k.box((0.50 * s, 0.44, 0), (0.030, 0.42, 0.026), "orange").box((0.50 * s, 0.03, 0), (0.06, 0.03, 0.22), "rubber")
    k.cyl((0.42, 0.94, 0), 0.055, 0.060, 0.050, "yellow").cyl((0.42, 0.875, 0), 0.014, 0.045, 0.045, "iron")
    return k


def fruit():
    """A greengrocer's display: crates propped on crates, all of it bright."""
    k = Kit()
    r = np.random.default_rng(6)
    rows = ((-0.30, 0.36, ("orange", "curry")), (0.02, 0.36, ("apple", "glass")), (0.34, 0.36, ("red", "bacon")))
    for x, y, (a, b) in rows:
        k.box((x, y - 0.20, -0.02), (0.145, 0.15, 0.17), "green").box((x, y, 0.06), (0.155, 0.060, 0.17), "pale", (0, 0, 20))
        for i in range(14):
            px, pz = r.uniform(-0.12, 0.12), r.uniform(-0.14, 0.15)
            k.ball((x + px, y + 0.095 - pz * 0.34 + r.uniform(0, 0.03), 0.06 + pz), 0.040, a if i % 4 else b)
    k.box((0.02, 0.70, -0.20), (0.50, 0.012, 0.16), "red", (0, 0, 14))
    for i in range(5):
        k.box((-0.39 + i * 0.205, 0.712, -0.19), (0.050, 0.010, 0.162), "paper", (0, 0, 14))
    for s in (-1, 1):
        k.tube((0.02 + 0.47 * s, 0.10, -0.24), (0.02 + 0.47 * s, 0.72, -0.30), 0.014, 0.014, "iron")
    return k


def rail():
    """Lengths of bright cloth on a wheeled rail, pulled out on to the pavement."""
    k = Kit()
    for s in (-1, 1):
        k.tube((0.46 * s, 0.05, 0), (0.46 * s, 1.02, 0), 0.016, 0.016, "steel").tube((0.46 * s, 0.06, -0.17), (0.46 * s, 0.06, 0.17), 0.016, 0.016, "steel")
        for z in (-0.16, 0.16):
            k.ball((0.46 * s, 0.03, z), 0.030, "rubber")
    k.tube((-0.48, 1.02, 0), (0.48, 1.02, 0), 0.016, 0.016, "steel")
    for i, m in enumerate(("red", "gold", "cobalt", "pink", "green", "orange", "violet")):
        x = -0.37 + i * 0.124
        k.box((x, 0.64 + 0.01 * (i % 3), 0.0), (0.050, 0.34, 0.085), m, (6 - (i % 3) * 6, 0, 0), rnd=0.03).box((x, 0.335 + 0.01 * (i % 3), 0.01), (0.052, 0.022, 0.088), "gold", (6 - (i % 3) * 6, 0, 0), rnd=0.01)
    return k


def rope():
    """Two brass posts and a velvet rope: whoever owns the door owns these."""
    k = Kit()
    for s in (-1, 1):
        x = 0.44 * s
        k.cyl((x, 0.022, 0), 0.022, 0.120, 0.105, "gold").tube((x, 0.04, 0), (x, 0.82, 0), 0.026, 0.024, "gold").ball((x, 0.87, 0), 0.050, "gold").cyl((x, 0.74, 0), 0.018, 0.040, 0.040, "gold")
    last = None
    for i in range(9):
        u = i / 8
        p = (-0.44 + 0.88 * u, 0.74 - 0.22 * (1 - (2 * u - 1) ** 2), 0.02)
        if last:
            k.tube(last, p, 0.028, 0.028, "red")
        last = p
    return k


def board():
    """A pavement board with tonight's prices chalked on it."""
    k = Kit()
    k.box((0, 0.44, 0.10), (0.235, 0.42, 0.016), "wood", (0, 0, -12)).box((0, 0.46, 0.122), (0.195, 0.345, 0.010), "dark", (0, 0, -12)).box((0, 0.44, -0.12), (0.235, 0.42, 0.016), "wood", (0, 0, 12))
    for i, (w, m) in enumerate(((0.14, "pink"), (0.11, "paper"), (0.13, "yellow"), (0.08, "paper"), (0.12, "cobalt"))):
        y = 0.68 - i * 0.105
        k.box((-0.02 + (i % 2) * 0.03, y, 0.160 - (0.68 - y) * -0.16 - 0.052), (w, 0.018, 0.006), m, (0, 3 - i * 2, -12), rnd=0.004)
    return k


def gear():
    """Road cases from whoever played tonight: dark panels, metal edges and a ball on every corner."""
    k = Kit()
    for x in (-0.28, 0.28):
        k.cyl((x, 0.045, 0.13), 0.022, 0.045, 0.045, "rubber", (0, 90, 90), 0.006)
    for x, y, w, h, d, m in ((0.0, 0.335, 0.385, 0.235, 0.20, "iron"), (-0.165, 0.745, 0.215, 0.155, 0.17, "violet"), (0.225, 0.705, 0.150, 0.115, 0.16, "red")):
        k.box((x, y, 0), (w, h, d), m, rnd=0.01)
        for s in (-1, 1):
            k.box((x, y + s * h, d), (w, 0.020, 0.016), "steel").box((x + s * w, y, d), (0.020, h, 0.016), "steel")
            for t in (-1, 1):
                k.ball((x + s * w, y + t * h, d + 0.01), 0.036, "steel")
        k.box((x, y + h * 0.30, d + 0.004), (w, 0.010, 0.010), "steel").box((x, y + h * 0.30, d + 0.016), (0.045, 0.036, 0.008), "gold")
    k.box((-0.20, 0.205, 0.206), (0.105, 0.055, 0.006), "paper", (0, 3, 0)).box((0.19, 0.20, 0.206), (0.06, 0.04, 0.006), "pink", (0, -6, 0))
    return k


# seed, loose, throw, turn, spread for each prop's two damage states
PROPS = dict(
    bench=(bench, 3, dict(loose=0.42, throw=0.05, turn=14), dict(spread=1.3, lose=0.18)), bin=(bin_, 5, dict(loose=0.3, throw=0.035, turn=14), dict(spread=1.8, lose=0.25)),
    crate=(crate, 7, dict(loose=0.5, throw=0.05, turn=18), dict(spread=1.8, lose=0.05)), table=(table, 11, dict(loose=0.4, throw=0.05, turn=22), dict(spread=1.1, lose=0.1)),
    bollard=(bollard, 13, dict(loose=0.0), dict(spread=2.6, lose=0.0)), citybin=(citybin, 17, dict(loose=0.4, throw=0.035, turn=12), dict(spread=2.2, lose=0.0)),
    market=(market, 19, dict(loose=0.4, throw=0.06, turn=16), dict(spread=1.7, lose=0.1)), drum=(drum, 23, dict(loose=0.0), dict(spread=1.0, lose=0.0)),
    pallet=(pallet, 29, dict(loose=0.4, throw=0.05, turn=14), dict(spread=1.1, lose=0.2)), pop=(pop, 31, dict(loose=0.4, throw=0.05, turn=20), dict(spread=1.8, lose=0.1)),
    alleybin=(alleybin, 37, dict(loose=0.4, throw=0.04, turn=12), dict(spread=1.9, lose=0.0)),
    trolley=(trolley, 41, dict(loose=0.22, throw=0.03, turn=14), dict(spread=1.2, lose=0.0)), wheelie=(wheelie, 43, dict(loose=0.4, throw=0.04, turn=12), dict(spread=1.9, lose=0.0)),
    barrier=(barrier, 47, dict(loose=0.4, throw=0.04, turn=16), dict(spread=1.0, lose=0.06)), fruit=(fruit, 53, dict(loose=0.34, throw=0.05, turn=14), dict(spread=1.5, lose=0.12)),
    rail=(rail, 59, dict(loose=0.4, throw=0.04, turn=14), dict(spread=1.1, lose=0.0)), rope=(rope, 61, dict(loose=0.0), dict(spread=1.1, lose=0.0)),
    board=(board, 67, dict(loose=0.0), dict(spread=1.6, lose=0.0)), gear=(gear, 71, dict(loose=0.3, throw=0.03, turn=8), dict(spread=1.7, lose=0.3)),
)


def tilt(kit, pitch, x=0.0, lift=0.0, yaw=0.0, crush=1.0):
    """A solid prop knocked over in one piece."""
    T = Ryaw(yaw) @ Rpitch(pitch)

    def f(i, p):
        c = p[1] if p[0] != "tube" else (p[1] + p[2]) / 2
        return T @ c - c + np.array([x, lift, 0]), T
    return kit.prims(f)


# ---------------------------------------------------------------- pickups, drawn about twice life size
def pie():
    k = Kit()
    k.cyl((0, 0.05, 0), 0.045, 0.125, 0.155, "steel").cyl((0, 0.10, 0), 0.020, 0.165, 0.158, "crust", rnd=0.018).ball((0, 0.112, 0), (0.140, 0.055, 0.135), "crust")
    for a in range(0, 360, 36):
        t = math.radians(a)
        k.ball((math.cos(t) * 0.155, 0.108, math.sin(t) * 0.155), 0.026, "crust")
    k.ball((0.02, 0.160, 0.05), (0.052, 0.016, 0.034), "curry").ball((-0.055, 0.152, 0.06), (0.024, 0.012, 0.020), "curry")
    return k


def cob():
    k = Kit()
    k.ball((0, 0.05, 0), (0.150, 0.050, 0.130), "crust").box((0.0, 0.085, 0.05), (0.165, 0.014, 0.11), "bacon", (6, 3, 8)).box((0.03, 0.094, 0.06), (0.150, 0.010, 0.10), "bacon", (-12, -4, 6)).ball((0, 0.125, 0), (0.152, 0.075, 0.130), "crust").ball((-0.05, 0.05, 0.115), (0.02, 0.022, 0.02), "red")
    k.box((0, 0.012, 0.02), (0.185, 0.012, 0.15), "paper", (0, 0, 4))
    return k


def cash():
    k = Kit()
    for i in range(3):
        k.box((0.01 * i, 0.028 + i * 0.05, -0.01 * i), (0.145, 0.021, 0.085), "notes", (-14 + i * 12, 0, 0)).box((0.01 * i, 0.028 + i * 0.05, -0.01 * i), (0.030, 0.024, 0.088), "paper", (-14 + i * 12, 0, 0))
    return k


def watch():
    k = Kit()
    k.cyl((0, 0.13, 0.02), 0.018, 0.090, 0.090, "gold", (0, 0, 70)).cyl((0, 0.135, 0.036), 0.008, 0.070, 0.070, "cream", (0, 0, 70)).tube((0, 0.135, 0.050), (0, 0.175, 0.050), 0.006, 0.006, "dark").tube((0, 0.135, 0.050), (0.032, 0.128, 0.050), 0.006, 0.006, "dark")
    k.box((0, 0.045, 0.0), (0.046, 0.045, 0.014), "bronze", (0, 0, 20)).box((0, 0.235, -0.01), (0.046, 0.045, 0.014), "bronze", (0, 0, -16)).ball((0.098, 0.135, 0.02), 0.016, "gold")
    return k


def gun():
    k = Kit()
    k.box((0.02, 0.150, 0), (0.150, 0.034, 0.024), "gun").box((0.02, 0.180, 0), (0.150, 0.010, 0.022), "steel").box((-0.095, 0.070, 0), (0.036, 0.075, 0.024), "iron", (0, -14, 0)).tube((-0.045, 0.09, 0), (0.01, 0.085, 0), 0.010, 0.010, "gun").tube((0.01, 0.085, 0), (0.02, 0.118, 0), 0.010, 0.010, "gun").ball((0.170, 0.152, 0), 0.014, "dark")
    return k


def ammo():
    k = Kit()
    k.box((0, 0.105, 0), (0.046, 0.095, 0.030), "gun", (0, 8, 0)).box((-0.012, 0.012, 0), (0.054, 0.012, 0.036), "iron", (0, 8, 0))
    for i in range(3):
        k.tube((-0.012 + i * 0.024, 0.200, 0), (0.030 + i * 0.022, 0.222, 0), 0.013, 0.009, "gold")
    for i in range(3):
        k.tube((0.10 + i * 0.035, 0.0, 0.03), (0.10 + i * 0.035, 0.065, 0.03), 0.014, 0.011, "gold")
    return k


PICK = dict(pie=pie, cob=cob, cash=cash, watch=watch, gun=gun, ammo=ammo)


def main():
    names, ims, meta = [], [], {}

    def add(name, im, ox, oy):
        x0, y0, x1, y1 = trim(im[..., 3] > 0)
        assert x0 > 0 and y0 > 0 and x1 < im.shape[1] and y1 < im.shape[0], name
        names.append(name)
        ims.append(im[y0:y1, x0:x1])
        meta[name] = dict(w=int(x1 - x0), h=int(y1 - y0), px=int(ox - x0), py=int(oy - y0))

    W, H, ox, oy = 240, 130, 120, 92
    for n, (fn, seed, d1, d2) in PROPS.items():
        add(f"{n}0", shoot(fn().prims(), W, H, ox, oy), ox, oy)
        if n == "bollard":
            add(f"{n}1", shoot(tilt(fn(), 16), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(tilt(fn(), 84, -0.25, 0.09, 16), W, H, ox, oy), ox, oy)
        elif n == "drum":
            add(f"{n}1", shoot(tilt(fn(), -9, 0.02, 0.0, 8), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(tilt(fn(), 86, -0.34, 0.20, -22), W, H, ox, oy), ox, oy)
        elif n == "trolley":
            add(f"{n}1", shoot(tilt(fn(), 13, 0.02, 0.02, 10), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(tilt(fn(), 94, -0.30, 0.24, 24), W, H, ox, oy), ox, oy)
        elif n == "board":
            add(f"{n}1", shoot(tilt(fn(), 12, 0.02, 0.0, 12), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(tilt(fn(), 88, -0.30, 0.14, 20), W, H, ox, oy), ox, oy)
        elif n == "rope":
            add(f"{n}1", shoot(tilt(fn(), 7, 0.0, 0.03, 8), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(fn().wrecked(seed, **d2), W, H, ox, oy), ox, oy)
        elif n in ("alleybin", "citybin", "wheelie"):
            add(f"{n}1", shoot(fn().damaged(seed, **d1), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(tilt(fn(), 82, -0.36, 0.17, 14), W, H, ox, oy), ox, oy)
        else:
            add(f"{n}1", shoot(fn().damaged(seed, **d1), W, H, ox, oy), ox, oy)
            add(f"{n}2", shoot(fn().wrecked(seed, **d2), W, H, ox, oy), ox, oy)
    for n, fn in PICK.items():
        z = 92 if n in ("gun", "ammo", "watch") else 88
        add(n, shoot(fn().prims(), 64, 56, 32, 42, z, (40, 18, 30)), 32, 42)
    pos, h = pack([(i.shape[1], i.shape[0]) for i in ims], 512)
    sheet = np.zeros((h, 512, 4), np.uint8)
    for n, im, (x, y) in zip(names, ims, pos):
        sheet[y:y + im.shape[0], x:x + im.shape[1]] = im
        meta[n]["x"], meta[n]["y"] = x, y
    Image.fromarray(sheet, "RGBA").save(OUT / "props.png", optimize=True)
    (OUT / "props.json").write_text(json.dumps(dict(name="props", frames=meta), separators=(",", ":")))
    print("props", len(names), sheet.shape)


if __name__ == "__main__":
    main()
