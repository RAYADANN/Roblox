import sys
sys.path.insert(0, "/home/claude/ui_exp")
from comp import load, trim, nine, fit, paste, hstretch, drop
import layout

D = "/home/claude/ui_exp/p2/"
R = {n: trim(load(D + n + ".png")) for n in
     ["play", "panel", "tab", "plate", "plate_you", "hp_track", "hp_seg", "hp_empty", "gem", "kunai"]}


def sh(im, k=1.0):
    return trim(drop(im, dy=max(2, int(4 * k)), blur=max(2, int(4 * k)), opacity=0.55))


def play(w):
    return sh(fit(R["play"], w=w), w / 220)


def panel(w, h):
    p = R["panel"]
    c = int(p.width * 0.16)
    return sh(nine(p, (c, c, p.width - c, p.height - c), (w, h), scale=(0.34 if w < 400 else 0.5)))


def panel_tab(w, h):
    return hstretch(R["tab"], w, h)


def kill_plate(w, h, me):
    base = hstretch(R["plate"], w, h)
    if me:
        paste(base, hstretch(R["plate_you"], int(w * 0.40), h), (0, 0))
    return sh(base, h / 40)


def hp(w, h, frac=0.67):
    tr = hstretch(R["hp_track"], w, h)
    pad = max(2, h // 6)
    sw = (w - pad * 2) // 3
    for i in range(3):
        seg = R["hp_seg"] if i < 2 else R["hp_empty"]
        s = hstretch(seg, sw + pad, h - pad * 2, cap=0.3)
        paste(tr, s, (pad + i * sw - pad // 2 + (pad if i == 0 else 0) // 2, pad))
    return sh(tr, h / 22)


def counter_plate(w, h):
    return sh(hstretch(R["plate"], w, h), h / 40)


def gem(h):
    return sh(fit(R["gem"], h=h), h / 60)


def knife_big(w):
    return sh(fit(R["kunai"], w=w), w / 150)


def knife_small(w):
    return fit(R["kunai"], w=w)


P = dict(font=("FredokaOne.ttf", "LuckiestGuy.ttf"), play=play, panel=panel, panel_tab=panel_tab,
         kill_plate=kill_plate, hp=hp, counter_plate=counter_plate, gem=gem, knife_big=knife_big,
         knife_small=knife_small)

if __name__ == "__main__":
    layout.hud(P, "/home/claude/ui_exp/out/path2_hud.png")
    layout.parts(P, "/home/claude/ui_exp/out/path2_parts.png", "PATH 2 - Blender 3D renders")
