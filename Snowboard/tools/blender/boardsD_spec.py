# Snowboard daily-reward board (3d dailylegend, 12.11): DailyLegend "Golden Week" (Legendary, Source = Daily, day 7).
# Same interface as boards4_spec / boardsC_spec (drop-in for boards4_build / boards4_textures helpers).
# Board space: 1 unit = 1 stud. X across (+X toe), Y along (nose +Y), Z up. Origin = base centre.
import math
from boards4_spec import *  # noqa: F401,F403
from boards4_spec import _k, _circ, spline, mirror, densify, inset_outline

SUN_C = (0.0, 2.36)     # nose: centre of the sun-crown arc (deck) and of the 3D spinning sun above it
STAR7 = (0.0, -2.18, 0.24)  # the 7th (big) star on the tail, centre of the wing-ray fan
STARS = [(sd * 0.44, y, 0.125) for y in (1.58, 0.0, -1.52) for sd in (-1, 1)]  # days 1..6 along the rails
RAYS = [(-0.74, -2.80), (-0.42, -2.98), (0.0, -3.04), (0.42, -2.98), (0.74, -2.80)]  # tail fan tips


def _golden():
    # tail: five-point sun-ray fan ("wing rays"); nose: sun crown -- round arch with 3 ray points per side + centre point
    pts = [(0, -3.04, 1), (0.13, -2.72, 1), (0.42, -2.98, 1), (0.50, -2.64, 1), (0.74, -2.80, 1), (0.70, -2.40),
           (0.64, -1.90), (0.61, -1.10), (0.61, 0.0), (0.61, 1.10), (0.63, 1.80), (0.66, 2.20)]
    cx, cy = SUN_C
    for k in range(1, 7):  # 15..90 deg: valleys at odd, tips at even
        a = math.radians(15 * k); r = 0.70 if k % 2 == 0 else 0.56
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a), 1))
    pts[-1] = (0, pts[-1][1], 1)
    return mirror(spline(pts, 0.06))


BOARDS = [dict(Id="DailyLegend", Name="Golden Week", Rarity="Legendary", Source="Daily", out=_golden)]
KICKS = {"DailyLegend": (0.34, 0.30)}
for _b in BOARDS: _b["kick"] = _k(_b["out"], *KICKS[_b["Id"]])
BY_ID = {b["Id"]: b for b in BOARDS}

GOLD, GOLD_L, GOLD_D, ROYAL, WHITE, CREAM = "#FFC83A", "#FFE79A", "#C9861A", "#3A1670", "#FFFFFF", "#FFF4D6"
COL = {
    "DailyLegend": dict(edge=GOLD_L, wall=ROYAL, rim=GOLD, bbase="#2A0F55", bhigh="#5A2AA0", strap=ROYAL,
                        pad="#2A0F55", buckle=GOLD_L, fin=ROYAL, spine=GOLD,
                        x1=GOLD, x2=GOLD_L, x3=GOLD_D, x4=ROYAL, x5=WHITE, x6=CREAM),
}
NEON = {"DailyLegend": "#FFC23A"}    # glowing gold rim (inset outline, crown + fan included)
NEON2 = {"DailyLegend": "#FFF2B8"}   # pale-gold halos around the 7 stars
ANIM = {"DailyLegend": {"Anim1": ("neon", "#FFB52A", 60, "sun disc above the nose, spins in its own plane (axis = nose)")}}
BOB = {("DailyLegend", "Anim1"): (0.04, 2.6)}
HUE = {}


def star_pts(cx, cy, R, r=None, n=5, rot=math.pi / 2):
    r = r or R * 0.45
    return [(cx + (R if k % 2 == 0 else r) * math.cos(rot + k * math.pi / n), cy + (R if k % 2 == 0 else r) * math.sin(rot + k * math.pi / n)) for k in range(2 * n)]


def sun_pts(R, r, n=12):
    return [((R if k % 2 == 0 else r) * math.cos(math.pi / 2 + k * math.pi / n), (R if k % 2 == 0 else r) * math.sin(math.pi / 2 + k * math.pi / n)) for k in range(2 * n)]


def strokes(bid, layer="Neon"):
    S = []
    if bid != "DailyLegend": return S
    if layer == "Neon":
        S.append((inset_outline(outline(BY_ID[bid]), 0.055)[::2], 0.034, True))
    else:
        for x, y, r in STARS + [STAR7]:
            S.append((star_pts(x, y, r * 1.42, r * 0.70), 0.026, True))
    return S


def dots(bid, layer="Neon"):
    return []
