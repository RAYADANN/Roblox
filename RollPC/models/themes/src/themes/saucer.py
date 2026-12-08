# SAUCER — Overmind components (rank 15, tier 2), Kernel core (Gyro with a tiny flying saucer + alien inside)
# Read: 50s UFO invasion — chrome-silver saucer hulls, alien-green skin, violet trim, cyan glass domes, ring lights.
# Head = big-brained green alien with huge black almond eyes and ball antennae; pads = mini flying saucers with glass
# domes and tractor beams; legs = tripod landing struts with round landing pads; forearms = ray-gun barrels; hands =
# long 3-finger alien hands; back = vertical antigrav ring engine; wings = curved crescent fins with light dots.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5mlib import cyl, ringc, ball, horn, bezier, orbit

THEME = {
    'name': 'saucer', 'core': 'gyro',
    'colors': {'Body': (0.78, 0.82, 0.88), 'Body2': (0.46, 0.88, 0.30), 'Body3': (0.52, 0.28, 0.86),
               'Body4': (0.60, 0.92, 0.98), 'Dark': (0.12, 0.12, 0.18), 'Ring1': (0.52, 0.28, 0.86), 'Ring2': (0.46, 0.88, 0.30)},
}
CHR, ALN, VIO, GLS = 'Body', 'Body2', 'Body3', 'Body4'


def saucer(g, c, r, h=0.24, dome=True, lights=6, glow=False, beam=False, n=12):
    """flying saucer centred c (axis y): lens-shaped hull, violet rim, glass dome, ring of lights, optional beam"""
    x, y, z = c
    cyl(g, CHR, (x, y + h * 0.25, z), r, h * 0.5, n=n, r2=r * 0.55)
    cyl(g, CHR, (x, y - h * 0.25, z), r * 0.60, h * 0.5, n=n, r2=r)
    cyl(g, VIO, (x, y, z), r * 1.04, h * 0.14, n=n)
    if dome:
        ball(g, GLS, (x, y + h * 0.5, z), (r * 0.42, r * 0.36, r * 0.42), n=8)
    for k in range(lights):
        a = 2 * math.pi * k / lights + 0.3
        ball(g, G if glow else GLS, (x + math.cos(a) * r * 0.82, y - h * 0.12, z + math.sin(a) * r * 0.82), r * 0.08, n=4)
    if beam:
        cyl(g, GLS if not glow else G, (x, y - h * 0.5 - 0.20, z), r * 0.22, 0.40, n=8, r2=r * 0.08)


def antenna(g, a, b, r=0.09, kind=ALN):
    g.st(D, a, b, 0.04, 0.04, up=(1, 0, 0))
    ball(g, kind, b, r, n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        cyl(g, VIO, (LX, 2.62, 0.0), 0.66, 0.10, n=10)
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            ball(g, G if R.at(1) else GLS, (LX + math.cos(a) * 0.66, 2.62, math.sin(a) * 0.62), 0.06, n=4)

    def knee(g, R):                                                               # hydraulic knee ring
        cyl(g, CHR, (LX, 2.00, 0.0), 0.56, 0.24, n=10)
        cyl(g, VIO, (LX, 2.00, 0.0), 0.58, 0.06, n=10)

    def shin(g, R):                                                               # landing strut + piston
        octcol(g, D, LX, 0.0, 0.30, 1.10, 1.86)
        octcol(g, CHR, LX, 0.0, 0.42, 1.50, 1.86)
        octcol(g, CHR, LX, 0.0, 0.36, 1.10, 1.36)
        g.piston((LX + 0.40, 1.80, 0.20), (LX + 0.40, 1.16, 0.32), 0.12)
        g.piston((LX - 0.40, 1.80, 0.20), (LX - 0.40, 1.16, 0.32), 0.12)
        g.neon(R.at(1), 'F', 0.42, LX - 0.10, LX + 0.10, 1.56, 1.80, t=0.03)

    def foot(g, R):                                                               # round landing pad
        cyl(g, D, (LX, 0.06, 0.10), 0.86, 0.12, n=12)
        cyl(g, CHR, (LX, 0.22, 0.10), 0.80, 0.20, n=12, r2=0.60)
        cyl(g, VIO, (LX, 0.34, 0.10), 0.62, 0.06, n=12)
        cyl(g, CHR, (LX, 0.56, 0.0), 0.40, 0.44, n=8)
        for k in range(6):
            a = 2 * math.pi * k / 6
            ball(g, G if R.at(2) else GLS, (LX + math.cos(a) * 0.74, 0.20, 0.10 + math.sin(a) * 0.74), 0.06, n=4)
    leg(g, R, thigh=CHR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=CHR, chest=CHR, belly=VIO, skip=('pecs',))
    # waist saucer ring with lights
    cyl(g, CHR, (0.0, 3.42, 0.0), 1.30, 0.16, n=14, r2=1.08)
    cyl(g, VIO, (0.0, 3.33, 0.0), 1.32, 0.05, n=14)
    for k in range(10):
        a = math.pi * (0.10 + 0.08 * k)
        ball(g, G if R.at(1) else GLS, (math.cos(a) * 1.24, 3.40, math.sin(a) * 1.10), 0.06, n=4)
    # chest: violet panels with green alien glyphs
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(VIO, x0, x1, 4.66, 5.64, 0.70, 0.84)
        for (u, v) in ((0.0, 0.30), (0.16, 0.0), (-0.16, 0.0), (0.0, -0.26)):
            g.b(ALN, sx * 1.09 + u - 0.06, sx * 1.09 + u + 0.06, 5.16 + v - 0.06, 5.16 + v + 0.06, 0.84, 0.90)
        g.neon(R.at(2), 'F', 0.90, x0 + 0.10, x1 - 0.10, 4.72, 4.75, t=0.02)
    g.b(GLS, -0.30, 0.30, 5.44, 5.64, 0.70, 0.78)


def head(p, g, R):
    base.neck(g, R)
    cyl(g, CHR, (0.0, 6.18, 0.0), 0.80, 0.10, n=12, r2=0.62)                      # saucer collar
    cyl(g, VIO, (0.0, 6.12, 0.0), 0.82, 0.04, n=12)
    # big-brained head: wide cranium tapering to a small chin
    ball(g, ALN, (0.0, 7.12, -0.04), (0.74, 0.62, 0.66), n=10)
    g.taper(ALN, (0.0, 6.90, 0.10), (0.0, 6.30, 0.20), 0.90, 0.80, 0.34, 0.40, up=(0, 0, 1))
    # huge black almond eyes slanted
    for sx in (-1, 1):
        g.ob(D, (sx * 0.30, 6.92, 0.52), (0.24, 0.12, 0.06), rot=(0.0, sx * 0.35, sx * -0.45))
        g.ob('Eyes', (sx * 0.34, 6.96, 0.56), (0.06, 0.04, 0.03), rot=(0.0, sx * 0.35, sx * -0.45))
    g.b(D, -0.06, 0.06, 6.42, 6.46, 0.36, 0.42)                                   # tiny mouth
    for z in (-0.30, 0.0):                                                        # brain ridges
        g.b(ALN, -0.04, 0.04, 7.60, 7.76, z - 0.12, z + 0.12)
    for sx in (-1, 1):
        antenna(g, (sx * 0.30, 7.62, -0.10), (sx * 0.56, 8.04, -0.14), 0.09, kind=G if R.at(2) else VIO)


def arms(p, g, R):
    def upper(g, R):
        cyl(g, VIO, (1.98, 4.80, 0.0), 0.46, 0.08, n=10)

    def fore(g, R):                                                               # ray-gun barrel with emitter rings
        octcol(g, CHR, 2.09, 0.0, 0.58, 2.84, 3.96)
        for y in (3.06, 3.36, 3.66):
            octcol(g, VIO, 2.09, 0.0, 0.62, y, y + 0.08)
        octax(g, CHR, (2.70, 3.40, 0.0), (3.00, 3.40, 0.0), 0.18, 0.22)
        octax(g, VIO, (3.00, 3.40, 0.0), (3.10, 3.40, 0.0), 0.28, 0.28)
        ball(g, G if R.at(1) else GLS, (3.14, 3.40, 0.0), 0.14, n=6)
        g.neon(R.at(2), 'F', 0.58, 1.70, 2.48, 3.20, 3.23, t=0.03)

    def fist(g, R):                                                               # long 3-finger alien hand
        octcone(g, ALN, 2.09, 0.0, 0.40, 0.52, 2.40, 2.72)
        for k, z in enumerate((-0.26, 0.0, 0.26)):
            a = (2.09 + (k - 1) * 0.16, 2.42, z)
            b = (2.09 + (k - 1) * 0.22, 1.98, z + 0.18)
            g.taper(ALN, a, b, 0.14, 0.14, 0.10, 0.10, up=(1, 0, 0))
            ball(g, ALN, b, 0.08, n=6)
        g.taper(ALN, (1.70, 2.50, 0.20), (1.50, 2.20, 0.36), 0.12, 0.12, 0.09, 0.09, up=(0, 1, 0))
        ball(g, ALN, (1.50, 2.20, 0.36), 0.07, n=6)
    arm(g, R, upper=CHR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CHR, layers=1, skip=('front', 'side', 'crest'))
    saucer(g, (2.06, 6.90, 0.0), 0.98, h=0.40, lights=8, glow=R.at(2), beam=False, n=14)
    cyl(g, D, (2.06, 6.56, 0.0), 0.30, 0.34, n=8)
    if R.at(2):
        orbit(g, VIO, (2.06, 6.90, 0.0), 1.06, 1.06, math.pi / 2 - 0.25, w=0.04, n=16)
    g.neon(R.at(1), 'F', 0.78, 1.50, 2.62, 6.04, 6.08, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=CHR)
    cz = -1.56
    ringc(g, CHR, (0.0, 4.56, cz), 0.66, 0.92, 0.20, axis='z', n=14)               # vertical antigrav ring
    ringc(g, VIO, (0.0, 4.56, cz - 0.10), 0.70, 0.86, 0.06, axis='z', n=14)
    disc(g, D, (0.0, 4.56, cz + 0.02), 0.66, 0.08, axis='z', n=14)
    disc(g, G if R.at(1) else GLS, (0.0, 4.56, cz - 0.06), 0.36, 0.08, axis='z', n=10)
    for k in range(8):
        a = 2 * math.pi * k / 8
        ball(g, G if R.at(2) else GLS, (math.cos(a) * 0.80, 4.56 + math.sin(a) * 0.80, cz - 0.14), 0.06, n=4)
    for sx in (-1, 1):
        g.st(CHR, (sx * 0.40, 4.20, -1.40), (sx * 0.62, 3.90, -1.50), 0.10, 0.10)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    # crescent fin: smooth arc of convex segments (outer circle vs offset inner circle)
    N = 7
    th = [math.radians(78 - k * 98 / N) for k in range(N + 1)]
    outer = [(1.00 + 2.30 * math.cos(t), 5.20 + 2.30 * math.sin(t)) for t in th]
    inner = [(0.86 + 1.86 * math.cos(t), 5.20 + 1.98 * math.sin(t)) for t in th]
    for i in range(N):
        q = [outer[i], outer[i + 1], inner[i + 1], inner[i]]
        g.hull(CHR, [(x, y, z + s_) for (x, y) in q for s_ in (-0.06, 0.06)])
        rim = [outer[i], outer[i + 1], tuple(0.86 * o + 0.14 * n for o, n in zip(outer[i + 1], inner[i + 1])),
               tuple(0.86 * o + 0.14 * n for o, n in zip(outer[i], inner[i]))]
        g.hull(VIO, [(x, y, z + s_) for (x, y) in rim for s_ in (0.06, 0.09)])
    for i in (1, 3, 5, 7):
        x, y = (0.5 * outer[i][0] + 0.5 * inner[i][0], 0.5 * outer[i][1] + 0.5 * inner[i][1])
        ball(g, G if R.at(1) else GLS, (x, y, z + 0.08), 0.08, n=4)
    g.st(CHR, (1.10, 5.76, z), (2.40, 6.20, z), 0.16, 0.12)                        # strut root -> arc
    ball(g, VIO, (2.40, 6.20, z), 0.14, n=6)
    # lower small fin
    g.hull(CHR, [(x, y, z + s) for (x, y) in ((1.10, 5.20), (2.40, 4.90), (2.70, 5.10), (1.10, 5.50)) for s in (-0.05, 0.05)])
    ball(g, ALN, (2.70, 5.06, z), 0.10, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny saucer with a green pilot
        saucer(g, (0.0, -0.10, 0.0), 0.56, h=0.24, dome=False, lights=6, glow=True, beam=True, n=12)
        ball(g, ALN, (0.0, 0.16, 0.0), (0.14, 0.14, 0.12), n=6)
        for sx in (-1, 1):
            g.b(D, sx * 0.06 - 0.04, sx * 0.06 + 0.04, 0.14, 0.20, 0.10, 0.13)
    corebase.gyro(g, R, body=CHR, heart=heart)
    corebase.gyro_rings(g, R)
