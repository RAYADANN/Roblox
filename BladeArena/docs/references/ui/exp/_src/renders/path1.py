import sys
sys.path.insert(0, "/home/claude/ui_exp")
from comp import load, trim, tint, nine, fit, paste, soft_shadow
from PIL import Image
import layout

D = "/home/claude/ui_exp/p1/"
K = 700 / 256  # thumbnail scale vs. source texture
btn = load(D + "sim_ui2btn.png")        # SimUI 78154874491328
win = load(D + "sim_ui2window.png")     # SimUI 80240381064489
card = load(D + "sim_ui2card.png")      # SimUI 79078018930057
pill = load(D + "sim_ui_pill.png")      # SimUI 96759450259219 (dark pill)
barw = load(D + "sim_ui_bar.png")       # SimUI 95870339672798 (white pill, tintable)
stripes = trim(load(D + "sim_ui2stripes.png"))  # SimUI 98522206049249
sparkle = trim(load(D + "sim_sparkle.png"))     # SimUI 127660946179226
token = trim(load(D + "sim_token.png"))         # SimUI gem/token 115987392013584
kunai = trim(load(D + "kunai_68034737.png"))    # decal 68034737 by farid444


def s(v):
    return int(round(v * K))


def play(w):
    h = int(w * 0.36)
    b = nine(tint(btn, (110, 220, 70)), (s(70), s(70), s(186), s(186)), (w, h), scale=0.42 * w / 420 / K * 2.2)
    st = tint(fit(stripes, h=int(h * 0.42)), (255, 255, 255))
    paste(b, st, (int(w * 0.80), int(h * 0.30)), "ct", alpha=0.35)
    sp = fit(sparkle, h=int(h * 0.34))
    paste(b, sp, (int(w * 0.10), int(h * 0.12)), "cc", alpha=0.9)
    paste(b, fit(sparkle, h=int(h * 0.2)), (int(w * 0.90), int(h * 0.75)), "cc", alpha=0.8)
    from comp import text, font
    text(b, (w // 2, int(h * 0.44)), "PLAY", font("LuckiestGuy.ttf", int(h * 0.5)), stroke=max(2, h // 22),
         anchor="cc", shadow=(0, max(2, h // 30), (20, 18, 38)))
    return b


def panel(w, h):
    return nine(win, (s(60), s(60), s(196), s(196)), (w, h), scale=0.11 if w < 400 else 0.16)


def panel_tab(w, h):
    return nine(tint(barw, (255, 150, 40)), (s(64), 0, 700 - s(64), 350), (w, h), scale=h / 350)


def kill_plate(w, h, me):
    base = nine(pill, (175, 0, 525, 350), (w, h), scale=h / 350)
    if me:
        y = nine(tint(barw, (255, 210, 60)), (175, 0, 525, 350), (int(w * 0.40), h), scale=h / 350)
        paste(base, y, (0, 0))
    return base


def hp(w, h, frac=0.67):
    track = nine(pill, (175, 0, 525, 350), (w, h), scale=h / 350)
    seg_w = (w - 8) // 3
    for i in range(3):
        if i < 2:
            sg = nine(tint(barw, (255, 70, 90)), (175, 0, 525, 350), (seg_w - 4, h - 8), scale=(h - 8) / 350)
            paste(track, sg, (4 + i * seg_w + 2, 4))
    return track


def counter_plate(w, h):
    return nine(pill, (175, 0, 525, 350), (w, h), scale=h / 350)


def gem(h):
    return fit(token, h=h)


KH = trim(kunai.rotate(-45, expand=True, resample=Image.BICUBIC))


def knife_big(w):
    return fit(KH, w=w)


def knife_small(w):
    return fit(KH, w=w)


P = dict(font=("FredokaOne.ttf", "LuckiestGuy.ttf"), play=play, panel=panel, panel_tab=panel_tab,
         kill_plate=kill_plate, hp=hp, counter_plate=counter_plate, gem=gem, knife_big=knife_big,
         knife_small=knife_small)

if __name__ == "__main__":
    layout.hud(P, "/home/claude/ui_exp/out/path1_hud.png")
    layout.parts(P, "/home/claude/ui_exp/out/path1_parts.png", "PATH 1 - artist packs (Creator Store)")
