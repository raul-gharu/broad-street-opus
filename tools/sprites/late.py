"""Animations for the later stages: the erratic street enemy and the last three bosses. Same rules as moves.py, which re-exports these."""
from __future__ import annotations

import math

from moves import S, anim, breathe, common, cyc, gait, low, sprint, tau
from rig import Pose


def bare(anims):
    """Reactions are drawn with empty hands, so one set serves a boss who changes weapon."""
    for a in anims:
        a.armed = ""
    return anims


# ---------------------------------------------------------------- the crackhead: hunched, twitching, all elbows
def fiend():
    st = S.but(yaw=46, py=0.80, pitch=24, tp=16, hp=-14, hr=8, lh=(0.40, 1.06, -0.22), rh=(0.30, 0.98, 0.34), le=(-0.6, -0.4, -1), re=(-0.6, -0.4, 1), lopen=1, ropen=1,
               lf=(0.20, 0.075, -0.12), rf=(-0.20, 0.09, 0.14), rfp=12)
    # no rhythm to it: each drawing is a separate jerk
    jerks = [dict(), dict(hr=-14, hy=14, lh=(0.30, 1.30, -0.10), lwy=30), dict(hr=18, hp=-22, tp=10, rh=(0.12, 1.34, 0.16), py=0.785), dict(hy=50, hr=4, lh=(0.46, 0.96, -0.30)),
             dict(hr=-20, hp=-4, tp=22, rh=(0.38, 0.90, 0.30), py=0.79, snarl=1), dict(hr=10, hy=8, lh=(0.16, 1.30, 0.02), rh=(0.20, 1.22, 0.16))]
    A = [cyc("idle", 40, 6, lambda p: st.but(**jerks[round(p * 6) % 6]))]

    def scuttle(p):
        q = gait(st, stride=0.30, lift=0.12, bob=0.040, yaw=30, pitch=26, arm=0.16)(p)
        return q.but(hr=16 * math.sin(p * tau * 2 + 0.7), hp=-18, tp=18, lh=(0.34 - 0.14 * math.cos(p * tau), 1.16 + 0.12 * math.sin(p * tau * 2), -0.24), lopen=1, ropen=1)
    A.append(cyc("walk", 30, 8, scuttle))

    def flap(p):
        q = sprint(st)(p)
        c, s = math.cos(p * tau), math.sin(p * tau)
        return q.but(pitch=20, hp=-22, hr=14 * s, snarl=1, lh=(0.30 + 0.16 * c, 1.56 + 0.22 * s, -0.30), rh=(0.26 - 0.16 * c, 1.56 - 0.22 * s, 0.34), le=(-0.4, -0.2, -1), re=(-0.4, -0.2, 1), lopen=1, ropen=1)
    A.append(cyc("run", 20, 8, flap))
    # windmill: three open-handed slaps with the whole body behind them
    a0 = st.but(px=-0.03, yaw=82, tw=22, pitch=8, rh=(-0.22, 1.62, 0.34), re=(-1, 0.5, 0.6), lh=(0.34, 1.20, -0.16), snarl=1)
    a1 = st.but(px=0.08, yaw=6, tw=-30, pitch=24, rh=(0.66, 1.20, 0.04), re=(0, 0.5, 1), lh=(-0.10, 1.56, -0.30), le=(-1, 0.5, -0.6), snarl=1, hr=-12)
    a2 = st.but(px=0.14, yaw=86, tw=28, pitch=22, lh=(0.68, 1.22, -0.10), le=(0, 0.5, -1), rh=(-0.16, 1.60, 0.32), re=(-1, 0.5, 0.6), snarl=1, hr=14)
    a3 = st.but(px=0.20, yaw=0, tw=-34, pitch=32, rh=(0.64, 1.02, -0.02), re=(0, 0.5, 1), lh=(0.06, 1.24, -0.30), snarl=1, hr=-10, rf=(-0.36, 0.13, 0.12), rfp=40)
    A.append(anim("flail", 56, [(0, st), (10, a0, "out"), (13, a0), (16, a1, "snap"), (20, a1), (25, a2, "snap"), (29, a2), (34, a3, "snap"), (40, a3), (56, st)], [0, 5, 11, 15, 18, 24, 27, 33, 36, 46, 51]))
    # throws himself bodily and lands on his face
    c0 = low(st, 0.56, pitch=44, tp=16, hp=-34, lh=(0.02, 0.70, -0.34), rh=(-0.08, 0.72, 0.40), rf=(-0.34, 0.12, 0.12), rfp=40, snarl=1)
    f0 = st.but(py=0.74, pitch=62, tp=14, hp=-54, lh=(0.92, 1.12, -0.20), rh=(0.90, 1.04, 0.22), le=(0, -0.4, -1), re=(0, -0.4, 1), lf=(-0.34, 0.34, -0.10), rf=(-0.56, 0.30, 0.12), lfp=70, rfp=76, lk=(0.6, 0.2, 0), rk=(0.4, 0.2, 0.2), snarl=1, tail=30)
    g0 = S.but(yaw=36, py=0.28, px=0.10, pitch=72, tp=12, hp=-30, lh=(0.72, 0.10, -0.26), rh=(0.66, 0.10, 0.28), le=(-0.4, 1, -0.6), re=(-0.4, 1, 0.6), lf=(-0.52, 0.10, -0.12), rf=(-0.60, 0.10, 0.14), lfp=70, rfp=70, lk=(0.4, -0.4, -0.3), rk=(0.4, -0.4, 0.4), lopen=1, ropen=1, snarl=1)
    g1 = low(st, 0.52, pitch=40, tp=14, hp=-10, lh=(0.36, 0.52, -0.24), rh=(0.20, 0.50, 0.32))
    A.append(anim("lunge", 72, [(0, st), (12, c0, "out"), (20, c0.but(px=-0.05)), (24, f0, "snap"), (40, f0.but(py=0.60, pitch=68)), (46, g0, "in"), (58, g0), (66, g1), (72, st)], [0, 6, 12, 18, 22, 32, 42, 48, 60, 67]))
    h0 = st.but(px=-0.06, pitch=-4, tp=-14, hp=-34, py=0.83, lh=(0.34, 1.28, -0.20), rh=(0.28, 1.24, 0.26))
    h1 = st.but(px=0.16, pitch=44, tp=22, hp=18, py=0.78, lh=(0.30, 1.04, -0.28), rh=(0.22, 1.00, 0.32), rf=(-0.36, 0.13, 0.12), rfp=42, snarl=1)
    A.append(anim("headbutt", 44, [(0, st), (12, h0, "out"), (17, h0), (20, h1, "snap"), (27, h1), (44, st)], [0, 6, 12, 19, 28, 36]))
    s0 = low(st, 0.66, pitch=36, tp=20, hp=20, lh=(0.16, 1.40, -0.12), rh=(0.14, 1.40, 0.14), le=(0.2, -1, -0.8), re=(0.2, -1, 0.8), blink=1)
    s1 = st.but(py=0.84, pitch=-8, tp=-16, hp=-34, lh=(0.24, 1.10, -0.54), rh=(-0.06, 1.08, 0.60), le=(-0.2, -0.3, -1), re=(-0.2, -0.3, 1), snarl=1)
    A.append(anim("scream", 60, [(0, st), (12, s0, "out"), (18, s0), (22, s1, "snap"), (34, s1.but(hr=16)), (46, s1.but(hr=-12, py=0.825)), (60, st)], [0, 6, 12, 21, 27, 33, 39, 45, 54]))
    return A + common(st)


# ---------------------------------------------------------------- Gauntlet: upright, patient, one hand that matters
def gauntlet():
    st = S.but(yaw=40, py=0.885, pitch=2, tp=2, hp=-4, lh=(0.14, 0.92, -0.26), le=(-0.6, -1, -0.5), rh=(0.34, 1.20, 0.20), re=(-0.3, -1, 0.6), lf=(0.20, 0.075, -0.09), rf=(-0.22, 0.08, 0.12), rfp=6)
    A = [cyc("idle", 70, 6, breathe(st, 0.012, 0.010)), cyc("walk", 46, 8, gait(st, stride=0.30, lift=0.06, bob=0.018, yaw=28, pitch=5, arm=0.03))]
    b0 = st.but(px=-0.04, yaw=-10, tw=-26, rh=(0.06, 1.38, -0.20), re=(0.8, 0.2, 0.6), lh=(0.10, 0.94, -0.30), hy=18)
    b1 = st.but(px=0.13, yaw=70, tw=30, pitch=8, rh=(0.78, 1.34, 0.16), re=(0.2, 0.2, 1), lh=(-0.14, 0.94, -0.26), lf=(0.34, 0.075, -0.09), rf=(-0.32, 0.11, 0.12), rfp=30, tail=22, flare=0.4)
    A.append(anim("backfist", 56, [(0, st), (16, b0, "out"), (23, b0.but(px=-0.06)), (26, b1, "snap"), (36, b1), (56, st)], [0, 6, 12, 19, 25, 28, 38, 45, 51]))
    h0 = st.but(px=-0.05, yaw=62, pitch=-12, tp=-10, py=0.91, rh=(-0.02, 1.90, 0.16), re=(-0.8, 0.4, 0.8), lh=(0.34, 1.20, -0.18), hp=-10, lf=(0.24, 0.10, -0.09), lfp=-10)
    h1 = st.but(px=0.12, yaw=14, pitch=44, tp=24, py=0.62, rh=(0.56, 0.20, 0.06), re=(-0.2, 0.5, 1), lh=(0.02, 0.84, -0.38), hp=-8, lf=(0.36, 0.075, -0.12), rf=(-0.36, 0.12, 0.14), rfp=44, lk=(1, 0.7, -0.3), rk=(0.8, 0.1, 0.6), tail=30, flare=0.6)
    A.append(anim("hammer", 78, [(0, st), (18, h0, "out"), (32, h0.but(px=-0.08, rh=(-0.05, 1.94, 0.18))), (36, h1, "snap"), (56, h1), (68, low(st, 0.74, pitch=20)), (78, st)], [0, 6, 12, 20, 33, 36, 46, 60, 66, 72]))
    g0 = st.but(yaw=30, py=0.86, pitch=6, rh=(0.42, 1.44, 0.02), re=(0.2, -1, 0.7), lh=(0.16, 1.10, -0.24), hp=2)
    A.append(cyc("guard", 60, 6, lambda p: gait(g0, stride=0.16, lift=0.04, bob=0.010, yaw=26, pitch=7, arm=0.0)(p).but(rh=(0.42, 1.44, 0.02), lh=(0.14, 1.06, -0.26))))
    r0 = st.but(px=-0.06, yaw=72, tw=14, py=0.85, rh=(-0.12, 1.26, 0.34), re=(-1, -0.2, 0.7), lh=(0.52, 1.32, -0.08), lopen=1, hp=-2)
    A.append(anim("reach", 36, [(0, st), (12, r0, "out"), (36, r0.but(px=-0.10))], [0, 5, 10, 24]))
    r1 = st.but(px=0.14, yaw=4, tw=-28, pitch=26, tp=8, py=0.78, rh=(0.80, 1.34, 0.04), re=(0, 0.1, 1), lh=(-0.10, 0.96, -0.34), lf=(0.44, 0.085, -0.08), rf=(-0.46, 0.15, 0.10), rfp=50, hp=-16, tail=46, flare=0.6)
    A.append(anim("grasp", 24, [(0, low(st, 0.78, pitch=20)), (3, r1, "snap"), (24, r1.but(rf=(-0.50, 0.16, 0.10)))], [0, 2, 12]))
    z0 = st.but(px=0.02, yaw=18, pitch=-6, py=0.89, rh=(0.52, 1.66, 0.04), re=(0, -1, 0.6), lh=(-0.06, 0.94, -0.32), hp=-14)
    A.append(anim("seize", 40, [(0, z0), (20, z0.but(rh=(0.52, 1.70, 0.04))), (40, z0)], [0, 20], loop=True))
    z1 = st.but(px=0.14, yaw=-24, tw=-34, pitch=34, tp=16, py=0.78, rh=(0.66, 0.84, -0.20), re=(0.2, 0.6, 1), lh=(-0.10, 0.96, -0.34), rf=(-0.42, 0.13, 0.12), rfp=46, tail=36, flare=0.6)
    A.append(anim("hurl", 44, [(0, z0), (6, z0.but(yaw=54, rh=(0.16, 1.74, 0.24)), "out"), (10, z1, "snap"), (26, z1), (44, st)], [0, 4, 9, 13, 28, 36]))
    t0 = st.but(py=0.905, yaw=52, pitch=-3, tp=-2, hy=36, hp=-6, lh=(0.06, 0.88, -0.30), rh=(0.44, 1.10, 0.16), re=(0, -1, 0.5), rf=(-0.16, 0.075, 0.11), rfp=0)
    A.append(anim("taunt", 70, [(0, st), (14, t0, "out"), (26, t0.but(rh=(0.46, 1.44, 0.10))), (48, t0.but(rh=(0.46, 1.42, 0.10))), (70, st)], [0, 7, 14, 20, 27, 50, 59]))
    dz = st.but(px=-0.02, yaw=48, py=0.79, pitch=18, tp=14, hp=22, lh=(0.22, 0.78, -0.24), rh=(0.20, 0.60, 0.26))
    A.append(cyc("dazed", 48, 4, lambda p: dz.but(roll=6 * math.sin(p * tau), hr=10 * math.sin(p * tau + 0.6))))
    return A + common(st, False)


# ---------------------------------------------------------------- Tempest: never flat-footed, everything turns
def tempest():
    st = S.but(yaw=54, py=0.885, pitch=4, lh=(0.38, 1.34, -0.08), rh=(0.10, 1.24, 0.26), lf=(0.18, 0.080, -0.08), rf=(-0.22, 0.11, 0.11), rfp=24)

    def bounce(p):
        h = abs(math.sin(p * tau))
        s = math.sin(p * tau)
        return st.but(py=0.868 + 0.036 * h, px=0.012 * s, lf=(0.18, 0.08 + 0.024 * h, -0.08), rf=(-0.22, 0.10 + 0.026 * h, 0.11), lfp=14 * h, rfp=22 + 12 * h, lh=(0.38 + 0.03 * s, 1.34 + 0.02 * h, -0.08), rh=(0.10 - 0.03 * s, 1.24, 0.26), tail=12 * s)
    A = [cyc("idle", 46, 6, bounce), cyc("walk", 32, 8, gait(st, stride=0.34, lift=0.11, bob=0.026, yaw=32, pitch=8, arm=0.08)), cyc("run", 22, 8, sprint(st))]
    # roundhouse, back kick, then a tornado kick to finish
    r0 = st.but(yaw=6, tw=14, py=0.90, rf=(0.02, 0.58, 0.20), rfp=44, rk=(0.7, 0.6, 0.9), lf=(0.02, 0.08, -0.03), lfy=-26)
    r1 = st.but(px=0.03, yaw=-58, tw=22, pitch=-16, roll=-14, py=0.93, hy=8, rf=(0.74, 1.36, 0.02), rfp=-6, rfy=-20, rk=(0.3, 0.7, 0.6), lf=(0.0, 0.10, -0.02), lfy=-64, lfp=14, lh=(0.12, 1.30, 0.12), rh=(-0.34, 1.00, 0.12), tail=30, flare=0.6)
    k1 = st.but(px=0.08, yaw=204, tw=14, py=0.90, pitch=32, tp=4, hy=330, lh=(-0.44, 1.02, 0.16), rh=(-0.06, 1.06, -0.24), lf=(0.0, 0.09, 0.0), lfy=160, lfp=10, rf=(0.86, 1.00, 0.0), rfy=176, rfp=62, rk=(0.2, -0.4, -0.8), lk=(-0.8, 0.2, 0.4), flare=0.8)
    j0 = st.but(px=0.10, yaw=330, py=1.00, pitch=4, hy=380, lh=(0.16, 1.40, -0.16), rh=(0.0, 1.30, 0.22), lf=(0.10, 0.50, -0.05), lfy=330, rf=(-0.06, 0.42, 0.08), rfy=340, rfp=40, lk=(1, 0.5, 0), rk=(1, 0.4, 0.2), tail=40, flare=0.9)
    j1 = st.but(px=0.14, yaw=306, tw=22, pitch=-18, roll=-10, py=1.04, hy=368, rf=(0.78, 1.34, 0.02), rfp=-6, rfy=340, rk=(0.3, 0.7, 0.6), lf=(-0.04, 0.52, -0.02), lfy=300, lfp=40, lk=(1, 0.3, 0.2), lh=(0.12, 1.34, 0.12), rh=(-0.34, 1.06, 0.12), tail=44, flare=1.0)
    end = st.but(yaw=414, hy=392, lfy=374, rfy=412)
    A.append(anim("combo", 80, [(0, st), (9, r0, "out"), (14, r1, "snap"), (19, r1), (30, k1, "snap"), (36, k1), (44, j0, "out"), (50, j1, "snap"), (58, j1), (66, end.but(py=0.72, pitch=20)), (80, end)], [0, 5, 10, 14, 17, 24, 29, 33, 41, 46, 50, 54, 62, 70, 75]))
    # low spinning sweep
    w0 = low(st, 0.52, pitch=18, lh=(0.30, 0.70, -0.20), rh=(0.02, 0.40, 0.30))
    w1 = S.but(yaw=-50, py=0.40, pitch=12, tp=6, hy=10, lh=(0.10, 0.30, -0.34), rh=(-0.34, 0.66, 0.20), lf=(0.02, 0.08, -0.05), lfy=-50, rf=(0.84, 0.16, 0.06), rfp=-20, rfy=-20, lk=(0.8, 1, -0.3), rk=(0.4, 0.8, 0.4), tail=34, flare=0.7)
    w2 = w1.but(yaw=-120, hy=-40, rf=(0.30, 0.16, -0.76), rfy=-90, lfy=-110, rh=(-0.20, 0.66, 0.34))
    A.append(anim("sweep", 52, [(0, st), (12, w0, "out"), (18, w0), (22, w1, "snap"), (28, w2, "out"), (34, w2), (44, low(st, 0.66, pitch=18)), (52, st)], [0, 6, 12, 20, 23, 27, 32, 40, 47]))
    # the spin: wound up, then a blur of arms and coat
    c0 = low(st, 0.66, yaw=130, tw=34, pitch=14, hy=64, lh=(0.10, 1.10, 0.34), rh=(-0.34, 1.04, 0.14))
    A.append(anim("coil", 36, [(0, st), (14, c0, "out"), (36, c0.but(yaw=142, py=0.64))], [0, 5, 10, 16, 26]))

    def spin(p):
        y = -360 * p
        a = math.radians(y)
        o = lambda b, d, h: (math.cos(a + b) * d, h, math.sin(a + b) * d)
        return S.but(yaw=y, hy=y, py=0.90 + 0.02 * math.sin(p * tau * 2), pitch=6, tp=4, lh=o(0.2, 0.62, 1.30), rh=o(math.pi + 0.2, 0.62, 1.26), le=(0, 0.2, -1), re=(0, 0.2, 1),
                     rf=o(0.5, 0.60, 0.62), rfy=y, rfp=-10, lf=(0.0, 0.10, 0.0), lfy=y, lfp=24, lk=o(0, 1, 0.3), rk=o(0.4, 1, 0.5), tail=40, flare=1.0, lopen=1, ropen=1)
    A.append(cyc("whirl", 16, 8, spin))
    u0 = st.but(py=0.90, yaw=60, pitch=-12, tp=-14, hp=-24, hy=30, lh=(0.20, 1.84, -0.34), rh=(0.02, 1.84, 0.40), le=(-0.2, -0.2, -1), re=(-0.2, -0.2, 1), lopen=1, ropen=1, snarl=1, tail=26, flare=0.8)
    A.append(anim("call", 64, [(0, st), (12, low(st, 0.70, pitch=24, hp=14), "out"), (20, u0, "snap"), (34, u0.but(py=0.885, hr=6)), (48, u0.but(hr=-6)), (64, st)], [0, 6, 12, 19, 26, 34, 42, 54]))
    a0 = st.but(py=0.98, yaw=-10, pitch=-10, rf=(0.34, 1.62, 0.06), rfp=-60, rk=(0.6, 0.9, 0.3), lf=(-0.10, 0.44, -0.06), lk=(1, 0.4, 0), lfp=40, lh=(0.20, 1.24, -0.20), rh=(-0.24, 1.16, 0.26), tail=-30, flare=0.8)
    a1 = a0.but(pitch=14, rf=(0.76, 0.70, 0.04), rfp=-10, tail=40)
    A.append(anim("axe", 40, [(0, low(st, 0.68, pitch=20)), (5, a0, "snap"), (26, a0), (34, a1, "in"), (40, a1)], [0, 4, 28, 33]))
    dz = st.but(yaw=50, py=0.80, pitch=10, tp=10, hp=18, lh=(0.28, 0.86, -0.36), rh=(-0.06, 0.82, 0.44))
    A.append(cyc("dazed", 40, 6, lambda p: dz.but(roll=10 * math.sin(p * tau), px=0.04 * math.cos(p * tau), hr=18 * math.sin(p * tau + 0.6), yaw=50 + 16 * math.sin(p * tau))))
    t0 = st.but(py=0.91, yaw=58, pitch=-4, tp=-6, hy=34, hp=-8, lh=(0.54, 1.30, -0.10), lopen=1, rh=(-0.06, 0.92, 0.32), rf=(-0.16, 0.08, 0.11), rfp=0)
    A.append(anim("taunt", 60, [(0, st), (12, t0, "out"), (20, t0.but(lh=(0.40, 1.34, -0.06), lopen=0)), (28, t0), (36, t0.but(lh=(0.40, 1.34, -0.06), lopen=0)), (46, t0), (60, st)], [0, 6, 13, 21, 29, 37, 48, 54]))
    return A + common(st, False)


# ---------------------------------------------------------------- The Alderman: a cane for show, a blade for the end
def alderman():
    st = S.but(yaw=50, py=0.905, pitch=-1, tp=0, hp=-3, hy=26, lh=(-0.10, 0.94, -0.24), le=(-1, -0.6, -0.6), rh=(0.35, 0.94, 0.16), re=(-0.4, -1, 0.5), rwy=-58, lf=(0.12, 0.075, -0.09), rf=(-0.12, 0.075, 0.11))
    cane = "cane"
    A = [cyc("idle", 72, 6, breathe(st, 0.010, 0.0), armed=cane), cyc("walk", 46, 8, gait(st, stride=0.27, lift=0.05, bob=0.014, yaw=32, pitch=1, arm=0.03), armed=cane)]
    fg = st.but(yaw=44, py=0.87, pitch=6, rh=(0.24, 1.30, 0.22), rwy=-30, re=(-0.6, -1, 0.5))
    a0 = fg.but(px=-0.03, yaw=72, tw=16, rh=(-0.16, 1.56, 0.28), re=(-1, 0.3, 0.5), rwy=40)
    a1 = fg.but(px=0.10, yaw=8, tw=-28, pitch=14, rh=(0.62, 1.16, 0.04), re=(0, 0.3, 1), rwy=-62, rf=(-0.34, 0.12, 0.10), rfp=38, tail=18, flare=0.3)
    a2 = fg.but(px=0.08, yaw=-22, tw=-34, pitch=12, rh=(0.24, 1.24, -0.30), re=(0.6, 0.2, 0.8), rwy=-10)
    a3 = fg.but(px=0.16, yaw=64, tw=26, pitch=12, rh=(0.68, 1.34, 0.18), re=(0.1, 0.2, 1), rwy=-66, lf=(0.34, 0.075, -0.09), rf=(-0.36, 0.13, 0.10), rfp=40, tail=24, flare=0.4)
    A.append(anim("strike", 54, [(0, st), (10, a0, "out"), (14, a0), (16, a1, "snap"), (21, a1), (26, a2, "out"), (31, a3, "snap"), (38, a3), (54, st)], [0, 5, 10, 15, 18, 23, 30, 34, 42, 48], armed=cane))
    t0 = fg.but(px=-0.08, yaw=76, tw=14, py=0.84, rh=(-0.20, 1.24, 0.24), re=(-1, -0.2, 0.4), rwy=-90, lh=(0.44, 1.22, -0.10), lopen=1)
    t1 = fg.but(px=0.20, yaw=4, tw=-28, pitch=16, py=0.80, rh=(0.78, 1.30, 0.04), re=(0, -0.3, 1), rwy=-90, lh=(-0.16, 1.02, -0.30), lf=(0.46, 0.075, -0.08), rf=(-0.44, 0.14, 0.10), rfp=48, tail=34, flare=0.5)
    A.append(anim("thrust", 62, [(0, st), (16, t0, "out"), (28, t0.but(px=-0.11)), (31, t1, "snap"), (42, t1), (62, st)], [0, 6, 12, 20, 30, 33, 44, 50, 56], armed=cane))
    p0 = st.but(yaw=30, pitch=-2, hp=-6, rh=(0.62, 1.50, 0.06), re=(0, -1, 0.5), rwy=-78, lh=(-0.12, 0.92, -0.26))
    A.append(anim("order", 70, [(0, st), (14, p0, "out"), (40, p0.but(rh=(0.62, 1.52, 0.06))), (48, p0.but(rh=(0.66, 1.16, 0.06), rwy=-96), "snap"), (58, p0.but(rh=(0.66, 1.16, 0.06), rwy=-96)), (70, st)], [0, 6, 12, 42, 47, 51, 62], armed=cane))
    c0 = fg.but(yaw=62, py=0.89, pitch=0, rh=(0.40, 1.30, 0.06), re=(-0.2, -1, 0.6), rwy=10, lh=(-0.16, 0.98, -0.20), hp=2)
    A.append(anim("counter", 40, [(0, st), (8, c0, "out"), (24, c0.but(py=0.885)), (40, c0)], [0, 4, 8, 24], armed=cane))
    A.append(anim("riposte", 40, [(0, c0), (4, a3, "snap"), (10, t1, "snap"), (22, t1), (40, st)], [0, 2, 5, 8, 11, 24, 32], armed=cane))
    tt = st.but(yaw=58, hp=-10, pitch=-3, lh=(0.30, 1.24, -0.16), lopen=1, le=(-0.2, -1, -0.5))
    A.append(anim("taunt", 70, [(0, st), (14, tt, "out"), (28, tt.but(lh=(0.38, 1.16, -0.22))), (48, tt.but(lh=(0.30, 1.26, -0.14))), (70, st)], [0, 7, 14, 24, 36, 52, 61], armed=cane))
    dz = st.but(yaw=50, py=0.80, pitch=18, tp=14, hp=24, lh=(0.24, 0.76, -0.20), rh=(0.20, 0.66, 0.26))
    A.append(cyc("dazed", 48, 4, lambda p: dz.but(roll=6 * math.sin(p * tau), hr=10 * math.sin(p * tau + 0.6)), armed=""))
    # last phase: the cane comes apart and the politeness goes with it
    sw = "sword"
    s2 = S.but(yaw=36, py=0.865, pitch=8, tp=4, rh=(0.34, 1.20, 0.18), re=(-0.4, -1, 0.5), rwy=-66, lh=(-0.10, 1.16, -0.34), le=(-0.8, 0, -1), lf=(0.24, 0.075, -0.09), rf=(-0.26, 0.10, 0.11), rfp=20, hp=-2)
    d0 = st.but(yaw=64, py=0.88, rh=(0.06, 1.12, 0.10), lh=(0.16, 1.06, -0.04), rwy=-100, hp=10)
    d1 = s2.but(yaw=20, pitch=-8, tp=-10, rh=(0.34, 1.86, 0.12), re=(-0.4, 0.2, 1), rwy=-50, lh=(-0.28, 0.92, -0.40), hp=-20, tail=30, flare=0.8, snarl=1)
    A.append(anim("draw", 74, [(0, st), (16, d0, "out"), (24, d0), (30, d1, "snap"), (56, d1.but(py=0.855)), (74, s2)], [0, 7, 14, 25, 30, 42, 60, 67], armed=sw))
    A.append(cyc("idle2", 52, 6, breathe(s2, 0.016, 0.016), armed=sw))
    A.append(cyc("walk2", 34, 8, gait(s2, stride=0.34, lift=0.08, bob=0.020, yaw=26, pitch=10, arm=0.04), armed=sw))
    x0 = s2.but(px=-0.04, yaw=84, tw=24, rh=(-0.26, 1.60, 0.24), re=(-1, 0.3, 0.5), rwy=50, lh=(0.38, 1.24, -0.12))
    x1 = s2.but(px=0.14, yaw=2, tw=-32, pitch=20, py=0.81, rh=(0.64, 1.06, 0.00), re=(0, 0.3, 1), rwy=-60, lh=(-0.20, 1.10, -0.34), rf=(-0.40, 0.13, 0.10), rfp=44, tail=30, flare=0.6)
    x2 = x1.but(yaw=-34, tw=-38, rh=(0.26, 0.92, -0.34), rwy=-30)
    x3 = s2.but(px=0.20, yaw=70, tw=30, pitch=14, py=0.81, rh=(0.68, 1.42, 0.20), re=(0.1, 0.2, 1), rwy=-64, lh=(-0.20, 1.06, -0.30), rf=(-0.42, 0.14, 0.10), rfp=46, tail=30, flare=0.6)
    x4 = s2.but(px=0.24, yaw=6, tw=-26, pitch=30, tp=12, py=0.74, rh=(0.62, 0.76, 0.04), re=(0, 0.4, 1), rwy=-66, lh=(-0.18, 1.02, -0.34), lf=(0.42, 0.075, -0.09), rf=(-0.44, 0.14, 0.11), rfp=48, tail=34, flare=0.7)
    A.append(anim("slash", 60, [(0, s2), (16, x0, "out"), (24, x0.but(px=-0.07)), (28, x1, "snap"), (33, x2, "out"), (42, x2), (60, s2)], [0, 6, 12, 20, 26, 29, 34, 46, 53], armed=sw))
    A.append(anim("flurry", 88, [(0, s2), (12, x0, "out"), (16, x0), (19, x1, "snap"), (24, x2, "out"), (34, x3, "snap"), (40, x3), (48, x3.but(rh=(0.10, 1.80, 0.18), rwy=40, pitch=-6), "out"), (54, x3.but(rh=(0.06, 1.84, 0.20), rwy=46, pitch=-8)), (58, x4, "snap"), (70, x4), (88, s2)], [0, 6, 12, 18, 21, 26, 33, 37, 44, 50, 57, 61, 74, 81], armed=sw))
    # blade down, point dragging, nearly on his knees
    d2 = st.but(yaw=50, py=0.79, pitch=20, tp=14, hp=24, lh=(0.24, 0.74, -0.20), rh=(0.30, 0.72, 0.24), re=(-0.4, -1, 0.5), rwy=-128)
    A.append(cyc("dazed2", 48, 4, lambda p: d2.but(roll=6 * math.sin(p * tau), hr=10 * math.sin(p * tau + 0.6)), armed=sw))
    r0 = low(s2, 0.70, pitch=20, yaw=70, rh=(-0.18, 1.06, 0.26), re=(-1, -0.2, 0.4), rwy=-90, lh=(0.40, 1.14, -0.10), lopen=1)
    A.append(anim("ready", 30, [(0, s2), (10, r0, "out"), (30, r0.but(px=-0.05))], [0, 5, 10, 22], armed=sw))
    l0 = s2.but(px=0.0, yaw=2, py=0.70, pitch=34, tp=8, hp=-20, rh=(0.80, 1.22, 0.04), re=(0, -0.3, 1), rwy=-90, lh=(-0.34, 0.98, -0.34), lf=(0.44, 0.085, -0.08), rf=(-0.50, 0.17, 0.10), rfp=54, tail=60, flare=0.8)
    A.append(anim("dash", 24, [(0, r0), (4, l0, "out"), (24, l0.but(rf=(-0.54, 0.18, 0.10)))], [0, 3, 12], armed=sw))
    k0 = s2.but(py=0.90, yaw=30, pitch=-10, tp=-12, hp=-28, rh=(0.20, 1.94, 0.10), re=(-0.4, 0.2, 1), rwy=-12, lh=(-0.34, 0.96, -0.44), tail=34, flare=0.9, snarl=1)
    A.append(anim("sky", 70, [(0, s2), (14, k0, "out"), (40, k0.but(py=0.885)), (58, k0), (70, s2)], [0, 6, 12, 26, 40, 60], armed=sw))
    return A + bare(common(st, False))
