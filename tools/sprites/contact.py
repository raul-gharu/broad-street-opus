"""Contact sheets for review: python contact.py hero [names...]"""
import sys, time
import numpy as np
from PIL import Image, ImageDraw
import moves, cast
from fighter import Fighter, finish, colourise, outline, clean, hibit
PPM = 54.0

def draw(f, pose, w, h, ox, oy, tier=0, armed=None):
    f.armed = armed if armed is not None else f.s.weapon
    P, B = f.frame(pose, w, h, ox, oy, PPM)
    idx, part = f.flat(P, B, tier)
    small, prt = finish(f, idx, part, B.depth, B.who >= 0)
    return clean(colourise(f, small))

def main():
    who = sys.argv[1]
    want = sys.argv[2:]
    spec = getattr(cast, who.upper())
    A = getattr(moves, who)()
    if want: A = [a for a in A if a.name in want]
    f = Fighter(spec)
    w, h, ox, oy = 150, 124, 68, 112
    if who in ("anvil",): w, h, ox, oy = 190, 150, 86, 136
    if who in ("thug", "magpie", "gauntlet", "tempest"): w, h, ox, oy = 180, 140, 84, 126
    if who == "alderman": w, h, ox, oy = 200, 150, 92, 134
    zoom = 2
    cols = max(len(a.poses) for a in A)
    img = Image.new("RGB", (cols * w * zoom, len(A) * h * zoom), (96, 104, 114))
    d = ImageDraw.Draw(img)
    t = time.time(); n = 0
    for r, a in enumerate(A):
        for c, p in enumerate(a.poses):
            im = outline(draw(f, p, w, h, ox, oy, armed=a.armed), (24, 18, 26))
            n += 1
            im = Image.fromarray(im, "RGBA").resize((w * zoom, h * zoom), Image.NEAREST)
            img.paste(im, (c * w * zoom, r * h * zoom), im)
        d.text((4, r * h * zoom + 3), f"{a.name} {a.at}", fill=(255, 255, 255))
    img.save(f"/tmp/contact_{who}.png")
    print(n, "frames", round(time.time() - t, 1), "s", img.size)
main()
