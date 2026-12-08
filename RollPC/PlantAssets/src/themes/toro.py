# TORO - Supercharged components (rank 5, T0), seed Rare (rank 2).
# Idea: bull-horn cactus. Pot = terracotta pot with a Spanish red band and gold diamonds, stem = ribbed column cactus
# with areoles and a red side flower, bloom = round barrel-cactus bull head with two big curved cream horns, cream muzzle,
# brass nose ring and a red flower on top, leaves = prickly-pear pads with curved horn spines, fruits = red prickly pears
# on a pad, frond = giant lyre of bull horns around a back pad, vines = chain of cholla segments with a red flower.
# Seed = little bull-head cactus with horns and a nose ring.
import math
from mathutils import Vector
from pbase import *

CACT, CACT2, HORN, RED = (0.30, 0.62, 0.30), (0.48, 0.76, 0.36), (0.97, 0.91, 0.76), (0.86, 0.13, 0.13)
TERRA, BRASS, INK = (0.82, 0.44, 0.24), (1.0, 0.76, 0.24), (0.20, 0.14, 0.10)
THEME = {
    'name': 'toro',
    'colors': {'Body': CACT, 'Body2': HORN, 'Body3': RED, 'Body4': CACT2, 'Dark': INK},
    'slot_colors': {
        'legs': {'Body': TERRA, 'Body2': RED, 'Body3': BRASS, 'Body4': CACT2},
        'head': {'Body': CACT, 'Body2': HORN, 'Body3': BRASS, 'Body4': RED},
        'shoulders': {'Body': RED, 'Body2': CACT, 'Body3': BRASS, 'Body4': HORN},
        'core': {'Body': CACT, 'Body2': HORN, 'Body3': BRASS, 'Body4': RED},
    },
}


def horn(x, pts, r0, r1, k=B2, tip=DK, tl=0.3):
    """curved stepped horn along pts (thick -> thin) with a dark tip"""
    x.tube(k, pts, r0, r1)
    a = Vector(pts[-2]); b = Vector(pts[-1]); d = (b - a).normalized()
    x.taper(tip, tuple(b - d * 0.05), tuple(b + d * tl), r1 * 2, 0.02)


def flower(x, c, s, petal, centre, up=40):
    for i in range(6):
        vleaf(x, petal, -D(60 * i), c, 0.38 * s, 0.26 * s, rise=0.3 * s, droop=0.05 * s, th=0.07, n=3, r0=0.06 * s, pitch=D(up))
    x.cyl(centre, (c[0], c[1] + 0.08 * s, c[2]), 0.12 * s, 0.14 * s, n=6)


def nose_ring(x, k, c, r, w=0.05):
    for i in range(8):
        t0 = 2 * math.pi * i / 8; t1 = 2 * math.pi * (i + 1) / 8
        x.st(k, (c[0] + r * math.cos(t0), c[1] + r * math.sin(t0), c[2]), (c[0] + r * math.cos(t1), c[1] + r * math.sin(t1), c[2]), w, w, up=(0, 0, 1))


def legs(x, R):                                   # POT: terracotta with a Spanish red band and gold diamonds
    prof = [(0.0, 1.0, B), (0.22, 1.08, B), (0.36, 1.0, B), (2.3, 1.28, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B, soil=DK, rim_h=0.28, rim_out=0.12, band=1.0, clumps=B4)
    x.hring(B3, 1.3, 1.38, 1.1, 1.2, 12, 1.21, 1.11)
    x.hring(B2, 1.38, 1.78, 1.12, 1.2, 12, 1.26, 1.17)
    x.hring(B3, 1.78, 1.86, 1.17, 1.26, 12, 1.27, 1.18)
    for f in x.around(5, -80, 80):
        f.sub(Rx(D(45)), (1.24, 1.58, 0)).bc(B3, (0, 0, 0), (0.04, 0.1, 0.1))
    x.ball(B4, (0.65, SOIL_Y + 0.1, -0.5), (0.22, 0.2, 0.22), n=8)                 # baby barrel cactus
    x.bc(B2, (0.65, SOIL_Y + 0.3, -0.5), (0.08, 0.03, 0.08))


def torso(x, R):                                  # STEM: ribbed column cactus
    pts = [(0, 2.5, 0), (0.03, 3.6, 0), (-0.02, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.56, 0.46, kinds=(B,), n=8, collar=B4, veins=False)
    for i in range(8):
        a = math.pi / 8 + 2 * math.pi * i / 8
        f = x.sub(Ry(-a))
        f.st(B4, (0.58, 2.8, 0), (0.49, 5.7, 0), 0.12, 0.12, up=(1, 0, 0))
        for j in range(3):
            y = 3.2 + 0.85 * j + 0.4 * (i % 2); r = 0.58 - 0.09 * (y - 2.8) / 2.9
            f.bc(B2, (r + 0.07, y, 0), 0.05)
            if j == 1: f.taper(B2, (r + 0.1, y, 0), (r + 0.3, y + 0.08, 0), 0.05, 0.01)
    flower(x, (0.38, 4.75, 0.38), 0.8, B3, B2)
    if R.at(1): vein(x, R, [(0, 2.8, 0.6), (0, 5.6, 0.5)], 1)


def head(x, R):                                   # BLOOM: barrel-cactus bull head with big horns
    neck(x, R, B)
    c = (0, 6.78, 0.0); rx, ry, rz = 0.95, 0.68, 0.88
    x.ball(B, c, (rx, ry, rz), n=10)
    for i in range(10):                                                            # ribs (not across the face)
        a = 2 * math.pi * i / 10 + math.pi / 10
        if math.sin(a) > 0.55: continue
        pts = []
        for fy in (-0.8, -0.4, 0.0, 0.4, 0.75):
            q = math.sqrt(1 - fy * fy) + 0.03
            pts.append((rx * q * math.cos(a), c[1] + fy * ry, c[2] + rz * q * math.sin(a)))
        x.tube(B, pts, 0.07, 0.05)
        x.bc(B2, pts[3], 0.045)
    x.ball(B2, (0, 6.55, 0.62), (0.5, 0.32, 0.3), n=8)                               # muzzle
    for s in (1, -1):
        x.b(DK, 0.16 * s - 0.05, 0.16 * s + 0.05, 6.55, 6.62, 0.86, 0.94)            # nostrils
        x.b(DK, 0.36 * s - 0.09, 0.36 * s + 0.09, 6.88, 7.0, 0.72, 0.84)             # eyes
        x.bc(B2, (0.32 * s, 6.97, 0.85), (0.03, 0.03, 0.015))
        x.b(DK, 0.36 * s - 0.13, 0.36 * s + 0.11, 7.06, 7.11, 0.68, 0.8)             # brows
        horn(x, [(0.72 * s, 7.08, 0.05), (1.22 * s, 7.2, 0.1), (1.62 * s, 7.42, 0.14), (1.78 * s, 7.85, 0.18)], 0.2, 0.08, tl=0.28)
    nose_ring(x, B3, (0, 6.38, 0.9), 0.17)
    flower(x, (0, 7.42, 0), 1.0, B4, B3)
    if R.at(1): x.ball(GL, (0, 7.52, 0), 0.08, n=6)


def arms(x, R):                                   # LEAVES: prickly-pear pads with curved horn spines
    to = petiole(x, R, B, to=(1.05, 5.42, 0.1))
    for (c, r, rz) in (((1.75, 5.25, 0.18), (0.62, 0.8, 0.16), -12), ((2.4, 6.0, 0.24), (0.42, 0.52, 0.13), -28),
                       ((2.35, 4.25, 0.16), (0.4, 0.5, 0.13), 25)):
        f = x.sub(Rz(D(rz)), c)
        f.ball(B, (0, 0, 0), r, n=10)
        for (u, v) in ((-0.45, -0.4), (0.0, -0.15), (0.45, -0.4), (-0.4, 0.25), (0.4, 0.25), (0.0, 0.55)):
            q = max(0.0, 1 - u * u - v * v)
            f.bc(B2, (u * r[0], v * r[1], r[2] * math.sqrt(q) + 0.01), (0.04, 0.04, 0.035))
    horn(x, [(1.32, 5.78, 0.2), (1.14, 6.05, 0.24), (1.2, 6.3, 0.28)], 0.07, 0.04, tl=0.14)
    horn(x, [(2.62, 3.95, 0.2), (2.86, 3.88, 0.24), (2.94, 4.08, 0.27)], 0.07, 0.04, tl=0.14)
    x.ball(B3, (2.5, 6.47, 0.3), (0.12, 0.1, 0.12), n=6)


def pear(x, b, s, k=B, dot=B3):
    c = (b[0], b[1] + 0.3 * s, b[2])
    x.ball(k, c, (0.2 * s, 0.32 * s, 0.2 * s), n=8)
    for i in range(4):
        a = D(30 + 90 * i)
        x.bc(dot, (c[0] + 0.19 * s * math.cos(a), c[1] + 0.05 * s * (i % 2), c[2] + 0.19 * s * math.sin(a)), 0.03 * s + 0.01)
    x.cyl(DK, (c[0], c[1] + 0.31 * s, c[2]), 0.09 * s, 0.05, n=6)


def shoulders(x, R):                              # FRUITS: red prickly pears on a little pad
    to = twig(x, R, B2, to=(1.3, 5.9, 0.3))
    f = x.sub(Rz(D(-14)), (1.85, 5.85, 0.4))
    f.ball(B2, (0, 0, 0), (0.62, 0.42, 0.13), n=10)
    for (u, v) in ((-0.3, -0.1), (0.25, 0.05), (0.0, -0.25)):
        f.bc(B4, (u, v, 0.12), 0.035)
    for (dx, sc) in ((-0.36, 0.9), (0.02, 1.05), (0.4, 0.85)):
        pear(x, f.P((dx, 0.34 - 0.12 * abs(dx), 0)), sc)


def reactor(x, R):                                # FROND: giant lyre of bull horns around a back pad
    b = frond_mount(x, R, B)
    x.ball(B, (0, 5.45, -1.22), (0.5, 0.85, 0.16), n=10)
    for (u, v) in ((-0.2, -0.4), (0.2, -0.4), (0.0, 0.0), (-0.2, 0.4), (0.2, 0.4)):
        x.bc(B2, (u, 5.45 + v, -1.05 + 0.04 * abs(v)), (0.04, 0.04, 0.035))
    for s in (1, -1):
        horn(x, [(0.3 * s, 4.75, -1.25), (0.7 * s, 5.1, -1.3), (0.82 * s, 5.8, -1.35), (0.72 * s, 6.45, -1.4), (0.5 * s, 6.8, -1.42)],
             0.2, 0.07, tl=0.18)
    flower(x, (0, 6.28, -1.22), 1.0, B3, B2)


def wings(x, R):                                  # VINES: chain of cholla segments with a red flower
    s = vine_root(x, R, B)
    for chain_, end in (([s, (1.25, 6.05, -1.3), (1.95, 6.45, -1.5), (2.6, 6.35, -1.65), (3.05, 5.9, -1.75)], True),
                        ([s, (1.2, 5.3, -1.45), (1.8, 4.85, -1.75), (2.4, 4.55, -1.95)], False)):
        for i, (a, b) in enumerate(zip(chain_[:-1], chain_[1:])):
            x.shard(B if i % 2 == 0 else B4, a, b, 0.17, n=8, tip=0.22, btip=0.22)
            m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.15, (a[2] + b[2]) / 2)
            x.taper(B2, m, (m[0] + 0.05, m[1] + 0.18, m[2] + 0.05), 0.05, 0.01)
        e = chain_[-1]
        if end: flower(x, (e[0], e[1] + 0.05, e[2]), 0.9, B3, B2)
        else: x.ball(B3, (e[0], e[1] + 0.12, e[2]), (0.1, 0.12, 0.1), n=6)


def core(x, R):                                   # SEED: little bull-head cactus
    x.ball(B, (0, -0.15, 0), (0.78, 0.82, 0.74), n=10)
    x.ball(B2, (0, -0.42, 0.52), (0.42, 0.28, 0.26), n=8)
    for s in (1, -1):
        x.b(DK, 0.13 * s - 0.04, 0.13 * s + 0.04, -0.42, -0.36, 0.72, 0.79)
        x.b(DK, 0.3 * s - 0.08, 0.3 * s + 0.08, 0.0, 0.12, 0.6, 0.72)
        x.bc(B2, (0.27 * s, 0.09, 0.725), (0.025, 0.025, 0.012))
        horn(x, [(0.55 * s, 0.3, 0.0), (0.95 * s, 0.4, 0.05), (1.18 * s, 0.7, 0.1), (1.2 * s, 1.02, 0.12)], 0.16, 0.07, tl=0.2)
    nose_ring(x, B3, (0, -0.6, 0.76), 0.14, w=0.045)
    flower(x, (0, 0.64, 0), 0.8, B4, B3)
