# SHROOM — Hacked components (rank 7, tier 1), Supercharged core (Crystal pedestal holding a glowing mushroom)
# Read: red caps with cream spots on head and shoulders, cream stem body, dark gills, moss, log-stump backpack,
# shelf-fungus wings with glowing gills.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'shroom', 'core': 'crystal',
    'colors': {'Body': (0.86, 0.15, 0.13), 'Body2': (0.97, 0.90, 0.76), 'Body3': (0.38, 0.66, 0.24),
               'Body4': (0.52, 0.33, 0.18), 'Dark': (0.20, 0.13, 0.10), 'Ring1': (0.97, 0.90, 0.76)},
}
RED, CR, MOSS, WOOD = 'Body', 'Body2', 'Body3', 'Body4'


def cap(g, c, r, h, spots=True, gills=True, glowgills=False, sym=False, zs=1.0):
    """stepped mushroom cap: c = centre of the cap's underside"""
    x, y, z = c
    g.b(RED, x - r, x + r, y, y + h * 0.36, z - r * zs, z + r * zs, sym=sym)
    g.b(RED, x - r * 0.80, x + r * 0.80, y + h * 0.36, y + h * 0.70, z - r * 0.80 * zs, z + r * 0.80 * zs, sym=sym)
    g.b(RED, x - r * 0.48, x + r * 0.48, y + h * 0.70, y + h, z - r * 0.48 * zs, z + r * 0.48 * zs, sym=sym)
    if gills:
        g.b(G if glowgills else D, x - r * 0.86, x + r * 0.86, y - 0.06, y, z - r * 0.86 * zs, z + r * 0.86 * zs, sym=sym)
    if spots:
        s = max(0.07, r * 0.16)
        g.b(CR, x - s, x + s, y + h, y + h + 0.04, z - s, z + s, sym=sym, flat=True)
        g.b(CR, x - s, x + s, y + h * 0.40, y + h * 0.40 + s * 1.6, z + r * 0.80 * zs, z + r * 0.80 * zs + 0.04, sym=sym, flat=True)
        g.b(CR, x + r * 0.42 - s, x + r * 0.42 + s, y + h * 0.08, y + h * 0.08 + s * 1.6, z + r * zs, z + r * zs + 0.04, sym=sym, flat=True)
        g.b(CR, x - r * 0.50 - s, x - r * 0.50 + s, y + h * 0.10, y + h * 0.10 + s * 1.4, z + r * zs, z + r * zs + 0.04, sym=sym, flat=True)
        g.b(CR, x + r * 0.80, x + r * 0.80 + 0.04, y + h * 0.42, y + h * 0.42 + s * 1.6, z - s, z + s, sym=sym, flat=True)
        g.b(CR, x - r * 0.80 - 0.04, x - r * 0.80, y + h * 0.42, y + h * 0.42 + s * 1.6, z - s, z + s, sym=sym, flat=True)
        g.b(CR, x + r * 0.20 - s, x + r * 0.20 + s, y + h * 0.70, y + h * 0.74, z + r * 0.20 - s, z + r * 0.20 + s, sym=sym, flat=True)
        g.b(CR, x + r * 0.70 - s, x + r * 0.70 + s, y + h * 0.36, y + h * 0.40, z - r * 0.40 - s, z - r * 0.40 + s, sym=sym, flat=True)
        g.b(CR, x - r * 0.62 - s, x - r * 0.62 + s, y + h * 0.36, y + h * 0.40, z + r * 0.10 - s, z + r * 0.10 + s, sym=sym, flat=True)


def mini(g, x, y, z, s=1.0, glow=False):
    """little mushroom: stem + cap"""
    g.b(CR, x - 0.07 * s, x + 0.07 * s, y, y + 0.26 * s, z - 0.07 * s, z + 0.07 * s)
    cap(g, (x, y + 0.24 * s, z), 0.20 * s, 0.22 * s, spots=False, gills=True, glowgills=glow)
    g.b(CR, x - 0.05 * s, x + 0.05 * s, y + 0.46 * s, y + 0.48 * s, z - 0.05 * s, z + 0.05 * s, flat=True)


def moss(g, x0, x1, y, z0, z1):
    g.b(MOSS, x0, x1, y, y + 0.08, z0, z1)
    g.b(MOSS, x0 + (x1 - x0) * 0.2, x0 + (x1 - x0) * 0.6, y + 0.08, y + 0.14, z0 + 0.04, z1 - 0.04)


def legs(p, g, R):
    base.legs(g, R, shell=CR, plate=RED, foot='block')
    moss(g, LX - 0.60, LX + 0.30, 0.76, 0.40, 1.10)
    mini(g, LX + 0.70, 2.00, 0.30, 0.9, glow=R.at(1))
    mini(g, LX + 0.68, 1.96, -0.10, 0.6)
    # red spotted toe cap
    g.b(RED, LX - 0.58, LX + 0.58, 0.50, 0.66, 1.08, 1.34)
    for x in (-0.30, 0.20):
        g.f(CR, 'F', 1.34, LX + x - 0.07, LX + x + 0.07, 0.40, 0.54, 0, 0.03, flat=True)


def torso(p, g, R):
    base.torso(g, R, shell=CR, chest=RED, belly=CR)
    # spots on pec plates
    for sx in (-1, 1):
        for (u, v) in ((0.92, 5.42), (1.24, 5.08), (0.86, 4.86)):
            g.b(CR, sx * u - 0.06, sx * u + 0.06, v - 0.06, v + 0.06, 0.92, 0.98, flat=True)
    # mushrooms growing on the chest corners + moss on the collar
    mini(g, 1.24, 5.76, 0.40, 1.0, glow=R.at(1)); mini(g, -1.28, 5.76, 0.30, 0.8)
    mini(g, 1.02, 5.76, 0.52, 0.6)
    moss(g, -0.92, 0.40, 5.98, 0.10, 0.44)
    # dark gill-like ribs on the belly
    for x in (-0.60, 0.60):
        g.f(D, 'F', 0.80, x - 0.03, x + 0.03, 2.70, 3.04, 0, 0.03, flat=True)


def head(p, g, R):
    base.neck(g, R)
    # stem face
    g.b(CR, -0.68, 0.68, 6.12, 7.10, -0.58, 0.58)
    g.b(D, -0.72, 0.72, 6.08, 6.18, -0.62, 0.62)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.14, sx * 0.50))
        g.b(D, x0 - 0.04, x1 + 0.04, 6.50, 6.88, 0.56, 0.62)
        g.b('Eyes', x0, x1, 6.54, 6.84, 0.58, 0.66)
    g.b(D, -0.22, 0.22, 6.30, 6.38, 0.58, 0.64)                                   # mouth
    g.b(RED, -0.34, -0.22, 6.36, 6.44, 0.58, 0.62); g.b(RED, 0.22, 0.34, 6.36, 6.44, 0.58, 0.62)
    # big cap
    cap(g, (0.0, 7.10, -0.04), 1.06, 1.00, spots=True, glowgills=R.at(1))
    g.neon(R.at(1), 'F', 1.02, -0.80, 0.80, 7.16, 7.20)


def arms(p, g, R):
    base.arms(g, R, shell=CR, gaunt=RED)
    # cluster of mushrooms on the outer gauntlet
    mini(g, 2.98, 3.20, 0.20, 1.1, glow=R.at(1)); mini(g, 2.96, 3.10, -0.24, 0.8); mini(g, 2.94, 3.60, -0.02, 0.6)
    g.b(D, 2.84, 3.08, 3.04, 3.14, -0.44, 0.44)
    moss(g, 2.84, 3.10, 3.14, -0.40, 0.40)
    # spots on the gauntlet front
    for (u, v) in ((1.80, 3.64), (2.36, 3.20)):
        g.b(CR, u - 0.07, u + 0.07, v - 0.07, v + 0.07, 0.62, 0.66, flat=True)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CR, layers=1, skip=('side',))
    g.b(D, 1.30, 2.76, 6.40, 6.50, -0.68, 0.68)
    cap(g, (2.16, 6.50, 0.0), 0.86, 0.72, spots=True, glowgills=R.at(1))
    mini(g, 2.86, 5.70, 0.40, 0.7)


def reactor(p, g, R):
    base.reactor(g, R, shell=WOOD)
    # bark ridges + cut log top
    for x in (-0.66, -0.30, 0.10, 0.48):
        g.f(D, 'K', -1.40, x, x + 0.08, 3.70, 5.30, 0, 0.05, flat=True)
    g.b(CR, -0.86, 0.86, 5.42, 5.50, -1.38, -1.00)
    g.b(WOOD, -0.56, 0.56, 5.50, 5.54, -1.30, -1.08, flat=True)
    # mushrooms growing from the log
    mini(g, -0.40, 5.50, -1.20, 1.5, glow=R.at(1)); mini(g, 0.42, 5.50, -1.24, 1.1); mini(g, 0.0, 5.50, -1.10, 0.7)
    mini(g, 0.92, 4.40, -1.30, 0.8)
    moss(g, -0.90, 0.20, 3.56, -1.42, -1.00)
    g.vent('K', -1.40, -0.50, 0.50, 3.86, 4.70, 3, back=G if R.at(1) else D)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(WOOD, 1.06, 1.30, 4.40, 7.20, -1.86, -1.54)                               # stalk
    # three shelf-fungus brackets
    for (y, r, col) in ((4.60, 1.60, RED), (5.70, 1.36, WOOD), (6.70, 1.06, RED)):
        poly = [(1.18 + r * math.cos(a) * 1.0, -1.70 + r * 0.42 * math.sin(a)) for a in [(-math.pi / 2 + math.pi * k / 6) for k in range(7)]]
        g.plate(col, 'XZ', poly, y, y + 0.24)
        g.plate(G if R.at(1) else D, 'XZ', [(1.18 + (u - 1.18) * 0.9, -1.70 + (v + 1.70) * 0.9) for (u, v) in poly], y - 0.06, y)
        g.plate(CR, 'XZ', [(1.18 + (u - 1.18) * 0.55, -1.70 + (v + 1.70) * 0.55) for (u, v) in poly], y + 0.24, y + 0.28)


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.b(CR, -0.16, 0.16, -0.70, 0.30, -0.16, 0.16)                              # stem
        g.b(CR, -0.24, 0.24, -0.70, -0.50, -0.24, 0.24)
        g.b(RED, -0.70, 0.70, 0.30, 0.56, -0.70, 0.70)                              # cap
        g.b(RED, -0.52, 0.52, 0.56, 0.84, -0.52, 0.52)
        g.b(RED, -0.30, 0.30, 0.84, 1.02, -0.30, 0.30)
        g.b(G, -0.62, 0.62, 0.24, 0.30, -0.62, 0.62)                                # glowing gills
        for (x, y, z) in ((0.0, 1.02, 0.0), (0.42, 0.60, 0.52), (-0.46, 0.40, 0.70), (0.70, 0.40, -0.20), (-0.30, 0.70, -0.52)):
            g.b(G, x - 0.08, x + 0.08, y - 0.02, y + 0.06, z - 0.08, z + 0.08)
    corebase.crystal(g, R, body=WOOD, heart=heart)
    g.ring('Ring1', 1.10, 0.06, 0.06, n=12, nodes=0.06)
