# Snowboard boards v4 (Secret Case + Robux boards). Reuses v3 helpers; adds Neon2 + Anim parts.
# Board space: 1 unit = 1 stud. X across (+X toe), Y along (nose +Y), Z up. Origin = base centre.
import math
from boards3_spec import (L, HL, FOOT_Y, STANCE, T_EDGE, T_WALL, T_TOP, INSET, ATLAS, TOP_PX, BASE_PX, SW_PX, UX, UY,
                          SWATCH_ROWS, SWATCH_COLS, SW, swatch_uv, top_uv, base_uv, spline, mirror, _dedupe, polar,
                          inset_outline, densify)


# ---------------------------------------------------------------- outlines (right side, tail -> nose)
def _viper():
    return mirror(spline([(0, -3.00, 1), (0.12, -2.88), (0.20, -2.55), (0.30, -2.20), (0.46, -1.80), (0.58, -1.35),
                          (0.62, -0.8), (0.62, 0.2), (0.60, 1.10), (0.52, 1.55), (0.50, 1.72, 1), (0.66, 1.92),
                          (0.82, 2.20), (0.84, 2.45), (0.66, 2.74), (0.36, 2.92), (0, 2.97)], 0.07))


def _kraken():
    return mirror(spline([(0, -2.25, 1), (0.10, -2.62), (0.18, -3.00, 1), (0.30, -2.62), (0.40, -2.38, 1), (0.56, -2.70),
                          (0.66, -2.92, 1), (0.72, -2.45), (0.68, -1.90), (0.64, -1.30), (0.62, -0.4), (0.62, 0.8),
                          (0.60, 1.55), (0.56, 1.82, 1), (0.92, 2.02, 1), (0.74, 2.38), (0.42, 2.76), (0, 3.06)], 0.07))


def _mecha():
    pts = [(0, -2.84), (0.42, -2.84), (0.72, -2.52), (0.72, -2.04), (0.60, -1.94), (0.66, -1.50), (0.66, -0.56),
           (0.76, -0.42), (0.76, 0.42), (0.66, 0.56), (0.66, 1.50), (0.60, 1.94), (0.72, 2.04), (0.72, 2.46),
           (0.46, 2.86), (0, 2.96)]
    return mirror(pts)


def _whale():
    return mirror(spline([(0, -2.50, 1), (0.34, -2.66), (0.86, -3.00, 1), (0.74, -2.60), (0.44, -2.22), (0.30, -2.02, 1),
                          (0.44, -1.66), (0.58, -1.15), (0.64, -0.55), (0.66, -0.10, 1), (1.12, -0.42, 1), (1.04, -0.12),
                          (0.72, 0.45, 1), (0.72, 1.20), (0.70, 1.90), (0.60, 2.42), (0.38, 2.80), (0, 2.94)], 0.07))


def _reaper():
    right = spline([(0, -2.86), (0.40, -2.80), (0.62, -2.52), (0.60, -2.16), (0.47, -1.96, 1), (0.56, -1.80, 1),
                    (0.63, -1.20), (0.64, 0.20), (0.62, 1.40), (0.52, 2.10), (0.30, 2.70), (-0.10, 3.04), (-0.62, 3.10),
                    (-1.12, 2.92), (-1.40, 2.52, 1)], 0.07)
    left = spline([(-1.40, 2.52, 1), (-1.04, 2.64), (-0.76, 2.50), (-0.62, 2.20), (-0.64, 1.40), (-0.66, 0.20), (-0.63, -1.20),
                   (-0.56, -1.80, 1), (-0.47, -1.96, 1), (-0.60, -2.16), (-0.62, -2.52), (-0.40, -2.80), (0, -2.86)], 0.07)
    return _dedupe(right + left)


def _seraph():
    return mirror(spline([(0, -2.98, 1), (0.30, -2.62), (0.54, -2.10), (0.64, -1.40), (0.62, -0.20), (0.66, 0.70),
                          (0.62, 1.50), (0.48, 2.20), (0.26, 2.72), (0, 3.06)], 0.07))


def _phantom():
    return mirror(spline([(0, -2.40, 1), (0.14, -2.96, 1), (0.28, -2.48, 1), (0.44, -2.90, 1), (0.56, -2.32, 1),
                          (0.70, -2.72, 1), (0.68, -1.90), (0.62, -1.00), (0.62, 0.40), (0.66, 1.40), (0.70, 2.10),
                          (0.58, 2.62), (0.32, 2.90), (0, 2.96)], 0.07))


def _celestial():
    return mirror(spline([(0, -2.24, 1), (0.30, -2.40), (0.54, -2.70), (0.66, -3.00, 1), (0.74, -2.50), (0.70, -1.80),
                          (0.64, -0.80), (0.62, 0.40), (0.64, 1.30), (0.68, 1.72, 1), (0.98, 1.94, 1), (0.60, 2.06, 1),
                          (0.70, 2.44, 1), (0.40, 2.40, 1), (0.30, 2.76, 1), (0.16, 2.52, 1), (0, 3.08, 1)], 0.07))


def _k(out, kn, kt):
    pts = out(); ne = max(p[1] for p in pts); te = -min(p[1] for p in pts)
    return (1.85, ne, kn, 1.85, te, kt)


BOARDS = [
    dict(Id="NeonViper", Name="Neon Viper", Rarity="Epic", Source="Robux", out=_viper),
    dict(Id="Kraken", Name="Abyss Kraken", Rarity="Legendary", Source="Case", out=_kraken),
    dict(Id="Mecha", Name="Mecha Core", Rarity="Legendary", Source="Case", out=_mecha),
    dict(Id="GalaxyWhale", Name="Galaxy Whale", Rarity="Mythic", Source="Case", out=_whale),
    dict(Id="VoidReaper", Name="Void Reaper", Rarity="Mythic", Source="Case", out=_reaper),
    dict(Id="Phantom", Name="Phantom", Rarity="Mythic", Source="Robux", out=_phantom),
    dict(Id="Celestial", Name="Celestial", Rarity="Mythic", Source="Robux", out=_celestial),
    dict(Id="Seraph", Name="Prism Seraph", Rarity="Secret", Source="Case", out=_seraph),
]
KICKS = {"NeonViper": (0.34, 0.24), "Kraken": (0.34, 0.30), "Mecha": (0.22, 0.20), "GalaxyWhale": (0.30, 0.38),
         "VoidReaper": (0.36, 0.24), "Phantom": (0.30, 0.34), "Celestial": (0.34, 0.30), "Seraph": (0.36, 0.32)}
for _b in BOARDS: _b["kick"] = _k(_b["out"], *KICKS[_b["Id"]])
BY_ID = {b["Id"]: b for b in BOARDS}

COL = {  # swatches (x1..x6 extras)
    "NeonViper":   dict(edge="#1A2A1E", wall="#0F1A12", rim="#39FF6A", bbase="#101814", bhigh="#1C2A20", strap="#39FF6A", pad="#101814", buckle="#D8DEE8", fin="#0F1A12", spine="#39FF6A", x1="#F4F7EC", x2="#B8FF4F", x3="#1E3A26", x4="#FFE14A", x5="#0B120D", x6="#FFFFFF"),
    "Kraken":      dict(edge="#2A1430", wall="#5A1A4E", rim="#FF8FB8", bbase="#1A1030", bhigh="#3A1A48", strap="#3DFFE0", pad="#1A1030", buckle="#D8DEE8", fin="#8A2A6E", spine="#3DFFE0", x1="#D24A96", x2="#FF9AC0", x3="#5A1A4E", x4="#FFC8DA", x5="#2A0E26", x6="#FFE14A"),
    "Mecha":       dict(edge="#9AA4B2", wall="#2A303C", rim="#FFC23D", bbase="#1E222B", bhigh="#3A4150", strap="#FFC23D", pad="#1E222B", buckle="#D8DEE8", fin="#59616F", spine="#4FD8FF", x1="#59616F", x2="#FFC23D", x3="#2A303C", x4="#C9D1DC", x5="#14171D", x6="#E8402E"),
    "GalaxyWhale": dict(edge="#C9D1FF", wall="#2A1E6E", rim="#8FE8FF", bbase="#120E38", bhigh="#2A1E6E", strap="#FF7AD9", pad="#120E38", buckle="#E6E0FF", fin="#3A2C8E", spine="#8FE8FF", x1="#3A2C8E", x2="#5A46C8", x3="#1C1650", x4="#FF7AD9", x5="#E6E0FF", x6="#8FE8FF"),
    "VoidReaper":  dict(edge="#C8B8E8", wall="#1A0F2E", rim="#B04CFF", bbase="#100A1C", bhigh="#22163A", strap="#B04CFF", pad="#100A1C", buckle="#C8B8E8", fin="#22163A", spine="#7CFF4F", x1="#E8E0CC", x2="#B8AE96", x3="#22163A", x4="#3A2A5A", x5="#0A0612", x6="#7CFF4F"),
    "Phantom":     dict(edge="#9FD8D0", wall="#0E2A2E", rim="#7FFFE8", bbase="#0A161C", bhigh="#123038", strap="#7FFFE8", pad="#0A161C", buckle="#D8F8F4", fin="#123038", spine="#7FFFE8", x1="#0E2A2E", x2="#1C4A50", x3="#060E12", x4="#C7A6FF", x5="#D8F8F4", x6="#FFFFFF"),
    "Celestial":   dict(edge="#F2D27A", wall="#1E1A5E", rim="#FFD86B", bbase="#14123E", bhigh="#2A2478", strap="#FFD86B", pad="#14123E", buckle="#F2D27A", fin="#2A2478", spine="#5CF2FF", x1="#F2C24A", x2="#FFE9A8", x3="#5CB8FF", x4="#FF7A5C", x5="#B58CFF", x6="#7CFFB0"),
    "Seraph":      dict(edge="#F2D27A", wall="#FFF8EC", rim="#F2D27A", bbase="#F4EEE2", bhigh="#FFFFFF", strap="#F2D27A", pad="#E8DCC4", buckle="#F2D27A", fin="#FFFFFF", spine="#F2D27A", x1="#FFFFFF", x2="#F2D27A", x3="#FF8FD0", x4="#7FE8FF", x5="#FFE58A", x6="#B58CFF"),
}

# neon colours (Roblox Neon parts); hue-cycle ones listed in HUE
NEON = {"NeonViper": "#39FF6A", "Kraken": "#3DFFE0", "Mecha": "#4FD8FF", "GalaxyWhale": "#8FE8FF",
        "VoidReaper": "#B04CFF", "Phantom": "#7FFFE8", "Celestial": "#FFD86B", "Seraph": "#FFE9A8"}
NEON2 = {"NeonViper": "#FFE14A", "Kraken": "#FFE14A", "Mecha": "#FF8A1F", "GalaxyWhale": "#FF7AD9",
         "VoidReaper": "#7CFF4F", "Phantom": "#C7A6FF", "Celestial": "#5CF2FF", "Seraph": "#9FF4FF"}
# animated parts: name -> (material "neon"/"atlas", neon hex or None, spin deg/s about model Up, note)
ANIM = {
    "Mecha":     {"Anim1": ("atlas", None, 540, "turbine rotor between the bindings")},
    "Celestial": {"Anim1": ("atlas", None, 45, "orbit ring with 4 planets around the nose star")},
    "Seraph":    {"Anim1": ("neon", "#FFE58A", 90, "halo above the nose"),
                  "Anim2": ("atlas", None, -120, "rainbow prism above the tail (also bob 0.08 up/down)")},
}
HUE = {"Celestial": ("Neon", "Neon2"), "Seraph": ("Neon",)}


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


def _circ(x, y, r, n=14):
    return [(x + r * math.cos(2 * math.pi * k / n), y + r * math.sin(2 * math.pi * k / n)) for k in range(n)]


def strokes(bid, layer="Neon"):
    """neon inlays on the top: list of (points, width, closed); dots via dots()"""
    S = []
    if bid == "NeonViper":
        if layer == "Neon":
            zz = [(0.20 * (1 if i % 2 else -1) * (0.45 if y < -1.9 else 1.0), y) for i, y in enumerate([-2.55 + k * 0.30 for k in range(15)])]
            S.append((densify(zz, 0.06), 0.06, False))
            for sd in (-1, 1): S.append((densify([(sd * 0.56, -1.5), (sd * 0.58, 1.2)], 0.12), 0.035, False))
    elif bid == "Kraken":
        if layer == "Neon":
            for sd in (-1, 1):
                S.append((densify([(sd * 0.48, -1.7), (sd * 0.50, -0.6), (sd * 0.50, 0.6), (sd * 0.46, 1.6)], 0.10), 0.035, False))
    elif bid == "Mecha":
        if layer == "Neon":
            S.append((_circ(0, 0, 0.50, 28), 0.05, True))
            for sd in (-1, 1):
                for y in (1.62, 1.78, -1.62, -1.78): S.append((densify([(sd * 0.18, y), (sd * 0.48, y)], 0.08), 0.045, False))
            S.append((densify([(0, 2.15), (0, 2.65)], 0.08), 0.05, False))
    elif bid == "GalaxyWhale":
        if layer == "Neon":
            stars = [(-0.30, 1.75), (0.10, 1.35), (0.38, 0.90), (0.15, 0.25), (-0.30, -0.35), (-0.05, -1.45), (0.30, -1.90), (0.10, -2.30)]
            S.append((densify(stars, 0.08), 0.022, False))
            S.append((densify([(0.38, 0.90), (0.62, 0.55)], 0.08), 0.022, False))
    elif bid == "VoidReaper":
        if layer == "Neon":
            S.append((densify([(-0.52, -1.75), (-0.55, -0.6), (-0.56, 0.6), (-0.54, 1.5), (-0.52, 2.15), (-0.78, 2.42), (-1.06, 2.52), (-1.32, 2.52)], 0.07), 0.055, False))
            for y in (-0.9, -0.2, 0.5, 1.2):  # runes
                S.append((densify([(0.05, y - 0.16), (0.22, y), (0.05, y + 0.16), (0.12, y)], 0.04), 0.03, False))
    elif bid == "Phantom":
        if layer == "Neon":
            for sd in (-1, 1):  # soul swirls
                S.append(([(sd * (0.30 + 0.16 * math.sin(y * 2.4)), y) for y in [-1.9 + k * 0.08 for k in range(40)]], 0.035, False))
    elif bid == "Celestial":
        if layer == "Neon":
            star = [(0, 2.92), (0.14, 2.50), (0.36, 2.34), (0.56, 2.38), (0.50, 2.06), (0.82, 1.94), (0.50, 1.84), (0.26, 1.70),
                    (0, 1.62), (-0.26, 1.70), (-0.50, 1.84), (-0.82, 1.94), (-0.50, 2.06), (-0.56, 2.38), (-0.36, 2.34), (-0.14, 2.50)]
            S.append((star, 0.04, True))
        else:
            S.append((_circ(0, 0, 0.46, 32), 0.03, True))
            moon = [(0.55 * math.cos(a), -2.05 + 0.55 * math.sin(a)) for a in [math.radians(200 + k * 7) for k in range(21)]]
            S.append((moon, 0.045, False))
    elif bid == "Seraph":
        if layer == "Neon":
            S.append((inset_outline(outline(BY_ID["Seraph"]), 0.06)[::2], 0.035, True))
        else:
            for y in (-1.75, 0.0, 1.75):
                S.append(([(0, y + 0.22), (0.12, y), (0, y - 0.22), (-0.12, y)], 0.035, True))
    return S


def dots(bid, layer="Neon"):
    D = []
    if bid == "NeonViper" and layer == "Neon2":
        D += [(-0.30, 2.48, 0.07), (0.30, 2.48, 0.07)]
    elif bid == "Kraken":
        if layer == "Neon":
            for k, y in enumerate((-1.45, -1.0, -0.4, 0.2, 0.8, 1.35)):
                for sd in (-1, 1): D.append((sd * (0.30 if k % 2 else 0.20), y, 0.05))
            for sd in (-1, 1): D += [(sd * 0.18, -2.55, 0.035), (sd * 0.60, -2.55, 0.035)]
        else:
            D += [(-0.30, 2.10, 0.09), (0.30, 2.10, 0.09)]
    elif bid == "GalaxyWhale" and layer == "Neon":
        for p in [(-0.30, 1.75), (0.10, 1.35), (0.38, 0.90), (0.15, 0.25), (-0.30, -0.35), (-0.05, -1.45), (0.30, -1.90), (0.10, -2.30), (0.62, 0.55)]:
            D.append((p[0], p[1], 0.05))
    elif bid == "VoidReaper" and layer == "Neon2":
        pass  # skull eyes are 3D (extras)
    elif bid == "Phantom" and layer == "Neon":
        D += [(-0.24, 2.30, 0.10), (0.24, 2.30, 0.10)]
    elif bid == "Celestial" and layer == "Neon2":
        for p in [(-0.35, 0.95), (-0.15, 1.20), (0.25, 1.05), (0.42, 1.30), (-0.40, -1.10), (0.30, -0.95), (0.05, -1.40)]:
            D.append((p[0], p[1], 0.035))
    elif bid == "Seraph" and layer == "Neon2":
        D += [(0, 2.55, 0.05), (0, -2.40, 0.05)]
    return D
