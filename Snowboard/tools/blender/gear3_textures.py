# Palettes for gear v3 + 12 extra board graphics (2 per remaining v1 board). python3 tools/blender/gear3_textures.py
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gear_textures as GT
import gear3_spec as G3
import boards_spec as S
import boards_textures as BT
H = BT.hexc
OUT3 = os.path.join(GT.ROOT, "assets", "models", "gear3"); OUTB3 = os.path.join(OUT3, "boardparts")


def gr_tiger(t, s, b, C):
    t.vgrad([(2.7, C["p"]), (-2.7, C["p2"])])
    for k, y in enumerate(np.arange(-2.6, 2.7, 0.42)):
        for sd in (-1, 1):
            off = 0.10 * math.sin(k * 1.7)
            t.poly([(sd * 0.98, y + off), (sd * 0.55, y + 0.10 + off), (sd * 0.18, y + 0.02 + off), (sd * 0.50, y + 0.16 + off), (sd * 0.98, y + 0.24 + off)], H(C["d"]))
    t.poly([(-0.10, -0.25), (0.10, -0.25), (0.10, 0.25), (-0.10, 0.25)], H(C["l"]))
    for sd in (-1, 1): t.poly([(sd * 0.08, 1.85), (sd * 0.42, 1.70), (sd * 0.36, 1.90)], H(C["l"]))  # eyes
    BT.outline_rim(t, b, H(C["d"]), 0.022, 0.045)
    s.vgrad([(2.7, C["d"]), (-2.7, C["d"])])
    for y in np.arange(-2.5, 2.6, 0.5): s.poly([(-0.95, y), (0.95, y + 0.18), (0.95, y + 0.28), (-0.95, y + 0.10)], H(C["p"]))
    s.text(C["name"], 0.0, 0.58, H(C["l"]), spacing=0.03)


def gr_pixel(t, s, b, C):
    rnd = np.random.default_rng(len(C["name"]) * 13)
    t.vgrad([(2.7, C["d"]), (-2.7, C["d"])])
    px = 0.19; cols = [C["p"], C["p2"], C["l"], C["a"]]
    for j, y in enumerate(np.arange(-2.85, 2.9, px)):
        for i, x in enumerate(np.arange(-0.95, 0.96, px)):
            v = math.sin(i * 0.9 + j * 0.35) + math.cos(j * 0.21 - i * 0.4) + rnd.uniform(-0.6, 0.6)
            if v > 0.3: t.poly([(x, y), (x + px - 0.015, y), (x + px - 0.015, y + px - 0.015), (x, y + px - 0.015)], H(cols[int((v - 0.3) * 2.2) % 4]))
    # pixel heart / star at nose
    for (i, j) in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1)):
        t.poly([(i * px - px / 2, 1.9 + j * px), (i * px + px / 2, 1.9 + j * px), (i * px + px / 2, 1.9 + (j + 1) * px), (i * px - px / 2, 1.9 + (j + 1) * px)], H("#FFFFFF"))
    BT.outline_rim(t, b, H(C["l"]), 0.022, 0.045)
    s.vgrad([(2.7, C["p"]), (-2.7, C["p2"])])
    for k in range(10):
        y = -2.5 + k * 0.5; s.poly([(-0.95, y), (0.95, y), (0.95, y + 0.19), (-0.95, y + 0.19)], H(C["d"], 90))
    s.text(C["name"], 0.0, 0.58, H("#FFFFFF"), spacing=0.05)


def gr_synthwave(t, s, b, C):
    t.vgrad([(2.7, "#1A0B3A"), (0.6, "#3A1068"), (0.0, "#FF4FD8"), (-0.02, "#140828"), (-2.7, "#0A0418")])
    t.circle(0, 0.62, 0.62, H("#FFC23D"))
    for k in range(5):
        y = 0.55 - k * 0.12; t.poly([(-0.95, y), (0.95, y), (0.95, y - 0.035 - k * 0.012), (-0.95, y - 0.035 - k * 0.012)], H("#3A1068"))
    t.poly([(-0.95, 0.0), (0.95, 0.0), (0.95, -2.9), (-0.95, -2.9)], H("#140828"))
    for k in range(9):  # perspective grid
        x = -1.6 + k * 0.4; t.line([(x * 0.12, 0.0), (x, -2.9)], H(C["p"]), 0.025)
    for k in range(9):
        y = -0.08 - 0.06 * k * k * 0.42; t.line([(-0.95, y), (0.95, y)], H(C["p"]), 0.022)
    t.poly([(-0.95, 0.02), (-0.6, 0.35), (-0.3, 0.12), (0.0, 0.42), (0.35, 0.10), (0.65, 0.30), (0.95, 0.02)], H("#2A0E5A"))
    BT.outline_rim(t, b, H("#FF4FD8"), 0.024, 0.045)
    s.vgrad([(2.7, "#FF4FD8"), (0.0, "#7A3FD0"), (-2.7, "#140828")])
    s.text(C["name"], 0.0, 0.58, H(C["p"]), spacing=0.05)


def gr_splash(t, s, b, C):
    rnd = np.random.default_rng(len(C["name"]) * 7 + 1)
    t.vgrad([(2.7, C["l"]), (-2.7, C["l"])])
    for col in (C["p"], C["p2"], C["d"], C["a"]):
        for _ in range(6):
            x, y, r = rnd.uniform(-0.6, 0.6), rnd.uniform(-2.5, 2.5), rnd.uniform(0.18, 0.34)
            pts = [(x + r * (1 + 0.45 * math.sin(5 * a + x * 7)) * math.cos(a), y + r * (1 + 0.45 * math.sin(5 * a + x * 7)) * math.sin(a)) for a in np.linspace(0, 6.28, 20, endpoint=False)]
            t.poly(pts, H(col))
            for _ in range(5):
                a = rnd.uniform(0, 6.28); d = r * rnd.uniform(1.3, 2.0); t.circle(x + d * math.cos(a), y + d * math.sin(a), r * rnd.uniform(0.08, 0.18), H(col))
            t.line([(x, y), (x + rnd.uniform(-0.1, 0.1), y - rnd.uniform(0.4, 0.8))], H(col), 0.06)  # drip
    BT.outline_rim(t, b, H(C["d"]), 0.022, 0.045)
    s.vgrad([(2.7, C["d"]), (-2.7, C["d"])])
    for col in (C["p"], C["a"]):
        for _ in range(4):
            x, y, r = rnd.uniform(-0.5, 0.5), rnd.uniform(-2.4, 2.4), rnd.uniform(0.15, 0.28); s.circle(x, y, r, H(col))
    s.text(C["name"], 0.0, 0.58, H(C["l"]), spacing=0.03)


GT.GR.update({"Tiger": gr_tiger, "Pixel": gr_pixel, "Synthwave": gr_synthwave, "Splash": gr_splash})
GT.WALL.update({"Tiger": "d", "Pixel": "p", "Synthwave": "#FF4FD8", "Splash": "p"})
GT.SCHEME.update(G3.SCHEME3)

if __name__ == "__main__":
    os.makedirs(OUT3, exist_ok=True); os.makedirs(OUTB3, exist_ok=True)
    GT.OUTB = OUTB3
    for it in G3.ITEMS3: GT.palette(it["pal"], os.path.join(OUT3, it["Id"] + "_pal.png"))
    for bid, gs in G3.GRAPHICS3.items():
        for g in gs: print(GT.board_graphic(bid, g))
