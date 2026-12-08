# RADAR - Hacked components (rank 7, T1), seed Supercharged (rank 5, T0).
# Idea: lotus whose pads are concave dishes tilted like radar antennas (lotus leaves really are shallow bowls).
# Pot = stone pond basin with water and a floating mini pad, stem = lotus stalk with prickles and a pivot ring,
# bloom = big tilted lotus dish with a pink lotus flower + shower-head seed pod as the feed in the middle,
# leaves = dish pads on stalks, fruits = nodding lotus seed pods (dish-like, with holes), frond = big upright dish pad,
# vines = stalks with small dish pads and a bud. Seed = lotus seed with a mini dish sprout.
import math
from pbase import *

PAD, PAD2, PINK, POD, STONE, WATER = (0.28, 0.62, 0.30), (0.52, 0.80, 0.38), (1.0, 0.55, 0.72), (0.90, 0.82, 0.38), (0.60, 0.63, 0.68), (0.10, 0.32, 0.42)
STONE2, PINK2 = (0.46, 0.48, 0.54), (1.0, 0.82, 0.88)
THEME = {
    'name': 'radar',
    'colors': {'Body': PAD, 'Body2': PAD2, 'Body3': PINK, 'Body4': POD, 'Dark': WATER},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': STONE2, 'Body3': PAD, 'Body4': PINK},
        'head': {'Body': PAD, 'Body2': PAD2, 'Body3': PINK, 'Body4': POD},
        'shoulders': {'Body': POD, 'Body2': PAD2, 'Body3': PAD, 'Body4': (0.55, 0.45, 0.18)},
        'core': {'Body': (0.48, 0.34, 0.18), 'Body2': PAD2, 'Body3': PINK, 'Body4': PAD},
    },
}


def lotus(f, c, s, k=B3, tip=None, n=6, open_=0.5):
    """lotus flower around local Y of frame f"""
    for j, (r, off, H, W, ln) in enumerate(((0.22, 0, 0.7, 0.55, 0.45 * open_ + 0.1), (0.12, 30, 0.62, 0.45, 0.2 * open_))):
        for i in range(n):
            a = D(90 + 360 / n * i + off)
            g = f.sub(Ry(-a), (c[0] + r * s * math.cos(a), c[1] + 0.03 * j, c[2] + r * s * math.sin(a)))
            cup_petal(g, k if (i + j) % 2 else (tip or k), H * s, W * s, ln * s, n=4, th=0.1 * s)


def seedpod(f, c, s, k=B4, hole=DK):
    """lotus shower-head pod, flat face up (local +Y)"""
    f.cyl(k, (c[0], c[1], c[2]), 0.18 * s, 0.42 * s, n=8, r2=0.42 * s)
    for i in range(6):
        a = 2 * math.pi * i / 6
        f.cyl(hole, (c[0] + 0.26 * s * math.cos(a), c[1] + 0.21 * s, c[2] + 0.26 * s * math.sin(a)), 0.06 * s, 0.04, n=6)
    f.cyl(hole, (c[0], c[1] + 0.21 * s, c[2]), 0.06 * s, 0.04, n=6)


def legs(x, R):                                   # POT: stone pond basin
    prof = [(0.0, 0.95, B), (0.35, 1.25, B), (2.56, 1.38, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.06, band=0.25, clumps=B3)
    for j, y in enumerate((0.75, 1.3, 1.85)):                                     # stone blocks
        for i, f in enumerate(x.around(4, -85 + 18 * (j % 2), 85 + 18 * (j % 2) - 36)):
            r = 1.25 + 0.13 * (y - 0.35) / 2.2
            f.b(B2 if (i + j) % 2 else B, r - 0.03, r + 0.06, y - 0.22, y + 0.22, -0.3, 0.3)
    dish(x, B3, (0.62, SOIL_Y + 0.02, 0.3), None, 0.42, 0.05, n=8, rings=2, th=0.05)   # floating mini pad
    f = x.sub(None, (0.55, SOIL_Y, -0.45)); f.st(B3, (0, 0, 0), (0.03, 0.08, 0), 0.08)
    lotus(f, (0.03, 0.06, 0), 0.4, k=B4, open_=0.9)


def torso(x, R):                                  # STEM: lotus stalk with prickles + pivot ring
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.3, kinds=(B, B, B2), n=8, collar=B3)
    x.ring(B3, (0, 5.45, 0), 0.3, 0.48, 0.14, n=10)
    for (a, y) in ((0.3, 3.0), (2.4, 3.4), (4.4, 3.85), (1.2, 4.3), (3.3, 4.8), (5.4, 5.1)):
        ca, sa = math.cos(a), math.sin(a)
        x.shard(B2, (0.27 * ca, y, 0.27 * sa), (0.45 * ca, y + 0.1, 0.45 * sa), 0.05, n=4, tip=0.7)
    x.tube(B, [(0.2, 4.0, 0.1), (0.55, 4.4, 0.3), (0.62, 4.85, 0.4)], 0.06, 0.05)
    dish(x, B2, (0.62, 4.85, 0.4), Rz(D(-20)) @ Rx(D(25)), 0.36, 0.1, n=8, rings=2, th=0.05)


def head(x, R):                                   # BLOOM: tilted lotus dish + flower feed
    neck(x, R, B)
    M = Rx(D(35)); c = (0, 6.55, 0.08)
    x.tube(B, [(0, 6.15, 0), (0, 6.4, 0.02), c], 0.12, 0.12)
    f = dish(x, B, c, M, 1.45, 0.5, n=14, rings=3, th=0.1, kinds=(B, B, B2), rib=B2)
    f.cyl(B, (0, 0.06, 0), 0.4, 0.12, n=8)
    lotus(f, (0, 0.08, 0), 1.0, k=B3, open_=0.7)
    f.st(B, (0, 0.1, 0), (0, 0.62, 0), 0.12)
    seedpod(f, (0, 0.72, 0), 0.75)
    for i in range(3):                                                            # stamen struts (feed supports)
        a = D(90 + 120 * i); p = (1.3 * math.cos(a), 0.5 * 0.8 + 0.02, 1.3 * math.sin(a))
        f.st(B4, p, (0.18 * math.cos(a), 0.7, 0.18 * math.sin(a)), 0.05)
        f.bc(B4, p, 0.07)
    if R.at(1): f.cyl(GL, (0, 0.95, 0), 0.08, 0.06, n=6)


def arms(x, R):                                   # LEAVES: dish pads on stalks
    to = petiole(x, R, B, to=(0.9, 5.5, 0.05))
    x.tube(B, [to, (1.5, 5.6, 0.12), (1.95, 5.35, 0.18)], 0.08, 0.07)
    dish(x, B, (1.95, 5.35, 0.18), Rz(D(-35)) @ Rx(D(25)), 0.88, 0.3, n=12, rings=3, th=0.08, kinds=(B, B2), rib=B2)
    x.tube(B, [(0.7, 5.45, 0.05), (1.4, 4.7, 0.2), (2.05, 4.0, 0.3)], 0.07, 0.06)
    dish(x, B2, (2.1, 3.95, 0.3), Rz(D(-50)) @ Rx(D(35)), 0.6, 0.2, n=10, rings=2, th=0.07, rib=B)
    if R.at(1): x.bc(GL, (1.95, 5.4, 0.18), 0.06)


def shoulders(x, R):                              # FRUITS: nodding lotus seed pods
    to = twig(x, R, B3, to=(1.35, 6.45, 0.05))
    x.tube(B3, [to, (1.9, 6.65, 0.1), (2.4, 6.5, 0.12)], 0.06, 0.045)
    for (p, s, M) in (((1.35, 6.0, 0.18), 1.15, Rz(D(-10)) @ Rx(D(60))), ((2.45, 6.05, 0.2), 0.9, Rz(D(-30)) @ Rx(D(55)))):
        x.tube(B3, [(p[0], p[1] + 0.45, p[2] - 0.1), (p[0] + 0.05, p[1] + 0.2, p[2] - 0.08), p], 0.05, 0.05)
        f = x.sub(M, p)
        seedpod(f, (0, 0.2 * s, 0), s, k=B, hole=B4)
        f.cyl(B2, (0, -0.02, 0), 0.2 * s, 0.08, n=8)
        if R.at(1): f.cyl(GL, (0, 0.43 * s, 0), 0.05, 0.04, n=6)


def reactor(x, R):                                # FROND: big upright dish pad
    b = frond_mount(x, R, B)
    x.tube(B, [(0, b[1], -0.95), (0, 5.3, -1.15), (0, 5.55, -1.35)], 0.1, 0.1)
    dish(x, B, (0, 5.6, -1.45), Rx(D(72)), 1.0, 0.32, n=14, rings=3, th=0.09, kinds=(B, B2), rib=B2)
    f = x.sub(Rx(D(72)), (0, 5.6, -1.45)); f.st(B3, (0, 0, 0), (0, 0.45, 0), 0.06)
    f.ball(B3, (0, 0.5, 0), 0.1, n=6)
    if R.at(1): f.ring(GL, (0, 0.33, 0), 0.82, 0.9, 0.04, n=14)


def wings(x, R):                                  # VINES: stalks with small dish pads + bud
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.3, -1.3), (2.2, 6.8, -1.5), (2.9, 6.85, -1.65)], 0.08, 0.06)
    dish(x, B2, (2.95, 6.9, -1.65), Rz(D(-30)) @ Rx(D(30)), 0.55, 0.18, n=10, rings=2, th=0.06, rib=B)
    x.tube(B, [s, (1.25, 5.3, -1.4), (1.95, 4.75, -1.7), (2.5, 4.6, -1.85)], 0.07, 0.05)
    dish(x, B, (2.5, 4.6, -1.85), Rz(D(-25)) @ Rx(D(20)), 0.45, 0.14, n=8, rings=2, th=0.06, rib=B2)
    x.tube(B, [(1.4, 6.3, -1.3), (1.6, 6.95, -1.35), (1.65, 7.3, -1.4)], 0.05, 0.05)
    f = x.sub(None, (1.65, 7.28, -1.4)); lotus(f, (0, 0, 0), 0.45, k=B3, open_=0.1)


def core(x, R):                                   # SEED: lotus seed with a mini dish sprout
    x.ball(B, (0, -0.3, 0), (0.85, 1.0, 0.85), n=10)
    x.cyl(B, (0, 0.62, 0), 0.32, 0.2, n=8, r2=0.2)
    for (a, y) in ((0.6, -0.1), (2.2, -0.5), (3.8, 0.0), (5.2, -0.6)):
        x.bc(DK, (0.82 * math.cos(a), y, 0.82 * math.sin(a)), (0.06, 0.12, 0.06))
    x.tube(B4, [(0, 0.7, 0), (0.05, 0.95, 0.02), (0.1, 1.1, 0.05)], 0.06, 0.05)
    dish(x, B2, (0.12, 1.12, 0.06), Rx(D(30)), 0.6, 0.18, n=10, rings=2, th=0.06, rib=B4)
    f = x.sub(None, (-0.25, 0.7, -0.1)); f.st(B4, (0, 0, 0), (-0.05, 0.4, 0), 0.06)
    lotus(f, (-0.05, 0.4, 0), 0.35, k=B3, open_=0.2)
