# PIXIE - Legendary components (rank 4, T0 = clean), seed Uncommon (rank 1).
# Idea: fairy flower. Pot = lilac bell pot with a skirt of pink petals over the rim and gold stars, stem = slim stalk
# with a pink ribbon bow, bloom = open 5-petal pink fairy flower with two pairs of pale wing petals and a golden heart,
# leaves = long dragonfly-wing leaves, fruits = hanging pink fairy bells, frond = big 4-lobed fairy wings behind,
# vines = curly tendril with gold stars and pink buds. Seed = pink drop with little wings and a gold star.
import math
from pbase import *

PINK, LILAC, WING, GOLD = (0.98, 0.45, 0.72), (0.66, 0.48, 0.95), (0.90, 0.84, 1.0), (1.0, 0.80, 0.28)
LEAFG, LEAF2, PLUM = (0.40, 0.76, 0.38), (0.62, 0.90, 0.50), (0.30, 0.15, 0.34)
THEME = {
    'name': 'pixie',
    'colors': {'Body': PINK, 'Body2': WING, 'Body3': GOLD, 'Body4': LILAC, 'Dark': PLUM},
    'slot_colors': {
        'legs': {'Body': LILAC, 'Body2': PINK, 'Body3': GOLD, 'Body4': LEAF2},
        'torso': {'Body': LEAFG, 'Body2': LEAF2, 'Body3': GOLD, 'Body4': PINK},
        'arms': {'Body': LEAFG, 'Body2': WING, 'Body3': LEAF2, 'Body4': PINK},
        'shoulders': {'Body': PINK, 'Body2': WING, 'Body3': GOLD, 'Body4': LEAFG},
        'reactor': {'Body': WING, 'Body2': LILAC, 'Body3': GOLD, 'Body4': PINK},
        'wings': {'Body': LEAFG, 'Body2': PINK, 'Body3': GOLD, 'Body4': WING},
    },
}
petal = lambda t: max(0.14, math.sin(math.pi * min(1.0, 0.12 + 0.92 * t)) ** 0.8)
wingf = lambda t: max(0.22, math.sin(math.pi * min(1.0, 0.08 + 0.95 * t)) ** 0.6 * (0.6 + 0.4 * t))


def wingleaf(x, k, base, a, L, W, rib=None, tipk=None, th=0.09):
    """flat wing lobe in the XY plane (face looks along +Z), pointing at angle a (deg, 90 = up)"""
    vleaf(x, k, 0, base, L, W, rise=0, droop=0, th=th, n=7, r0=0.1, rib=rib, ribw=0.04, shape=wingf, tipk=tipk,
          M=Rz(D(a)) @ Rx(D(90)))


def bell(x, c, s, k=B, lip=B2, clap=B3, cap=B4):
    """fairy bell hanging under c (opens downward)"""
    cx, cy, cz = c
    x.cyl(cap, (cx, cy - 0.06 * s, cz), 0.16 * s, 0.14 * s, n=8, r2=0.1 * s)
    x.cyl(k, (cx, cy - 0.33 * s, cz), 0.3 * s, 0.42 * s, n=8, r2=0.17 * s)
    x.cyl(k, (cx, cy - 0.66 * s, cz), 0.42 * s, 0.26 * s, n=8, r2=0.3 * s)
    x.cyl(lip, (cx, cy - 0.83 * s, cz), 0.52 * s, 0.1 * s, n=8, r2=0.42 * s)
    x.ball(clap, (cx, cy - 0.98 * s, cz), 0.11 * s, n=6)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        x.taper(cap, (cx, cy - 0.05 * s, cz), (cx + 0.32 * s * math.cos(a), cy - 0.24 * s, cz + 0.32 * s * math.sin(a)), 0.1 * s, 0.02)


def legs(x, R):                                   # POT: lilac bell pot, pink petal skirt, gold stars
    prof = [(0.0, 0.8, B), (0.3, 0.92, B), (0.7, 0.88, B), (1.5, 1.08, B), (2.2, 1.3, B), (2.56, 1.34, B)]
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.24, rim_out=0.1, band=1.1, clumps=B4)
    x.hring(B2, 0.26, 0.36, 0.9, 0.96)
    for f in x.around(5, -80, 80):                                              # petal skirt over the rim
        f.taper(B2, (1.4, 2.62, 0), (1.43, 1.95, 0), 0.74, 0.1, up=(1, 0, 0), t0=0.1, t1=0.08)
    for f in x.around(3, -60, 60):                                              # gold stars on the belly
        f.star(B3, (1.06, 1.25, 0), 0.24, th=0.05, M=Ry(D(90)))
    for (px, pz) in ((0.7, -0.4), (0.35, -0.78)):                               # baby sprouts at the back
        x.taper(B4, (px, SOIL_Y, pz), (px + 0.08, SOIL_Y + 0.35, pz), 0.09, 0.02)


def torso(x, R):                                  # STEM: slim stalk, baby leaves, pink ribbon bow
    pts = [(0, 2.5, 0), (0.08, 3.5, 0.03), (-0.05, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B, B2), collar=B4)
    for (a, y, L) in ((0.5, 3.4, 0.55), (3.4, 4.3, 0.5)):
        f = x.sub(Ry(a), (0, y, 0))
        f.st(B, (0.25, 0, 0), (0.45, 0.15, 0), 0.08)
        vleaf(f, B2, 0, (0.42, 0.15, 0), L, 0.32, rise=0.25, droop=0.1, th=0.07, n=3, r0=0.02, pitch=D(20), shape=petal)
    x.ring(B4, (0, 5.2, 0), 0.28, 0.42, 0.14)
    for s in (1, -1):                                                           # bow loops
        x.taper(B4, (0.04 * s, 5.2, 0.4), (0.32 * s, 5.34, 0.46), 0.1, 0.26, up=(0, 0, 1), t0=0.08, t1=0.08)
    x.bc(B4, (0, 5.2, 0.45), (0.07, 0.08, 0.05))
    x.bc(B3, (-0.22, 4.0, 0.3), 0.06)                                           # gold dew


def head(x, R):                                   # BLOOM: open pink fairy flower with wing petals
    neck(x, R, B4)
    x.cyl(B4, (0, 6.38, 0), 0.34, 0.3, n=10, r2=0.5)
    for s in (1, -1):                                                           # wing petals, two pairs
        for (a, L, W, y, z) in ((40, 1.3, 0.85, 6.95, -0.42), (18, 0.95, 0.55, 6.8, -0.5)):
            wingleaf(x, B2, (0.15 * s, y, z), a if s > 0 else 180 - a, L, W, rib=B4, tipk=B, th=0.08)
    for i in range(5):
        a = D(90 + 72 * i)
        vleaf(x, B, -a, (0, 6.45, 0), 1.05, 0.95, rise=0.35, droop=0.25, th=0.12, n=6, r0=0.2, rib=B2, ribw=0.05,
              pitch=D(38), shape=petal, tipk=B2)
    x.cyl(B3, (0, 6.72, 0), 0.3, 0.26, n=8, r2=0.22)                             # golden heart
    for i in range(5):                                                          # stamens
        a = D(126 + 72 * i); dx, dz = math.cos(a), math.sin(a)
        x.st(B2, (dx * 0.1, 6.8, dz * 0.1), (dx * 0.32, 7.35, dz * 0.32), 0.05)
        x.bc(B3, (dx * 0.33, 7.38, dz * 0.33), 0.07)
    if R.at(1): x.ball(GL, (0, 6.9, 0), 0.16, n=6)


def arms(x, R):                                   # LEAVES: long dragonfly-wing leaves
    to = petiole(x, R, B, to=(0.95, 5.6, 0.05))
    vleaf(x, B, D(-10), to, 1.95, 0.7, rise=0.45, droop=0.85, th=0.1, n=8, r0=0.05, rib=B3, ribw=0.05, shape=wingf,
          roll=D(35), tipk=B2)
    vleaf(x, B, D(-30), (0.85, 5.45, 0.05), 1.5, 0.58, rise=0.2, droop=1.15, th=0.1, n=7, r0=0.05, rib=B3, shape=wingf,
          roll=D(30), tipk=B2)
    vleaf(x, B2, D(25), (0.9, 5.65, 0.0), 1.05, 0.4, rise=0.7, droop=0.3, th=0.08, n=5, r0=0.05, shape=wingf, roll=D(20))
    x.bc(B4, (1.0, 5.62, 0.12), (0.09, 0.09, 0.09))
    if R.at(1): x.bc(GL, (2.0, 5.7, 0.2), 0.06)


def shoulders(x, R):                              # FRUITS: hanging pink fairy bells
    to = twig(x, R, B4, to=(1.25, 6.55, 0.05))
    x.tube(B4, [to, (1.9, 6.68, 0.1), (2.5, 6.55, 0.15)], 0.06, 0.045)
    bell(x, hang(x, B4, (1.25, 6.55, 0.05), 0.15), 1.0)
    bell(x, hang(x, B4, (2.5, 6.55, 0.15), 0.1), 0.78)
    bell(x, hang(x, B4, (1.92, 6.66, 0.1), 0.4), 0.45)
    vleaf(x, B4, D(30), (1.65, 6.62, 0.08), 0.6, 0.36, rise=0.3, droop=0.1, th=0.07, n=4, r0=0.0, shape=petal)


def reactor(x, R):                                # FROND: big 4-lobed fairy wings
    b = frond_mount(x, R, B2)
    for (a, L, W, z) in ((72, 1.86, 0.95, -1.1), (108, 1.86, 0.95, -1.16), (-58, 1.35, 0.7, -1.22), (-122, 1.35, 0.7, -1.28)):
        wingleaf(x, B, (0, 5.05, z), a, L, W, rib=B2, tipk=B4)
        p = 0.1 + L * 0.62
        x.bc(B3, (math.cos(D(a)) * p, 5.05 + math.sin(D(a)) * p, z + 0.06), (0.11, 0.11, 0.03))
    x.ball(B4, (0, 5.0, -1.2), (0.16, 0.55, 0.16), n=6)
    if R.at(2): motes(x, (0, 5.4, -1.3), 0.9, 6, (GL, AC), seed=4, size=0.05)


def wings(x, R):                                  # VINES: curly tendril with gold stars and pink buds
    s = vine_root(x, R, B)
    p1 = [s, (1.3, 6.3, -1.25), (2.1, 6.75, -1.45), (2.85, 6.5, -1.6), (3.05, 5.95, -1.6), (2.7, 5.65, -1.55), (2.45, 5.9, -1.5)]
    p2 = [s, (1.25, 5.35, -1.4), (1.9, 4.85, -1.7), (2.55, 4.7, -1.85)]
    x.tube(B, p1, 0.09, 0.05); x.tube(B, p2, 0.08, 0.05)
    for (p, r) in (((2.1, 6.95, -1.45), 0.26), ((2.62, 4.92, -1.85), 0.22), ((3.1, 6.3, -1.6), 0.18)):
        x.star(B3, p, r, th=0.06)
    for (p, yaw) in (((1.3, 6.3, -1.25), 40), ((1.9, 4.85, -1.7), -50)):
        vleaf(x, B, D(yaw), p, 0.5, 0.36, rise=0.3, droop=0.15, th=0.07, n=4, r0=0.03, shape=petal)
    x.ball(B2, (2.42, 5.98, -1.5), (0.12, 0.16, 0.12), n=6)
    x.ball(B2, (1.6, 5.0, -1.58), (0.1, 0.14, 0.1), n=6)


def core(x, R):                                   # SEED: pink drop with little wings and a gold star
    x.ball(B, (0, -0.25, 0), (0.66, 0.78, 0.66), n=10)
    x.cyl(B, (0, 0.45, 0), 0.5, 0.36, n=10, r2=0.3)
    x.cyl(B, (0, 0.78, 0), 0.31, 0.32, n=10, r2=0.13)
    x.cyl(B4, (0, 1.02, 0), 0.14, 0.18, n=8, r2=0.03)
    x.ring(B3, (0, -0.25, 0), 0.6, 0.7, 0.1, n=10)
    for s in (1, -1):
        for (a, L, W, y, z) in ((28, 0.85, 0.62, 0.2, -0.15), (-18, 0.6, 0.42, -0.05, -0.22)):
            vleaf(x, B2, 0, (0.4 * s, y, z), L, W, rise=0, droop=0, th=0.08, n=5, r0=0.05, rib=B4, ribw=0.035,
                  shape=wingf, M=Rz(D(a if s > 0 else 180 - a)) @ Rx(D(90)))
    x.star(B3, (0, -0.6, 0.6), 0.26, th=0.05)
