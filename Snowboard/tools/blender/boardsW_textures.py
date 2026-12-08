# Paint 1024 atlases for the Weekly boards. python3 tools/blender/boardsW_textures.py assets/models/boardsW [Id..]
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boardsW_spec as S
import boards_textures as BT
BT.S = S
import boards4_textures as T4
T4.S = S
Strip, hexc, mix, stars, sparkle, outline_rim, soft_shade = BT.Strip, BT.hexc, BT.mix, BT.stars, BT.sparkle, BT.outline_rim, BT.soft_shade
glow, neon_glow, nebula, emblem_ring = T4.glow, T4.neon_glow, T4.nebula, T4.emblem_ring


# ------------------------------------------------------------------ Polar Light (WeeklyAurora, Epic)
def g_aurora(t, b):
    t.vgrad([(3, "#14466A"), (0.8, "#0F3152"), (-1.6, "#0B2440"), (-3, "#081A2E")])
    # aurora curtains: vertical streaks + bright wavy lower edges, green -> teal -> violet
    def curtains(l):
        for k, (col, ph, y0) in enumerate([("#2EF0A0", 0.0, 0.9), ("#36D8FF", 1.7, 0.0), ("#B07CFF", 3.1, -0.9), ("#2EF0A0", 4.4, -1.8)]):
            base = [(x, y0 + 0.30 * math.sin(x * 3.2 + ph)) for x in np.arange(-1.5, 1.55, 0.03)]
            for x, y in base[::2]:
                l.line([(x, y), (x + 0.02, y + 0.60 + 0.25 * math.sin(x * 7 + ph))], hexc(col, 150), 0.05)
            l.line(base, hexc(col, 255), 0.20)
    glow(t, curtains, 0.035)
    def cores(l):
        for col, ph, y0 in [("#C8FFE8", 0.0, 0.9), ("#C8F4FF", 1.7, 0.0), ("#E8D8FF", 3.1, -0.9), ("#C8FFE8", 4.4, -1.8)]:
            l.line([(x, y0 + 0.30 * math.sin(x * 3.2 + ph)) for x in np.arange(-1.5, 1.55, 0.03)], hexc(col, 255), 0.05)
    glow(t, cores, 0.012)
    stars(t, 120, hexc("#E8FBFF", 220), 31, 0.022, area=(-1.2, 1.2, -3.0, 3.0))
    for (x, y, r) in ((0.30, 1.85, 0.10), (-0.35, 0.45, 0.07), (0.38, -0.70, 0.08)): sparkle(t, x, y, r, hexc("#FFFFFF"))
    # snowy ridge at the tail with pines
    ridge = [(-1.5, -2.10), (-0.95, -2.35), (-0.55, -1.95), (-0.20, -2.30), (0.15, -1.85), (0.55, -2.25), (0.95, -2.00), (1.5, -2.30), (1.5, -3.2), (-1.5, -3.2)]
    t.poly(ridge, hexc("#0A1626"))
    caps = [[(-0.75, -2.14), (-0.55, -1.95), (-0.38, -2.12), (-0.52, -2.06)], [(-0.05, -2.06), (0.15, -1.85), (0.35, -2.05), (0.18, -1.99)],
            [(0.78, -2.09), (0.95, -2.00), (1.15, -2.10), (0.96, -2.06)]]
    for c in caps: t.poly(c, hexc("#DDF6FF"))
    for x in np.arange(-0.62, 0.66, 0.16):
        h = 0.20 + 0.08 * math.sin(x * 9); y = -2.62 + 0.05 * math.cos(x * 5)
        t.poly([(x, y + h), (x + 0.07, y), (x - 0.07, y)], hexc("#050C16"))
    neon_glow(t, "WeeklyAurora")
    t.text("POLAR LIGHT", 0.0, 0.22, hexc("#DDF6FF"), spacing=0.05)
    outline_rim(t, b, hexc("#7DFFD8"), 0.02, 0.035)


def b_aurora(s, b):
    s.vgrad([(3, "#2EF0A0"), (1.0, "#36D8FF"), (-1.0, "#7A5CFF"), (-3, "#1A0E4A")])
    stars(s, 60, hexc("#FFFFFF", 200), 12, 0.022, area=(-1.2, 1.2, -3.0, 3.0))
    # snowflake emblem
    for k in range(6):
        a = math.pi / 6 + k * math.pi / 3; c, sn = math.cos(a), math.sin(a)
        s.line([(0, 1.55), (0.55 * c, 1.55 + 0.55 * sn)], hexc("#FFFFFF"), 0.05)
        for d in (0.30, 0.42):
            px, py = d * c, 1.55 + d * sn
            for da in (-0.7, 0.7):
                s.line([(px, py), (px + 0.14 * math.cos(a + da), py + 0.14 * math.sin(a + da))], hexc("#FFFFFF"), 0.035)
    s.circle(0, 1.55, 0.08, hexc("#FFFFFF"))
    s.text("POLAR LIGHT", -0.6, 0.38, hexc("#071A2E"), spacing=0.02)


# ------------------------------------------------------------------ Candy Rush (WeeklyCandy, Epic)
def swirl(t, cx, cy, r, c1, c2, n=6):
    t.circle(cx, cy, r, hexc(c2))
    for k in range(n):
        a0 = 2 * math.pi * k / n
        pts = [(cx, cy)]
        for i in range(25):
            u = i / 24; a = a0 + u * 2.6; rr = r * u
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        for i in range(24, -1, -1):
            u = i / 24; a = a0 + u * 2.6 + math.pi / n * (0.4 + 0.6 * u); rr = r * u
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        t.poly(pts, hexc(c1))
    t.circle(cx, cy, r * 0.16, hexc("#FFFFFF"))
    emblem_ring(t, cx, cy, r * 0.97, hexc("#FFFFFF"), 0.03)


def g_candy(t, b):
    t.vgrad([(3, "#FFE3F1"), (-3, "#FFD0E8")])
    # diagonal candy-cane stripes on the body
    for k in range(-14, 15):
        x0 = k * 0.30
        t.poly([(x0 - 1.6, -2.4), (x0 - 1.45, -2.4), (x0 + 1.45, 2.4), (x0 + 1.3, 2.4)], hexc("#FF2E7E") if k % 2 else hexc("#FFFFFF"))
        t.poly([(x0 - 1.45, -2.4), (x0 - 1.38, -2.4), (x0 + 1.52, 2.4), (x0 + 1.45, 2.4)], hexc("#FF8FC0"))
    # wrappers (cellophane): pastel with white folds
    for sg in (1, -1):
        wrap = [(-1.5, sg * 2.26), (1.5, sg * 2.26), (1.5, sg * 3.2), (-1.5, sg * 3.2)]
        t.poly(wrap, hexc("#FF9AD5"))
        for x in np.arange(-0.80, 0.85, 0.16):
            t.line([(x * 0.35, sg * 2.30), (x, sg * 3.0)], hexc("#FFFFFF", 150), 0.03)
            t.line([(x * 0.35 + 0.05, sg * 2.30), (x + 0.07, sg * 3.0)], hexc("#E0569E", 120), 0.02)
        t.poly([(-1.5, sg * 2.22), (1.5, sg * 2.22), (1.5, sg * 2.34), (-1.5, sg * 2.34)], hexc("#FF4FA0"))
    # multicolour sugar sprinkles (texture) - the glowing ones are Neon2
    rnd = np.random.default_rng(4); cols = ["#FF3B5C", "#FFD23B", "#3BE07A", "#4FB8FF", "#B07CFF", "#FFFFFF"]
    for _ in range(90):
        x, y = rnd.uniform(-0.62, 0.62), rnd.uniform(-2.1, 2.1)
        if abs(x) < 0.2 and -1.2 < y < 1.75: continue
        a = rnd.uniform(0, math.pi); d = 0.045
        t.line([(x - d * math.cos(a), y - d * math.sin(a)), (x + d * math.cos(a), y + d * math.sin(a))], hexc(cols[int(rnd.integers(0, 6))]), 0.028)
    for k, (cx, cy, r) in S.MINTS.items(): swirl(t, cx, cy, r, "#FF2E63", "#FFFFFF")
    def rails(l):  # pink halo under the rail neon only (sprinkle neon has no halo: it washed the stripes)
        for pts, w, closed in S.strokes("WeeklyCandy", "Neon"): l.line(pts, hexc(S.NEON["WeeklyCandy"], 190), w * 4.5)
    glow(t, rails, 0.07)
    band = [(-0.17, -1.18), (0.17, -1.18), (0.19, 1.62), (0, 1.70), (-0.19, 1.62)]
    t.poly([(x * 1.25, y + (0.05 if y > 0 else -0.05)) for x, y in band], hexc("#FFFFFF"))
    t.poly(band, hexc("#FF2E7E"))
    t.text("CANDY RUSH", 0.26, 0.30, hexc("#FFFFFF"), spacing=0.05)
    outline_rim(t, b, hexc("#FFFFFF"), 0.024, 0.035)


def b_candy(s, b):
    s.vgrad([(3, "#6BFFE1"), (0, "#FFB3D6"), (-3, "#FF5FA8")])
    swirl(s, 0, 1.55, 0.55, "#FF2E63", "#FFFFFF", 8)
    rnd = np.random.default_rng(9); cols = ["#FF3B5C", "#FFD23B", "#3BE07A", "#4FB8FF", "#FFFFFF"]
    for _ in range(70):
        x, y = rnd.uniform(-0.62, 0.62), rnd.uniform(-2.6, 0.8); a = rnd.uniform(0, math.pi); d = 0.05
        s.line([(x - d * math.cos(a), y - d * math.sin(a)), (x + d * math.cos(a), y + d * math.sin(a))], hexc(cols[int(rnd.integers(0, 5))]), 0.03)
    s.text("CANDY RUSH", -0.7, 0.40, hexc("#FFFFFF"), spacing=0.02)


# ------------------------------------------------------------------ Tiger Claw (WeeklyTiger, Legendary)
def stripe(t, sd, y, L, w, col, bend=0.0):
    """tapered tiger stripe from the rail inward"""
    pts_top, pts_bot = [], []
    for i in range(13):
        u = i / 12; x = sd * (0.80 - (0.38 + L) * u); yy = y + bend * u * u + 0.04 * math.sin(u * 6)
        hw = w * (1 - u) ** 0.8 + 0.004
        pts_top.append((x, yy + hw)); pts_bot.append((x, yy - hw))
    t.poly(pts_top + pts_bot[::-1], col)


def g_tiger(t, b):
    t.vgrad([(3, "#FF9A2E"), (0.5, "#FF7A1A"), (-3, "#D9480B")])
    # white belly band down the centre (soft)
    def belly(l): l.poly([(-0.20, -2.2), (0.20, -2.2), (0.30, 1.6), (-0.30, 1.6)], hexc("#FFE2B8", 120))
    glow(t, belly, 0.10)
    blk = hexc("#1A0E08")
    for k, y in enumerate(np.arange(-2.45, 1.75, 0.34)):
        L = 0.10 + 0.22 * ((k * 37) % 5) / 4; bend = (0.10 if k % 2 else -0.08)
        stripe(t, 1, y, L, 0.07 + 0.02 * (k % 2), blk, bend); stripe(t, -1, y + 0.12, L * 0.9, 0.07, blk, -bend)
    # head: muzzle, cheeks, eyes, nose, forehead marks
    for sd in (-1, 1):
        t.poly([(sd * 0.02, 2.55), (sd * 0.46, 2.40), (sd * 0.58, 2.05), (sd * 0.30, 1.90), (sd * 0.02, 2.12)], hexc("#FFF4E6"))
        t.circle(sd * 0.26, 2.22, 0.12, blk); t.circle(sd * 0.26, 2.22, 0.09, hexc("#FFD23B"))
        t.poly([(sd * 0.24, 2.30), (sd * 0.28, 2.30), (sd * 0.28, 2.14), (sd * 0.24, 2.14)], blk)
        for k in range(3):  # whiskers
            t.line([(sd * 0.22, 2.62 - k * 0.05), (sd * (0.62 + 0.02 * k), 2.68 - k * 0.10)], hexc("#1A0E08", 200), 0.012)
    t.poly([(-0.10, 2.80), (0.10, 2.80), (0, 2.68)], hexc("#FF8FA0"))
    for k in range(3):
        y = 2.48 + k * 0.10; t.poly([(-0.06 + k * 0.01, y), (0.06 - k * 0.01, y), (0, y + 0.07)], blk)
    # claw tears: dark torn grooves under the glowing slashes
    for pts, w in S.slashes():
        t.line(pts, hexc("#3A0E04"), 0.13)
        def g(l, pts=pts):
            l.line(pts, hexc("#FF5A1F", 220), 0.30)
        glow(t, g, 0.08)
        t.line(pts, hexc("#FFD23B"), 0.05)
    neon_glow(t, "WeeklyTiger")
    t.text("TIGER CLAW", -1.30, 0.26, hexc("#1A0E08"), spacing=0.05)
    outline_rim(t, b, hexc("#1A0E08"), 0.03, 0.035)


def b_tiger(s, b):
    s.vgrad([(3, "#1A0E08"), (-3, "#2A1A10")])
    for k, y in enumerate(np.arange(-2.6, 2.7, 0.42)):
        stripe(s, 1, y, 0.15 + 0.15 * (k % 3) / 2, 0.08, hexc("#FF7A1A"), 0.1 if k % 2 else -0.1)
        stripe(s, -1, y + 0.15, 0.12 + 0.15 * ((k + 1) % 3) / 2, 0.08, hexc("#FF7A1A"), -0.1 if k % 2 else 0.1)
    # claw emblem: three gold slashes in a ring
    emblem_ring(s, 0, 1.55, 0.58, hexc("#FFB23D"), 0.04)
    for k in range(3):
        x = (k - 1) * 0.18
        s.poly([(x - 0.05, 1.98), (x + 0.03, 1.98), (x + 0.09, 1.12), (x + 0.01, 1.12)], hexc("#FFB23D"))
    s.text("TIGER CLAW", -0.7, 0.40, hexc("#FFB23D"), spacing=0.02)


PAINT = {"WeeklyAurora": (g_aurora, b_aurora), "WeeklyCandy": (g_candy, b_candy), "WeeklyTiger": (g_tiger, b_tiger)}
T4.PAINT = PAINT

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); ids = sys.argv[2:] or [b["Id"] for b in S.BOARDS]
    for bid in ids: print(T4.build(bid, out))
