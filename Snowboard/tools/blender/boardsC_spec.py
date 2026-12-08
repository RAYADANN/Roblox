# Snowboard community-reward board (3d community, 11.11): Community "Snow Crew" (Rare, Source = Group: join group + like).
# Same interface as boards4_spec / boardsW_spec (drop-in for boards4_build / boards4_textures helpers).
# Board space: 1 unit = 1 stud. X across (+X toe), Y along (nose +Y), Z up. Origin = base centre.
import math
from boards4_spec import *  # noqa: F401,F403
from boards4_spec import _k, _circ, spline, mirror, densify, inset_outline


# ---------------------------------------------------------------- outline (right side, tail -> nose)
def _crew():
    # nose = heart (two round lobes with a notch on the centreline); tail = three round "snowball heads" (the crew)
    return mirror(spline([(0, -3.02), (0.10, -3.00), (0.19, -2.90), (0.24, -2.76, 1), (0.32, -2.86), (0.44, -2.92),
                          (0.58, -2.84), (0.66, -2.58), (0.65, -2.10), (0.62, -1.50), (0.61, -0.50), (0.61, 0.50),
                          (0.62, 1.40), (0.66, 1.96), (0.70, 2.42), (0.64, 2.76), (0.48, 2.98), (0.28, 3.02),
                          (0.12, 2.92), (0, 2.76, 1)], 0.06))


BOARDS = [dict(Id="Community", Name="Snow Crew", Rarity="Rare", Source="Group", out=_crew)]
KICKS = {"Community": (0.34, 0.28)}
for _b in BOARDS: _b["kick"] = _k(_b["out"], *KICKS[_b["Id"]])
BY_ID = {b["Id"]: b for b in BOARDS}

COL = {
    "Community": dict(edge="#D8E6F5", wall="#2E7BFF", rim="#FFFFFF", bbase="#1F5FD0", bhigh="#7FC4FF", strap="#2E7BFF",
                      pad="#E9F4FF", buckle="#FFFFFF", fin="#2E7BFF", spine="#9FE6FF",
                      x1="#F6FBFF", x2="#8FD3FF", x3="#FFC93B", x4="#16325C", x5="#2E7BFF", x6="#FFFFFF"),
}
NEON = {"Community": "#5FD8FF"}    # rails + heart outline on the nose
NEON2 = {"Community": "#FFD54A"}   # gold star badge at the tail
ANIM = {"Community": {"Anim1": ("neon", "#4FCBFF", 70, "ice heart above the nose (bob 0.05, 2.2 s)")}}
BOB = {("Community", "Anim1"): (0.05, 2.2)}
HUE = {}

HEART_C = (0.0, 2.36)      # deck heart outline (neon) + floating heart above it
STAR_C = (0.0, -1.78)      # star badge
CREW = [(0.0, -2.70, 0.150), (-0.42, -2.60, 0.128), (0.42, -2.60, 0.128)]  # snowball heads (x, y, r)


def heart_pts(cx, cy, s, n=40, rot=0.0):
    """heart polygon (CCW), s = half width; tip points -Y (rot rotates around centre)"""
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x = 16 * math.sin(t) ** 3 / 16.0; y = (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16.0
        x, y = x * s, (y + 0.15) * s
        c, sn = math.cos(rot), math.sin(rot)
        pts.append((cx + x * c - y * sn, cy + x * sn + y * c))
    return pts[::-1] if _area(pts) < 0 else pts


def star_pts(cx, cy, R, r=None, n=5, rot=math.pi / 2):
    r = r or R * 0.45
    return [(cx + (R if k % 2 == 0 else r) * math.cos(rot + k * math.pi / n), cy + (R if k % 2 == 0 else r) * math.sin(rot + k * math.pi / n)) for k in range(2 * n)]


def _area(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) / 2


def strokes(bid, layer="Neon"):
    S = []
    if bid != "Community": return S
    if layer == "Neon":
        for sd in (-1, 1):  # rail lines, little wave = friendly
            S.append(([(sd * (0.50 + 0.015 * math.sin(y * 9.0)), y) for y in [-2.05 + k * 0.12 for k in range(35)]], 0.032, False))
        S.append((heart_pts(*HEART_C, 0.27, 36), 0.032, True))
    else:
        S.append((star_pts(*STAR_C, 0.22, 0.10), 0.03, True))
    return S


def dots(bid, layer="Neon"):
    return []
