"""A listening reel of everything, plus the numbers behind it.

    python tools/audio/reel.py          # after music.py and sfx.py; writes forge-work/audio/reel.mp3
    python tools/audio/reel.py late     # only the three streets and the effects that came later
"""
import json
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, resample_poly, sosfilt

from synth import ROOT, SR

TMP = ROOT / "forge-work/audio"
BANDS = (("sub", 20, 80), ("low", 80, 250), ("lowmid", 250, 600), ("mid", 600, 2500), ("presence", 2500, 6000), ("air", 6000, 16000))


def track(name):
    sr, x = wavfile.read(TMP / f"{name}.wav")
    return x.astype(float) / 32768


def balance(x):
    """Share of the energy in each band, in dB below the whole. Effects are measured unwindowed, since their first milliseconds are the point."""
    m = x.mean(1) * np.hanning(len(x)) if x.ndim == 2 else x
    p = np.abs(np.fft.rfft(m, max(len(m), 8192))) ** 2
    f = np.fft.rfftfreq(max(len(m), 8192), 1 / SR)
    return {n: 10 * np.log10(p[(f >= a) & (f < b)].sum() / p.sum() + 1e-9) for n, a, b in BANDS}


def show(name, x):
    rms = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
    print(f"{name:22s} rms {rms:6.1f}  peak {np.abs(x).max():.2f}  " + "  ".join(f"{k} {v:5.1f}" for k, v in balance(x).items()))


parts = []
gap = np.zeros((int(0.5 * SR), 2))


def add(x, secs=None, start=0.0):
    a = int(start * SR)
    x = x[a: a + int(secs * SR)] if secs else x[a:]
    x = x.copy()
    f = int(0.05 * SR)
    x[:f] *= np.linspace(0, 1, f)[:, None]
    x[-f:] *= np.linspace(1, 0, f)[:, None]
    parts.extend([x, gap])


if __name__ == "__main__":
    late = "late" in sys.argv
    if not late:
        t = track("title")
        show("title", t)
        add(t * 0.9, 14, 4)
    for name, at in (() if late else (("park", 14), ("bullring", 12), ("digbeth", 14))) + (("erdington", 10), ("ladypool", 12), ("broad", 24)):
        a, b = track(name), track(f"{name}-boss")
        show(name, a)
        show(f"{name} boss layer", b)
        both = a * 0.62 + b  # exactly what the game does
        show(f"{name} with boss", both)
        add(a * 0.8, 15, at)
        add(both * 0.8, 12, at)
    info = json.loads((ROOT / "public/assets/audio/audio.json").read_text())
    sr, s = wavfile.read(TMP / "sfx.wav")
    s = s.astype(float) / 32768
    order = [] if late else "punch1 punch2 kick1 elbow1 knee1 bat baton1 slam crit ko block whooshbig shot casing shotfoe cock woodbreak metalbreak plasticbreak eat cash ready surge perfect tellbig go sting roar quake clear train".split()
    order += "buzz blip swipe trambell trampass thunder bolt tile crack wind rasp1 rasp2 clank guardbreak powerdown powerup blade1 blade2 unsheathe".split()
    print()
    for n in order:
        a, d = info["sfx"][n]
        x = resample_poly(s[int(a * sr): int((a + d) * sr)], 441, 320)
        e = np.abs(x)
        k = int(0.02 * SR)
        first, whole = np.sqrt((x[:k] ** 2).mean()), np.sqrt((x ** 2).mean())
        show(n, x)
        phone = sosfilt(butter(4, 350, "high", fs=SR, output="sos"), x)[: int(0.08 * SR)]  # what a phone speaker can move
        print(f"{'':22s} {d * 1000:.0f} ms, loudest at {e.argmax() / SR * 1000:.0f} ms, front edge {20 * np.log10(first / whole):+.1f} dB, on a phone {20 * np.log10(np.sqrt((phone ** 2).mean()) + 1e-9):.1f} dB peak {np.abs(phone).max():.2f}")
        parts.extend([np.stack([x, x], 1) * 0.8, np.zeros((int(0.35 * SR), 2))])
    y = np.concatenate(parts)
    wavfile.write(TMP / "reel.wav", SR, (np.clip(y, -1, 1) * 32000).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(TMP / "reel.wav"), "-b:a", "160k", str(TMP / "reel.mp3")], check=True)
    print(round(len(y) / SR, 1), "s")
