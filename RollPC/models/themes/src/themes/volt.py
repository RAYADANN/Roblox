# VOLT — Zero-Day components (rank 11, tier 1), Zero-Day core (Power Cell holding a mini battery; slim set)
# Read: BATTERIES + ELECTRICAL GEAR — black battery casings with electric-yellow caps, copper terminals and coil
# windings, white ceramic insulators, plug prongs, alligator clips, +/- signs, spark arcs.  (Storm = clouds and
# lightning; Volt = man-made electricity hardware.)  Slim: thinner limbs than the standard chassis.
# Head = battery cell with a copper + terminal, visor slit and a + sign; pads = ceramic insulator stacks on
# high-voltage hazard boxes; legs = copper-coil shins on wall-plug boots with prongs; forearms = AA-battery
# bracers + alligator-clip fists; chest = charge meter + / - pecs; back = big D-cell across the back;
# wings = insulator electrode rods with coil rings and a spark arc.  Tier 1: a little neon, spark tips.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, disc, ring, octax
from w6rlib import cyl, ringc, ball, horn, bezier, rbox, ecyl

THEME = {
    'name': 'volt', 'core': 'cell',
    'colors': {'Body': (1.00, 0.82, 0.12), 'Body2': (0.15, 0.15, 0.17), 'Body3': (0.86, 0.50, 0.26),
               'Body4': (0.93, 0.93, 0.90), 'Dark': (0.09, 0.09, 0.11), 'Ring1': (1.00, 0.82, 0.12), 'Ring2': (0.86, 0.50, 0.26)},
}
YEL, BLK, COP, CER = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def plus(g, kind, c, s, t=0.06, axis='z'):
    if axis == 'z':
        g.b(kind, c[0] - s, c[0] + s, c[1] - s * 0.3, c[1] + s * 0.3, c[2], c[2] + t)
        g.b(kind, c[0] - s * 0.3, c[0] + s * 0.3, c[1] - s, c[1] + s, c[2], c[2] + t)
    else:
        g.b(kind, c[0], c[0] + t, c[1] - s * 0.3, c[1] + s * 0.3, c[2] - s, c[2] + s)
        g.b(kind, c[0], c[0] + t, c[1] - s, c[1] + s, c[2] - s * 0.3, c[2] + s * 0.3)


def battery(g, c, r, h, axis='y', cap=0.30, n=10):
    """cylindrical cell: black body, yellow cap band at the + end, copper nub"""
    x, y, z = c
    def P(o): return (x + o, y, z) if axis == 'x' else (x, y + o, z)
    cyl(g, BLK, P(-cap * h / 2), r, h * (1 - cap), axis=axis, n=n)
    cyl(g, YEL, P(h / 2 - cap * h / 2), r * 1.01, h * cap, axis=axis, n=n)
    cyl(g, COP, P(h / 2 + 0.04), r * 0.36, 0.10, axis=axis, n=8)
    cyl(g, CER, P(-h / 2 - 0.02), r * 0.80, 0.04, axis=axis, n=n)


def spark(g, kind, pts, w=0.08, t=0.05):
    for a, b in zip(pts[:-1], pts[1:]):
        g.st(kind, a, b, w, t, up=(0, 0, 1))
    for p in pts[1:-1]:
        g.b(kind, p[0] - w * 0.6, p[0] + w * 0.6, p[1] - w * 0.6, p[1] + w * 0.6, p[2] - t / 2, p[2] + t / 2)


def coil(g, c, r, y0, y1, turns, kind=COP, w=0.06):
    for i in range(turns):
        y = y0 + (y1 - y0) * (i + 0.5) / turns
        ringc(g, kind, (c[0], y, c[2]), r - w * 0.8, r, w * 1.2, axis='y', n=10, rot=0.2 * i)


def insulator(g, c, discs=4, r0=0.34, step=0.13, axis='y'):
    """stack of ceramic sheds (largest at the bottom) on a copper rod"""
    x, y, z = c
    for k in range(discs):
        r = r0 * (1 - 0.12 * k)
        if axis == 'y':
            cyl(g, CER, (x, y + k * step, z), r, 0.06, axis='y', n=10, r2=r * 0.7)
        else:
            cyl(g, CER, (x + k * step, y, z), r, 0.06, axis='x', n=10)
    if axis == 'y':
        cyl(g, CER, (x, y + (discs - 1) * step / 2, z), r0 * 0.40, step * discs, axis='y', n=8)
        cyl(g, COP, (x, y + discs * step + 0.02, z), r0 * 0.30, 0.14, axis='y', n=8)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # copper coil on a black core
        octcol(g, BLK, LX, 0.0, 0.40, 1.10, 1.86)
        coil(g, (LX, 0, 0.0), 0.52, 1.16, 1.80, 5)
        g.b(YEL, LX - 0.12, LX + 0.12, 1.12, 1.84, 0.46, 0.56)
        g.neon(R.at(1), 'F', 0.56, LX - 0.05, LX + 0.05, 1.20, 1.76, t=0.02)

    def foot(g, R):                                                                  # wall-plug boot with two prongs
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.16, -0.86, 0.80)
        rbox(g, YEL, LX - 0.52, LX + 0.52, 0.16, 0.78, -0.80, 0.80, c=0.12)
        g.b(BLK, LX - 0.54, LX + 0.54, 0.40, 0.52, -0.82, 0.82)
        g.b(BLK, LX - 0.40, LX + 0.40, 0.20, 0.66, 0.80, 0.90)
        for sx in (-1, 1):
            g.b(COP, LX + sx * 0.20 - 0.06, LX + sx * 0.20 + 0.06, 0.32, 0.54, 0.90, 1.30)
        g.neon(R.at(1), 'S', LX + 0.54, -0.60, 0.60, 0.44, 0.48, t=0.03)

    def knee(g, R):
        cyl(g, CER, (LX, 2.00, 0.0), 0.46, 0.20, axis='y', n=10)
        g.b(COP, LX - 0.08, LX + 0.08, 1.92, 2.08, 0.44, 0.56)

    def thigh(g, R):
        g.hazard('F', 0.60, LX - 0.46, LX + 0.46, 2.30, 2.46, 4, t=0.04, k1=YEL, k2=D)
    leg(g, R, thigh=BLK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=YEL, chest=BLK, belly=BLK)
    # + and - on the pecs (torso is one part: no mirroring), charge meter on the belly
    plus(g, YEL, (-1.06, 5.18, 0.98), 0.20, t=0.06)
    g.b(YEL, 1.06 - 0.20, 1.06 + 0.20, 5.18 - 0.06, 5.18 + 0.06, 0.98, 1.04)
    g.b(D, -0.46, 0.46, 3.38, 3.92, 0.58, 0.64)
    for k in range(4):
        x = -0.38 + k * 0.20
        g.b(G if (R.at(1) and k < 3) else YEL if k < 3 else BLK, x, x + 0.16, 3.46, 3.84, 0.64, 0.68)
    g.b(D, 0.46, 0.54, 3.54, 3.76, 0.58, 0.64)
    g.cable([(-1.36, 5.70, 0.72), (-1.52, 4.80, 0.80), (-1.30, 3.90, 0.70)], sz=0.08, kinds=(COP, COP, BLK))


def head(p, g, R):
    base.neck(g, R)
    battery(g, (0.0, 6.86, 0.0), 0.58, 1.40, axis='y', cap=0.30, n=10)                # 6.16..7.56, nub to 7.66
    cyl(g, D, (0.0, 6.22, 0.0), 0.60, 0.10, axis='y', n=10)
    g.b(D, -0.44, 0.44, 6.56, 6.80, 0.44, 0.62)                                      # visor slit
    g.b('Eyes', -0.36, -0.08, 6.62, 6.74, 0.60, 0.64)
    g.b('Eyes', 0.08, 0.36, 6.62, 6.74, 0.60, 0.64)
    plus(g, BLK, (0.0, 7.36, 0.56), 0.12, t=0.06)
    for sx in (-1, 1):                                                               # side terminals with clips
        cyl(g, COP, (sx * 0.62, 6.70, 0.0), 0.14, 0.16, axis='x', n=8)
        g.b(CER, sx * 0.70 - 0.04, sx * 0.70 + 0.04, 6.54, 6.86, -0.10, 0.10)
    g.st(COP, (0.0, 7.66, 0.0), (0.0, 7.96, 0.0), 0.06, 0.06)                        # spark rod
    ball(g, G if R.at(1) else COP, (0.0, 8.02, 0.0), 0.08, n=6)


def arms(p, g, R):
    def fore(g, R):                                                                  # AA battery bracer (slim)
        battery(g, (2.09, 3.36, 0.0), 0.54, 1.00, axis='y', cap=0.28, n=10)
        plus(g, BLK, (2.09, 3.72, 0.54), 0.09, t=0.05)
        g.b(CER, 2.04, 2.14, 3.00, 3.40, 0.52, 0.58)
        g.neon(R.at(1), 'K', -0.54, 1.86, 2.32, 3.10, 3.14, t=0.02)

    def fist(g, R):                                                                  # alligator clip
        g.b(D, 1.70, 2.48, 2.48, 2.72, -0.34, 0.34)
        cyl(g, COP, (2.09, 2.40, 0.0), 0.10, 0.80, axis='x', n=8)
        for sz in (-1, 1):                                                           # jaws open in a V
            g.hull(YEL, [(1.76, 2.44, sz * 0.04), (2.42, 2.44, sz * 0.04), (1.76, 2.44, sz * 0.30), (2.42, 2.44, sz * 0.30),
                         (1.88, 1.80, sz * 0.40), (2.30, 1.80, sz * 0.40), (1.88, 1.80, sz * 0.54), (2.30, 1.80, sz * 0.54)])
            for k in range(4):
                y = 2.30 - k * 0.14; zz = 0.04 + (2.44 - y) / 0.64 * 0.36
                g.hull(COP, [(x, y + dy, sz * zz) for x in (1.94, 2.24) for dy in (-0.05, 0.05)] + [(x, y, sz * (zz - 0.10)) for x in (1.94, 2.24)])
        g.b(D, 1.96, 2.22, 2.40, 2.48, -0.30, 0.30)
        if R.at(1):
            g.b(G, 2.04, 2.14, 1.90, 2.10, -0.03, 0.03)

    def upper(g, R):
        coil(g, (1.98, 0, 0.0), 0.46, 4.36, 4.96, 3)
    arm(g, R, upper=BLK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=YEL, layers=1, skip=('front', 'side', 'crest'))
    g.hazard('F', 0.76, 1.30, 2.76, 5.70, 6.30, 6, t=0.04, k1=YEL, k2=D)
    g.b(BLK, 1.40, 2.66, 6.40, 6.56, -0.50, 0.50)
    insulator(g, (2.02, 6.62, 0.0), discs=4, r0=0.46, step=0.20)
    if R.at(1):
        ball(g, G, (2.02, 7.52, 0.0), 0.07, n=6)
    g.cable([(2.02, 7.48, 0.0), (2.50, 7.40, -0.30), (2.80, 6.60, -0.60)], sz=0.07, kinds=(COP,))


def reactor(p, g, R):
    base.reactor(g, R, shell=BLK)
    battery(g, (0.0, 4.60, -1.56), 0.44, 2.20, axis='x', cap=0.30, n=10)              # D-cell across the back
    plus(g, BLK, (0.82, 4.60, -2.02), 0.12, t=0.05) if False else None
    for x in (-0.50, 0.0):
        g.b(YEL, x - 0.08, x + 0.08, 4.18, 5.02, -2.02, -1.98)
    g.cable([(-1.22, 4.60, -1.56), (-1.30, 5.20, -1.30), (-0.80, 5.60, -1.00)], sz=0.08, kinds=(COP, COP, BLK))
    g.cable([(1.30, 4.60, -1.56), (1.36, 5.20, -1.30), (0.80, 5.60, -1.00)], sz=0.08, kinds=(BLK, BLK, COP))
    insulator(g, (0.0, 5.42, -1.30), discs=3, r0=0.26, step=0.14)
    if R.at(1):
        g.neon(True, 'K', -2.00, -0.90, 0.40, 4.56, 4.64, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.60
    rbox(g, YEL, 0.92, 1.40, 5.10, 6.10, -1.84, -1.50, c=0.06)                      # electrode housing
    g.hazard('S', 1.40, -1.80, -1.54, 5.20, 6.00, 3, t=0.03, k1=YEL, k2=D)
    # two insulator electrode rods (ceramic) with copper coil rings, toroid tips, a spark arc between them
    for (a, b) in (((1.10, 5.80, z), (2.70, 7.30, z)), ((1.10, 5.40, z), (3.10, 5.60, z))):
        octax(g, CER, a, b, 0.12, 0.09)
        for t in (0.25, 0.45, 0.65):
            c = Vector(a).lerp(Vector(b), t)
            octax(g, COP, c - (Vector(b) - Vector(a)).normalized() * 0.05, c + (Vector(b) - Vector(a)).normalized() * 0.05, 0.20, 0.20)
        ball(g, COP, b, 0.22, n=8)
    spark(g, YEL if not R.at(1) else G, [(2.70, 7.06, z), (2.98, 6.70, z), (2.78, 6.40, z), (3.10, 6.10, z), (3.02, 5.82, z)], w=0.09, t=0.06)
    g.b(YEL, 1.30, 2.10, 5.92, 6.00, z - 0.06, z + 0.06) if False else None


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # mini battery with glowing charge
        battery(g, (0.0, -0.06, 0.0), 0.36, 1.00, axis='y', cap=0.30, n=10)
        for k in range(3):
            g.b('Glow', -0.16, 0.16, -0.46 + k * 0.20, -0.32 + k * 0.20, 0.34, 0.40)
        plus(g, BLK, (0.0, 0.34, 0.36), 0.08, t=0.04)
    corebase.cell(g, R, body=YEL, heart=heart)
