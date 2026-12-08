# MOCHI — Cracked components (rank 6, tier 1), Legendary core (Power cell holding a mochi-cat)
# Read: Japanese MOCHI sweets — soft squishy white rice cake, sakura pink, matcha green, red-bean (anko) brown.
# Everything rounded and plump. Head = squishy mochi CAT (round blob, pink ears, blush, tiny face);
# pads = dango skewers (pink/white/green balls on a stick); legs = plump blob feet; fists = round mochi mitts;
# back = kagami-mochi stack on a wooden stand; wings = big sakura petals. Tier 1: soft neon trims.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, disc
from w4ilib import cyl, ringc, ball, horn, rbox, leafplate

THEME = {
    'name': 'mochi', 'core': 'cell',
    'colors': {'Body': (0.98, 0.95, 0.93), 'Body2': (0.98, 0.62, 0.74), 'Body3': (0.58, 0.78, 0.40),
               'Body4': (0.45, 0.22, 0.20), 'Dark': (0.20, 0.13, 0.15), 'Ring1': (0.98, 0.62, 0.74)},
}
MO, SAK, MAT, ANK = 'Body', 'Body2', 'Body3', 'Body4'


def sakura(g, c, r, axis='z', t=0.05, core=ANK):
    """5-petal cherry blossom facing +axis"""
    x, y, z = c
    for k in range(5):
        a = math.pi / 2 + 2 * math.pi * k / 5
        px, py = x + r * 0.55 * math.cos(a), y + r * 0.55 * math.sin(a)
        if axis == 'z':
            g.ob(SAK, (px, py, z), (r * 0.30, r * 0.42, t / 2), rot=(0, 0, a - math.pi / 2))
        else:
            g.ob(SAK, (px, y, z + r * 0.55 * math.sin(a)), (r * 0.30, t / 2, r * 0.42), rot=(0, -(a - math.pi / 2), 0))
    if axis == 'z':
        g.b(core, x - r * 0.16, x + r * 0.16, y - r * 0.16, y + r * 0.16, z, z + t)
    else:
        g.b(core, x - r * 0.16, x + r * 0.16, y, y + t, z - r * 0.16, z + r * 0.16)


def dango(g, a, b, kinds=(SAK, MO, MAT), r=0.24):
    a, b = Vector(a), Vector(b)
    g.st(ANK, tuple(a), tuple(b), 0.06, 0.06)
    for i, k in enumerate(kinds):
        c = a.lerp(b, 0.30 + i * 0.25)
        ball(g, k, tuple(c), r, n=10)


def cat_face(g, R, c, s=1.0):
    x, y, z = c
    for sx in (-1, 1):
        g.b('Eyes', x + sx * 0.26 * s - 0.06 * s, x + sx * 0.26 * s + 0.06 * s, y + 0.02 * s, y + 0.16 * s, z, z + 0.04)
        disc(g, SAK, (x + sx * 0.48 * s, y - 0.12 * s, z - 0.02), 0.11 * s, 0.05, axis='z', n=8)   # blush
        for dy in (-0.04, 0.04):                                                    # whiskers
            g.b(D, x + sx * 0.60 * s, x + sx * 0.82 * s, y - 0.10 * s + dy * s, y - 0.08 * s + dy * s, z - 0.04, z)
    for sx in (-1, 1):                                                              # "w" mouth
        g.ob(D, (x + sx * 0.06 * s, y - 0.12 * s, z + 0.01), (0.06 * s, 0.02 * s, 0.02), rot=(0, 0, sx * 0.6))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        rbox(g, MO, LX - 0.62, LX + 0.62, 1.08, 1.88, -0.60, 0.62, c=0.22)
        g.b(SAK, LX - 0.56, LX + 0.56, 1.40, 1.54, -0.56, 0.64)
        sakura(g, (LX, 1.70, 0.62), 0.24)
        g.neon(R.at(1), 'S', LX + 0.62, -0.30, 0.30, 1.30, 1.34, t=0.03)

    def foot(g, R):                                                                  # round blob foot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.12, -0.80, 0.96)
        ball(g, MO, (LX, 0.44, 0.10), (0.66, 0.42, 0.96), n=10)
        for k in (-1, 0, 1):                                                        # little toe lumps
            ball(g, MO, (LX + k * 0.30, 0.28, 0.98), (0.16, 0.16, 0.12), n=6)
        g.b(SAK, LX - 0.50, LX + 0.50, 0.76, 0.86, -0.50, 0.50)
        g.neon(R.at(1), 'S', LX + 0.62, -0.40, 0.40, 0.36, 0.40, t=0.03)

    def knee(g, R):
        ball(g, SAK, (LX, 2.00, 0.48), 0.32, n=8)
        g.b(G if R.at(1) else MO, LX - 0.06, LX + 0.06, 1.94, 2.06, 0.78, 0.82)

    def thigh(g, R):
        rbox(g, MO, LX - 0.62, LX + 0.62, 2.14, 2.78, -0.58, 0.60, c=0.16)
        g.b(MAT, LX - 0.62, LX + 0.62, 2.36, 2.48, -0.60, 0.62)
    leg(g, R, thigh=MO, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=MO, chest=SAK, belly=MO, skip=('pecs',))
    for sx in (-1, 1):                                                               # soft pink pec cushions
        rbox(g, SAK, *sorted((sx * 0.72, sx * 1.44)), 4.66, 5.66, 0.58, 0.86, c=0.14)
    sakura(g, (1.08, 5.18, 0.86), 0.38)
    rbox(g, MO, -1.40, -0.76, 4.98, 5.38, 0.84, 0.94, c=0.04)
    g.neon(R.at(1), 'F', 0.94, -1.30, -0.86, 5.16, 5.20, t=0.03)
    # matcha obi sash with a red-bean bow
    g.b(MAT, -1.06, 1.06, 3.02, 3.34, -0.66, 0.66)
    g.b(ANK, -1.08, 1.08, 3.14, 3.22, -0.68, 0.68)
    for sx in (-1, 1):
        g.hull(ANK, [(sx * 0.06, 3.18, 0.70), (sx * 0.06, 3.18, 0.78), (sx * 0.40, 3.38, 0.70), (sx * 0.40, 3.38, 0.78),
                     (sx * 0.40, 2.96, 0.70), (sx * 0.40, 2.96, 0.78)])
    g.b(ANK, -0.10, 0.10, 3.08, 3.28, 0.68, 0.82)


def head(p, g, R):
    base.neck(g, R)
    ball(g, MO, (0.0, 6.82, -0.04), (0.94, 0.72, 0.78), n=12)                     # squishy mochi blob
    ball(g, MO, (0.0, 6.30, -0.04), (0.90, 0.22, 0.74), n=10)                     # sagging bottom
    for sx in (-1, 1):                                                              # cat ears
        x = sx * 0.52
        g.hull(MO, [(x - 0.26, 7.24, -0.22), (x + 0.26, 7.24, -0.22), (x - 0.26, 7.24, 0.16), (x + 0.26, 7.24, 0.16), (x + sx * 0.06, 7.80, -0.02)])
        g.hull(SAK, [(x - 0.15, 7.30, 0.17), (x + 0.15, 7.30, 0.17), (x + sx * 0.05, 7.66, 0.04), (x - 0.15, 7.30, 0.10), (x + 0.15, 7.30, 0.10)])
    cat_face(g, R, (0.0, 6.82, 0.74))
    sakura(g, (-0.54, 7.40, 0.22), 0.22)                                           # blossom tucked by the ear
    if R.at(1):
        g.b(G, -0.30, 0.30, 6.14, 6.18, 0.56, 0.64)


def arms(p, g, R):
    def fore(g, R):
        rbox(g, MO, 1.44, 2.74, 2.90, 3.96, -0.64, 0.64, c=0.24)                    # puffy sleeve
        g.b(SAK, 1.42, 2.76, 3.30, 3.46, -0.62, 0.62)
        sakura(g, (2.76, 3.66, 0.0), 0.22, axis='x') if False else None
        disc(g, SAK, (2.78, 3.66, 0.0), 0.20, 0.06, axis='x', n=8)
        g.b(ANK, 2.80, 2.84, 3.62, 3.70, -0.04, 0.04)
        g.neon(R.at(1), 'F', 0.64, 1.60, 2.58, 3.70, 3.74, t=0.03)

    def upper(g, R):
        g.b(MAT, 1.58, 2.38, 4.60, 4.74, -0.44, 0.44)

    def fist(g, R):                                                                  # round squishy mochi mitt
        ball(g, MO, (2.09, 2.28, 0.04), (0.68, 0.50, 0.64), n=10)
        ball(g, MO, (1.40, 2.40, 0.30), (0.18, 0.22, 0.18), n=6)                    # thumb lump
        g.b(SAK, 1.70, 2.48, 2.10, 2.22, 0.62, 0.68)
    arm(g, R, upper=MO, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=MO, layers=1, skip=('front', 'crest'))
    rbox(g, MO, 1.20, 2.88, 6.30, 6.68, -0.76, 0.76, c=0.18)                       # soft cushion top
    g.b(SAK, 1.30, 2.78, 6.02, 6.14, 0.74, 0.80)
    # two dango skewers stuck in the cushion
    dango(g, (1.66, 6.40, 0.20), (2.10, 7.58, -0.10), r=0.25)
    dango(g, (2.40, 6.40, -0.20), (2.72, 7.30, -0.44), kinds=(MAT, MO, SAK), r=0.21)
    g.neon(R.at(1), 'F', 0.80, 1.40, 2.66, 5.94, 5.98, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=MO)
    # kagami mochi on a wooden sanbo stand
    g.b(ANK, -0.86, 0.86, 3.60, 3.74, -1.86, -1.02)
    g.b(ANK, -0.70, 0.70, 3.74, 4.08, -1.74, -1.14)
    g.b(D, -0.30, 0.30, 3.80, 4.00, -1.76, -1.72)
    ball(g, MO, (0.0, 4.46, -1.44), (0.84, 0.40, 0.44), n=12)
    ball(g, MO, (0.0, 5.10, -1.44), (0.66, 0.34, 0.38), n=12)
    ball(g, SAK, (0.0, 5.66, -1.44), 0.30, n=10)                                   # pink top fruit
    leafplate(g, MAT, (0.0, 5.92), (0.40, 6.30), 0.14, -1.44, t=0.05, veink=ANK)
    g.st(ANK, (0.0, 5.90, -1.44), (0.0, 6.06, -1.44), 0.04, 0.04)
    g.hull(SAK, [(x, y, z) for x in (-0.86, 0.86) for y in (4.76, 4.82) for z in (-1.70, -1.18)])   # pink ribbon
    g.neon(R.at(1), 'K', -1.88, -0.50, 0.50, 3.64, 3.68, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    ball(g, MO, (1.06, 5.70, -1.74), 0.26, n=8)
    root = (1.10, 5.70)
    tips = [(1.90, 7.70), (3.10, 7.10), (3.45, 5.70)]
    if R.at(1): tips.append((2.90, 4.60))
    for i, tp in enumerate(tips):
        leafplate(g, SAK, root, tp, 0.56, -1.74 - 0.05 * (i % 2), t=0.07, veink=MO)
        tip = (root[0] + (tp[0] - root[0]) * 1.0, root[1] + (tp[1] - root[1]) * 1.0)
        mid = (root[0] + (tp[0] - root[0]) * 0.40, root[1] + (tp[1] - root[1]) * 0.40)
        leafplate(g, MO, root, mid, 0.26, -1.79 - 0.05 * (i % 2), t=0.04, vein=False)
        if R.at(1):
            ball(g, G, (tp[0] * 0.9 + root[0] * 0.1, tp[1] * 0.9 + root[1] * 0.1, -1.84), 0.05, n=6)
    sakura(g, (1.40, 6.40, -1.86), 0.30) if False else None


def core(p, g, R):
    import corebase
    def heart(g, R):
        ball(g, MO, (0.0, -0.16, 0.22), (0.50, 0.42, 0.42), n=10)
        for sx in (-1, 1):
            g.hull(MO, [(sx * 0.30 - 0.12, 0.16, 0.16), (sx * 0.30 + 0.12, 0.16, 0.16), (sx * 0.30 - 0.12, 0.16, 0.36), (sx * 0.30 + 0.12, 0.16, 0.36), (sx * 0.34, 0.44, 0.26)])
        cat_face(g, R, (0.0, -0.14, 0.62), s=0.55)
        g.b(G, -0.50, 0.50, -0.80, -0.70, -0.30, 0.50)
    corebase.cell(g, R, body=SAK, heart=heart)
    for sx in (-1, 1):
        ball(g, MO, (sx * 0.62, -1.24, 0.66), 0.10, n=6) if False else None
