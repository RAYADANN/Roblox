# DAPPER — Cracked components (rank 6, tier 1), Legendary core (Power Cell wearing a top hat)
# Read: Victorian gentleman. Tall top hat + monocle + handlebar mustache, tuxedo with wide lapels, red bow tie,
# white shirt front and waistcoat with gold buttons + watch chain, white gloves and shirt cuffs with cufflinks,
# white spats over polished shoes, gold-fringe epaulettes, a big gold pocket watch on the back, swallow-tail coat tails.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w2clib import cyl, ring

THEME = {
    'name': 'dapper', 'core': 'cell',
    'colors': {'Body': (0.20, 0.22, 0.34), 'Body2': (0.96, 0.95, 0.90), 'Body3': (0.72, 0.12, 0.18),
               'Body4': (0.95, 0.75, 0.30), 'Dark': (0.06, 0.06, 0.08), 'Ring1': (0.95, 0.75, 0.30)},
}
SUIT, SHIRT, WINE, GOLD = 'Body', 'Body2', 'Body3', 'Body4'


def bowtie(g, c, s=1.0, kind=WINE):
    x, y, z = c
    for sx in (-1, 1):
        g.hull(kind, [(x + sx * 0.06 * s, y + dy * s, z + dz) for dy in (-0.07, 0.07) for dz in (0.0, 0.10)] +
               [(x + sx * 0.42 * s, y + dy * s, z + dz) for dy in (-0.20, 0.20) for dz in (-0.02, 0.08)])
    g.b(kind, x - 0.09 * s, x + 0.09 * s, y - 0.10 * s, y + 0.10 * s, z - 0.02, z + 0.14)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # trouser leg with crease + pinstripes
        g.b(SUIT, LX - 0.58, LX + 0.58, 1.10, 1.86, -0.56, 0.56)
        g.b(SUIT, LX - 0.10, LX + 0.10, 1.10, 1.86, 0.56, 0.62)                     # front crease
        for x in (-0.40, -0.22, 0.22, 0.40):
            g.f(SHIRT, 'F', 0.56, LX + x - 0.015, LX + x + 0.015, 1.12, 1.84, 0, 0.02, flat=True)
        g.f(SHIRT, 'S', LX + 0.58, -0.02, 0.02, 1.12, 1.84, 0, 0.02, flat=True)
        g.b(SUIT, LX - 0.64, LX + 0.64, 1.02, 1.18, -0.62, 0.62)                    # turn-up cuff

    def foot(g, R):                                                               # polished shoe + white spat
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.14, -0.92, 1.24)
        g.b(D, LX - 0.58, LX + 0.58, 0.14, 0.42, -0.88, 1.18)
        g.b(D, LX - 0.46, LX + 0.46, 0.14, 0.50, 0.70, 1.30)
        g.b(SHIRT, LX - 0.22, LX + 0.10, 0.44, 0.52, 1.00, 1.18, flat=True)       # toe shine
        g.b(SHIRT, LX - 0.56, LX + 0.56, 0.36, 0.88, -0.82, 0.74)                  # spat
        g.b(SHIRT, LX - 0.40, LX + 0.40, 0.36, 0.56, 0.74, 0.96)
        for y in (0.48, 0.62, 0.76):
            g.f(GOLD, 'S', LX + 0.56, 0.10, 0.22, y - 0.05, y + 0.05, 0, 0.05)
        g.b(D, LX - 0.58, LX + 0.58, 0.30, 0.38, -0.30, 0.30)                      # strap under the arch
        g.neon(R.at(1), 'S', LX + 0.62, -0.80, 1.10, 0.06, 0.10, t=0.03)

    def thigh(g, R):
        for x in (-0.40, -0.22, 0.22, 0.40):
            g.f(SHIRT, 'F', 0.60, LX + x - 0.015, LX + x + 0.015, 2.16, 2.72, 0, 0.02, flat=True)
        g.f(D, 'S', LX + 0.58, -0.30, 0.30, 2.30, 2.62, 0, 0.04)                    # pocket slit
        g.f(SUIT, 'S', LX + 0.62, -0.32, 0.32, 2.56, 2.66, 0, 0.04)

    def knee(g, R):
        g.b(SUIT, LX - 0.40, LX + 0.40, 1.84, 2.18, 0.46, 0.62)
        g.b(GOLD, LX - 0.08, LX + 0.08, 1.94, 2.08, 0.62, 0.66)
    leg(g, R, thigh=SUIT, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SUIT, chest=SUIT, belly=SUIT, skip=('pecs', 'abs'))
    # waistcoat (wine) with gold buttons + watch chain
    g.b(WINE, -0.86, 0.86, 3.28, 3.98, 0.44, 0.58)
    g.hull(WINE, [(-0.30, 3.28, 0.58), (0.30, 3.28, 0.58), (0.0, 3.06, 0.58), (-0.30, 3.28, 0.50), (0.30, 3.28, 0.50), (0.0, 3.06, 0.50)])
    for y in (3.44, 3.66, 3.88):
        g.b(GOLD, -0.07, 0.07, y - 0.06, y + 0.06, 0.58, 0.64)
    g.chain(GOLD, [(-0.66, 3.80, 0.62), (-0.36, 3.56, 0.64), (0.0, 3.50, 0.64), (0.36, 3.56, 0.64), (0.66, 3.80, 0.62)], 0.04, 0.04)
    g.b(GOLD, 0.62, 0.80, 3.70, 3.90, 0.60, 0.66)
    # shirt front above the core bay + wide satin lapels
    g.b(SHIRT, -0.60, 0.60, 5.30, 5.78, 0.70, 0.76)
    for sx in (-1, 1):
        g.hull(SUIT, [(sx * 0.30, 5.86, 0.76), (sx * 0.30, 5.86, 0.86), (sx * 0.78, 5.86, 0.76), (sx * 0.78, 5.86, 0.86),
                      (sx * 0.78, 4.10, 0.76), (sx * 0.78, 4.10, 0.86), (sx * 1.08, 5.40, 0.76), (sx * 1.08, 5.40, 0.86)])
        g.hull(D, [(sx * 0.30, 5.86, 0.86), (sx * 0.30, 5.86, 0.90), (sx * 0.62, 5.86, 0.86), (sx * 0.62, 5.86, 0.90),
                   (sx * 0.78, 4.30, 0.86), (sx * 0.78, 4.30, 0.90), (sx * 0.92, 5.30, 0.86), (sx * 0.92, 5.30, 0.90)])
        g.b(SUIT, sx * 0.98 - 0.08, sx * 0.98 + 0.08, 5.36, 5.56, 0.76, 0.86)     # lapel notch
    for y in (5.38, 5.58):                                                          # shirt studs
        g.b(GOLD, -0.05, 0.05, y - 0.05, y + 0.05, 0.76, 0.80)
    bowtie(g, (0.0, 5.80, 0.84), 1.3)
    # pocket square (left breast) + red rose boutonniere (right lapel)
    g.hull(SHIRT, [(1.04, 5.18, 0.72), (1.36, 5.18, 0.72), (1.10, 5.44, 0.74), (1.24, 5.50, 0.74), (1.04, 5.18, 0.78), (1.36, 5.18, 0.78)])
    g.b(D, 1.00, 1.40, 5.10, 5.18, 0.70, 0.80)
    g.vsphere(WINE, (-0.90, 5.10, 0.92), (0.14, 0.14, 0.10), n=2)
    g.b(GOLD, -0.94, -0.86, 4.84, 5.00, 0.86, 0.92)
    g.neon(R.at(1), 'F', 0.58, -0.84, 0.84, 3.30, 3.33, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(SHIRT, -0.38, 0.38, 6.04, 6.20, -0.30, 0.44)                               # wing collar
    for sx in (-1, 1):
        g.hull(SHIRT, [(sx * 0.10, 6.20, 0.46), (sx * 0.30, 6.20, 0.46), (sx * 0.18, 6.08, 0.54), (sx * 0.10, 6.20, 0.40), (sx * 0.30, 6.20, 0.40)])
    # face shell (cream porcelain)
    g.b(SHIRT, -0.64, 0.64, 6.18, 7.14, -0.56, 0.56)
    g.b(SHIRT, -0.54, 0.54, 6.12, 6.20, -0.46, 0.46)
    g.b(D, -0.66, 0.66, 6.86, 6.94, -0.58, 0.58)
    # eyes: right = glowing slit + brow, left = gold monocle with chain
    g.b('Eyes', -0.46, -0.16, 6.66, 6.76, 0.56, 0.62)
    g.st(D, (-0.50, 6.86, 0.60), (-0.14, 6.82, 0.60), 0.07, 0.05)
    ring(g, GOLD, (0.30, 6.70, 0.62), 0.14, 0.22, 0.08, 'z', n=10)
    g.b('Eyes', 0.20, 0.40, 6.62, 6.80, 0.56, 0.62)
    g.chain(GOLD, [(0.50, 6.60, 0.62), (0.62, 6.40, 0.60), (0.66, 6.20, 0.40)], 0.025, 0.025)
    # handlebar mustache
    for sx in (-1, 1):
        g.taper(D, (sx * 0.02, 6.46, 0.62), (sx * 0.36, 6.40, 0.66), 0.16, 0.10, 0.12, 0.08)
        g.taper(D, (sx * 0.34, 6.40, 0.66), (sx * 0.52, 6.56, 0.64), 0.12, 0.08, 0.05, 0.05)
    g.b(D, -0.10, 0.10, 6.44, 6.52, 0.56, 0.66)
    g.b(D, -0.16, 0.16, 6.28, 6.32, 0.56, 0.60, flat=True)                         # mouth
    for sx in (-1, 1):                                                              # cheek bolts
        g.b(GOLD, sx * 0.64, sx * 0.70, 6.48, 6.60, -0.10, 0.10)
    # top hat: wide brim, tall slightly flared crown, wine band + gold buckle
    g.b(D, -0.90, 0.90, 7.10, 7.20, -0.82, 0.78)
    g.b(D, -0.96, -0.84, 7.16, 7.26, -0.70, 0.66); g.b(D, 0.84, 0.96, 7.16, 7.26, -0.70, 0.66)
    g.hull(SUIT, [(x, 7.20, z) for x in (-0.56, 0.56) for z in (-0.52, 0.50)] + [(x, 8.14, z) for x in (-0.62, 0.62) for z in (-0.58, 0.56)])
    g.b(D, -0.60, 0.60, 8.10, 8.18, -0.56, 0.54)
    g.b(WINE, -0.59, 0.59, 7.20, 7.44, -0.55, 0.53)
    g.b(GOLD, -0.14, 0.14, 7.22, 7.42, 0.53, 0.58)
    g.b(D, -0.08, 0.08, 7.27, 7.37, 0.58, 0.60)
    g.neon(R.at(1), 'F', 0.58, -0.56, 0.56, 7.46, 7.49, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, SUIT, 2.09, 0.0, 0.62, 3.04, 3.96)
        octcol(g, SHIRT, 2.09, 0.0, 0.58, 2.84, 3.08)                                # shirt cuff
        g.b(GOLD, 2.64, 2.74, 2.90, 3.02, -0.10, 0.10)                               # cufflink
        g.b(D, 2.74, 2.78, 2.93, 2.99, -0.04, 0.04)
        octcol(g, SUIT, 2.09, 0.0, 0.66, 3.02, 3.16)                                 # sleeve turn
        for z in (-0.16, 0.04, 0.24):
            g.b(GOLD, 2.70, 2.76, 3.24, 3.34, z - 0.05, z + 0.05)                     # sleeve buttons
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 3.70, 3.73, t=0.03)

    def upper(g, R):
        g.f(D, 'S', 2.36, -0.02, 0.02, 4.32, 5.06, 0, 0.03, flat=True)

    def fist(g, R):                                                                  # white glove
        block_fist(g, R, shell=SHIRT, knuckle=SHIRT, palm=SHIRT)
        for i in range(3):
            x = 1.70 + i * 0.33
            g.b(D, x - 0.02, x + 0.02, 2.44, 2.70, -0.62, -0.60, flat=True)
    arm(g, R, upper=SUIT, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SUIT, layers=1, skip=('front', 'side', 'crest'))
    # gold epaulette: board + rolled edge + hanging fringe down the outer side
    g.b(GOLD, 1.40, 2.84, 6.40, 6.54, -0.62, 0.62)
    g.b(SUIT, 1.56, 2.70, 6.54, 6.60, -0.46, 0.46)
    g.b(GOLD, 2.80, 3.00, 6.30, 6.56, -0.66, 0.66)
    for i in range(7):
        z = -0.54 + i * 0.18
        L = 0.62 + 0.10 * (i % 2)
        g.b(GOLD, 2.88, 2.98, 6.30 - L, 6.30, z - 0.05, z + 0.05)
        g.b(GOLD, 2.86, 3.00, 6.22 - L, 6.30 - L, z - 0.06, z + 0.06)
    for i in range(5):                                                               # front fringe (reads from the front)
        x = 2.10 + i * 0.16
        L = 0.36 + 0.08 * (i % 2)
        g.b(GOLD, x - 0.05, x + 0.05, 6.30 - L, 6.40, 0.64, 0.72)
        g.b(GOLD, x - 0.06, x + 0.06, 6.24 - L, 6.30 - L, 0.62, 0.74)
    octcol(g, GOLD, 1.60, 0.0, 0.14, 6.54, 6.68, cut=0.35)                          # gold knot button
    g.b(WINE, 1.54, 1.66, 6.68, 6.72, -0.06, 0.06)
    g.b(WINE, 1.40, 2.80, 6.20, 6.30, 0.62, 0.78)                                    # wine piping
    g.neon(R.at(1), 'T', 6.60, 1.70, 2.60, -0.03, 0.03, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=SUIT)
    # big gold pocket watch on the back
    c = (0.0, 4.56, -1.52)
    cyl(g, GOLD, c, 0.80, 0.18, 'z', n=12)
    cyl(g, SHIRT, (0.0, 4.56, -1.64), 0.66, 0.06, 'z', n=12)
    for k in range(12):
        a = k * math.pi / 6
        x, y = 0.54 * math.cos(a), 4.56 + 0.54 * math.sin(a)
        g.ob(D, (x, y, -1.68), (0.03, 0.07 if k % 3 else 0.10, 0.02), rot=(0, 0, a - math.pi / 2), flat=True)
    g.taper(D, (0.0, 4.56, -1.70), (0.0, 4.98, -1.70), 0.08, 0.03, 0.03, 0.03)
    g.taper(D, (0.0, 4.56, -1.70), (0.28, 4.44, -1.70), 0.08, 0.03, 0.03, 0.03)
    g.b(GOLD, -0.06, 0.06, 4.50, 4.62, -1.74, -1.68)
    g.b(GOLD, -0.12, 0.12, 5.36, 5.52, -1.60, -1.44)                                 # crown + bow
    ring(g, GOLD, (0.0, 5.70, -1.52), 0.12, 0.20, 0.06, 'z', n=8)
    g.chain(GOLD, [(0.0, 5.86, -1.52), (0.40, 5.90, -1.30), (0.80, 5.60, -1.10)], 0.035, 0.035)
    g.neon(R.at(1), 'K', -1.73, -0.06, 0.06, 4.20, 4.30, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    # swallow-tail coat tail hanging behind the leg, wine lining on the inner edge, 2 gold buttons
    g.hull(SUIT, [(0.30, 5.70, -1.30), (1.10, 5.70, -1.30), (0.30, 5.70, -1.46), (1.10, 5.70, -1.46),
                  (0.50, 2.30, -1.34), (1.30, 2.10, -1.40), (0.50, 2.30, -1.50), (1.30, 2.10, -1.56)])
    g.hull(WINE, [(0.24, 5.60, -1.34), (0.34, 5.60, -1.34), (0.24, 5.60, -1.48), (0.34, 5.60, -1.48),
                  (0.44, 2.36, -1.38), (0.54, 2.34, -1.38), (0.44, 2.36, -1.52), (0.54, 2.34, -1.52)])
    for y in (5.00, 4.40):
        g.b(GOLD, 0.64, 0.84, y - 0.10, y + 0.10, -1.56, -1.46)
    g.f(D, 'K', -1.47, 0.62, 1.10, 2.60, 2.66, 0, 0.03, flat=True)
    g.neon(R.at(1), 'K', -1.50, 0.70, 1.00, 3.10, 3.13, t=0.02)


def core(p, g, R):
    import corebase
    corebase.cell(g, R, body=SUIT, skip=('handle', 'terminals'))
    # top hat + bow tie
    g.b(D, -0.66, 0.66, 0.95, 1.03, -0.52, 0.52)
    g.hull(D, [(x, 1.03, z) for x in (-0.40, 0.40) for z in (-0.34, 0.34)] + [(x, 1.62, z) for x in (-0.44, 0.44) for z in (-0.38, 0.38)])
    g.b(WINE, -0.42, 0.42, 1.03, 1.18, -0.36, 0.36)
    g.b(GOLD, -0.08, 0.08, 1.05, 1.16, 0.36, 0.40)
    bowtie(g, (0.0, 0.62, 0.72), 0.8)
