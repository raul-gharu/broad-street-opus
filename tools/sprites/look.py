import sys, time
import numpy as np
from PIL import Image
from rig import Pose
from fighter import Fighter, finish, colourise, outline, clean, hibit, SS
from cast import *

PPM = 54.0
def shot(f, pose, w=150, h=128, ox=68, oy=116, tier=0):
    P, B = f.frame(pose, w, h, ox, oy, PPM)
    idx, part = f.flat(P, B, tier)
    small, prt = finish(f, idx, part, B.depth, B.who >= 0)
    rgba = clean(colourise(f, small))
    m = rgba[..., 3] > 0
    pal, cnt = np.unique(rgba[m][:, :3], axis=0, return_counts=True)
    return outline(rgba, hibit.auto_outline_color(pal, cnt))

def sheet(images, cols, zoom, path, bg=(104, 112, 120)):
    h, w = images[0].shape[:2]
    rows = -(-len(images) // cols)
    out = Image.new("RGB", (cols * w * zoom, rows * h * zoom), bg)
    for i, im in enumerate(images):
        a = Image.fromarray(im, "RGBA").resize((w * zoom, h * zoom), Image.NEAREST)
        out.paste(a, ((i % cols) * w * zoom, (i // cols) * h * zoom), a)
    out.save(path)

if __name__ == "__main__":
    f = Fighter(HERO)
    guard = Pose()
    jab = guard.but(px=.05, tw=-12, tp=8, lh=(.80, 1.44, .02), rh=(.02, 1.32, .22), lf=(.26,.075,-.07), pitch=8)
    round_ = guard.but(px=.02, yaw=-60, pitch=-16, roll=-14, tw=20, tp=2, py=.92, hy=6, rf=(.68, 1.42, .02), rfp=-10, rfy=-20, rk=(.3,.7,.6), lf=(.0,.085,-.02), lfy=-60, lh=(.12,1.30,.10), rh=(-.30,1.12,.10), tail=26, flare=.6)
    upper = guard.but(px=.08, py=.90, yaw=20, tw=-26, tp=-4, rh=(.34, 1.74, .06), re=(.6,-.6,.4), lh=(.10, 1.26, -.12), lf=(.26,.075,-.08), rf=(-.2,.13,.10), rfp=34, hp=-10)
    knee = guard.but(px=.10, py=.94, yaw=10, pitch=-10, rf=(.16,.62,.06), rk=(1,.6,.1), rfp=40, lh=(.34,1.36,-.08), rh=(.36,1.34,.12), lopen=1, ropen=1, lf=(.04,.09,-.06))
    fly = guard.but(px=0, py=1.05, yaw=-50, pitch=-24, tw=14, rf=(.74,1.02,.02), rfp=-14, rfy=-10, lf=(-.02,.62,-.06), lk=(1,.2,.2), lfp=30, lh=(.05,1.40,.16), rh=(-.36,1.28,.08), tail=34, flare=.7)
    t = time.time()
    ims = [shot(f, p) for p in (guard, jab, round_, upper, knee, fly)]
    print("s per frame", (time.time() - t) / 6)
    ims += [shot(f, guard, tier=i) for i in (1, 2, 3)]
    sheet([i[8:] for i in ims], 3, 5, "/tmp/hero_test.png")
