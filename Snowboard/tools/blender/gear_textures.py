# Gear palette atlases (256px, 4x4 gradient cells) + 12 board graphics (6 per starter board, 1024 atlas like boards).
# Run: python3 tools/blender/gear_textures.py   (writes assets/models/gear/*_pal.png and assets/models/gear/boardparts/*.png)
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gear_spec as G
import boards_spec as S
import boards_textures as BT
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "assets", "models", "gear"); OUTB = os.path.join(OUT, "boardparts")


def rgb(h): h = h.lstrip("#"); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def palette(pal, path):
    n = G.CELLS; cs = G.ATLAS // n
    im = np.zeros((G.ATLAS, G.ATLAS, 3), np.float32) + 128
    for k, (name, stops) in enumerate(pal.items()):
        r, c = divmod(k, n)
        cols = [rgb(s) for s in stops]
        for j in range(cs):
            t = j / (cs - 1); x = t * (len(cols) - 1); i0 = min(int(x), len(cols) - 2) if len(cols) > 1 else 0
            col = cols[0] if len(cols) == 1 else cols[i0] + (cols[i0 + 1] - cols[i0]) * (x - i0)
            if name == "lens":  # mirror glint band
                g = math.exp(-((t - 0.28) / 0.05) ** 2) * 0.55
                col = col + (255 - col) * g
            im[r * cs + j, c * cs:(c + 1) * cs] = col
    Image.fromarray(im.clip(0, 255).astype(np.uint8), "RGB").save(path)


# ---------------------------------------------------------------- board graphics
SCHEME = {"Rookie": dict(p="#2E8CFF", p2="#1C5FD0", d="#1E2A44", l="#FFFFFF", l2="#E9EEF5", a="#FF4F7B", name="ROOKIE"),
          "Pine": dict(p="#2C7A4B", p2="#1F5E3B", d="#1A2E22", l="#F3E8CC", l2="#E2D2AC", a="#FF8A2B", name="PINE")}
H = BT.hexc


def gr_stripes(t, s, b, C):
    t.vgrad([(2.7, C["l"]), (-2.7, C["l2"])])
    for k, col in enumerate((C["p"], C["d"], C["a"])):
        y0 = 0.55 - k * 0.48
        t.poly([(-0.9, y0 - 0.5), (0.9, y0 + 0.1), (0.9, y0 + 0.36), (-0.9, y0 - 0.24)], H(col))
    BT.outline_rim(t, b, H(C["d"]), 0.022, 0.045)
    s.vgrad([(2.7, C["p"]), (-2.7, C["p2"])])
    for k in range(3):
        y0 = 1.7 - k * 0.22; s.poly([(-0.9, y0), (0.9, y0 + 0.35), (0.9, y0 + 0.45), (-0.9, y0 + 0.10)], H(C["l"]))
    s.text(C["name"], -0.3, 0.6, H(C["l"]), spacing=0.03)


def gr_camo(t, s, b, C):
    rnd = np.random.default_rng(7 if C["name"] == "ROOKIE" else 11)
    def camo(st, base, tones):
        st.vgrad([(2.7, base), (-2.7, base)])
        for col in tones:
            for _ in range(26):
                x, y, r = rnd.uniform(-0.8, 0.8), rnd.uniform(-2.7, 2.7), rnd.uniform(0.12, 0.28)
                pts = [(x + r * (1 + 0.35 * math.sin(3 * a + x * 9)) * math.cos(a), y + r * 1.6 * (1 + 0.3 * math.cos(2 * a + y)) * math.sin(a))
                       for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)]
                st.poly(pts, H(col))
    camo(t, C["p"], (C["p2"], C["d"], C["l2"]))
    BT.outline_rim(t, b, H(C["d"]), 0.022, 0.045)
    camo(s, C["d"], (C["p2"], C["p"]))
    s.text(C["name"], 0.0, 0.62, H(C["l"]), spacing=0.03)


def flames(st, cols, y0, dirn=1, n=7, k0=1.0):
    for k, col in enumerate(cols):
        sc = 1.0 - k * 0.28; pts = [(-0.95, y0)]
        for i in range(n):
            x0 = -0.95 + 1.9 * i / n; x1 = -0.95 + 1.9 * (i + 0.5) / n
            h = (1.2 + 0.7 * math.sin(i * 2.1)) * sc * k0
            pts += [(x0, y0 + dirn * 0.3 * sc), (x1 + 0.08, y0 + dirn * h)]
        pts += [(0.95, y0 + dirn * 0.3 * sc), (0.95, y0)]
        st.poly(pts, H(col))


def gr_flames(t, s, b, C):
    t.vgrad([(2.7, C["d"]), (-0.5, C["p2"]), (-2.7, "#2A0A10")])
    flames(t, ("#C2121E", "#FF6A1F", "#FFC23D", "#FFF1B8"), -2.8, 1, 8, 1.75)
    flames(t, ("#FF6A1F", "#FFC23D"), 2.8, -1, 6, 0.55)
    BT.outline_rim(t, b, H("#FF6A1F"), 0.022, 0.045)
    s.vgrad([(2.7, "#FFC23D"), (0.0, "#FF6A1F"), (-2.7, "#C2121E")])
    flames(s, (C["d"],), 2.8, -1)
    s.text(C["name"], -0.6, 0.62, H(C["l"]), spacing=0.03)


def checker(st, y0, y1, c1, c2, n=6):
    w = 1.9 / n; rows = int(abs(y1 - y0) / w) + 1
    for r in range(rows):
        for i in range(n):
            if (i + r) % 2: continue
            x = -0.95 + i * w; y = y0 + r * w * (1 if y1 > y0 else -1)
            st.poly([(x, y), (x + w, y), (x + w, y + w), (x, y + w)], H(c1))


def gr_checker(t, s, b, C):
    t.vgrad([(2.7, C["l"]), (-2.7, C["l2"])])
    for y0, y1 in ((1.3, 2.9), (-2.9, -1.3)):
        t.poly([(-0.95, y0), (0.95, y0), (0.95, y1), (-0.95, y1)], H(C["d"]))
        checker(t, y0, y1, C["l"], C["d"])
    t.poly([(-0.95, -0.12), (0.95, -0.12), (0.95, 0.12), (-0.95, 0.12)], H(C["p"]))
    BT.outline_rim(t, b, H(C["d"]), 0.022, 0.045)
    s.vgrad([(2.7, C["d"]), (-2.7, C["d"])]); checker(s, -2.9, 2.9, C["p"], C["d"])
    s.poly([(-0.95, -0.5), (0.95, -0.5), (0.95, 0.5), (-0.95, 0.5)], H(C["d"]))
    s.text(C["name"], 0.0, 0.58, H(C["l"]), spacing=0.03)


def gr_galaxy(t, s, b, C):
    t.vgrad([(2.7, "#2A1478"), (0.5, "#4A2CB8"), (-2.7, "#0E0B30")])
    BT.stars(t, 70, H("#FFFFFF", 220), 3, 0.024)
    if C["name"] == "PINE":   # northern lights over a dark forest
        for k, col in enumerate(("#5CFFC8", "#3FE0C0", "#7A4CFF")):
            t.line([(-0.9 + 0.12 * k, 2.4 - 0.5 * k), (-0.2, 1.4 - 0.4 * k), (0.4, 1.8 - 0.4 * k), (0.95, 0.6 - 0.4 * k)], H(col, 200), 0.10)
        for k in range(7): BT.tree(t, -0.75 + 0.25 * k, -2.55, 0.55 + 0.15 * (k % 3), H("#0E2A1C"))
    else:
        t.circle(0.1, 1.2, 0.34, H(C["p"])); t.circle(0.0, 1.27, 0.30, H(C["l"], 60))
        t.line([(-0.6, 1.0), (0.8, 1.45)], H("#FFD15C"), 0.05)
    for k in range(4): BT.sparkle(t, -0.35 + k * 0.25, -1.4 + k * 0.6, 0.09, H("#FFFFFF"))
    BT.outline_rim(t, b, H(C["p"]), 0.022, 0.045)
    s.vgrad([(2.7, C["p"]), (0.2, "#6A4CFF"), (-2.7, "#1E1660")])
    BT.stars(s, 50, H("#FFFFFF", 200), 5, 0.02)
    s.text(C["name"], 0.0, 0.62, H("#FFFFFF"), spacing=0.05)


def gr_retro(t, s, b, C):
    t.vgrad([(2.7, "#FFD45C"), (0.0, "#FF7A3D"), (-2.7, "#7A3FB8")])
    t.circle(0.0, 0.9, 0.55, H("#FFF1B8"))
    for k in range(5):
        y = 0.75 - k * 0.16; t.poly([(-0.95, y), (0.95, y), (0.95, y - 0.05 - k * 0.012), (-0.95, y - 0.05 - k * 0.012)], H("#FF7A3D"))
    t.poly([(-0.95, -2.9), (-0.95, -0.2), (-0.4, 0.25), (0.05, -0.3), (0.5, 0.1), (0.95, -0.4), (0.95, -2.9)], H(C["p2"]))
    t.poly([(-0.95, -2.9), (-0.95, -0.9), (-0.2, -0.45), (0.95, -1.1), (0.95, -2.9)], H(C["d"]))
    BT.outline_rim(t, b, H(C["d"]), 0.022, 0.045)
    s.vgrad([(2.7, "#7A3FB8"), (-2.7, "#2A123F")])
    for k, col in enumerate(("#FFD45C", "#FF7A3D", "#E8457A", C["p"])):
        y = 1.6 - k * 0.2; s.poly([(-0.95, y), (0.95, y), (0.95, y - 0.12), (-0.95, y - 0.12)], H(col))
    s.text(C["name"], -0.5, 0.62, H("#FFF1B8"), spacing=0.03)


GR = {"Stripes": gr_stripes, "Camo": gr_camo, "Flames": gr_flames, "Checker": gr_checker, "Galaxy": gr_galaxy, "Retro": gr_retro}
WALL = {"Stripes": "p", "Camo": "d", "Flames": "#FF6A1F", "Checker": "d", "Galaxy": "#6A4CFF", "Retro": "#FF7A3D"}


def board_graphic(bid, g):
    b = S.BY_ID[bid]; C = SCHEME[bid]
    A = BT.A; atlas = Image.new("RGBA", (A, A), BT.hexc("#808080"))
    t = BT.Strip(*S.TOP_PX); s = BT.Strip(*S.BASE_PX, mirror=True)
    GR[g](t, s, b, C); BT.soft_shade(t, 0.12); BT.soft_shade(s, 0.08)
    atlas.alpha_composite(t.im, (S.TOP_PX[0] * BT.SS, 0)); atlas.alpha_composite(s.im, (S.BASE_PX[0] * BT.SS, 0))
    sw = dict(S.COL[bid]); w = WALL[g]; sw["wall"] = C[w] if w in C else w; sw["fin"] = sw["wall"]
    sw["rim"] = C["l"] if g in ("Stripes", "Checker") else (C["d"] if g != "Galaxy" else "#2A1478")
    d = ImageDraw.Draw(atlas); cw = (S.SW_PX[1] - S.SW_PX[0]) * BT.SS // S.SWATCH_COLS; ch = A // S.SWATCH_ROWS
    for name, i in S.SW.items():
        r, c = divmod(i, S.SWATCH_COLS); x0 = S.SW_PX[0] * BT.SS + c * cw; y0 = r * ch; col = BT.hexc(sw[name])
        for j in range(ch):
            f = 1.08 - 0.16 * j / ch
            d.line([(x0, y0 + j), (x0 + cw - 1, y0 + j)], fill=tuple(min(255, int(v * f)) for v in col[:3]) + (255,))
    p = os.path.join(OUTB, "Deck_%s_%s.png" % (bid, g))
    atlas.convert("RGB").resize((S.ATLAS, S.ATLAS), Image.LANCZOS).save(p); return p


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); os.makedirs(OUTB, exist_ok=True)
    for it in G.ITEMS: palette(it["pal"], os.path.join(OUT, it["Id"] + "_pal.png"))
    for bd in G.BINDINGS: palette(bd["pal"], os.path.join(OUTB, bd["Id"] + "_pal.png"))
    for bid in G.STARTER_BOARDS:
        for g in G.GRAPHICS: print(board_graphic(bid, g))
