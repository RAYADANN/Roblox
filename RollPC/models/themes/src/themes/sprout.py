# SPROUT — Legendary components (rank 4, tier 0), Uncommon core (Power Cell holding a seedling in a pot; topper "pousse")
# Read: a SEEDLING in a terracotta pot — green leaves, two big cotyledon leaves, curly tendrils, brown soil,
# terracotta pots with rims, a watering can. Head = flowerpot with a two-leaf sprout growing out of the soil;
# pads = big cupped leaves with a dew drop; legs = pot greaves + root-claw boots; forearms = vine-wrapped pot
# bracers with a garden-trowel blade; back = watering can; wings = two giant sprout leaves on a curling stem.
# Tier 0: clean, almost no neon (only Glow from T1 via base helpers).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5olib import cyl, ball, horn, bezier, leaf3, curl

THEME = {
    'name': 'sprout', 'core': 'cell',
    'colors': {'Body': (0.40, 0.76, 0.24), 'Body2': (0.82, 0.44, 0.24), 'Body3': (0.36, 0.23, 0.14),
               'Body4': (0.80, 0.94, 0.48), 'Dark': (0.17, 0.15, 0.13)},
}
LEAF, POT, SOIL, LIME = 'Body', 'Body2', 'Body3', 'Body4'


def pot(g, cx, cz, r0, r1, y0, y1, rim=0.10, rz=None):
    """terracotta flower pot: tapered body + thick rim band"""
    octcone(g, POT, cx, cz, r0, r1, y0, y1 - rim * 1.2)
    octcol(g, POT, cx, cz, r1 * 1.10, y1 - rim * 1.4, y1)
    octcol(g, D, cx, cz, r1 * 1.04, y1 - rim * 1.5, y1 - rim * 1.38)


def sprout2(g, base_pt, h, s=1.0, nrm=(0, 0, 1), lean=0.0):
    """stem + two cotyledon leaves opening left/right"""
    x, y, z = base_pt
    top = (x + lean, y + h, z)
    horn(g, LEAF, bezier((x, y, z), (x - 0.05 * s, y + h * 0.5, z), top, n=3), 0.07 * s, 0.05 * s, n=6)
    for sg in (-1, 1):
        tip = (top[0] + sg * 0.62 * s, top[1] + 0.26 * s, top[2])
        leaf3(g, LEAF, top, tip, 0.22 * s, t=0.05, nrm=nrm, vein=LIME, cup=0.06 * s)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                   # terracotta pot greave
        octcone(g, POT, LX, 0.0, 0.50, 0.62, 1.10, 1.74)
        octcol(g, POT, LX, 0.0, 0.68, 1.70, 1.90)
        octcol(g, D, LX, 0.0, 0.64, 1.66, 1.70)
        for a in (0.9, 2.3):                                                           # little leaves poking out
            leaf3(g, LEAF, (LX + 0.40 * math.cos(a), 1.90, 0.40 * math.sin(a)),
                  (LX + 0.70 * math.cos(a), 2.12, 0.70 * math.sin(a)), 0.10, t=0.04, nrm=(0, 1, 0))
        g.neon(R.at(1), 'F', 0.60, LX - 0.24, LX + 0.24, 1.40, 1.43, t=0.03)

    def foot(g, R):                                                                   # root-claw boot
        g.b(D, LX - 0.58, LX + 0.58, 0.0, 0.14, -0.80, 0.90)
        g.b(SOIL, LX - 0.56, LX + 0.56, 0.14, 0.74, -0.76, 0.56)
        g.b(LEAF, LX - 0.60, LX + 0.60, 0.60, 0.70, -0.80, 0.60)
        for k in (-1, 0, 1):                                                          # three gnarled roots as toes
            x = LX + k * 0.36
            horn(g, SOIL, bezier((x, 0.40, 0.50), (x + k * 0.10, 0.36, 1.00), (x + k * 0.22, 0.04, 1.30), n=3), 0.15, 0.05, n=6)
        horn(g, SOIL, bezier((LX, 0.30, -0.70), (LX, 0.20, -1.00), (LX + 0.10, 0.02, -1.20), n=3), 0.13, 0.05, n=6)

    def knee(g, R):
        ball(g, LEAF, (LX, 2.00, 0.50), (0.30, 0.22, 0.12), n=8)
        leaf3(g, LEAF, (LX, 2.10, 0.56), (LX + 0.10, 2.50, 0.74), 0.14, t=0.04, nrm=(0, 0, 1), vein=LIME)

    def thigh(g, R):                                                                  # vine spiral
        pts = [(LX + 0.64 * math.cos(a), 2.20 + 0.12 * a, 0.58 * math.sin(a)) for a in [k * math.pi / 3 for k in range(5)]]
        horn(g, LEAF, pts, 0.05, 0.05, n=5)
    leg(g, R, thigh=SOIL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=LEAF, chest=LEAF, belly=SOIL, skip=('pecs', 'abs'))
    # pot-rim belt + soil belly, two leaf pecs, a vine sash with tiny leaves
    octcol(g, POT, 0.0, -0.05, 0.98, 3.30, 3.58, rz=0.70)
    octcol(g, D, 0.0, -0.05, 0.94, 3.26, 3.32, rz=0.66)
    g.b(SOIL, -0.80, 0.80, 3.58, 3.94, 0.30, 0.52)
    for sx in (-1, 1):
        leaf3(g, LEAF, (sx * 0.74, 4.86, 0.78), (sx * 1.44, 5.50, 0.78), 0.34, t=0.08, nrm=(0, 0, 1), vein=LIME)
    pts = [(-1.20 + 2.4 * k / 6, 5.62 - 1.7 * k / 6 + 0.06 * math.sin(k * 2.0), 0.80) for k in range(7)]
    horn(g, LEAF, pts, 0.06, 0.06, n=5)
    for k in (1, 3, 5):
        leaf3(g, LIME, pts[k], (pts[k][0] + 0.18, pts[k][1] + 0.16, 0.86), 0.07, t=0.03, nrm=(0, 0, 1))
    g.neon(R.at(1), 'F', 0.72, -0.60, 0.60, 3.46, 3.49, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    pot(g, 0.0, 0.0, 0.58, 0.80, 6.10, 7.18, rim=0.16)                                 # flowerpot head
    octcol(g, SOIL, 0.0, 0.0, 0.80, 7.10, 7.24)                                         # soil
    for (x, z) in ((-0.40, 0.20), (0.36, -0.30), (0.10, 0.42)):
        ball(g, SOIL, (x, 7.26, z), (0.14, 0.06, 0.12), n=6)
    sprout2(g, (0.0, 7.22, 0.0), 0.50, s=1.30)                                           # the sprout
    leaf3(g, LIME, (0.0, 7.70, 0.0), (0.02, 8.14, 0.06), 0.12, t=0.04, nrm=(1, 0, 0))   # new bud
    # face painted on the pot
    g.b(D, -0.48, 0.48, 6.46, 6.84, 0.60, 0.70)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.10, sx * 0.38)), 6.56, 6.76, 0.68, 0.74)
    g.b(D, -0.16, 0.16, 6.30, 6.36, 0.62, 0.68)                                          # little smile
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.16, sx * 0.22)), 6.34, 6.42, 0.62, 0.68)
    g.neon(R.at(1), 'F', 0.80, -0.50, 0.50, 6.98, 7.01, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                                  # pot bracer wrapped in vine
        octcone(g, POT, 2.09, 0.0, 0.56, 0.66, 2.84, 3.80)
        octcol(g, POT, 2.09, 0.0, 0.72, 3.74, 3.96)
        pts = [(2.09 + 0.70 * math.cos(a), 2.90 + 0.11 * a, 0.70 * math.sin(a)) for a in [k * math.pi / 4 for k in range(9)]]
        horn(g, LEAF, pts, 0.05, 0.05, n=5)
        for k in (2, 5, 8):
            leaf3(g, LEAF, pts[k], (pts[k][0] + 0.12, pts[k][1] + 0.26, pts[k][2] * 1.3), 0.10, t=0.04, nrm=(0, 0, 1))
        # garden trowel blade on the outer side
        g.taper(SOIL, (2.78, 3.70, 0.0), (2.78, 3.10, 0.0), 0.12, 0.12, 0.10, 0.10)
        g.hull(LIME, [(2.80 + dx, 3.10, sz * 0.22) for sz in (-1, 1) for dx in (0, 0.06)] +
               [(2.80 + dx, 2.30, 0.0) for dx in (0, 0.06)] + [(2.80 + dx, 2.70, sz * 0.26) for sz in (-1, 1) for dx in (0, 0.06)])
        g.neon(R.at(2), 'F', 0.66, 1.70, 2.48, 3.30, 3.33, t=0.03)

    def upper(g, R):
        leaf3(g, LEAF, (2.36, 4.50, 0.0), (2.70, 5.00, 0.0), 0.16, t=0.04, nrm=(1, 0, 0), vein=LIME)

    def fist(g, R):
        block_fist(g, R, shell=LEAF, knuckle=LIME, palm=D)
    arm(g, R, upper=LEAF, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SOIL, layers=1, skip=('front', 'side', 'crest', 'back'))
    # leafy pauldron: three big cupped leaves fanning out over the pad, curled tendril + dew drop
    for (a0, tip, w, k) in (((1.50, 6.40, 0.30), (3.30, 6.70, 0.50), 0.50, LEAF), ((1.50, 6.40, -0.30), (3.10, 7.10, -0.60), 0.44, LEAF),
                            ((1.60, 6.40, 0.0), (2.40, 7.50, 0.0), 0.34, LIME)):
        leaf3(g, k, a0, tip, w, t=0.10, nrm=(0.0, 0.35, 1.0), vein=LIME if k == LEAF else LEAF, cup=0.14, n=10)
    octcol(g, POT, 2.04, 0.0, 0.96, 5.62, 5.84, rz=0.92)                               # terracotta rim band
    horn(g, LEAF, bezier((1.60, 6.50, -0.20), (1.70, 7.10, -0.20), (2.00, 7.24, 0.10), n=3), 0.06, 0.04, n=5)
    curl(g, LEAF, (2.10, 7.30, 0.10), 0.12, turns=1.0, axis='z', n=6, sz=0.03)
    ball(g, G if R.at(1) else LIME, (3.10, 5.66, 0.32), 0.09, n=6)
    g.neon(R.at(1), 'F', 0.70, 1.40, 2.66, 5.70, 5.73, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=SOIL)
    # watering can: barrel body, top handle, long spout with a rose head, little sprout at the fill hole
    cyl(g, LIME, (0.0, 4.60, -1.42), 0.62, 1.30, axis='x', n=8)
    cyl(g, D, (-0.66, 4.60, -1.42), 0.64, 0.06, axis='x', n=8)
    cyl(g, D, (0.66, 4.60, -1.42), 0.64, 0.06, axis='x', n=8)
    g.b(LEAF, -0.40, 0.40, 5.20, 5.30, -1.50, -1.36)
    horn(g, LEAF, bezier((-0.40, 5.22, -1.42), (0.0, 5.70, -1.42), (0.40, 5.22, -1.42), n=4), 0.06, 0.06, n=5)
    g.taper(LIME, (0.58, 4.30, -1.42), (1.10, 5.40, -1.48), 0.16, 0.16, 0.10, 0.10)
    cyl(g, LEAF, (1.14, 5.48, -1.48), 0.14, 0.12, axis='y', n=8, r2=0.18)
    sprout2(g, (-0.30, 5.30, -1.50), 0.24, s=0.45)
    g.neon(R.at(1), 'K', -2.04, -0.30, 0.30, 4.56, 4.60, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # curling stem from the root, two giant cotyledon leaves, a young bud
    stem = bezier((1.00, 5.60, z), (1.70, 5.40, z), (2.10, 6.40, z), n=4)
    horn(g, LEAF, stem, 0.13, 0.09, n=6)
    leaf3(g, LEAF, (2.10, 6.40, z), (3.30, 7.70, z - 0.10), 0.52, t=0.08, nrm=(0, 0, 1), vein=LIME, cup=0.10, n=10)
    leaf3(g, LEAF, (1.90, 5.90, z), (3.30, 5.20, z - 0.10), 0.40, t=0.08, nrm=(0, 0, 1), vein=LIME, cup=0.08, n=10)
    leaf3(g, LIME, (2.10, 6.40, z + 0.04), (2.30, 7.40, z), 0.16, t=0.05, nrm=(0, 0, 1))
    curl(g, LEAF, (1.50, 5.20, z), 0.16, turns=1.1, axis='z', n=7, sz=0.035, phase=1.0)
    g.b(SOIL, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                  # seedling in a pot
        pot(g, 0.0, 0.0, 0.26, 0.38, -0.52, 0.0, rim=0.08)
        octcol(g, SOIL, 0.0, 0.0, 0.38, -0.04, 0.04)
        sprout2(g, (0.0, 0.02, 0.0), 0.22, s=0.55)
        g.b('Glow', -0.20, 0.20, -0.40, -0.34, 0.30, 0.34)
    corebase.cell(g, R, body=LIME, heart=heart)
