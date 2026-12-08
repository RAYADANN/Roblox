# Paint 1024 atlases for boards v3 (fantasy shapes). python3 tools/blender/boards3_textures.py assets/models/boards [Id..]
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boards3_spec as S
import boards_textures as BT
BT.S = S  # Strip/outline_rim use the v3 UV window
Strip, hexc, mix, stars, sparkle, outline_rim, soft_shade = BT.Strip, BT.hexc, BT.mix, BT.stars, BT.sparkle, BT.outline_rim, BT.soft_shade
X = (-1.5, 1.5)


def glow(t, fn, blur):
    lay = Strip(S.TOP_PX[0], S.TOP_PX[1]) if not t.mirror else Strip(S.BASE_PX[0], S.BASE_PX[1], mirror=True)
    fn(lay); lay.im = lay.im.filter(ImageFilter.GaussianBlur(lay.sx(blur))); t.im.alpha_composite(lay.im)


def band(t, y0, y1, col, slope=0.0):
    t.poly([(-1.5, y0 - slope), (1.5, y0 + slope), (1.5, y1 + slope), (-1.5, y1 - slope)], col)


# ------------------------------------------------------------------ Cloud
def g_cloud(t, b):
    t.vgrad([(3, "#3E8FF0"), (0.5, "#5CAAF8"), (-3, "#8FCBFF")])
    rnd = np.random.default_rng(4)
    for k in range(9):  # puffy clouds
        x, y = rnd.uniform(-0.5, 0.5), -2.4 + k * 0.6
        for dx, dy, r in ((0, 0, 0.30), (0.26, -0.05, 0.22), (-0.26, -0.06, 0.22), (0.12, 0.14, 0.2)):
            t.circle(x + dx, y + dy - 0.05, r, hexc("#B8D8F5"))
        for dx, dy, r in ((0, 0, 0.30), (0.26, -0.05, 0.22), (-0.26, -0.06, 0.22), (0.12, 0.14, 0.2)):
            t.circle(x + dx, y + dy, r * 0.94, hexc("#FFFFFF"))
            BT.sparkle(t, 0.3, 1.9, 0.14, hexc("#FFD86B")); BT.sparkle(t, -0.35, -1.2, 0.10, hexc("#FFD86B"))
    t.circle(-0.3, 2.2, 0.08, hexc("#FF9AC8")); t.circle(0.35, -2.1, 0.07, hexc("#FF9AC8"))
    outline_rim(t, b, hexc("#FFFFFF"), 0.05, 0.05)


def b_cloud(s, b):
    s.vgrad([(3, "#FFFFFF"), (-3, "#E8F4FF")])
    for y in (2.0, -2.0): s.circle(0, y, 0.35, hexc("#BFE3FF"))
    s.text("CLOUD 9", 0.0, 0.5, hexc("#5AA8F0"), spacing=0.03)


# ------------------------------------------------------------------ Guitar
def g_guitar(t, b):
    t.vgrad([(3, "#2A1610"), (-3, "#2A1610")])
    # sunburst body (tail)
    glow(t, lambda l: (l.circle(0, -1.75, 1.2, hexc("#E8402E")), l.circle(0, -1.75, 0.80, hexc("#FFB23D")), l.circle(0, -1.75, 0.45, hexc("#FFE08A"))), 0.22)
    t.poly([(-1.5, -0.25), (1.5, -0.25), (1.5, 3.1), (-1.5, 3.1)], hexc("#3A2116"))  # rosewood neck
    for y in np.arange(-0.10, 1.75, 0.20):  # frets
        t.poly([(-0.6, y), (0.6, y), (0.6, y + 0.025), (-0.6, y + 0.025)], hexc("#D8DEE8"))
    for y in (0.40, 0.80, 1.20): t.circle(0, y + 0.1, 0.045, hexc("#F2E6C9"))
    t.poly([(-0.60, 1.75), (0.60, 1.75), (0.70, 2.9), (-0.70, 2.9)], hexc("#1E1E24"))  # headstock
    t.text("ROCK", 2.35, 0.32, hexc("#FFD86B"), spacing=0.02)
    for y in (-1.20, -1.62):  # pickups
        t.poly([(-0.38, y - 0.09), (0.38, y - 0.09), (0.38, y + 0.09), (-0.38, y + 0.09)], hexc("#1E1E24"))
        for x in np.arange(-0.27, 0.3, 0.11): t.circle(x, y, 0.025, hexc("#B7BFCC"))
    t.poly([(-0.30, -2.25), (0.30, -2.25), (0.30, -2.12), (-0.30, -2.12)], hexc("#1E1E24"))  # bridge
    for x in np.arange(-0.25, 0.26, 0.10): t.line([(x, -2.18), (x * 0.9, 2.55)], hexc("#EEF2F8"), 0.012)  # strings
    t.circle(0.55, -2.05, 0.07, hexc("#F2E6C9")); t.circle(0.62, -2.35, 0.07, hexc("#F2E6C9"))
    outline_rim(t, b, hexc("#F2E6C9"), 0.03, 0.04)


def b_guitar(s, b):
    s.vgrad([(3, "#E8402E"), (-3, "#8A1A14")])
    s.circle(0, -1.8, 0.75, hexc("#1E1E24"))
    s.text("ROCKSTAR", 0.4, 0.42, hexc("#FFE08A"), spacing=0.02)


# ------------------------------------------------------------------ Shark
def g_shark(t, b):
    t.vgrad([(3, "#5A94BA"), (0, "#4F86AA"), (-3, "#36607E")])
    rnd = np.random.default_rng(2)
    for _ in range(40): t.circle(rnd.uniform(-0.6, 0.6), rnd.uniform(-2.5, 2.4), rnd.uniform(0.02, 0.05), hexc("#36607E", 150))
    # white belly sides
    for sd in (-1, 1): t.poly([(sd * 1.5, -2.0), (sd * 0.50, -1.7), (sd * 0.48, 1.2), (sd * 0.30, 2.1), (sd * 1.5, 2.3)], hexc("#F2F6FA", 70))
    for sd in (-1, 1):  # gills
        for k in range(3): t.line([(sd * 0.46, 1.25 - k * 0.14), (sd * 0.30, 1.18 - k * 0.14)], hexc("#22384C"), 0.035)
        t.circle(sd * 0.27, 2.05, 0.09, hexc("#F2F6FA")); t.circle(sd * 0.28, 2.06, 0.055, hexc("#1A2733"))  # eyes
    # mouth with teeth across the snout
    mouth = [(-0.42, 1.55), (0, 1.70), (0.42, 1.55), (0.36, 1.48), (0, 1.60), (-0.36, 1.48)]
    t.poly(mouth, hexc("#7A1A24"))
    for k in range(8):
        x = -0.34 + k * 0.097; y = 1.58 + 0.10 * (1 - abs(x) / 0.42)
        t.poly([(x - 0.04, y), (x + 0.04, y), (x, y - 0.10)], hexc("#FFFFFF"))
    outline_rim(t, b, hexc("#22384C"), 0.024, 0.045)


def b_shark(s, b):
    s.vgrad([(3, "#F2F6FA"), (-3, "#DCE6EE")])
    s.text("SHARK BITE", 0.0, 0.36, hexc("#FF5A4E"), spacing=0.02)
    for k in range(6): s.poly([(-0.4 + k * 0.16, 1.7), (-0.32 + k * 0.16, 1.7), (-0.36 + k * 0.16, 1.55)], hexc("#36607E"))


# ------------------------------------------------------------------ Rocket
def g_rocket(t, b):
    t.vgrad([(3, "#F4F7FB"), (-3, "#D9E0EA")])
    t.poly([(-1.5, 1.70), (1.5, 1.70), (1.5, 3.1), (-1.5, 3.1)], hexc("#E8402E"))   # nose cone
    band(t, 1.58, 1.70, hexc("#2A3346"))
    t.poly([(-1.5, -3.1), (1.5, -3.1), (1.5, -1.62), (-1.5, -1.62)], hexc("#E8402E"))  # fin section
    band(t, -1.62, -1.50, hexc("#2A3346"))
    for y in (0.0,):  # porthole
        t.circle(0, 0.0, 0.27, hexc("#5C6475")); t.circle(0, 0.0, 0.20, hexc("#8FD8FF")); t.circle(-0.06, 0.06, 0.06, hexc("#FFFFFF", 200))
    for y in np.arange(-1.3, 1.5, 0.25):  # rivets
        for sd in (-1, 1): t.circle(sd * 0.48, y, 0.022, hexc("#9AA4B2"))
    for sd in (-1, 1): t.poly([(sd * 0.62, -1.62), (sd * 1.05, -2.85), (sd * 0.45, -2.62)], hexc("#B3161E"))
    outline_rim(t, b, hexc("#2A3346"), 0.024, 0.045)


def b_rocket(s, b):
    s.vgrad([(3, "#2A3346"), (-3, "#1B2230")])
    s.text("ROCKET", 0.0, 0.55, hexc("#FFC23D"), spacing=0.04)
    for k in range(5): s.poly([(-0.6, -2.0 - k * 0.12), (0.6, -2.0 - k * 0.12), (0.6, -2.06 - k * 0.12), (-0.6, -2.06 - k * 0.12)], hexc("#FF8A1F", 230 - k * 35))


# ------------------------------------------------------------------ Crystal
def g_crystal(t, b):
    t.vgrad([(3, "#C98CFF"), (0, "#8C4BE8"), (-3, "#4A1E8C")])
    rnd = np.random.default_rng(11)
    cols = ["#F0DCFF", "#C98CFF", "#B05CFF", "#8C4BE8", "#5A28A8", "#FF6AD5"]
    for _ in range(70):  # facet shards
        x, y = rnd.uniform(-0.8, 0.8), rnd.uniform(-3.0, 3.0); r = rnd.uniform(0.12, 0.32); a = rnd.uniform(0, 6.28)
        t.poly([(x + r * math.cos(a + k * 2.1), y + r * math.sin(a + k * 2.1) * 1.4) for k in range(3)], hexc(cols[int(rnd.integers(0, 6))], 120))
    glow(t, lambda l: l.line([(0, -2.7), (0.4, -1.7), (0.3, -0.1), (0.4, 1.5), (0, 2.7), (-0.4, 1.5), (-0.3, -0.1), (-0.4, -1.7), (0, -2.7)], hexc("#FF6AD5", 200), 0.14), 0.06)
    for (x, y, r) in ((0.25, 2.1, 0.12), (-0.3, 0.6, 0.09), (0.2, -1.4, 0.1), (-0.2, -2.3, 0.08)): sparkle(t, x, y, r, hexc("#FFFFFF"))
    outline_rim(t, b, hexc("#F0DCFF"), 0.022, 0.04)


def b_crystal(s, b):
    s.vgrad([(3, "#5A28A8"), (-3, "#2C1450")])
    for y in (2.1, -2.1): s.poly([(0, y + 0.35), (0.25, y), (0, y - 0.35), (-0.25, y)], hexc("#FF6AD5"))
    s.text("AMETHYST", 0.0, 0.40, hexc("#F0DCFF"), spacing=0.02)


# ------------------------------------------------------------------ Katana
def g_katana(t, b):
    t.vgrad([(3, "#E3E8EF"), (0, "#B4BDCB"), (-3, "#8E97A8")])
    # blade bevel (shinogi): darker spine side + light edge
    t.poly([(-1.5, -1.44), (-0.18, -1.44), (-0.18, 2.10), (-0.40, 2.50), (-1.5, 2.6)], hexc("#5E6878", 220))
    glow(t, lambda l: l.line([(0.40 + 0.05 * math.sin(y * 9), y) for y in np.arange(-1.30, 2.0, 0.04)], hexc("#FFFFFF", 230), 0.16), 0.05)
    t.line([(-0.18, -1.44), (-0.18, 2.1), (0.10, 2.62)], hexc("#6A7384"), 0.02)
    # guard (tsuba) and handle (tsuka) with diamond wrap
    t.poly([(-1.5, -1.80), (1.5, -1.80), (1.5, -1.44), (-1.5, -1.44)], hexc("#D8B04A"))
    t.poly([(-1.5, -3.1), (1.5, -3.1), (1.5, -1.80), (-1.5, -1.80)], hexc("#14141A"))
    for k, y in enumerate(np.arange(-2.62, -1.80, 0.20)):
        t.poly([(0, y), (0.38, y + 0.10), (0, y + 0.20), (-0.38, y + 0.10)], hexc("#D21F3C"))
        t.poly([(0, y + 0.05), (0.18, y + 0.10), (0, y + 0.15), (-0.18, y + 0.10)], hexc("#14141A"))
    t.poly([(-1.5, -3.1), (1.5, -3.1), (1.5, -2.62), (-1.5, -2.62)], hexc("#D8B04A"))  # pommel
    t.text("KATANA", 0.0, 0.22, hexc("#2A2A36"), spacing=0.05)
    outline_rim(t, b, hexc("#6A7384"), 0.018, 0.035)


def b_katana(s, b):
    s.vgrad([(3, "#1E1E28"), (-3, "#0E0E14")])
    s.circle(0, 1.6, 0.42, hexc("#D21F3C"))
    s.text("刀" if False else "KATANA", -0.4, 0.45, hexc("#F2F4F8"), spacing=0.04)


# ------------------------------------------------------------------ Ice Blade
def g_iceblade(t, b):
    t.vgrad([(3, "#E6FBFF"), (0, "#7FE6FF"), (-3, "#2E8FD8")])
    rnd = np.random.default_rng(5)
    for _ in range(55):
        x, y = rnd.uniform(-0.8, 0.8), rnd.uniform(-3.0, 3.0); r = rnd.uniform(0.10, 0.30)
        t.poly([(x, y + r * 1.6), (x + r * 0.5, y), (x, y - r * 1.6), (x - r * 0.5, y)], hexc(["#FFFFFF", "#BFF4FF", "#5CC8F5", "#2E8FD8"][int(rnd.integers(0, 4))], 110))
    glow(t, lambda l: l.line([(0, -2.6), (0, 2.6)], hexc("#5CF2FF", 230), 0.30), 0.10)
    outline_rim(t, b, hexc("#173A66"), 0.022, 0.04)


def b_iceblade(s, b):
    s.vgrad([(3, "#2E8FD8"), (-3, "#173A66")])
    s.text("ICE BLADE", 0.0, 0.40, hexc("#E6FBFF"), spacing=0.03)


# ------------------------------------------------------------------ Hover
def g_hover(t, b):
    t.vgrad([(3, "#2E2E44"), (-3, "#1E1E2E")])
    for k, y in enumerate((2.15, -2.15)):  # chevron racing panels
        t.poly([(-1.5, y - 0.35), (1.5, y - 0.35), (1.5, y + 0.35), (-1.5, y + 0.35)], hexc("#3A3A55"))
        for j in range(3):
            yy = y + (0.18 - j * 0.18) * (1 if y > 0 else -1)
            t.line([(-0.45, yy - 0.15 * (1 if y > 0 else -1)), (0, yy), (0.45, yy - 0.15 * (1 if y > 0 else -1))], hexc("#FFD84F"), 0.06)
    t.poly([(-0.60, -1.25), (0.60, -1.25), (0.60, 1.25), (-0.60, 1.25)], hexc("#26263A"))
    for y in np.arange(-1.15, 1.2, 0.115): t.line([(-0.55, y), (0.55, y)], hexc("#33334C"), 0.03)  # grip texture
    t.text("HOVER", 0.0, 0.26, hexc("#5CF2FF"), spacing=0.05)
    glow(t, lambda l: l.line(S.inset_outline(S.outline(b), 0.07) + [S.inset_outline(S.outline(b), 0.07)[0]], hexc("#FF4FA3", 220), 0.14), 0.05)


def b_hover(s, b):
    s.vgrad([(3, "#FF4FA3"), (0, "#7A3FD0"), (-3, "#2E2E44")])
    s.text("HOVERBOARD", 0.0, 0.34, hexc("#FFFFFF"), spacing=0.02)


# ------------------------------------------------------------------ Lava Wing
def g_lavawing(t, b):
    t.vgrad([(3, "#24171A"), (-3, "#100A0C")])
    rnd = np.random.default_rng(8)
    for _ in range(60):  # basalt plates
        x, y = rnd.uniform(-1.4, 1.4), rnd.uniform(-3, 3); r = rnd.uniform(0.12, 0.28)
        t.poly([(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, 6.28, 6, endpoint=False) + rnd.uniform(0, 1)], hexc(["#1C1214", "#2A1A1A", "#33201C"][int(rnd.integers(0, 3))]))
    def cracks(l):
        for pts, w, _ in S.strokes("LavaWing"):
            l.line(pts, hexc("#FF5A1F", 255), w * 6.0)
    glow(t, cracks, 0.10)
    for pts, w, _ in S.strokes("LavaWing"): t.line(pts, hexc("#FFC23D"), w * 1.6)
    glow(t, lambda l: l.line(S.outline(b) + [S.outline(b)[0]], hexc("#FF5A1F", 200), 0.10), 0.06)
    outline_rim(t, b, hexc("#FFB23D"), 0.018, 0.03)


def b_lavawing(s, b):
    s.vgrad([(3, "#FF7A1F"), (0, "#B3161E"), (-3, "#1A1012")])
    s.text("LAVA WING", 0.5, 0.40, hexc("#FFE08A"), spacing=0.02)


# ------------------------------------------------------------------ Dragon
def g_dragon(t, b):
    t.vgrad([(3, "#14946E"), (0, "#0E6E52"), (-3, "#0A3A2C")])
    for j, y in enumerate(np.arange(-2.9, 1.7, 0.18)):  # scales
        off = 0.11 if j % 2 else 0.0
        for x in np.arange(-0.95 + off, 0.96, 0.22):
            t.poly([(x - 0.11, y + 0.1), (x + 0.11, y + 0.1), (x + 0.08, y - 0.02), (x, y - 0.08), (x - 0.08, y - 0.02)], hexc("#14946E" if (j + int(x * 10)) % 3 else "#0A5A42"))
    t.poly([(-0.10, -2.7), (0.10, -2.7), (0.10, 1.7), (-0.10, 1.7)], hexc("#E8C25A"))   # gold spine
    for y in np.arange(-2.5, 1.7, 0.3): t.poly([(-0.16, y), (0.16, y), (0, y + 0.20)], hexc("#F2D27A"))
    # head: snout, nostrils, brow
    t.poly([(-0.62, 1.70), (0.62, 1.70), (0.50, 2.40), (0.30, 2.80), (0, 2.95), (-0.30, 2.80), (-0.50, 2.40)], hexc("#0E6E52"))
    for sd in (-1, 1):
        t.poly([(sd * 0.08, 2.32), (sd * 0.42, 2.12), (sd * 0.40, 2.26), (sd * 0.12, 2.40)], hexc("#0A3A2C"))
        t.circle(sd * 0.11, 2.72, 0.035, hexc("#0A3A2C"))
    glow(t, lambda l: [l.line([(sd * 0.16, 2.28), (sd * 0.30, 2.18)], hexc("#7CFF6A", 230), 0.14) for sd in (-1, 1)], 0.04)
    outline_rim(t, b, hexc("#E8C25A"), 0.026, 0.04)


def b_dragon(s, b):
    s.vgrad([(3, "#E8C25A"), (-3, "#8A6A1E")])
    for y in np.arange(-2.6, 2.4, 0.22): s.line([(-0.6, y), (0, y + 0.12), (0.6, y)], hexc("#B08A2E"), 0.03)
    s.text("DRAGON", 0.0, 0.60, hexc("#0A3A2C"), spacing=0.04)


PAINT = {"Cloud": (g_cloud, b_cloud), "Guitar": (g_guitar, b_guitar), "Shark": (g_shark, b_shark), "Rocket": (g_rocket, b_rocket),
         "Crystal": (g_crystal, b_crystal), "Katana": (g_katana, b_katana), "IceBlade": (g_iceblade, b_iceblade),
         "Hover": (g_hover, b_hover), "LavaWing": (g_lavawing, b_lavawing), "Dragon": (g_dragon, b_dragon)}


def build(bid, out_dir):
    BT.S = S; BT.PAINT = PAINT
    S.COL = S.COL  # swatches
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
    out = sys.argv[1]; ids = sys.argv[2:] or [b["Id"] for b in S.BOARDS]
    for bid in ids: print(build(bid, out))
