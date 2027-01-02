"""Hands the fighters to the Roblox version: every pose, build and colour, taken from the same source as the sprites.

    python3 tools/sprites/to_roblox.py

Writes roblox/src/shared/data/Poses_<fighter>.luau and Looks.luau, and a list of joint positions for the Luau rig to be
checked against (roblox/tests/joints.json). Nothing here is drawn: the Roblox rig poses real parts from these numbers.
"""
from __future__ import annotations

import json
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import moves  # noqa: E402  (first: late.py builds on it)
import late  # noqa: E402
import cast  # noqa: E402
from fighter import Fighter  # noqa: E402
from rig import Pose, sample  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "roblox/src/shared/data"
TESTS = ROOT / "roblox/tests"
KINDS = ["hero", "brawler", "striker", "thug", "gunman", "fiend", "anvil", "magpie", "sable", "gauntlet", "tempest", "alderman"]
EASES = ["lin", "in", "out", "io", "snap", "hold"]
FIELDS: list[tuple[str, int]] = []
for name, v in Pose().__dict__.items():
    FIELDS += [(name, i) for i in range(len(v))] if isinstance(v, tuple) else [(name, -1)]


def flat(p: Pose) -> list[float]:
    return [round(float(getattr(p, n)[i] if i >= 0 else getattr(p, n)), 3) for n, i in FIELDS]


# the sprite sheets only keep the drawings they need; here the key poses themselves are wanted
def anim(name, total, keys, at, loop=False, armed=None):
    a = REAL_ANIM(name, total, keys, at, loop, armed)
    a.keys = [(k[0], k[1], k[2] if len(k) > 2 else "io") for k in keys]
    return a


def cyc(name, total, n, fn, loop=True, armed=None):
    a = REAL_CYC(name, total, n, fn, loop, armed)
    twitch = name == "idle" and n == 6 and total == 40  # the erratic one: six separate jerks, not a flow
    m = n if twitch else max(12, n)
    a.keys = [(round(total * i / m, 2), fn(i / m), "snap" if twitch else "lin") for i in range(m + 1)]
    return a


REAL_ANIM, REAL_CYC = moves.anim, moves.cyc
for m in (moves, late):
    m.anim, m.cyc = anim, cyc


def num(v: float) -> str:
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s.replace("0.", ".", 1) if s.startswith("0.") else s.replace("-0.", "-.", 1) if s.startswith("-0.") else s


def poses(kind: str) -> tuple[str, dict]:
    anims = getattr(moves, kind)()
    for a in anims:
        if a.name == "roll":  # drawn by hand, one pose to a drawing
            a.keys = [(t, p, "lin") for t, p in zip(a.at, a.poses)] + [(a.total, a.poses[-1], "lin")]
    base = flat(anims[0].keys[0][1])
    out = [f"-- {kind}: key poses as {{tick, ease, field, value, field, value, ...}}, each listing only what differs from `base`.",
           "return {", "\tbase = {" + ",".join(num(v) for v in base) + "},", "\tanims = {"]
    for a in anims:
        keys = []
        for t, p, e in a.keys:
            f = flat(p)
            diff = [x for i, (v, b) in enumerate(zip(f, base)) if abs(v - b) > 5e-4 for x in (str(i + 1), num(v))]
            keys.append("{" + ",".join([num(t), str(EASES.index(e) + 1), *diff]) + "}")
        held = f', held = "{a.armed}"' if a.armed is not None else ""
        out.append(f'\t\t{a.name} = {{total = {a.total}, loop = {"true" if a.loop else "false"}{held}, keys = {{{",".join(keys)}}}}},')
    out += ["\t},", "}", ""]
    return "\n".join(out), {a.name: a for a in anims}


NUMS = ["size", "thigh", "shin", "spine", "chest_up", "neck", "sh_w", "hip_w", "upper", "fore", "chest_r", "waist_r", "chest_d", "belly", "arm_r", "leg_r", "head_r", "hand_r", "foot_r", "leg"]


def hexof(rgb) -> str:
    return '"' + "".join(f"{int(c):02x}" for c in rgb) + '"'


def look(spec, way=None) -> str:
    way = way or {}
    o = way.get("spec", {})
    get = lambda k: o.get(k, getattr(spec, k))
    face = o.get("face", spec.face)
    parts = [f"{n} = {num(float(get(n)))}" for n in NUMS]
    parts += [f'{n} = "{get(n)}"' for n in ("top", "hair", "legs", "shoe", "weapon")]
    parts += [f"{n} = {str(bool(get(n))).lower()}" for n in ("female", "gauntlet")]
    parts.append("face = {" + ", ".join(f"{k} = true" if v is True else f"{k} = {num(v)}" for k, v in face.items() if not isinstance(v, list)) + "}")
    ramps = {**spec.ramps, **{k: v for k, v in way.items() if k != "spec"}}
    parts.append("colour = {" + ", ".join(f"{m} = {{{hexof(r[2])}, {hexof(r[1])}, {hexof(r[3])}}}" for m, r in ramps.items() if m != "blood") + "}")
    return "{" + ", ".join(parts) + "}"


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    TESTS.mkdir(parents=True, exist_ok=True)
    joints: dict = {}
    for kind in KINDS:
        text, anims = poses(kind)
        (OUT / f"Poses_{kind}.luau").write_text(text)
        f = Fighter(getattr(cast, kind.upper()))
        f.tie_a, f.blink, f.snarl, f.armed = 0, 0, 0, getattr(cast, kind.upper()).weapon
        joints[kind] = {}
        for name, a in anims.items():
            seq = sample(a.keys, a.total + 1)
            rows = []
            for t in sorted({0, a.total // 3, a.total // 2, a.total * 4 // 5}):
                f.build(seq[t])
                rows.append([t, {j: [round(float(c), 4) for c in f.joints[j]] for j in ("pel", "chest", "head", "elL", "wrL", "elR", "wrR", "knL", "anL", "knR", "anR")}])
            joints[kind][name] = rows
        print(f"{kind}: {len(anims)} animations, {len(text) // 1024} KB")
    out = ["-- Every fighter's build and colours. Each colour is {base, shade, light}. `ways` is the cut each stage dresses them in.", "return {"]
    for kind in KINDS:
        spec = getattr(cast, kind.upper())
        out.append(f"\t{kind} = {{")
        out.append(f"\t\t[1] = {look(spec)},")
        for level, ways in cast.WAYS.items():
            if kind in ways:
                out.append(f"\t\t[{level}] = {look(spec, ways[kind])},")
        out.append("\t},")
    out += ["}", ""]
    (OUT / "Looks.luau").write_text("\n".join(out))
    (TESTS / "joints.json").write_text(json.dumps(joints, separators=(",", ":")))
    print("fields:", ", ".join(f"{i + 1} {n}{'' if j < 0 else '.xyz'[j + 1]}" for i, (n, j) in enumerate(FIELDS)))


if __name__ == "__main__":
    main()
