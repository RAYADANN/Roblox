# PLUNDER - Kernel components (rank 12, T2), seed Root (T2 via THEME['tierup']).
# Idea: pirate palm with treasure coconuts. Plant first: a coconut palm (ringed trunk, big arching pinnate fronds -
# pbase.palm_frond) whose crown wears a black tricorne with gold trim and whose coconuts hold treasure (an opened
# coconut full of gold coins, doubloons hanging on cords). Pot = wooden rum barrel with iron hoops and coins in the soil,
# stem = ringed palm trunk with a rope wrap and red bandana knot, bloom = BIG palm crown with a tricorne on top and a
# coconut cluster, leaves = arching palm fronds, fruits = coconut + opened treasure coconut with gold coins,
# frond = fan of palm fronds with a hanging coconut and doubloon, vines = rope vine with leaflets, coins and an anchor
# pod. Seed = coconut wearing a tricorne with a spinning ring of gold coins (Ring1).
import math
from mathutils import Vector
from pbase import *

PALM, PALM2, TRUNK, TRUNK2, COCO, COCO2, GOLD, INNER, HAT, RED, WOOD, IRON = (0.16, 0.56, 0.24), (0.40, 0.74, 0.28), (0.70, 0.52, 0.30), (0.52, 0.36, 0.20), (0.44, 0.27, 0.12), (0.32, 0.19, 0.09), (1.0, 0.78, 0.18), (0.98, 0.93, 0.78), (0.13, 0.11, 0.14), (0.84, 0.14, 0.14), (0.62, 0.40, 0.20), (0.36, 0.37, 0.44)
THEME = {
    'name': 'plunder', 'tierup': (10, 2),
    'colors': {'Body': PALM, 'Body2': PALM2, 'Body3': COCO, 'Body4': GOLD, 'Dark': HAT, 'Ring1': GOLD},
    'slot_colors': {
        'legs': {'Body': WOOD, 'Body2': IRON, 'Body3': (0.48, 0.30, 0.14), 'Body4': GOLD, 'Dark': (0.22, 0.15, 0.09)},
        'torso': {'Body': TRUNK, 'Body2': TRUNK2, 'Body3': RED, 'Body4': (0.86, 0.74, 0.50)},
        'head': {'Body': PALM, 'Body2': PALM2, 'Body3': COCO, 'Body4': GOLD},
        'shoulders': {'Body': COCO, 'Body2': PALM2, 'Body3': GOLD, 'Body4': INNER},
        'reactor': {'Body': PALM, 'Body2': PALM2, 'Body3': COCO, 'Body4': GOLD},
        'wings': {'Body': (0.86, 0.74, 0.50), 'Body2': PALM2, 'Body3': COCO, 'Body4': GOLD},
        'core': {'Body': COCO, 'Body2': COCO2, 'Body3': PALM2, 'Body4': GOLD},
    },
}


def coconut(x, R, c, r, k=B3, M=None):
    f = x.sub(M, c)
    puff(f, k, (0, 0, 0), r, ry=r * 0.92, n=8)
    for i in range(3):                                                               # the three coconut "eyes"
        a = 2 * math.pi * i / 3 + 0.5; f.bc(DK, (0.22 * r * math.cos(a), -0.86 * r, 0.22 * r * math.sin(a)), (0.07 * r / 0.4, 0.05, 0.07 * r / 0.4))
    return f


def coin(x, k, c, r, M=None):
    f = x.sub(M, c); f.cyl(k, (0, 0, 0), r, 0.06, n=10); f.cyl(k, (0, 0.03, 0), r * 0.6, 0.05, n=10)


def tricorne(x, R, c, s, M=None, felt=DK, trim=B4):
    # three-cornered pirate hat along local +Y from c (one corner to the front +Z)
    f = x.sub(M, c)
    lathe(f, felt, (0, 0.0, 0), [(0.0, 0.5 * s), (0.25 * s, 0.48 * s), (0.42 * s, 0.38 * s), (0.5 * s, 0.0)], n=10)
    C = [(math.cos(D(90 + 120 * i)), math.sin(D(90 + 120 * i))) for i in range(3)]
    for i in range(3):
        a, b = C[i], C[(i + 1) % 3]; m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        pts = []
        for (px, pz, y) in ((a[0] * 1.0 * s, a[1] * 1.0 * s, 0.34 * s), (b[0] * 1.0 * s, b[1] * 1.0 * s, 0.34 * s),
                            (m[0] * 0.95 * s, m[1] * 0.95 * s, 0.4 * s), (a[0] * 0.42 * s, a[1] * 0.42 * s, 0.0), (b[0] * 0.42 * s, b[1] * 0.42 * s, 0.0)):
            pts += [(px, y, pz), (px, y + 0.08 * s, pz)]
        f.hull(felt, pts)
        f.st(trim, (a[0] * 1.02 * s, 0.4 * s, a[1] * 1.02 * s), (m[0] * 0.97 * s, 0.46 * s, m[1] * 0.97 * s), 0.07 * s, 0.07 * s)
        f.st(trim, (m[0] * 0.97 * s, 0.46 * s, m[1] * 0.97 * s), (b[0] * 1.02 * s, 0.4 * s, b[1] * 1.02 * s), 0.07 * s, 0.07 * s)
    coin(f, GL if R.at(1) else trim, (0, 0.3 * s, 0.62 * s), 0.13 * s, M=Rx(D(70)))
    return f


def legs(x, R):                                   # POT: wooden rum barrel with iron hoops
    prof = [(0.0, 1.0, B), (0.5, 1.2, B), (1.3, 1.34, B), (2.1, 1.22, B), (2.56, 1.08, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=1.3, clumps=B4)
    for (y0, y1, r0) in ((0.42, 0.6, 1.18), (2.05, 2.23, 1.23)): x.hring(B2, y0, y1, r0, r0 + 0.07, 12)
    for f in x.around(6, -84, 84):                                                   # stave seams
        f.hull(B3, [(1.0, 0.05, 0), (1.21, 0.5, 0), (1.35, 1.3, 0), (1.23, 2.1, 0), (1.09, 2.5, 0)] + [(r + 0.04, y, z) for (r, y, z) in ((1.0, 0.05, 0.03), (1.35, 1.3, 0.03), (1.09, 2.5, 0.03))])
    for f in x.around(3, -60, 60): f.bc(B2, (1.31, 1.3, 0), (0.05, 0.08, 0.08))       # bung / rivets
    for (p, rr) in (((0.55, SOIL_Y + 0.04, 0.35), 0.18), ((0.85, SOIL_Y + 0.07, -0.15), 0.15), ((0.35, SOIL_Y + 0.1, -0.6), 0.16)):
        coin(x, B4, p, rr, M=Rx(D(20)) @ Rz(D(15)))
    x.sub(Ry(D(30)), (0.7, SOIL_Y + 0.1, 0.65)).shard(GL if R.at(1) else B4, (0, -0.1, 0), (0, 0.2, 0), 0.1, n=6, tip=0.5, btip=0.4)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.32, 0.51, 0), (0.035, 0.05, 0.07))


def torso(x, R):                                  # STEM: ringed palm trunk with rope + bandana knot
    pts = [(0, 2.5, 0), (0.12, 3.6, 0.04), (0.06, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.32, kinds=(B, B2), n=8, collar=B2)
    for i in range(9):                                                               # leaf-scar rings
        t = i / 8; y = 2.75 + 3.0 * t; xx = 0.12 * math.sin(math.pi * t * 1.1)
        x.cyl(B2 if i % 2 else B, (xx, y, 0), 0.44 - 0.1 * t, 0.1, n=8, rot=0.2 * i)
    for i in range(5):                                                               # rope wrap
        y = 4.2 + 0.11 * i; x.sub(Rx(D(8 if i % 2 else -8)), (0.08, y, 0)).cyl(B4, (0, 0, 0), 0.4, 0.08, n=8)
    x.cyl(B3, (0.0, 5.55, 0), 0.4, 0.2, n=8)                                         # red bandana
    for sg in (-1, 1): x.st(B3, (0.15 * sg, 5.5, -0.38), (0.32 * sg, 5.05, -0.55), 0.18, 0.06, up=(0, 0, 1))
    x.bc(B3, (0, 5.5, -0.42), 0.1)


def head(x, R):                                   # BLOOM: palm crown + tricorne + coconut cluster
    neck(x, R, B3)
    x.cyl(B3, (0, 6.5, 0), 0.34, 0.5, n=8, r2=0.4)
    puff(x, B, (0, 7.05, 0), 0.5, ry=0.32, n=8)
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2; side = abs(math.cos(a))
        palm_frond(x, B if i % 2 else B2, (0.3 * math.cos(a), 7.08 + 0.03 * (i % 2), 0.3 * math.sin(a)), Ry(-a), 1.62 - 0.2 * side, 0.8,
                   n=7, rise=0.45, droop=0.9 - 0.4 * side, rib=GL if R.at(1) else B2)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 1.0; coconut(x, R, (0.42 * math.cos(a), 6.68, 0.42 * math.sin(a) + 0.1), 0.3)
    tricorne(x, R, (0, 7.25, 0.0), 0.95, felt=DK, trim=B4)
    if R.at(2): motes(x, (0, 7.3, 0), 1.75, 8, (GL, B4), seed=73, size=0.05, yr=0.7)


def arms(x, R):                                   # LEAVES: arching palm fronds
    to = petiole(x, R, B3, to=(0.85, 5.75, 0.05))
    palm_frond(x, B, to, Ry(D(-8)) @ Rx(D(20)), 2.1, 0.75, n=7, rise=0.6, droop=1.6, rib=GL if R.at(1) else B3)
    palm_frond(x, B2, (0.6, 5.55, 0.0), Ry(D(-55)) @ Rz(D(-10)) @ Rx(D(10)), 1.35, 0.5, n=5, rise=0.3, droop=1.0, rib=B3)
    x.st(B3, (0.55, 5.5, 0.1), (0.62, 5.25, 0.25), 0.05, 0.05)
    for (p, r) in (((0.62, 5.02, 0.3), 0.24), ((0.85, 5.1, 0.12), 0.2)): coconut(x, R, p, r)
    if R.at(2): motes(x, (2.0, 6.0, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: coconut + opened treasure coconut
    to = twig(x, R, B, to=(1.35, 6.75, 0.05))
    x.tube(B, [to, (1.9, 6.88, 0.08), (2.38, 6.75, 0.1)], 0.07, 0.05)
    coconut(x, R, (1.35, 6.05, 0.1), 0.6, k=B)
    f = x.sub(Rx(D(25)), (2.38, 5.95, 0.15))                                         # opened treasure coconut
    lathe(f, B, (0, -0.45, 0), [(0.0, 0.0), (0.1, 0.3), (0.28, 0.46), (0.45, 0.5)], n=8)
    f.ring(B3, (0, 0.0, 0), 0.38, 0.5, 0.08, n=8)
    f.cyl(B4, (0, -0.02, 0), 0.4, 0.1, n=8)
    for i, (px, pz, yy) in enumerate(((0.0, 0.0, 0.08), (0.16, 0.1, 0.14), (-0.14, -0.08, 0.13), (0.05, -0.18, 0.2), (-0.05, 0.15, 0.22))):
        coin(f, B3, (px, yy, pz), 0.14, M=Rx(D(25 * (i % 3) - 20)) @ Rz(D(20 * (i % 2))))
    f.sub(Rx(D(10)), (0.05, 0.3, 0.0)).shard(GL if R.at(1) else B3, (0, -0.08, 0), (0, 0.18, 0), 0.08, n=6, tip=0.5, btip=0.4)
    x.st(B, (2.38, 6.75, 0.1), (2.38, 6.35, 0.1), 0.04, 0.04)
    x.st(B3, (1.75, 6.85, 0.08), (1.75, 5.25, 0.08), 0.035, 0.035)                     # doubloon on a cord
    coin(x, B3, (1.75, 5.1, 0.1), 0.18, M=Rx(D(85)))
    palm_frond(x, B2, (1.9, 6.88, 0.08), Ry(D(40)) @ Rx(D(15)), 0.7, 0.3, n=4, rise=0.15, droop=0.4)
    if R.at(2): motes(x, (1.9, 5.6, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of palm fronds + coconut + doubloon
    frond_mount(x, R, B3)
    for i, a in enumerate((58, 74, 90, 106, 122)):
        L = 2.0 if i == 2 else (1.75 if i in (1, 3) else 1.45)
        palm_frond(x, B if i % 2 == 0 else B2, (0, 4.95, -1.05 - 0.07 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, 0.55, n=6, rise=0.3,
                   droop=0.35, rib=GL if R.at(1) else B3)
    x.st(B3, (0.1, 4.9, -1.2), (0.25, 4.4, -1.3), 0.06, 0.06)
    coconut(x, R, (0.3, 4.05, -1.3), 0.38)
    x.st(B4, (-0.3, 4.9, -1.2), (-0.35, 4.0, -1.25), 0.035, 0.035)
    coin(x, B4, (-0.35, 3.85, -1.2), 0.18, M=Rx(D(90)))
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: rope vine with leaflets, coins and an anchor pod
    s = vine_root(x, R, B)
    q1 = [s, (1.4, 6.35, -1.2), (2.2, 6.75, -1.45), (2.9, 6.55, -1.55)]
    x.tube(B, q1, 0.09, 0.06)
    for i in range(6):                                                               # rope twist bands
        p = crv(q1, 6)[i]; x.bc(B3, tuple(p), 0.07)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.6, 5.0, -1.55)], 0.08, 0.05)
    palm_frond(x, B2, (1.4, 6.35, -1.2), Ry(D(-10)) @ Rz(D(40)) @ Rx(D(70)), 0.9, 0.38, n=4, rise=0.2, droop=0.3)
    palm_frond(x, B2, (2.6, 5.0, -1.55), Ry(D(-5)) @ Rz(D(-30)) @ Rx(D(70)), 0.85, 0.36, n=4, rise=0.2, droop=0.3)
    for p in ((1.8, 6.6, -1.35), (2.25, 5.0, -1.52)):
        x.st(B4, p, (p[0], p[1] - 0.35, p[2]), 0.03, 0.03); coin(x, B4, (p[0], p[1] - 0.5, p[2] + 0.02), 0.15, M=Rx(D(85)))
    a = x.sub(None, (2.9, 6.1, -1.55))                                               # anchor-shaped seed pod
    a.st(B3, (0, 0.42, 0), (0, -0.4, 0), 0.08, 0.08)
    a.sub(Rx(D(90))).ring(B3, (0, 0, -0.52), 0.05, 0.12, 0.06, n=8)
    a.st(B3, (-0.3, 0.2, 0), (0.3, 0.2, 0), 0.07, 0.07)
    for sg in (-1, 1): a.st(B3, (0, -0.42, 0), (sg * 0.32, -0.18, 0), 0.08, 0.08, up=(0, 0, 1)); a.shard(B3, (sg * 0.3, -0.2, 0), (sg * 0.36, -0.02, 0), 0.06, n=4)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: coconut with tricorne + ring of gold coins
    seed_base(x, R, DK)
    coconut(x, R, (0, -0.2, 0), 0.78, k=B)
    tricorne(x, R, (0, 0.45, 0), 0.82, felt=DK, trim=B4)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.25
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.26; coin(x, 'Ring1', (1.25 * math.cos(a), 1.25 * math.sin(a), 0), 0.19, M=Rx(D(90)))
