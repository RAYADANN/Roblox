# Paint the 1024 atlas for the daily-reward board "Golden Week". python3 tools/blender/boardsD_textures.py assets/models/boardsD
import sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boardsD_spec as S
import boards_textures as BT
BT.S = S
import boards4_textures as T4
T4.S = S
Strip, hexc, stars, sparkle, outline_rim = BT.Strip, BT.hexc, BT.stars, BT.sparkle, BT.outline_rim
glow, neon_glow, emblem_ring = T4.glow, T4.neon_glow, T4.emblem_ring
ROYAL, ROYAL_D, ROYAL_L, GOLD, GOLD_L, GOLD_D, WHITE, CREAM = "#3A1670", "#22094A", "#6A34B8", "#FFC83A", "#FFE79A", "#C9861A", "#FFFFFF", "#FFF4D6"


def sunburst(t, cx, cy, n, R, col, a=255, w0=0.0):
    for k in range(n):
        a0 = 2 * math.pi * k / n; a1 = a0 + math.pi / n
        t.poly([(cx, cy), (cx + R * math.cos(a0), cy + R * math.sin(a0)), (cx + R * math.cos(a1), cy + R * math.sin(a1))], hexc(col, a))


def laurel(t, cx, cy, R, col, side):
    for k in range(7):
        a = math.radians(-70 + k * 22) if side > 0 else math.radians(250 - k * 22)
        px, py = cx + R * math.cos(a), cy + R * math.sin(a)
        ang = a + side * math.pi / 2 + side * 0.5
        L, W = 0.075, 0.032
        c, s = math.cos(ang), math.sin(ang)
        t.poly([(px - c * L, py - s * L), (px - s * W, py + c * W), (px + c * L, py + s * L), (px + s * W, py - c * W)], hexc(col))


def g_golden(t, b):
    t.vgrad([(3.1, "#FFF1B8"), (2.0, "#FFD860"), (0.0, "#F5B52E"), (-2.0, "#E39A22"), (-3.1, "#B97212")])
    # radial sun rays from the nose over the whole deck (light/dark gold wedges, soft)
    glow(t, lambda l: sunburst(l, S.SUN_C[0], S.SUN_C[1], 18, 7.0, "#FFF4C8", 90), 0.04)
    # rail bands: royal purple so the gold neon rim reads on the gold deck
    for sd in (-1, 1):
        ys = np.arange(-2.30, 2.21, 0.05)
        edge = [(sd * (0.49 + 0.22 * max(0.0, (abs(y) - 1.95) / 0.30) ** 2), y) for y in ys]
        t.poly(edge + [(sd * 1.5, 2.2), (sd * 1.5, -2.3)], hexc(ROYAL))
        t.line(edge, hexc(GOLD_L), 0.02)
        for y in np.arange(-1.9, 2.0, 0.24):  # tiny gold studs along the band
            t.circle(sd * 0.57, y, 0.014, hexc(GOLD_L, 200))
    # day sockets 1..6: purple chips with a gold ring under the 3D stars
    for x, y, r in S.STARS:
        t.circle(x, y, r * 1.75, hexc(ROYAL_D)); emblem_ring(t, x, y, r * 1.62, hexc(GOLD_L), 0.014)
    # tail: wing-ray fan + the big 7th-day medallion
    for tx, ty in S.RAYS:
        sx, sy, _ = S.STAR7
        a = math.atan2(ty - sy, tx - sx); n = (-math.sin(a), math.cos(a)); L = math.hypot(tx - sx, ty - sy)
        t.poly([(sx + n[0] * 0.10, sy + n[1] * 0.10), (tx, ty), (sx - n[0] * 0.10, sy - n[1] * 0.10)], hexc(GOLD_L))
        t.line([(sx, sy), (sx + math.cos(a) * L * 0.92, sy + math.sin(a) * L * 0.92)], hexc(WHITE, 200), 0.014)
    sx, sy, sr = S.STAR7
    t.circle(sx, sy, sr * 1.75, hexc(ROYAL_D)); t.circle(sx, sy, sr * 1.58, hexc(ROYAL))
    emblem_ring(t, sx, sy, sr * 1.66, hexc(GOLD), 0.022)
    laurel(t, sx, sy, sr * 2.05, GOLD_L, 1); laurel(t, sx, sy, sr * 2.05, GOLD_L, -1)
    # nose: painted sun under the 3D sun disc
    cx, cy = S.SUN_C
    glow(t, lambda l: l.circle(cx, cy, 0.42, hexc("#FFFFFF", 220)), 0.10)
    sunburst(t, cx, cy, 12, 0.46, GOLD_D, 255)
    t.circle(cx, cy, 0.26, hexc(GOLD_D)); t.circle(cx, cy, 0.22, hexc(GOLD_L))
    emblem_ring(t, cx, cy, 0.30, hexc(ROYAL), 0.018)
    for (x, y, r) in ((-0.30, 1.92, 0.05), (0.32, 2.02, 0.045), (-0.18, -1.70, 0.04), (0.22, -0.62, 0.04), (-0.22, 0.62, 0.04)):
        sparkle(t, x, y, r, hexc(WHITE))
    neon_glow(t, "DailyLegend")
    # title between the bindings: royal purple with a white outline
    for dx, dy in ((-0.012, 0), (0.012, 0), (0, -0.012), (0, 0.012)):
        t.text("GOLDEN WEEK", 0.0 + dy, 0.15, hexc(WHITE), spacing=0.02)
    t.text("GOLDEN WEEK", 0.0, 0.15, hexc(ROYAL), spacing=0.02)
    outline_rim(t, b, hexc(ROYAL_D), 0.022, 0.035)


def b_golden(s, b):
    s.vgrad([(3.1, "#FFD860"), (1.2, "#E39A22"), (-0.6, "#5A2AA0"), (-3.1, "#22094A")])
    stars(s, 50, hexc("#FFF4C8", 200), 7, 0.022, area=(-1.2, 1.2, -3.0, 3.0))
    cy = 1.55
    glow(s, lambda l: l.circle(0, cy, 0.70, hexc("#FFFFFF", 160)), 0.15)
    sunburst(s, 0, cy, 12, 0.66, GOLD_D, 255)
    s.circle(0, cy, 0.38, hexc(GOLD_D)); s.circle(0, cy, 0.33, hexc(GOLD_L))
    for k in range(7):  # the week: 7 stars on an arc around the bottom of the sun, the 7th (last) is the big white one
        a = math.radians(205 + k * (130 / 6))
        x, y = 0.56 * math.cos(a), cy + 0.95 * math.sin(a)
        r = 0.12 if k == 6 else 0.08
        s.poly(S.star_pts(x, y, r, r * 0.45), hexc(GOLD_L if k < 6 else WHITE))
    s.text("GOLDEN WEEK", -1.25, 0.28, hexc(WHITE), spacing=0.02)


PAINT = {"DailyLegend": (g_golden, b_golden)}
T4.PAINT = PAINT

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); ids = sys.argv[2:] or [b["Id"] for b in S.BOARDS]
    for bid in ids: print(T4.build(bid, out))
