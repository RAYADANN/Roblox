# STAG — Cracked components (rank 6, tier 1), Legendary core (Crystal whose claws are antlers; topper "bois")
# Read: a forest STAG — chestnut fur, cream bib/muzzle/belly, white spots, black nose, tall ears, huge branching
# antlers, cloven black hooves, shaggy dark neck mane, autumn oak branches.
# Head = deer head with snout, ears and big branching antlers; pads = shaggy fur mane with hanging tufts;
# legs = slim fur shins with cream ankle tufts + cloven hooves; forearms = fur bracer with antler-tine spurs;
# chest = cream bib with spots; back = mossy oak log with a mushroom; wings = oak branches with autumn leaves + acorns.
# Tier 1: thin neon lines only.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5olib import cyl, ball, horn, bezier, leaf3

THEME = {
    'name': 'stag', 'core': 'crystal',
    'colors': {'Body': (0.58, 0.34, 0.17), 'Body2': (0.95, 0.88, 0.72), 'Body3': (0.86, 0.78, 0.58),
               'Body4': (0.36, 0.19, 0.10), 'Dark': (0.12, 0.10, 0.09)},
}
FUR, CREAM, BONE, MANE = 'Body', 'Body2', 'Body3', 'Body4'


def antler(g, root, sx=1, s=1.0, kind=BONE, tines=3):
    """branching antler: main beam sweeping up/out/back + forward tines"""
    x, y, z = root
    beam = [(x, y, z), (x + sx * 0.40 * s, y + 0.26 * s, z - 0.05 * s), (x + sx * 0.80 * s, y + 0.58 * s, z - 0.16 * s),
            (x + sx * 1.02 * s, y + 0.94 * s, z - 0.22 * s), (x + sx * 1.10 * s, y + 1.28 * s, z - 0.14 * s)]
    horn(g, kind, beam, 0.13 * s, 0.05 * s, n=6)
    for i in range(tines):
        b = beam[1 + i]
        tip = (b[0] + sx * (0.06 + 0.10 * i) * s, b[1] + (0.42 - 0.06 * i) * s, b[2] + (0.26 - 0.04 * i) * s)
        horn(g, kind, [b, ((b[0] + tip[0]) / 2, (b[1] + tip[1]) / 2 + 0.04 * s, (b[2] + tip[2]) / 2), tip], 0.09 * s, 0.035 * s, n=6)
    g.spike(kind, beam[2], (beam[2][0] + sx * 0.42 * s, beam[2][1] + 0.12 * s, beam[2][2] - 0.10 * s), 0.10 * s, 0.10 * s)
    return beam


def spots(g, face, pl, pts, r=0.07, sym=False):
    for (u, v) in pts:
        g.f(CREAM, face, pl, u - r, u + r, v - r, v + r, 0, 0.03, sym=sym)


def hoof(g, x, z0, z1):
    g.hull(D, [(x - 0.26, 0.0, z0), (x + 0.26, 0.0, z0), (x - 0.26, 0.0, z1), (x + 0.26, 0.0, z1),
               (x - 0.22, 0.42, z0 + 0.06), (x + 0.22, 0.42, z0 + 0.06), (x - 0.18, 0.30, z1 - 0.10), (x + 0.18, 0.30, z1 - 0.10)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # slim furred shin, cream back stripe
        octcone(g, FUR, LX, 0.0, 0.44, 0.56, 1.10, 1.86)
        g.b(CREAM, LX - 0.20, LX + 0.20, 1.14, 1.80, -0.58, -0.48)
        spots(g, 'S', LX + 0.54, [(0.10, 1.60), (-0.16, 1.40), (0.20, 1.28)])
        g.neon(R.at(1), 'F', 0.54, LX - 0.20, LX + 0.20, 1.50, 1.53, t=0.03)

    def foot(g, R):                                                                  # cloven hoof + cream fetlock tuft
        g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.12, -0.78, 0.30)
        hoof(g, LX - 0.29, -0.10, 1.20)
        hoof(g, LX + 0.29, -0.10, 1.20)
        g.b(D, LX - 0.56, LX + 0.56, 0.12, 0.62, -0.74, 0.20)
        for (dx, dz) in ((-0.30, 0.30), (0.0, 0.40), (0.30, 0.30), (-0.40, -0.10), (0.40, -0.10), (0.0, -0.50)):
            g.ob(CREAM, (LX + dx, 0.72, dz), (0.16, 0.14, 0.14), rot=(dz * 0.8, 0, -dx))
        g.spike(D, (LX, 0.40, -0.70), (LX, 0.10, -1.06), 0.20, 0.16)                  # dew claw

    def knee(g, R):
        g.b(FUR, LX - 0.30, LX + 0.30, 1.86, 2.18, 0.44, 0.60)
        g.b(CREAM, LX - 0.14, LX + 0.14, 1.94, 2.10, 0.60, 0.64)

    def thigh(g, R):
        spots(g, 'S', LX + 0.58, [(-0.24, 2.56), (0.10, 2.40), (0.30, 2.62), (-0.04, 2.24)])
    leg(g, R, thigh=FUR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=FUR, chest=FUR, belly=CREAM, skip=('pecs',))
    # cream bib (inverted shield) around the core bay, white spots on the flanks, shaggy chest ruff
    for sx in (-1, 1):
        g.hull(CREAM, [(sx * 0.72, 5.70, 0.72), (sx * 1.30, 5.70, 0.72), (sx * 0.72, 4.20, 0.72), (sx * 0.72, 5.70, 0.80),
                       (sx * 1.30, 5.70, 0.80), (sx * 0.72, 4.20, 0.80)])
        spots(g, 'S', sx * 1.48, [(-0.40, 4.40), (-0.10, 4.20), (0.20, 4.46), (-0.50, 5.20)], sym=False) if sx > 0 else None
    for i, x in enumerate((-0.80, -0.48, -0.16, 0.16, 0.48, 0.80)):
        g.ob(MANE, (x, 5.86 - 0.04 * (i % 2), 0.66), (0.18, 0.20, 0.10), rot=(0.4, 0, 0.3 * (1 if x > 0 else -1)))
    g.neon(R.at(1), 'F', 0.72, -0.60, 0.60, 3.98, 4.01, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(FUR, -0.56, 0.56, 6.10, 7.20, -0.60, 0.44)                                    # skull
    g.hull(FUR, [(-0.40, 6.20, 0.44), (0.40, 6.20, 0.44), (-0.44, 6.90, 0.44), (0.44, 6.90, 0.44),
                 (-0.26, 6.16, 1.06), (0.26, 6.16, 1.06), (-0.26, 6.56, 1.00), (0.26, 6.56, 1.00)])   # snout
    g.hull(CREAM, [(-0.28, 6.10, 0.60), (0.28, 6.10, 0.60), (-0.28, 6.10, 1.10), (0.28, 6.10, 1.10),
                   (-0.28, 6.30, 0.60), (0.28, 6.30, 0.60), (-0.27, 6.30, 1.10), (0.27, 6.30, 1.10)])  # cream muzzle/jaw
    g.b(D, -0.18, 0.18, 6.36, 6.58, 1.00, 1.12)                                        # black nose
    g.b(CREAM, -0.10, 0.10, 6.70, 7.18, 0.44, 0.50)                                    # blaze
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.24, sx * 0.54)), 6.78, 6.98, 0.40, 0.48)
        g.b('Eyes', *sorted((sx * 0.28, sx * 0.48)), 6.82, 6.96, 0.46, 0.50)
        # ears: long leaf shapes sticking out sideways
        leaf3(g, FUR, (sx * 0.50, 7.06, -0.10), (sx * 1.06, 7.30, -0.20), 0.20, t=0.08, nrm=(0, 0.3, 1))
        leaf3(g, CREAM, (sx * 0.54, 7.07, -0.04), (sx * 0.98, 7.29, -0.13), 0.11, t=0.04, nrm=(0, 0.3, 1))
        antler(g, (sx * 0.30, 7.16, -0.20), sx=sx, s=0.80, tines=3)
    g.vent('K', -0.60, -0.36, 0.36, 6.40, 6.90, 3, back=G if R.at(1) else D)


def arms(p, g, R):
    def fore(g, R):                                                                  # fur bracer + cream cuff + antler spurs
        octcol(g, FUR, 2.09, 0.0, 0.62, 3.10, 3.96)
        octcol(g, CREAM, 2.09, 0.0, 0.70, 2.84, 3.14)
        spots(g, 'F', 0.62, [(1.86, 3.70), (2.30, 3.50), (2.04, 3.30)])
        for (y, L) in ((3.70, 0.50), (3.30, 0.36)):
            horn(g, BONE, bezier((2.66, y, -0.10), (3.00, y + 0.10, -0.20), (3.14, y + L, -0.36), n=3), 0.08, 0.03, n=6)
        g.neon(R.at(1), 'S', 2.72, -0.40, 0.40, 3.00, 3.03, t=0.03)

    def upper(g, R):
        g.f(MANE, 'S', 2.36, -0.36, 0.36, 4.40, 5.00, 0, 0.08)

    def fist(g, R):
        block_fist(g, R, shell=FUR, knuckle=D, palm=D)
    arm(g, R, upper=FUR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=MANE, layers=1, skip=('front', 'side', 'crest', 'back'))
    # shaggy fur mane: layered tufts pointing down/out, cream underfur, a short antler-tine crest
    for row, (y, L, k) in enumerate(((6.90, 0.55, MANE), (6.56, 0.60, FUR), (6.20, 0.55, MANE))):
        for i in range(5):
            z = -0.64 + 0.32 * i
            x = 2.10 + 0.70 - 0.08 * row
            g.taper(k, (1.60 + row * 0.10, y, z), (x + 0.30, y - L, z * 1.15), 0.30, 0.22, 0.10, 0.06, up=(0, 1, 0))
    g.ob(MANE, (2.0, 6.70, 0.0), (0.66, 0.26, 0.70))
    for i in range(4):
        z = -0.48 + 0.32 * i
        g.taper(CREAM, (2.86, 5.84, z), (3.06, 5.40, z * 1.1), 0.20, 0.10, 0.06, 0.04, up=(0, 1, 0))
    horn(g, BONE, bezier((1.80, 6.90, -0.30), (1.90, 7.30, -0.40), (2.20, 7.50, -0.70), n=3), 0.08, 0.03, n=6)
    horn(g, BONE, bezier((1.80, 6.90, 0.10), (1.92, 7.22, 0.10), (2.30, 7.30, 0.20), n=3), 0.07, 0.03, n=6)
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.66, 5.69, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=FUR)
    # mossy oak log: bark cylinder lying across the back, cut rings at the ends, moss + a red-cap mushroom
    cyl(g, MANE, (0.0, 4.50, -1.46), 0.54, 1.86, axis='x', n=8)
    for sx in (-1, 1):
        cyl(g, BONE, (sx * 0.94, 4.50, -1.46), 0.48, 0.04, axis='x', n=8)
        cyl(g, FUR, (sx * 0.96, 4.50, -1.46), 0.26, 0.03, axis='x', n=8)
    for x in (-0.60, -0.20, 0.30, 0.70):
        g.b(D, x - 0.03, x + 0.03, 3.98, 5.02, -2.02, -1.94, flat=True)
    ball(g, 'Body4', (-0.30, 5.02, -1.46), (0.50, 0.10, 0.36), n=8)
    octcol(g, CREAM, 0.40, -1.50, 0.06, 4.98, 5.30)
    ball(g, A if R.at(1) else FUR, (0.40, 5.32, -1.50), (0.24, 0.12, 0.24), n=8)
    for (dx, dz) in ((-0.08, 0.10), (0.10, -0.06)):
        g.b(CREAM, 0.40 + dx - 0.03, 0.40 + dx + 0.03, 5.40, 5.45, -1.50 + dz - 0.03, -1.50 + dz + 0.03)
    g.neon(R.at(1), 'K', -2.02, -0.50, 0.50, 4.50, 4.53, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # oak branch with forks, autumn leaves (cream/brown/rust) and acorns
    main = bezier((1.00, 5.60, z), (2.00, 5.80, z), (2.95, 7.30, z), n=4)
    horn(g, MANE, main, 0.14, 0.06, n=6)
    fork = bezier(main[2], (2.55, 5.50, z), (3.00, 5.30, z), n=3)
    horn(g, MANE, fork, 0.09, 0.04, n=6)
    for (a, b, w, k) in (((2.50, 6.30, z), (2.50, 7.40, z), 0.24, FUR), ((2.95, 7.30, z), (3.10, 7.80, z), 0.18, CREAM),
                         ((2.70, 6.80, z), (3.20, 6.50, z), 0.22, BONE), ((3.00, 5.30, z), (3.12, 4.80, z), 0.20, FUR),
                         ((2.40, 5.60, z), (2.30, 4.90, z), 0.20, CREAM)):
        leaf3(g, k, a, b, w, t=0.06, nrm=(0, 0, 1), vein=MANE, n=8, pw=0.6)
    for (x, y) in ((2.30, 5.90), (2.90, 6.10)):
        ball(g, BONE, (x, y - 0.10, z + 0.10), (0.11, 0.14, 0.11), n=6)
        octcol(g, MANE, x, z + 0.10, 0.12, y - 0.02, y + 0.06)
    g.b(FUR, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)
    if R.at(1):
        ball(g, G, (2.95, 7.30, z), 0.06, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # little stag head with antlers
        g.b(FUR, -0.26, 0.26, -0.30, 0.20, -0.22, 0.20)
        g.hull(CREAM, [(-0.16, -0.30, 0.20), (0.16, -0.30, 0.20), (-0.12, -0.10, 0.46), (0.12, -0.10, 0.46),
                       (-0.16, 0.0, 0.20), (0.16, 0.0, 0.20)])
        g.b(D, -0.06, 0.06, -0.12, -0.04, 0.44, 0.50)
        for sx in (-1, 1):
            g.b('Glow', *sorted((sx * 0.08, sx * 0.20)), 0.02, 0.10, 0.20, 0.24)
            antler(g, (sx * 0.14, 0.18, -0.04), sx=sx, s=0.42, tines=2)
    corebase.crystal(g, R, body=FUR, heart=heart)
