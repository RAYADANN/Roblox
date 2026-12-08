# HARDHAT — Zero-Day components (rank 11, tier 1), Encrypted core (Power cell = power-tool battery with a hard hat)
# Read: construction-site worker bot — safety-yellow HARD HAT head with headlamp, hi-vis orange vest with silver
# reflective stripes, tool belt, denim legs + steel-toe work boots, orange pads with a rotating amber beacon,
# cement-mixer drum on the back, yellow lattice crane jibs with hooks as wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc
from w2clib import cyl
from w3flib import lattice

THEME = {
    'name': 'hardhat', 'core': 'cell',
    'colors': {'Body': (1.00, 0.80, 0.06), 'Body2': (1.00, 0.46, 0.06), 'Body3': (0.84, 0.87, 0.90),
               'Body4': (0.24, 0.40, 0.66), 'Dark': (0.12, 0.10, 0.09), 'Ring1': (1.00, 0.80, 0.06), 'Ring2': (1.00, 0.46, 0.06)},
}
YEL, ORG, REF, DEN = 'Body', 'Body2', 'Body3', 'Body4'


def hazard_band(g, face, pl, u0, u1, v0, v1, n):
    g.hazard(face, pl, u0, u1, v0, v1, n, k1=YEL, k2=D)


def hardhat_shell(g, cx, cy, cz, s=1.0, kind=YEL, lamp=False, R=None):
    """construction helmet: dome slabs + centre ridge + front brim"""
    def B(k, x0, x1, y0, y1, z0, z1): g.b(k, cx + x0 * s, cx + x1 * s, cy + y0 * s, cy + y1 * s, cz + z0 * s, cz + z1 * s)
    B(kind, -0.86, 0.86, 0.00, 0.30, -0.80, 0.80)
    B(kind, -0.74, 0.74, 0.30, 0.56, -0.70, 0.68)
    B(kind, -0.54, 0.54, 0.56, 0.74, -0.52, 0.50)
    B(kind, -0.14, 0.14, 0.30, 0.84, -0.76, 0.74)                                     # ridge
    B(kind, -0.90, 0.90, -0.04, 0.06, 0.60, 0.92)                                     # brim (front peak)
    B(kind, -0.92, 0.92, -0.04, 0.06, -0.80, 0.80)
    B(D, -0.88, 0.88, 0.0, 0.06, -0.82, 0.82)
    if lamp:
        B(D, -0.20, 0.20, 0.20, 0.50, 0.66, 0.86)
        B(G if (R and R.at(1)) else REF, -0.14, 0.14, 0.26, 0.44, 0.86, 0.90)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(DEN, LX - 0.62, LX + 0.62, 1.10, 1.86, -0.60, 0.60)
        g.b(REF, LX - 0.64, LX + 0.64, 1.30, 1.40, -0.62, 0.62)                       # reflective band
        g.b(ORG, LX - 0.64, LX + 0.64, 1.40, 1.50, -0.62, 0.62)
        g.b(DEN, LX + 0.62, LX + 0.70, 1.56, 1.80, -0.30, 0.10)                       # cargo pocket
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 1.70, 1.73, t=0.03)

    def foot(g, R):                                                                # steel-toe work boot
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.20, -0.96, 1.24)
        g.b(ORG, LX - 0.72, LX + 0.72, 0.08, 0.14, -0.98, 1.26)                        # sole stitch line
        g.b(D, LX - 0.62, LX + 0.62, 0.20, 0.78, -0.86, 0.60)
        g.b(D, LX - 0.62, LX + 0.62, 0.20, 0.52, 0.60, 1.20)
        g.b(REF, LX - 0.56, LX + 0.56, 0.24, 0.56, 0.86, 1.24)                        # steel toe cap
        for y in (0.56, 0.68):                                                       # laces
            g.b(YEL, LX - 0.26, LX + 0.26, y, y + 0.05, 0.60, 0.64)
        g.b(DEN, LX - 0.64, LX + 0.64, 0.70, 0.80, -0.70, 0.62)                       # turned-up jeans cuff
        g.neon(R.at(1), 'S', LX + 0.62, -0.70, 0.40, 0.40, 0.43, t=0.03)

    def knee(g, R):                                                                # orange knee pad + strap
        g.b(ORG, LX - 0.42, LX + 0.42, 1.76, 2.26, 0.46, 0.74)
        g.b(D, LX - 0.62, LX + 0.62, 1.96, 2.04, -0.52, 0.52)
        g.b(REF, LX - 0.30, LX + 0.30, 1.96, 2.06, 0.74, 0.78)

    def thigh(g, R):
        g.b(DEN, LX - 0.40, LX + 0.10, 2.20, 2.56, 0.52, 0.58)                        # jeans pocket
        g.b(ORG, LX - 0.38, LX + 0.08, 2.50, 2.56, 0.58, 0.60)
    leg(g, R, thigh=DEN, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=ORG, chest=ORG, belly=DEN, skip=('pecs',))
    # hi-vis vest: two silver reflective hoops + braces over the shoulders
    for y in (4.20, 4.80):
        g.b(REF, 0.62, 1.52, y, y + 0.16, -0.92, 0.74, sym=True)
        g.b(REF, -1.18, 1.18, y, y + 0.16, -1.04, -0.88)
    for sx in (-1, 1):
        g.b(REF, sx * 0.92 - 0.10, sx * 0.92 + 0.10, 4.20, 5.76, 0.70, 0.76)
    g.b(D, 0.86, 1.30, 5.20, 5.54, 0.70, 0.78)                                         # chest pocket + pencil
    g.b(YEL, 1.02, 1.08, 5.40, 5.70, 0.76, 0.82)
    # tool belt with hammer + tape measure
    g.b(ORG if False else D, -1.06, 1.06, 2.96, 3.12, -0.66, 0.68)
    g.b(YEL, -0.14, 0.14, 2.94, 3.14, 0.68, 0.72)
    g.b(D, 0.70, 1.08, 2.64, 3.00, 0.50, 0.76)                                         # pouch
    g.b(YEL, -1.12, -0.74, 2.66, 3.00, 0.40, 0.76)                                     # tape measure
    g.b(REF, -1.00, -0.86, 2.76, 2.90, 0.76, 0.80)
    g.b(ORG, 1.10, 1.18, 2.40, 3.04, 0.20, 0.30)                                        # hammer handle
    g.b(REF, 1.02, 1.26, 2.36, 2.48, 0.04, 0.46)
    g.neon(R.at(1), 'F', 0.74, -0.40, 0.40, 3.60, 3.63, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # face block + visor, then the big hard hat on top (THE silhouette)
    g.b(YEL, -0.64, 0.64, 6.12, 7.10, -0.58, 0.56)
    g.b(D, -0.56, 0.56, 6.44, 6.84, 0.56, 0.62)
    g.b('Eyes', -0.48, 0.48, 6.54, 6.70, 0.62, 0.66)                                     # safety-goggle visor
    g.b(REF, -0.60, 0.60, 6.84, 6.92, 0.56, 0.64)
    g.b(D, -0.20, 0.20, 6.24, 6.32, 0.56, 0.60)
    for sx in (-1, 1):                                                                  # ear defenders
        x0, x1 = sorted((sx * 0.64, sx * 0.84))
        g.b(ORG, x0, x1, 6.40, 6.90, -0.24, 0.24)
        g.b(D, sx * 0.62 - 0.04, sx * 0.62 + 0.04, 6.90, 7.20, -0.06, 0.06)
    hardhat_shell(g, 0.0, 7.08, 0.0, s=1.04, lamp=True, R=R)


def arms(p, g, R):
    def fore(g, R):
        g.b(YEL, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        hazard_band(g, 'F', 0.62, 1.50, 2.68, 3.56, 3.86, 5)
        g.b(REF, 1.40, 2.78, 3.10, 3.22, -0.66, 0.66)
        # big wrench strapped on the outer side
        g.b(REF, 2.74, 2.86, 3.30, 3.46, -0.70, 0.80)
        g.b(REF, 2.74, 2.86, 3.14, 3.62, 0.80, 1.06)
        g.b(D, 2.73, 2.87, 3.30, 3.46, 0.90, 1.08)
        g.b(REF, 2.74, 2.86, 3.14, 3.62, -0.92, -0.70)
        g.neon(R.at(1), 'S', 2.86, -0.40, 0.40, 3.70, 3.73, t=0.03)

    def upper(g, R):
        g.b(REF, 1.58, 2.38, 4.84, 4.94, -0.44, 0.44)

    def fist(g, R):                                                                    # thick work glove
        block_fist(g, R, shell=ORG, knuckle=YEL, palm=D)
    arm(g, R, upper=ORG, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ORG, layers=2, skip=('front', 'crest'))
    for y in (5.90, 6.16):
        g.b(REF, 1.18, 2.88, y, y + 0.10, -0.80, 0.80)
    hazard_band(g, 'F', 0.76, 1.30, 2.76, 5.64, 5.86, 6)
    # rotating amber warning beacon (pads != hat: tall lamp, not a dome)
    octcol(g, D, 2.02, 0.0, 0.30, 6.82, 6.96)
    octcol(g, G if R.at(1) else YEL, 2.02, 0.0, 0.22, 6.96, 7.36)
    for k in range(4):
        a = k * math.pi / 2
        g.b(D, 2.02 + 0.24 * math.cos(a) - 0.03, 2.02 + 0.24 * math.cos(a) + 0.03, 6.96, 7.36,
            0.24 * math.sin(a) - 0.03, 0.24 * math.sin(a) + 0.03)
    octcol(g, D, 2.02, 0.0, 0.24, 7.36, 7.44)


def reactor(p, g, R):
    base.reactor(g, R, shell=YEL)
    # cement-mixer drum: orange octagonal barrel with dark spiral fins, yellow cradle
    cz = -1.36
    for (r, y0, y1) in ((0.36, 3.56, 3.80), (0.56, 3.80, 4.12), (0.62, 4.12, 5.00), (0.50, 5.00, 5.30), (0.30, 5.30, 5.56)):
        octcol(g, ORG, 0.0, cz, r, y0, y1, rz=r * 0.62)
    for i in range(6):                                                                 # spiral fins
        a = i * 0.9; y = 3.90 + i * 0.22
        g.ob(D, (0.62 * math.cos(a), y, cz + 0.38 * math.sin(a)), (0.22, 0.07, 0.16), rot=(0, -a, 0.5))
    octcol(g, D, 0.0, cz, 0.20, 5.56, 5.70)
    octcol(g, REF, 0.0, cz, 0.14, 5.70, 5.80)
    for sx in (-1, 1):                                                                  # cradle
        g.b(YEL, sx * 0.70 - 0.08, sx * 0.70 + 0.08, 3.60, 5.10, -1.78, -1.30)
    g.b(YEL, -0.78, 0.78, 3.60, 3.72, -1.80, -1.00)
    hazard_band(g, 'K', -1.80, -0.76, 0.76, 3.60, 3.72, 6)
    if R.at(1):
        g.b(G, -0.04, 0.04, 4.20, 4.90, cz - 0.42, cz - 0.38)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(YEL, 0.90, 1.30, 5.20, 6.20, -1.80, -1.50)
    # lattice crane jib + counter jib + hook on a cable
    lattice(g, YEL, (1.20, 6.00, -1.66), (3.50, 7.40, -1.66), 0.0, 0.40, 6, up=(0, 1, 0), sz=0.08)
    g.b(D, 3.26, 3.50, 7.06, 7.40, -1.74, -1.58)                                       # trolley
    g.b(D, 3.36, 3.40, 6.10, 7.06, -1.68, -1.64)                                       # cable
    g.b(REF, 3.24, 3.52, 5.94, 6.12, -1.74, -1.58)
    g.hull(REF, [(3.38 + u, 5.94 + v, -1.66 + t) for (u, v) in ((-0.06, 0.0), (0.06, 0.0), (0.16, -0.26), (0.02, -0.40), (-0.14, -0.30))
                 for t in (-0.05, 0.05)])
    g.b(ORG, 3.30, 3.48, 7.40, 7.56, -1.74, -1.58) if R.at(1) else None
    lattice(g, YEL, (1.20, 5.50, -1.80), (2.50, 4.70, -1.80), 0.0, 0.30, 4, up=(0, 1, 0), sz=0.07)
    g.b(REF, 2.30, 2.70, 4.40, 4.80, -1.92, -1.66)                                     # counterweight
    hazard_band(g, 'K', -1.92, 2.30, 2.70, 4.44, 4.76, 3)
    if R.at(1):
        g.b(G, 3.34, 3.44, 7.56, 7.64, -1.70, -1.62)


def core(p, g, R):
    import corebase
    corebase.cell(g, R, body=YEL, skip=('handle',))
    hardhat_shell(g, 0.0, 0.96, 0.0, s=0.78, kind=YEL)
    g.ring('Ring1', 1.20, 0.08, 0.08, n=12)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        g.ob('Ring2', (1.20 * math.cos(a), 1.20 * math.sin(a), 0.0), (0.16, 0.10, 0.06), rot=(0, 0, a))
