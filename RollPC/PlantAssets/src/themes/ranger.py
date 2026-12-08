# RANGER - Exploit components (rank 13, T2), seed Zero-Day (T2 via THEME['tierup']).
# Idea: western saguaro with a cowboy-hat bloom. Plant first: ribbed saguaro column + saguaro arms (the LEAVES slot),
# prickly-pear pads with magenta tunas (fruits + frond), night-blooming cereus vine. The bloom is a big tan flower whose
# petal ring is a hat brim (sides curled up) around a furled lobed centre = hat crown, leather band, gold sheriff star,
# accent feather. Western props: red bandana on the stem, rope bands + sheriff stars on the clay pot, lasso loop vine.
import math
from mathutils import Vector
from pbase import *

SAG, SAG2, TAN, TAN2, LEA, RED, GOLD, CLAY, PINK, MAG, CREAM, INK = (0.28, 0.60, 0.32), (0.44, 0.76, 0.40), (0.92, 0.62, 0.30), \
    (0.74, 0.44, 0.20), (0.50, 0.29, 0.15), (0.88, 0.18, 0.20), (1.0, 0.78, 0.22), (0.86, 0.47, 0.30), (1.0, 0.56, 0.74), \
    (0.86, 0.16, 0.44), (1.0, 0.94, 0.80), (0.22, 0.13, 0.10)
THEME = {
    'name': 'ranger', 'tierup': (10, 2),
    'colors': {'Body': SAG, 'Body2': SAG2, 'Body3': RED, 'Body4': CREAM, 'Dark': INK, 'Ring1': LEA, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': CLAY, 'Body2': LEA, 'Body3': SAG, 'Body4': GOLD},
        'head': {'Body': TAN, 'Body2': TAN2, 'Body3': SAG, 'Body4': GOLD},
        'arms': {'Body': SAG, 'Body2': SAG2, 'Body3': PINK, 'Body4': CREAM},
        'shoulders': {'Body': SAG, 'Body2': SAG2, 'Body3': MAG, 'Body4': CREAM},
        'reactor': {'Body': SAG, 'Body2': SAG2, 'Body3': MAG, 'Body4': GOLD},
        'wings': {'Body': SAG2, 'Body2': LEA, 'Body3': CREAM, 'Body4': GOLD},
        'core': {'Body': SAG, 'Body2': SAG2, 'Body3': TAN, 'Body4': PINK},
    },
}


def along(d):
    return Vector((0, 1, 0)).rotation_difference(Vector(d).normalized()).to_matrix()


def limb(x, R, pts, r0, r1, kinds=(B, B2), spine=B4, lobes=8):
    # ribbed saguaro limb along a polyline: lathe segments with ribs + puff joints + areole spines on the rib crests
    P = [Vector(p) for p in pts]; N = len(P) - 1
    for i in range(N):
        a, b = P[i], P[i + 1]; d = b - a; r = r0 + (r1 - r0) * i / max(1, N - 1)
        lathe(x, kinds[0], tuple(a), [(0, r), (d.length, r)], n=8, M=along(d), lobes=lobes, dent=0.2, kinds=kinds, rot=0.2 * i)
        if i: puff(x, kinds[0], tuple(a), r * 1.02, n=8, kinds=(kinds[0],))
        M = along(d)
        for t in (0.35, 0.8):
            for j in range(0, lobes, 2):
                ang = 0.2 * i + 2 * math.pi * (j + 0.5) / lobes
                o = M @ Vector((math.cos(ang) * r * 1.02, d.length * t, math.sin(ang) * r * 1.02))
                q = a + o; nv = (M @ Vector((math.cos(ang), 0, math.sin(ang)))).normalized()
                x.shard(spine, tuple(q), tuple(q + nv * 0.13), 0.02, n=3, tip=0.6)
    lathe(x, kinds[0], tuple(P[-1]), [(0, r1), (r1 * 0.55, r1 * 0.8), (r1 * 0.85, 0.0)], n=8, M=along(P[-1] - P[-2]), lobes=lobes, dent=0.2, kinds=kinds)
    return P[-1] + along(P[-1] - P[-2]) @ Vector((0, r1 * 0.8, 0))


def cactus_flower(x, k, c, s, M=None, k2=GOLD, n=8):
    f = x.sub(M, c)
    petal_ring(f, (0, 0, 0), None, n, 0.05 * s, 0.38 * s, 0.2 * s, kinds=(k,), th=0.05, cup=0.18 * s, tipk=None)
    f.cyl(k2 if k2 in KINDS else B4, (0, 0.06, 0), 0.08 * s, 0.1, n=6)


def pad(x, k, c, w, h, th, M=None, k2=None):
    # prickly-pear pad: flat oval slab (face +Z) + a smaller raised slab on each side (pillowy, no coplanar faces)
    f = x.sub(M, c)
    def ov(sc, z0, z1, kk):
        f.hull(kk, [(w * sc * math.cos(2 * math.pi * i / 12), h * sc * math.sin(2 * math.pi * i / 12), z) for i in range(12) for z in (z0, z1)])
    ov(1.0, -th / 2, th / 2, k); ov(0.78, th / 2 - 0.01, th / 2 + 0.05, k2 or k); ov(0.78, -th / 2 - 0.05, -th / 2 + 0.01, k2 or k)
    return f


def tuna(x, k, c, s, M=None, top=B4):
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(0, 0.12 * s), (0.12 * s, 0.24 * s), (0.34 * s, 0.27 * s), (0.52 * s, 0.2 * s), (0.6 * s, 0.1 * s), (0.62 * s, 0.0)], n=10)
    f.cyl(top, (0, 0.6 * s, 0), 0.1 * s, 0.05, n=6)
    for i in range(5):
        a = 2 * math.pi * i / 5; f.bc(top, (0.27 * s * math.cos(a), 0.32 * s, 0.27 * s * math.sin(a)), 0.025)


def legs(x, R):                                   # POT: clay pot, rope bands, sheriff stars, little barrel cacti
    prof = [(0.0, 0.92, B), (0.22, 1.06, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=1.45, clumps=B4)
    for y0 in (0.55, 2.1):                                                           # twisted rope bands
        for i in range(11):
            a0 = -math.pi / 2 + math.pi * i / 11; a1 = a0 + math.pi / 11
            r = (1.08 if y0 < 1 else 1.27) + 0.05
            p0 = (r * math.cos(a0), y0 - 0.06, r * math.sin(a0)); p1 = (r * math.cos(a1), y0 + 0.06, r * math.sin(a1))
            x.st(B2, p0, p1, 0.1, 0.1)
    for (yaw, yy) in ((25, 1.3), (70, 1.3)):
        g = x.sub(Ry(-D(yaw))); g.star(B4, (1.22, yy, 0.0), 0.32, th=0.05, M=Ry(D(90)))
    for (px, pz, h) in ((0.5, 0.3, 0.24), (0.6, -0.45, 0.18)):
        lathe(x, B3, (px, SOIL_Y, pz), [(0, 0.16), (h * 0.7, 0.2), (h, 0.1), (h * 1.1, 0.0)], n=8, lobes=6, dent=0.2)
    cactus_flower(x, B4, (0.5, SOIL_Y + 0.27, 0.3), 0.4)


def torso(x, R):                                  # STEM: ribbed saguaro column + red bandana
    pts = [(0, 2.5, 0), (0, 4.0, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.3, kinds=(B,), n=8, collar=B2, veins=False)
    lathe(x, B, (0, 2.55, 0), [(0, 0.52), (1.6, 0.5), (3.1, 0.46)], n=8, lobes=10, dent=0.22, kinds=(B, B2))
    for j in range(10):
        a = 2 * math.pi * (j + 0.5) / 10
        for y in (2.95, 3.55, 4.15, 4.7):
            r = 0.52 - 0.02 * (y - 2.6); x.shard(B4, (r * math.cos(a), y, r * math.sin(a)), ((r + 0.15) * math.cos(a), y + 0.04, (r + 0.15) * math.sin(a)), 0.022, n=3, tip=0.6)
        if R.at(2) and j % 2 == 0: x.st(GL, (0.53 * math.cos(a), 2.8, 0.53 * math.sin(a)), (0.49 * math.cos(a), 4.9, 0.49 * math.sin(a)), 0.035, 0.035)
    x.cyl(B3, (0, 5.25, 0), 0.56, 0.34, n=10, r2=0.5)                                # bandana
    x.hull(B3, [(-0.32, 5.2, 0.48), (0.32, 5.2, 0.48), (0.0, 4.55, 0.62), (-0.3, 5.2, 0.58), (0.3, 5.2, 0.58), (0.0, 4.6, 0.7)])
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3; x.bc(B4, (0.57 * math.cos(a), 5.25, 0.57 * math.sin(a)), 0.04)
    x.cyl(B2, (0, 5.62, 0), 0.4, 0.3, n=8)


def head(x, R):                                   # BLOOM: cowboy-hat flower (brim petals: sides curl up, front/back dip)
    neck(x, R, B3)
    lathe(x, B3, (0, 6.22, 0), [(0, 0.3), (0.34, 0.5), (0.7, 0.8)], n=10, lobes=6, dent=0.2)   # green calyx
    n = 16; cs = [abs(math.cos(2 * math.pi * i / n)) for i in range(n)]
    for (lo, hi, cup, lift) in ((0.78, 1.1, 0.85, 0.04), (0.42, 0.78, 0.28, 0.02), (-0.1, 0.42, -0.42, 0.0)):
        petal_ring(x, (0, 6.98, 0), None, n, 0.55, 1.36, 0.86, kinds=(B,), th=0.16, cup=cup, tipk=B2, rib=B4, base=0.85, mid=0.55,
                   tip=0.5, lift=lift, skip=[i for i in range(n) if not (lo <= cs[i] < hi)])
    lathe(x, B, (0, 6.9, 0), [(0, 0.86), (0.4, 0.9), (0.85, 0.84), (1.1, 0.68), (1.26, 0.0)], n=12, lobes=6, dent=0.26, kinds=(B, B2), rot=D(90))
    x.ring(DK, (0, 7.2, 0), 0.86, 0.99, 0.22, n=12)                                  # hat band
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12; x.bc(B4, (0.99 * math.cos(a), 7.2, 0.99 * math.sin(a)), 0.04)
    x.star(B4, (0, 7.22, 1.02), 0.3, th=0.06)
    feather(x, AC, (0.78, 7.25, 0.4), (1.2, 8.12, -0.2), 0.3, quill=B4)
    for i in range(12):                                                              # stamens peeking under the crown
        a = 2 * math.pi * i / 12 + 0.3; x.shard(B4, (0.82 * math.cos(a), 6.98, 0.82 * math.sin(a)), (1.08 * math.cos(a), 7.22, 1.08 * math.sin(a)), 0.035, n=4, tip=0.5)
    if R.at(2):
        x.ring(GL, (0, 7.36, 0), 0.87, 0.95, 0.06, n=12)
        motes(x, (0, 7.6, 0), 1.85, 12, (GL, B4), seed=73, size=0.06, yr=0.5, shard=True)


def arms(x, R):                                   # LEAVES: saguaro arm (bends out, then up) with a pink flower
    to = petiole(x, R, B, to=(0.7, 5.3, 0.05))
    tip = limb(x, R, [(0.55, 5.32, 0.05), (1.25, 5.0, 0.1), (1.95, 4.98, 0.12), (2.35, 5.45, 0.12), (2.42, 6.05, 0.12)], 0.3, 0.27)
    cactus_flower(x, B3, tuple(tip), 0.9)
    tip2 = limb(x, R, [(1.5, 4.95, 0.12), (1.75, 4.35, 0.45), (2.0, 4.1, 0.6), (2.25, 4.45, 0.62)], 0.18, 0.16, lobes=6)
    cactus_flower(x, B3, tuple(tip2), 0.6)
    if R.at(2):
        x.bc(GL, (2.38, 5.8, 0.42), 0.05); x.bc(GL, (1.6, 5.3, 0.38), 0.05)
        motes(x, (2.4, 6.0, 0.1), 0.55, 6, (GL,), seed=6, size=0.05, yr=0.3, shard=True)


def shoulders(x, R):                              # FRUITS: prickly-pear pad crowned with magenta tunas
    to = twig(x, R, B, to=(1.25, 5.35, 0.05))
    pad(x, B, (1.75, 5.35, 0.05), 0.55, 0.42, 0.14, M=Rz(D(-15)), k2=B2)
    for (px, py, s, a) in ((1.35, 5.72, 0.62, 12), (1.85, 5.82, 0.7, -5), (2.3, 5.58, 0.6, -30)):
        tuna(x, B3, (px, py, 0.05), s, M=Rz(D(a)))
    for (px, py) in ((1.6, 5.25), (1.95, 5.15), (1.8, 5.5), (2.15, 5.35)):
        for sg in (-1, 1): x.shard(B4, (px, py, 0.05 + sg * 0.1), (px, py + 0.04, 0.05 + sg * 0.26), 0.018, n=3, tip=0.6)
    if R.at(2): motes(x, (1.85, 6.0, 0.05), 0.75, 6, (GL,), seed=8, size=0.05, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: fan of prickly-pear pads + tunas + big sheriff star
    frond_mount(x, R, B2)
    for i, (px, py, w, h, a) in enumerate(((-0.55, 5.6, 0.42, 0.62, 28), (0.55, 5.6, 0.42, 0.62, -28), (0.0, 6.15, 0.5, 0.72, 0),
                                           (-0.62, 6.55, 0.32, 0.44, 35), (0.62, 6.55, 0.32, 0.44, -35))):
        pad(x, B if i % 2 == 0 else B2, (px, py, -1.2 - 0.12 * (i % 2)), w, h, 0.14, M=Rz(D(a)), k2=B2 if i % 2 == 0 else B)
    for (px, py, a) in ((-0.32, 6.82, 15), (0.05, 6.92, 0), (0.42, 6.78, -15)):
        tuna(x, B3, (px, py - 0.2, -1.2), 0.42, M=Rz(D(a)))
    x.star(B4, (0, 5.05, -1.08), 0.42, th=0.06, M=Ry(D(180)))
    if R.at(2):
        x.bc(GL, (0, 5.05, -1.18), (0.1, 0.1, 0.03))
        motes(x, (0, 5.9, -1.3), 0.7, 8, (GL, B4), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: cereus vine with cream flowers + lasso loop
    s = vine_root(x, R, B)
    pts = [s, (1.3, 6.3, -1.2), (2.1, 6.7, -1.45), (2.8, 6.55, -1.55)]
    x.tube(B, pts, 0.08, 0.06)
    x.tube(B, [s, (1.2, 5.2, -1.25), (1.9, 4.6, -1.5), (2.5, 4.3, -1.6)], 0.07, 0.05)
    c = Vector((2.95, 5.6, -1.55)); r = 0.62
    q = [tuple(c + Vector((r * math.cos(2 * math.pi * i / 14) * 0.8, r * math.sin(2 * math.pi * i / 14), 0))) for i in range(15)]
    for a, b in zip(q[:-1], q[1:]): x.st(B2, a, b, 0.09, 0.09, up=(0, 0, 1))         # lasso loop
    x.tube(B2, [(2.8, 6.55, -1.55), (2.95, 6.3, -1.55), q[3]], 0.05, 0.05)
    for (p, sc) in (((2.1, 6.7, -1.45), 1.1), ((2.85, 6.6, -1.55), 1.0), ((1.9, 4.6, -1.5), 0.9), ((2.55, 4.3, -1.62), 0.8)):
        cactus_flower(x, B3, p, sc, M=Rx(D(-70)))
    for (p, a) in (((1.3, 6.3, -1.2), 30), ((1.2, 5.2, -1.25), -40)):
        vleaf(x, B, 0, p, 0.55, 0.22, rise=0.1, droop=0.15, th=0.08, n=4, r0=0.0, M=Rz(D(a)) @ Rx(D(80)))
    if R.at(2):
        for a, b in zip(q[:-1:2], q[1::2]): x.bc(GL, a, 0.05)
        motes(x, (2.4, 5.8, -1.25), 0.8, 7, (GL, B4), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: barrel-cactus seed in a little cowboy hat + lasso ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.55, 0), [(0, 0.55), (0.45, 0.82), (0.95, 0.75), (1.15, 0.45)], n=10, lobes=8, dent=0.18, kinds=(B, B2))
    petal_ring(x, (0, 0.62, 0), None, 10, 0.3, 0.62, 0.42, kinds=('Body3',), th=0.08, cup=0.3, tipk=None)
    lathe(x, 'Body3', (0, 0.6, 0), [(0, 0.38), (0.3, 0.4), (0.52, 0.3), (0.62, 0.0)], n=10, lobes=4, dent=0.2)
    x.ring(DK, (0, 0.72, 0), 0.38, 0.45, 0.1, n=10)
    x.star('Body4', (0, 0.72, 0.46), 0.14, th=0.04)
    for j in range(8):
        a = 2 * math.pi * (j + 0.5) / 8
        for y in (-0.25, 0.15):
            x.shard('Body4', (0.8 * math.cos(a), y, 0.8 * math.sin(a)), (0.98 * math.cos(a), y + 0.05, 0.98 * math.sin(a)), 0.03, n=3, tip=0.6)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL,), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(18):
        t0 = 2 * math.pi * i / 18; t1 = 2 * math.pi * (i + 1) / 18; r = 1.25
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0.03 * (i % 2)), (r * math.cos(t1), r * math.sin(t1), 0.03 * (i % 2)), 0.08, 0.08, up=(0, 0, 1))
    for i in range(5):
        a = 2 * math.pi * i / 5 + math.pi / 2; d = Vector((math.cos(a), math.sin(a), 0))
        x.star('Ring2', tuple(d * 1.25 + Vector((0, 0, 0.06))), 0.16, th=0.04)
