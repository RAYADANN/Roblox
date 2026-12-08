# CACTUS - Fatal Error components (rank 16, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: saguaro cactus KING. Plant first: a blue-teal ribbed saguaro with cream spine tufts and hot-pink cactus flowers;
# the bloom is a huge ribbed globe cactus wearing a CROWN of golden points and pink flowers with a big crown flower on top.
# Leaves = ribbed saguaro elbow arm with a flowering tip, fruits = pink dragon-fruit (pitaya) with teal scales,
# frond = organ of ribbed columns with flower caps, vines = drooping rat-tail cactus with magenta flowers.
# Pot = terracotta throne pot with a gold crown rim and a royal purple velvet band with gems.
# Differs from ranger (green saguaro + cowboy hat, prickly pear) and magma (basalt + lava): blue-teal, crown, pitaya.
import math
from mathutils import Vector
from pbase import *

CACT, CACT2, SPINE, PINK, GOLD, TERRA, VELVET, MAG = (0.16, 0.58, 0.56), (0.09, 0.40, 0.44), (0.99, 0.93, 0.72), \
    (0.99, 0.32, 0.62), (1.0, 0.80, 0.22), (0.80, 0.42, 0.26), (0.46, 0.18, 0.62), (0.86, 0.12, 0.52)
THEME = {
    'name': 'cactus', 'tierup': (10, 2),
    'colors': {'Body': CACT, 'Body2': CACT2, 'Body3': SPINE, 'Body4': PINK, 'Dark': (0.20, 0.13, 0.12), 'Ring1': GOLD, 'Ring2': PINK},
    'slot_colors': {
        'legs': {'Body': TERRA, 'Body2': GOLD, 'Body3': VELVET, 'Body4': PINK},
        'head': {'Body': CACT, 'Body2': SPINE, 'Body3': PINK, 'Body4': GOLD},
        'shoulders': {'Body': PINK, 'Body2': CACT, 'Body3': SPINE, 'Body4': GOLD},
        'wings': {'Body': CACT, 'Body2': CACT2, 'Body3': SPINE, 'Body4': MAG},
        'core': {'Body': CACT, 'Body2': CACT2, 'Body3': SPINE, 'Body4': PINK},
    },
}


def tuft(x, k, c, d, L=0.22, n=2, seed=0):
    """spine tuft: n thin shards from c roughly along d"""
    d = Vector(d).normalized(); u = d.orthogonal().normalized(); v = d.cross(u)
    for i in range(n):
        a = 2 * math.pi * i / n + seed
        e = (d + (u * math.cos(a) + v * math.sin(a)) * 0.55).normalized()
        x.shard(k, tuple(Vector(c) - e * 0.03), tuple(Vector(c) + e * L), 0.025, n=3, tip=0.6)


def limb(x, pts, r, k=B, k2=B2, lobes=8, n=8, spk=B3, seed=0):
    """ribbed cactus limb along a curve: oriented lobed lathe segments + spine tufts"""
    c = crv(pts, n)
    for i in range(n):
        a, b = c[i], c[i + 1]; d = (b - a); L = d.length; d.normalize()
        M = d.to_track_quat('Y', 'Z').to_matrix()
        rr = r * (1.0 - 0.12 * i / n)
        lathe(x, k, tuple(a), [(-rr * 0.35, rr), (L + rr * 0.35, rr)], M=M, lobes=lobes, dent=0.2, kinds=(k, k2))
        if i % 2 == 0:
            s = d.orthogonal().normalized()
            for j in range(2):
                q = Matrix.Rotation(math.pi * j + seed + i, 3, d) @ s
                tuft(x, spk, tuple(a + d * L * 0.5 + q * rr * 0.95), q, 0.16, 3, seed=i)
    return c[-1]


def flower(x, R, c, M, s, k=B4, mid=None, glow=False):
    f = x.sub(M, c)
    petal_ring(f, (0, 0, 0), None, 8, 0.12 * s, 0.55 * s, 0.3 * s, kinds=(k,), th=0.06, cup=0.32 * s, rot=0.2, seg=2)
    petal_ring(f, (0, 0.05 * s, 0), None, 5, 0.08 * s, 0.36 * s, 0.26 * s, kinds=(k,), th=0.05, cup=0.4 * s, rot=0.6, lift=0.04 * s, seg=2)
    puff(f, GL if glow else (mid or B3), (0, 0.16 * s, 0), 0.12 * s, ry=0.08 * s, n=6)
    return f


def legs(x, R):                                   # POT: terracotta throne pot, gold crown rim, velvet band with gems
    prof = [(0.0, 0.95, B), (0.3, 1.1, B), (1.2, 1.26, B), (1.9, 1.26, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.18, clumps=B4)
    x.hring(B3, 1.15, 1.6, 1.15, 1.31, 12)
    for f in x.around(4, -70, 70): puff(f, B4, (1.32, 1.37, 0), 0.11, n=6)
    for f in x.around(6, -84, 84): f.blade(B2, (1.33, 2.1, 0), (1.36, 2.55, 0), 0.26, th=0.05, up=(1, 0, 0), mid=0.1, base=1.0)
    x.hring(B2, 2.0, 2.12, 1.22, 1.34, 12)
    for (px, pz, s) in ((0.6, 0.6, 0.2), (0.8, -0.45, 0.16)):                 # baby barrel cacti in the soil
        lathe(x, B4 if False else B3, (px, SOIL_Y, pz), [(0.0, s * 0.7), (s * 0.6, s), (s * 1.3, s * 0.6), (s * 1.6, 0.0)], n=6, lobes=6, dent=0.2)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.3, 1.37, 0), (0.04, 0.05, 0.05))


def torso(x, R):                                  # STEM: ribbed saguaro column with spine tufts
    pts = [(0, 2.5, 0), (0.0, 3.6, 0.0), (0.0, 4.8, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.5, 0.42, kinds=(B, B2), n=10, collar=B2, veins=False)
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10; ca, sa = math.cos(a), math.sin(a)
        x.st(B2 if i % 2 else B, (0.47 * ca, 2.7, 0.47 * sa), (0.41 * ca, 5.8, 0.41 * sa), 0.1, 0.1, up=(ca, 0, sa))
        for j in range(2):
            y = 3.4 + 1.2 * j + 0.5 * (i % 2); r = 0.52 - 0.06 * (y - 2.7) / 3.1
            tuft(x, B3, (r * ca, y, r * sa), (ca, 0.2, sa), 0.16, 3, seed=i)
    if R.at(2):
        q = [((0.5 - 0.05 * t) * math.cos(t * 7.5 + 0.4), 2.8 + 2.9 * t / 1.0, (0.5 - 0.05 * t) * math.sin(t * 7.5 + 0.4)) for t in [i / 18 for i in range(19)]]
        x.chain(GL, q, 0.04, 0.04, step=0.07)
    for a in (0.8, 2.9, 4.8): flower(x, R, (0.44 * math.cos(a), 5.55, 0.44 * math.sin(a)), Rz(D(-50)) if False else (Ry(-a) @ Rz(D(-55))), 0.55, k=B4 if False else B3)


def head(x, R):                                   # BLOOM: crowned globe cactus king
    neck(x, R, B2)
    lathe(x, B, (0, 6.95, 0), [(y * 0.8, q * 1.27) for (y, q) in SPHERE], n=10, lobes=10, dent=0.2, kinds=(B, B), fine=False)
    for j in range(10):                                                      # spine tufts on the rib crests
        a = 2 * math.pi * j / 10
        for (yy, q) in ((-0.35, 0.93), (0.25, 0.97), (0.62, 0.68)):
            if (j + int(yy * 10)) % 2: continue
            r = 1.27 * q; c = (r * math.cos(a), 6.95 + yy * 0.8, r * math.sin(a))
            tuft(x, B2, c, (math.cos(a), 0.4, math.sin(a)), 0.2, 3, seed=j)
    for i in range(7):                                                       # crown: gold points + pink flowers
        a = 2 * math.pi * (i + 0.5) / 7; ca, sa = math.cos(a), math.sin(a)
        x.blade(B4 if False else DK, (0.92 * ca, 7.42, 0.92 * sa), (0.92 * ca, 7.45, 0.92 * sa), 0.01, th=0.01) if False else None
        x.blade(B4, (1.0 * ca, 7.4, 1.0 * sa), (1.2 * ca, 8.02, 1.2 * sa), 0.42, th=0.08, up=(ca, 0, sa), mid=0.25, base=0.9)
        puff(x, GL if R.at(2) else B3, (1.2 * ca, 8.04, 1.2 * sa), 0.08, n=6)
    x.ring(B4, (0, 7.5, 0), 0.9, 1.16, 0.18, n=14)
    flower(x, R, (0, 7.66, 0), None, 0.95, k=B3, mid=B4, glow=R.at(2))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        flower(x, R, (1.15 * math.cos(a), 6.9, 1.15 * math.sin(a)), Ry(-a) @ Rz(D(-60)), 0.55, k=B3, mid=B4)
    if R.at(2): motes(x, (0, 7.3, 0), 1.95, 14, (GL, B4, AC), seed=16, size=0.065, yr=0.75, shard=True)


def arms(x, R):                                   # LEAVES: ribbed saguaro elbow arm with a flowering tip
    x.bc(B, (0.3, LEAF_ROOT[1], 0), (0.15, 0.2, 0.2))
    tip = limb(x, [(0.2, 5.2, 0.0), (0.9, 5.0, 0.05), (1.6, 4.85, 0.1), (2.15, 5.15, 0.1), (2.35, 5.8, 0.1), (2.35, 6.2, 0.1)], 0.33, n=9)
    flower(x, R, (2.35, 6.22, 0.1), None, 0.6, k=B4, glow=R.at(2))
    tip2 = limb(x, [(1.1, 4.95, 0.05), (1.3, 4.3, 0.25), (1.75, 3.95, 0.35), (2.0, 4.2, 0.4)], 0.18, n=5, seed=1)
    flower(x, R, (2.02, 4.28, 0.42), Rz(D(-40)), 0.4, k=B4)
    if R.at(2): motes(x, (2.0, 5.6, 0.1), 0.7, 6, (GL, B4), seed=6, size=0.05, yr=0.5, shard=True)


def pitaya(x, R, c, M, s):
    f = x.sub(M, c)
    lathe(f, B, (0, 0, 0), [(0.0, 0.0), (0.12 * s, 0.24 * s), (0.4 * s, 0.34 * s), (0.72 * s, 0.3 * s), (0.95 * s, 0.14 * s), (1.05 * s, 0.0)], n=10)
    for j in range(3):
        for i in range(5):
            a = 2 * math.pi * (i + 0.5 * j) / 5; y = (0.25 + 0.25 * j) * s; r = (0.33 - 0.03 * j) * s
            f.blade(B2, (r * math.cos(a), y, r * math.sin(a)), ((r + 0.12 * s) * math.cos(a), y + 0.26 * s, (r + 0.12 * s) * math.sin(a)),
                    0.16 * s, th=0.04, up=(math.cos(a), 0, math.sin(a)), mid=0.3, base=0.8)
    f.cyl(B2, (0, 1.05 * s, 0), 0.06 * s, 0.12 * s, n=6)
    return f


def shoulders(x, R):                              # FRUITS: pink dragon-fruits on teal pads
    to = twig(x, R, B2, to=(1.3, 6.35, 0.0))
    x.tube(B2, [to, (1.95, 6.5, 0.05), (2.5, 6.3, 0.05)], 0.07, 0.05)
    for (p, s) in (((1.3, 6.35, 0.0), 0.9), ((1.95, 6.5, 0.05), 0.75), ((2.5, 6.3, 0.05), 0.85)):
        bot = hang(x, B2, p, 0.12, 0.05)
        pitaya(x, R, bot, Rz(D(180)), s)
        if R.at(2): puff(x, GL, (bot[0], bot[1] - 1.05 * s - 0.04, bot[2]), 0.05, n=6)
    if R.at(2): motes(x, (1.9, 5.2, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: organ of ribbed columns with flower caps
    frond_mount(x, R, B2)
    for i, (xc, h, r) in enumerate(((-0.76, 1.7, 0.2), (-0.38, 2.4, 0.25), (0.0, 2.75, 0.3), (0.38, 2.4, 0.25), (0.76, 1.7, 0.2))):
        z = -1.35 - 0.08 * (i % 2); y0 = 3.95
        lathe(x, B, (xc, y0, z), [(0.0, r), (h - r, r), (h - r * 0.3, r * 0.7), (h, 0.0)], n=8, lobes=6, dent=0.22, kinds=(B, B2))
        for j in range(int(h / 0.6)):
            a = 2.2 + 2.1 * j
            tuft(x, B3, (xc + r * math.cos(a), y0 + 0.4 + 0.55 * j, z + r * math.sin(a)), (math.cos(a), 0.2, math.sin(a)), 0.14, 3, seed=j)
        flower(x, R, (xc, y0 + h - 0.06, z), None, 0.45 + 0.1 * (i == 2), glow=R.at(2) and i == 2)
    x.b(B2, -0.9, 0.9, 3.8, 4.02, -1.55, -1.2)
    if R.at(2): motes(x, (0, 6.4, -1.4), 0.8, 8, (GL, B4), seed=10, size=0.05, yr=0.5, shard=True)


def wings(x, R):                                  # VINES: drooping rat-tail cactus with magenta flowers
    s = vine_root(x, R, B)
    for k_, (pts) in enumerate(([s, (1.3, 6.7, -1.2), (2.2, 7.2, -1.4), (2.95, 6.8, -1.6), (3.3, 6.0, -1.7)],
                                [s, (1.2, 5.4, -1.3), (1.9, 4.6, -1.5), (2.3, 3.7, -1.6)])):
        c = crv(pts, 10)
        for i, p in enumerate(c):
            lathe(x, B if i % 2 else B2, tuple(p), [(-0.15, 0.0), (-0.1, 0.12), (0.1, 0.12), (0.15, 0.0)], n=6, lobes=0)
            if i % 3 == 1: tuft(x, B3, tuple(p + Vector((0, 0.1, 0))), (0, 1, 0.3), 0.14, 3, seed=i)
        for j in (5, 10):
            p = c[j]
            flower(x, R, (p.x, p.y + 0.08, p.z + 0.1), Rx(D(40)), 0.5, k=B4, glow=R.at(2) and j == 10)
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: crowned barrel-cactus seed in a spinning gold crown
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.1, 0), [(y * 0.7, q * 0.85) for (y, q) in SPHERE], n=10, lobes=10, dent=0.2, kinds=(B, B2))
    for j in range(10):
        a = 2 * math.pi * j / 10
        tuft(x, B3, (0.86 * math.cos(a), -0.1 + 0.15 * (j % 2), 0.86 * math.sin(a)), (math.cos(a), 0.3, math.sin(a)), 0.2, 3, seed=j)
    flower(x, R, (0, 0.52, 0), None, 0.9, k=B4, glow=R.at(2))
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    f = x.sub(Rx(D(90)))
    torus(f, 'Ring1', (0, 0, 0), 1.15, 0.07, n=16, m=6, kinds=('Ring1',))
    for i in range(8):
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0))
        x.blade('Ring1', tuple(d * 1.18), tuple(d * 1.48), 0.26, th=0.06, up=(0, 0, 1), mid=0.2, base=0.9)
        x.bc('Ring2', tuple(d * 1.15 + Vector((0, 0, 0.09))), 0.06)
