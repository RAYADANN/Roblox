# ROBO — Kernel components (rank 12, tier 2), Overflow core (Power Cell with a tiny tin-toy robot head + ball antenna)
# Read: retro 1950s wind-up tin-toy robot — brushed silver, fire-red, toy yellow, teal dials, rivets everywhere.
# Head = box head with big round goggle eyes, grille mouth, bolt ears and two ball antennas; pads = barrel pads with
# 3 lamp bulbs; legs = accordion bellows shins + chunky red-toed boots; forearms = bellows hoses with red pincer claws;
# back = giant wind-up key; wings = riveted tin fins with antenna-ball tips.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring
from w5mlib import cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'robo', 'core': 'cell',
    'colors': {'Body': (0.74, 0.78, 0.84), 'Body2': (0.88, 0.18, 0.15), 'Body3': (1.00, 0.80, 0.18),
               'Body4': (0.24, 0.74, 0.76), 'Dark': (0.14, 0.15, 0.18), 'Ring1': (0.88, 0.18, 0.15), 'Ring2': (1.00, 0.80, 0.18)},
}
TIN, RED, YEL, TEAL = 'Body', 'Body2', 'Body3', 'Body4'


def bellows(g, cx, cz, r, y0, y1, n, k1=TIN, k2=D, axis='y'):
    """accordion hose: alternating fat/thin octagon rings"""
    h = (y1 - y0) / n
    for i in range(n):
        a = y0 + i * h
        if axis == 'y':
            octcol(g, k1, cx, cz, r, a, a + h * 0.62)
            octcol(g, k2, cx, cz, r * 0.84, a + h * 0.62, a + h)


def dial(g, c, r, face='F', needle=0.6, k=TEAL, rim=YEL):
    """round gauge: rim + face + needle (face 'F' = +z, 'S' = +x)"""
    ax = 'z' if face == 'F' else 'x'
    disc(g, rim, c, r, 0.06, axis=ax, n=10)
    o = 0.04
    cc = (c[0], c[1], c[2] + o) if ax == 'z' else (c[0] + o, c[1], c[2])
    disc(g, k, cc, r * 0.78, 0.06, axis=ax, n=10)
    tip = (math.cos(needle) * r * 0.66, math.sin(needle) * r * 0.66)
    if ax == 'z':
        g.st(D, (c[0], c[1], c[2] + 0.08), (c[0] + tip[0], c[1] + tip[1], c[2] + 0.08), 0.04, 0.03)
    else:
        g.st(D, (c[0] + 0.08, c[1], c[2]), (c[0] + 0.08, c[1] + tip[1], c[2] + tip[0]), 0.04, 0.03, up=(1, 0, 0))


def antenna(g, a, b, r=0.12, ball_k=RED, glow=False):
    g.st(D, a, b, 0.05, 0.05, up=(1, 0, 0))
    ball(g, G if glow else ball_k, b, r, n=8)


def rivrow(g, pts, s=0.05, k=YEL):
    for p in pts:
        ball(g, k, p, s, n=4)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        g.b(RED, LX - 0.60, LX + 0.60, 2.56, 2.66, -0.54, 0.54)
        rivrow(g, [(LX + x, 2.36, 0.60) for x in (-0.36, 0.0, 0.36)])

    def knee(g, R):                                                               # knee dial
        dial(g, (LX, 2.00, 0.48), 0.22, needle=1.2 + R.t * 0.4)

    def shin(g, R):
        bellows(g, LX, 0.0, 0.52, 1.10, 1.86, 4)
        g.neon(R.at(2), 'S', LX + 0.52, -0.20, 0.20, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                               # chunky tin boot with red toe cap
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.14, -0.86, 1.10)
        g.b(TIN, LX - 0.60, LX + 0.60, 0.14, 0.78, -0.80, 0.50)
        g.taper(RED, (LX, 0.40, 0.40), (LX, 0.36, 1.06), 1.16, 0.52, 1.00, 0.40, up=(0, 1, 0))
        g.b(YEL, LX - 0.62, LX + 0.62, 0.56, 0.64, -0.82, 0.52)
        rivrow(g, [(LX + 0.62, 0.36, z) for z in (-0.60, -0.30, 0.0, 0.30)], k=YEL)
        disc(g, D, (LX + 0.64, 0.26, -0.50), 0.24, 0.10, axis='x', n=10)        # toy wheel on the heel
        disc(g, YEL, (LX + 0.70, 0.26, -0.50), 0.10, 0.06, axis='x', n=8)
        g.neon(R.at(1), 'F', 0.50, LX - 0.40, LX + 0.40, 0.66, 0.70, t=0.03)
    leg(g, R, thigh=TIN, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=TIN, chest=TIN, belly=TIN, skip=('pecs',))
    # chest control panel: two big dials + coloured buttons + speaker grille
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(TIN, x0, x1, 4.66, 5.64, 0.70, 0.84)
        dial(g, (sx * 1.09, 5.20, 0.84), 0.30, needle=0.8 if sx > 0 else 2.2)
        rivrow(g, [(x, y, 0.86) for x in (x0 + 0.06, x1 - 0.06) for y in (4.72, 5.58)])
        g.neon(R.at(2), 'F', 0.86, x0 + 0.12, x1 - 0.12, 4.74, 4.77, t=0.02)
    for k, kind in enumerate((RED, YEL, TEAL, RED, YEL)):                         # buttons on the collar plate
        x = -0.48 + k * 0.24
        g.b(kind, x - 0.08, x + 0.08, 5.48, 5.62, 0.70, 0.80)
    g.b(D, -0.60, 0.60, 5.42, 5.68, 0.66, 0.71)
    g.b(RED, -1.18, 1.18, 3.94, 4.06, -0.84, 0.66)                                # red belt line
    rivrow(g, [(x, 4.00, 0.68) for x in (-1.0, -0.8, 0.8, 1.0)])


def head(p, g, R):
    base.neck(g, R)
    g.b(TIN, -0.72, 0.72, 6.14, 7.34, -0.62, 0.60)                                # box head
    g.b(D, -0.76, 0.76, 6.12, 6.22, -0.66, 0.64)
    g.b(RED, -0.76, 0.76, 7.30, 7.40, -0.66, 0.64)
    g.b(TIN, -0.56, 0.56, 7.40, 7.48, -0.48, 0.46)
    # goggle eyes: yellow rims, dark socket, glowing lens
    for sx in (-1, 1):
        c = (sx * 0.34, 6.92, 0.60)
        disc(g, YEL, c, 0.26, 0.14, axis='z', n=10)
        disc(g, D, (c[0], c[1], 0.66), 0.20, 0.06, axis='z', n=10)
        disc(g, 'Eyes', (c[0], c[1], 0.70), 0.13, 0.04, axis='z', n=8)
    # grille mouth
    g.b(D, -0.44, 0.44, 6.34, 6.62, 0.60, 0.64)
    for k in range(5):
        x = -0.36 + k * 0.18
        g.b(YEL, x - 0.04, x + 0.04, 6.36, 6.60, 0.62, 0.68)
    # bolt ears
    for sx in (-1, 1):
        cyl(g, RED, (sx * 0.82, 6.80, 0.0), 0.22, 0.20, axis='x', n=8)
        cyl(g, YEL, (sx * 0.94, 6.80, 0.0), 0.10, 0.08, axis='x', n=6)
    rivrow(g, [(x, 7.20, 0.62) for x in (-0.60, -0.30, 0.30, 0.60)])
    # ball antennas (topper)
    antenna(g, (0.26, 7.48, 0.0), (0.40, 7.98, 0.0), 0.14, ball_k=RED, glow=R.at(2))
    antenna(g, (-0.26, 7.48, 0.0), (-0.36, 7.82, 0.0), 0.10, ball_k=YEL)
    g.vent('K', -0.62, -0.40, 0.40, 6.40, 7.00, 3, back=G if R.at(1) else D)


def arms(p, g, R):
    def upper(g, R):
        g.b(RED, 1.58, 2.38, 4.80, 4.90, -0.44, 0.44)

    def fore(g, R):
        bellows(g, 2.09, 0.0, 0.56, 2.86, 3.96, 4)
        g.b(YEL, 1.48, 2.70, 3.86, 3.96, -0.62, 0.62)
        g.neon(R.at(2), 'S', 2.65, -0.20, 0.20, 3.38, 3.42, t=0.03)

    def fist(g, R):                                                               # red tin-toy pincer claw
        g.b(TIN, 1.56, 2.62, 2.46, 2.72, -0.44, 0.44)
        for sz in (-1, 1):
            z0 = sz * 0.30
            g.taper(RED, (2.09, 2.48, z0), (2.09, 2.10, z0 + sz * 0.16), 0.40, 0.18, 0.36, 0.16, up=(1, 0, 0))
            g.taper(RED, (2.09, 2.12, z0 + sz * 0.16), (2.09, 1.86, z0 - sz * 0.10), 0.36, 0.16, 0.24, 0.12, up=(1, 0, 0))
        cyl(g, YEL, (2.09, 2.58, 0.0), 0.10, 0.92, axis='x', n=6)
    arm(g, R, upper=TIN, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=TIN, layers=1, skip=('front', 'side', 'crest'))
    cyl(g, TIN, (2.06, 6.36, 0.0), 0.56, 1.70, axis='x', n=10)                    # barrel pad along X
    for x in (1.30, 2.82):
        cyl(g, RED, (x, 6.36, 0.0), 0.60, 0.14, axis='x', n=10)
    cyl(g, YEL, (2.06, 6.36, 0.0), 0.58, 0.10, axis='x', n=10)
    disc(g, YEL, (2.92, 6.36, 0.0), 0.24, 0.08, axis='x', n=8)
    rivrow(g, [(x, 6.36 + 0.56 * math.sin(a), 0.56 * math.cos(a)) for x in (1.60, 2.50) for a in (0.6, 1.2, 1.9, 2.5)])
    for k, x in enumerate((1.62, 2.06, 2.50)):                                    # lamp bulbs
        cyl(g, D, (x, 6.94, 0.0), 0.12, 0.10, n=6)
        ball(g, G if R.at(2) else (RED, YEL, TEAL)[k], (x, 7.10, 0.0), 0.13, n=8)
    g.neon(R.at(1), 'F', 0.58, 1.50, 2.62, 6.10, 6.14, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=TIN)
    rivrow(g, [(x, y, -1.42) for x in (-0.70, 0.70) for y in (3.80, 5.24)])
    # wind-up key: shaft out of the back + two-lobed bow
    cyl(g, D, (0.0, 4.60, -1.56), 0.12, 0.34, axis='z', n=8)
    cyl(g, YEL, (0.0, 4.60, -1.66), 0.18, 0.10, axis='z', n=8)
    g.b(YEL, -0.14, 0.14, 4.30, 4.90, -1.86, -1.70)
    for sx in (-1, 1):
        ringc(g, YEL, (sx * 0.44, 4.60, -1.78), 0.18, 0.40, 0.14, axis='z', n=10)
        disc(g, RED, (sx * 0.44, 4.60, -1.78), 0.19, 0.08, axis='z', n=10)
    g.b(YEL, -0.10, 0.10, 4.92, 5.04, -1.84, -1.72)
    g.neon(R.at(2), 'K', -1.86, -0.04, 0.04, 4.36, 4.84, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    poly = [(1.10, 5.30), (1.10, 6.20), (2.40, 7.30), (3.30, 7.40), (2.70, 6.30), (2.90, 5.20)]
    g.hull(TIN, [(x, y, z + s) for (x, y) in poly for s in (-0.05, 0.05)])
    g.hull(RED, [(x, y, z + s) for (x, y) in ((1.60, 6.40), (2.40, 7.10), (3.10, 7.30), (2.60, 6.60), (1.70, 6.10)) for s in (0.05, 0.08)])
    for (a, b) in (((1.10, 6.20), (2.40, 7.30)), ((2.40, 7.30), (3.30, 7.40))):          # yellow leading edge
        g.st(YEL, (a[0], a[1], z), (b[0], b[1], z), 0.14, 0.14)
    disc(g, D, (2.10, 5.90, z + 0.06), 0.30, 0.06, axis='z', n=10)                  # teal porthole gauge
    disc(g, TEAL, (2.10, 5.90, z + 0.09), 0.22, 0.04, axis='z', n=10)
    for (a, b) in (((1.20, 5.50), (2.80, 5.40)),):
        g.st(D, (a[0], a[1], z + 0.06), (b[0], b[1], z + 0.06), 0.06, 0.03)
    rivrow(g, [(x, y, z + 0.08) for (x, y) in ((1.30, 5.40), (1.90, 5.36), (2.50, 5.30), (1.40, 6.30), (2.10, 6.90), (2.80, 7.24))])
    antenna(g, (3.20, 7.38, z), (3.30, 7.72, z), 0.12, ball_k=YEL, glow=R.at(2))
    antenna(g, (2.84, 5.30, z), (3.20, 5.10, z), 0.10, ball_k=RED)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny tin-toy robot face in the window
        g.b(TIN, -0.46, 0.46, -0.74, 0.30, 0.44, 0.76)
        g.b(RED, -0.48, 0.48, 0.22, 0.32, 0.42, 0.78)
        for sx in (-1, 1):
            disc(g, YEL, (sx * 0.20, -0.10, 0.78), 0.16, 0.06, axis='z', n=10)
            disc(g, 'Glow', (sx * 0.20, -0.10, 0.82), 0.10, 0.04, axis='z', n=8)
        g.b(D, -0.26, 0.26, -0.56, -0.38, 0.76, 0.80)
        for k in range(4):
            x = -0.20 + k * 0.133
            g.b(YEL, x - 0.03, x + 0.03, -0.54, -0.40, 0.78, 0.83)
        antenna(g, (0.0, 0.95, 0.0), (0.0, 1.36, 0.0), 0.17, ball_k=RED, glow=R.at(1))
        antenna(g, (0.40, 0.95, 0.0), (0.50, 1.16, 0.0), 0.10, ball_k=YEL)
    corebase.cell(g, R, body=TIN, heart=heart, skip=('handle', 'terminals'))
