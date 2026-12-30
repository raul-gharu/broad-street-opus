"""Skeleton, pose maths and renderer binding for the Broad Street sprite pipeline.

World: metres, +x = the way the fighter faces, +y up, +z towards the viewer. The point on the
ground between the feet is the origin and becomes the sprite's pivot.
"""
from __future__ import annotations

import ctypes
import math
import pathlib
import subprocess
from dataclasses import dataclass, field

import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
D = math.pi / 180.0
CAM_ELEV = 9.0 * D  # the camera looks slightly down on the street


def _lib() -> ctypes.CDLL:
    so = HERE / "libsdf.so"
    src = HERE / "sdf.c"
    if not so.exists() or so.stat().st_mtime < src.stat().st_mtime:
        subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC",
                        str(src), "-o", str(so), "-lm"], check=True)
    lib = ctypes.CDLL(str(so))
    f = ctypes.POINTER(ctypes.c_float)
    lib.render.argtypes = [f, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_float, ctypes.c_float,
                           ctypes.c_float, f, ctypes.c_float, ctypes.c_float, f]
    lib.render.restype = ctypes.c_int
    return lib


LIB = _lib()


# ------------------------------------------------------------------ rotations (columns = fwd, up, right)
def Ryaw(a: float) -> np.ndarray:
    c, s = math.cos(a * D), math.sin(a * D)
    return np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])


def Rpitch(a: float) -> np.ndarray:
    """Positive leans forward: up tilts towards fwd."""
    c, s = math.cos(a * D), math.sin(a * D)
    return np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]])


def Rroll(a: float) -> np.ndarray:
    """Positive leans to the fighter's right."""
    c, s = math.cos(a * D), math.sin(a * D)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def unit(v) -> np.ndarray:
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else np.array([0.0, 1.0, 0.0])


def frame_y(axis, hint) -> np.ndarray:
    """Frame whose y column runs along `axis` and whose x column leans towards `hint`."""
    y = unit(axis)
    x = np.asarray(hint, float) - y * float(np.dot(hint, y))
    if np.linalg.norm(x) < 1e-5:
        alt = np.array([1.0, 0, 0]) if abs(y[0]) < 0.9 else np.array([0, 0, 1.0])
        x = alt - y * float(np.dot(alt, y))
    x = unit(x)
    z = np.cross(x, y)
    return np.stack([x, y, z], axis=1)


def ik2(a, target, l1, l2, pole):
    """Two-bone IK. Returns (joint, end); the end is pulled in when out of reach."""
    a = np.asarray(a, float)
    t = np.asarray(target, float)
    d = t - a
    L = np.linalg.norm(d)
    reach = (l1 + l2) * 0.998
    if L > reach:
        d = d / L * reach
        L = reach
        t = a + d
    L = max(L, abs(l1 - l2) + 1e-3)
    u = unit(d)
    p = np.asarray(pole, float) - u * float(np.dot(pole, u))
    if np.linalg.norm(p) < 1e-4:
        p = np.array([0.3, 0.2, 0.9]) - u * float(np.dot([0.3, 0.2, 0.9], u))
    p = unit(p)
    ca = np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1)
    j = a + u * (l1 * ca) + p * (l1 * math.sqrt(max(0.0, 1 - ca * ca)))
    return j, t


# ------------------------------------------------------------------ poses
@dataclass
class Pose:
    px: float = 0.0
    py: float = 0.87
    pz: float = 0.0
    yaw: float = 46.0
    pitch: float = 6.0
    roll: float = 0.0
    tw: float = 0.0
    tp: float = 4.0
    tr: float = 0.0
    hy: float = 32.0
    hp: float = 4.0
    hr: float = 0.0
    lh: tuple = (0.37, 1.36, -0.06)   # wrists, world, relative to (px, 0, pz)
    rh: tuple = (0.03, 1.235, 0.27)
    le: tuple = (0.1, -1.0, -0.35)    # elbow poles, chest frame
    re: tuple = (-1.0, -0.75, 0.25)
    lf: tuple = (0.20, 0.075, -0.07)  # ankles, world
    rf: tuple = (-0.24, 0.09, 0.09)
    lfy: float = 14.0
    rfy: float = 52.0
    lfp: float = 0.0
    rfp: float = 10.0
    lk: tuple = (1.0, 0.2, 0.15)      # knee poles, world
    rk: tuple = (0.7, 0.2, 0.55)
    lopen: float = 0.0                # 0 fist .. 1 open hand
    ropen: float = 0.0
    lwy: float = 0.0                  # wrist bend for held things
    rwy: float = 0.0
    tail: float = 0.0                 # jacket tail swing, degrees (+ = trails behind)
    flare: float = 0.0
    tie: float = 0.0
    fall: float = 0.0                 # whole-body tilt about the pivot, degrees (+ = onto the back)
    fx: float = 0.0
    fy: float = 0.0
    spin: float = 0.0                 # whole-body yaw
    blink: float = 0.0
    snarl: float = 0.0

    def but(self, **kw) -> "Pose":
        d = dict(self.__dict__)
        d.update(kw)
        return Pose(**d)


def lerp_pose(a: Pose, b: Pose, t: float) -> Pose:
    out = {}
    for k, va in a.__dict__.items():
        vb = b.__dict__[k]
        if isinstance(va, tuple):
            out[k] = tuple(x + (y - x) * t for x, y in zip(va, vb))
        else:
            out[k] = va + (vb - va) * t
    return Pose(**out)


EASE = {
    "lin": lambda t: t,
    "in": lambda t: t * t,
    "out": lambda t: 1 - (1 - t) * (1 - t),
    "io": lambda t: t * t * (3 - 2 * t),
    "snap": lambda t: 1 - (1 - t) ** 4,
    "hold": lambda t: 0.0 if t < 1 else 1.0,
}


def sample(keys, n):
    """keys: [(frame, pose, ease_into)], sampled at frames 0..n-1."""
    out = []
    for f in range(n):
        if f <= keys[0][0]:
            out.append(keys[0][1])
            continue
        for (f0, p0, *_), (f1, p1, *e) in zip(keys, keys[1:]):
            if f0 <= f <= f1:
                t = (f - f0) / max(1e-6, f1 - f0)
                out.append(lerp_pose(p0, p1, EASE[e[0] if e else "io"](t)))
                break
        else:
            out.append(keys[-1][1])
    return out


# ------------------------------------------------------------------ primitives
class Prims:
    def __init__(self) -> None:
        self.rows: list[np.ndarray] = []
        self.role: list[str] = []
        self.mat: list[str] = []
        self.part: list[int] = []
        self.group: list[int] = []

    def add(self, kind, t, R, scale, p, group, k, role, mat, part):
        t = np.asarray(t, float)
        R = np.asarray(R, float)
        s = np.asarray(scale, float)
        p = list(p) + [0.0] * (4 - len(p))
        if kind == 0:
            bound = max(abs(p[0]) + p[2], abs(p[1]) + p[3]) * max(s)
        elif kind == 1:
            bound = max(p[0], p[1], p[2]) * max(s)
        elif kind == 2:
            bound = math.sqrt(p[0] ** 2 + p[1] ** 2 + p[2] ** 2) * max(s)
        else:
            bound = math.sqrt(p[0] ** 2 + max(p[1], p[2]) ** 2) * max(s)
        self.rows.append(np.concatenate([[kind], t, R.reshape(-1), s, p, [group, k, bound]]).astype(np.float32))
        self.role.append(role)
        self.mat.append(mat)
        self.part.append(part)
        self.group.append(group)

    def cone(self, a, b, r1, r2, group, k, role, mat, part, hint=(1, 0, 0), scale=(1, 1, 1)):
        a, b = np.asarray(a, float), np.asarray(b, float)
        R = frame_y(b - a, hint)
        self.add(0, a, R, scale, (0.0, max(1e-3, float(np.linalg.norm(b - a)) / scale[1]), r1, r2), group, k, role, mat, part)

    def ell(self, c, R, r, group, k, role, mat, part):
        self.add(1, c, R, (1, 1, 1), r, group, k, role, mat, part)

    def box(self, c, R, h, rnd, group, k, role, mat, part):
        self.add(2, c, R, (1, 1, 1), (*h, rnd), group, k, role, mat, part)

    def frustum(self, c, R, h, r1, r2, rnd, scale, group, k, role, mat, part):
        self.add(3, c, R, scale, (h, r1, r2, rnd), group, k, role, mat, part)

    def camera_rows(self, fall=0.0, fx=0.0, fy=0.0, spin=0.0) -> np.ndarray:
        """Sorted by group and moved to camera space."""
        order = np.argsort(np.array(self.group), kind="stable")
        c, s = math.cos(CAM_ELEV), math.sin(CAM_ELEV)
        C = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
        cf, sf = math.cos(fall * D), math.sin(fall * D)
        F = np.array([[cf, -sf, 0], [sf, cf, 0], [0, 0, 1]])  # + turns the body backwards
        M = C @ F @ Ryaw(spin)
        rows = np.stack([self.rows[i] for i in order]).copy()
        for r in rows:
            r[1:4] = M @ r[1:4] + C @ np.array([fx, fy, 0.0])
            r[4:13] = (M @ r[4:13].reshape(3, 3)).reshape(-1)
        self.role = [self.role[i] for i in order]
        self.mat = [self.mat[i] for i in order]
        self.part = [self.part[i] for i in order]
        self.M = M
        self.offset = C @ np.array([fx, fy, 0.0])
        return rows


@dataclass
class Buffers:
    who: np.ndarray
    depth: np.ndarray
    n: np.ndarray
    loc: np.ndarray
    shadow: np.ndarray
    ao: np.ndarray


LIGHT = unit((0.42, 0.78, 0.62))


def raster(prims: Prims, rows: np.ndarray, w: int, h: int, ox: float, oy: float, px_per_m: float, ss: int) -> Buffers:
    """w, h, ox, oy in output pixels; (ox, oy) is where the pivot lands."""
    W, H = w * ss, h * ss
    step = 1.0 / (px_per_m * ss)
    out = np.zeros((H, W, 12), np.float32)
    fp = ctypes.POINTER(ctypes.c_float)
    light = np.asarray(LIGHT, np.float32)
    rows = np.ascontiguousarray(rows, np.float32)
    rc = LIB.render(rows.ctypes.data_as(fp), len(rows), W, H, -ox / px_per_m, oy / px_per_m, step,
                    light.ctypes.data_as(fp), 1.6, -1.6, out.ctypes.data_as(fp))
    assert rc == 0, "too many primitives"
    return Buffers(out[..., 0].astype(np.int32), out[..., 1], out[..., 2:5], out[..., 5:8], out[..., 8], out[..., 9])
