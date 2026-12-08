# SKIPPER - Overmind components (rank 15, T2 + strong glow), seed Exploit (rank 13, T2).
# Idea: water lily with ship-wheel pads. Plant first: a big white water lily (aqua-tipped petals, brass-yellow centre)
# floating on a lily pad that IS a ship's wheel - green notched pad inside a wooden rim, 8 spokes running out to turned
# handles. Leaves = notched lily pads with wooden spoke ribs and handle knobs, fruits = closed lily buds wearing
# red/white lifebuoy rings, frond = upright ship-wheel pad with reeds, vines = rope-twist runners with pads and buds.
# Pot = navy/white sailor-striped pot with a rope band and a lifebuoy. Differs from vinyl: wooden helm silhouette.
import math
from mathutils import Vector
from pbase import *

NAVY, WHITE, AQUA, WOOD, BRASS, PAD, PAD2, ROPE, RED = (0.12, 0.22, 0.50), (0.98, 0.97, 0.95), (0.36, 0.86, 0.95), \
    (0.62, 0.38, 0.20), (0.98, 0.76, 0.26), (0.26, 0.68, 0.36), (0.15, 0.46, 0.32), (0.90, 0.80, 0.58), (0.92, 0.16, 0.18)
THEME = {
    'name': 'skipper', 'tierup': (10, 2),
    'colors': {'Body': PAD, 'Body2': PAD2, 'Body3': WOOD, 'Body4': BRASS, 'Dark': NAVY, 'Ring1': WOOD, 'Ring2': BRASS},
    'slot_colors': {
        'legs': {'Body': NAVY, 'Body2': WHITE, 'Body3': ROPE, 'Body4': RED},
        'torso': {'Body': PAD, 'Body2': PAD2, 'Body3': ROPE, 'Body4': BRASS},
        'head': {'Body': PAD, 'Body2': WHITE, 'Body3': WOOD, 'Body4': AQUA},
        'shoulders': {'Body': PAD, 'Body2': WHITE, 'Body3': RED, 'Body4': AQUA},
        'wings': {'Body': PAD, 'Body2': PAD2, 'Body3': ROPE, 'Body4': WOOD},
        'core': {'Body': WHITE, 'Body2': AQUA, 'Body3': PAD, 'Body4': BRASS},
    },
}


def lilypad(f, k, r, th=0.08, n=14, notch=True):
    for i in range(n):
        if notch and i == n // 2: continue
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n; t = th * (1.0 + 0.15 * (i % 2))
        f.hull(k, [(rr * math.cos(a), dy, rr * math.sin(a)) for a in (a0, a1) for rr in (0.0, r) for dy in (-t / 2, t / 2)])


def wheel(x, R, c, M, r, pad=B, wood=B3, hub=B4, spokes=8, rim=True, rot=0.0, padr=0.82, glow=False):
    # ship-wheel lily pad around local +Y of frame (M, c): notched pad, wooden rim torus, spokes ending in turned handles
    f = x.sub(M, c)
    if pad: lilypad(f, pad, r * padr, th=0.06 + 0.03 * r)
    if rim: torus(f, wood, (0, 0.04, 0), r * 0.74, 0.05 + 0.04 * r, n=16, m=6)
    if glow: f.ring(GL, (0, 0.04, 0), r * 0.5, r * 0.56, 0.06 + 0.03 * r, n=16)
    for i in range(spokes):
        a = rot + 2 * math.pi * (i + 0.5) / spokes; d = Vector((math.cos(a), 0, math.sin(a)))
        f.st(wood, tuple(d * r * 0.16 + Vector((0, 0.05, 0))), tuple(d * r * 0.9 + Vector((0, 0.05, 0))), 0.04 + 0.04 * r, 0.04 + 0.03 * r, up=(0, 1, 0))
        g = f.sub(d.to_track_quat('Y', 'Z').to_matrix(), tuple(d * r * 0.88 + Vector((0, 0.05, 0))))
        lathe(g, wood, (0, 0, 0), [(0.0, 0.03 + 0.03 * r), (0.06 * r, 0.05 + 0.04 * r), (0.15 * r, 0.03 + 0.03 * r), (0.22 * r, 0.05 + 0.03 * r), (0.26 * r, 0.0)], n=6)
    f.cyl(hub, (0, 0.05, 0), 0.12 + 0.08 * r, 0.1 + 0.04 * r, n=8)
    return f


def lily(x, R, c, M, s=1.0):
    f = x.sub(M, c)
    petal_ring(f, (0, 0, 0), None, 10, 0.2 * s, 0.9 * s, 0.42 * s, kinds=(B2,), th=0.08, cup=0.55 * s, rot=0.1, tipk=B4)
    petal_ring(f, (0, 0.08, 0), None, 8, 0.14 * s, 0.62 * s, 0.36 * s, kinds=(B2,), th=0.07, cup=0.8 * s, rot=0.5, lift=0.05)
    puff(f, GL if R.at(2) else B4, (0, 0.24 * s, 0), 0.17 * s, ry=0.12 * s, n=8)
    for i in range(8):
        a = 2 * math.pi * i / 8; f.st(B4, (0.08 * s * math.cos(a), 0.2 * s, 0.08 * s * math.sin(a)), (0.26 * s * math.cos(a), 0.46 * s, 0.26 * s * math.sin(a)), 0.035)
    return f


def bud(x, R, c, M, s, k=B2, tip=B4, band=(B3, B2)):
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(0.0, 0.0), (0.1 * s, 0.2 * s), (0.35 * s, 0.3 * s), (0.65 * s, 0.24 * s), (0.9 * s, 0.1 * s), (1.0 * s, 0.0)], n=10, lobes=5, dent=0.12, kinds=(k, k))
    lathe(f, tip, (0, 0, 0), [(0.82 * s, 0.13 * s), (0.96 * s, 0.05 * s), (1.04 * s, 0.0)], n=8)
    torus(f, band[0], (0, 0.35 * s, 0), 0.31 * s, 0.07 * s, n=8, m=6, kinds=band)
    for i in range(3):
        a = 2 * math.pi * i / 3; f.shard(B, (0.1 * s * math.cos(a), 0.02, 0.1 * s * math.sin(a)), (0.26 * s * math.cos(a), 0.3 * s, 0.26 * s * math.sin(a)), 0.07 * s, n=4, tip=0.3)
    return f


def legs(x, R):                                   # POT: sailor-striped pot with rope band and a lifebuoy
    prof = [(0.0, 0.92, B), (0.4, 1.0, B2), (0.8, 1.06, B), (1.2, 1.12, B2), (1.6, 1.18, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.2, clumps=B3)
    q = []
    for i in range(25):
        a = -math.pi / 2 + 0.07 + (math.pi - 0.14) * i / 24; r = 1.29
        q.append((r * math.cos(a), 2.12 + 0.05 * math.sin(i * 1.6), r * math.sin(a)))
    x.chain(B3, q, 0.07, 0.07, step=0.08)
    g = x.sub(Ry(-D(40))).sub(Rz(D(-90)), (1.2, 1.55, 0))
    torus(g, B4, (0, 0, 0), 0.32, 0.1, n=8, m=6, kinds=(B4, B2))
    if R.at(2):
        for f in x.around(3, -60, 60): puff(f, GL, (1.04, 0.6, 0), 0.07, n=6)
    lilypad(x.sub(Ry(D(30)), (0.6, SOIL_Y + 0.04, 0.3)), B2, 0.3, th=0.05, n=10)


def torso(x, R):                                  # STEM: lily stem wrapped by a rope spiral, brass rings
    pts = [(0, 2.5, 0), (0.05, 3.7, 0.02), (-0.03, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B4)
    q = []
    for i in range(29):
        t = i / 28; a = t * 2 * math.pi * 1.6 + 2.2; r = 0.36 - 0.04 * t
        q.append((r * math.cos(a), 2.9 + 2.6 * t, r * math.sin(a)))
    x.chain(B3, q, 0.07, 0.07, step=0.1)
    x.ring(B4, (0, 2.95, 0), 0.32, 0.46, 0.12, n=8)
    for (a, y) in ((0.8, 3.6), (3.8, 4.6)):
        vleaf(x, B, -a, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.6, 0.3, rise=0.35, droop=0.2, th=0.06, n=4, r0=0.0)


def head(x, R):                                   # BLOOM: white water lily on a ship-wheel pad
    neck(x, R, B3)
    f = wheel(x, R, (0, 6.91, 0.05), Rx(D(22)), 1.86, glow=R.at(2), rot=0.0)
    lily(f, R, (0, 0.12, 0), None, 0.98)
    if R.at(2): motes(x, (0, 7.3, 0), 1.9, 14, (GL, B4, AC), seed=88, size=0.065, yr=0.7, shard=True)


def arms(x, R):                                   # LEAVES: notched lily pads with spoke ribs and handle knobs
    to = petiole(x, R, B, to=(0.85, 5.5, 0.05))
    x.tube(B, [to, (1.3, 5.55, 0.1), (1.62, 5.5, 0.12)], 0.08, 0.06)
    wheel(x, R, (1.72, 5.48, 0.08), Rz(D(-10)) @ Rx(D(22)), 1.0, rim=False, spokes=6, padr=0.86, glow=R.at(2))
    x.tube(B, [(0.5, 5.45, -0.05), (0.85, 5.85, -0.3), (1.0, 6.0, -0.4)], 0.06, 0.05)
    wheel(x, R, (1.05, 6.02, -0.45), Rz(D(-25)) @ Rx(D(-15)) @ Ry(D(40)), 0.68, rim=False, spokes=5, padr=0.86)
    if R.at(2): motes(x, (2.0, 5.9, 0.1), 0.6, 6, (GL, B4), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: closed lily buds wearing lifebuoy rings
    to = twig(x, R, B, to=(1.35, 6.4, 0.05))
    x.tube(B, [to, (1.95, 6.62, 0.08), (2.5, 6.42, 0.1)], 0.06, 0.045)
    for (p, s, a) in (((1.35, 6.4, 0.05), 0.95, 170), ((1.95, 6.62, 0.08), 0.8, 185), ((2.5, 6.42, 0.1), 0.9, 165)):
        bud(x, R, p, Rz(D(a)), s, band=(B3, B2))
        if R.at(2): puff(x, GL, (p[0] + 0.02, p[1] - 1.02 * s, p[2]), 0.05, n=6)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: upright ship-wheel pad with reeds
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((58, 1.55), (78, 1.85), (102, 1.85), (122, 1.55))):
        vleaf(x, (B, B2)[i % 2], 0, (0, 4.95, -1.55 - 0.07 * (i % 2)), L, 0.3, rise=0.0, droop=0.1, th=0.06, n=5, r0=0.1, tipk=B4,
              M=Rz(D(a)) @ Rx(D(90)))
    x.st(B3, (0, 4.95, -1.0), (0, 5.55, -1.3), 0.12)
    wheel(x, R, (0, 5.55, -1.32), Rx(D(-80)), 0.9, glow=R.at(2), rot=D(22.5))
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.1, -1.3), 0.65, 8, (GL, B4), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: rope-twist runners with pads and a bud
    s = vine_root(x, R, B)
    for (pts, end) in (([s, (1.4, 6.5, -1.2), (2.3, 6.95, -1.45)], (2.85, 6.85, -1.55)),
                       ([s, (1.3, 5.45, -1.3), (2.2, 5.0, -1.5)], (2.7, 5.1, -1.6))):
        P = list(pts) + [end]
        x.tube(B, P, 0.06, 0.045, seg=10)
        c = crv(P, 18)
        q = [tuple(Vector(p) + Vector((0, 0.06 * math.sin(i * 1.4), 0.06 * math.cos(i * 1.4)))) for i, p in enumerate(c)]
        x.chain(B3, q, 0.045, 0.04, step=0.09, kinds=(B3, B4))
    for (p, r, yw) in (((1.45, 6.6, -1.2), 0.45, 20), ((2.25, 5.1, -1.5), 0.4, -30)):
        wheel(x, R, p, Ry(D(yw)) @ Rx(D(15)), r, rim=False, spokes=5, padr=0.86)
    bud(x, R, (2.85, 6.9, -1.55), Rz(D(-20)), 0.6, k=B2 if False else B, tip=B4, band=(B3, B4))
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: lily bud seed inside a spinning helm wheel
    seed_base(x, R, DK)
    lathe(x, B3, (0, -0.55, 0), [(0.0, 0.0), (0.05, 0.6), (0.12, 0.62), (0.16, 0.0)], n=12)
    bud(x, R, (0, -0.42, 0), None, 1.5, k=B, tip=B2, band=(B4, B))
    if R.at(2): puff(x, GL, (0, 0.95, 0), 0.08, n=6)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    torus(x, 'Ring1', (0, 0, 0), 1.12, 0.07, M=Rx(D(90)), n=16, m=6, kinds=('Ring1',))
    for i in range(8):
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0))
        g = x.sub(d.to_track_quat('Y', 'Z').to_matrix(), tuple(d * 1.12))
        lathe(g, 'Ring2', (0, 0, 0), [(0.0, 0.06), (0.06, 0.09), (0.16, 0.06), (0.24, 0.09), (0.3, 0.0)], n=6)
