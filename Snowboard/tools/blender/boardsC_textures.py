# Paint the 1024 atlas for the Community board "Snow Crew". python3 tools/blender/boardsC_textures.py assets/models/boardsC
import sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boardsC_spec as S
import boards_textures as BT
BT.S = S
import boards4_textures as T4
T4.S = S
Strip, hexc, stars, sparkle, outline_rim = BT.Strip, BT.hexc, BT.stars, BT.sparkle, BT.outline_rim
glow, neon_glow, emblem_ring = T4.glow, T4.neon_glow, T4.emblem_ring
NAVY, BLUE, ICE, WHITE, GOLD = "#16325C", "#2E7BFF", "#8FD3FF", "#FFFFFF", "#FFC93B"


def heart(t, cx, cy, s, col, rot=0.0):
    t.poly(S.heart_pts(cx, cy, s, 40, rot), col)


def flake_heart(t, cx, cy, R, col, w=0.022):
    """snowflake whose six arms end in little hearts"""
    for k in range(6):
        a = math.pi / 2 + k * math.pi / 3; c, sn = math.cos(a), math.sin(a)
        t.line([(cx, cy), (cx + R * 0.78 * c, cy + R * 0.78 * sn)], col, w)
        for f in (0.42,):
            px, py = cx + R * f * c, cy + R * f * sn
            for da in (-0.8, 0.8):
                t.line([(px, py), (px + R * 0.24 * math.cos(a + da), py + R * 0.24 * math.sin(a + da))], col, w * 0.8)
        heart(t, cx + R * 0.86 * c, cy + R * 0.86 * sn, R * 0.20, col, a - math.pi / 2)
    t.circle(cx, cy, w * 1.6, col)


def mitten(t, ox, oy, ang, sd, body, cuff, line):
    """one mitten, palm centre (ox, oy), pointing at angle ang; sd = which side the thumb sits"""
    c, s = math.cos(ang), math.sin(ang)
    P = lambda u, v: (ox + 0.95 * (u * c - v * s), oy + 0.95 * (u * s + v * c))  # u along fingers, v across
    def blob(cu, cv, ru, rv, n=28): return [P(cu + ru * math.cos(2 * math.pi * k / n), cv + rv * math.sin(2 * math.pi * k / n)) for k in range(n)]
    for grow, col in ((0.035, line), (0.0, None)):
        palm = blob(0.04, 0, 0.21 + grow, 0.135 + grow); thumb = blob(0.0, sd * 0.13, 0.09 + grow, 0.055 + grow)
        cf = [P(-0.30 - grow, -0.15 - grow), P(-0.12 + grow, -0.15 - grow), P(-0.12 + grow, 0.15 + grow), P(-0.30 - grow, 0.15 + grow)]
        if col:
            t.poly(palm, hexc(col)); t.poly(thumb, hexc(col)); t.poly(cf, hexc(col))
        else:
            t.poly(thumb, hexc(body)); t.poly(palm, hexc(body)); t.poly(cf, hexc(cuff))
            for k in range(3):  # knit ribs on the cuff
                u = -0.27 + k * 0.06; t.line([P(u, -0.13), P(u, 0.13)], hexc(ICE), 0.012)
            heart(t, *P(0.06, 0.0), 0.07, hexc(WHITE), ang - math.pi / 2)


def high_five(t, cx, cy):
    # burst behind the contact point
    def rays(l):
        for k in range(10):
            a = math.pi / 2 + k * math.pi / 5; r0, r1 = 0.27, 0.40 if k % 2 == 0 else 0.33
            l.line([(cx + r0 * math.cos(a), cy + 0.10 + r0 * math.sin(a)), (cx + r1 * math.cos(a), cy + 0.10 + r1 * math.sin(a))], hexc(GOLD, 255), 0.035)
    glow(t, lambda l: l.circle(cx, cy + 0.10, 0.30, hexc("#FFFFFF", 230)), 0.08)
    rays(t)
    mitten(t, cx - 0.16, cy - 0.02, math.radians(62), -1, BLUE, WHITE, NAVY)
    mitten(t, cx + 0.16, cy - 0.02, math.radians(118), 1, "#5FB4FF", WHITE, NAVY)
    for (x, y, r) in ((cx - 0.40, cy + 0.30, 0.055), (cx + 0.40, cy + 0.26, 0.05)):
        sparkle(t, x, y, r, hexc(GOLD))


def g_crew(t, b):
    t.vgrad([(3.1, "#BFE6FF"), (2.0, "#E6F5FF"), (0.6, "#FFFFFF"), (-0.8, "#F2F9FF"), (-2.0, "#D6EEFF"), (-3.1, "#9FD3FF")])
    # soft confetti of snowflake-hearts and small hearts (pale, background layer)
    rnd = np.random.default_rng(11)
    for _ in range(26):
        x, y = rnd.uniform(-0.62, 0.62), rnd.uniform(-2.4, 2.8)
        if abs(y) < 0.75 and abs(x) < 0.30: continue
        if rnd.uniform() < 0.5: flake_heart(t, x, y, rnd.uniform(0.07, 0.12), hexc("#9FD3FF", 200), 0.012)
        else: heart(t, x, y, rnd.uniform(0.035, 0.06), hexc("#B9E2FF"), rnd.uniform(-0.6, 0.6))
    # rail bands (blue) so the cyan neon reads on the white deck
    for sd in (-1, 1):
        ys = np.arange(-2.20, 2.21, 0.05)
        edge = [(sd * (0.47 + 0.25 * max(0.0, (abs(y) - 1.95) / 0.25) ** 2), y) for y in ys]
        t.poly(edge + [(sd * 1.5, 2.2), (sd * 1.5, -2.2)], hexc(BLUE))
        t.line(edge, hexc(WHITE), 0.018)
    # tail: snowy drift + gold star badge
    t.poly([(-1.5, -2.25), (-0.8, -2.42), (-0.3, -2.30), (0.2, -2.46), (0.7, -2.30), (1.5, -2.42), (1.5, -3.2), (-1.5, -3.2)], hexc(WHITE))
    sx, sy = S.STAR_C
    t.circle(sx, sy, 0.33, hexc(NAVY)); t.circle(sx, sy, 0.29, hexc(BLUE))
    emblem_ring(t, sx, sy, 0.25, hexc(WHITE), 0.012)
    t.poly(S.star_pts(sx, sy, 0.22, 0.10), hexc(GOLD))
    t.poly(S.star_pts(sx, sy + 0.01, 0.12, 0.055), hexc("#FFE89A"))
    # nose: big heart patch under the neon heart outline + floating heart
    hx, hy = S.HEART_C
    heart(t, hx, hy, 0.27, hexc(BLUE)); heart(t, hx, hy + 0.01, 0.20, hexc("#5FB4FF"))
    flake_heart(t, hx, hy, 0.15, hexc(WHITE), 0.018)
    # high five between the front foot and the heart
    high_five(t, 0.0, 1.62)
    neon_glow(t, "Community")
    # title along the board, centre, navy with white outline
    for dx, dy in ((-0.012, 0), (0.012, 0), (0, -0.012), (0, 0.012)):
        t.text("SNOW CREW", 0.0 + dy, 0.17, hexc(WHITE), spacing=0.03)
    t.text("SNOW CREW", 0.0, 0.17, hexc(NAVY), spacing=0.03)
    outline_rim(t, b, hexc(NAVY), 0.022, 0.035)


def b_crew(s, b):
    s.vgrad([(3.1, "#8FD3FF"), (1.0, "#2E7BFF"), (-1.5, "#1F5FD0"), (-3.1, "#16325C")])
    stars(s, 50, hexc("#FFFFFF", 200), 21, 0.022, area=(-1.2, 1.2, -3.0, 3.0))
    rnd = np.random.default_rng(5)
    for _ in range(14):
        heart(s, rnd.uniform(-0.55, 0.55), rnd.uniform(-2.6, 0.6), rnd.uniform(0.04, 0.07), hexc("#8FD3FF", 210), rnd.uniform(-0.5, 0.5))
    s.circle(0, 1.60, 0.62, hexc("#FFFFFF", 60))
    flake_heart(s, 0, 1.60, 0.55, hexc(WHITE), 0.045)
    emblem_ring(s, 0, 1.60, 0.62, hexc(WHITE), 0.03)
    s.poly(S.star_pts(0, -2.30, 0.26, 0.12), hexc(GOLD))
    s.text("SNOW CREW", -0.55, 0.40, hexc(WHITE), spacing=0.02)


PAINT = {"Community": (g_crew, b_crew)}
T4.PAINT = PAINT

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); ids = sys.argv[2:] or [b["Id"] for b in S.BOARDS]
    for bid in ids: print(T4.build(bid, out))
