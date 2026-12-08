"""Shared HUD layout (1280x720) + parts sheet. Each path supplies element factories that
return ready RGBA rasters; this file only positions them and sets text."""
from PIL import Image
from comp import load, paste, text, font, fit, soft_shadow

BG = "/home/claude/ui_exp/bg_fp.png"
YOU = (255, 214, 64)
ENEMY = (255, 84, 102)
WHITE = (255, 255, 255)
INK = (20, 18, 38)


def hud(P, out):
    bg = load(BG)
    F = P["font"]  # (name, boldname)
    # --- top centre: panel with timer
    pw, ph = 330, 128
    pan = P["panel"](pw, ph)
    paste(bg, pan, (640, 10), "ct")
    tab = P.get("panel_tab")
    if tab:
        t = tab(190, 34)
        paste(bg, t, (640 - pw // 2 + 6, 4), "lt")
        text(bg, (640 - pw // 2 + 6 + t.width // 2, 4 + t.height // 2), "FREE FOR ALL", font(F[0], 17),
             stroke=2, anchor="cc")
    text(bg, (640, 66), "04:33", font(F[1], 50), stroke=4, anchor="cc", shadow=(0, 3, INK))
    text(bg, (640, 112), "#1 QUILL  12      YOU  #3  9", font(F[0], 16), fill=(225, 230, 245), stroke=2,
         anchor="cc")
    # --- killfeed top right
    rows = [("YOU", "Talon", True), ("Quill", "Kestrel", False), ("Ember", "Nyx", False)]
    y = 16
    for killer, victim, me in rows:
        pl = P["kill_plate"](300, 40, me)
        paste(bg, pl, (1266, y), "rt")
        x0 = 1266 - pl.width
        kf = font(F[0], 18)
        text(bg, (x0 + 18, y + pl.height // 2), killer, kf, fill=INK if me else WHITE,
             stroke=0 if me else 2, anchor="lc")
        ic = P["knife_small"](58)
        paste(bg, ic, (x0 + 150, y + pl.height // 2), "cc")
        text(bg, (1266 - 20, y + pl.height // 2), victim, kf, fill=ENEMY, stroke=2, anchor="rc")
        y += pl.height + 8
    # --- enemy overhead HP (far end of corridor)
    cx, cy = 690, 286
    text(bg, (cx, cy - 14), "Kestrel", font(F[0], 17), fill=ENEMY, stroke=3, anchor="cb")
    hp = P["hp"](120, 22)
    paste(bg, hp, (cx, cy - 8), "ct")
    # --- bottom left: gems
    gp = P["counter_plate"](190, 52)
    paste(bg, gp, (24, 694), "lb")
    gem = P["gem"](70)
    paste(bg, gem, (22, 700), "lb")
    text(bg, (100, 694 - gp.height // 2), "1,250", font(F[1], 30), stroke=3, anchor="lc")
    # --- bottom right: knives / ammo
    kn = P["knife_big"](170)
    paste(bg, kn, (1212, 690), "rb")
    text(bg, (1262, 700), "8", font(F[1], 56), stroke=4, anchor="rb", shadow=(0, 3, INK))
    # --- PLAY (respawn) button: shown as the death-screen CTA preview, bottom centre
    if P.get("play_in_hud", True):
        b = P["play"](220)
        paste(bg, b, (640, 708), "cb")
    bg.convert("RGB").save(out, quality=95)


def parts(P, out, title):
    W, H = 1400, 820
    sheet = Image.new("RGBA", (W, H), (34, 38, 52, 255))
    # background checker so alpha is visible
    bg = load(BG).resize((W, H))
    sheet.alpha_composite(bg)
    dim = Image.new("RGBA", (W, H), (18, 20, 30, 170))
    sheet.alpha_composite(dim)
    F = P["font"]
    text(sheet, (24, 18), title, font(F[1], 30), stroke=3)
    lab = font(F[0], 18)
    # PLAY
    b = P["play"](420)
    paste(sheet, b, (40, 80))
    text(sheet, (40, 80 + b.height + 8), "PLAY", lab, stroke=2)
    # Panel
    pan = P["panel"](520, 300)
    paste(sheet, pan, (520, 80))
    if P.get("panel_tab"):
        t = P["panel_tab"](250, 46)
        paste(sheet, t, (530, 70))
        text(sheet, (530 + t.width // 2, 70 + t.height // 2), "LOADOUT", font(F[0], 24), stroke=2,
             anchor="cc")
    text(sheet, (520, 390), "Window / panel", lab, stroke=2)
    # Gem
    g = P["gem"](190)
    paste(sheet, g, (1100, 80))
    text(sheet, (1100, 80 + g.height + 6), "Gem icon", lab, stroke=2)
    # Knife
    k = P["knife_big"](330)
    paste(sheet, k, (1060, 360))
    text(sheet, (1060, 360 + k.height + 6), "Knife icon", lab, stroke=2)
    # Killfeed
    y = 460
    for killer, victim, me in [("YOU", "Talon", True), ("Quill", "Kestrel", False)]:
        pl = P["kill_plate"](560, 72, me)
        paste(sheet, pl, (40, y))
        kf = font(F[0], 32)
        text(sheet, (40 + 30, y + pl.height // 2), killer, kf, fill=INK if me else WHITE,
             stroke=0 if me else 3, anchor="lc")
        ic = P["knife_small"](104)
        paste(sheet, ic, (40 + 280, y + pl.height // 2), "cc")
        text(sheet, (40 + pl.width - 34, y + pl.height // 2), victim, kf, fill=ENEMY, stroke=3, anchor="rc")
        y += pl.height + 14
    text(sheet, (40, y + 4), "Killfeed plate", lab, stroke=2)
    # HP bar
    text(sheet, (820, 520), "Kestrel", font(F[0], 34), fill=ENEMY, stroke=4, anchor="cb")
    hp = P["hp"](300, 50)
    paste(sheet, hp, (820, 532), "ct")
    hp2 = P["hp"](300, 50, frac=1.0) if P.get("hp_full") else None
    text(sheet, (680, 600), "HP over player", lab, stroke=2)
    sheet.convert("RGB").save(out, quality=95)
