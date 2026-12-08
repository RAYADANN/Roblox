# Paint 1024 atlases for boards v4. python3 tools/blender/boards4_textures.py assets/models/boards4 [Id..]
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boards4_spec as S
import boards_textures as BT
BT.S = S
Strip, hexc, mix, stars, sparkle, outline_rim, soft_shade = BT.Strip, BT.hexc, BT.mix, BT.stars, BT.sparkle, BT.outline_rim, BT.soft_shade


def lay_like(t):
    return Strip(S.TOP_PX[0], S.TOP_PX[1]) if not t.mirror else Strip(S.BASE_PX[0], S.BASE_PX[1], mirror=True)


def glow(t, fn, blur):
    lay = lay_like(t); fn(lay); lay.im = lay.im.filter(ImageFilter.GaussianBlur(lay.sx(blur))); t.im.alpha_composite(lay.im)


def neon_glow(t, bid):
    """soft halo + bright core painted under every neon inlay (reads as glow even without bloom)"""
    for layer, col in (("Neon", S.NEON[bid]), ("Neon2", S.NEON2[bid])):
        def fn(l):
            for pts, w, closed in S.strokes(bid, layer):
                l.line(pts + ([pts[0]] if closed else []), hexc(col, 190), w * 4.5)
            for x, y, r in S.dots(bid, layer): l.circle(x, y, r * 2.4, hexc(col, 170))
        glow(t, fn, 0.07)


def nebula(t, seed, cols, n=26, area=(-1.2, 1.2, -3.0, 3.0), rr=(0.25, 0.6), a=70):
    rnd = np.random.default_rng(seed)
    def fn(l):
        for _ in range(n):
            l.circle(rnd.uniform(area[0], area[1]), rnd.uniform(area[2], area[3]), rnd.uniform(*rr), hexc(cols[int(rnd.integers(0, len(cols)))], a))
    glow(t, fn, 0.18)


def scales(t, y0, y1, c1, c2, w=0.20, h=0.15, x0=-1.2, x1=1.2):
    for j, y in enumerate(np.arange(y0, y1, h)):
        off = w / 2 if j % 2 else 0
        for x in np.arange(x0 + off, x1, w):
            t.poly([(x - w / 2, y + h * 0.7), (x + w / 2, y + h * 0.7), (x + w * 0.38, y - h * 0.1), (x, y - h * 0.45), (x - w * 0.38, y - h * 0.1)], c1 if (j + int(x * 10)) % 3 else c2)


def emblem_ring(s, x, y, r, col, w):
    s.line([(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 49)], col, w)


# ------------------------------------------------------------------ Neon Viper (Epic, Robux)
def g_viper(t, b):
    t.vgrad([(3, "#16301C"), (0, "#0F1F14"), (-3, "#0A140D")])
    scales(t, -3.0, 1.75, hexc("#183A22"), hexc("#0C1A10"), 0.18, 0.14)
    for k, y in enumerate(np.arange(-2.4, 1.6, 0.60)):  # lime diamond saddles
        t.poly([(0, y + 0.26), (0.46, y), (0, y - 0.26), (-0.46, y)], hexc("#2E6E1E"))
        t.poly([(0, y + 0.16), (0.30, y), (0, y - 0.16), (-0.30, y)], hexc("#B8FF4F", 200))
    # head
    t.poly([(-0.52, 1.72), (0.52, 1.72), (0.80, 2.20), (0.80, 2.46), (0.62, 2.74), (0.30, 2.92), (0, 2.97), (-0.30, 2.92), (-0.62, 2.74), (-0.80, 2.46), (-0.80, 2.20)], hexc("#1E3A26"))
    scales(t, 1.78, 2.95, hexc("#24482E"), hexc("#16301C"), 0.14, 0.11, -0.8, 0.8)
    for sd in (-1, 1):
        t.poly([(sd * 0.12, 2.30), (sd * 0.52, 2.40), (sd * 0.48, 2.58), (sd * 0.16, 2.48)], hexc("#0B120D"))
        t.circle(sd * 0.10, 2.86, 0.03, hexc("#0B120D"))
    t.line([(-0.40, 1.90), (0, 2.05), (0.40, 1.90)], hexc("#B8FF4F"), 0.03)
    neon_glow(t, "NeonViper")
    t.text("VIPER", 0.0, 0.26, hexc("#B8FF4F"), spacing=0.06)
    outline_rim(t, b, hexc("#39FF6A"), 0.02, 0.035)


def b_viper(s, b):
    s.vgrad([(3, "#B8FF4F"), (0, "#39D85A"), (-3, "#0F5A26")])
    scales(s, -3.0, 3.0, hexc("#2EB84A", 120), hexc("#7CE85A", 120), 0.24, 0.18)
    s.poly([(0, 2.70), (0.55, 2.20), (0.40, 1.60), (0.14, 1.40), (-0.14, 1.40), (-0.40, 1.60), (-0.55, 2.20)], hexc("#0B120D"))
    for sd in (-1, 1): s.poly([(sd * 0.10, 2.05), (sd * 0.36, 2.15), (sd * 0.30, 1.95)], hexc("#FFE14A"))
    for sd in (-1, 1): s.poly([(sd * 0.10, 1.42), (sd * 0.18, 1.42), (sd * 0.14, 1.12)], hexc("#FFFFFF"))
    s.text("NEON VIPER", -0.4, 0.40, hexc("#0B120D"), spacing=0.02)


# ------------------------------------------------------------------ Kraken (Legendary, Case)
def g_kraken(t, b):
    t.vgrad([(3, "#7A2266"), (0.5, "#5A1A4E"), (-3, "#2A0E26")])
    nebula(t, 3, ["#9E2E7A", "#3A0E36", "#B8407E"], 22, a=90)
    for sd in (-1, 1):  # tentacle sucker rows
        for k, y in enumerate(np.arange(-2.75, -0.6, 0.22)):
            x = sd * (0.40 + 0.12 * math.sin(y * 3.0))
            t.circle(x, y, 0.07 - 0.012 * (abs(y + 0.6) / 2.2), hexc("#FFC8DA")); t.circle(x, y, 0.035, hexc("#C85A8A"))
    # mantle with ridges
    t.poly([(-0.56, 1.82), (0.56, 1.82), (0.92, 2.02), (0.74, 2.38), (0.42, 2.76), (0, 3.06), (-0.42, 2.76), (-0.74, 2.38), (-0.92, 2.02)], hexc("#9E2E7A"))
    for y in (2.25, 2.45, 2.65): t.line([(-0.55 + (y - 2.2), y), (0, y + 0.12), (0.55 - (y - 2.2), y)], hexc("#C85A8A"), 0.03)
    for sd in (-1, 1):  # eyes
        t.circle(sd * 0.30, 2.10, 0.15, hexc("#2A0E26")); t.circle(sd * 0.30, 2.10, 0.11, hexc("#FFE14A")); t.poly([(sd * 0.30 - 0.02, 2.19), (sd * 0.30 + 0.02, 2.19), (sd * 0.30 + 0.02, 2.01), (sd * 0.30 - 0.02, 2.01)], hexc("#1A0814"))
    neon_glow(t, "Kraken")
    t.text("KRAKEN", 0.0, 0.26, hexc("#FFC8DA"), spacing=0.06)
    outline_rim(t, b, hexc("#FF8FB8"), 0.02, 0.035)


def b_kraken(s, b):
    s.vgrad([(3, "#1A1030"), (-3, "#0A0818")])
    nebula(s, 8, ["#3DFFE0", "#5A1A4E", "#2A6E8E"], 16, a=60)
    s.circle(0, 1.55, 0.52, hexc("#FF8FB8")); s.circle(0, 1.55, 0.40, hexc("#FFE14A")); s.poly([(-0.06, 1.88), (0.06, 1.88), (0.06, 1.22), (-0.06, 1.22)], hexc("#1A0814"))
    for k in range(5):  # tentacles around the eye
        a = math.radians(200 + k * 35)
        s.line([(0.52 * math.cos(a) * (1 + i * 0.25) + 0.12 * math.sin(i * 1.5), 1.55 + 0.52 * math.sin(a) * (1 + i * 0.4)) for i in range(7)], hexc("#9E2E7A"), 0.09)
    s.text("ABYSS KRAKEN", -0.6, 0.34, hexc("#3DFFE0"), spacing=0.02)


# ------------------------------------------------------------------ Mecha (Legendary, Case)
def g_mecha(t, b):
    t.vgrad([(3, "#3A4150"), (-3, "#2A303C")])
    # panel lines
    for y in (-1.94, -0.56, 0.56, 1.94):
        t.line([(-0.9, y), (0.9, y)], hexc("#14171D"), 0.03)
    for sd in (-1, 1):
        t.line([(sd * 0.42, -2.6), (sd * 0.42, 2.6)], hexc("#14171D"), 0.025)
        for y in np.arange(-1.8, 1.9, 0.30): t.circle(sd * 0.56, y, 0.02, hexc("#9AA4B2"))
    for y0 in (2.08, -2.70):  # hazard stripes nose / tail
        t.poly([(-1.5, y0), (1.5, y0), (1.5, y0 + 0.50), (-1.5, y0 + 0.50)], hexc("#FFC23D"))
        for x in np.arange(-1.4, 1.5, 0.22): t.poly([(x, y0), (x + 0.10, y0), (x + 0.22, y0 + 0.50), (x + 0.12, y0 + 0.50)], hexc("#14171D"))
    t.circle(0, 0, 0.62, hexc("#14171D")); t.circle(0, 0, 0.54, hexc("#59616F")); t.circle(0, 0, 0.44, hexc("#0A0C10"))
    neon_glow(t, "Mecha")
    t.text("MK-IV", 1.25, 0.20, hexc("#FFC23D"), rot=90, spacing=0.06)
    t.text("CORE", -1.25, 0.20, hexc("#FFC23D"), rot=90, spacing=0.06)
    outline_rim(t, b, hexc("#C9D1DC"), 0.02, 0.035)


def b_mecha(s, b):
    s.vgrad([(3, "#59616F"), (-3, "#2A303C")])
    for y in np.arange(-2.6, 2.7, 0.40): s.line([(-0.8, y), (0.8, y)], hexc("#3A4150"), 0.04)
    s.poly([(-0.42, 2.2), (0.42, 2.2), (0.62, 1.4), (0, 0.9), (-0.62, 1.4)], hexc("#FFC23D"))
    s.poly([(-0.20, 1.95), (0.20, 1.95), (0.30, 1.50), (0, 1.25), (-0.30, 1.50)], hexc("#14171D"))
    s.circle(0, 1.62, 0.07, hexc("#4FD8FF"))
    s.text("MECHA CORE", -0.6, 0.36, hexc("#FFC23D"), spacing=0.02)


# ------------------------------------------------------------------ Galaxy Whale (Mythic, Case)
def g_whale(t, b):
    t.vgrad([(3, "#2A1E6E"), (0, "#1C1650"), (-3, "#120E38")])
    nebula(t, 5, ["#5A46C8", "#FF7AD9", "#3A8EFF", "#8F5CFF"], 30, a=95)
    stars(t, 120, hexc("#FFFFFF", 220), 7, 0.022, area=(-1.2, 1.2, -3.0, 3.0))
    for (x, y, r) in ((0.42, 2.20, 0.10), (-0.45, 0.4, 0.08), (0.4, -1.2, 0.09), (-0.2, -2.6, 0.07)): sparkle(t, x, y, r, hexc("#FFFFFF"))
    for sd in (-1, 1):  # belly grooves near the head
        for k in range(4): t.line([(sd * (0.50 - k * 0.05), 1.15 + k * 0.08), (sd * (0.40 - k * 0.04), 2.05 + k * 0.05)], hexc("#8FE8FF", 70), 0.02)
        t.circle(sd * 0.48, 2.25, 0.07, hexc("#E6E0FF")); t.circle(sd * 0.48, 2.25, 0.04, hexc("#120E38"))
    t.poly([(-0.10, 1.90), (0.10, 1.90), (0.06, 2.02), (-0.06, 2.02)], hexc("#0A0820"))  # blowhole
    neon_glow(t, "GalaxyWhale")
    outline_rim(t, b, hexc("#8FE8FF"), 0.02, 0.035)


def b_whale(s, b):
    s.vgrad([(3, "#FF7AD9"), (0.5, "#5A46C8"), (-3, "#120E38")])
    stars(s, 70, hexc("#FFFFFF", 220), 4, 0.022, area=(-1.2, 1.2, -3.0, 3.0))
    for k in range(9): s.line([(-0.55 + k * 0.02, 2.6 - k * 0.42), (0.55 - k * 0.02, 2.6 - k * 0.42)], hexc("#E6E0FF", 90), 0.03)
    s.text("GALAXY WHALE", -0.2, 0.36, hexc("#FFFFFF"), spacing=0.02)


# ------------------------------------------------------------------ Void Reaper (Mythic, Case)
def g_reaper(t, b):
    t.vgrad([(3, "#2A1A48"), (0, "#1A0F2E"), (-3, "#0A0612")])
    nebula(t, 9, ["#5A2A9E", "#2A0E4A", "#B04CFF"], 18, a=70)
    # blade bevel: steel-violet strip along the cutting (left) edge
    t.poly([(-1.5, -1.80), (-0.40, -1.80), (-0.40, 1.50), (-0.38, 2.30), (-0.80, 2.70), (-1.5, 2.75), (-1.5, 3.1)], hexc("#3A2A5A"))
    t.poly([(-1.5, -1.80), (-0.52, -1.80), (-0.52, 1.50), (-0.50, 2.20), (-0.80, 2.50), (-1.5, 2.56), (-1.5, -1.8)], hexc("#8A78B8"))
    # snath (handle) wrap + skull area at tail
    t.poly([(-1.5, -3.1), (1.5, -3.1), (1.5, -1.80), (-1.5, -1.80)], hexc("#22163A"))
    for y in np.arange(-1.78, -1.50, 0.07): t.line([(-0.6, y), (0.6, y + 0.04)], hexc("#B8AE96"), 0.025)
    t.circle(0, -2.42, 0.42, hexc("#E8E0CC"))
    for sd in (-1, 1): t.circle(sd * 0.15, -2.32, 0.11, hexc("#0A0612"))
    t.poly([(-0.05, -2.52), (0.05, -2.52), (0, -2.44)], hexc("#0A0612"))
    for x in np.arange(-0.15, 0.16, 0.075): t.poly([(x - 0.025, -2.72), (x + 0.025, -2.72), (x + 0.025, -2.62), (x - 0.025, -2.62)], hexc("#0A0612"))
    neon_glow(t, "VoidReaper")
    t.text("REAPER", 0.2, 0.22, hexc("#C8B8E8"), spacing=0.06)
    outline_rim(t, b, hexc("#B04CFF"), 0.02, 0.035)


def b_reaper(s, b):
    s.vgrad([(3, "#B04CFF"), (0.8, "#3A1A6E"), (-3, "#0A0612")])
    s.circle(0, 1.40, 0.50, hexc("#E8E0CC"))
    for sd in (-1, 1): s.circle(sd * 0.18, 1.52, 0.13, hexc("#7CFF4F"))
    for x in np.arange(-0.18, 0.19, 0.09): s.poly([(x - 0.03, 1.02), (x + 0.03, 1.02), (x + 0.03, 1.14), (x - 0.03, 1.14)], hexc("#0A0612"))
    s.text("VOID REAPER", -0.7, 0.36, hexc("#E8E0CC"), spacing=0.02)


# ------------------------------------------------------------------ Phantom (Mythic, Robux)
def g_phantom(t, b):
    t.vgrad([(3, "#060E12"), (1.2, "#0E2A2E"), (-1.0, "#1C4A50"), (-3, "#5AA8A0")])
    nebula(t, 12, ["#7FFFE8", "#C7A6FF", "#0E2A2E"], 26, a=60)
    rnd = np.random.default_rng(14)
    def wisps(l):
        for _ in range(9):
            x0 = rnd.uniform(-0.6, 0.6); pts = [(x0 + 0.18 * math.sin(y * 3 + x0 * 5), y) for y in np.arange(-3.0, rnd.uniform(-1.0, 1.5), 0.06)]
            l.line(pts, hexc("#D8F8F4", 120), 0.06)
    glow(t, wisps, 0.03)
    # hood: dark arch, face void
    t.poly([(-0.70, 1.30), (0.70, 1.30), (0.70, 2.10), (0.58, 2.62), (0.32, 2.90), (0, 2.96), (-0.32, 2.90), (-0.58, 2.62), (-0.70, 2.10)], hexc("#060E12"))
    t.poly([(-0.46, 1.70), (0.46, 1.70), (0.48, 2.30), (0.30, 2.62), (0, 2.70), (-0.30, 2.62), (-0.48, 2.30)], hexc("#010406"))
    t.poly([(-0.16, 1.92), (0.16, 1.92), (0.10, 1.80), (0, 1.86), (-0.10, 1.80)], hexc("#7FFFE8", 200))
    neon_glow(t, "Phantom")
    outline_rim(t, b, hexc("#7FFFE8"), 0.018, 0.035)


def b_phantom(s, b):
    s.vgrad([(3, "#0E2A2E"), (-3, "#7FFFE8")])
    s.poly([(0, 2.6), (0.52, 2.2), (0.55, 1.2), (0.36, 1.35), (0.18, 1.10), (0, 1.30), (-0.18, 1.10), (-0.36, 1.35), (-0.55, 1.2), (-0.52, 2.2)], hexc("#D8F8F4"))
    for sd in (-1, 1): s.circle(sd * 0.18, 2.0, 0.09, hexc("#060E12"))
    s.circle(0, 1.65, 0.07, hexc("#060E12"))
    s.text("PHANTOM", -0.6, 0.42, hexc("#060E12"), spacing=0.04)


# ------------------------------------------------------------------ Celestial (Mythic, Robux)
def g_celestial(t, b):
    t.vgrad([(3, "#2A2478"), (0, "#1E1A5E"), (-3, "#0E0C34")])
    nebula(t, 21, ["#B58CFF", "#5CB8FF", "#FF7A5C"], 18, a=70)
    stars(t, 110, hexc("#FFF4D8", 220), 3, 0.02, area=(-1.2, 1.2, -3.0, 3.0))
    def rays(l):
        for k in range(16):
            a = 2 * math.pi * k / 16; r1 = 0.95 if k % 2 else 1.4
            l.poly([(0.06 * math.cos(a + 1.57), 2.08 + 0.06 * math.sin(a + 1.57)), (r1 * math.cos(a), 2.08 + r1 * math.sin(a)), (-0.06 * math.cos(a + 1.57), 2.08 - 0.06 * math.sin(a + 1.57))], hexc("#FFD86B", 150))
    glow(t, rays, 0.03)
    t.circle(0, 2.08, 0.30, hexc("#FFE9A8")); t.circle(0, 2.08, 0.22, hexc("#F2C24A"))
    for k in range(12):  # zodiac ticks
        a = 2 * math.pi * k / 12; t.line([(0.40 * math.cos(a), 0.40 * math.sin(a)), (0.52 * math.cos(a), 0.52 * math.sin(a))], hexc("#FFE9A8"), 0.025)
    emblem_ring(t, 0, 0, 0.56, hexc("#F2C24A"), 0.02)
    t.circle(0, -2.05, 0.50, hexc("#E8E4FF")); t.circle(0.20, -1.92, 0.46, hexc("#0E0C34"))  # crescent moon
    neon_glow(t, "Celestial")
    outline_rim(t, b, hexc("#FFD86B"), 0.02, 0.035)


def b_celestial(s, b):
    s.vgrad([(3, "#FFE9A8"), (0, "#F2C24A"), (-3, "#B5701E")])
    for k in range(24):
        a = 2 * math.pi * k / 24; s.line([(0.30 * math.cos(a), 1.55 + 0.30 * math.sin(a)), (0.62 * math.cos(a), 1.55 + 0.62 * math.sin(a))], hexc("#FFFFFF", 160), 0.04)
    s.circle(0, 1.55, 0.30, hexc("#1E1A5E")); s.circle(0.10, 1.62, 0.26, hexc("#F2C24A"))
    s.text("CELESTIAL", -0.6, 0.40, hexc("#1E1A5E"), spacing=0.03)


# ------------------------------------------------------------------ Prism Seraph (Secret, Case)
def g_seraph(t, b):
    t.vgrad([(3, "#FFFFFF"), (0, "#FFF8EC"), (-3, "#F4EEE2")])
    def sheen(l):  # iridescent pearl bands
        for k, (y, c) in enumerate(((2.2, "#FF5FC0"), (1.0, "#3FD0FF"), (-0.3, "#FFC83A"), (-1.5, "#9A5CFF"), (-2.6, "#3FD0FF"))):
            l.poly([(-1.5, y - 0.5), (1.5, y + 0.2), (1.5, y + 0.6), (-1.5, y - 0.1)], hexc(c, 200))
    glow(t, sheen, 0.16)
    # gold filigree
    for sd in (-1, 1):
        t.line([(sd * (0.28 + 0.12 * math.sin(y * 2.6)), y) for y in np.arange(-2.6, 2.6, 0.05)], hexc("#D8A93A"), 0.025)
        for y in np.arange(-2.2, 2.3, 0.55):
            x = sd * (0.28 + 0.12 * math.sin(y * 2.6)); t.circle(x + sd * 0.10, y, 0.05, hexc("#D8A93A")); t.circle(x + sd * 0.10, y, 0.025, hexc("#FFFFFF"))
    # sun-wing emblem in the middle
    for sd in (-1, 1):
        for k in range(4):
            t.poly([(sd * 0.06, 0.06 - k * 0.05), (sd * (0.55 - k * 0.08), 0.30 - k * 0.12), (sd * (0.50 - k * 0.08), 0.18 - k * 0.12)], hexc("#F2D27A"))
    t.circle(0, 0, 0.10, hexc("#F2D27A"))
    neon_glow(t, "Seraph")
    outline_rim(t, b, hexc("#D8A93A"), 0.02, 0.035)


def b_seraph(s, b):
    s.vgrad([(3, "#FFE58A"), (0, "#FFF8EC"), (-3, "#F2D27A")])
    def sheen(l):
        for y, c in ((2.0, "#FF8FD0"), (0.5, "#7FE8FF"), (-1.0, "#B58CFF"), (-2.4, "#FFE58A")):
            l.poly([(-1.5, y - 0.4), (1.5, y + 0.3), (1.5, y + 0.7), (-1.5, y)], hexc(c, 140))
    glow(s, sheen, 0.25)
    for sd in (-1, 1):
        for k in range(5):
            s.poly([(sd * 0.08, 1.60 - k * 0.06), (sd * (0.62 - k * 0.07), 2.05 - k * 0.14), (sd * (0.56 - k * 0.07), 1.88 - k * 0.14)], hexc("#D8A93A"))
    emblem_ring(s, 0, 1.95, 0.20, hexc("#D8A93A"), 0.035)
    s.text("SERAPH", -0.5, 0.52, hexc("#B5701E"), spacing=0.05)


PAINT = {"NeonViper": (g_viper, b_viper), "Kraken": (g_kraken, b_kraken), "Mecha": (g_mecha, b_mecha),
         "GalaxyWhale": (g_whale, b_whale), "VoidReaper": (g_reaper, b_reaper), "Phantom": (g_phantom, b_phantom),
         "Celestial": (g_celestial, b_celestial), "Seraph": (g_seraph, b_seraph)}


def build(bid, out_dir):
    b = S.BY_ID[bid]; C = S.COL[bid]; SS = BT.SS; A = BT.A
    atlas = Image.new("RGBA", (A, A), hexc("#808080"))
    t = Strip(*S.TOP_PX); PAINT[bid][0](t, b); soft_shade(t, 0.08)
    s = Strip(*S.BASE_PX, mirror=True); PAINT[bid][1](s, b); soft_shade(s, 0.06)
    atlas.alpha_composite(t.im, (S.TOP_PX[0] * SS, 0)); atlas.alpha_composite(s.im, (S.BASE_PX[0] * SS, 0))
    d = ImageDraw.Draw(atlas)
    cw = (S.SW_PX[1] - S.SW_PX[0]) * SS // S.SWATCH_COLS; ch = A // S.SWATCH_ROWS
    for name, i in S.SW.items():
        r, c = divmod(i, S.SWATCH_COLS); x0 = S.SW_PX[0] * SS + c * cw; y0 = r * ch; col = hexc(C[name])
        for j in range(ch):
            f = 1.08 - 0.16 * j / ch
            d.line([(x0, y0 + j), (x0 + cw - 1, y0 + j)], fill=tuple(min(255, int(v * f)) for v in col[:3]) + (255,))
    atlas = atlas.convert("RGB").resize((S.ATLAS, S.ATLAS), Image.LANCZOS)
    p = os.path.join(out_dir, bid + "_color.png"); atlas.save(p); return p


if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); ids = sys.argv[2:] or [b["Id"] for b in S.BOARDS]
    for bid in ids: print(build(bid, out))
