# GOURD — Root components (rank 10, tier 1), Root core (Power cell with a bottle-gourd heart)
# Read: a calabash / bottle-gourd vine robot — butter-yellow ribbed bulbs with dark-green stripes, brown stems,
# curly green tendrils and big vine leaves. Head = tall bottle gourd (two bulbs + stem), pads = wide flat ribbed
# squashes with a leaf, back = calabash water flask on a rope, wings = huge vine leaves with tendrils.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w3flib import ribbed, leafplate, curl

THEME = {
    'name': 'gourd', 'core': 'cell',
    'colors': {'Body': (0.96, 0.74, 0.28), 'Body2': (0.26, 0.48, 0.16), 'Body3': (0.48, 0.80, 0.26),
               'Body4': (0.52, 0.32, 0.15), 'Dark': (0.14, 0.11, 0.07), 'Ring1': (0.48, 0.80, 0.26), 'Ring2': (0.96, 0.74, 0.28)},
}
GD, STR, LF, ST = 'Body', 'Body2', 'Body3', 'Body4'


def bulb(t):          # round bulb profile
    return 0.55 + 0.45 * math.sin(math.pi * t)


def leafy(g, a, b, w, z, kind=LF):
    leafplate(g, kind, a, b, w, z, t=0.06, veink=STR)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        ribbed(g, GD, STR, LX, 0.0, 0.66, 1.08, 1.88, ribs=8, bulge=lambda t: 0.82 + 0.18 * math.sin(math.pi * t))
        g.neon(R.at(1), 'F', 0.66, LX - 0.24, LX + 0.24, 1.46, 1.49, t=0.03)

    def foot(g, R):                                                                # squash-shaped foot
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.14, -0.96, 1.20)
        ribbed(g, GD, STR, LX, 0.14, 0.70, 0.12, 0.76, ribs=4, n=4, bulge=lambda t: 0.80 + 0.20 * math.sin(math.pi * t), rz=1.02)
        octcol(g, ST, LX, 1.06, 0.10, 0.40, 0.62)                                    # little stem at the toe
        leafy(g, (LX - 0.10, 0.70, 0.0), (LX - 0.60, 0.90, 0.0), 0.18, 0.0)
        g.neon(R.at(1), 'S', LX + 0.70, -0.70, 0.80, 0.42, 0.46, t=0.03)

    def knee(g, R):
        leafplate(g, LF, (LX - 0.30, 2.24, 0.70), (LX + 0.36, 1.72, 0.70), 0.26, 0.70, veink=STR)
        curl(g, STR, (LX + 0.40, 2.00, 0.80), 0.20, turns=1.3, axis='z', n=10, sz=0.045)

    def thigh(g, R):
        for x in (-0.36, 0.0, 0.36):                                                # stripes on the thigh
            g.b(STR, LX + x - 0.07, LX + x + 0.07, 2.16, 2.72, 0.52, 0.56)
        g.chain(STR, [(LX + 0.62, 2.76, -0.40), (LX + 0.66, 2.40, 0.10), (LX + 0.64, 2.10, 0.50)], 0.05, 0.04)
    leg(g, R, thigh=GD, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=GD, chest=GD, belly=GD, skip=('pecs', 'abs'))
    # big ribbed gourd belly
    ribbed(g, GD, STR, 0.0, 0.10, 0.86, 2.70, 3.96, ribs=10, bulge=lambda t: 0.80 + 0.20 * math.sin(math.pi * t), rz=0.60)
    # vertical stripes on chest frame
    for sx in (-1, 1):
        for x in (0.86, 1.22):
            g.b(STR, sx * x - 0.07, sx * x + 0.07, 4.62, 5.70, 0.70, 0.74)
    # vine wrapping across the chest + leaves at the collar
    g.chain(STR, [(-1.40, 5.70, 0.72), (-0.90, 5.40, 0.80), (-0.60, 5.50, 0.80), (0.0, 5.44, 0.80), (0.70, 5.52, 0.80), (1.30, 5.20, 0.76)], 0.06, 0.05)
    for (a, b_, w) in (((-0.50, 5.60), (-1.10, 6.10), 0.24), ((0.60, 5.60), (1.20, 6.00), 0.22), ((1.10, 5.30), (1.50, 4.80), 0.20)):
        leafy(g, (a[0], a[1], 0.0), (b_[0], b_[1], 0.0), w, 0.84)
    curl(g, STR, (1.36, 4.30, 0.70), 0.22, turns=1.4, axis='z', n=12, sz=0.045)
    g.neon(R.at(1), 'F', 0.70, -0.30, 0.30, 3.30, 3.33, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # tall bottle gourd: big lower bulb (face) + small upper bulb + stem + tendril
    ribbed(g, GD, STR, 0.0, 0.0, 0.78, 6.10, 7.22, ribs=10, bulge=bulb, rz=0.66)
    octcol(g, GD, 0.0, 0.0, 0.30, 7.18, 7.42)
    ribbed(g, GD, STR, 0.0, 0.0, 0.44, 7.38, 7.96, ribs=8, bulge=bulb)
    octcol(g, ST, 0.0, 0.0, 0.08, 7.92, 8.16)
    g.b(ST, -0.02, 0.18, 8.06, 8.16, -0.05, 0.05)
    curl(g, STR, (0.18, 7.90, 0.10), 0.20, turns=1.5, axis='z', n=12, sz=0.04, phase=0.0)
    leafy(g, (0.06, 7.96, 0.0), (-0.70, 8.12, 0.0), 0.22, 0.04)
    # carved face: two glowing eyes + smile
    for sx in (-1, 1):
        g.b(D, sx * 0.30 - 0.15, sx * 0.30 + 0.15, 6.62, 6.86, 0.60, 0.68)
        g.b('Eyes', sx * 0.30 - 0.10, sx * 0.30 + 0.10, 6.66, 6.82, 0.66, 0.71)
    g.b(D, -0.24, 0.24, 6.34, 6.42, 0.62, 0.68)
    g.b(D, -0.32, -0.24, 6.40, 6.48, 0.60, 0.67); g.b(D, 0.24, 0.32, 6.40, 6.48, 0.60, 0.67)
    g.neon(R.at(1), 'F', 0.60, -0.20, 0.20, 7.28, 7.31, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        ribbed(g, GD, STR, 2.09, 0.0, 0.66, 2.82, 3.98, ribs=8, bulge=lambda t: 0.82 + 0.18 * math.sin(math.pi * t))
        g.hull(LF, [(2.70 + t, y, z) for (y, z) in ((3.84, 0.0), (3.40, 0.32), (2.96, 0.0), (3.40, -0.32)) for t in (0, 0.06)])
        curl(g, STR, (2.80, 3.40, 0.0), 0.22, turns=1.2, axis='x', n=10, sz=0.045)
        g.neon(R.at(1), 'F', 0.66, 1.76, 2.42, 3.40, 3.43, t=0.03)

    def upper(g, R):
        g.chain(STR, [(1.62, 5.00, 0.44), (2.00, 4.70, 0.46), (2.34, 4.40, 0.44)], 0.05, 0.04)

    def fist(g, R):
        block_fist(g, R, shell=GD, knuckle=STR, palm=ST)
    arm(g, R, upper=GD, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=GD, layers=1, skip=('front', 'crest', 'side'))
    # wide, flat ribbed squash (head is a TALL bottle — pads are low and wide)
    ribbed(g, GD, STR, 2.06, 0.0, 0.96, 5.90, 6.66, ribs=12, bulge=lambda t: 0.78 + 0.22 * math.sin(math.pi * t), rz=0.86)
    octcol(g, ST, 2.06, 0.0, 0.10, 6.62, 6.96)
    g.b(ST, 2.06, 2.30, 6.88, 6.96, -0.05, 0.05)
    leafy(g, (2.10, 6.70, 0.0), (1.30, 7.10, 0.0), 0.30, 0.10)
    curl(g, STR, (2.36, 6.90, 0.0), 0.18, turns=1.4, axis='z', n=10, sz=0.04)
    if R.at(1):
        g.f(G, 'S', 3.0, -0.08, 0.08, 6.18, 6.36, 0, 0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=GD)
    # calabash water flask on a rope strap, cork stopper, little cup gourd beside it
    ribbed(g, GD, STR, 0.10, -1.44, 0.66, 3.56, 4.80, ribs=10, bulge=bulb, rz=0.50)
    octcol(g, GD, 0.10, -1.44, 0.26, 4.76, 5.04)
    ribbed(g, GD, STR, 0.10, -1.44, 0.40, 5.00, 5.60, ribs=8, bulge=bulb, rz=0.34)
    octcol(g, ST, 0.10, -1.44, 0.14, 5.56, 5.84)                                     # cork
    for y in (4.84, 4.96):                                                          # rope
        g.b(ST, -0.22, 0.42, y, y + 0.06, -1.74, -1.14)
    g.chain(ST, [(-0.80, 5.70, -1.02), (-0.30, 5.10, -1.70), (0.30, 4.40, -1.88), (0.80, 3.70, -1.70)], 0.05, 0.05)
    ribbed(g, GD, STR, -0.66, -1.36, 0.30, 3.70, 4.30, ribs=6, bulge=bulb)
    g.b(G if R.at(1) else ST, -0.06, 0.26, 4.10, 4.30, -1.96, -1.90)


def wings(p, g, R):
    base.wing_root(g, R)
    ribbed(g, GD, STR, 1.04, -1.56, 0.30, 5.30, 5.90, ribs=6, bulge=bulb)            # small gourd knob at the root
    g.chain(STR, [(1.00, 5.60, -1.62), (1.60, 6.10, -1.70), (2.20, 6.30, -1.74)], 0.08, 0.06)
    # two huge vine leaves (5-lobe read: main blade + side lobes) + tendril
    leafplate(g, LF, (1.20, 5.90), (3.40, 7.60), 0.70, -1.72, veink=STR)
    leafplate(g, STR, (1.30, 5.60), (3.30, 5.10), 0.46, -1.84, veink=LF)
    leafplate(g, LF, (1.60, 6.10), (2.20, 7.70), 0.30, -1.62, veink=STR)
    curl(g, STR, (3.10, 6.00, -1.70), 0.30, turns=1.6, axis='z', n=14, sz=0.05)
    if R.at(1):
        g.st(G, (1.40, 6.06, -1.68), (3.10, 7.36, -1.68), 0.05, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):
        ribbed(g, G, STR, 0.0, 0.25, 0.36, -0.80, -0.06, ribs=8, bulge=bulb)
        octcol(g, G, 0.0, 0.25, 0.14, -0.10, 0.06)
        ribbed(g, G, STR, 0.0, 0.25, 0.24, 0.02, 0.48, ribs=6, bulge=bulb)
        octcol(g, ST, 0.0, 0.25, 0.05, 0.46, 0.62)
    corebase.cell(g, R, body=GD, heart=heart, skip=('handle',))
    leafy(g, (0.0, 1.00, 0.0), (-0.80, 1.30, 0.0), 0.26, 0.10)
    curl(g, STR, (0.40, 1.16, 0.10), 0.22, turns=1.4, axis='z', n=10, sz=0.05)
    g.ring('Ring1', 1.24, 0.07, 0.07, n=12)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        x, y = 1.24 * math.cos(a), 1.24 * math.sin(a)
        g.ob('Ring1', (x, y, 0.0), (0.18, 0.09, 0.05), rot=(0, 0, a + 0.6))
