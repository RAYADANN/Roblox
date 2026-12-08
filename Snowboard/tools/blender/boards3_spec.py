# Snowboard boards v3 (fantasy shapes): spec shared by boards3_textures.py (Pillow) and boards3_build.py (Blender).
# Drop-in replacement of boards_spec for boards_build functions (same names), wider UV window for wide shapes.
# Board space: 1 unit = 1 stud. X across (+X toe side), Y along (nose +Y), Z up. Origin = base centre.
import math

L = 5.4; HL = L / 2
FOOT_Y = 0.95; STANCE = (15.0, -6.0)
T_EDGE = 0.022; T_WALL = 0.050; T_TOP = 0.014; INSET = 0.028

ATLAS = 1024
TOP_PX = (0, 400); BASE_PX = (400, 800); SW_PX = (800, 1024)
UX = 1.50   # board x in [-UX, UX] -> strip width (wings, fins)
UY = 3.10   # board y in [-UY, UY] -> strip height
SWATCH_ROWS, SWATCH_COLS = 8, 2
SW = dict(edge=0, wall=1, rim=2, bbase=3, bhigh=4, strap=5, pad=6, buckle=7, fin=8, spine=9,
          x1=10, x2=11, x3=12, x4=13, x5=14, x6=15)


def swatch_uv(i):
    r, c = divmod(i, SWATCH_COLS)
    cw = (SW_PX[1] - SW_PX[0]) / SWATCH_COLS
    return ((SW_PX[0] + (c + 0.5) * cw) / ATLAS, 1.0 - (r + 0.5) / SWATCH_ROWS)


def top_uv(x, y):
    return ((TOP_PX[0] + (x + UX) / (2 * UX) * (TOP_PX[1] - TOP_PX[0])) / ATLAS, 1.0 - (UY - y) / (2 * UY))


def base_uv(x, y):
    return ((BASE_PX[0] + (-x + UX) / (2 * UX) * (BASE_PX[1] - BASE_PX[0])) / ATLAS, 1.0 - (UY - y) / (2 * UY))


# ---------------------------------------------------------------- curve helpers
def _cr(p0, p1, p2, p3, n):
    out = []
    for i in range(n):
        t = i / n; t2 = t * t; t3 = t2 * t
        out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in (0, 1)))
    return out


def spline(ctrl, step=0.10):
    """open polyline through control points; a point given as (x, y, 1) is a sharp corner"""
    segs, cur = [], [ctrl[0]]
    for p in ctrl[1:]:
        cur.append(p)
        if len(p) > 2: segs.append(cur); cur = [p]
    if len(cur) > 1: segs.append(cur)
    out = []
    for sg in segs:
        P = [(p[0], p[1]) for p in sg]
        if len(P) == 2:
            a, b = P; n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
            out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
            continue
        ext = [(2 * P[0][0] - P[1][0], 2 * P[0][1] - P[1][1])] + P + [(2 * P[-1][0] - P[-2][0], 2 * P[-1][1] - P[-2][1])]
        for i in range(1, len(ext) - 2):
            d = math.hypot(ext[i + 1][0] - ext[i][0], ext[i + 1][1] - ext[i][1])
            out += _cr(ext[i - 1], ext[i], ext[i + 1], ext[i + 2], max(2, int(d / step)))
    out.append((ctrl[-1][0], ctrl[-1][1]))
    return out


def mirror(right):
    """right: x>=0 side from tail centreline to nose centreline -> closed CCW polygon"""
    right = [(max(0.0, x), y) for x, y in right]
    left = [(-x, y) for (x, y) in reversed(right) if x > 1e-6]
    return _dedupe(right + left)


def _dedupe(pts, eps=1e-4):
    out = []
    for p in pts:
        if not out or math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) > eps: out.append(p)
    if math.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) < eps: out.pop()
    return out


def polar(a, b, e, n, mod=None):
    pts = []
    for i in range(n):
        th = -math.pi / 2 + 2 * math.pi * i / n
        c, s = math.cos(th), math.sin(th)
        x = a * math.copysign(abs(c) ** (2 / e), c); y = b * math.copysign(abs(s) ** (2 / e), s)
        k = mod(th) if mod else 1.0
        pts.append((x * k, y * k))
    return pts


# ---------------------------------------------------------------- outlines (right side, tail -> nose)
def _cloud():
    base = polar(0.72, 2.80, 3.0, 600)
    n = len(base); cum = [0.0]
    for i in range(1, n): cum.append(cum[-1] + math.hypot(base[i][0] - base[i - 1][0], base[i][1] - base[i - 1][1]))
    tot = cum[-1] + math.hypot(base[0][0] - base[-1][0], base[0][1] - base[-1][1])
    lobes = 18; lob = tot / lobes; out = []
    for i in range(0, n, 3):
        a, c = base[i - 1], base[(i + 1) % n]; dx, dy = c[0] - a[0], c[1] - a[1]; l = math.hypot(dx, dy) or 1
        nx, ny = dy / l, -dx / l
        k = 0.11 * abs(math.sin(math.pi * cum[i] / lob)) ** 0.5 - 0.03
        out.append((base[i][0] + nx * k, base[i][1] + ny * k))
    return out


def _guitar():
    return mirror(spline([(0, -2.74), (0.48, -2.70), (0.80, -2.42), (0.86, -2.02), (0.70, -1.62), (0.74, -1.25),
                          (0.84, -0.86), (0.78, -0.50), (0.64, -0.30, 1), (0.56, -0.18), (0.555, 0.6), (0.555, 1.72, 1),
                          (0.66, 1.92), (0.70, 2.40), (0.52, 2.74), (0.22, 2.83), (0, 2.82)], 0.08))


def _shark():
    return mirror(spline([(0, -2.30, 1), (0.42, -2.70), (0.86, -2.92, 1), (0.70, -2.50), (0.46, -2.05),
                          (0.40, -1.75, 1), (0.56, -1.30), (0.62, -0.75), (0.64, -0.30, 1), (1.06, -0.62, 1),
                          (0.96, -0.30), (0.70, 0.30, 1), (0.66, 0.9), (0.60, 1.60), (0.44, 2.30), (0.20, 2.76), (0, 2.86)], 0.08))


def _rocket():
    return mirror(spline([(0, -2.62, 1), (0.40, -2.62, 1), (0.42, -2.62, 1), (1.02, -2.82, 1), (0.98, -2.40), (0.80, -1.85, 1),
                          (0.60, -1.55, 1), (0.60, -0.6), (0.60, 0.9, 1), (0.58, 1.40), (0.48, 2.00), (0.28, 2.60), (0, 2.95)], 0.08))


def _crystal():
    return mirror([(0, -2.95), (0.30, -2.55), (0.18, -2.30), (0.58, -2.05), (0.70, -1.45), (0.62, -0.20), (0.72, 0.30),
                   (0.64, 1.20), (0.70, 1.70), (0.46, 2.05), (0.56, 2.42), (0.22, 2.55), (0.26, 2.80), (0, 3.02)])


def _katana():
    # asymmetric: kissaki (angled tip) on the nose, guard flare + wrapped handle on the tail
    right = spline([(0, -2.80), (0.30, -2.78), (0.40, -2.62, 1), (0.42, -1.72, 1), (0.88, -1.68, 1), (0.88, -1.48, 1),
                    (0.56, -1.44, 1), (0.56, 1.95, 1), (0.50, 2.45), (0.30, 2.80), (-0.10, 2.98, 1)], 0.08)
    left = spline([(-0.10, 2.98, 1), (-0.56, 2.42, 1), (-0.56, -1.44, 1), (-0.88, -1.48, 1), (-0.88, -1.68, 1),
                   (-0.42, -1.72, 1), (-0.40, -2.62, 1), (-0.30, -2.78), (0, -2.80)], 0.08)
    return _dedupe(right + left)


def _iceblade():
    pts = [(0, -3.0, 1), (0.30, -2.40, 1), (0.42, -2.42, 1), (0.50, -1.95, 1), (0.66, -1.90, 1), (0.66, -1.35, 1),
           (0.80, -1.25, 1), (0.66, -0.25, 1), (0.82, 0.05, 1), (0.66, 0.85, 1), (0.80, 1.20, 1), (0.60, 1.75, 1),
           (0.62, 2.05, 1), (0.40, 2.25, 1), (0, 3.05, 1)]
    return mirror([(p[0], p[1]) for p in pts])


def _hover():
    return mirror(spline([(0, -2.86), (0.46, -2.83), (0.76, -2.56), (0.80, -2.00), (0.68, -1.05), (0.63, 0.0),
                          (0.68, 1.05), (0.80, 2.00), (0.76, 2.56), (0.46, 2.83), (0, 2.86)], 0.08))


def _lavawing():
    return mirror(spline([(0, -2.55, 1), (0.30, -2.85, 1), (0.42, -2.30, 1), (0.66, -2.65, 1), (0.70, -1.95, 1),
                          (1.05, -2.30, 1), (1.00, -1.60, 1), (1.38, -1.75, 1), (1.22, -1.05, 1), (1.40, -0.85, 1),
                          (1.00, -0.25), (0.66, 0.45, 1), (0.62, 1.10), (0.56, 1.80), (0.40, 2.40), (0.16, 2.80), (0, 2.88)], 0.08))


def _dragon():
    pts = [(0, -3.0, 1), (0.30, -2.62, 1), (0.36, -2.75, 1), (0.40, -2.30, 1), (0.48, -2.05, 1), (0.62, -2.15, 1),
           (0.62, -1.75, 1), (0.74, -1.62, 1), (0.68, -1.20, 1), (0.82, -1.05, 1), (0.70, -0.55, 1), (0.84, -0.35, 1),
           (0.70, 0.15, 1), (0.82, 0.38, 1), (0.66, 0.85), (0.62, 1.40, 1), (0.78, 1.75, 1), (0.66, 2.00, 1),
           (0.56, 2.40), (0.34, 2.74), (0.10, 2.92), (0, 2.94)]
    return mirror(spline(pts, 0.08))


# kick: nose/tail start (y where rocker begins), end (outline extreme), height
BOARDS = [
    dict(Id="Cloud", Name="Cloud Nine", Rarity="Uncommon", out=_cloud, kick=(1.85, 2.88, 0.30, 1.85, 2.88, 0.28)),
    dict(Id="Guitar", Name="Rockstar", Rarity="Uncommon", out=_guitar, kick=(1.85, 2.83, 0.30, 1.90, 2.74, 0.20)),
    dict(Id="Shark", Name="Shark Bite", Rarity="Rare", out=_shark, kick=(1.85, 2.86, 0.32, 1.80, 2.92, 0.30)),
    dict(Id="Rocket", Name="Rocket", Rarity="Rare", out=_rocket, kick=(1.85, 2.95, 0.34, 1.90, 2.82, 0.16)),
    dict(Id="Crystal", Name="Amethyst", Rarity="Rare", out=_crystal, kick=(1.85, 3.02, 0.34, 1.85, 2.95, 0.28)),
    dict(Id="Katana", Name="Katana", Rarity="Epic", out=_katana, kick=(1.95, 2.98, 0.34, 1.95, 2.80, 0.20)),
    dict(Id="IceBlade", Name="Ice Blade", Rarity="Epic", out=_iceblade, kick=(1.85, 3.05, 0.36, 1.85, 3.00, 0.32)),
    dict(Id="Hover", Name="Hoverboard", Rarity="Legendary", out=_hover, kick=(2.00, 2.80, 0.16, 2.00, 2.80, 0.16)),
    dict(Id="LavaWing", Name="Lava Wing", Rarity="Legendary", out=_lavawing, kick=(1.85, 2.88, 0.34, 1.85, 2.85, 0.26)),
    dict(Id="Dragon", Name="Dragon", Rarity="Mythic", out=_dragon, kick=(1.85, 2.94, 0.36, 1.85, 3.00, 0.30)),
]
BY_ID = {b["Id"]: b for b in BOARDS}

COL = {  # swatches (x1..x6 = extras)
    "Cloud":    dict(edge="#C9D1DC", wall="#5CAAF8", rim="#FFFFFF", bbase="#2E6FD6", bhigh="#FFFFFF", strap="#FF7AB8", pad="#1E4FA8", buckle="#FFFFFF", fin="#9FD4FF", spine="#9FD4FF", x1="#FFFFFF", x2="#FFD86B", x3="#FF9AC8", x4="#BFE3FF", x5="#FFFFFF", x6="#FFFFFF"),
    "Guitar":   dict(edge="#C9D1DC", wall="#F2E6C9", rim="#2A1610", bbase="#1E1E24", bhigh="#2A2A33", strap="#E8402E", pad="#1E1E24", buckle="#D8DEE8", fin="#2A1610", spine="#2A1610", x1="#D8DEE8", x2="#F2E6C9", x3="#1E1E24", x4="#E8402E", x5="#FFD86B", x6="#FFFFFF"),
    "Shark":    dict(edge="#C9D1DC", wall="#F2F6FA", rim="#3E6E8E", bbase="#22384C", bhigh="#3E6E8E", strap="#FF5A4E", pad="#22384C", buckle="#D8DEE8", fin="#4F86AA", spine="#4F86AA", x1="#4F86AA", x2="#36607E", x3="#F2F6FA", x4="#FF5A4E", x5="#1A2733", x6="#FFFFFF"),
    "Rocket":   dict(edge="#C9D1DC", wall="#E8402E", rim="#F4F7FB", bbase="#2A3346", bhigh="#E8402E", strap="#FFC23D", pad="#2A3346", buckle="#D8DEE8", fin="#E8402E", spine="#E8402E", x1="#E8402E", x2="#B7BFCC", x3="#5C6475", x4="#FFC23D", x5="#2A3346", x6="#8FD8FF"),
    "Crystal":  dict(edge="#E6D8FF", wall="#B05CFF", rim="#E6CCFF", bbase="#2C1450", bhigh="#7A3FD0", strap="#FF6AD5", pad="#2C1450", buckle="#E6D8FF", fin="#B05CFF", spine="#B05CFF", x1="#C98CFF", x2="#8C4BE8", x3="#F0DCFF", x4="#5A28A8", x5="#FF6AD5", x6="#FFFFFF"),
    "Katana":   dict(edge="#E8ECF2", wall="#AEB6C4", rim="#E8ECF2", bbase="#14141A", bhigh="#1E1E28", strap="#D21F3C", pad="#14141A", buckle="#D8B04A", fin="#D8B04A", spine="#D8B04A", x1="#D8B04A", x2="#8A6A1E", x3="#14141A", x4="#D21F3C", x5="#F2F4F8", x6="#2A2A36"),
    "IceBlade": dict(edge="#E6FBFF", wall="#7FE6FF", rim="#E6FBFF", bbase="#173A66", bhigh="#2E8FD8", strap="#7FE6FF", pad="#173A66", buckle="#E6FBFF", fin="#7FE6FF", spine="#7FE6FF", x1="#BFF4FF", x2="#5CC8F5", x3="#E6FBFF", x4="#2E8FD8", x5="#FFFFFF", x6="#173A66"),
    "Hover":    dict(edge="#C9D1DC", wall="#1E1E2E", rim="#FF4FA3", bbase="#1E1E2E", bhigh="#2E2E44", strap="#5CF2FF", pad="#1E1E2E", buckle="#D8DEE8", fin="#3A3A55", spine="#FF4FA3", x1="#3A3A55", x2="#5C5C78", x3="#1E1E2E", x4="#FF4FA3", x5="#D8DEE8", x6="#FFD84F"),
    "LavaWing": dict(edge="#3A2A2A", wall="#2A1A1A", rim="#3A2420", bbase="#1A1012", bhigh="#2A1A1A", strap="#FF7A1F", pad="#1A1012", buckle="#FFB23D", fin="#2A1A1A", spine="#FF7A1F", x1="#2A1A1A", x2="#4A2C24", x3="#FF7A1F", x4="#FFC23D", x5="#1A1012", x6="#FFFFFF"),
    "Dragon":   dict(edge="#E8D27A", wall="#0E6E52", rim="#E8C25A", bbase="#0A3A2C", bhigh="#0E6E52", strap="#E8C25A", pad="#0A3A2C", buckle="#E8C25A", fin="#E8C25A", spine="#E8C25A", x1="#F2D27A", x2="#B08A2E", x3="#0E6E52", x4="#14946E", x5="#0A3A2C", x6="#FFFFFF"),
}
NEON = {"Rocket": "#FF8A1F", "Crystal": "#FF6AD5", "Katana": "#FF3B5C", "IceBlade": "#5CF2FF",
        "Hover": "#FF4FA3", "LavaWing": "#FF7A1F", "Dragon": "#7CFF6A"}
NEON2 = {"Hover": "#5CF2FF", "Rocket": "#FFE14A"}


def outline(b):
    return b["out"]()


def kick_profile(b):
    yn, ne, kn, yt, te, kt = b["kick"]
    camber = 0.022

    def f(y):
        if -yt <= y <= yn:
            c = (yn + yt) / 2; t = (y - (yn - yt) / 2) / c
            return camber * (1 - t * t)
        if y > yn: return kn * (min(1.0, (y - yn) / (ne - yn))) ** 2.1
        return kt * (min(1.0, (-y - yt) / (te - yt))) ** 2.1
    return f


def inset_outline(poly, d):
    n = len(poly); out = []
    for i in range(n):
        p0, p1, p2 = poly[i - 1], poly[i], poly[(i + 1) % n]
        e1 = (p1[0] - p0[0], p1[1] - p0[1]); e2 = (p2[0] - p1[0], p2[1] - p1[1])
        l1 = math.hypot(*e1) or 1; l2 = math.hypot(*e2) or 1
        n1 = (-e1[1] / l1, e1[0] / l1); n2 = (-e2[1] / l2, e2[0] / l2)
        m = (n1[0] + n2[0], n1[1] + n2[1]); ml = math.hypot(*m)
        if ml < 1e-6: m = n1; ml = 1
        m = (m[0] / ml, m[1] / ml)
        cosh = max(0.5, m[0] * n1[0] + m[1] * n1[1])
        out.append((p1[0] + m[0] * d / cosh, p1[1] + m[1] * d / cosh))
    return out


def densify(pts, step=0.10):
    out = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        n = max(1, int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / step)))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(1, n + 1)]
    return out


def strokes(bid):
    """neon inlays on the top: list of (points, width, closed)"""
    S = []
    if bid == "Katana":   # wavy hamon along the right edge
        S.append(([(0.40 + 0.05 * math.sin(y * 9), y) for y in [-1.30 + i * 0.06 for i in range(55)]] + [(0.36, 2.10), (0.10, 2.62)], 0.045, False))
    elif bid == "IceBlade":
        S.append((densify([(0, -2.55), (0, 2.60)], 0.12), 0.06, False))
        for y in (-1.6, -0.5, 0.6, 1.5):
            S.append((densify([(-0.40, y - 0.25), (0, y), (0.40, y - 0.25)], 0.08), 0.04, False))
    elif bid == "LavaWing":
        rnd = [(0.0, -2.2), (0.12, -1.6), (-0.08, -1.0), (0.10, -0.3), (-0.06, 0.4), (0.08, 1.1), (0.0, 1.9), (0.04, 2.4)]
        S.append((densify(rnd, 0.1), 0.05, False))
        for sd in (-1, 1):
            S.append((densify([(sd * 0.08, -0.55), (sd * 0.55, -0.85), (sd * 0.80, -1.25), (sd * 1.15, -1.40)], 0.08), 0.040, False))
            S.append((densify([(sd * 0.10, -1.25), (sd * 0.45, -1.70), (sd * 0.62, -2.20)], 0.08), 0.035, False))
            S.append((densify([(sd * 0.55, -0.85), (sd * 0.95, -0.80), (sd * 1.22, -0.92)], 0.08), 0.030, False))
    elif bid == "Crystal":
        S.append((densify([(0, -2.70), (0.40, -1.70), (0.30, -0.10), (0.40, 1.50), (0, 2.70)], 0.08), 0.035, False))
        S.append((densify([(0, -2.70), (-0.40, -1.70), (-0.30, -0.10), (-0.40, 1.50), (0, 2.70)], 0.08), 0.035, False))
    elif bid == "Hover":
        S.append((inset_outline(outline(BY_ID["Hover"]), 0.07)[::2], 0.04, True))
    elif bid == "Dragon":
        for sd in (-1, 1):   # eyes slits
            S.append((densify([(sd * 0.16, 2.28), (sd * 0.30, 2.18)], 0.04), 0.06, False))
        S.append((densify([(0, 1.75), (0, -2.55)], 0.12), 0.035, False))
    return S
