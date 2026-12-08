import sys
sys.path.insert(0, "/home/claude/ui_exp")
from comp import load, trim, tint, nine, fit, paste, hstretch, drop
from PIL import Image
import layout, path1 as P1, path2 as P2

D1 = "/home/claude/ui_exp/p1/"
glow = trim(load(D1 + "sim_glow.png"))        # SimUI 108845335564053
sparkle = trim(load(D1 + "sim_sparkle.png"))  # SimUI 127660946179226
rays = trim(load(D1 + "sim_rays.png"))        # SimUI 102182606109868


def play(w):
    b = P2.play(w)
    out = Image.new("RGBA", (b.width + 40, b.height + 40), (0, 0, 0, 0))
    paste(out, b, (20, 20))
    paste(out, fit(sparkle, h=int(b.height * 0.45)), (34, 30), "cc", alpha=0.95)
    paste(out, fit(sparkle, h=int(b.height * 0.28)), (out.width - 46, out.height - 40), "cc", alpha=0.85)
    return trim(out)


def gem(h):
    g = P2.gem(h)
    out = Image.new("RGBA", (int(h * 1.6), int(h * 1.6)), (0, 0, 0, 0))
    paste(out, tint(fit(glow, h=int(h * 1.6)), (200, 120, 255)), (out.width // 2, out.height // 2), "cc", alpha=0.8)
    paste(out, g, (out.width // 2, out.height // 2), "cc")
    return trim(out)


def panel(w, h):
    return P1.panel(w, h)          # SimUI 9-slice window texture


def panel_tab(w, h):
    return P2.panel_tab(w, h)      # Blender orange tab


def kill_plate(w, h, me):
    return P1.kill_plate(w, h, me)  # SimUI pills


def hp(w, h, frac=0.67):
    tr = nine(P1.pill, (175, 0, 525, 350), (w, h), scale=h / 350)  # SimUI dark pill track
    pad = max(2, h // 6)
    sw = (w - pad * 2) // 3
    for i in range(3):
        seg = P2.R["hp_seg"] if i < 2 else P2.R["hp_empty"]  # Blender segments
        s = hstretch(seg, sw, h - pad * 2, cap=0.3)
        paste(tr, s, (pad + i * sw + 1, pad))
    return tr


def counter_plate(w, h):
    return P1.counter_plate(w, h)


P = dict(font=("FredokaOne.ttf", "LuckiestGuy.ttf"), play=play, panel=panel, panel_tab=panel_tab,
         kill_plate=kill_plate, hp=hp, counter_plate=counter_plate, gem=gem,
         knife_big=P2.knife_big, knife_small=P2.knife_small)

if __name__ == "__main__":
    layout.hud(P, "/home/claude/ui_exp/out/path3_hud.png")
    layout.parts(P, "/home/claude/ui_exp/out/path3_parts.png", "PATH 3 - hybrid: Blender + pack textures + font")
