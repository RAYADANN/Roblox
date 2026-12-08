# TOMCAT — Supercharged components (rank 5, tier 0), Epic core (Power cell holding a little cat head)
# Read: orange tabby tomcat — orange fur, darker tabby stripes, cream muzzle/bib/paws, pink nose & toe beans.
# Head = cat head with tall pointed ears, forehead "M", whiskers; pads = fluffy domes with a big pink paw print;
# legs = striped furry legs on round cat paws; forearms = fur cuffs with paw fists; back = yarn ball + curling
# striped tail; wings = fish skeletons. Tier 0: no glow — just the fur.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'tomcat', 'core': 'cell',
    'colors': {'Body': (0.95, 0.55, 0.20), 'Body2': (0.98, 0.93, 0.84), 'Body3': (0.66, 0.30, 0.10),
               'Body4': (0.98, 0.58, 0.66), 'Dark': (0.13, 0.11, 0.11), 'Ring1': (0.98, 0.93, 0.84)},
}
FUR, CRM, STR, PNK = 'Body', 'Body2', 'Body3', 'Body4'


def bands(g, x, z, ys, r, kind=STR, w=0.06):
    """thin tabby stripes wrapped around a limb (octagon band)"""
    for y in ys:
        octcol(g, kind, x, z, r, y - w / 2, y + w / 2)


def paw_print(g, c, s=1.0, face='T'):
    """pink paw print on a top surface (c = centre on the surface)"""
    x, y, z = c
    ball(g, PNK, (x, y, z - 0.06 * s), (0.22 * s, 0.05, 0.18 * s), n=8)
    for (dx, dz) in ((-0.24, 0.16), (-0.09, 0.27), (0.09, 0.27), (0.24, 0.16)):
        ball(g, PNK, (x + dx * s, y, z + dz * s), (0.075 * s, 0.045, 0.075 * s), n=6)


def fish(g, z, R):
    """fish skeleton (wing) in the XY plane at depth z, head near the root"""
    g.st(CRM, (1.10, 6.10, z), (3.00, 6.80, z), 0.10, 0.08)                         # spine
    # head (skull)
    g.hull(CRM, [(0.96, 5.86, z - 0.07), (0.96, 6.34, z - 0.07), (0.96, 5.86, z + 0.07), (0.96, 6.34, z + 0.07),
                 (1.40, 5.96, z - 0.09), (1.40, 6.40, z - 0.09), (1.40, 5.96, z + 0.09), (1.40, 6.40, z + 0.09)])
    g.b(D, 1.10, 1.22, 6.18, 6.28, z + 0.08, z + 0.11)
    # ribs
    for k in range(5):
        t = 0.18 + k * 0.15
        x = 1.10 + 1.90 * t; y = 6.10 + 0.70 * t
        L = 0.46 - k * 0.05
        g.st(CRM, (x, y + 0.02, z), (x - 0.10, y + L, z), 0.06, 0.05)
        g.st(CRM, (x, y - 0.02, z), (x - 0.10, y - L, z), 0.06, 0.05)
    # tail fin
    g.hull(CRM, [(3.00, 6.80, z - 0.05), (3.00, 6.80, z + 0.05), (3.50, 7.36, z - 0.04), (3.50, 7.36, z + 0.04),
                 (3.56, 6.46, z - 0.04), (3.56, 6.46, z + 0.04)])
    g.b(D, 3.18, 3.40, 6.78, 6.86, z + 0.04, z + 0.06, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        octcol(g, FUR, LX, 0.0, 0.64, 2.14, 2.72)
        bands(g, LX, 0.0, (2.28, 2.52), 0.66)

    def shin(g, R):                                                               # fluffy striped shin
        octcone(g, FUR, LX, 0.0, 0.50, 0.60, 1.10, 1.86)
        bands(g, LX, 0.0, (1.30, 1.56), 0.58)
        g.b(CRM, LX - 0.30, LX + 0.30, 1.16, 1.80, 0.50, 0.62)                    # cream front fur
        for y in (1.20, 1.44, 1.68):                                             # fur tufts at the back
            g.spike(FUR, (LX, y + 0.10, -0.50), (LX, y - 0.04, -0.78), 0.30, 0.20, up=(1, 0, 0))

    def foot(g, R):                                                               # round cat paw + toe beans
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.10, -0.66, 0.90)
        ball(g, CRM, (LX, 0.42, 0.14), (0.62, 0.36, 0.78), n=8)
        for dx in (-0.36, -0.12, 0.12, 0.36):
            ball(g, CRM, (LX + dx, 0.30, 0.86), (0.15, 0.22, 0.17), n=6)
        ball(g, PNK, (LX, 0.10, 0.20), (0.32, 0.06, 0.26), n=8)                  # sole pad peek
        if R.at(1):                                                               # claws out at tier 1+
            for dx in (-0.36, -0.12, 0.12, 0.36):
                g.spike(CRM, (LX + dx, 0.20, 1.00), (LX + dx, 0.06, 1.18), 0.08, 0.06, up=(1, 0, 0))
    leg(g, R, thigh=FUR, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=FUR, chest=FUR, belly=CRM, skip=('abs', 'pecs'))
    # cream fluffy bib (pointed fur tufts) + belly
    g.b(CRM, -0.78, 0.78, 3.30, 3.96, 0.42, 0.56)
    for x in (-0.50, -0.17, 0.17, 0.50):
        g.spike(CRM, (x, 3.40, 0.50), (x, 3.12, 0.58), 0.30, 0.10, up=(0, 0, 1))
    for sx in (-1, 1):                                                            # furry pecs with stripes
        x0, x1 = sorted((sx * 0.74, sx * 1.42))
        g.b(FUR, x0, x1, 4.64, 5.62, 0.70, 0.84)
        for k in range(3):
            g.ob(STR, (sx * (0.96 + k * 0.18), 5.12, 0.86), (0.045, 0.34, 0.03), rot=(0, 0, sx * 0.30))
        g.b(CRM, *sorted((sx * 0.74, sx * 1.00)), 4.64, 5.20, 0.84, 0.88)
    # collar with bell
    g.b(A, -0.96, 0.96, 5.70, 5.86, -0.66, 0.74)
    ball(g, CRM, (0.0, 5.52, 0.82), 0.17, n=8)
    g.b(D, -0.10, 0.10, 5.40, 5.44, 0.94, 0.99, flat=True)
    for sx in (-1, 1):                                                            # side tabby stripes
        for y in (4.30, 4.62, 4.94):
            g.ob(STR, (sx * 1.50, y, -0.10), (0.04, 0.05, 0.42), rot=(0.4, 0, 0))


def head(p, g, R):
    base.neck(g, R)
    g.b(FUR, -0.70, 0.70, 6.14, 7.24, -0.60, 0.50)                                 # skull
    g.b(FUR, -0.84, 0.84, 6.24, 6.84, -0.44, 0.42)                                 # cheek fluff
    for sx in (-1, 1):
        g.spike(FUR, (sx * 0.84, 6.54, 0.10), (sx * 1.10, 6.30, 0.06), 0.36, 0.30, up=(0, 0, 1))
    # tall pointed ears
    for sx in (-1, 1):
        g.hull(FUR, [(sx * 0.18, 7.20, -0.30), (sx * 0.70, 7.20, -0.30), (sx * 0.18, 7.20, 0.10), (sx * 0.70, 7.20, 0.10),
                     (sx * 0.60, 7.98, -0.14), (sx * 0.56, 7.98, -0.06)])
        g.hull(PNK, [(sx * 0.28, 7.24, 0.10), (sx * 0.62, 7.24, 0.10), (sx * 0.56, 7.80, -0.04), (sx * 0.30, 7.24, 0.14),
                     (sx * 0.60, 7.24, 0.14)])
    # forehead tabby M
    for (x, r) in ((-0.32, 0.25), (0.0, 0.0), (0.32, -0.25)):
        g.ob(STR, (x, 7.02, 0.51), (0.05, 0.16, 0.02), rot=(0, 0, r))
    for sx in (-1, 1):
        g.ob(STR, (sx * 0.72, 6.96, -0.10), (0.03, 0.05, 0.30), rot=(0.4, 0, 0))
    for y in (6.50, 6.76, 7.02):                                                  # tabby stripes on the back of the head
        g.b(STR, -0.50, 0.50, y, y + 0.08, -0.64, -0.60)
    g.b(FUR, -0.56, 0.56, 7.24, 7.32, -0.48, 0.38)                                 # rounded crown step
    # cream muzzle + pink nose + mouth
    g.b(CRM, -0.40, 0.40, 6.16, 6.62, 0.40, 0.66)
    ball(g, CRM, (-0.18, 6.42, 0.64), (0.20, 0.16, 0.10), n=6)
    ball(g, CRM, (0.18, 6.42, 0.64), (0.20, 0.16, 0.10), n=6)
    g.hull(PNK, [(-0.12, 6.66, 0.66), (0.12, 6.66, 0.66), (0.0, 6.52, 0.70), (-0.10, 6.66, 0.72), (0.10, 6.66, 0.72), (0.0, 6.54, 0.74)])
    g.b(D, -0.02, 0.02, 6.34, 6.52, 0.70, 0.73, flat=True)
    # whiskers
    for sx in (-1, 1):
        for k, dy in enumerate((0.06, -0.06)):
            g.st(D, (sx * 0.34, 6.44 + dy, 0.70), (sx * 1.06, 6.50 + dy * 2.4, 0.62), 0.03, 0.02)
    # big almond eyes
    for sx in (-1, 1):
        g.hull(D, [(sx * 0.12, 6.86, 0.50), (sx * 0.58, 6.86, 0.50), (sx * 0.20, 6.70, 0.50), (sx * 0.50, 7.06, 0.50),
                   (sx * 0.12, 6.86, 0.54), (sx * 0.58, 6.86, 0.54), (sx * 0.20, 6.70, 0.54), (sx * 0.50, 7.06, 0.54)])
        g.hull('Eyes', [(sx * 0.18, 6.86, 0.54), (sx * 0.52, 6.86, 0.54), (sx * 0.24, 6.74, 0.54), (sx * 0.46, 7.00, 0.54),
                        (sx * 0.18, 6.86, 0.57), (sx * 0.52, 6.86, 0.57), (sx * 0.24, 6.74, 0.57), (sx * 0.46, 7.00, 0.57)])
        g.b(D, sx * 0.33 - 0.03, sx * 0.33 + 0.03, 6.76, 6.98, 0.57, 0.59, flat=True)        # slit pupil


def arms(p, g, R):
    def upper(g, R):
        bands(g, 1.98, 0.0, (4.50, 4.86), 0.44)

    def fore(g, R):                                                               # fluffy striped forearm
        octcone(g, FUR, 2.09, 0.0, 0.56, 0.64, 2.84, 3.96)
        bands(g, 2.09, 0.0, (3.10, 3.46, 3.78), 0.62)
        for y in (3.04, 3.40, 3.76):
            g.spike(FUR, (2.70, y + 0.08, -0.10), (2.96, y - 0.06, -0.18), 0.28, 0.20, up=(0, 0, 1))
        octcone(g, CRM, 2.09, 0.0, 0.66, 0.60, 2.80, 3.00)                         # cream wrist fluff

    def fist(g, R):                                                               # round paw with beans
        ball(g, CRM, (2.09, 2.28, 0.04), (0.62, 0.44, 0.58), n=8)
        for dx in (-0.36, -0.12, 0.12, 0.36):
            ball(g, CRM, (2.09 + dx, 2.06, 0.46), (0.15, 0.20, 0.16), n=6)
            ball(g, PNK, (2.09 + dx, 1.94, 0.50), (0.09, 0.06, 0.09), n=6)
        ball(g, PNK, (2.09, 1.86, 0.10), (0.30, 0.05, 0.26), n=8)
        if R.at(1):
            for dx in (-0.36, -0.12, 0.12, 0.36):
                g.spike(CRM, (2.09 + dx, 2.00, 0.60), (2.09 + dx, 1.88, 0.80), 0.08, 0.06, up=(1, 0, 0))
    arm(g, R, upper=FUR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=FUR, layers=1, skip=('front', 'side', 'crest'))
    ball(g, FUR, (2.04, 6.40, 0.0), (0.86, 0.36, 0.80), n=10)                     # fluffy dome
    for z in (-0.40, 0.0, 0.40):
        g.ob(STR, (2.04, 6.62, z), (0.70, 0.04, 0.05), rot=(0, 0, -0.08))
    for k in range(7):                                                            # fur fringe around the rim
        a = -math.pi / 2 + math.pi * k / 6
        x = 2.04 + 0.86 * math.cos(a); z = 0.80 * math.sin(a)
        g.spike(FUR if k % 2 else CRM, (x, 6.20, z), (x + 0.22 * math.cos(a), 5.92, z + 0.22 * math.sin(a)), 0.26, 0.20, up=(0, 1, 0))
    paw_print(g, (2.04, 6.78, 0.04), s=1.25)                                      # big pink paw print on top


def reactor(p, g, R):
    base.reactor(g, R, shell=FUR)
    for y in (3.96, 4.40, 4.84):
        g.b(STR, -0.92, 0.92, y, y + 0.10, -1.44, -1.40)
    # yarn ball backpack
    ball(g, PNK, (0.0, 4.50, -1.72), (0.62, 0.62, 0.40), n=10)
    for (a, k) in ((0.4, D), (-0.5, CRM), (1.2, CRM)):
        g.ob(k, (0.0, 4.50, -2.10), (0.64, 0.03, 0.02), rot=(0, 0, a))
    horn(g, PNK, [(0.40, 4.06, -1.90), (0.80, 3.80, -1.80), (1.00, 3.66, -1.50)], 0.04, 0.03, n=4)
    # long striped tail curling up on the right
    pts = [(-0.30, 3.70, -1.42), (-0.70, 3.70, -1.70), (-1.10, 4.10, -1.80), (-1.30, 4.80, -1.80), (-1.20, 5.50, -1.76),
           (-0.90, 5.90, -1.70)]
    horn(g, FUR, pts, 0.26, 0.20, n=8, kinds=[FUR, STR])
    ball(g, CRM, (-0.86, 5.96, -1.70), 0.22, n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(FUR, 0.80, 1.20, 5.50, 6.40, -1.86, -1.56)                                 # furry clip holding the fish
    g.b(STR, 0.78, 1.22, 5.84, 5.92, -1.88, -1.54)
    fish(g, -1.66, R)
    squeeze_x(p, 1.2, 3.40)                                                       # wing width budget (<= 4.3 raw)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # little cat head in the charge window
        z0, z1 = 0.59, 0.70
        g.b(FUR, -0.40, 0.40, -0.62, 0.20, z0, z1)
        g.b(FUR, -0.46, 0.46, -0.50, 0.04, z0, z1 - 0.02)
        for sx in (-1, 1):
            g.hull(FUR, [(sx * 0.10, 0.18, z0), (sx * 0.40, 0.18, z0), (sx * 0.34, 0.56, z0), (sx * 0.10, 0.18, z1),
                         (sx * 0.40, 0.18, z1), (sx * 0.34, 0.56, z1)])
            g.hull(PNK, [(sx * 0.18, 0.20, z1), (sx * 0.34, 0.20, z1), (sx * 0.31, 0.44, z1), (sx * 0.18, 0.20, z1 + 0.02),
                         (sx * 0.34, 0.20, z1 + 0.02), (sx * 0.31, 0.44, z1 + 0.02)])
            g.b('Glow', sx * 0.20 - 0.09, sx * 0.20 + 0.09, -0.20, -0.02, z1, z1 + 0.03)
            g.st(D, (sx * 0.20, -0.36, z1 + 0.05), (sx * 0.62, -0.30, z1 + 0.05), 0.03, 0.02)
        g.b(STR, -0.04, 0.04, -0.02, 0.18, z1, z1 + 0.02)
        g.b(CRM, -0.20, 0.20, -0.56, -0.28, z1, z1 + 0.06)
        g.b(PNK, -0.06, 0.06, -0.32, -0.24, z1 + 0.04, z1 + 0.08)
    corebase.cell(g, R, body=FUR, heart=heart)
