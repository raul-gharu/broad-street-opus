"""Animation library. Times are in 60 Hz ticks so they line up with the frame data in src/sim/moves.ts.

anim(name, total, keys, at): keys = [(tick, pose, ease)], at = the ticks where a new drawing starts.
"""
from __future__ import annotations

import math
from dataclasses import dataclass

from rig import Pose, lerp_pose, sample


@dataclass
class Anim:
    name: str
    total: int
    at: list
    poses: list
    loop: bool = False
    armed: str | None = None     # weapon held during this animation
    seq: list | None = None      # every tick, for motion arcs


def anim(name, total, keys, at, loop=False, armed=None):
    seq = sample(keys, total + 1)
    return Anim(name, total, list(at), [seq[min(t, total)] for t in at], loop, armed, seq)


def cyc(name, total, n, fn, loop=True, armed=None):
    at = [round(i * total / n) for i in range(n)]
    return Anim(name, total, at, [fn(i / n) for i in range(n)], loop, armed)


S = Pose()
tau = 2 * math.pi


def low(st: Pose, py, **kw):
    """Drop the hips and take the guard down with them."""
    d = py - st.py
    q = st.but(py=py, lh=(st.lh[0] + 0.02, st.lh[1] + d * 0.95, st.lh[2]), rh=(st.rh[0] + 0.03, st.rh[1] + d * 0.95, st.rh[2]))
    return q.but(**kw)


# ---------------------------------------------------------------- shared cycles
def breathe(st: Pose, amp=0.012, sway=0.012):
    def f(p):
        c, s = math.cos(p * tau), math.sin(p * tau)
        return st.but(py=st.py - amp * (0.5 - 0.5 * c), tp=st.tp + 1.6 * s,
                      lh=(st.lh[0] + sway * s, st.lh[1] - amp * 1.5 * (0.5 - 0.5 * c) + 0.008 * s, st.lh[2]),
                      rh=(st.rh[0] + sway * 0.7 * s, st.rh[1] - amp * 1.8 * (0.5 - 0.5 * c) - 0.006 * s, st.rh[2]),
                      tail=st.tail + 3 * s, tie=6 * s)
    return f


def gait(st: Pose, stride=0.35, lift=0.10, bob=0.022, yaw=26, pitch=8, arm=0.06, duty=0.55, width=0.075, hands=True):
    """A walk or run cycle that keeps the fighter's guard. Phase 0 = left heel strike."""
    def foot(p):
        p %= 1.0
        if p < duty:                                   # planted, sliding back under the body
            t = p / duty
            x = stride * (1 - 2 * t)
            y = 0.075 + (0.055 * max(0, (t - 0.72) / 0.28) ** 1.5)
            pitch_ = -14 * max(0, 1 - t * 6) + 38 * max(0, (t - 0.70) / 0.30)
        else:
            t = (p - duty) / (1 - duty)
            e = t * t * (3 - 2 * t)
            x = -stride + 2 * stride * e
            y = 0.13 + lift * math.sin(t * math.pi) - 0.055 * t
            pitch_ = 38 * (1 - t) ** 1.2 - 14 * t
        return x, y, pitch_

    def f(p):
        lx, ly, lp = foot(p)
        rx, ry, rp = foot(p + 0.5)
        c = math.cos(p * tau)
        b = bob * math.cos(2 * p * tau)
        q = st.but(yaw=yaw + 9 * c * -1, tw=11 * c, pitch=pitch, py=st.py + 0.012 - b,
                   lf=(lx, ly, -width), rf=(rx, ry, width), lfy=8, rfy=14, lfp=lp, rfp=rp,
                   lk=(1, 0.1, 0.08), rk=(1, 0.1, 0.18), tail=8 + 7 * math.sin(2 * p * tau), tie=8 * math.sin(2 * p * tau))
        if hands:
            q = q.but(lh=(st.lh[0] - arm * c, st.lh[1] - 0.03 + 0.015 * c, st.lh[2]),
                      rh=(st.rh[0] + arm * c, st.rh[1] - 0.01 - 0.015 * c, st.rh[2]))
        return q
    return f


def sprint(st: Pose):
    g = gait(st, stride=0.50, lift=0.26, bob=0.034, yaw=12, pitch=24, duty=0.36, width=0.06, hands=False)

    def f(p):
        q = g(p)
        c = math.cos(p * tau)
        return q.but(hp=0, hy=24, lh=(0.16 - 0.34 * c, 1.02 + 0.16 * max(0, -c) - 0.02 * c, -0.20), rh=(0.16 + 0.34 * c, 1.02 + 0.16 * max(0, c) + 0.02 * c, 0.24),
                     le=(-1, -0.6, -0.3), re=(-1, -0.6, 0.3), tail=30 + 9 * math.sin(2 * p * tau), flare=0.35, tie=26)
    return f


# ---------------------------------------------------------------- shared reactions
def hurts(st: Pose):
    hi = st.but(px=-0.06, pitch=-10, tp=-10, tw=16, hp=-24, hr=10, hy=20, lh=(0.30, 1.14, -0.20), rh=(-0.10, 1.04, 0.30), snarl=1, tail=-12, py=st.py - 0.01)
    hi2 = lerp_pose(hi, st, 0.40).but(hp=-10, snarl=1)
    lo = st.but(px=-0.04, pitch=30, tp=16, py=st.py - 0.05, hp=30, hy=26, lh=(0.24, 0.98, 0.02), rh=(0.18, 0.96, 0.14), le=(-0.6, -0.6, -0.8), re=(-0.6, -0.6, 0.8), snarl=1, tail=22,
                lf=(0.16, 0.075, -0.09), rf=(-0.30, 0.10, 0.12), rfp=20)
    lo2 = lerp_pose(lo, st, 0.42).but(snarl=1)
    return [anim("hurt1", 18, [(0, hi), (4, hi, "out"), (10, hi2), (18, st)], [0, 6, 12]),
            anim("hurt2", 18, [(0, lo), (4, lo, "out"), (10, lo2), (18, st)], [0, 6, 12])]


def tumble(st: Pose, size=1.0):
    """Knock-down: launched, falling, bounced, lying, getting up."""
    base = st.but(yaw=52, tw=0, pitch=0, tp=0, py=0.90, hy=52, hp=0, snarl=1)
    up = base.but(fall=38, fx=0.36, fy=0.10, pitch=-14, tp=-10, hp=-22, lh=(0.52, 1.24, -0.12), rh=(0.46, 1.10, 0.28), lf=(0.44, 0.40, -0.08), rf=(0.24, 0.20, 0.10), lfp=20, rfp=30, lk=(1, 0.6, 0), rk=(1, 0.4, 0.3), tail=-30)
    flat = base.but(fall=80, fx=0.78, fy=0.34, pitch=-8, hp=-16, lh=(0.42, 1.52, -0.16), rh=(0.36, 1.46, 0.30), lf=(0.40, 0.30, -0.08), rf=(0.24, 0.14, 0.12), lfp=30, rfp=30, lk=(1, 0.4, 0), rk=(1, 0.3, 0.3), tail=-24)
    down_ = base.but(fall=104, fx=0.92, fy=0.42, pitch=10, hp=10, lh=(0.32, 1.62, -0.20), rh=(0.26, 1.58, 0.30), lf=(0.30, 0.16, -0.08), rf=(0.12, 0.06, 0.12), lfp=40, rfp=40, tail=0)
    lie = base.but(fall=91, fx=0.86, fy=0.13, pitch=0, hp=-4, hr=12, lh=(-0.02, 1.02, -0.38), rh=(-0.02, 1.12, 0.40), le=(0, -1, -0.5), re=(0, -1, 0.5), lf=(0.05, 0.05, -0.12), rf=(0.02, 0.05, 0.16), lfp=36, rfp=40, lfy=20, rfy=70, tail=0, blink=1)
    sit = base.but(fall=0, fx=-0.12, py=0.24, pitch=-20, tp=14, hp=18, lh=(0.10, 0.62, -0.24), rh=(-0.34, 0.12, 0.26), lf=(0.62, 0.075, -0.08), rf=(0.36, 0.075, 0.12), lk=(0.4, 1, 0), rk=(0.4, 1, 0.3), tail=40)
    kneel = base.but(py=0.50, pitch=22, tp=12, hp=14, lh=(0.34, 0.74, -0.10), rh=(0.10, 0.42, 0.24), lf=(0.26, 0.075, -0.08), rf=(-0.34, 0.12, 0.10), rfp=60, lk=(1, 0.6, 0), rk=(1, -0.6, 0.2), tail=10)
    rise = st.but(py=0.72, pitch=24, tp=10, hp=10, lh=(0.36, 1.02, -0.08), rh=(0.10, 0.96, 0.24), tail=12)
    return [anim("fall", 30, [(0, up), (12, flat), (30, down_)], [0, 8, 16, 24]),
            anim("down", 8, [(0, lie), (8, lie)], [0]),
            anim("getup", 32, [(0, lie), (8, sit), (18, kneel), (25, rise), (32, st)], [0, 5, 10, 16, 21, 26])]


def held(st: Pose):
    """Gripped behind the neck: bent over, hands on the arms that hold him."""
    h = st.but(px=0.02, py=st.py - 0.05, pitch=20, tp=18, hp=36, lh=(0.36, 1.16, -0.16), rh=(0.34, 1.14, 0.18), lf=(0.10, 0.075, -0.10), rf=(-0.30, 0.10, 0.12), rfp=24, snarl=1, tail=16)
    k = h.but(py=st.py - 0.01, px=-0.05, pitch=34, tp=22, hp=30, rf=(-0.34, 0.14, 0.12), rfp=40)
    return [anim("held", 24, [(0, h), (12, h.but(px=0.04)), (24, h)], [0, 12], loop=True),
            anim("heldhit", 14, [(0, k), (5, k), (14, h)], [0, 8])]


# ---------------------------------------------------------------- hero
def hero():
    st = S
    A = []
    A.append(cyc("idle", 66, 6, breathe(st)))
    A.append(cyc("walk", 40, 10, gait(st)))
    A.append(cyc("run", 26, 8, sprint(st)))
    gun = st.but(rh=(0.24, 1.12, 0.22), re=(-0.6, -1, 0.5), lh=(0.26, 1.24, -0.08), yaw=38)
    A.append(cyc("idle_g", 66, 6, breathe(gun), armed="pistol"))
    A.append(cyc("walk_g", 40, 10, gait(gun, arm=0.02), armed="pistol"))

    # kickboxing: jab, cross, hook, launching uppercut
    j0 = st.but(tw=8, lh=(0.28, 1.36, -0.08), pitch=4)
    j1 = st.but(px=0.07, yaw=40, tw=-22, pitch=9, tp=5, lh=(0.86, 1.45, 0.01), le=(0, -0.7, -0.8), rh=(0.02, 1.28, 0.24), lf=(0.24, 0.075, -0.07), rf=(-0.30, 0.10, 0.09), rfp=20, tail=12, tie=14)
    A.append(anim("jab", 15, [(0, j0), (2, j0), (4, j1, "snap"), (7, j1.but(lh=(0.84, 1.45, 0.01))), (15, st)], [0, 2, 4, 8, 11]))
    c0 = st.but(yaw=60, tw=12, rh=(-0.08, 1.24, 0.24), lh=(0.34, 1.38, -0.05), py=0.85)
    c1 = st.but(px=0.10, yaw=12, tw=-30, pitch=12, tp=8, py=0.845, rh=(0.90, 1.44, 0.03), re=(0, -0.7, 0.7), lh=(0.14, 1.34, -0.14), rf=(-0.36, 0.13, 0.08), rfp=42, rfy=12, lf=(0.24, 0.075, -0.07), tail=18, flare=0.25, tie=20)
    A.append(anim("cross", 17, [(0, c0), (3, c0), (5, c1, "snap"), (8, c1.but(rh=(0.88, 1.44, 0.03))), (17, st)], [0, 3, 5, 9, 13]))
    h0 = st.but(yaw=72, tw=14, py=0.84, lh=(0.24, 1.30, -0.32), le=(-0.4, 0.1, -1), rh=(0.02, 1.30, 0.22))
    h1 = st.but(px=0.08, yaw=2, tw=-26, tp=4, lh=(0.56, 1.45, -0.06), le=(0.3, 0.55, -1.0), rh=(0.05, 1.32, 0.18), rf=(-0.30, 0.10, 0.10), rfp=20, tail=22, flare=0.4, tie=22)
    h2 = h1.but(yaw=-26, tw=-34, lh=(0.34, 1.44, 0.26), le=(0.9, 0.5, -0.6), hy=20)
    A.append(anim("hook", 20, [(0, h0), (4, h0), (6, h1, "snap"), (10, h2, "out"), (20, st)], [0, 3, 6, 8, 11, 15]))
    u0 = st.but(py=0.70, pitch=18, tp=10, yaw=62, tw=16, rh=(0.02, 0.84, 0.26), lh=(0.28, 1.12, -0.10), hp=8, tail=10)
    u1 = st.but(px=0.10, py=0.94, yaw=8, tw=-22, pitch=0, tp=-4, rh=(0.46, 1.54, 0.05), re=(0.6, -1, 0.3), lh=(0.08, 1.12, -0.18), rf=(-0.24, 0.15, 0.08), rfp=48, rfy=8, hp=-8, tail=-18, flare=0.4, tie=-20)
    u2 = u1.but(py=0.97, pitch=-7, tp=-10, rh=(0.34, 1.86, 0.06), hp=-22, tw=-34, lh=(0.02, 1.02, -0.18), tail=-26)
    A.append(anim("uppercut", 34, [(0, st), (5, u0, "out"), (8, u1, "snap"), (12, u2, "out"), (19, u2.but(py=0.955)), (34, st)], [0, 3, 6, 8, 11, 16, 22, 28]))

    # Muay Thai: stepping elbow, clinch knee, low shin kick
    e0 = st.but(yaw=66, tw=18, py=0.84, rh=(-0.14, 1.28, 0.24), re=(-1, 0.1, 0.4), lh=(0.42, 1.30, -0.08), lf=(0.38, 0.13, -0.06), lfp=-14)
    e1 = st.but(px=0.14, yaw=-12, tw=-30, pitch=14, tp=8, py=0.82, rh=(0.12, 1.36, -0.12), re=(1.0, 0.42, 0.25), lh=(0.20, 1.22, -0.18), lf=(0.36, 0.075, -0.06), rf=(-0.44, 0.14, 0.08), rfp=46, rfy=6, tail=26, flare=0.45, tie=26)
    e2 = e1.but(yaw=-34, tw=-36, rh=(0.02, 1.30, -0.18), re=(1.0, 0.25, -0.2), hy=16)
    A.append(anim("elbow", 30, [(0, st), (5, e0, "out"), (8, e1, "snap"), (12, e2, "out"), (18, e2), (30, st)], [0, 3, 6, 8, 11, 16, 21, 25]))
    l0 = st.but(yaw=58, tw=-10, py=0.89, rf=(-0.18, 0.28, 0.20), rfp=40, rk=(0.6, 0.6, 0.7), lfy=-14, lh=(0.34, 1.34, 0.02), rh=(-0.02, 1.30, 0.26))
    l1 = st.but(px=0.02, yaw=-26, tw=22, pitch=-9, py=0.87, rf=(0.64, 0.44, 0.04), rfp=24, rfy=-24, rk=(0.8, 0.3, 0.7), lf=(0.02, 0.08, -0.03), lfy=-46, lh=(0.24, 1.36, 0.10), rh=(-0.30, 1.02, 0.18), tail=22, flare=0.4)
    l2 = l1.but(yaw=-44, rf=(0.52, 0.42, -0.20))
    A.append(anim("lowkick", 26, [(0, st), (4, l0, "out"), (7, l1, "snap"), (11, l2, "out"), (17, l0.but(yaw=10)), (26, st)], [0, 3, 5, 7, 10, 14, 18, 22]))

    # Taekwondo: roundhouse, spinning back kick, flying side kick
    r0 = st.but(yaw=4, tw=14, py=0.90, rf=(0.02, 0.58, 0.20), rfp=44, rk=(0.7, 0.6, 0.9), lf=(0.02, 0.08, -0.03), lfy=-26, lh=(0.30, 1.32, 0.02), rh=(-0.06, 1.18, 0.26))
    r1 = st.but(px=0.02, yaw=-58, tw=22, pitch=-17, roll=-15, tp=0, py=0.93, hy=8, rf=(0.74, 1.50, 0.02), rfp=-6, rfy=-20, rk=(0.3, 0.7, 0.6), lf=(0.0, 0.10, -0.02), lfy=-64, lfp=14, lh=(0.12, 1.30, 0.12), rh=(-0.34, 1.00, 0.12), tail=30, flare=0.75, tie=30)
    r2 = r1.but(yaw=-84, rf=(0.50, 1.44, -0.34), hy=-6, tail=36)
    r3 = st.but(yaw=-40, py=0.90, pitch=-4, rf=(0.16, 0.66, -0.10), rfp=30, rk=(0.9, 0.5, 0.2), lf=(0.0, 0.08, -0.02), lfy=-50, tail=20, flare=0.4)
    A.append(anim("roundhouse", 36, [(0, st), (6, r0, "out"), (10, r1, "snap"), (15, r2, "out"), (22, r3), (29, st.but(yaw=20, py=0.85)), (36, st)], [0, 3, 6, 8, 10, 13, 16, 20, 25, 30]))
    b0 = st.but(yaw=112, tw=26, py=0.80, pitch=8, hy=88, lh=(0.16, 1.16, 0.18), rh=(-0.22, 1.10, 0.16), lf=(0.10, 0.09, -0.02), rf=(-0.16, 0.10, 0.02), lfy=70, rfy=120, rfp=24, tail=18, flare=0.5)
    b1 = st.but(yaw=196, tw=18, py=0.86, pitch=16, hy=286, lh=(-0.26, 1.10, 0.10), rh=(-0.08, 1.04, -0.22), lf=(0.0, 0.08, 0.0), lfy=150, rf=(0.10, 0.52, -0.05), rfy=190, rfp=30, rk=(-0.5, 0.2, -0.6), lk=(-0.8, 0.2, 0.4), tail=22, flare=0.7)
    b2 = st.but(px=0.04, yaw=204, tw=14, py=0.90, pitch=38, tp=4, hy=330, hp=0, lh=(-0.44, 1.02, 0.16), rh=(-0.06, 1.06, -0.24), lf=(0.0, 0.09, 0.0), lfy=160, lfp=10, rf=(0.90, 1.10, 0.0), rfy=176, rfp=66, rk=(0.2, -0.4, -0.8), lk=(-0.8, 0.2, 0.4), tail=6, flare=0.9)
    b3 = st.but(yaw=290, tw=18, py=0.88, pitch=10, hy=372, lh=(0.02, 1.20, -0.22), rh=(0.02, 1.16, 0.24), lf=(0.04, 0.08, 0.0), lfy=250, rf=(0.18, 0.46, 0.10), rfy=300, rfp=30, rk=(0.7, 0.4, -0.3), lk=(0.5, 0.2, -0.6), tail=24, flare=0.7)
    end = st.but(yaw=406, hy=392, lfy=374, rfy=412)
    A.append(anim("spinkick", 42, [(0, st), (6, b0, "out"), (11, b1), (15, b2, "snap"), (20, b2.but(pitch=36)), (28, b3), (36, end.but(py=0.84)), (42, end)], [0, 3, 6, 9, 12, 15, 19, 23, 27, 32, 37]))

    # air
    ju = st.but(py=0.90, yaw=34, pitch=8, lf=(0.16, 0.26, -0.07), rf=(-0.18, 0.16, 0.09), lfp=20, rfp=46, lh=(0.30, 1.40, -0.12), rh=(0.02, 1.34, 0.26), tail=26, flare=0.3, tie=20)
    jt = st.but(py=0.92, yaw=34, pitch=12, lf=(0.18, 0.46, -0.07), rf=(-0.06, 0.38, 0.10), lfp=16, rfp=46, lk=(1, 0.7, 0), rk=(1, 0.6, 0.3), lh=(0.34, 1.26, -0.12), rh=(0.02, 1.18, 0.28), tail=4, tie=0)
    jd = st.but(py=0.90, yaw=36, pitch=4, lf=(0.20, 0.20, -0.07), rf=(-0.16, 0.14, 0.09), lfp=8, rfp=24, lh=(0.30, 1.50, -0.20), rh=(-0.06, 1.46, 0.32), tail=-30, flare=0.5, tie=-34)
    A.append(anim("jump", 40, [(0, low(st, 0.72, pitch=16)), (4, ju, "out"), (18, jt), (30, jd), (40, jd)], [0, 3, 10, 18, 26]))
    A.append(anim("land", 9, [(0, st.but(py=0.70, pitch=18, tp=8, lh=(0.36, 1.02, -0.12), rh=(0.04, 0.98, 0.30))), (9, st)], [0, 5]))
    k0 = st.but(py=0.96, yaw=-10, pitch=2, rf=(0.10, 0.62, 0.10), rk=(1, 0.6, 0.2), lf=(-0.06, 0.52, -0.05), lk=(1, 0.4, 0), lh=(0.24, 1.40, 0.06), rh=(-0.10, 1.22, 0.24), tail=16, flare=0.4)
    k1 = st.but(py=1.02, yaw=-54, pitch=-24, tw=16, hy=8, rf=(0.86, 0.98, 0.02), rfp=-8, rfy=-12, lf=(0.0, 0.60, -0.06), lk=(1, 0.2, 0.2), lfp=30, lh=(0.10, 1.34, 0.16), rh=(-0.40, 1.24, 0.08), tail=36, flare=0.7, tie=36)
    A.append(anim("airkick", 30, [(0, k0), (4, k1, "snap"), (30, k1)], [0, 4]))
    n0 = st.but(py=0.94, yaw=20, pitch=0, rh=(-0.10, 1.40, 0.24), re=(-1, 0, 0.5), lh=(0.36, 1.30, -0.10), lf=(0.10, 0.44, -0.07), rf=(-0.10, 0.36, 0.10), lk=(1, 0.6, 0), rk=(1, 0.5, 0.2), rfp=40)
    n1 = st.but(py=0.94, yaw=-6, tw=-24, pitch=26, tp=10, rh=(0.62, 0.92, 0.05), re=(0, 0.4, 0.8), lh=(0.12, 1.14, -0.20), lf=(-0.02, 0.44, -0.07), rf=(-0.30, 0.46, 0.10), lk=(1, 0.5, 0), rk=(1, 0.1, 0.2), rfp=56, lfp=40, tail=26, flare=0.4)
    A.append(anim("airfist", 30, [(0, n0), (4, n1, "snap"), (30, n1)], [0, 4]))
    w0 = st.but(py=0.88, yaw=20, pitch=16, rf=(-0.16, 0.36, 0.09), rfp=50, lf=(-0.02, 0.10, -0.06), lfp=30, lh=(0.42, 1.34, -0.10), rh=(0.36, 1.36, 0.14), tail=20)
    w1 = st.but(py=0.99, yaw=4, pitch=-10, tp=6, rf=(0.20, 0.68, 0.06), rfp=46, rk=(1, 0.75, 0.05), lf=(-0.26, 0.30, -0.06), lfp=58, lk=(1, 0.1, 0), lh=(0.34, 1.10, -0.14), rh=(-0.12, 1.02, 0.28), hp=-4, tail=-18, flare=0.5, tie=-20)
    A.append(anim("flyknee", 32, [(0, w0), (5, w0), (8, w1, "snap"), (20, w1.but(pitch=-6)), (26, low(st, 0.74, pitch=14)), (32, st)], [0, 4, 7, 14, 21, 26]))

    # dash: a low slide with the coat flying
    d0 = st.but(py=0.72, pitch=30, tp=6, yaw=24, lf=(0.40, 0.09, -0.07), rf=(-0.44, 0.15, 0.09), rfp=52, lh=(0.36, 1.06, -0.16), rh=(-0.12, 0.96, 0.30), hp=-10, tail=46, flare=0.6, tie=44)
    d1 = d0.but(py=0.69, lf=(0.46, 0.09, -0.07), rf=(-0.50, 0.16, 0.09), tail=52)
    A.append(anim("dash", 18, [(0, low(st, 0.78, pitch=18)), (3, d0, "out"), (12, d1), (18, low(st, 0.82))], [0, 2, 7, 14]))

    # clinch: hold, knee, spin throw
    cl = st.but(px=0.02, yaw=20, pitch=10, py=0.86, lh=(0.52, 1.36, -0.10), rh=(0.50, 1.38, 0.12), le=(0.2, -1, -0.5), re=(0.2, -1, 0.5), lopen=1, ropen=1)
    A.append(anim("clinch", 40, [(0, cl), (20, cl.but(py=0.852, px=0.03)), (40, cl)], [0, 20], loop=True))
    kn0 = cl.but(py=0.88, rf=(-0.34, 0.16, 0.10), rfp=50, pitch=16, px=0.0)
    kn1 = cl.but(px=0.06, py=0.96, pitch=-12, tp=8, rf=(0.20, 0.70, 0.05), rfp=52, rk=(1, 0.85, 0.05), lf=(-0.04, 0.12, -0.05), lfp=26, lh=(0.42, 1.18, -0.10), rh=(0.40, 1.20, 0.12), hp=8, tail=-20, tie=-16)
    A.append(anim("knee", 22, [(0, cl), (5, kn0, "out"), (8, kn1, "snap"), (12, kn1), (22, cl)], [0, 4, 6, 8, 13, 17]))
    def spin(y, py=0.80, pt=4):
        r = y * math.pi / 180
        off = lambda a, d, h: (math.cos(a) * d, h, math.sin(a) * d)
        return st.but(yaw=y, hy=y, py=py, pitch=pt, tw=0, lh=off(r - 0.16, 0.56, 1.20), rh=off(r + 0.16, 0.56, 1.22), le=(0.2, -1, -0.5), re=(0.2, -1, 0.5), lopen=1, ropen=1,
                      lf=off(r - 1.2, 0.20, 0.08), rf=off(r + 2.0, 0.24, 0.09), lfy=y - 10, rfy=y + 30, lk=off(r, 1, 0.2), rk=off(r + 0.4, 1, 0.2), tail=26, flare=1.0)
    A.append(anim("throw", 40, [(0, cl), (5, spin(20), "in"), (13, spin(200, 0.76, -6), "lin"), (20, spin(376, 0.80, 8), "lin"), (26, spin(390, 0.78, 26)), (40, st.but(yaw=406, hy=392, lfy=374, rfy=412))], [0, 4, 7, 10, 13, 16, 19, 23, 28, 34]))

    # gun-fu
    g1 = st.but(px=0.02, yaw=4, tw=-8, pitch=6, py=0.85, rh=(0.62, 1.265, 0.05), re=(0, -1, 0.35), lh=(0.50, 1.20, -0.02), le=(0, -1, -0.5), lopen=0, rwy=0, lfy=4, rfy=30, hy=18)
    g2 = g1.but(rh=(0.54, 1.36, 0.06), rwy=-20, tp=-4, lh=(0.44, 1.28, -0.02))
    A.append(anim("shoot", 16, [(0, g1), (1, g1), (3, g2, "snap"), (8, g1), (16, g1)], [0, 2, 5, 9], armed="pistol"))
    f0 = st.but(px=0.06, yaw=50, tw=10, lh=(0.62, 1.36, -0.04), lopen=1, rh=(-0.02, 1.16, 0.26), py=0.84)
    f1 = st.but(px=0.12, yaw=-8, tw=-26, pitch=12, rh=(0.24, 1.40, -0.02), re=(1, 0.45, 0.4), lh=(0.40, 1.16, -0.10), lopen=1, py=0.83, rf=(-0.36, 0.13, 0.08), rfp=40, tail=22, flare=0.4)
    f2 = st.but(px=0.08, yaw=10, tw=-6, pitch=8, rh=(0.40, 1.02, 0.10), re=(-1, -0.4, 0.4), lh=(0.46, 1.36, -0.08), lopen=1, py=0.83)
    f3 = st.but(px=0.02, yaw=2, tw=-10, pitch=2, rh=(0.62, 1.36, 0.04), re=(0, -1, 0.3), lh=(0.16, 1.18, -0.20), py=0.87, hy=16)
    A.append(anim("gunfu", 50, [(0, f0), (5, f0), (8, f1, "snap"), (13, f1), (17, f2, "out"), (19, f2.but(rwy=-18, rh=(0.34, 1.04, 0.10))), (24, f2), (29, f3, "snap"), (31, f3.but(rwy=-24, rh=(0.54, 1.46, 0.05))), (38, f3), (50, gun)], [0, 5, 8, 12, 16, 18, 22, 27, 30, 34, 42], armed="pistol"))
    t0 = st.but(yaw=62, tw=14, rh=(-0.18, 1.44, 0.24), re=(-1, 0.2, 0.4), lh=(0.40, 1.34, -0.08))
    t1 = st.but(px=0.08, yaw=0, tw=-26, pitch=14, rh=(0.72, 1.30, 0.04), ropen=1, lh=(0.10, 1.16, -0.18), rf=(-0.34, 0.12, 0.08), rfp=36, tail=20)
    A.append(anim("toss", 20, [(0, t0), (4, t0), (7, t1, "snap"), (12, t1), (20, st)], [0, 6, 10, 15]))

    # focus surge, pick-up, straightening the cuffs
    s0 = st.but(py=0.76, pitch=20, tp=14, hp=24, lh=(0.24, 0.96, -0.12), rh=(0.16, 0.94, 0.20), blink=1)
    s1 = st.but(py=0.90, yaw=60, pitch=-6, tp=-12, hp=-16, hy=40, lh=(0.30, 0.98, -0.40), rh=(-0.12, 0.96, 0.50), le=(-0.4, -0.6, -1), re=(-0.4, -0.6, 1), lf=(0.26, 0.075, -0.12), rf=(-0.28, 0.08, 0.14), tail=34, flare=1.0, tie=30, snarl=1)
    A.append(anim("focus", 46, [(0, st), (10, s0, "out"), (18, s0), (22, s1, "snap"), (36, s1.but(tail=26)), (46, st)], [0, 5, 10, 18, 22, 28, 34, 41]))
    A.append(anim("pickup", 16, [(0, st), (6, st.but(py=0.54, pitch=40, tp=16, hp=16, rh=(0.40, 0.16, 0.12), ropen=1, lh=(0.16, 0.74, -0.16), lk=(1, 0.8, 0), rk=(1, 0.2, 0.4)), "out"), (9, st.but(py=0.56, pitch=38, tp=16, hp=14, rh=(0.36, 0.22, 0.12), lh=(0.16, 0.74, -0.16), lk=(1, 0.8, 0), rk=(1, 0.2, 0.4))), (16, st)], [0, 4, 11]))
    v0 = st.but(yaw=58, pitch=0, tp=0, py=0.915, hy=48, hp=2, lf=(0.12, 0.075, -0.09), rf=(-0.10, 0.075, 0.10), rfp=0, rfy=62, lfy=30, lh=(0.16, 0.86, -0.22), rh=(-0.12, 0.84, 0.28), le=(-0.4, -1, -0.4), re=(-0.4, -1, 0.4))
    v1 = v0.but(lh=(0.24, 1.08, 0.10), rh=(0.20, 1.10, 0.16), hp=20, ropen=1)
    v2 = v0.but(rh=(0.10, 1.26, 0.13), lh=(0.12, 0.88, -0.20), hp=-4, hy=40, ropen=1, tie=-8)
    A.append(anim("victory", 100, [(0, st), (14, v0), (26, v1), (44, v1.but(rh=(0.17, 1.12, 0.17))), (58, v2), (76, v2.but(rh=(0.09, 1.23, 0.13))), (90, v0), (100, v0)], [0, 7, 14, 21, 28, 40, 52, 60, 72, 84, 94]))
    # picked up by the collar: hands at his throat, feet looking for the ground
    z0 = st.but(px=-0.02, py=0.93, yaw=58, pitch=-12, tp=-10, hp=-28, lh=(0.24, 1.42, -0.06), rh=(0.22, 1.38, 0.10), le=(0.4, -1, -0.7), re=(0.4, -1, 0.7), lf=(0.16, 0.22, -0.10), rf=(-0.12, 0.12, 0.10), lfp=34, rfp=48, snarl=1, tail=-10, tie=-12)
    z1 = z0.but(lf=(-0.06, 0.14, -0.10), rf=(0.18, 0.28, 0.10), lfp=46, rfp=26, hr=8, px=0.0)
    A.append(anim("seized", 24, [(0, z0), (12, z1), (24, z0)], [0, 6, 12, 18], loop=True))
    A += hurts(st) + tumble(st)
    return A


# ---------------------------------------------------------------- street enemies
def common(st: Pose, grab=True):
    return hurts(st) + tumble(st) + (held(st) if grab else [])


def brawler():
    """Bare-knuckle bruiser: slow, square stance, big telegraphed swings."""
    st = S.but(yaw=40, py=0.86, pitch=10, tp=8, lh=(0.32, 1.22, -0.10), rh=(0.08, 1.12, 0.32), lf=(0.18, 0.075, -0.10), rf=(-0.24, 0.09, 0.13), snarl=1)
    A = [cyc("idle", 56, 4, breathe(st, 0.018, 0.016)), cyc("walk", 44, 8, gait(st, stride=0.28, lift=0.07, bob=0.026, yaw=28, pitch=12, arm=0.09))]
    j0 = st.but(yaw=56, tw=12, lh=(0.22, 1.24, -0.14), pitch=6)
    j1 = st.but(px=0.08, yaw=30, tw=-20, pitch=14, lh=(0.78, 1.36, 0.0), le=(0, -0.7, -0.8), rh=(0.04, 1.12, 0.30))
    A.append(anim("jab", 34, [(0, st), (10, j0, "out"), (14, j0), (17, j1, "snap"), (22, j1), (34, st)], [0, 6, 16, 23, 28]))
    s0 = st.but(px=-0.08, yaw=88, tw=26, pitch=-4, roll=4, rh=(-0.34, 1.42, 0.34), re=(-0.8, 0.4, 0.8), lh=(0.42, 1.30, -0.08), rf=(-0.30, 0.075, 0.13), hy=20)
    s0b = s0.but(px=-0.11, rh=(-0.38, 1.46, 0.36))
    s1 = st.but(px=0.16, yaw=2, tw=-34, pitch=20, tp=12, py=0.82, rh=(0.74, 1.30, 0.02), re=(0, 0.5, 1), lh=(0.02, 1.10, -0.24), rf=(-0.38, 0.14, 0.10), rfp=44, tail=14)
    s2 = s1.but(yaw=-24, rh=(0.46, 1.06, -0.24), tw=-38)
    A.append(anim("swing", 58, [(0, st), (16, s0, "out"), (24, s0b), (28, s1, "snap"), (34, s2, "out"), (42, s2), (58, st)], [0, 6, 13, 20, 26, 30, 35, 46, 52]))
    return A + common(st)


def striker():
    """Fast feet: bounces, front kick, flying kick."""
    st = S.but(yaw=56, py=0.90, pitch=2, lh=(0.34, 1.32, -0.06), rh=(0.10, 1.26, 0.24), lf=(0.16, 0.085, -0.06), rf=(-0.18, 0.11, 0.09), rfp=24)

    def bounce(p):
        h = abs(math.sin(p * tau))
        return st.but(py=0.885 + 0.035 * h, lf=(0.16, 0.08 + 0.028 * h, -0.06), rf=(-0.18, 0.10 + 0.028 * h, 0.09), lfp=16 * h, rfp=22 + 12 * h, lh=(0.34, 1.32 + 0.02 * h, -0.06), rh=(0.10, 1.26 + 0.016 * h, 0.24), tail=10 - 20 * h)
    A = [cyc("idle", 44, 6, bounce), cyc("walk", 32, 8, gait(st, stride=0.34, lift=0.12, bob=0.026, yaw=30, pitch=8, arm=0.10)), cyc("run", 24, 8, sprint(st))]
    j0 = st.but(yaw=62, tw=10, lh=(0.24, 1.34, -0.08))
    j1 = st.but(px=0.07, yaw=36, tw=-22, pitch=10, lh=(0.80, 1.42, 0.0), le=(0, -0.7, -0.8))
    j2 = st.but(px=0.10, yaw=8, tw=-30, pitch=14, rh=(0.82, 1.40, 0.03), re=(0, -0.7, 0.7), lh=(0.12, 1.28, -0.14), rf=(-0.32, 0.13, 0.08), rfp=42)
    A.append(anim("jab", 40, [(0, st), (8, j0, "out"), (12, j1, "snap"), (17, j1), (22, j2, "snap"), (28, j2), (40, st)], [0, 5, 11, 16, 21, 28, 34]))
    k0 = st.but(px=-0.02, yaw=30, py=0.92, pitch=-4, rf=(0.10, 0.70, 0.10), rfp=30, rk=(1, 0.8, 0.3), lf=(0.0, 0.08, -0.04))
    k1 = st.but(px=0.06, yaw=4, py=0.93, pitch=-20, rf=(0.78, 1.14, 0.03), rfp=-46, rk=(0.6, 0.8, 0.2), lf=(0.0, 0.10, -0.04), lfp=14, lh=(0.16, 1.18, -0.20), rh=(-0.20, 1.06, 0.28), tail=-14)
    A.append(anim("frontkick", 44, [(0, st), (12, k0, "out"), (18, k0), (21, k1, "snap"), (27, k1), (34, k0), (44, st)], [0, 6, 12, 20, 28, 33, 39]))
    c0 = low(st, 0.66, pitch=22, tail=10)
    f1 = st.but(py=1.00, yaw=-50, pitch=-22, tw=14, hy=8, rf=(0.84, 0.98, 0.02), rfp=-8, rfy=-12, lf=(0.0, 0.60, -0.06), lk=(1, 0.2, 0.2), lfp=30, lh=(0.10, 1.30, 0.16), rh=(-0.36, 1.20, 0.08), tail=40, flare=0.5)
    f0 = st.but(py=0.96, yaw=10, pitch=4, rf=(0.10, 0.60, 0.10), lf=(-0.06, 0.50, -0.05), tail=24)
    A.append(anim("jumpkick", 60, [(0, st), (10, c0, "out"), (18, c0), (22, f0, "snap"), (27, f1, "snap"), (44, f1), (48, c0, "out"), (60, st)], [0, 6, 14, 20, 26, 46, 53]))
    return A + common(st)


def thug():
    """Baseball bat: overhead smash and a flat swing."""
    st = S.but(yaw=62, py=0.86, pitch=6, rh=(-0.10, 1.28, 0.28), re=(-1, 0, 0.6), rwy=54, lh=(0.32, 1.18, -0.14), lf=(0.20, 0.075, -0.10), rf=(-0.26, 0.09, 0.13), snarl=1)
    A = [cyc("idle", 60, 4, breathe(st, 0.016, 0.014)), cyc("walk", 46, 8, gait(st, stride=0.28, lift=0.07, bob=0.024, yaw=44, pitch=9, arm=0.05))]
    o0 = st.but(px=-0.06, yaw=70, pitch=-12, tp=-10, py=0.89, rh=(-0.12, 1.86, 0.12), re=(-1, 0.4, 0.6), rwy=70, lh=(0.02, 1.80, -0.02), le=(0.6, 0.6, -1), hp=-8, lf=(0.24, 0.10, -0.10), lfp=-10)
    o1 = st.but(px=0.12, yaw=30, pitch=34, tp=22, py=0.74, rh=(0.58, 0.86, 0.06), re=(0, 0.3, 1), rwy=-4, lh=(0.50, 0.92, -0.02), le=(0.2, 0.3, -1), hp=16, lf=(0.34, 0.075, -0.10), rf=(-0.32, 0.12, 0.12), rfp=40, tail=16)
    A.append(anim("smash", 74, [(0, st), (18, o0, "out"), (30, o0.but(px=-0.09)), (34, o1, "snap"), (50, o1), (74, st)], [0, 6, 12, 20, 31, 34, 42, 54, 60, 67]))
    w0 = st.but(px=-0.05, yaw=96, tw=26, pitch=2, rh=(-0.36, 1.26, 0.22), re=(-1, 0.1, 0.6), rwy=40, lh=(-0.02, 1.22, 0.22), hy=24)
    w1 = st.but(px=0.12, yaw=8, tw=-30, pitch=14, py=0.83, rh=(0.56, 1.18, 0.10), re=(0, 0, 1), rwy=-8, lh=(0.40, 1.18, -0.02), rf=(-0.36, 0.13, 0.10), rfp=44, tail=16)
    w2 = w1.but(yaw=-34, tw=-36, rh=(0.24, 1.22, -0.34), rwy=4, lh=(0.12, 1.20, -0.30))
    A.append(anim("swing", 60, [(0, st), (16, w0, "out"), (25, w0.but(px=-0.08)), (29, w1, "snap"), (35, w2, "out"), (44, w2), (60, st)], [0, 6, 13, 20, 27, 31, 36, 47, 54]))
    return A + common(st)


def gunman():
    """Flat cap and long coat: levels the pistol, draws a bead, fires."""
    st = S.but(yaw=44, py=0.885, pitch=3, tp=2, rh=(0.24, 1.02, 0.24), re=(-0.7, -1, 0.5), lh=(0.24, 1.06, -0.16), lf=(0.16, 0.075, -0.09), rf=(-0.20, 0.08, 0.11))
    A = [cyc("idle", 64, 4, breathe(st, 0.012, 0.01)), cyc("walk", 44, 8, gait(st, stride=0.29, lift=0.07, bob=0.020, yaw=30, pitch=6, arm=0.04))]
    a1 = st.but(px=0.0, yaw=6, tw=-12, pitch=2, rh=(0.62, 1.30, 0.06), re=(0, -1, 0.35), lh=(0.08, 1.04, -0.20), hy=14, tp=0)
    a2 = a1.but(rh=(0.54, 1.42, 0.07), rwy=-22, tp=-5)
    A.append(anim("aim", 60, [(0, st), (12, a1, "out"), (60, a1)], [0, 4, 8, 12]))
    A.append(anim("shoot", 26, [(0, a1), (2, a2, "snap"), (10, a1), (16, a1), (26, st)], [0, 2, 6, 10, 20]))
    w0 = st.but(px=-0.04, yaw=76, tw=18, rh=(-0.20, 1.52, 0.22), re=(-1, 0.4, 0.5), lh=(0.36, 1.20, -0.12))
    w1 = st.but(px=0.12, yaw=10, tw=-28, pitch=18, rh=(0.62, 1.12, 0.04), re=(0, 0.3, 1), lh=(0.06, 1.04, -0.22), rf=(-0.34, 0.12, 0.10), rfp=38, tail=18)
    A.append(anim("whip", 46, [(0, st), (14, w0, "out"), (20, w0), (23, w1, "snap"), (30, w1), (46, st)], [0, 6, 13, 22, 31, 38]))
    return A + common(st)


# ---------------------------------------------------------------- bosses
def anvil():
    """Bull-shouldered brawler: charge, slam, backhand."""
    st = S.but(yaw=36, py=0.84, pitch=12, tp=10, lh=(0.40, 1.06, -0.26), rh=(0.24, 0.98, 0.42), le=(-0.6, -0.6, -1), re=(-0.8, -0.5, 1), lf=(0.20, 0.075, -0.15), rf=(-0.24, 0.085, 0.18), snarl=1, hp=2)
    A = [cyc("idle", 64, 6, breathe(st, 0.022, 0.02)), cyc("walk", 52, 8, gait(st, stride=0.26, lift=0.06, bob=0.030, yaw=26, pitch=14, arm=0.11, width=0.13))]
    b0 = st.but(px=-0.06, yaw=-20, tw=-30, pitch=6, lh=(0.02, 1.26, 0.30), le=(0.8, 0.3, -0.6), rh=(0.10, 0.98, 0.46), hy=20)
    b1 = st.but(px=0.12, yaw=66, tw=30, pitch=10, lh=(0.80, 1.28, -0.20), le=(0.2, 0.4, -1), rh=(-0.10, 1.00, 0.44), lf=(0.32, 0.075, -0.14), hy=24)
    A.append(anim("backhand", 60, [(0, st), (18, b0, "out"), (26, b0.but(px=-0.08)), (30, b1, "snap"), (40, b1), (60, st)], [0, 6, 13, 21, 28, 31, 42, 49, 55]))
    h0 = st.but(px=-0.08, yaw=84, tw=26, pitch=0, rh=(-0.40, 1.36, 0.46), re=(-0.8, 0.5, 0.8), lh=(0.40, 1.16, -0.20), hy=20)
    h1 = st.but(px=0.18, yaw=-4, tw=-34, pitch=22, tp=14, py=0.80, rh=(0.78, 1.16, 0.0), re=(0, 0.6, 1), lh=(0.04, 0.96, -0.36), rf=(-0.40, 0.13, 0.14), rfp=42)
    h2 = h1.but(yaw=-28, rh=(0.48, 0.96, -0.30))
    A.append(anim("haymaker", 62, [(0, st), (18, h0, "out"), (26, h0.but(px=-0.12)), (30, h1, "snap"), (36, h2, "out"), (46, h2), (62, st)], [0, 6, 13, 21, 28, 32, 37, 50, 57]))
    # charge: scrape the ground like the Bullring bull, then go
    p0 = st.but(px=-0.10, yaw=20, py=0.74, pitch=36, tp=16, hp=22, lh=(0.36, 0.72, -0.30), rh=(0.20, 0.66, 0.44), lf=(0.26, 0.075, -0.15), rf=(-0.42, 0.10, 0.16), rfp=26, tail=10)
    p1 = p0.but(rf=(-0.20, 0.14, 0.16), rfp=10, py=0.76)
    p2 = p0.but(rf=(-0.52, 0.12, 0.16), rfp=40, py=0.73)
    A.append(anim("scrape", 34, [(0, p0), (9, p1), (17, p2, "in"), (26, p1), (34, p2, "in")], [0, 5, 9, 14, 18, 25, 31], loop=True))
    base = st.but(py=0.80, pitch=44, tp=18, hp=30, lh=(0.40, 0.86, -0.34), rh=(0.34, 0.84, 0.44), le=(-0.5, 0.2, -1), re=(-0.5, 0.2, 1))
    g = gait(base, stride=0.44, lift=0.20, bob=0.040, yaw=14, pitch=44, duty=0.42, width=0.12, hands=False)
    A.append(cyc("charge", 22, 6, lambda p: g(p).but(tail=26)))
    dz = st.but(px=-0.04, yaw=50, py=0.80, pitch=-10, tp=-8, hp=-20, hr=14, lh=(0.30, 0.86, -0.36), rh=(-0.12, 0.82, 0.50), le=(-0.4, -1, -0.6), re=(-0.4, -1, 0.6))
    A.append(cyc("dazed", 48, 6, lambda p: dz.but(roll=7 * math.sin(p * tau), hr=16 * math.sin(p * tau + 0.6), hp=-14 + 8 * math.cos(p * tau), px=-0.04 + 0.03 * math.cos(p * tau))))
    # slam: leap, both fists down
    c0 = low(st, 0.62, pitch=34, tp=14, hp=-8, lh=(0.26, 0.60, -0.34), rh=(0.10, 0.56, 0.44))
    u0 = st.but(py=0.98, yaw=30, pitch=-16, tp=-14, hp=-6, lh=(0.02, 1.92, -0.14), rh=(-0.04, 1.90, 0.18), le=(0.6, 0.3, -1), re=(0.4, 0.3, 1), lf=(0.10, 0.38, -0.13), rf=(-0.22, 0.32, 0.15), lk=(1, 0.6, -0.2), rk=(1, 0.4, 0.4), lfp=30, rfp=50)
    d0 = st.but(px=0.10, py=0.58, yaw=22, pitch=46, tp=26, hp=10, lh=(0.56, 0.22, -0.14), rh=(0.54, 0.22, 0.18), le=(0, 0.4, -1), re=(0, 0.4, 1), lf=(0.28, 0.075, -0.20), rf=(-0.30, 0.10, 0.22), lk=(1, 0.5, -0.8), rk=(0.6, 0.5, 1), rfp=20)
    A.append(anim("leap", 60, [(0, st), (16, c0, "out"), (24, c0), (28, u0, "snap"), (60, u0.but(pitch=-20))], [0, 6, 12, 25, 29]))
    A.append(anim("slam", 46, [(0, d0), (22, d0), (34, low(st, 0.70, pitch=26, tp=14, lh=(0.40, 0.70, -0.28), rh=(0.30, 0.66, 0.42))), (46, st)], [0, 25, 33, 40]))
    r0 = low(st, 0.72, pitch=30, tp=20, hp=26, lh=(0.30, 0.80, -0.20), rh=(0.24, 0.78, 0.30))
    r1 = st.but(py=0.88, yaw=52, pitch=-14, tp=-16, hp=-26, hy=34, lh=(0.30, 0.96, -0.56), rh=(-0.20, 0.94, 0.66), le=(-0.2, 0, -1), re=(-0.2, 0, 1), lf=(0.26, 0.075, -0.18), rf=(-0.28, 0.08, 0.20))
    A.append(anim("roar", 70, [(0, st), (14, r0, "out"), (22, r0), (27, r1, "snap"), (58, r1.but(py=0.875)), (70, st)], [0, 7, 14, 24, 28, 40, 52, 62]))
    return A + common(st, False)


def magpie():
    """Twin batons: afterimage dashes, cross-slash, counter stance."""
    st = S.but(yaw=54, py=0.85, pitch=8, lh=(0.38, 1.22, -0.12), rh=(-0.02, 1.36, 0.30), re=(-1, 0.1, 0.5), lwy=46, rwy=64, lf=(0.24, 0.075, -0.09), rf=(-0.26, 0.10, 0.11), rfp=18)
    A = [cyc("idle", 52, 6, breathe(st, 0.014, 0.018)), cyc("walk", 34, 8, gait(st, stride=0.34, lift=0.09, bob=0.020, yaw=34, pitch=11, arm=0.05)), cyc("run", 22, 8, sprint(st))]
    a0 = st.but(px=-0.02, yaw=78, tw=16, rh=(-0.20, 1.54, 0.26), rwy=60)
    a1 = st.but(px=0.12, yaw=12, tw=-28, pitch=16, py=0.82, rh=(0.62, 1.12, 0.06), re=(0, 0.2, 1), rwy=-6, lh=(0.10, 1.10, -0.24), lwy=60, rf=(-0.36, 0.13, 0.09), rfp=42)
    a2 = st.but(px=0.14, yaw=70, tw=24, pitch=14, py=0.82, lh=(0.66, 1.26, -0.12), le=(0.2, 0.3, -1), lwy=-4, rh=(-0.06, 1.14, 0.34), rwy=50)
    A.append(anim("twin", 46, [(0, st), (12, a0, "out"), (16, a0), (19, a1, "snap"), (25, a1), (29, a2, "snap"), (35, a2), (46, st)], [0, 5, 10, 18, 21, 27, 31, 37, 42]))
    x0 = st.but(px=-0.04, yaw=40, py=0.80, pitch=-2, tp=-6, lh=(0.14, 1.62, 0.16), rh=(0.10, 1.64, -0.12), le=(0.4, 0.3, -1), re=(0.3, 0.3, 1), lwy=58, rwy=58, hp=6)
    x1 = st.but(px=0.20, yaw=30, py=0.76, pitch=28, tp=14, lh=(0.46, 0.96, -0.34), rh=(0.40, 0.94, 0.40), le=(0, 0.3, -1), re=(-0.2, 0.3, 1), lwy=10, rwy=10, lf=(0.40, 0.075, -0.09), rf=(-0.42, 0.14, 0.11), rfp=48, tail=30)
    A.append(anim("cross", 64, [(0, st), (16, x0, "out"), (30, x0.but(px=-0.08)), (34, x1, "snap"), (46, x1), (64, st)], [0, 6, 12, 20, 32, 35, 48, 55, 60]))
    c0 = st.but(yaw=64, py=0.83, pitch=2, lh=(0.34, 1.30, 0.04), rh=(0.30, 1.32, 0.10), lwy=30, rwy=88, hp=4, lf=(0.18, 0.075, -0.09), rf=(-0.22, 0.08, 0.11))
    A.append(anim("counter", 40, [(0, st), (8, c0, "out"), (24, c0.but(py=0.825)), (40, c0)], [0, 4, 8, 24], loop=False))
    r1 = st.but(px=0.18, yaw=196, py=0.80, pitch=10, hy=300, rh=(0.62, 1.20, -0.06), lh=(-0.42, 1.16, 0.10), lwy=0, rwy=0, lf=(0.24, 0.075, 0.0), rf=(-0.20, 0.09, 0.0), lfy=150, rfy=190, lk=(-0.6, 0.2, 0.4), rk=(-0.6, 0.2, -0.4), tail=30)
    r2 = st.but(px=0.24, yaw=378, tw=-20, py=0.80, pitch=16, hy=378, rh=(0.70, 1.28, 0.04), lh=(0.0, 1.06, -0.30), rwy=-6, lfy=374, rfy=400, lf=(0.34, 0.075, -0.08), rf=(-0.38, 0.13, 0.09), rfp=40, tail=30)
    A.append(anim("riposte", 40, [(0, c0), (4, r1, "snap"), (10, r2, "snap"), (22, r2), (40, st.but(yaw=414, hy=392, lfy=374, rfy=412))], [0, 2, 5, 8, 11, 24, 32]))
    d0 = st.but(px=0.0, yaw=20, py=0.66, pitch=40, tp=10, hp=-20, lh=(0.10, 0.86, -0.36), rh=(-0.20, 0.84, 0.42), lwy=-70, rwy=-70, lf=(0.40, 0.085, -0.08), rf=(-0.50, 0.17, 0.09), rfp=54, tail=60)
    A.append(anim("dash", 24, [(0, low(st, 0.74, pitch=24)), (4, d0, "out"), (24, d0.but(rf=(-0.54, 0.18, 0.09)))], [0, 3, 12]))
    w0 = low(st, 0.70, pitch=24, tp=6, lh=(0.30, 0.92, -0.26), rh=(-0.06, 0.94, 0.38), lwy=-40, rwy=-40)
    A.append(anim("ready", 30, [(0, st), (10, w0, "out"), (30, w0.but(px=-0.05))], [0, 5, 10, 22]))
    k0 = st.but(px=0.0, py=0.94, yaw=10, pitch=-4, lh=(0.10, 1.62, -0.20), rh=(0.0, 1.66, 0.26), lwy=60, rwy=60, lf=(0.10, 0.46, -0.08), rf=(-0.16, 0.36, 0.10), lk=(1, 0.7, 0), rk=(1, 0.4, 0.3), rfp=44, tail=30)
    A.append(anim("leap", 40, [(0, low(st, 0.68, pitch=20)), (5, k0, "snap"), (40, k0)], [0, 4]))
    dz = st.but(yaw=50, py=0.80, pitch=16, tp=14, hp=24, lh=(0.28, 0.76, -0.24), rh=(0.0, 0.72, 0.32), lwy=-50, rwy=-50)
    A.append(cyc("dazed", 44, 4, lambda p: dz.but(roll=6 * math.sin(p * tau), hr=10 * math.sin(p * tau + 0.6))))
    t0 = st.but(py=0.90, yaw=64, pitch=-4, tp=-6, hy=30, hp=-8, lh=(0.30, 0.90, -0.34), rh=(0.20, 1.44, 0.20), lwy=-60, rwy=20, rf=(-0.16, 0.08, 0.11), rfp=0)
    A.append(anim("taunt", 60, [(0, st), (14, t0, "out"), (24, t0.but(rwy=70)), (34, t0.but(rwy=10)), (46, t0), (60, st)], [0, 7, 14, 20, 26, 34, 48, 55]))
    return A + common(st, False)


def sable():
    """The hero's dark mirror: pistol in hand, martial strings, burst fire and rolls."""
    st = S.but(yaw=44, py=0.865, pitch=6, rh=(0.22, 1.10, 0.24), re=(-0.7, -1, 0.5), lh=(0.36, 1.32, -0.08), lf=(0.22, 0.075, -0.08), rf=(-0.24, 0.09, 0.10))
    A = [cyc("idle", 62, 6, breathe(st, 0.012, 0.012)), cyc("walk", 38, 8, gait(st, stride=0.34, lift=0.09, bob=0.020, yaw=26, pitch=8, arm=0.04)), cyc("run", 24, 8, sprint(st))]
    j0 = st.but(yaw=58, tw=10, lh=(0.24, 1.34, -0.10))
    j1 = st.but(px=0.08, yaw=38, tw=-22, pitch=9, lh=(0.86, 1.44, 0.01), le=(0, -0.7, -0.8), tail=10)
    e1 = st.but(px=0.14, yaw=-10, tw=-30, pitch=14, tp=8, py=0.83, rh=(0.14, 1.38, -0.10), re=(1.0, 0.45, 0.25), lh=(0.20, 1.20, -0.18), rf=(-0.42, 0.14, 0.08), rfp=46, tail=26, flare=0.45)
    b0 = st.but(yaw=112, tw=26, py=0.80, pitch=8, hy=88, lh=(0.16, 1.16, 0.18), rh=(-0.22, 1.10, 0.16), lf=(0.10, 0.09, -0.02), rf=(-0.16, 0.10, 0.02), lfy=70, rfy=120, rfp=24, tail=18, flare=0.5)
    b2 = st.but(px=0.04, yaw=204, tw=14, py=0.90, pitch=38, tp=4, hy=330, hp=0, lh=(-0.44, 1.02, 0.16), rh=(-0.06, 1.06, -0.24), lf=(0.0, 0.09, 0.0), lfy=160, lfp=10, rf=(0.90, 1.10, 0.0), rfy=176, rfp=66, rk=(0.2, -0.4, -0.8), lk=(-0.8, 0.2, 0.4), tail=6, flare=0.9)
    b3 = st.but(yaw=290, tw=18, py=0.88, pitch=10, hy=372, lh=(0.02, 1.20, -0.22), rh=(0.02, 1.16, 0.24), lf=(0.04, 0.08, 0.0), lfy=250, rf=(0.18, 0.46, 0.10), rfy=300, rfp=30, rk=(0.7, 0.4, -0.3), lk=(0.5, 0.2, -0.6), tail=24, flare=0.7)
    end = st.but(yaw=404, hy=392, lfy=374, rfy=412)
    A.append(anim("string", 84, [(0, st), (10, j0, "out"), (14, j1, "snap"), (19, j1), (28, e1, "snap"), (34, e1), (44, b0, "out"), (52, b2, "snap"), (60, b2), (70, b3), (84, end)], [0, 6, 12, 15, 21, 26, 30, 38, 44, 49, 53, 63, 69, 76]))
    a1 = st.but(px=0.0, yaw=4, tw=-10, pitch=4, py=0.84, rh=(0.62, 1.27, 0.05), re=(0, -1, 0.35), lh=(0.50, 1.20, -0.02), le=(0, -1, -0.5), hy=16, tp=0)
    a2 = a1.but(rh=(0.54, 1.38, 0.06), rwy=-22, tp=-5, lh=(0.44, 1.30, -0.02))
    A.append(anim("aim", 50, [(0, st), (10, a1, "out"), (50, a1)], [0, 4, 8, 12]))
    A.append(anim("shoot", 12, [(0, a1), (2, a2, "snap"), (9, a1), (12, a1)], [0, 2, 6]))
    # shoulder roll
    ball = S.but(yaw=0, hy=0, py=0.46, pitch=70, tp=34, hp=40, lh=(0.34, 0.36, -0.12), rh=(0.30, 0.34, 0.14), lf=(0.20, 0.18, -0.09), rf=(0.06, 0.16, 0.10), lfp=60, rfp=60, lk=(1, 1, 0), rk=(1, 1, 0), tail=40, flare=0.4)

    def rollf(p):
        a = -360 * p
        r = 0.34
        th = math.radians(a)
        # turn about the middle of the ball rather than the feet
        cx, cy = 0.16, r
        x = cx - (cx * math.cos(th) - cy * math.sin(th))
        y = cy - (cx * math.sin(th) + cy * math.cos(th))
        return ball.but(fall=a, fx=x, fy=y)
    A.append(anim("roll", 30, [(0, low(st, 0.66, pitch=34)), (30, low(st, 0.70, pitch=20))], [0]))
    A[-1].at = [0, 3, 7, 11, 15, 19, 23, 27]
    A[-1].poses = [low(st, 0.66, pitch=36, tp=10)] + [rollf(p) for p in (0.12, 0.30, 0.48, 0.66, 0.84)] + [low(st, 0.56, pitch=34, tp=10), low(st, 0.70, pitch=20)]
    w0 = st.but(px=-0.04, yaw=76, tw=18, rh=(-0.20, 1.52, 0.22), re=(-1, 0.4, 0.5), lh=(0.40, 1.28, -0.12))
    w1 = st.but(px=0.14, yaw=6, tw=-30, pitch=18, rh=(0.66, 1.14, 0.03), re=(0, 0.3, 1), lh=(0.06, 1.10, -0.22), rf=(-0.36, 0.13, 0.09), rfp=42, tail=22, flare=0.4)
    A.append(anim("whip", 44, [(0, st), (13, w0, "out"), (18, w0), (21, w1, "snap"), (28, w1), (44, st)], [0, 6, 12, 20, 29, 36]))
    rl = st.but(yaw=40, pitch=4, tp=8, hp=22, rh=(0.24, 1.14, 0.14), rwy=-30, lh=(0.22, 1.04, 0.06))
    A.append(anim("reload", 60, [(0, st), (12, rl, "out"), (24, rl.but(lh=(0.04, 0.86, -0.16))), (38, rl), (44, rl.but(lh=(0.24, 1.10, 0.10))), (60, st)], [0, 6, 12, 20, 28, 38, 46, 54]))
    dz = st.but(yaw=50, py=0.80, pitch=16, tp=14, hp=24, lh=(0.28, 0.76, -0.18), rh=(0.04, 0.74, 0.28))
    A.append(cyc("dazed", 44, 4, lambda p: dz.but(roll=6 * math.sin(p * tau), hr=10 * math.sin(p * tau + 0.6))))
    t0 = st.but(py=0.905, yaw=60, pitch=-2, tp=-2, hy=40, hp=-4, lh=(0.12, 1.24, 0.10), rh=(-0.02, 0.86, 0.32), rf=(-0.14, 0.075, 0.11), rfp=0, lf=(0.12, 0.075, -0.09), ropen=0)
    A.append(anim("taunt", 60, [(0, st), (14, t0, "out"), (44, t0.but(lh=(0.16, 1.20, 0.08))), (60, st)], [0, 7, 14, 30, 48, 55]))
    return A + common(st, False)


from late import alderman, fiend, gauntlet, tempest  # noqa: E402,F401  (kept in their own file; they build on everything above)
