# MAGMA - Root components (rank 10 -> T2 via THEME['tierup']), seed Root (T2).
# Idea: lava cactus. Plant first: a RIBBED basalt cactus (lathe lobes = cactus ribs) split by glowing lava cracks,
# saguaro elbow arms, a volcano-crater bloom erupting lava, prickly-pear pads with egg-shaped lava fruits.
# (Differs from ember = red fire lily: here a dark rock cactus, orange lava, crater + eruption silhouette.)
# Pot = volcanic rock pot with lava drips over the rim and a lava-pool soil, stem = ribbed cactus column with lava
# cracks and spines, bloom = cactus dome crowned with jagged crater shards and a lava fountain, leaves = saguaro elbow
# arms, fruits = prickly-pear pad with egg lava fruits, frond = organ-pipe cactus columns with lava caps,
# vines = thorny basalt vines dripping lava. Seed = cracked volcanic rock with a flame topper and a spinning ring of
# rock chunks (Ring1).
import math
from mathutils import Vector
from pbase import *

CRIM, BASALT, LAVA, LAVAY, SPINE = (0.50, 0.09, 0.08), (0.20, 0.18, 0.19), (1.0, 0.40, 0.05), (1.0, 0.80, 0.18), (0.95, 0.86, 0.66)
THEME = {
    'name': 'magma', 'tierup': (10, 2),
    'colors': {'Body': CRIM, 'Body2': BASALT, 'Body3': LAVA, 'Body4': LAVAY, 'Dark': (0.10, 0.08, 0.08), 'Ring1': BASALT, 'Ring2': LAVA},
    'slot_colors': {
        'legs': {'Body': BASALT, 'Body2': (0.32, 0.28, 0.28), 'Body3': LAVA, 'Body4': LAVAY},
        'torso': {'Body': CRIM, 'Body2': BASALT, 'Body3': LAVA, 'Body4': SPINE},
        'arms': {'Body': CRIM, 'Body2': BASALT, 'Body3': LAVA, 'Body4': SPINE},
        'reactor': {'Body': CRIM, 'Body2': BASALT, 'Body3': LAVA, 'Body4': LAVAY},
    },
}
EGG = [(0.0, 0.0), (0.06, 0.2), (0.2, 0.3), (0.4, 0.31), (0.58, 0.26), (0.7, 0.16), (0.74, 0.0)]


def drip(x, k, top, L, w, tip=None):
    """stepped lava drip hanging from 'top' (boxes shrinking downwards + a round drop)"""
    t = Vector(top); n = 3
    for i in range(n):
        ww = w * (1 - 0.22 * i); y0 = t.y - L * (i + 1) / n; y1 = t.y - L * i / n + 0.02
        x.b(k, t.x - ww / 2, t.x + ww / 2, y0, y1, t.z - ww / 2, t.z + ww / 2)
    puff(x, tip or k, (t.x, t.y - L - w * 0.35, t.z), w * 0.62, w * 0.7, n=6)


def column(x, R, c, h, r, k=B, M=None, lobes=8, cap=True, crack=B3):
    """ribbed cactus column along local +Y of frame (M, c) with a rounded top"""
    prof = [(0.0, r * 0.92), (h * 0.5, r), (h - r * 0.6, r), (h - r * 0.2, r * 0.72), (h, r * 0.25)] if cap else [(0.0, r), (h, r)]
    f = lathe(x, k, c, prof, n=8, M=M, lobes=lobes, dent=0.24, kinds=(k,))
    return f


def spines(f, k, y0, y1, r, n=6, lobes=8, s=0.12):
    for i in range(lobes):
        a = 2 * math.pi * i / lobes
        for j in range(n):
            y = y0 + (y1 - y0) * (j + 0.5 * (i % 2)) / n; ca, sa = math.cos(a), math.sin(a)
            f.st(k, (r * ca, y, r * sa), ((r + s) * ca, y + s * 0.4, (r + s) * sa), 0.03, 0.03)


def legs(x, R):                                   # POT: volcanic rock pot, lava drips, lava-pool soil
    prof = [(0.0, 0.92, B), (0.3, 1.12, B2), (0.6, 1.08, B), (1.5, 1.32, B), (2.2, 1.26, B2), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=B3, n=8, rim_h=0.3, rim_out=0.1, band=0.45, clumps=B4)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):                     # lava drips over the rim
        drip(f, B3, (1.33, RIM_Y - 0.1, -0.2 + 0.3 * (i % 2)), 0.55 + 0.3 * (i % 2), 0.18, tip=B4)
        f.st(B3, (1.3, 1.6, 0.25), (1.34, 1.15, 0.05), 0.07, 0.05, up=(1, 0, 0))
        f.st(B4, (1.34, 1.15, 0.05), (1.3, 0.75, 0.2), 0.06, 0.05, up=(1, 0, 0))
    for (a, s) in ((-60, 0.2), (10, 0.26), (70, 0.18)):                              # rock chunks on the rim
        f = x.sub(Ry(-D(a))); f.shard(B2, (1.22, RIM_Y - 0.12, 0), (1.3, RIM_Y + s * 0.75, 0.05), s * 0.6, n=5, tip=0.5, rot=0.3)
    for (px, pz) in ((0.5, 0.4), (0.8, -0.35), (0.3, -0.7)): puff(x, B4, (px, SOIL_Y + 0.04, pz), 0.12, 0.07, n=6)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.42, RIM_Y - 0.15, 0), (0.04, 0.06, 0.07))


def torso(x, R):                                  # STEM: ribbed cactus column with lava cracks + spines
    stem(x, R, [(0, 2.5, 0), (0, 4.2, 0), (0, 5.95, 0)], 0.32, 0.3, kinds=(B,), n=8, collar=B2, veins=False)
    column(x, R, (0, 2.55, 0), 3.3, 0.52, lobes=8, cap=False)
    f = x.sub(None, (0, 0, 0))
    spines(f, B4, 2.9, 5.6, 0.52, n=5, lobes=8, s=0.12)
    for i in range(4):                                                              # zigzag lava cracks in rib grooves
        a = 2 * math.pi * (i + 0.5) / 8 * 2 + 0.2; q = []
        for j in range(6):
            y = 2.75 + 2.9 * j / 5; aa = a + (0.12 if j % 2 else -0.12); r = 0.47
            q.append((r * math.cos(aa), y, r * math.sin(aa)))
        for p0, p1 in zip(q[:-1], q[1:]): x.st(GL if (R.at(1) and i % 2 == 0) else B3, p0, p1, 0.08, 0.08)
    x.cyl(B2, (0, 5.88, 0), 0.5, 0.12, n=8)
    if R.at(2):
        for (a, y) in ((0.6, 3.7), (2.8, 4.6), (4.9, 5.3)): x.bc(GL, (0.55 * math.cos(a), y, 0.55 * math.sin(a)), 0.07)


def head(x, R):                                   # BLOOM: cactus dome + crater shard crown + lava fountain
    neck(x, R, B2)
    lathe(x, B, (0, 6.2, 0), [(0.0, 0.55), (0.3, 0.9), (0.7, 1.12), (1.0, 1.15), (1.2, 1.02)], n=8, lobes=10, dent=0.2, kinds=(B,))
    x.cyl(B3, (0, 7.38, 0), 0.98, 0.08, n=10)                                       # lava pool
    for i in range(10):                                                             # jagged crater shards
        a = 2 * math.pi * (i + 0.3) / 10; d = Vector((math.cos(a), 0, math.sin(a))); L = 0.62 + 0.25 * (i % 2)
        p0 = Vector((0, 7.25, 0)) + d * 0.95; p1 = p0 + d * L * 0.9 + Vector((0, L * 0.7 + 0.1 * (i % 3), 0))
        x.shard(B2 if i % 2 else B, tuple(p0), tuple(p1), 0.2, n=4, tip=0.45, rot=a)
        x.shard(B3, tuple(p1 - (p1 - p0) * 0.28), tuple(p1 + (p1 - p0) * 0.05), 0.08, n=4, tip=0.5, rot=a)
    puff(x, B3, (0, 7.55, 0), 0.5, 0.22, n=8)                                       # lava fountain
    puff(x, B4, (0.05, 7.78, 0.02), 0.32, 0.2, n=8)
    puff(x, B4, (-0.02, 8.0, 0.0), 0.15, 0.14, n=6)
    for (p, r) in (((0.55, 8.0, 0.3), 0.09), ((-0.6, 7.95, -0.2), 0.08), ((0.2, 8.1, -0.45), 0.07)): puff(x, B3, p, r, n=6)
    for i in range(10):                                                             # dome spines
        a = 2 * math.pi * i / 10; x.st(B4, (1.12 * math.cos(a), 6.95, 1.12 * math.sin(a)), (1.26 * math.cos(a), 7.0, 1.26 * math.sin(a)), 0.035, 0.035)
    if R.at(1):
        for i in range(5):
            a = 2 * math.pi * (i + 0.5) / 5; x.st(GL, (0.95 * math.cos(a), 6.5, 0.95 * math.sin(a)), (1.1 * math.cos(a), 7.15, 1.1 * math.sin(a)), 0.07, 0.07)
    if R.at(2): motes(x, (0, 7.7, 0), 1.6, 8, (GL, B3), seed=31, size=0.05, yr=0.4)


def arms(x, R):                                   # LEAVES: saguaro elbow arms (rising diagonally, then up)
    petiole(x, R, B, to=(0.6, 5.2, 0.0), r0=0.16, r1=0.16)
    column(x, R, (0.45, 5.12, 0.0), 1.0, 0.3, M=Rz(D(-58)), lobes=8, cap=False)
    puff(x, B, (1.32, 5.66, 0.0), 0.31, 0.3, n=8)
    f = column(x, R, (1.32, 5.62, 0.0), 0.68, 0.3, lobes=8)
    spines(f, B4, 0.15, 0.55, 0.3, n=3, lobes=8, s=0.1)
    column(x, R, (0.38, 4.25, 0.18), 1.75, 0.24, M=Rz(D(-72)), lobes=6, cap=False)
    puff(x, B, (2.05, 4.8, 0.18), 0.25, 0.25, n=8)
    f2 = column(x, R, (2.05, 4.78, 0.18), 0.9, 0.24, lobes=6)
    spines(f2, B4, 0.15, 0.7, 0.24, n=2, lobes=6, s=0.09)
    column(x, R, (0.3, 4.9, -0.25), 1.45, 0.2, M=Rz(D(-40)) @ Rx(D(-20)), lobes=6)
    for (c, r) in (((1.32, 6.28, 0.0), 0.2), ((2.05, 5.66, 0.18), 0.17)):          # lava flower buds on top
        petal_ring(x, c, None, 6, 0.06, r * 1.4, r * 0.8, kinds=(B3,), th=0.07, cup=r * 0.9, seg=2, tipk=B4)
    for (a, b) in (((1.32, 5.75, 0.3), (1.32, 6.15, 0.28)), ((0.7, 5.35, 0.29), (1.15, 5.62, 0.29)), ((2.05, 4.9, 0.42), (2.05, 5.5, 0.41)),
                   ((0.8, 4.4, 0.4), (1.7, 4.68, 0.4))):
        x.st(GL if R.at(1) else B3, a, b, 0.07, 0.04)
    if R.at(2): motes(x, (1.7, 5.9, 0.1), 0.55, 5, (GL, B3), seed=7, size=0.05, yr=0.4)


def shoulders(x, R):                              # FRUITS: prickly-pear pad with egg lava fruits
    to = twig(x, R, B2, to=(1.25, 5.85, 0.05))
    lathe(x, B, (1.75, 5.62, 0.0), [(-0.11, 0.42), (-0.05, 0.62), (0.05, 0.62), (0.11, 0.42)], n=10, M=Rx(D(90)) @ Rz(D(0)))
    x.st(B, (1.25, 5.85, 0.05), (1.45, 5.7, 0.0), 0.14, 0.14)
    for (c, s, rz) in (((1.45, 6.12, 0.0), 0.95, 15), ((1.9, 6.2, 0.0), 1.05, -5), ((2.3, 5.85, 0.0), 0.9, -40)):
        lathe(x, B3, c, [(y * s, r * s) for (y, r) in EGG], n=8, M=Rz(D(rz)), lobes=6, dent=0.12, kinds=(B3, B3))
        f = x.sub(Rz(D(rz)), c); f.cyl(B4, (0, 0.7 * s, 0), 0.14 * s, 0.06, n=6)
        f.cyl(B, (0, 0.03, 0), 0.12 * s, 0.08, n=6)
    for (px, py) in ((1.55, 5.45), (1.95, 5.75), (2.0, 5.3), (1.5, 5.85)):
        x.bc(GL if R.at(1) else B4, (px, py, 0.11), (0.04, 0.04, 0.03)); x.bc(B4, (px, py, -0.11), (0.04, 0.04, 0.03))
    if R.at(2): motes(x, (1.9, 6.3, 0.0), 0.6, 5, (GL, B3), seed=13, size=0.045, yr=0.35)


def reactor(x, R):                                # FROND: organ-pipe cactus columns with lava caps
    frond_mount(x, R, B2)
    x.b(B2, -0.95, 0.95, 3.55, 3.95, -1.6, -0.95)
    for (xx, h, r, z) in ((-0.78, 2.3, 0.22, -1.25), (-0.4, 2.95, 0.26, -1.45), (0.0, 3.3, 0.3, -1.3), (0.42, 2.7, 0.26, -1.5), (0.8, 1.9, 0.22, -1.28)):
        f = column(x, R, (xx, 3.6, z), h, r, k=B if xx != 0 else B, lobes=6)
        f.cyl(B3, (0, h - r * 0.25, 0), r * 0.45, 0.1, n=6)
        x.st(GL if R.at(1) else B3, (xx, 3.9, z + r * 0.98), (xx, 3.6 + h * 0.75, z + r * 0.95), 0.06, 0.04)
    if R.at(2): motes(x, (0, 6.4, -1.3), 0.7, 6, (GL, B3), seed=19, size=0.05, yr=0.45)


def wings(x, R):                                  # VINES: thorny basalt vines dripping lava
    s = vine_root(x, R, B2)
    for path, r0 in (([s, (1.4, 6.5, -1.25), (2.3, 7.05, -1.5), (3.2, 6.8, -1.6)], 0.1), ([s, (1.3, 5.3, -1.3), (2.1, 4.8, -1.5), (3.0, 4.9, -1.6)], 0.09)):
        x.tube(B2, path, r0, 0.05)
        c = crv(path, 8)
        for i in range(1, 8):
            p = c[i]; up = Vector((0, 1, 0)) if i % 2 else Vector((0, -1, 0))
            x.shard(B, tuple(p), tuple(p + up * 0.22 + Vector((0.08, 0, 0))), 0.06, n=4, tip=0.6)
    for (top, L) in (((2.3, 6.95, -1.5), 0.5), ((1.7, 5.0, -1.4), 0.4), ((2.75, 4.82, -1.58), 0.35), ((3.2, 6.72, -1.6), 0.3)):
        drip(x, B3, top, L, 0.12, tip=B4)
    petal_ring(x, (3.25, 6.85, -1.6), Rz(D(-60)), 6, 0.05, 0.3, 0.18, kinds=(B3,), th=0.06, cup=0.2, seg=2, tipk=B4)
    if R.at(1):
        for p in ((1.0, 6.1, -1.12), (2.6, 7.05, -1.55), (2.4, 4.8, -1.55)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 6, (GL, B3), seed=23, size=0.05, yr=0.9)


def core(x, R):                                   # SEED: cracked volcanic rock + flame topper + rock-chunk ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.8, 0), [(0.0, 0.3), (0.25, 0.68), (0.7, 0.85), (1.2, 0.8), (1.5, 0.55), (1.68, 0.2)], n=8, lobes=7, dent=0.18, kinds=(B, B2))
    for i in range(4):
        a = D(25 + 45 * i); q = [(0.55 * math.cos(a), 0.7, 0.55 * math.sin(a)), (0.86 * math.cos(a + 0.25), 0.05, 0.86 * math.sin(a + 0.25)), (0.66 * math.cos(a), -0.6, 0.66 * math.sin(a))]
        for p0, p1 in zip(q[:-1], q[1:]): x.st(B3 if i % 2 else B4, p0, p1, 0.09, 0.09)
    for i in range(3):                                                              # flame topper
        o = i - 1; x.blade(B3 if i != 1 else B4, (o * 0.12, 0.8, 0.02 * i), (o * 0.25, 1.5 - 0.25 * abs(o), 0.02 * i), 0.3, th=0.12, up=(0, 0, 1), mid=0.3, base=0.7)
    if R.at(1): x.b(GL, -0.15, 0.15, -0.2, 0.2, 0.8, 0.86)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3; p = Vector((1.2 * math.cos(a), 1.2 * math.sin(a), 0))
        x.shard('Ring1' if i % 2 else 'Ring2', tuple(p - Vector((0, 0, 0.14))), tuple(p + Vector((0, 0, 0.14))), 0.12, n=5, tip=0.4, btip=0.4, rot=a)
