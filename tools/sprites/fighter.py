"""Builds a clothed fighter from a pose and shades it as flat three-tone cel art.

The output is 4x supersampled flat colour. finish() hands it to Agent Sprite Forge's forge_hibit
(palette, majority-vote downsample, lone-pixel cleanup, outline) so that a pixel is always one
palette colour and never a blend.
"""
from __future__ import annotations

import math
import sys
import pathlib
from dataclasses import dataclass, field

import numpy as np

import extras
from rig import (D, Pose, Prims, Rpitch, Rroll, Ryaw, Buffers, frame_y, ik2, raster, unit, LIGHT)

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/skills/generate2dsprite/scripts"))
import forge_hibit as hibit  # noqa: E402

SS = 4


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# deep, shadow, base, light, spec
def ramp(*cols):
    cols = [hexrgb(c) for c in cols]
    while len(cols) < 5:
        cols.append(cols[-1])
    return cols


@dataclass
class Spec:
    name: str = "hero"
    ramps: dict = field(default_factory=dict)
    size: float = 1.0           # overall scale
    thigh: float = 0.43
    shin: float = 0.42
    spine: float = 0.25         # pelvis to chest centre
    chest_up: float = 0.17      # chest centre to shoulder line
    neck: float = 0.075
    sh_w: float = 0.185
    hip_w: float = 0.095
    upper: float = 0.28
    fore: float = 0.255
    chest_r: float = 0.158
    waist_r: float = 0.122
    chest_d: float = 0.74       # depth of the chest relative to its width
    belly: float = 0.0
    arm_r: float = 1.0
    leg_r: float = 1.0
    head_r: float = 1.0
    hand_r: float = 1.0
    foot_r: float = 1.0
    leg: float = 1.0            # shorter legs lower the whole upper body: stocky builds share the same poses
    top: str = "suit"           # suit, hoodie, track, vest, coat, tank, longcoat
    hair: str = "slick"
    legs: str = "trouser"       # trouser, jeans, track, cargo
    shoe: str = "shoe"
    weapon: str = ""
    face: dict = field(default_factory=dict)
    female: bool = False
    gauntlet: bool = False      # steel from the right elbow down


class Fighter:
    def __init__(self, spec: Spec):
        self.s = spec

    # -------------------------------------------------------------- geometry
    def build(self, q: Pose) -> Prims:
        s = self.s
        if s.leg != 1.0:
            drop = q.py * (s.leg - 1.0)
            q = q.but(py=q.py * s.leg, lh=(q.lh[0], q.lh[1] + drop, q.lh[2]), rh=(q.rh[0], q.rh[1] + drop, q.rh[2]))
        P = Prims()
        k = s.size
        yawR = Ryaw(q.yaw)
        Rp = yawR @ Rpitch(q.pitch) @ Rroll(q.roll)
        Rc = Rp @ Ryaw(q.tw) @ Rpitch(q.tp) @ Rroll(q.tr)
        origin = np.array([q.px, 0.0, q.pz])
        pel = np.array([q.px, q.py, q.pz]) * np.array([1, k, 1])
        waist = pel + Rp @ np.array([0.0, 0.085 * k, 0.0])
        chest = waist + (Rp @ np.array([0, 1, 0]) * 0.45 + Rc @ np.array([0, 1, 0]) * 0.55) * (s.spine - 0.085) * k
        up = Rc @ np.array([0, 1.0, 0])
        neck0 = chest + up * (s.chest_up + 0.035) * k + Rc @ np.array([0.012, 0, 0])
        Rh = Ryaw(q.hy) @ Rpitch(q.hp) @ Rroll(q.hr)
        headb = neck0 + (up * 0.6 + Rh @ np.array([0.12, 1, 0]) * 0.4) * s.neck * k
        self.head_origin, self.Rh, self.Rc, self.Rp = headb, Rh, Rc, Rp

        W = lambda v: origin + np.array(v, float) * np.array([k, k, k])
        shL = chest + Rc @ np.array([0.0, s.chest_up * k, -s.sh_w * k])
        shR = chest + Rc @ np.array([0.0, s.chest_up * k, s.sh_w * k])
        # shoulders follow the reach a little: the punch comes from the body
        for side, tgt in (("L", q.lh), ("R", q.rh)):
            sh = shL if side == "L" else shR
            d = W(tgt) - sh
            ext = min(1.0, np.linalg.norm(d) / ((s.upper + s.fore) * k))
            sh = sh + unit(d) * 0.045 * k * ext ** 3
            if side == "L":
                shL = sh
            else:
                shR = sh
        elL, wrL = ik2(shL, W(q.lh), s.upper * k, s.fore * k, Rc @ unit(q.le))
        elR, wrR = ik2(shR, W(q.rh), s.upper * k, s.fore * k, Rc @ unit(q.re))
        hipL = pel + Rp @ np.array([0.0, -0.015 * k, -s.hip_w * k])
        hipR = pel + Rp @ np.array([0.0, -0.015 * k, s.hip_w * k])
        knL, anL = ik2(hipL, W(q.lf), s.thigh * s.leg * k, s.shin * s.leg * k, unit(q.lk))
        knR, anR = ik2(hipR, W(q.rf), s.thigh * s.leg * k, s.shin * s.leg * k, unit(q.rk))
        self.joints = dict(pel=pel, chest=chest, neck=neck0, head=headb, shL=shL, shR=shR, elL=elL, elR=elR,
                           wrL=wrL, wrR=wrR, hipL=hipL, hipR=hipR, knL=knL, knR=knR, anL=anL, anR=anR)

        a, lr = s.arm_r * k, s.leg_r * k
        # part ids: 1 torso 2 head 3 armL 4 armR 5 legL 6 legR 7 skirt 8 weapon 9 hair 10 hands
        self._legs(P, q, hipL, knL, anL, hipR, knR, anR, pel, Rp, lr, k)
        self._torso(P, q, pel, waist, chest, neck0, Rp, Rc, shL, shR, k)
        self._arm(P, q, "L", shL, elL, wrL, Rc, a, k, q.lopen, q.lwy)
        self._arm(P, q, "R", shR, elR, wrR, Rc, a, k, q.ropen, q.rwy)
        self._head(P, q, neck0, headb, Rh, Rc, k)
        return P

    def _legs(self, P, q, hipL, knL, anL, hipR, knR, anR, pel, Rp, lr, k):
        s = self.s
        P.ell(pel + Rp @ np.array([0, -0.01 * k, 0]), Rp, (0.105 * lr, 0.10 * lr, 0.135 * lr), 1, 0.05, "hips", "legs", 5)
        for side, hip, kn, an, fy, fp in (("L", hipL, knL, anL, q.lfy, q.lfp), ("R", hipR, knR, anR, q.rfy, q.rfp)):
            g = 2 if side == "L" else 3
            part = 5 if side == "L" else 6
            mat = "legs"
            fwd = Ryaw(fy) @ np.array([1.0, 0, 0])
            baggy = 1.0 if s.legs == "trouser" else 1.12 if s.legs in ("track", "cargo") else 1.04
            P.cone(hip, kn, 0.087 * lr * baggy, 0.063 * lr * baggy, g, 0.03 * k, "thigh" + side, mat, part, hint=fwd)
            P.cone(kn, an, 0.063 * lr * baggy, 0.047 * lr * baggy, g, 0.03 * k, "shin" + side, mat, part, hint=fwd)
            cuff = an + unit(kn - an) * 0.045 * k
            P.cone(an + unit(kn - an) * 0.10 * k, cuff, 0.050 * lr * baggy, 0.057 * lr * baggy, g, 0.03 * k, "cuff" + side, mat, part, hint=fwd)
            Rf = Ryaw(fy) @ Rpitch(fp)
            f = s.foot_r * k
            sole = an + Rf @ np.array([0.05 * f, -0.036 * f, 0.0])
            P.box(sole, Rf, (0.122 * f, 0.036 * f, 0.046 * f), 0.026 * f, 4 if side == "L" else 5, 0.03 * k, "shoe" + side, "shoe", part + 20)
            P.ell(an + Rf @ np.array([-0.012 * f, 0.002, 0]), Rf, (0.056 * f, 0.056 * f, 0.047 * f), 4 if side == "L" else 5, 0.035 * k, "shoe" + side, "shoe", part + 20)

    def _torso(self, P, q, pel, waist, chest, neck0, Rp, Rc, shL, shR, k):
        s = self.s
        d = s.chest_d
        g = 10
        lo = waist - Rp @ np.array([0, 0.03 * k, 0])
        P.cone(lo, chest, s.waist_r * k, s.chest_r * 0.97 * k, g, 0.05 * k, "waist", "top", 1, hint=Rc[:, 0], scale=(d, 1, 1))
        P.add(0, chest, Rc, (d, 1, 1), (-0.02 * k, 0.10 * k, s.chest_r * k, s.chest_r * 0.80 * k), g, 0.05 * k, "chest", "top", 1)
        P.cone(shL, shR, 0.066 * k * s.arm_r ** 0.5, 0.066 * k * s.arm_r ** 0.5, g, 0.06 * k, "yoke", "top", 1, hint=Rc[:, 0])
        if s.belly:
            P.ell(waist + Rp @ np.array([0.055 * k, 0.045 * k, 0]), Rp, (0.125 * k * (1 + s.belly), 0.15 * k, 0.15 * k * (1 + s.belly * 0.4)), g, 0.06 * k, "belly", "top", 1)
        if s.female:
            P.ell(chest + Rc @ np.array([0.075 * k, 0.03 * k, 0]), Rc, (0.055 * k, 0.05 * k, 0.095 * k), g, 0.05 * k, "chest", "top", 1)
        if s.top in ("suit", "hoodie", "track", "coat", "longcoat", "bomber"):
            L = {"suit": 0.115, "hoodie": 0.055, "track": 0.05, "bomber": 0.05, "coat": 0.21, "longcoat": 0.25}[s.top] * k
            r0 = s.waist_r * 1.16 * k
            r1 = r0 * (1.36 if s.top == "suit" else 1.04 if s.top in ("hoodie", "track", "bomber") else 1.34) * (1 + 0.42 * q.flare)
            Rs = Rp @ Rpitch(q.tail * 0.55)
            c = pel + Rp @ np.array([0, 0.055 * k, 0]) - Rs @ np.array([0, L * 0.92, 0])
            P.frustum(c, Rs, L, r1, r0, 0.016 * k, (0.86, 1, 1), g, 0.035 * k, "skirt", "top", 7)
            if s.top in ("suit", "coat", "longcoat"):
                # the vent at the back lifts when the body turns or lunges
                back = pel + Rp @ np.array([-0.07 * k, 0.02 * k, 0])
                Rt = Rp @ Rpitch(q.tail)
                P.cone(back, back - Rt @ np.array([0.02 * k, L * 2.1, 0]), 0.065 * k, 0.078 * k, g, 0.045 * k, "tail", "top", 7, hint=Rt[:, 0], scale=(0.55, 1, 1.25))
        if s.top in ("suit", "coat", "longcoat"):
            J = self.joints
            reach = {"suit": 0.40, "coat": 0.78, "longcoat": 0.92}[s.top]
            for sd, hip, kn in ((-1, J["hipL"], J["knL"]), (1, J["hipR"], J["knR"])):
                out = Rp @ np.array([0.0, 0.0, sd * 0.020 * k])
                rest = pel + Rp @ np.array([0.0, -s.thigh * k, sd * s.hip_w * 1.25 * k])
                aim = kn * 0.62 + rest * 0.38
                a = hip + out + Rp @ np.array([0, 0.05 * k, 0])
                P.cone(a, a + (aim - a) * reach, 0.090 * k * s.leg_r, 0.094 * k * s.leg_r * (1 + 0.2 * q.flare), g, 0.045 * k, "flap" + ("L" if sd < 0 else "R"), "top", 7, hint=Rp[:, 0])
        # collar and neck
        if s.top in ("suit", "coat", "longcoat"):
            P.cone(neck0 - Rc @ np.array([0.0, 0.03 * k, 0]), neck0 + Rc @ np.array([0.004, 0.022 * k, 0]), 0.070 * k, 0.060 * k, 11, 0.02 * k, "collar", "shirt", 12, hint=Rc[:, 0])
        elif s.top in ("hoodie",):
            P.cone(neck0 - Rc @ np.array([0.035 * k, 0.015 * k, 0]), neck0 + Rc @ np.array([-0.05 * k, 0.035 * k, 0]), 0.092 * k, 0.082 * k, 11, 0.03 * k, "hood", "top", 12, hint=Rc[:, 0])
        elif s.top in ("track", "bomber"):
            P.cone(neck0 - Rc @ np.array([0.0, 0.03 * k, 0]), neck0 + Rc @ np.array([0.0, 0.028 * k, 0]), 0.076 * k, 0.066 * k, 11, 0.02 * k, "collar", "trim", 12, hint=Rc[:, 0])

    def _arm(self, P, q, side, sh, el, wr, Rc, a, k, open_, bend):
        s = self.s
        g = 20 if side == "L" else 30
        part = 3 if side == "L" else 4
        sleeve = "top" if s.top not in ("vest", "tank") else "skin"
        hint = Rc[:, 0]
        full = 1.0 if s.top in ("vest", "tank") else 1.08
        P.ell(sh, Rc, (0.070 * a * full, 0.072 * a * full, 0.070 * a * full), g, 0.03 * k, "sh" + side, sleeve, part)
        P.cone(sh, el, 0.064 * a * full, 0.050 * a * full, g, 0.03 * k, "upper" + side, sleeve, part, hint=hint)
        end = el + (wr - el) * 0.90
        P.cone(el, end, 0.052 * a * full, 0.041 * a * full, g, 0.03 * k, "fore" + side, sleeve, part, hint=hint)
        if s.top in ("suit", "coat", "longcoat"):
            P.cone(el + (wr - el) * 0.88, el + (wr - el) * 0.985, 0.038 * a, 0.038 * a, g + 1, 0.0, "shirtcuff" + side, "shirt", part, hint=hint)
        axis = unit(wr - el)
        Rf = frame_y(axis, Rc @ np.array([0.2, 0.3, -1.0 if side == "L" else 1.0]))
        if bend:
            Rf = Rf @ Rpitch(bend)
        h = s.hand_r * k
        c = wr + Rf @ np.array([0, 0.040 * h, 0])
        if s.gauntlet and side == "R":
            extras.gauntlet(self, P, el, wr, Rf, c, a, h, k, g, hint)
            return
        gm = "glove" if "glove" in s.ramps else "skin"
        if open_ < 0.5:
            P.box(c, Rf, (0.044 * h, 0.047 * h, 0.040 * h), 0.026 * h, g + 2, 0.02 * k, "hand" + side, gm, 10 + (side == "R") * 5)
            P.cone(c + Rf @ np.array([0.030 * h, -0.02 * h, 0.02 * h]), c + Rf @ np.array([0.044 * h, 0.022 * h, 0.0]), 0.016 * h, 0.015 * h, g + 2, 0.012 * k, "hand" + side, gm, 10 + (side == "R") * 5)
        else:
            P.box(c + Rf @ np.array([0, 0.014 * h, 0]), Rf, (0.018 * h, 0.064 * h, 0.040 * h), 0.016 * h, g + 2, 0.02 * k, "hand" + side, gm, 10 + (side == "R") * 5)
            P.cone(c + Rf @ np.array([0.0, -0.03 * h, 0.0]), c + Rf @ np.array([0.045 * h, 0.02 * h, 0.0]), 0.015 * h, 0.012 * h, g + 2, 0.015 * k, "hand" + side, gm, 10 + (side == "R") * 5)
        self._weapon(P, side, c, Rf, h, k, g)

    def _weapon(self, P, side, c, Rf, h, k, g):
        w = self.s.weapon
        held = getattr(self, "armed", w)
        if extras.weapon(self, P, held, side, c, Rf, k, g):
            return
        if held == "bat" and side == "R":
            a = c + Rf @ np.array([-0.07 * k, 0.0, 0])
            b = c + Rf @ np.array([0.62 * k, 0.10 * k, 0])
            P.cone(a, b, 0.017 * k, 0.036 * k, g + 4, 0, "bat", "wood", 8)
            self.joints["tip" + side] = b
            self.joints["grip" + side] = a
        elif held == "batons":
            a = c + Rf @ np.array([-0.10 * k, 0.0, 0])
            b = c + Rf @ np.array([0.46 * k, 0.05 * k, 0])
            P.cone(a, b, 0.017 * k, 0.015 * k, g + 4, 0, "baton", "steel", 8)
            self.joints["tip" + side] = b
            self.joints["grip" + side] = a
        elif held == "pistol" and side == "R":
            fwd, up = Rf[:, 1], Rf[:, 0]
            R = np.stack([fwd, up, np.cross(fwd, up)], axis=1)
            self.joints["muzzle"] = c + fwd * 0.20 * k + up * 0.045 * k
            P.box(c + fwd * 0.085 * k + up * 0.045 * k, R, (0.105 * k, 0.024 * k, 0.019 * k), 0.008 * k, g + 4, 0, "gun", "gun", 8)
            P.box(c + fwd * 0.012 * k + up * 0.0, R, (0.024 * k, 0.050 * k, 0.018 * k), 0.008 * k, g + 4, 0, "gun", "gun", 8)

    def _head(self, P, q, neck0, hb, Rh, Rc, k):
        s = self.s
        h = s.head_r * k
        g = 40
        at = lambda x, y, z: hb + Rh @ (np.array([x, y, z]) * h)
        P.cone(neck0 - Rc @ np.array([0, 0.05 * k, 0]), at(-0.012, 0.055, 0), 0.056 * k * s.arm_r ** 0.5, 0.053 * k, g, 0.02 * k, "neck", "skin", 13, hint=Rc[:, 0])
        P.ell(at(0, 0.112, 0), Rh, (0.100 * h, 0.116 * h, 0.083 * h), g, 0.03 * k, "skull", "skin", 2)
        jw = 0.94 if s.female else 1.0
        P.ell(at(0.034, 0.036, 0), Rh, (0.066 * h * jw, 0.058 * h * jw, 0.058 * h * jw), g, 0.035 * k, "jaw", "skin", 2)
        P.cone(at(0.094, 0.103, 0), at(0.119, 0.070, 0), 0.012 * h, 0.017 * h, g, 0.018 * k, "nose", "skin", 2)
        for sd in (-1, 1):
            P.ell(at(-0.012, 0.086, 0.080 * sd), Rh, (0.022 * h, 0.034 * h, 0.014 * h), g, 0.008 * k, "ear", "skin", 14)
        H = s.hair
        if H == "slick":
            P.ell(at(-0.040, 0.158, 0), Rh, (0.094 * h, 0.082 * h, 0.086 * h), 45, 0.03 * k, "hair", "hair", 9)
            P.cone(at(0.066, 0.218, 0), at(-0.106, 0.196, 0), 0.021 * h, 0.040 * h, 45, 0.035 * k, "hair", "hair", 9, scale=(1, 1, 1.75))
            P.cone(at(-0.098, 0.165, 0), at(-0.112, 0.058, 0), 0.040 * h, 0.020 * h, 45, 0.035 * k, "hair", "hair", 9, scale=(0.85, 1, 1.6))
            for sd in (-1, 1):
                P.cone(at(-0.004, 0.128, 0.074 * sd), at(0.006, 0.078, 0.074 * sd), 0.016 * h, 0.009 * h, 45, 0.012 * k, "hair", "hair", 9)
        elif H == "crop":
            P.ell(at(-0.018, 0.140, 0), Rh, (0.106 * h, 0.096 * h, 0.088 * h), 45, 0.03 * k, "hair", "hair", 9)
        elif H == "beanie":
            P.ell(at(-0.010, 0.155, 0), Rh, (0.114 * h, 0.108 * h, 0.098 * h), 45, 0.02 * k, "beanie", "hat", 9)
            P.frustum(at(-0.004, 0.142, 0), Rh, 0.022 * h, 0.116 * h, 0.114 * h, 0.012 * h, (1, 1, 0.88), 45, 0.0, "beanieband", "hat", 9)
        elif H == "ponytail":
            P.ell(at(-0.020, 0.142, 0), Rh, (0.108 * h, 0.100 * h, 0.090 * h), 45, 0.03 * k, "hair", "hair", 9)
            a = at(-0.105, 0.175, 0)
            t = Rh @ Rpitch(-q.tail * 1.1 - 12)
            P.cone(a, a - t @ np.array([0.10 * h, 0.13 * h, 0]), 0.030 * h, 0.040 * h, 46, 0.02 * k, "hair", "hair", 9)
            P.cone(a - t @ np.array([0.10 * h, 0.13 * h, 0]), a - t @ np.array([0.13 * h, 0.30 * h, 0]), 0.040 * h, 0.014 * h, 46, 0.02 * k, "hair", "hair", 9)
        elif H == "flatcap":
            P.ell(at(-0.018, 0.120, 0), Rh, (0.106 * h, 0.092 * h, 0.088 * h), 45, 0.0, "hair", "hair", 9)
            P.ell(at(-0.006, 0.190, 0), Rh @ Rpitch(9), (0.142 * h, 0.050 * h, 0.112 * h), 46, 0.02 * k, "cap", "hat", 16)
            P.ell(at(0.118, 0.158, 0), Rh @ Rpitch(16), (0.066 * h, 0.014 * h, 0.078 * h), 46, 0.02 * k, "cap", "hat", 16)
        elif H == "bandana":
            P.ell(at(-0.016, 0.144, 0), Rh, (0.108 * h, 0.098 * h, 0.090 * h), 45, 0.02 * k, "bandana", "hat", 9)
            a = at(-0.105, 0.150, 0)
            P.cone(a, a - Rh @ Rpitch(-q.tail) @ np.array([0.10 * h, 0.05 * h, 0.01]), 0.018 * h, 0.028 * h, 46, 0, "bandana", "hat", 9)
        elif H == "bob":
            P.ell(at(-0.022, 0.140, 0), Rh, (0.112 * h, 0.104 * h, 0.098 * h), 45, 0.03 * k, "hair", "hair", 9)
            P.cone(at(-0.050, 0.13, 0), at(-0.040, 0.030, 0), 0.076 * h, 0.066 * h, 45, 0.03 * k, "hair", "hair", 9, scale=(0.95, 1, 1.35))
            P.cone(at(0.045, 0.215, 0.02), at(0.082, 0.135, 0.050), 0.034 * h, 0.020 * h, 45, 0.02 * k, "fringe", "hair", 9)
        elif H != "bald":
            extras.hair(self, P, H, at, Rh, h, k, q)
        if s.face.get("beard"):
            P.ell(at(0.044, 0.012, 0), Rh, (0.092 * h, 0.066 * h, 0.082 * h), 47, 0.02 * k, "beard", "hair", 17)
            for sd in (-1, 1):
                P.cone(at(0.030, 0.020, 0.074 * sd), at(-0.004, 0.092, 0.078 * sd), 0.020 * h, 0.010 * h, 47, 0.015 * k, "beard", "hair", 17)
        if s.face.get("mask"):
            P.ell(at(0.036, 0.040, 0), Rh, (0.074 * h, 0.060 * h, 0.066 * h), 47, 0.02 * k, "mask", "hat", 17)

    # -------------------------------------------------------------- shading
    def shade(self, P: Prims, B: Buffers, tier: int = 0):
        """-> (material index, tone 0..4, part id) per subpixel; material -1 is empty."""
        s = self.s
        mats = list(s.ramps)
        mi = {m: i for i, m in enumerate(mats)}
        H, W = B.who.shape
        hit = B.who >= 0
        mat = np.full((H, W), -1, np.int32)
        ndl = np.einsum("hwc,c->hw", B.n, np.asarray(LIGHT))
        lit = np.where(B.shadow > 0.5, ndl, np.minimum(ndl, 0.12))
        tone = np.full((H, W), 2, np.int32)
        tone[lit < 0.30] = 1
        tone[lit > 0.86] = 3
        tone[(lit < 0.30) & (B.ao < 0.42)] = 0
        tone[(lit >= 0.30) & (B.ao < 0.22)] = 1
        rim = (B.n[..., 0] * -0.72 + B.n[..., 1] * 0.45 - B.n[..., 2] * 0.10) > 0.80
        tone[rim & (tone < 3)] += 1
        part = np.zeros((H, W), np.int32)
        shift = np.zeros((H, W), np.int32)
        for i, (role, m, prt) in enumerate(zip(P.role, P.mat, P.part)):
            sel = hit & (B.who == i)
            if not sel.any():
                continue
            part[sel] = prt
            R = P.now[i, 4:13].reshape(3, 3)
            nl = B.n[sel] @ R
            loc = B.loc[sel]
            mm = np.full(sel.sum(), mi.get(m, 0), np.int32)
            tt = tone[sel].copy()
            self.decal(role, loc, nl, mm, tt, mi, P, i)
            if tier:
                self.blood(role, loc, nl, mm, tt, mi, tier, i)
            mat[sel] = mm
            tone[sel] = tt
        return mat, np.clip(tone, 0, 4), part

    def decal(self, role, l, n, mm, tt, mi, P, idx):
        s = self.s
        k = s.size
        x, y, z = l[:, 0] / k, l[:, 1] / k, l[:, 2] / k
        front = n[:, 0] > 0.05
        if role in ("plate", "knob", "blade"):
            extras.plates(l, n, tt, k)
            return
        if s.top == "bomber" and "shirt" in mi and role in ("chest", "waist"):
            extras.bomber(self, role, z, y if role == "chest" else y - (s.spine - 0.055), front, mm, tt, mi)
            return
        if s.top in ("suit", "coat", "longcoat") and role in ("chest", "waist", "yoke", "belly"):
            v = y if role == "chest" else y - (s.spine - 0.055) if role in ("waist", "belly") else 0.16 + 0 * y
            u = z
            if role == "yoke":
                return
            w = np.interp(v, [-0.22, -0.10, 0.06, 0.16], s.face.get("vee", [0.030, 0.034, 0.052, 0.078]))
            shirt = front & (np.abs(u) < w)
            mm[shirt] = mi["shirt"]
            sway = 0.010 + 0.05 * np.clip(-v, 0, 1) * math.sin(self.tie_a * D)
            tie = front & (np.abs(u - sway) < np.interp(v, [-0.2, 0.05, 0.10, 0.125], [0.023, 0.018, 0.015, 0.024])) & (v < 0.128)
            if s.face.get("bow"):
                tie = front & (np.abs(v - 0.112) < 0.008 + np.abs(u) * 0.34) & (np.abs(u) < 0.042)
            elif s.face.get("bands"):  # the two white bands of a barrister
                tie = front & (np.abs(np.abs(u) - 0.016 - np.clip(0.12 - v, 0, 1) * 0.10) < 0.011) & (v < 0.128) & (v > -0.01)
            if "tie" in mi:
                mm[tie] = mi["tie"]
                tt[tie] = np.maximum(tt[tie], 1)
            lap = front & ~shirt & (np.abs(u) < w + np.interp(v, [-0.12, 0.05, 0.12], [0.012, 0.036, 0.030])) & (v > -0.11)
            tt[lap] = np.minimum(tt[lap] + 1, 3)
            edge = front & ~shirt & ~lap & (np.abs(u) < w + np.interp(v, [-0.12, 0.05, 0.12], [0.028, 0.055, 0.050])) & (v > -0.11)
            tt[edge] = np.minimum(tt[edge], 1)
            extras.chain(self, role, u, v, front, mm, tt, mi)
            if "square" in mi:
                sq = front & (np.abs(u + 0.088) < 0.020) & (np.abs(v - 0.045) < 0.010)
                mm[sq] = mi["square"]
        elif role == "skirt":
            if s.top in ("suit", "coat", "longcoat"):
                depth = np.interp(y, [-0.25, 0.25], [0.5, 0.0]) if s.top != "suit" else np.interp(y, [-0.12, 0.12], [0.34, 0.0])
                op = front & (np.abs(z) < 0.024 + depth * 0.26)
                mm[op] = mi["legs"]
                tt[op] = np.minimum(tt[op], 1)
                belt = op & (y > (0.070 if s.top == "suit" else 0.17))
                mm[belt] = mi["belt"]
                edge = front & ~op & (np.abs(z) < 0.024 + depth * 0.26 + 0.016)
                tt[edge] = np.minimum(tt[edge] + 1, 3)
                pocket = (np.abs(np.abs(z) - 0.105) < 0.030) & (np.abs(y - 0.0) < 0.009) & front
                tt[pocket] = 0
            else:
                band = y < -0.020 if s.top != "track" else y < -0.026
                if "trim" in mi:
                    mm[band] = mi["trim"]
        elif role in ("flapL", "flapR"):
            sgn = -1 if role.endswith("L") else 1
            seam = (n[:, 0] > 0.10) & (z * sgn < -0.018 - 0.10 * np.clip(y, 0, 1))
            mm[seam] = mi["legs"]
            tt[seam] = np.minimum(tt[seam], 1)
            pocket = (np.abs(y - 0.055) < 0.010) & (np.abs(z - 0.02 * sgn) < 0.045) & (n[:, 2] * sgn > -0.2)
            tt[pocket] = 0
        elif role in ("thighL", "thighR", "shinL", "shinR") and s.legs == "trouser":
            crease = (np.abs(z) < 0.010) & (n[:, 0] > 0.55)
            tt[crease] = np.minimum(tt[crease] + 1, 3)
        elif role in ("thighL", "thighR", "shinL", "shinR") and s.legs == "track" and "trim" in mi:
            sgn = -1 if role.endswith("L") else 1
            stripe = (np.abs(x) < 0.013) & (n[:, 2] * sgn > 0.3)
            mm[stripe] = mi["trim"]
        elif role in ("thighL", "thighR") and s.legs == "cargo":
            sgn = -1 if role.endswith("L") else 1
            pk = (y > 0.20) & (y < 0.33) & (n[:, 2] * sgn > 0.35)
            tt[pk] = np.minimum(tt[pk] + 1, 3)
            pe = (np.abs(y - 0.20) < 0.012) & (n[:, 2] * sgn > 0.2)
            tt[pe] = 0
        elif role in ("shinL", "shinR") and s.legs == "jeans":
            rip = (np.abs(y - 0.03) < 0.020) & (n[:, 0] > 0.5)
            tt[rip] = np.minimum(tt[rip] + 1, 3)
        elif role in ("shoeL", "shoeR"):
            sole = l[:, 1] < -0.020 * k * s.foot_r
            if "sole" in mi:
                mm[sole] = mi["sole"]
            else:
                tt[sole] = 0
        elif role in ("skull", "jaw", "nose", "beard", "mask"):
            self.face_decal(role, l, n, mm, tt, mi, k)
        elif role in ("hair", "fringe"):
            hx = z * 1000
            streak = (np.sin(hx * 0.16) > 0.55) & (tt >= 2)
            tt[streak] = np.minimum(tt[streak] + 1, 3)
            if "streak" in mi:
                sk = (np.abs(z - 0.045) < 0.016) & (x > -0.05)
                mm[sk] = mi["streak"]
        elif role in ("upperL", "upperR", "foreL", "foreR", "shL", "shR"):
            if s.top == "track" and "trim" in mi:
                sgn = -1 if role.endswith("L") else 1
                stripe = (np.abs(n[:, 0] * 0.6 + 0.0) < 0.17) & (n[:, 2] * sgn > 0.0)
                mm[stripe] = mi["trim"]
            if s.top == "bomber" and "trim" in mi and role.startswith("fore"):
                mm[y > s.fore * 0.74] = mi["trim"]
            if s.top in ("vest", "tank") and "ink" in mi and role.startswith("fore"):
                ink = (np.sin(y * 95 + x * 60) + np.sin(z * 130 - y * 40)) > 0.75
                mm[ink] = mi["ink"]
        elif role == "chest" and s.top == "hoodie":
            zipl = front & (np.abs(z) < 0.009)
            tt[zipl] = 0
        elif role in ("chest", "waist") and s.top in ("track", "bomber"):
            v = y if role == "chest" else y - (s.spine - 0.055)
            zipl = front & (np.abs(z) < 0.011)
            mm[zipl] = mi["trim"]
            if s.top == "track":
                yoke = (v > 0.055) & (v < 0.085)
                mm[yoke] = mi["trim"]
        elif role in ("chest", "waist", "yoke") and s.top == "vest":
            v = y if role == "chest" else y - (s.spine - 0.055) if role == "waist" else 0.15 + 0 * y
            w = np.interp(v, [-0.2, 0.0, 0.14], [0.035, 0.050, 0.075])
            op = front & (np.abs(z) < w)
            if role != "yoke":
                mm[op] = mi["shirt"]
                e = front & ~op & (np.abs(z) < w + 0.016)
                tt[e] = np.minimum(tt[e] + 1, 3)
        elif role in ("chest", "waist", "belly") and s.top == "tank" and "brace" in mi:
            br = (np.abs(np.abs(z) - 0.085) < 0.016)
            mm[br] = mi["brace"]

    def face_decal(self, role, l, n, mm, tt, mi, k):
        s = self.s
        h = s.head_r * k
        f = s.face
        # skull, jaw and nose have their own origins; bring all to the head frame
        off = {"skull": (0, 0.112, 0), "jaw": (0.034, 0.036, 0), "beard": (0.036, 0.018, 0), "mask": (0.036, 0.040, 0)}.get(role)
        if role == "nose":
            tt[:] = np.minimum(tt + 1, 3)
            return
        X, Y, Z = l[:, 0] / h + off[0], l[:, 1] / h + off[1], l[:, 2] / h + off[2]
        fr = X > 0.035
        if role in ("beard", "mask"):
            return
        ey = 0.104
        if f.get("wild"):
            extras.wild_eyes(self, fr, X, Y, Z, mm, tt, mi)
            return
        for sd in (-1, 1):
            zc = 0.037 * sd
            inner = (Z * sd)
            brow_y = 0.133 + (inner - 0.03) * f.get("scowl", 0.35)
            brow = fr & (np.abs(Y - brow_y) < 0.0105) & (inner > 0.008) & (inner < 0.066)
            mm[brow] = mi["hair" if "brow" not in mi else "brow"]
            tt[brow] = 1
            eye = fr & (np.abs(Y - ey) < 0.0135) & (np.abs(Z - zc) < 0.020)
            if self.blink < 0.5:
                mm[eye] = mi["eye"]
                tt[eye] = 1
                white = eye & (inner > 0.040)
                tt[white] = 3
            else:
                tt[eye] = 0
        if f.get("scar"):
            sc = fr & (np.abs(Z - 0.047 - (Y - 0.13) * 0.25) < 0.0085) & (Y > 0.088) & (Y < 0.165)
            mm[sc] = mi["scar"]
            tt[sc] = 3
        if f.get("shades"):
            sh = fr & (np.abs(Y - 0.106) < 0.020) & (np.abs(Z) < 0.078)
            mm[sh] = mi["eye"]
            tt[sh] = 1
            gl = sh & (np.abs(Z - 0.045) < 0.012) & (Y > 0.108)
            tt[gl] = 3
        mouth = fr & (np.abs(Y - 0.036 + np.abs(Z) * 0.12) < (0.009 if self.snarl < 0.5 else 0.015)) & (np.abs(Z) < 0.034)
        if self.snarl >= 0.5 and "eye" in mi:
            mm[mouth] = mi["eye"]
            tt[mouth] = 1
        else:
            tt[mouth] = np.minimum(tt[mouth], 0 if not s.female else 1)
        jawline = (Y < 0.018)
        tt[jawline] = np.minimum(tt[jawline], 1)
        cheek = fr & (np.abs(Z) > 0.044) & (Y < 0.075) & (Y > 0.02)
        tt[cheek] = np.minimum(tt[cheek], 2)

    # -------------------------------------------------------------- blood: fixed to the cloth, so it never swims
    def splats(self, idx, role):
        rng = np.random.default_rng(abs(hash_role(role)) % (2 ** 32))
        n = 46
        return rng.uniform(-1, 1, (n, 3)), rng.uniform(0.35, 1.0, n), rng.random(n)

    def blood(self, role, l, n, mm, tt, mi, tier, idx):
        cloth = np.isin(mm, [mi[m] for m in ("top", "legs") if m in mi])
        if not cloth.any() or "blood" not in mi:
            return
        k = self.s.size
        L = l / k
        amount, big = 0.0, 0.050 if tier < 2 else 0.056
        # ragged noise in cloth space, for the edges of anything soaked rather than spattered
        rag = np.sin(L[:, 0] * 61 + L[:, 2] * 83) * 0.5 + np.sin(L[:, 1] * 97 - L[:, 2] * 71 + 1.3) * 0.5
        soak = np.full(len(L), -1.0)
        if role.startswith("fore"):
            y1 = self.s.fore
            near = np.clip((L[:, 1] - y1 * 0.42) / (y1 * 0.58), 0, 1)
            amount = near * [0, 0.30, 0.95, 1.15][tier]
            soak = near - ([9, 0.56, 0.44, 0.30][tier] + 0.20 * rag)  # the cuffs go first
        elif role in ("chest",):
            v = L[:, 1]
            u = np.abs(L[:, 2])
            lap = (n[:, 0] > 0) * np.exp(-((u - 0.075) / 0.040) ** 2)
            amount = lap * [0, 0.45, 0.82, 1.0][tier] + [0, 0.0, 0.44, 0.66][tier]
            soak = lap - ([9, 0.66, 0.58, 0.44][tier] + 0.34 * rag) - 0.6 * (v > 0.13)  # then the lapels
        elif role in ("waist", "belly", "skirt", "tail", "flapL", "flapR"):
            amount = np.full(len(L), [0, 0.03, 0.52, 0.72][tier])
        elif role.startswith("upper") or role.startswith("sh") and not role.startswith("shin") and not role.startswith("shoe"):
            amount = np.full(len(L), [0, 0.0, 0.46, 0.68][tier])
        elif role.startswith("thigh"):
            amount = np.full(len(L), [0, 0.0, 0.44, 0.64][tier])
        elif role.startswith("shin") or role.startswith("cuff"):
            amount = np.full(len(L), [0, 0.0, 0.36, 0.60][tier])
        else:
            return
        amount = np.broadcast_to(np.asarray(amount, float), (len(L),))
        c, r, t = self.splats(idx, role)
        ext = np.array([0.15, 0.30, 0.16])
        c = c * ext + np.array([0, 0.10 if role[:4] in ("fore", "uppe", "thig", "shin") else 0.0, 0])
        wob = 0.010 * (np.sin(L[:, 0] * 160 + L[:, 1] * 90) + np.sin(L[:, 2] * 170 - L[:, 1] * 120))
        field = soak * 0.06
        for (cx, cy, cz), rr, tt_ in zip(c, r, t):
            sy = 1.0 if tier < 3 else 0.55  # streaks at the last tier
            d = np.sqrt((L[:, 0] - cx) ** 2 + ((L[:, 1] - cy) * sy) ** 2 + (L[:, 2] - cz) ** 2) + wob
            field = np.maximum(field, np.where(tt_ < amount, rr * big * (1 + 0.30 * (tier == 3)) - d, -1))
        wet = cloth & (field > 0)
        mm[wet] = mi["blood"]
        core = wet & (field > 0.010)
        tt[wet] = np.clip(tt[wet], 1, 3)
        tt[core] = np.minimum(tt[core], 2)

    # -------------------------------------------------------------- one frame
    def frame(self, q: Pose, w: int, h: int, ox: float, oy: float, ppm: float, tier: int = 0):
        self.tie_a, self.blink, self.snarl = q.tie, q.blink, q.snarl
        P = self.build(q)
        P.now = P.camera_rows(q.fall, q.fx * self.s.size, q.fy * self.s.size, q.spin)
        B = raster(P, P.now, w, h, ox, oy, ppm, SS)
        self.P, self.B = P, B
        return P, B

    def flat(self, P, B, tier=0):
        """Supersampled index map (material * 8 + tone) and the part map."""
        mat, tone, part = self.shade(P, B, tier)
        idx = np.where(mat >= 0, mat * 8 + tone, -1)
        return idx, part


_H = {}


def hash_role(role: str) -> int:
    h = 2166136261
    for ch in role:
        h = ((h ^ ord(ch)) * 16777619) & 0xFFFFFFFF
    return h


def downsample_index(idx, factor, coverage=0.45):
    """Majority vote through forge_hibit, on arbitrary index values."""
    vals = np.unique(idx[idx >= 0])
    if not len(vals):
        return np.full((idx.shape[0] // factor, idx.shape[1] // factor), -1, np.int32)
    lut = np.full(vals.max() + 1, -1, np.int32)
    lut[vals] = np.arange(len(vals))
    small = np.where(idx >= 0, lut[np.maximum(idx, 0)], -1)
    out = hibit.mode_downsample_blocks(small, factor, len(vals), coverage=coverage)
    return np.where(out >= 0, vals[np.maximum(out, 0)], -1)


def median_down(a, factor, valid):
    H, W = a.shape[0] // factor, a.shape[1] // factor
    b = np.where(valid, a, np.nan).reshape(H, factor, W, factor).transpose(0, 2, 1, 3).reshape(H, W, -1)
    with np.errstate(all="ignore"):
        import warnings
        warnings.simplefilter("ignore")
        return np.nanmedian(b, axis=2)


def finish(fighter: Fighter, idx, part, depth, valid):
    """Majority downsample, then a one-pixel fold line where one part passes in front of another."""
    small = downsample_index(idx, SS)
    prt = downsample_index(np.where(valid, part, -1), SS, coverage=0.4)
    dep = median_down(depth, SS, valid)
    H, W = small.shape
    out = small.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        nb = np.roll(small, (dy, dx), (0, 1))
        npart = np.roll(prt, (dy, dx), (0, 1))
        nd = np.roll(dep, (dy, dx), (0, 1))
        behind = (small >= 0) & (nb >= 0) & (npart != prt) & (nd > dep + 0.030)
        same = (small // 8) == (nb // 8)
        out[behind & same] = (small // 8 * 8)[behind & same]            # deep tone of its own cloth
        soft = behind & ~same & (small % 8 > 0)
        out[soft] = np.minimum(out[soft], (small // 8 * 8 + 1)[soft])
    return out, prt


def colourise(fighter: Fighter, small):
    ramps = list(fighter.s.ramps.values())
    lut = np.zeros((len(ramps) * 8, 3), np.uint8)
    for i, r in enumerate(ramps):
        for t in range(5):
            lut[i * 8 + t] = r[t]
    rgba = np.zeros((*small.shape, 4), np.uint8)
    m = small >= 0
    rgba[m, :3] = lut[small[m]]
    rgba[m, 3] = 255
    return rgba


def outline(rgba, colour):
    """One dark pixel outside the silhouette."""
    m = rgba[..., 3] > 0
    ring = hibit.outline_ring(np.where(m, 0, -1))
    rgba = rgba.copy()
    rgba[ring, :3] = colour
    rgba[ring, 3] = 255
    return rgba


def clean(rgba):
    """Lone pixels take their neighbours' majority unless they are a feature (eyes, glints)."""
    m = rgba[..., 3] > 0
    pal, inv = np.unique(rgba[m][:, :3], axis=0, return_inverse=True)
    idx = np.full(m.shape, -1, np.int32)
    idx[m] = inv
    idx = hibit.clean_isolated(idx, pal)
    out = np.zeros_like(rgba)
    k = idx >= 0
    out[k, :3] = pal[idx[k]]
    out[k, 3] = 255
    return out
