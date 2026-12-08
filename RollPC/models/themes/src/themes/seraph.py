# SERAPH — Encrypted components (rank 8, tier 1), Hacked core (Crystal holding a golden halo with little wings)
# Read: six-winged angel — pearl-white armour, gold halo and trim, pale-blue robe accents, white feathers.
# Head = white angel helm with floating gold halo and small temple wings; pads = layered feather pauldrons with a
# gold rim; forearms = flared bell sleeves with gold cuffs; legs = robed greaves with winged gold sandals;
# chest = gold sunburst + robe sash; back = golden lyre; wings = TWO stacked feather wings (seraph = many wings).
# Tier 1: clear silhouette, a little neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5nlib import cyl, ringc, ball, horn, bezier, rbox, leaf3, star, sparkle, sector

THEME = {
    'name': 'seraph', 'core': 'crystal',
    'colors': {'Body': (0.97, 0.96, 0.93), 'Body2': (1.00, 0.79, 0.30), 'Body3': (0.58, 0.76, 1.00),
               'Body4': (0.86, 0.88, 1.00), 'Dark': (0.15, 0.14, 0.26), 'Ring1': (1.00, 0.79, 0.30), 'Ring2': (0.97, 0.96, 0.93)},
}
WH, GOLD, ROBE, FEA = 'Body', 'Body2', 'Body3', 'Body4'


def feather(g, a, b, w, nrm=(0, 0, 1), kind=WH, tip=None, t=0.05):
    leaf3(g, kind, a, b, w, t=t, nrm=nrm, pw=0.55)
    if tip:
        A3, B3 = Vector(a), Vector(b)
        leaf3(g, tip, tuple(A3.lerp(B3, 0.74)), tuple(B3 + (B3 - A3).normalized() * 0.02), w * 0.85, t=t + 0.02, nrm=nrm, pw=0.5)


def halo(g, c, r, w=0.07, axis='y', kind=GOLD):
    ringc(g, kind, c, r - w, r + w, w * 1.3, axis=axis, n=12)


def wingfan(g, root, ang0, ang1, L0, L1, n, w, z, kinds=(WH, FEA), tip=None):
    """fan of feathers from root, angles in degrees from +X (CCW), lengths L0..L1"""
    for i in range(n):
        t = i / max(1, n - 1)
        a = math.radians(ang0 + (ang1 - ang0) * t); L = L0 + (L1 - L0) * t
        b = (root[0] + L * math.cos(a), root[1] + L * math.sin(a), z - 0.02 * (i % 2))
        feather(g, (root[0], root[1], z - 0.02 * (i % 2)), b, w, kind=kinds[i % len(kinds)], tip=tip)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # robe greave, gold hem
        octcone(g, WH, LX, 0.0, 0.50, 0.62, 1.10, 1.86)
        octcol(g, GOLD, LX, 0.0, 0.64, 1.10, 1.20)
        g.b(ROBE, LX - 0.30, LX + 0.30, 1.22, 1.84, 0.56, 0.66)
        g.neon(R.at(1), 'F', 0.66, LX - 0.04, LX + 0.04, 1.30, 1.76, t=0.03)

    def foot(g, R):                                                               # gold sandal + ankle wings
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.12, -0.70, 0.96)
        rbox(g, WH, LX - 0.50, LX + 0.50, 0.12, 0.62, -0.66, 0.70, c=0.14)
        g.hull(WH, [(LX + sx * 0.40, 0.12, 0.66) for sx in (-1, 1)] + [(LX + sx * 0.30, 0.42, 0.66) for sx in (-1, 1)]
               + [(LX + sx * 0.18, 0.12, 1.12) for sx in (-1, 1)] + [(LX + sx * 0.12, 0.24, 1.12) for sx in (-1, 1)])
        for y in (0.26, 0.46):                                                    # sandal straps
            g.b(GOLD, LX - 0.53, LX + 0.53, y, y + 0.08, -0.40, 0.73)
        for k in range(3):                                                        # little heel wing (outer side)
            feather(g, (LX + 0.50, 0.70, -0.30 + k * 0.12), (LX + 0.60, 1.20 - k * 0.12, -0.80 - k * 0.04), 0.12 - k * 0.02,
                    nrm=(1, 0, 0), kind=WH if k % 2 == 0 else FEA)

    def knee(g, R):
        star(g, GOLD, (LX, 2.00, 0.50), 0.26, t=0.08)
        g.b(G if R.at(1) else D, LX - 0.05, LX + 0.05, 1.95, 2.05, 0.53, 0.57)

    def thigh(g, R):
        g.b(GOLD, LX - 0.62, LX + 0.62, 2.60, 2.68, -0.56, 0.58)
        g.b(ROBE, LX - 0.34, LX + 0.34, 2.18, 2.58, 0.54, 0.62)
    leg(g, R, thigh=WH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=ROBE, skip=('pecs',))
    for sx in (-1, 1):                                                            # smooth white chest plates, gold rim
        rbox(g, WH, *sorted((sx * 0.72, sx * 1.44)), 4.66, 5.66, 0.60, 0.82, c=0.10)
        g.b(GOLD, *sorted((sx * 0.72, sx * 1.44)), 5.58, 5.66, 0.62, 0.86)
    # gold sunburst above the core bay
    for k in range(7):
        a = math.radians(20 + k * 140 / 6)
        g.taper(GOLD, (0.0, 5.42, 0.78), (0.62 * math.cos(a), 5.42 + 0.38 * math.sin(a), 0.80), 0.10, 0.05, 0.02, 0.04)
    ball(g, GOLD, (0.0, 5.44, 0.80), (0.14, 0.12, 0.06), n=8)
    # diagonal robe sash
    g.st(ROBE, (1.10, 5.66, 0.86), (-0.90, 3.30, 0.62), 0.22, 0.05)
    g.st(GOLD, (1.18, 5.66, 0.88), (-0.82, 3.30, 0.64), 0.05, 0.06)
    g.neon(R.at(1), 'F', 0.86, 0.80, 1.36, 4.76, 4.79, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, WH, -0.62, 0.62, 6.10, 7.20, -0.62, 0.58, c=0.20)                     # round angel helm
    g.b(D, -0.50, 0.50, 6.40, 6.78, 0.52, 0.62)                                  # face visor
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.08, sx * 0.40)), 6.52, 6.66, 0.60, 0.66)
    g.hull(WH, [(x, y, 0.62) for x in (-0.12, 0.12) for y in (6.40, 6.86)] + [(0, 6.62, 0.74)])   # nose ridge
    g.b(GOLD, -0.64, 0.64, 6.86, 6.96, -0.64, 0.64)                              # gold circlet
    star(g, GOLD, (0.0, 7.00, 0.66), 0.18, t=0.06)
    g.b(GOLD, -0.40, 0.40, 6.18, 6.26, 0.52, 0.64)
    # temple wings
    for sx in (-1, 1):
        for k in range(3):
            a = (sx * 0.62, 6.70 + k * 0.06, 0.0 - k * 0.04)
            b = (sx * (1.00 + 0.06 * k), 7.20 + 0.18 * k, -0.40 - k * 0.14)
            feather(g, a, b, 0.14 - k * 0.02, nrm=(sx, 0, 0), kind=WH if k != 1 else FEA)
    # floating halo (posts hold it to the helm)
    halo(g, (0.0, 7.74, -0.06), 0.66, w=0.09, axis='y')
    if R.at(1):
        for k in range(6):
            a = 2 * math.pi * k / 6
            ball(g, G, (0.66 * math.cos(a), 7.80, -0.06 + 0.66 * math.sin(a)), 0.06, n=6)
    g.neon(R.at(1), 'F', 0.62, -0.30, 0.30, 6.30, 6.33, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                               # flared bell sleeve
        octcone(g, WH, 2.09, 0.0, 0.74, 0.56, 2.84, 3.96)
        octcol(g, GOLD, 2.09, 0.0, 0.78, 2.84, 2.98)
        octcol(g, ROBE, 2.09, 0.0, 0.72, 3.00, 3.12)
        octcol(g, GOLD, 2.09, 0.0, 0.60, 3.82, 3.94)
        for k in range(3):                                                         # feather trim on the outer side
            y = 3.80 - k * 0.28
            feather(g, (2.70, y, -0.10), (3.02, y - 0.30, -0.36), 0.11, nrm=(1, 0, 0), kind=WH if k % 2 else FEA)
        g.neon(R.at(1), 'F', 0.70, 1.80, 2.38, 3.06, 3.09, t=0.03)

    def upper(g, R):
        g.b(GOLD, 1.58, 2.38, 4.84, 4.92, -0.44, 0.44)
        star(g, GOLD, (2.38, 4.62, 0.0), 0.18, t=0.06, axis='x')

    def fist(g, R):
        block_fist(g, R, shell=WH, knuckle=GOLD, palm=D)
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=1, skip=('front', 'crest'))
    rbox(g, WH, 1.30, 2.60, 6.30, 6.60, -0.66, 0.66, c=0.14)
    g.b(GOLD, 1.20, 2.86, 6.28, 6.36, -0.78, 0.78)
    star(g, GOLD, (2.86, 6.06, 0.0), 0.24, t=0.06, axis='x')
    # pauldron: scale feathers over the pad top + a raised feather fan (wing-pauldron)
    for k in range(5):
        z = -0.56 + k * 0.28
        feather(g, (1.50, 6.62, z), (2.98, 6.20, z * 1.05), 0.16, nrm=(0.3, 1, 0), kind=WH if k % 2 == 0 else FEA, t=0.06)
    for i in range(5):
        ang = math.radians(14 + i * 17); L = 1.04 - 0.06 * abs(i - 2)
        a0 = (1.70, 6.56, -0.04 * i); b0 = (1.70 + L * math.cos(ang) * 1.20, 6.56 + L * math.sin(ang) * 0.95, -0.04 * i - 0.10)
        feather(g, a0, b0, 0.15, nrm=(0, 0, 1), kind=WH if i % 2 == 0 else FEA, t=0.06)
    if R.at(1):
        g.b(G, 1.56, 1.64, 6.60, 6.68, -0.50, 0.50)
    g.neon(R.at(1), 'F', 0.74, 1.40, 2.66, 5.72, 5.76, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    cz = -1.56
    # golden lyre: two curved arms, crossbar, strings, sound box
    rbox(g, GOLD, -0.50, 0.50, 3.70, 4.24, cz - 0.16, cz + 0.16, c=0.10)
    for sx in (-1, 1):
        pts = bezier((sx * 0.40, 4.20, cz), (sx * 0.95, 4.90, cz), (sx * 0.55, 5.90, cz), n=5)
        horn(g, GOLD, pts, 0.10, 0.07, n=6)
        ball(g, GOLD, pts[-1], 0.10, n=6)
    g.b(GOLD, -0.60, 0.60, 5.66, 5.78, cz - 0.07, cz + 0.07)
    for k in range(5):
        x = -0.32 + k * 0.16
        g.b(G if R.at(1) else FEA, x - 0.015, x + 0.015, 4.24, 5.66, cz - 0.02, cz + 0.02, flat=True)
    star(g, WH, (0.0, 3.97, cz - 0.17), 0.16, t=0.04)
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.80, 3.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    # upper great wing
    bone = [(1.10, 5.90), (1.76, 7.10), (2.44, 7.62), (3.06, 7.42)]
    horn(g, WH, [(x, y, z) for x, y in bone], 0.15, 0.07, n=6)
    rows = [((3.06, 7.42), (3.10, 6.10)), ((2.80, 7.56), (2.80, 5.80)), ((2.52, 7.62), (2.46, 5.60)),
            ((2.22, 7.46), (2.10, 5.62)), ((1.90, 7.20), (1.76, 5.74)), ((1.56, 6.74), (1.46, 5.86))]
    for i, (a, b) in enumerate(rows):
        feather(g, (a[0], a[1], z - 0.02 * (i % 2)), (b[0], b[1], z - 0.02 * (i % 2)), 0.19, kind=WH,
                tip=FEA if i < 3 else None)
    for i, (a, b) in enumerate(rows[:-1]):
        aa = Vector((a[0], a[1], z + 0.05)); bb = aa.lerp(Vector((b[0], b[1], z + 0.05)), 0.42)
        feather(g, tuple(aa), tuple(bb), 0.17, kind=FEA)
    # lower small wing (second pair) sweeping down-out
    z2 = z - 0.12
    wingfan(g, (1.10, 5.40), -20, -70, 1.70, 1.10, 5, 0.15, z2, kinds=(FEA, WH))
    g.b(GOLD, 0.98, 1.24, 5.28, 5.56, z2 - 0.08, z2 + 0.12)
    g.neon(R.at(1), 'F', z + 0.10, 2.20, 2.60, 7.24, 7.28, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # gold halo with little wings, glowing gem
        halo(g, (0.0, 0.12, 0.0), 0.44, w=0.07, axis='z')
        for sx in (-1, 1):
            for k in range(3):
                feather(g, (sx * 0.40, 0.10 - k * 0.10, 0.04), (sx * (0.92 - k * 0.10), 0.40 - k * 0.20, 0.06), 0.10,
                        kind=WH if k % 2 else FEA)
        from cores7 import gem
        g.hull(G, gem(0.26, 0.80, -0.30, -0.10, 0.24, rot=0.0))
    corebase.crystal(g, R, body=WH, heart=heart)
