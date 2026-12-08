# Snowboard Weekly-shop boards (3d weekly, 11.11): WeeklyAurora, WeeklyCandy, WeeklyTiger.
# Same interface as boards4_spec (drop-in for boards4_build / boards4_textures helpers).
# Board space: 1 unit = 1 stud. X across (+X toe), Y along (nose +Y), Z up. Origin = base centre.
import math
from boards4_spec import *  # noqa: F401,F403  (geometry constants, uv helpers, spline/mirror, kick_profile, outline, _k)
from boards4_spec import _k, _circ, spline, mirror, densify, inset_outline


# ---------------------------------------------------------------- outlines (right side, tail -> nose)
def _aurora():
    # swallow-tail like curtain ends, gently waving rails, ice-crystal barbs at the nose
    return mirror(spline([(0, -2.52, 1), (0.20, -2.76), (0.40, -3.02, 1), (0.56, -2.72), (0.66, -2.30), (0.62, -1.96),
                          (0.67, -1.55), (0.62, -1.05), (0.64, -0.40), (0.62, 0.40), (0.64, 1.05), (0.60, 1.50),
                          (0.60, 1.82, 1), (0.92, 2.02, 1), (0.64, 2.18, 1), (0.56, 2.55), (0.34, 2.86), (0, 3.08, 1)], 0.07))


def _candy():
    # wrapped bonbon: round body, pinched twists, zig-zag wrapper fans at both ends
    return mirror(spline([(0, -2.82, 1), (0.16, -3.00, 1), (0.32, -2.84, 1), (0.50, -3.02, 1), (0.66, -2.84, 1),
                          (0.86, -2.98, 1), (0.76, -2.58), (0.40, -2.28, 1), (0.58, -2.04), (0.66, -1.55), (0.68, -0.6),
                          (0.68, 0.6), (0.66, 1.55), (0.58, 2.04), (0.40, 2.28, 1), (0.76, 2.58), (0.86, 2.98, 1),
                          (0.66, 2.84, 1), (0.50, 3.02, 1), (0.32, 2.84, 1), (0.16, 3.00, 1), (0, 2.82, 1)], 0.07))


def _tiger():
    # tiger head nose with pointed ears, claw-spike tail
    return mirror(spline([(0, -2.66, 1), (0.18, -3.02, 1), (0.30, -2.60, 1), (0.48, -2.94, 1), (0.58, -2.44, 1),
                          (0.72, -2.70, 1), (0.70, -2.10), (0.64, -1.50), (0.62, -0.60), (0.62, 0.60), (0.64, 1.40),
                          (0.64, 1.78, 1), (0.96, 2.30, 1), (0.62, 2.34, 1), (0.54, 2.66), (0.30, 2.92), (0, 2.98)], 0.07))


BOARDS = [
    dict(Id="WeeklyAurora", Name="Polar Light", Rarity="Epic", Source="Weekly", out=_aurora),
    dict(Id="WeeklyCandy", Name="Candy Rush", Rarity="Epic", Source="Weekly", out=_candy),
    dict(Id="WeeklyTiger", Name="Tiger Claw", Rarity="Legendary", Source="Weekly", out=_tiger),
]
KICKS = {"WeeklyAurora": (0.36, 0.30), "WeeklyCandy": (0.30, 0.30), "WeeklyTiger": (0.36, 0.28)}
for _b in BOARDS: _b["kick"] = _k(_b["out"], *KICKS[_b["Id"]])
BY_ID = {b["Id"]: b for b in BOARDS}

COL = {
    "WeeklyAurora": dict(edge="#BFF4FF", wall="#0B2B45", rim="#7DFFD8", bbase="#071A2E", bhigh="#123A5A", strap="#3DFFB0", pad="#071A2E", buckle="#DDF6FF", fin="#0B2B45", spine="#3DFFB0", x1="#E8FBFF", x2="#9FE8FF", x3="#123A5A", x4="#BFF4FF", x5="#0A1626", x6="#FFFFFF"),
    "WeeklyCandy":  dict(edge="#FFFFFF", wall="#FF5FA8", rim="#FFFFFF", bbase="#FFE3F1", bhigh="#FFFFFF", strap="#FF4FA0", pad="#FFE3F1", buckle="#FFFFFF", fin="#FF5FA8", spine="#6BFFE1", x1="#FF3B5C", x2="#FFD23B", x3="#3BE07A", x4="#FF4FA0", x5="#FFC2E2", x6="#4FB8FF"),
    "WeeklyTiger":  dict(edge="#1A0E08", wall="#E85A0E", rim="#FFB23D", bbase="#120A06", bhigh="#2A1A10", strap="#FF7A1A", pad="#120A06", buckle="#FFE2B8", fin="#1A0E08", spine="#FF5A1F", x1="#FF8A1F", x2="#FFF4E6", x3="#FF8FA0", x4="#1A0E08", x5="#14100C", x6="#F4EAD2"),
}

NEON = {"WeeklyAurora": "#3DFFB0", "WeeklyCandy": "#FF4FD8", "WeeklyTiger": "#FF5A1F"}
NEON2 = {"WeeklyAurora": "#D8F6FF", "WeeklyCandy": "#6BFFE1", "WeeklyTiger": "#FFD23B"}
# animated parts: name -> (material "neon"/"atlas", neon hex or None, spin deg/s about model Up, note)
ANIM = {
    "WeeklyAurora": {"Anim1": ("neon", "#BDF4FF", 60, "ice snowflake above the nose (bob 0.06, 2.5 s)")},
    "WeeklyCandy":  {"Anim1": ("atlas", None, 120, "peppermint swirl disc on the nose"),
                     "Anim2": ("atlas", None, -120, "peppermint swirl disc on the tail")},
}
BOB = {("WeeklyAurora", "Anim1"): (0.06, 2.5)}
HUE = {"WeeklyAurora": {"Neon": (8.0, 0.0)}, "WeeklyCandy": {"Neon2": (3.0, 0.0)}}

# peppermint disc centres (texture paints the swirl here; the disc top uses top_uv)
MINTS = {"Anim1": (0.0, 1.92, 0.30), "Anim2": (0.0, -1.92, 0.30)}


def slashes():
    """Tiger claw slashes across the deck centre: list of (pts, widths) (tapered, both ends sharp)"""
    out = []
    for k in range(3):
        o = (k - 1) * 0.24
        pts = [(-0.50 + t * 1.0, 0.62 + o - t * 1.10 + 0.08 * math.sin(t * math.pi)) for t in [i / 14 for i in range(15)]]
        w = [0.012 + 0.07 * math.sin(math.pi * i / 14) ** 0.8 for i in range(15)]
        out.append((pts, w))
    return out


def curtain_h(u, sd):
    """aurora curtain top edge height above the deck at board y = u"""
    return 0.16 + 0.12 * math.sin((u + 1.5) * 5.2 + (0.8 if sd > 0 else 0)) + 0.10 * (1 - abs(u + 2.05) / 0.55)


def strokes(bid, layer="Neon"):
    S = []
    if bid == "WeeklyAurora":
        if layer == "Neon":
            for sd in (-1, 1):
                S.append(([(sd * (0.52 + 0.04 * math.sin(y * 4.0)), y) for y in [-1.45 + k * 0.08 for k in range(38)]], 0.035, False))
        else:
            star = []
            for k in range(8):
                a = math.pi / 2 + k * math.pi / 4; r = 0.20 if k % 2 == 0 else 0.07
                star.append((r * math.cos(a), 2.45 + r * math.sin(a)))
            S.append((star, 0.03, True))
    elif bid == "WeeklyCandy":
        if layer == "Neon":
            for sd in (-1, 1):
                S.append((densify([(sd * 0.50, -2.12), (sd * 0.58, -1.55), (sd * 0.59, -0.6), (sd * 0.59, 0.6), (sd * 0.58, 1.55), (sd * 0.50, 2.12)], 0.10), 0.04, False))
        else:
            import random
            rnd = random.Random(7)
            spots = [(-0.30, 0.55), (0.28, 0.40), (-0.18, -0.50), (0.34, -0.62), (0.05, 0.20), (-0.36, -0.10), (0.40, 0.05),
                     (-0.40, 1.40), (0.42, 1.35), (-0.42, -1.40), (0.40, -1.32), (0.0, 1.45), (0.0, -1.48),
                     (-0.20, 1.20), (0.22, -1.20)]
            for x, y in spots:
                a = rnd.uniform(0, math.pi); d = 0.06
                S.append(([(x - d * math.cos(a), y - d * math.sin(a)), (x + d * math.cos(a), y + d * math.sin(a))], 0.032, False))
    elif bid == "WeeklyTiger":
        if layer == "Neon":
            for sd in (-1, 1):  # glowing rail fangs on the tail section
                S.append((densify([(sd * 0.54, -1.45), (sd * 0.58, -2.05), (sd * 0.62, -2.42)], 0.08), 0.03, False))
    return S


def dots(bid, layer="Neon"):
    D = []
    if bid == "WeeklyAurora" and layer == "Neon2":
        for p in [(-0.32, 1.35), (0.30, 1.62), (0.14, 1.10), (-0.20, -1.25), (0.28, -1.55), (-0.05, -1.75), (0.38, 0.95)]:
            D.append((p[0], p[1], 0.03))
    return D
