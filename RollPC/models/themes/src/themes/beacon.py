# BEACON — Supercharged components (rank 5, tier 0), Epic core (Fusion Reactor = rotating gyrophare lamp)
# Read: safety-yellow housings, red warning-lamp domes in wire cages, chrome reflectors, black/yellow hazard
# stripes, road-barrier boards. Tier 0: clean blocky build, red lens paint instead of neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'beacon', 'core': 'reactor',
    'colors': {'Body': (1.00, 0.76, 0.08), 'Body2': (0.95, 0.16, 0.12), 'Body3': (0.80, 0.83, 0.88),
               'Body4': (0.97, 0.96, 0.94), 'Dark': (0.10, 0.10, 0.12), 'Ring1': (0.80, 0.83, 0.88)},
}
Y, RED, CHR, WH = 'Body', 'Body2', 'Body3', 'Body4'


def stripes(g, face, pl, u0, u1, v0, v1, n, t=0.04, sym=False):
    """yellow/black diagonal hazard band (theme paint, not rarity accent)"""
    g.hazard(face, pl, u0, u1, v0, v1, n, t=t, k1=Y, k2=D, sym=sym)


def lamp(g, c, r, h, cage=True, lens=RED, glow=False):
    """warning lamp: chrome base ring, red stepped dome, dark wire cage, top cap"""
    x, y, z = c
    g.b(D, x - r * 1.10, x + r * 1.10, y, y + 0.08, z - r * 1.10, z + r * 1.10)
    g.b(CHR, x - r, x + r, y + 0.08, y + 0.16, z - r, z + r)
    g.vcone(lens, (x, 0, z), r * 0.92, r * 0.55, y + 0.16, y + 0.16 + h, n=3)
    g.b(lens, x - r * 0.40, x + r * 0.40, y + 0.16 + h, y + 0.22 + h, z - r * 0.40, z + r * 0.40)
    g.b(CHR if not glow else G, x - r * 0.30, x + r * 0.30, y + 0.30, y + 0.16 + h * 0.75, z + r * 0.70, z + r * 0.92)   # reflector glint
    if cage:
        for sx in (-1, 1):
            g.b(D, x + sx * r * 0.98 - 0.035, x + sx * r * 0.98 + 0.035, y + 0.16, y + 0.20 + h, z - 0.035, z + 0.035)
            g.b(D, x - 0.035, x + 0.035, y + 0.16, y + 0.20 + h, z + sx * r * 0.98 - 0.035, z + sx * r * 0.98 + 0.035)
        g.b(D, x - r, x + r, y + 0.16 + h * 0.55, y + 0.22 + h * 0.55, z - r, z + r)
    g.b(D, x - 0.06, x + 0.06, y + 0.22 + h, y + 0.30 + h, z - 0.06, z + 0.06)


def legs(p, g, R):
    def boot(g, R):
        g.b(Y, LX - 0.66, LX + 0.66, 0.20, 0.74, -0.86, 1.16)
        stripes(g, 'F', 1.16, LX - 0.60, LX + 0.60, 0.26, 0.66, 4)
        g.b(D, LX - 0.70, LX + 0.70, 0.74, 0.82, -0.88, 1.18)
        g.b(RED, LX - 0.16, LX + 0.16, 0.82, 0.94, 0.70, 1.02)                          # toe lamp
    base.legs(g, R, shell=Y, plate=WH, foot=boot, skip=('shinplate', 'kneecap'))
    # shin = road barrier post: white/red reflective bands, lamp on the knee
    for k, y0 in enumerate((1.12, 1.36, 1.60)):
        g.b(RED if k % 2 == 0 else WH, LX - 0.66, LX + 0.66, y0, y0 + 0.24, -0.64, 0.68)
    g.b(D, LX - 0.68, LX + 0.68, 1.84, 1.90, -0.66, 0.70)
    lamp(g, (LX, 1.90, 0.56), 0.24, 0.28, cage=True)
    g.b(Y, LX - 0.46, LX + 0.46, 1.86, 2.16, 0.44, 0.60)
    stripes(g, 'S', LX + 0.60, -0.50, 0.50, 2.24, 2.70, 3)


def torso(p, g, R):
    base.torso(g, R, shell=Y, chest=WH, belly=CHR)
    stripes(g, 'F', 0.66, -1.04, 1.04, 2.76, 3.08, 7)                               # hazard belt
    # light-bar across the collar: chrome bar with 2 red lamps + amber centre
    g.b(D, -1.10, 1.10, 5.94, 6.04, 0.10, 0.62)
    g.b(CHR, -1.04, 1.04, 6.04, 6.14, 0.14, 0.58)
    for x in (-0.74, 0.74):
        g.b(RED, x - 0.26, x + 0.26, 6.14, 6.34, 0.20, 0.52)
        g.b(WH, x - 0.10, x + 0.10, 6.18, 6.30, 0.52, 0.55, flat=True)


def head(p, g, R):
    base.neck(g, R)
    # lamp housing (head) with a big caged red dome on top = the beacon
    g.b(Y, -0.74, 0.74, 6.12, 6.96, -0.62, 0.58)
    g.b(D, -0.78, 0.78, 6.08, 6.16, -0.66, 0.62)
    g.b(D, -0.62, 0.62, 6.38, 6.80, 0.58, 0.64)                                     # visor
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.12, sx * 0.52))
        g.b('Eyes', x0, x1, 6.48, 6.70, 0.60, 0.68)
    g.b(CHR, -0.50, 0.50, 6.20, 6.30, 0.58, 0.64)                                   # grille
    for x in (-0.32, -0.10, 0.12, 0.34):
        g.b(D, x - 0.04, x + 0.04, 6.20, 6.30, 0.62, 0.66, flat=True)
    stripes(g, 'S', 0.74, -0.50, 0.46, 6.20, 6.50, 3, sym=True)
    lamp(g, (0.0, 6.96, -0.02), 0.56, 0.84, cage=True)
    # side mini-lamps (ears)
    for sx in (-1, 1):
        g.b(D, sx * 0.74, sx * 0.86, 6.40, 6.84, -0.24, 0.24)
        g.b(RED, sx * 0.86, sx * 0.98, 6.46, 6.78, -0.18, 0.18)
    g.vent('K', -0.62, -0.40, 0.40, 6.30, 6.80, 3, back=D)


def arms(p, g, R):
    base.arms(g, R, shell=Y, gaunt=Y, skip=('gauntside', 'gauntfront'))
    # forearm = handheld spotlight: chrome bezel + lens on the outer side, hazard band on the front
    g.b(D, 2.74, 2.84, 2.92, 3.88, -0.56, 0.56)
    g.b(CHR, 2.84, 2.92, 2.98, 3.82, -0.50, 0.50)
    g.b(WH, 2.92, 2.98, 3.08, 3.72, -0.40, 0.40)
    g.b(D, 2.96, 3.00, 3.38, 3.42, -0.40, 0.40, flat=True)
    g.b(D, 2.96, 3.00, 3.08, 3.72, -0.02, 0.02, flat=True)
    stripes(g, 'F', 0.62, 1.50, 2.70, 2.96, 3.84, 4)
    lamp(g, (2.09, 3.96, -0.10), 0.20, 0.22, cage=False)                             # elbow lamp


def shoulders(p, g, R):
    base.shoulders(g, R, shell=Y, layers=1, skip=('side',))
    stripes(g, 'S', 2.84, -0.66, 0.66, 5.70, 6.30, 4)
    lamp(g, (2.04, 6.50, 0.0), 0.40, 0.46, cage=True)


def reactor(p, g, R):
    base.reactor(g, R, shell=Y)
    stripes(g, 'K', -1.40, -0.80, 0.80, 3.70, 4.00, 6)
    # siren horn speaker (dark cone with chrome rim)
    g.b(CHR, -0.50, 0.50, 4.20, 5.20, -1.48, -1.40)
    g.vcone(D, (0.0, 0, -1.50), 0.40, 0.16, 4.30, 5.10, n=3, zs=0.10)
    g.b(D, -0.44, 0.44, 4.26, 5.14, -1.56, -1.48)
    for y in (4.40, 4.60, 4.80, 5.00):
        g.b(CHR, -0.36, 0.36, y, y + 0.05, -1.60, -1.56, flat=True)
    lamp(g, (0.0, 5.42, -1.18), 0.34, 0.40, cage=True)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # road-barrier boards on a chrome post: two striped boards (red/white)
    g.b(Y, 1.08, 1.26, 4.80, 6.80, z - 0.10, z + 0.10)
    for (y, x1) in ((6.30, 3.10), (5.40, 2.70)):
        g.b(D, 1.16, x1 + 0.04, y - 0.04, y + 0.48, z - 0.06, z + 0.06)
        n = 4
        w = (x1 - 1.20) / n
        for i in range(n):
            g.b(RED if i % 2 == 0 else WH, 1.20 + i * w, 1.20 + (i + 1) * w, y, y + 0.44, z - 0.08, z + 0.08)
    lamp(g, (1.17, 6.80, z), 0.22, 0.26, cage=False)


def core(p, g, R):
    import corebase
    def dome(g, R):
        # red warning dome with chrome reflector blade inside
        g.vsphere(RED, (0, 0.10, 0), (0.46, 0.62, 0.46), n=4)
        g.b(CHR, -0.06, 0.06, -0.40, 0.56, -0.30, 0.30)
        g.b(G, -0.20, 0.20, -0.10, 0.30, 0.44, 0.50)
    corebase.reactor(g, R, body=Y, heart=dome)
    corebase.reactor_ring(g, R)
