# COGSWORTH - Overflow components (rank 9, T1), seed Encrypted (rank 8, T1).
# Idea: clock-face daisy (pocket-watch flower). Plant first: a big white daisy whose disc is a cream watch dial with
# brass bezel, ticks and spade hands. Pot = round brass watch-case pot with a dial band and knurled rim, stem = daisy
# stalk wrapped in a watch chain, bloom = big tilted clock daisy, leaves = daisy leaves + a spade clock-hand leaf,
# fruits = closed daisy buds holding pocket watches on chains, frond = sunburst of daisy rays behind a dial,
# vines = curling tendril with small daisies and a spade tip. Seed = pocket-watch seed with a spinning bezel (Ring1).
import math
from mathutils import Vector
from pbase import *

BRASS, BRASS2, CREAM, WHITE, LEAF, LEAF2, INK = (0.95, 0.70, 0.24), (0.70, 0.46, 0.16), (0.98, 0.93, 0.80), (1.0, 1.0, 0.97), (0.30, 0.60, 0.30), (0.52, 0.76, 0.38), (0.13, 0.11, 0.12)
SOILC = (0.20, 0.13, 0.10)
THEME = {
    'name': 'cogsworth',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': WHITE, 'Body4': BRASS, 'Dark': SOILC, 'Ring1': BRASS},
    'slot_colors': {
        'legs': {'Body': BRASS, 'Body2': BRASS2, 'Body3': CREAM, 'Body4': LEAF, 'Dark': INK},
        'head': {'Body': WHITE, 'Body2': CREAM, 'Body3': LEAF, 'Body4': BRASS, 'Dark': INK},
        'shoulders': {'Body': BRASS, 'Body2': CREAM, 'Body3': LEAF, 'Body4': BRASS2, 'Dark': INK},
        'reactor': {'Body': LEAF, 'Body2': WHITE, 'Body3': CREAM, 'Body4': BRASS, 'Dark': INK},
        'wings': {'Body': LEAF, 'Body2': WHITE, 'Body3': CREAM, 'Body4': BRASS, 'Dark': INK},
        'core': {'Body': BRASS, 'Body2': CREAM, 'Body3': LEAF, 'Body4': BRASS2, 'Dark': INK},
    },
}
spade = lambda t: 0.28 if t < 0.45 else max(0.12, 1.0 - abs(t - 0.72) / 0.28 * 0.88)


def dial(f, R, r, y, face=B2, bez=B4, ink=DK, ticks=12, hands=(D(-60), D(55))):
    """watch dial in local frame f facing +Y at height y: face disc, bezel, ticks, two spade hands, cap.
    local -Z = 12 o'clock."""
    f.cyl(face, (0, y, 0), r, 0.12, n=16)
    f.ring(bez, (0, y + 0.03, 0), r - 0.02, r + 0.13, 0.2, n=16)
    for i in range(ticks):
        a = -math.pi / 2 + 2 * math.pi * i / ticks; big = i % 3 == 0; rr = r * (0.8 if big else 0.84)
        f.bc(bez if big else ink, (rr * math.cos(a), y + 0.08, rr * math.sin(a)), (0.05 * r if big else 0.035 * r, 0.03, 0.05 * r if big else 0.035 * r))
    for j, (a, L) in enumerate(((hands[0], 0.5), (hands[1], 0.72))):
        e = (r * L * math.sin(a), y + 0.1 + 0.03 * j, -r * L * math.cos(a))
        f.st(ink, (0, y + 0.1 + 0.03 * j, 0), e, 0.05 * r + 0.02, 0.04)
        f.bc(ink, e, (0.07 * r + 0.02, 0.025, 0.07 * r + 0.02))
    f.cyl(bez, (0, y + 0.14, 0), 0.09 * r + 0.03, 0.08, n=8)
    if R.at(1): f.ring(GL, (0, y + 0.05, 0), r * 0.9, r * 0.95, 0.06, n=16)


def watch(x, R, c, r, th, M=None, case=B, face=B2, ink=DK, bow=True):
    """pocket watch facing local +Z (case disc + dial + crown knob + bow ring on top)"""
    f = x.sub(M, c); g = f.sub(Rx(D(90)))
    g.cyl(case, (0, -th / 2, 0), r, th, n=14)
    dial(g, R, r * 0.8, 0.0, face=face, bez=case, ink=ink, ticks=12)
    f.cyl(case, (0, r + 0.08, 0), 0.08, 0.16, n=6); f.cyl(case, (0, r + 0.18, 0), 0.12, 0.08, n=8)
    if bow:
        for i in range(8):
            t0 = 2 * math.pi * i / 8; t1 = 2 * math.pi * (i + 1) / 8; rr = 0.16
            f.st(case, (rr * math.cos(t0), r + 0.38 + rr * math.sin(t0), 0), (rr * math.cos(t1), r + 0.38 + rr * math.sin(t1), 0), 0.05, 0.05)
    return f


def legs(x, R):                                   # POT: round brass watch-case pot
    prof = [(0.0, 0.86, B2), (0.2, 0.96, B), (0.9, 1.3, B), (1.7, 1.34, B), (2.56, 1.2, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.42, clumps=B4)
    x.hring(B3, 1.05, 1.75, 1.3, 1.36, 12)                                           # cream dial band
    for i, f in enumerate(x.around(6, -84, 84)):
        big = i in (0, 5)
        f.b(DK, 1.35, 1.4, 1.2, 1.62 if big else 1.48, -0.05 if not big else -0.08, 0.05 if not big else 0.08)
    for f in x.around(10, -86, 86): f.b(B2, 1.3, 1.38, RIM_Y - 0.26, RIM_Y - 0.02, -0.05, 0.05)   # knurled rim
    x.hring(B2, 1.88, 1.96, 1.3, 1.38, 12)
    for (px, pz) in ((0.55, 0.5), (0.85, -0.35)):                                    # fallen petals on soil
        x.b(B3, px - 0.12, px + 0.12, SOIL_Y, SOIL_Y + 0.05, pz - 0.05, pz + 0.05)


def torso(x, R):                                  # STEM: daisy stalk wrapped in a watch chain
    pts = [(0, 2.5, 0), (0.08, 3.6, 0.04), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    q = []
    for i in range(23):
        t = i / 22; y = 2.9 + 2.6 * t; a = t * 2 * math.pi * 1.6 + 2.0; r = 0.4
        q.append((r * math.cos(a), y, r * math.sin(a)))
    x.chain(B4, q, 0.06, 0.06, step=0.13, kinds=(B4, B3))
    vleaf(x, B2, D(-30), (0.25, 3.4, 0.1), 0.7, 0.36, rise=0.35, droop=0.3, n=4, r0=0.0, roll=D(20))
    vleaf(x, B2, D(200), (-0.25, 4.5, 0.05), 0.6, 0.32, rise=0.3, droop=0.3, n=4, r0=0.0, roll=D(-20))
    watch(x, R, (0.38, 3.0, 0.5), 0.26, 0.12, M=Ry(D(25)), case=B4, face=B3, bow=False)


def head(x, R):                                   # BLOOM: big tilted clock daisy
    neck(x, R, B3)
    M = Rx(D(48)); c = (0, 6.98, 0.12)
    f = x.sub(M, c)
    f.cyl(B3, (0, -0.2, 0), 0.62, 0.22, n=12)                                       # green calyx
    petal_ring(x, c, M, 10, 0.45, 0.55, 0.3, kinds=(B3,), th=0.08, cup=-0.06, lift=-0.22, rot=0.31)
    petal_ring(x, c, M, 22, 0.72, 0.78, 0.27, kinds=(B, B, B2), th=0.09, cup=0.12, lift=-0.02, rot=0.0,
               mid=0.55, tip=0.45)
    petal_ring(x, c, M, 22, 0.72, 0.58, 0.2, kinds=(B,), th=0.08, cup=0.18, lift=0.06, rot=math.pi / 22,
               mid=0.55, tip=0.45)
    dial(f, R, 0.72, 0.1, face=B2, bez=B4, ink=DK)
    for i in range(4):                                                              # brass rivets on the bezel
        a = math.pi / 4 + math.pi / 2 * i; f.bc(B4, (0.86 * math.cos(a), 0.3, 0.86 * math.sin(a)), 0.05)


def arms(x, R):                                   # LEAVES: daisy leaves + spade clock-hand leaf
    to = petiole(x, R, B, to=(0.9, 5.55, 0.05))
    vleaf(x, B, D(-8), to, 2.15, 1.0, rise=0.35, droop=0.8, n=8, r0=0.0, shape=spade, rib=B2, roll=D(25))
    vleaf(x, B2, D(-38), (0.75, 5.5, 0.05), 1.3, 0.5, rise=0.45, droop=0.75, n=6, r0=0.0, rib=B, roll=D(15))
    vleaf(x, B2, D(28), (0.75, 5.5, 0.0), 1.15, 0.46, rise=0.7, droop=0.4, n=5, r0=0.0, rib=B, roll=D(-10))
    f = x.sub(Ry(D(-8)) @ Rx(D(25)), to)
    f.bc(B4, (1.45, 0.3 - 0.9 * 0.51 + 0.06, 0), (0.09, 0.05, 0.09))
    if R.at(1): x.st(GL, (1.05, 5.45, 0.1), (2.4, 4.85, 0.38), 0.045, 0.045)


def shoulders(x, R):                              # FRUITS: daisy buds holding pocket watches on chains
    to = twig(x, R, B3, to=(1.45, 6.6, 0.05))
    x.tube(B3, [to, (1.95, 6.78, 0.1), (2.45, 6.62, 0.12)], 0.07, 0.05)
    for (top, r, L) in (((1.45, 6.6, 0.05), 0.55, 0.42), ((2.45, 6.62, 0.12), 0.4, 0.3)):
        x.cyl(B3, (top[0], top[1] - 0.06, top[2]), 0.12, 0.12, n=6)
        b = (top[0], top[1] - L, top[2])
        x.chain(B4, [top, b], 0.045, 0.045, step=0.08, kinds=(B4, B))
        petal_ring(x, (b[0], b[1] - 0.05, b[2]), Rx(D(180)), 6, 0.06, r * 0.55, 0.16, kinds=(B3,), th=0.07, cup=-0.25)
        watch(x, R, (b[0], b[1] - r - 0.62, b[2] + 0.05), r, 0.22, case=B, face=B2, ink=DK)
    x.bc(B4, (1.95, 6.82, 0.1), (0.08, 0.1, 0.08))


def reactor(x, R):                                # FROND: sunburst of daisy rays behind a dial
    b = frond_mount(x, R, B4)
    c = (0.0, 5.3, -1.25); M = Rx(D(-90))
    fan(x, B, (0, 4.6, -1.05), 5, 2.15, 0.56, 68, 112, rib=B2, th=0.1, seg=6, kinds=(B, B2), dz=-0.05)
    petal_ring(x, c, M, 14, 0.5, 0.62, 0.22, kinds=(B2, B3), th=0.08, cup=0.06, rot=math.pi / 14)
    f = x.sub(M, c)
    dial(f, R, 0.45, 0.06, face=B3, bez=B4, ink=DK, hands=(D(90), D(0)))
    x.st(B4, (0, 4.8, -1.0), (0, 4.95, -1.25), 0.12, 0.12)


def wings(x, R):                                  # VINES: curling tendril with small daisies + spade tip
    s = vine_root(x, R, B)
    p1 = [s, (1.35, 6.4, -1.25), (2.2, 6.95, -1.55), (2.95, 6.7, -1.8), (3.05, 6.35, -1.65), (2.95, 6.2, -1.55)]
    p2 = [s, (1.3, 5.3, -1.4), (2.0, 4.75, -1.7), (2.6, 4.4, -1.75)]
    x.tube(B, p1, 0.09, 0.05); x.tube(B, p2, 0.08, 0.05)
    x.chain(B4, [(0.9, 5.85, -1.1), (1.6, 6.55, -1.38), (2.3, 6.98, -1.58)], 0.04, 0.04, step=0.12)
    for (c, s_) in (((2.2, 7.05, -1.42), 0.5), ((2.95, 6.2, -1.55), 0.36), ((2.0, 4.82, -1.5), 0.42)):
        petal_ring(x, c, Rx(D(-70)) @ Rz(D(-25)), 12, 0.16, s_, 0.16, kinds=(B2, B2, B3), th=0.07, cup=0.08)
        x.sub(Rx(D(-70)) @ Rz(D(-25)), c).cyl(B4, (0, 0.04, 0), 0.17, 0.12, n=8)
    vleaf(x, B, D(30), (2.6, 4.4, -1.75), 0.55, 0.36, rise=-0.2, droop=0.2, n=4, r0=0.0, shape=spade)
    vleaf(x, B, D(-20), (1.35, 6.4, -1.25), 0.6, 0.3, rise=0.5, droop=0.2, n=4, r0=0.0)
    if R.at(1):
        for p in ((1.7, 6.7, -1.4), (2.75, 6.85, -1.72), (1.65, 5.0, -1.55)): x.bc(GL, p, 0.055)


def core(x, R):                                   # SEED: pocket-watch seed with spinning bezel ring
    seed_base(x, R, DK)
    g = x.sub(Rx(D(90)))
    g.cyl(B, (0, -0.25, 0), 0.92, 0.5, n=16)
    g.cyl(B4, (0, -0.52, 0), 0.8, 0.06, n=16)
    dial(g, R, 0.74, 0.0, face=B2, bez=B, ink=DK)
    x.cyl(B, (0, 1.02, -0.25), 0.12, 0.2, n=6); x.cyl(B4, (0, 1.14, -0.25), 0.17, 0.1, n=8)
    vleaf(x, B3, D(30), (0.05, 1.18, -0.25), 0.55, 0.32, rise=0.4, droop=0.1, n=4, r0=0.0)
    vleaf(x, B3, D(160), (-0.05, 1.18, -0.25), 0.45, 0.28, rise=0.45, droop=0.1, n=4, r0=0.0)
    for i in range(24):                                                             # spinning bezel (Ring1, XY plane)
        t0 = 2 * math.pi * i / 24; t1 = 2 * math.pi * (i + 1) / 24; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0) - 0.25, 0.1), (r * math.cos(t1), r * math.sin(t1) - 0.25, 0.1), 0.1, 0.12, up=(0, 0, 1))
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        x.bc('Ring1', (1.2 * math.cos(a), 1.2 * math.sin(a) - 0.25, 0.1), (0.11, 0.11, 0.1))
