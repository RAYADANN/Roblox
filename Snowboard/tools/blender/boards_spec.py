# Snowboard boards: shared spec (pure python, no bpy/PIL).
# Used by tools/blender/boards_textures.py (PIL, atlas) and tools/blender/boards_build.py (Blender).
# Board space: 1 unit = 1 stud. X across (toe side +X), Y along (nose +Y), Z up. Origin = base centre.
import math

L = 5.4          # length, studs
HL = L / 2
W = 1.30         # max width at contact points
WAIST = 1.16     # waist width
CONTACT = 1.55   # |y| where the cap (nose/tail region) starts for sidecut maths
FOOT_Y = 0.95    # binding centres at +-FOOT_Y
STANCE = (15.0, -6.0)  # front / back binding angle, degrees (about Z)
T_EDGE = 0.022   # steel edge band height
T_WALL = 0.050   # sidewall band height
T_TOP = 0.014    # chamfer rise
INSET = 0.028    # chamfer inset

# texture atlas (1024x1024): top strip, base strip, swatches
ATLAS = 1024
TOP_PX = (0, 400)
BASE_PX = (400, 800)
SW_PX = (800, 1024)
UX = 0.86        # board x in [-UX, UX] maps to strip width
UY = 2.75        # board y in [-UY, UY] maps to strip height (nose at top)
SWATCH_ROWS, SWATCH_COLS = 8, 2
SW = dict(edge=0, wall=1, rim=2, bbase=3, bhigh=4, strap=5, pad=6, buckle=7, fin=8, spine=9)


def swatch_uv(i):
    r, c = divmod(i, SWATCH_COLS)
    cw = (SW_PX[1] - SW_PX[0]) / SWATCH_COLS
    u = (SW_PX[0] + (c + 0.5) * cw) / ATLAS
    v = 1.0 - ((r + 0.5) * ATLAS / SWATCH_ROWS) / ATLAS
    return (u, v)


def top_uv(x, y):
    u = (TOP_PX[0] + (x + UX) / (2 * UX) * (TOP_PX[1] - TOP_PX[0])) / ATLAS
    v = 1.0 - (UY - y) / (2 * UY)
    return (u, v)


def base_uv(x, y):  # mirrored so the graphic reads correctly from below
    u = (BASE_PX[0] + (-x + UX) / (2 * UX) * (BASE_PX[1] - BASE_PX[0])) / ATLAS
    v = 1.0 - (UY - y) / (2 * UY)
    return (u, v)


def half_width(y):
    """sidecut: widest at +-CONTACT, narrowest at waist"""
    t = min(1.0, abs(y) / CONTACT)
    return W / 2 - (W / 2 - WAIST / 2) * (1 - t * t)


# ---------------------------------------------------------------- boards
BOARDS = [
    dict(Id="Rookie", Name="Rookie", Rarity="Common",
         nose=dict(len=0.55, p=2.0, n=10), tail=dict(len=0.55, p=2.0, n=10), kick=(0.28, 0.28)),
    dict(Id="Pine", Name="Pine", Rarity="Common",
         nose=dict(len=0.86, p=1.9, n=11), tail=dict(len=0.34, p=3.2, n=9), kick=(0.34, 0.18)),
    dict(Id="Glacier", Name="Glacier", Rarity="Uncommon",
         nose=dict(len=0.62, p=2.0, n=3), tail=dict(len=0.50, p=2.0, n=3), kick=(0.30, 0.26)),
    dict(Id="Sunset", Name="Sunset", Rarity="Uncommon",
         nose=dict(len=0.70, p=1.7, n=12), tail=dict(len=0.48, p=2.3, n=10), kick=(0.34, 0.24)),
    dict(Id="Thunder", Name="Thunder", Rarity="Rare",
         nose=dict(len=0.50, p=3.6, n=10), tail=dict(len=0.45, p=3.6, n=10), kick=(0.30, 0.28)),
    dict(Id="Aurora", Name="Aurora", Rarity="Rare",
         nose=dict(len=0.85, p=1.55, n=12), tail=dict(len=0.52, p=2.2, n=10), kick=(0.36, 0.24)),
    dict(Id="Phoenix", Name="Phoenix", Rarity="Epic",
         nose=dict(len=0.88, p=1.35, n=12), tail=dict(len=0.62, p=2.0, n=8, swallow=(0.26, 0.38)),
         kick=(0.38, 0.26)),
    dict(Id="Comet", Name="Comet", Rarity="Legendary",
         nose=dict(len=1.00, p=1.18, n=12), tail=dict(len=0.62, p=2.0, n=8, swallow=(0.20, 0.46)),
         kick=(0.40, 0.26), wing=dict(y0=-1.30, y1=-2.02, tip=(0.86, -2.30))),
]
BY_ID = {b["Id"]: b for b in BOARDS}

# colours (hex). top/base graphics are painted in boards_textures.py; these are swatches + neon.
COL = {
    "Rookie":  dict(edge="#C9D1DC", wall="#2E8CFF", rim="#F4F7FB", bbase="#2A3346", bhigh="#F4F7FB", strap="#2E8CFF", pad="#1E2A44", buckle="#C9D1DC", fin="#2E8CFF", spine="#2E8CFF"),
    "Pine":    dict(edge="#C9D1DC", wall="#EFE3C6", rim="#2C7A4B", bbase="#2A3346", bhigh="#1F5E3B", strap="#FF8A2B", pad="#3A2A20", buckle="#C9D1DC", fin="#1F5E3B", spine="#1F5E3B"),
    "Glacier": dict(edge="#D6E2EE", wall="#33C3F0", rim="#BDEBFF", bbase="#24406E", bhigh="#EAF7FF", strap="#33C3F0", pad="#1A4FA8", buckle="#D6E2EE", fin="#33C3F0", spine="#33C3F0"),
    "Sunset":  dict(edge="#C9D1DC", wall="#FF7A3D", rim="#FFC15A", bbase="#3B1F5E", bhigh="#5A2D8C", strap="#FF5E8A", pad="#3B1F5E", buckle="#C9D1DC", fin="#FF7A3D", spine="#FF7A3D"),
    "Thunder": dict(edge="#C9D1DC", wall="#FFD21E", rim="#2E2A78", bbase="#1B2550", bhigh="#2E2A78", strap="#FFD21E", pad="#1B2550", buckle="#C9D1DC", fin="#FFD21E", spine="#FFD21E"),
    "Aurora":  dict(edge="#C9D1DC", wall="#2EE6B0", rim="#123A55", bbase="#0E1E3A", bhigh="#12505E", strap="#2EE6B0", pad="#0E1E3A", buckle="#C9D1DC", fin="#2EE6B0", spine="#2EE6B0"),
    "Phoenix": dict(edge="#E0C8B8", wall="#FF6A14", rim="#B5122A", bbase="#4A0E18", bhigh="#C2182B", strap="#FFB02E", pad="#4A0E18", buckle="#E8D9C8", fin="#FF6A14", spine="#FF6A14"),
    "Comet":   dict(edge="#D8DEFF", wall="#7A5CFF", rim="#2A1D6E", bbase="#161038", bhigh="#2A1D6E", strap="#5CF2FF", pad="#161038", buckle="#D8DEFF", fin="#3B1F8C", spine="#5CF2FF"),
}
NEON = {"Thunder": "#FFE14A", "Aurora": "#5CFFC8", "Phoenix": "#FF9A1F", "Comet": "#5CF2FF"}


# ---------------------------------------------------------------- outline
def _cap(spec, sign):
    """points of one cap (x>=0 side) from the cap start (edge) to the centreline/prong.
    sign=+1 nose, -1 tail. returns list ordered from edge toward tip."""
    Ln, p, n = spec["len"], spec["p"], spec["n"]
    yc = sign * (HL - Ln)
    hw = half_width(yc)
    pts = []
    sw = spec.get("swallow")
    xc = sw[0] if sw else 0.0
    for i in range(n + 1):
        th = (math.pi / 2) * i / n
        c, s = math.cos(th), math.sin(th)
        x = xc + (hw - xc) * (c ** (2.0 / p) if c > 0 else 0.0)
        y = yc + sign * Ln * (s ** (2.0 / p))
        pts.append((x, y))
    if sw:
        pts.append((0.0, sign * (HL - sw[1])))  # notch bottom on the centreline
    else:
        pts[-1] = (0.0, sign * HL)
    return pts


def outline(b):
    """closed CCW polygon (list of (x,y)), no duplicate end point."""
    nose, tail = b["nose"], b["tail"]
    y0 = -(HL - tail["len"])
    y1 = HL - nose["len"]
    # right edge from tail cap start to nose cap start
    nseg = 16
    edge = []
    for i in range(nseg + 1):
        y = y0 + (y1 - y0) * i / nseg
        edge.append((half_width(y), y))
    wing = b.get("wing")
    if wing:
        ya, yb = wing["y1"], wing["y0"]  # ya < yb
        newedge = []
        inserted = False
        for (x, y) in edge:
            if ya < y < yb:
                continue
            if y >= yb and not inserted:
                newedge.append((half_width(ya), ya))
                newedge.append(wing["tip"])
                newedge.append((half_width(yb), yb))
                inserted = True
            newedge.append((x, y))
        edge = newedge
    tailcap = list(reversed(_cap(tail, -1)))   # from tip/notch (x~0) to edge
    nosecap = _cap(nose, +1)                    # from edge to tip
    right = tailcap[:-1] + edge + nosecap[1:]   # tail centre -> nose centre on +X side
    # drop centreline duplicates for the mirror
    left = [(-x, y) for (x, y) in reversed(right) if abs(x) > 1e-6]
    poly = right + left
    # make CCW: right side goes up in y with x>0 -> CCW is fine
    return poly


def kick_profile(b):
    """returns f(y) -> z of the base line (camber + rocker kicks)"""
    kn, kt = b["kick"]
    yn = HL - b["nose"]["len"] - 0.10
    yt = HL - b["tail"]["len"] - 0.10
    camber = 0.022

    def f(y):
        z = 0.0
        c = (yn + yt) / 2
        if -yt <= y <= yn:
            t = (y - (yn - yt) / 2) / c
            z = camber * (1 - t * t)
        elif y > yn:
            t = (y - yn) / (HL - yn)
            z = kn * t ** 2.1
        else:
            t = (-y - yt) / (HL - yt)
            z = kt * t ** 2.1
        return z
    return f


# ---------------------------------------------------------------- glow / inlay shapes
def _densify(pts, step=0.12):
    out = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(math.ceil(d / step)))
        for i in range(1, n + 1):
            out.append((a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n))
    return out


def inset_outline(poly, d):
    """naive polygon offset inward by d (works for these convex-ish shapes)"""
    n = len(poly)
    out = []
    for i in range(n):
        p0, p1, p2 = poly[i - 1], poly[i], poly[(i + 1) % n]
        e1 = (p1[0] - p0[0], p1[1] - p0[1]); e2 = (p2[0] - p1[0], p2[1] - p1[1])
        l1 = math.hypot(*e1) or 1; l2 = math.hypot(*e2) or 1
        n1 = (-e1[1] / l1, e1[0] / l1); n2 = (-e2[1] / l2, e2[0] / l2)  # left normals = inward for CCW
        m = (n1[0] + n2[0], n1[1] + n2[1]); ml = math.hypot(*m) or 1
        m = (m[0] / ml, m[1] / ml)
        cosh = max(0.35, m[0] * n1[0] + m[1] * n1[1])
        out.append((p1[0] + m[0] * d / cosh, p1[1] + m[1] * d / cosh))
    return out


def strokes(bid):
    """list of (points, widths, closed) in board space for neon inlays."""
    S = []
    if bid == "Thunder":
        bolt = [(0.06, 2.30), (-0.22, 1.55), (0.18, 1.42), (-0.20, 0.42), (0.20, 0.30),
                (-0.18, -0.55), (0.16, -0.66), (-0.04, -2.30)]
        S.append((_densify(bolt, 0.1), 0.075, False))
    elif bid == "Aurora":
        pts = [(0.30 * math.sin(y * 1.9 + 0.6), y) for y in [-2.25 + i * 0.09 for i in range(51)]]
        S.append((pts, 0.05, False))
    elif bid == "Phoenix":
        for yy in (0.32, 0.0, -0.32):
            S.append((_densify([(-0.38, yy - 0.16), (0.0, yy + 0.10), (0.38, yy - 0.16)], 0.08), 0.06, False))
        S.append((_densify([(-0.30, 1.72), (0.0, 2.05), (0.30, 1.72)], 0.08), 0.06, False))
        sw = BY_ID["Phoenix"]["tail"]["swallow"]
        S.append((_densify([(-sw[0] + 0.02, -HL + 0.07), (0.0, -HL + sw[1] + 0.07), (sw[0] - 0.02, -HL + 0.07)], 0.06), 0.05, False))
    elif bid == "Comet":
        rail = inset_outline(outline(BY_ID["Comet"]), 0.045)
        S.append((rail, 0.035, True))
        # comet streak: tapered from head to tail
        streak = [(0.0, 1.62 - i * 0.12) for i in range(26)]
        S.append((streak, None, False))  # None width -> tapered (handled by builders)
    return S


def streak_width(i, n):
    return 0.16 * (1 - i / (n - 1)) ** 0.8 + 0.012


COMET_HEAD = (0.0, 1.78, 0.17)  # x, y, radius (neon disc)
GEM_Y = 0.0
