# RAINBOW - Fatal Error components (rank 16, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: rainbow prism flower. Plant first: a teal plant whose white PRISM-crystal flower stands in front of a big
# RAINBOW ARCH petal fan (red / yellow / blue bands + a glowing inner band at T2) ending in white cloud puffs.
# Leaves = rainbow ribbon leaves (three lengthwise colour stripes), fruits = hanging prism crystals that split light into
# three coloured rays, frond = rainbow arch with cloud feet, vines = tricolour ribbon tendrils with star flowers.
# Pot = white cloud pot with a rainbow stripe band and cloud puffs on the rim. Seed = prism crystal in a rainbow ring.
import math
from mathutils import Vector
from pbase import *

WHITE, RED, YEL, BLUE, TEAL, VIO = (0.98, 0.98, 1.0), (0.95, 0.20, 0.26), (1.0, 0.80, 0.12), (0.18, 0.52, 0.98), \
    (0.10, 0.50, 0.52), (0.58, 0.30, 0.92)
THEME = {
    'name': 'rainbow', 'tierup': (10, 2),
    'colors': {'Body': WHITE, 'Body2': RED, 'Body3': YEL, 'Body4': BLUE, 'Dark': (0.22, 0.18, 0.32), 'Ring1': RED, 'Ring2': BLUE},
    'slot_colors': {
        'torso': {'Body': TEAL, 'Body2': RED, 'Body3': YEL, 'Body4': BLUE},
        'arms': {'Body': TEAL, 'Body2': RED, 'Body3': YEL, 'Body4': BLUE},
        'wings': {'Body': TEAL, 'Body2': RED, 'Body3': YEL, 'Body4': VIO},
        'core': {'Body': WHITE, 'Body2': RED, 'Body3': YEL, 'Body4': VIO},
    },
}


def arch(x, c, rx, ry, bands, w, th=0.12, n=14, a0=0.0, a1=math.pi):
    """rainbow arch in the local XY plane of frame x at c: bands = kinds outer -> inner, w = band width"""
    for b, k in enumerate(bands):
        ro = 1.0 - b * w; ri = ro - w + 0.004; z = c[2] + 0.02 * (b % 2)
        for i in range(n):
            u = a0 + (a1 - a0) * i / n; v = a0 + (a1 - a0) * (i + 1) / n; pts = []
            for a in (u, v):
                for (r, dr) in ((ro, 0), (ri, 0)):
                    for dz in (-th / 2, th / 2):
                        pts.append((c[0] + (rx * r) * math.cos(a), c[1] + (ry * r) * math.sin(a), z + dz))
            x.hull(k, pts)


def cloud(x, k, c, s, n=8):
    for (dx, dy, r) in ((0.0, 0.0, 0.3), (0.28, -0.06, 0.22), (-0.28, -0.06, 0.22), (0.12, 0.16, 0.2), (-0.14, 0.14, 0.18)):
        puff(x, k, (c[0] + dx * s, c[1] + dy * s, c[2]), r * s, ry=r * s * 0.85, n=n)


def prism(x, R, c, M, s, k=B, rays=(B2, B3, B4), glow=True):
    """triangular prism crystal (3-sided shard) with light rays fanning out below"""
    f = x.sub(M, c)
    f.shard(k, (0, -0.6 * s, 0), (0, 0.6 * s, 0), 0.3 * s, n=3, tip=0.42, btip=0.42, rot=0.3)
    if glow and R.at(2): f.shard(GL, (0, -0.32 * s, 0), (0, 0.34 * s, 0), 0.14 * s, n=3, tip=0.3, btip=0.3, rot=0.3)
    for i, kk in enumerate(rays):
        a = D(-22 + 22 * i)
        f.st(kk, (0.0, -0.45 * s, 0.0), (math.sin(a) * 0.9 * s, -1.2 * s, 0.03 * i), 0.09 * s, 0.05)
    return f


def ribbon_leaf(x, base, M, L, W, kinds=(B2, B3, B4), rise=0.35, droop=0.9, n=6):
    f = x.sub(M, base)
    for j, k in enumerate(kinds):
        o = (j - 1) * W / 3
        sh = (lambda t, o=o: max(0.2, math.sin(math.pi * (0.12 + 0.85 * t))))
        vleaf(f.sub(None, (0, 0.015 * (j % 2), o)), k, 0, (0, 0, 0), L * (1.0 - 0.06 * abs(j - 1)), W / 3 + 0.02, rise=rise, droop=droop,
              th=0.08 + 0.02 * (j % 2), n=n, r0=0.05, shape=sh)
    return f


def legs(x, R):                                   # POT: cloud pot with rainbow stripes
    prof = [(0.0, 0.95, B), (0.35, 1.12, B), (1.2, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.2, clumps=B3)
    for i, k in enumerate((B2, B3, B4)):
        y = 1.0 + 0.24 * i
        x.hring(k, y, y + 0.24, 1.12, 1.24 + 0.02 * (i % 2) + 0.03 * y / 2.6, 12)
    for f in x.around(4, -76, 76):
        cloud(f, B, (1.08, 2.66, 0.0), 0.6, n=6)
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.3, 0.55, 0), (0.05, 0.08, 0.08))


def torso(x, R):                                  # STEM: teal stalk with a spiral tricolour ribbon
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B3, veins=False)
    for j, k in enumerate((B2, B3, B4)):
        q = []
        for i in range(25):
            t = i / 24; a = t * 2 * math.pi * 1.2 + j * 0.42; r = 0.37 - 0.05 * t
            q.append((r * math.cos(a), 2.75 + 2.9 * t + 0.0, r * math.sin(a)))
        x.chain(k, q, 0.06, 0.06, step=0.12)
    for (a, y) in ((0.8, 3.2), (3.6, 4.1)):
        ribbon_leaf(x, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), Ry(-a) @ Rz(D(20)), 0.58, 0.4, rise=0.3, droop=0.5, n=4)


def head(x, R):                                   # BLOOM: prism crystal flower before a rainbow arch fan
    neck(x, R, B3)
    bands = (B2, B3, B4) + ((GL,) if R.at(2) else ())
    arch(x, (0, 7.0, -0.45), 1.92, 1.15, bands, 0.13 if R.at(2) else 0.17, th=0.14, n=16)
    x.st(B3, (0, 6.2, -0.1), (0, 7.0, -0.42), 0.12, 0.12)
    for sd in (1, -1): cloud(x, B, (1.42 * sd, 7.28, -0.3), 0.95)
    petal_ring(x, (0, 6.45, 0.15), Rx(D(18)), 6, 0.25, 0.95, 0.55, kinds=(B,), th=0.08, cup=0.45, rot=0.0, tipk=B3 if False else None, seg=3)
    f = x.sub(Rx(D(18)), (0, 6.5, 0.15))
    for i in range(6):                                                       # crystal prism petals
        a = 2 * math.pi * (i + 0.5) / 6
        f.shard(B, (0.2 * math.cos(a), 0.05, 0.2 * math.sin(a)), (0.75 * math.cos(a), 0.95, 0.75 * math.sin(a)), 0.16, n=3, tip=0.3, rot=a)
    f.shard(GL if R.at(2) else B, (0, 0.0, 0), (0, 1.45, 0), 0.24, n=3, tip=0.35, rot=0.3)
    for i, k in enumerate((B2, B3, B4)):
        a = 2 * math.pi * i / 3 + 0.5
        f.shard(k, (0.12 * math.cos(a), 0.1, 0.12 * math.sin(a)), (0.45 * math.cos(a), 1.15, 0.45 * math.sin(a)), 0.1, n=3, tip=0.3)
    if R.at(2): motes(x, (0, 7.4, 0), 1.95, 16, (GL, B2, B3, B4), seed=51, size=0.065, yr=0.75, shard=True)


def arms(x, R):                                   # LEAVES: rainbow ribbon leaves
    to = petiole(x, R, B, to=(0.8, 5.55, 0.0))
    ribbon_leaf(x, to, Rz(D(5)) @ Rx(D(25)), 2.15, 0.95, rise=0.45, droop=1.2)
    ribbon_leaf(x, (0.55, 5.5, -0.05), Ry(D(40)) @ Rz(D(15)) @ Rx(D(-20)), 1.4, 0.65, kinds=(B4, B3, B2), rise=0.4, droop=0.9, n=5)
    if R.at(2): motes(x, (2.0, 5.5, 0.1), 0.7, 7, (GL, B3), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging prism crystals splitting light
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.95, 6.7, 0.05), (2.5, 6.5, 0.05)], 0.07, 0.05)
    for (p, s) in (((1.3, 6.55, 0.0), 0.75), ((1.95, 6.7, 0.05), 0.62), ((2.5, 6.5, 0.05), 0.7)):
        bot = hang(x, B4, p, 0.15, 0.045)
        prism(x, R, (bot[0], bot[1] - 0.55 * s, bot[2]), None, s)
    if R.at(2): motes(x, (1.9, 5.5, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: rainbow arch with cloud feet
    frond_mount(x, R, B)
    x.st(B, (0, 4.9, -0.95), (0, 4.95, -1.4), 0.2, 0.2)
    bands = (B2, B3, B4) + ((GL,) if R.at(2) else ())
    arch(x, (0, 4.35, -1.45), 1.0, 2.4, bands, 0.2 if R.at(2) else 0.26, th=0.16, n=16)
    for sd in (1, -1): cloud(x, B, (0.66 * sd, 4.25, -1.25), 0.85)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: tricolour ribbon tendrils with star flowers
    s = vine_root(x, R, B)
    for (pts, end) in (([s, (1.4, 6.6, -1.2), (2.4, 7.25, -1.45)], (3.25, 6.9, -1.6)),
                       ([s, (1.3, 5.3, -1.3), (2.2, 4.6, -1.5)], (2.95, 4.3, -1.6))):
        P = list(pts) + [end]
        c = crv(P, 14)
        for j, k in enumerate((B2, B3, B4)):
            q = [tuple(Vector(p) + Vector((0, 0.09 * (j - 1) * math.cos(i * 0.5), 0.09 * (j - 1) * math.sin(i * 0.5)))) for i, p in enumerate(c)]
            x.chain(k, q, 0.055, 0.045, step=0.11)
        for i in (5, 10):
            p = c[i]
            x.star(B3 if i == 5 else B4, (p.x, p.y + 0.22, p.z + 0.05), 0.26, th=0.1, n=5)
        x.star(GL if R.at(2) else B3, (end[0] + 0.1, end[1], end[2]), 0.3, th=0.12, n=5)
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.8, 8, (GL, B2, B4), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: prism crystal in a spinning rainbow ring
    seed_base(x, R, DK)
    x.shard(B, (0, -0.6, 0), (0, 1.05, 0), 0.6, n=3, tip=0.3, btip=0.15, rot=0.3)
    for i, k in enumerate((B2, B3, B4)):
        a = 2 * math.pi * i / 3 + 0.3 + math.pi / 3
        x.shard(k, (0.25 * math.cos(a), -0.45, 0.25 * math.sin(a)), (0.62 * math.cos(a), 0.55, 0.62 * math.sin(a)), 0.22, n=3, tip=0.35, btip=0.2)
    if R.at(2): x.shard(GL, (0, -0.3, 0), (0, 0.7, 0), 0.25, n=3, tip=0.3, btip=0.3, rot=0.3)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    for b, k in enumerate(('Ring1', 'Ring2')):
        torus(x, k, (0, 0, 0.03 * b), 1.24 - 0.13 * b, 0.07, M=Rx(D(90)), n=18, m=6)
