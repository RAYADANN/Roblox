# DONUT — Overmind components (rank 15, tier 2), Kernel core (Gyro with a frosted donut heart)
# Read: pink-frosted bakery donut. The head IS a standing donut (face in the hole), the core bay is framed by a
# big frosted donut, stacked flat donuts on the pads, donut bracelets, frosting drips + sprinkles everywhere,
# a coffee mug with steam on the back, two big frosted donut rings as wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w2clib import cyl, ring
from w3dlib import torus, frosted_donut

THEME = {
    'name': 'donut', 'core': 'gyro',
    'colors': {'Body': (0.90, 0.62, 0.32), 'Body2': (1.00, 0.46, 0.70), 'Body3': (0.42, 0.22, 0.12),
               'Body4': (0.99, 0.95, 0.86), 'Dark': (0.14, 0.09, 0.10), 'Ring1': (1.00, 0.46, 0.70), 'Ring2': (0.42, 0.22, 0.12)},
}
DOUGH, FROST, CHOC, CREAM = 'Body', 'Body2', 'Body3', 'Body4'
SPR = (CREAM, A, CHOC, 'Body2')


def drip(g, x, ytop, z0, z1, L, w=0.09, kind=FROST, face='F'):
    """frosting drip hanging down a face: face F (z1 = outer), S (x outer = z1 param)"""
    if face == 'F':
        g.b(kind, x - w, x + w, ytop - L, ytop, z0, z1)
        g.b(kind, x - w * 1.3, x + w * 1.3, ytop - L - 0.07, ytop - L + 0.06, z0, z1 + 0.02)
    else:
        g.b(kind, z0, z1, ytop - L, ytop, x - w, x + w)
        g.b(kind, z0, z1 + 0.02, ytop - L - 0.07, ytop - L + 0.06, x - w * 1.3, x + w * 1.3)


def sprinkles_on(g, face, pl, pts, t=0.03):
    for i, (u, v) in enumerate(pts):
        k = SPR[i % 3]
        rot = (i * 0.9) % 3.0
        if face == 'F':
            g.ob(k, (u, v, pl + t), (0.07, 0.025, 0.025), rot=(0, 0, rot), flat=True)
        elif face == 'T':
            g.ob(k, (u, pl + t, v), (0.07, 0.025, 0.025), rot=(0, rot, 0), flat=True)
        elif face == 'S':
            g.ob(k, (pl + t, v, u), (0.025, 0.025, 0.07), rot=(rot, 0, 0), flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, DOUGH, LX, 0.0, 0.60, 1.10, 1.86)
        octcol(g, CHOC, LX, 0.0, 0.64, 1.64, 1.86)                                      # chocolate glaze band
        for (x, L) in ((-0.34, 0.20), (0.0, 0.32), (0.30, 0.16)):
            drip(g, LX + x, 1.66, 0.50, 0.66, L, w=0.08, kind=CHOC)
        g.neon(R.at(2), 'S', LX + 0.62, -0.30, 0.30, 1.30, 1.34, t=0.03)

    def foot(g, R):                                                                     # dough boot + frosted toe + ankle donut
        g.b(D, LX - 0.64, LX + 0.64, 0.0, 0.14, -0.92, 1.24)
        g.b(DOUGH, LX - 0.60, LX + 0.60, 0.14, 0.72, -0.86, 0.96)
        g.b(DOUGH, LX - 0.50, LX + 0.50, 0.14, 0.58, 0.96, 1.26)
        g.b(FROST, LX - 0.62, LX + 0.62, 0.50, 0.66, 0.30, 1.28)
        for (x, L) in ((-0.40, 0.18), (-0.06, 0.26), (0.30, 0.14)):
            drip(g, LX + x, 0.56, 1.18, 1.30, L, w=0.07)
        sprinkles_on(g, 'T', 0.66, [(LX - 0.38, 0.60), (LX - 0.08, 1.00), (LX + 0.26, 0.70), (LX + 0.40, 1.12), (LX - 0.30, 1.14)])
        frosted_donut(g, (LX, 0.86, 0.0), 0.62, 0.20, 'y', DOUGH, FROST, sprk=SPR[:3], n=10, h=0.30)
        g.neon(R.at(1), 'F', 1.26, LX - 0.30, LX + 0.30, 0.24, 0.28, t=0.03)

    def thigh(g, R):
        g.b(FROST, LX - 0.62, LX + 0.62, 2.60, 2.80, -0.58, 0.60)
        for (x, L) in ((-0.40, 0.18), (-0.10, 0.30), (0.24, 0.22), (0.46, 0.12)):
            drip(g, LX + x, 2.62, 0.52, 0.64, L, w=0.07)
        sprinkles_on(g, 'T', 2.80, [(LX - 0.40, 0.30), (LX, -0.20), (LX + 0.36, 0.20), (LX - 0.10, 0.40)])

    def knee(g, R):
        g.vsphere(FROST, (LX, 2.00, 0.56), (0.34, 0.18, 0.16), n=2)
        g.b(G if R.at(2) else A, LX - 0.05, LX + 0.05, 1.96, 2.04, 0.70, 0.74)
    leg(g, R, thigh=DOUGH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=DOUGH, chest=DOUGH, belly=CHOC, skip=('pecs',))
    # big frosted donut framing the core bay (core sits in the hole)
    frosted_donut(g, (0.0, 4.64, 0.74), 0.92, 0.24, 'z', DOUGH, FROST, sprk=SPR[:3], n=11, h=0.34,
                  drips=(-0.5, -1.0, -2.0, -2.6), seed=3)
    # frosting cap over the shoulders/collar with drips down the chest
    g.b(FROST, -1.50, 1.50, 5.62, 5.80, -0.92, 0.74)
    for (x, L) in ((-1.30, 0.30), (-1.12, 0.18), (1.18, 0.36), (1.36, 0.16), (-0.05, 0.12)):
        drip(g, x, 5.64, 0.70, 0.78, L, w=0.08)
    sprinkles_on(g, 'T', 5.80, [(-1.20, 0.30), (-0.90, -0.40), (-0.60, 0.50), (0.70, 0.40), (1.00, -0.30), (1.30, 0.20), (0.0, -0.60)])
    # chocolate belly glaze + cream filling line
    g.b(CREAM, -0.84, 0.84, 3.62, 3.70, -0.58, 0.48)
    g.neon(R.at(2), 'F', 0.58, -0.70, 0.70, 3.32, 3.35, t=0.03)
    if R.rank >= 15:
        sprinkles_on(g, 'F', 0.58, [(-0.6, 3.80), (-0.2, 3.46), (0.3, 3.82), (0.62, 3.44)])


def head(p, g, R):
    base.neck(g, R)
    # head = standing frosted donut, face plate in the hole
    c = (0.0, 7.08, 0.0)
    frosted_donut(g, c, 0.70, 0.32, 'z', DOUGH, FROST, sprk=SPR[:3], n=11, h=0.92,
                  drips=(-0.35, -0.9, -2.25, -2.8, -1.57 + 3.14 * 0.0 - 0.0), seed=1)
    g.b(D, -0.44, 0.44, 6.66, 7.50, -0.34, 0.24)                                        # face plate in the hole
    for sx in (-1, 1):
        g.b('Eyes', sx * 0.20 - 0.09, sx * 0.20 + 0.09, 7.04, 7.28, 0.24, 0.30)
        g.b(FROST, sx * 0.30 - 0.06, sx * 0.30 + 0.06, 6.86, 6.92, 0.24, 0.28, flat=True)   # blush
    g.b(CREAM, -0.12, 0.12, 6.84, 6.88, 0.24, 0.28, flat=True)                           # smile
    g.b(CREAM, -0.16, -0.12, 6.88, 6.94, 0.24, 0.28, flat=True); g.b(CREAM, 0.12, 0.16, 6.88, 6.94, 0.24, 0.28, flat=True)
    g.b(D, -0.30, 0.30, 6.02, 6.20, -0.30, 0.30)                                         # neck socket
    if R.at(2):                                                                          # cherry on top
        g.vsphere(A, (0.0, 8.02, 0.10), (0.14, 0.12, 0.14), n=2)
        g.st(CHOC, (0.0, 8.10, 0.10), (0.08, 8.18, 0.00), 0.03, 0.03)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, DOUGH, 2.09, 0.0, 0.62, 2.84, 3.96)
        octcol(g, CHOC, 2.09, 0.0, 0.66, 3.74, 3.96)
        for (x, L) in ((1.80, 0.20), (2.10, 0.30), (2.40, 0.14)):
            drip(g, x, 3.76, 0.56, 0.68, L, w=0.07, kind=CHOC)
        frosted_donut(g, (2.09, 3.20, 0.0), 0.66, 0.18, 'y', DOUGH, FROST, sprk=SPR[:3], n=10, h=0.30)   # donut bracelet
        g.neon(R.at(2), 'S', 2.72, -0.30, 0.30, 3.50, 3.53, t=0.03)

    def upper(g, R):
        g.b(FROST, 1.56, 2.40, 4.92, 5.08, -0.44, 0.44)
        drip(g, 0.0, 4.96, 2.38, 2.44, 0.20, w=0.07, face='S')

    def fist(g, R):
        block_fist(g, R, shell=DOUGH, knuckle=FROST, palm=CHOC)
    arm(g, R, upper=DOUGH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CHOC, layers=1, skip=('front', 'crest', 'side'))
    # stack of flat frosted donuts on the pad (2 at tier 2, a third smaller one from rank 16)
    frosted_donut(g, (2.04, 6.62, 0.0), 0.66, 0.22, 'y', DOUGH, FROST, sprk=SPR[:3], n=10, h=0.34,
                  drips=(0.3, 1.6, 2.9, 4.4), seed=2)
    frosted_donut(g, (2.04, 6.98, 0.0), 0.50, 0.18, 'y', DOUGH, CHOC, n=10, h=0.28, seed=5)
    sprinkles_on(g, 'T', 7.14, [(1.62, 0.0), (2.46, 0.10), (2.04, 0.44), (2.10, -0.46)])
    if R.rank >= 16:
        frosted_donut(g, (2.04, 7.26, 0.0), 0.34, 0.12, 'y', DOUGH, FROST, n=10, h=0.20)
    g.f(FROST, 'S', 2.84, -0.60, 0.60, 6.20, 6.40, 0, 0.06)
    drip(g, -0.30, 6.22, 2.84, 2.92, 0.30, w=0.08, face='S')
    drip(g, 0.24, 6.22, 2.84, 2.92, 0.20, w=0.08, face='S')
    g.neon(R.at(2), 'S', 2.92, -0.50, 0.50, 5.80, 5.83, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=DOUGH)
    # coffee mug with handle and steam + a mini donut leaning on it
    octcol(g, CREAM, 0.0, -1.48, 0.56, 3.70, 5.30)
    octcol(g, FROST, 0.0, -1.48, 0.58, 4.30, 4.56)
    octcol(g, CHOC, 0.0, -1.48, 0.48, 5.30, 5.34)
    torus(g, CREAM, (0.62, 4.56, -1.48), 0.28, 0.07, 'z', n=8, h=0.14, a0=-1.6, a1=1.6)
    if R.at(2):
        for (x, ph) in ((-0.18, 0.0), (0.16, 1.0)):
            g.chain(G, [(x, 5.40, -1.48), (x + 0.10, 5.70, -1.48), (x - 0.06, 6.00, -1.50), (x + 0.06, 6.30, -1.48)], 0.05, 0.03)
    frosted_donut(g, (-0.56, 4.00, -1.78), 0.30, 0.10, 'z', DOUGH, FROST, sprk=SPR[:2], n=10, h=0.16, front=-1)


def wings(p, g, R):
    base.wing_root(g, R)
    g.taper(DOUGH, (1.06, 5.66, -1.40), (1.60, 6.00, -1.56), 0.26, 0.20, 0.22, 0.18)
    # big frosted donut ring (facing back) + smaller one below
    frosted_donut(g, (2.40, 6.42, -1.62), 0.82, 0.30, 'z', DOUGH, FROST, sprk=SPR[:3], n=9, h=0.46, front=-1,
                  drips=(-0.3, -1.2, -2.0, -2.9), seed=4)
    frosted_donut(g, (1.86, 4.70, -1.56), 0.46, 0.18, 'z', DOUGH, CHOC, n=8, h=0.30, front=-1, seed=6)
    torus(g, FROST, (2.40, 6.42, -1.62 + 0.14), 0.82, 0.27, 'z', n=10, h=0.24)                # frosting on the front face too
    torus(g, CHOC, (1.86, 4.70, -1.56 + 0.09), 0.46, 0.16, 'z', n=8, h=0.16)
    g.taper(DOUGH, (1.20, 5.40, -1.46), (1.70, 5.10, -1.54), 0.22, 0.18, 0.20, 0.16)
    if R.at(2):                                                                           # energy membrane in the hole
        cyl(g, G, (2.40, 6.42, -1.62), 0.40, 0.04, 'z', n=10)
    if R.rank >= 17:
        cyl(g, G, (1.86, 4.70, -1.56), 0.24, 0.04, 'z', n=10)


def core(p, g, R):
    import corebase
    def heart(g, R):
        frosted_donut(g, (0.0, 0.0, 0.0), 0.36, 0.14, 'z', DOUGH, FROST, sprk=(CREAM, A), n=10, h=0.30, seed=2)
        cyl(g, G, (0.0, 0.0, 0.0), 0.20, 0.10, 'z', n=10)
    corebase.gyro(g, R, body=DOUGH, heart=heart)
    corebase.gyro_rings(g, R)
    # donut topper on the top beam
    frosted_donut(g, (0.0, 1.46, 0.0), 0.34, 0.12, 'y', DOUGH, FROST, sprk=(CREAM, CHOC), n=10, h=0.20)
