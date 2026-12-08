# GLACIER - Overflow components (rank 9, T1), seed Overflow (rank 9, T1).
# Idea: frost fern with ice-crystal leaves. Plant first: a fern (pinnate fronds, fiddlehead curls) whose leaflets are
# ice crystals. (Differs from frosty = snowy pine bonsai: here fern fronds + crystals, cyan/teal palette, no snow cones.)
# Pot = faceted ice-block pot with icicles and crystals in the soil, stem = teal fern stalk with frost rings and crystal
# clusters, bloom = big snowflake of six crystal fern fronds around an unfurling fiddlehead + crystal heart,
# leaves = pinnate frond with crystal leaflets, fruits = hanging hex ice crystals on curled fern hooks, frond = fan of
# crystal fronds, vines = fiddlehead curls with icicles. Seed = hex ice crystal seed with a spinning snowflake (Ring1).
import math
from mathutils import Vector
from pbase import *

ICE, ICE2, FROST, DEEP, FERN, FERN2 = (0.62, 0.90, 1.0), (0.36, 0.66, 0.98), (0.94, 0.98, 1.0), (0.22, 0.34, 0.78), (0.24, 0.60, 0.58), (0.46, 0.80, 0.74)
SOILC = (0.14, 0.17, 0.30)
THEME = {
    'name': 'glacier',
    'colors': {'Body': FERN, 'Body2': ICE, 'Body3': FROST, 'Body4': ICE2, 'Dark': SOILC, 'Ring1': ICE},
    'slot_colors': {
        'legs': {'Body': ICE2, 'Body2': FROST, 'Body3': ICE, 'Body4': DEEP},
        'head': {'Body': ICE, 'Body2': FERN, 'Body3': FROST, 'Body4': ICE2},
        'shoulders': {'Body': ICE, 'Body2': FERN, 'Body3': FROST, 'Body4': ICE2},
        'core': {'Body': ICE, 'Body2': ICE2, 'Body3': FROST, 'Body4': DEEP},
    },
}


def ice_frond(x, R, a, b, L, rib=B, leaf=(B2, B4), up=(0, 1, 0), n=6, r=0.07, tipk=B3):
    """pinnate frond a->b: midrib + n pairs of crystal leaflets (shards) angled forward, shrinking to the tip"""
    a = Vector(a); b = Vector(b); d = b - a; Ln = d.length; d.normalize(); nv = Vector(up).normalized()
    side = d.cross(nv).normalized()
    x.st(rib, tuple(a), tuple(b), 0.08, 0.08, up=tuple(nv))
    for i in range(n):
        t = (i + 0.5) / n; p = a + d * Ln * t; ll = L * (1.0 - 0.6 * t)
        for sg in (-1, 1):
            q = p + (side * sg * 0.8 + d * 0.6).normalized() * ll
            x.shard(leaf[(i + (sg > 0)) % len(leaf)], tuple(p), tuple(q), r * (1.0 - 0.4 * t) + 0.03, n=4, tip=0.4, rot=0.785)
    x.shard(tipk, tuple(b - d * 0.1), tuple(b + d * L * 0.5), r, n=4, tip=0.5, rot=0.785)


def fiddle(x, k, c, r0, turns, M=None, w0=0.12, w1=0.05, n=20, kinds=None):
    """fiddlehead spiral in the local XY plane of frame (M, c), starting at radius r0 below the centre"""
    f = x.sub(M, c); pts = []
    for i in range(n + 1):
        t = i / n; a = -math.pi / 2 + t * 2 * math.pi * turns; r = r0 * (1 - 0.8 * t)
        pts.append((r * math.cos(a), r * math.sin(a), 0))
    f.tube(k, pts, w0, w1, kinds=kinds)
    return f


def legs(x, R):                                   # POT: faceted ice-block pot + icicles + crystals
    prof = [(0.0, 0.92, B), (0.25, 1.06, B), (1.4, 1.26, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.3, rim_out=0.12, band=0.6, clumps=B3)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):                      # facet frost panels + icicles
        f.b(B3, 1.17, 1.22, 1.0, 1.9, -0.32, 0.32)
        f.b(B4, 1.2, 1.25, 1.15, 1.75, -0.22, 0.22)
        for j, (dz, L) in enumerate(((-0.3, 0.5), (0.0, 0.32), (0.28, 0.42))):
            f.shard(B3 if j % 2 else B2, (1.34, RIM_Y - 0.28, dz), (1.34, RIM_Y - 0.28 - L, dz), 0.07, n=4, tip=0.7)
    for (px, pz, h, k) in ((0.65, 0.45, 0.34, B2), (0.95, -0.15, 0.28, B3), (0.4, -0.7, 0.3, B2)):
        x.shard(k, (px, SOIL_Y - 0.05, pz), (px + 0.15, SOIL_Y + h, pz + 0.1), 0.11, n=6, tip=0.35)


def torso(x, R):                                  # STEM: teal fern stalk, frost rings, crystal clusters
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.04), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B, B4), n=8, collar=B3)
    for y in (3.4, 4.5, 5.4): x.ring(B3, (0, y, 0), 0.3, 0.44, 0.1, n=8)
    for (c, a) in (((0.3, 3.9, 0.2), 30), ((-0.3, 5.0, 0.1), 160)):
        for j in range(3):
            aa = D(a + 30 * (j - 1)); d = Vector((math.cos(aa), 0.9 - 0.3 * j, math.sin(aa))).normalized()
            x.shard(B2 if j != 1 else B3, c, tuple(Vector(c) + d * (0.55 - 0.1 * j)), 0.08, n=6, tip=0.4)
    fiddle(x, B, (0.42, 3.0, 0.35), 0.32, 1.3, M=Ry(D(-40)), w0=0.08, w1=0.05, n=14)


def head(x, R):                                   # BLOOM: big crystal flower, snowflake fern rays, fiddlehead, heart
    neck(x, R, B2)
    M = Rx(D(42)); c = Vector((0, 6.95, 0.1)); f = x.sub(M, c)
    f.cyl(B2, (0, -0.05, 0), 0.42, 0.3, n=6)
    petal_ring(x, c, M, 6, 0.2, 1.3, 0.78, kinds=(B,), th=0.12, cup=0.3, seg=3, mid=0.42, tip=0.06, tipk=B3, rib=B4,
               rot=math.pi / 2)
    petal_ring(x, c, M, 6, 0.15, 0.8, 0.5, kinds=(B3,), th=0.12, cup=0.45, seg=3, mid=0.4, tip=0.06, lift=0.1,
               rot=math.pi / 2 + math.pi / 6)
    for i in range(6):                                                              # snowflake fern rays between petals
        a = math.pi / 2 + math.pi / 6 + 2 * math.pi * i / 6; d = Vector((math.cos(a), 0.05, math.sin(a)))
        p0 = M @ (d * 0.9) + c; p1 = M @ (d * 1.5) + c
        ice_frond(x, R, tuple(p0), tuple(p1), 0.22, rib=B2, leaf=(B2, B4), up=tuple(M @ Vector((0, 1, 0))), n=3, r=0.06)
    for j in range(5):                                                              # crystal heart
        aa = 2 * math.pi * j / 5; d = Vector((0.32 * math.cos(aa), 1.0, 0.32 * math.sin(aa))).normalized()
        f.shard(B if j % 2 else B3, (0, 0.2, 0), tuple(d * (0.75 - 0.06 * j) + Vector((0, 0.1, 0))), 0.12, n=6, tip=0.35)
    f.shard(GL if R.at(1) else B4, (0, 0.2, 0), (0, 0.95, 0), 0.14, n=6, tip=0.35)
    fiddle(x, B2, (0.0, 7.4, -0.75), 0.45, 1.2, M=Ry(D(90)), w0=0.13, w1=0.06, n=16, kinds=(B2, B2, B4))
    if R.at(1): motes(x, (0, 7.5, 0.2), 1.6, 6, (GL,), seed=4, size=0.05, yr=0.4, shard=True)


def arms(x, R):                                   # LEAVES: pinnate frond with crystal leaflets
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    ice_frond(x, R, to, (2.7, 4.95, 0.5), 0.62, rib=B, leaf=(B, B2, B4), up=(-0.2, 1, 0.3), n=7, r=0.1)
    ice_frond(x, R, (0.8, 5.6, 0.0), (2.1, 6.45, -0.3), 0.42, rib=B, leaf=(B2, B), up=(0, 1, 0), n=5, r=0.09)
    ice_frond(x, R, (0.8, 5.5, 0.1), (1.9, 3.9, 0.75), 0.42, rib=B, leaf=(B, B4), up=(0.4, 0.4, 0.8), n=5, r=0.09)
    if R.at(1): x.bc(GL, (2.7, 4.95, 0.52), 0.06)


def shoulders(x, R):                              # FRUITS: hanging hex ice crystals on curled fern hooks
    to = twig(x, R, B2, to=(1.45, 6.6, 0.05))
    x.tube(B2, [to, (1.95, 6.78, 0.1), (2.45, 6.6, 0.12)], 0.07, 0.05)
    for (top, L, r) in (((1.45, 6.6, 0.05), 1.55, 0.34), ((2.45, 6.6, 0.12), 1.15, 0.27)):
        x.st(B2, top, (top[0], top[1] - 0.22, top[2]), 0.06, 0.06)
        b = Vector(top) - Vector((0, 0.22, 0))
        x.shard(B, tuple(b - Vector((0, L * 0.25, 0))), tuple(b), r * 0.8, n=6, tip=0.5, btip=0.0)
        x.shard(B, tuple(b - Vector((0, L * 0.25, 0))), tuple(b - Vector((0, L, 0))), r, n=6, tip=0.45)
        x.shard(B3, tuple(b - Vector((0.05, L * 0.3, r * 0.4))), tuple(b - Vector((-0.25, L * 0.62, -r * 0.9))), r * 0.4, n=4, tip=0.4)
        x.ring(B4, tuple(b - Vector((0, L * 0.25, 0))), r * 0.75, r * 1.05, 0.1, n=6)
        if R.at(1): x.shard(GL, tuple(b - Vector((0, L * 0.3, 0))), tuple(b - Vector((0, L * 0.75, 0))), r * 0.45, n=6, tip=0.4)
    fiddle(x, B2, (1.95, 6.8, 0.1), 0.18, 1.2, M=None, w0=0.06, w1=0.04, n=12)


def reactor(x, R):                                # FROND: fan of crystal fronds
    b = frond_mount(x, R, B3)
    for i in range(5):
        a = D(70 + 40 * i / 4); d = Vector((math.cos(a), math.sin(a), 0)); L = 2.15 if i == 2 else (1.95 if i in (1, 3) else 1.7)
        p0 = Vector((0, 4.6, -1.15 - 0.08 * (i % 2)))
        ice_frond(x, R, tuple(p0), tuple(p0 + d * L), 0.4, rib=B, leaf=(B2, B4) if i % 2 else (B, B2), up=(0, 0, -1), n=6, r=0.07)
    for p in ((0.35, 4.4, -1.3), (-0.35, 4.45, -1.3)): x.shard(B3, p, (p[0] * 1.6, p[1] + 0.7, p[2] - 0.2), 0.1, n=6)


def wings(x, R):                                  # VINES: fiddlehead curls with icicles
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.3, 6.2, -1.3), (2.1, 6.55, -1.6), (2.7, 6.4, -1.8)], 0.1, 0.07)
    fiddle(x, B, (2.95, 6.75, -1.8), 0.5, 1.4, M=Ry(D(-25)), w0=0.1, w1=0.05, n=18, kinds=(B, B, B2))
    x.tube(B, [s, (1.25, 5.3, -1.4), (1.9, 4.85, -1.65)], 0.09, 0.06)
    fiddle(x, B, (2.1, 4.95, -1.7), 0.34, 1.3, M=Ry(D(-30)) @ Rz(math.pi), w0=0.08, w1=0.04, n=14)
    for (p, L) in (((1.3, 6.18, -1.3), 0.6), ((1.7, 6.42, -1.45), 0.85), ((2.1, 6.52, -1.6), 0.5), ((2.45, 6.48, -1.7), 0.7)):
        x.shard(B2 if L > 0.55 else B3, p, (p[0], p[1] - L, p[2]), 0.08, n=4, tip=0.7)
    for i in range(3): x.shard(B4, (1.0 + 0.4 * i, 6.0 + 0.15 * i, -1.2 - 0.12 * i), (1.1 + 0.4 * i, 6.45 + 0.15 * i, -1.25 - 0.12 * i), 0.06, n=4, tip=0.5)
    if R.at(1):
        for p in ((1.7, 5.6, -1.45), (2.45, 5.85, -1.7)): x.shard(GL, p, (p[0], p[1] - 0.25, p[2]), 0.05, n=4, tip=0.5, btip=0.5)


def core(x, R):                                   # SEED: hex ice crystal + spinning snowflake (Ring1)
    seed_base(x, R, DK)
    x.shard(B, (0, -0.2, 0), (0, 1.35, 0), 0.62, n=6, tip=0.3)
    x.shard(B2, (0, -0.2, 0), (0, -0.85, 0), 0.62, n=6, tip=0.6)
    x.shard(B3, (0.3, 0.0, 0.3), (0.85, 0.9, 0.5), 0.22, n=6, tip=0.35)
    x.shard(B4, (-0.3, 0.0, 0.2), (-0.8, 0.7, 0.45), 0.2, n=6, tip=0.35)
    if R.at(1): x.b(GL, -0.1, 0.1, -0.3, 0.6, 0.5, 0.58)
    for i in range(6):                                                              # snowflake (Ring1, XY plane)
        a = math.pi / 2 + 2 * math.pi * i / 6; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        p0 = d * 0.95 + Vector((0, 0.15, 0)); p1 = d * 1.42 + Vector((0, 0.15, 0))
        x.st('Ring1', tuple(p0), tuple(p1), 0.1, 0.08, up=(0, 0, 1))
        for sg in (-1, 1): x.st('Ring1', tuple(p0.lerp(p1, 0.45)), tuple(p0.lerp(p1, 0.45) + (d + sd * sg) * 0.18), 0.06, 0.07, up=(0, 0, 1))
    for i in range(12):
        t0 = 2 * math.pi * i / 12; t1 = 2 * math.pi * (i + 1) / 12
        x.st('Ring1', (0.95 * math.cos(t0), 0.95 * math.sin(t0) + 0.15, 0), (0.95 * math.cos(t1), 0.95 * math.sin(t1) + 0.15, 0), 0.08, 0.07, up=(0, 0, 1))
