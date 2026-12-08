# VOLT - Zero-Day components (rank 11 -> T2 via THEME['tierup']), seed Zero-Day (T2).
# Idea: lightning plant (organic, not a machine). Plant first: a deep-blue stalk wound by a yellow corkscrew tendril,
# ZIGZAG bolt-shaped leaves, a plasma-puffball bloom (allium-like sphere shooting zigzag filaments with spark tips over a
# jagged starburst collar), and glowing ribbed lantern pods. Pot = navy pot with bolt decals and spark crystals,
# stem = stalk + corkscrew tendril, bloom = plasma puffball, leaves = bolt leaves + coil tendril, fruits = ribbed
# lantern pods with glowing tips, frond = sunburst fan of bolt leaves, vines = corkscrew coil vines ending in spark
# balls. Seed = blue seed with a bolt emblem, spark tuft and a spinning zigzag ring (Ring1).
import math
from mathutils import Vector
from pbase import *

NAVY, CYAN, CYAN2, YEL, VIOL, INK = (0.14, 0.18, 0.50), (0.14, 0.72, 0.95), (0.36, 0.86, 1.0), (1.0, 0.86, 0.12), (0.56, 0.30, 0.96), (0.06, 0.07, 0.15)
THEME = {
    'name': 'volt', 'tierup': (10, 2),
    'colors': {'Body': CYAN, 'Body2': NAVY, 'Body3': VIOL, 'Body4': YEL, 'Dark': INK, 'Ring1': YEL},
    'slot_colors': {
        'legs': {'Body': NAVY, 'Body2': CYAN, 'Body3': VIOL, 'Body4': YEL},
        'torso': {'Body': NAVY, 'Body2': (0.22, 0.28, 0.66), 'Body3': CYAN, 'Body4': YEL},
        'shoulders': {'Body': VIOL, 'Body2': CYAN2, 'Body3': NAVY, 'Body4': YEL},
        'core': {'Body': NAVY, 'Body2': CYAN, 'Body3': VIOL, 'Body4': YEL},
    },
}


def bolt(x, k, a, b, w, up=(0, 0, 1), n=4, amp=0.22, th=0.08, edge=None):
    """flat zigzag lightning leaf a -> b (face normal = up): alternating offsets, width tapering to a point"""
    A = Vector(a); Bv = Vector(b); d = Bv - A; L = d.length; d.normalize(); nv = Vector(up).normalized()
    side = d.cross(nv).normalized(); pts = []
    for i in range(n + 1):
        t = i / n; o = 0 if i in (0, n) else (amp * L * 0.3 * (1 if i % 2 else -1))
        pts.append(A + d * L * t + side * o)
    for i in range(n):
        w0 = w * (1 - i / n * 0.75); w1 = w * (1 - (i + 1) / n * 0.75) if i < n - 1 else 0.01
        x.taper(k, tuple(pts[i] - (pts[i + 1] - pts[i]) * 0.08), tuple(pts[i + 1]), w0, w1, up=tuple(side), t0=th + 0.01 * (i % 2), t1=th + 0.01 * (i % 2))
        if edge and i < n - 1: x.st(edge, tuple(pts[i] + nv * th * 0.5), tuple(pts[i + 1] + nv * th * 0.5), 0.05, 0.04, up=tuple(nv))
    return pts


def zig(x, k, a, b, w, n=4, amp=0.18, up=(0, 1, 0)):
    """thin zigzag spark line (filament)"""
    A = Vector(a); Bv = Vector(b); d = Bv - A; L = d.length; d.normalize()
    s1 = d.cross(Vector(up)).normalized() if abs(d.dot(Vector(up))) < 0.95 else d.cross(Vector((1, 0, 0))).normalized()
    pts = [A + d * L * i / n + s1 * (0 if i in (0, n) else amp * L * (1 if i % 2 else -1) * 0.3) for i in range(n + 1)]
    for p0, p1 in zip(pts[:-1], pts[1:]): x.st(k, tuple(p0), tuple(p1 + (p1 - p0) * 0.1), w, w)
    return pts[-1]


def helix(x, k, path, r, turns, rad=0.045, seg=None):
    """corkscrew tendril wound around a curve"""
    c = crv(path, 40); out = []
    for i, p in enumerate(c):
        j = min(i, len(c) - 2); d = (c[j + 1] - c[j]).normalized()
        s1 = d.cross(Vector((0, 0, 1))).normalized() if abs(d.z) < 0.9 else d.cross(Vector((1, 0, 0))).normalized(); s2 = d.cross(s1)
        a = 2 * math.pi * turns * i / (len(c) - 1); out.append(p + (s1 * math.cos(a) + s2 * math.sin(a)) * r)
    x.tube(k, [tuple(v) for v in out], rad, rad * 0.8, seg=seg or 40)


def legs(x, R):                                   # POT: navy pot, bolt decals, spark crystals
    prof = [(0.0, 0.85, B), (0.25, 0.95, B3), (0.4, 0.98, B), (1.6, 1.25, B), (2.56, 1.36, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.24, rim_out=0.1, band=0.33, clumps=B4)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):
        bolt(f, B4, (1.2, 2.3, -0.12), (1.12, 0.75, 0.1), 0.34, up=(1, 0, 0), n=3, amp=0.45, th=0.06)
    for (px, pz, h) in ((0.55, 0.45, 0.3), (0.9, -0.15, 0.22), (0.4, -0.65, 0.26)):
        x.shard(B4, (px, SOIL_Y - 0.05, pz), (px + 0.05, SOIL_Y + h, pz), 0.08, n=4, tip=0.4, rot=0.4)
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.47, RIM_Y - 0.12, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: deep-blue stalk + corkscrew tendril
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.03), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B2, B), n=8, collar=B4)
    helix(x, B4, pts[:-1] + [(0, 5.8, 0)], 0.42, 3.0, rad=0.06)
    for (y, a, k) in ((3.4, 0.4, B3), (4.6, 2.9, B3)):
        bolt(x, k, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), (0.95 * math.cos(a), y + 0.55, 0.95 * math.sin(a)), 0.3, up=(-math.sin(a), 0, math.cos(a)), n=3, th=0.07)
    if R.at(2):
        for (a, y) in ((1.6, 3.9), (4.0, 5.1)): x.bc(GL, (0.38 * math.cos(a), y, 0.38 * math.sin(a)), 0.07)


def head(x, R):                                   # BLOOM: plasma puffball over a jagged starburst collar
    neck(x, R, B2)
    x.cyl(B2, (0, 6.5, 0), 0.24, 0.5, n=8)
    petal_ring(x, (0, 6.92, 0.0), Rx(D(12)), 9, 0.25, 1.45, 0.42, kinds=(B, B3), th=0.09, cup=0.35, seg=3, mid=0.35, tip=0.05, tipk=B4)
    puff(x, B3, (0, 7.25, 0.05), 0.58, 0.52, n=10, kinds=(B3, B, B3, B3, B, B3))
    for i in range(14):                                                             # zigzag filaments with spark tips
        g = (i + 0.5) / 14; e = D(-8 + 70 * g); a = i * 2.4
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        p0 = Vector((0, 7.25, 0.05)) + d * 0.45; L = 1.1 if i % 2 else 0.9
        if d.y > 0.05: L = min(L, (8.0 - p0.y) / d.y)
        tip = Vector(zig(x, B4, tuple(p0), tuple(p0 + d * L), 0.06, n=3, amp=0.35))
        puff(x, GL if (R.at(1) and i % 3 == 0) else B4, tuple(tip), 0.1, n=6)
    if R.at(2): motes(x, (0, 7.4, 0.05), 1.75, 8, (GL, B4), seed=61, size=0.05, yr=0.5)


def arms(x, R):                                   # LEAVES: zigzag bolt leaves + coil tendril
    to = petiole(x, R, B2, to=(0.85, 5.55, 0.05))
    for (dv, L, w, k) in (((1.0, -0.15, 0.25), 2.2, 0.62, B), ((0.75, 0.55, 0.3), 1.5, 0.46, B3), ((0.8, -0.6, -0.3), 1.5, 0.46, B)):
        d = Vector(dv).normalized(); b = Vector(to) + d * L
        up = Vector((0, 1, 0)).cross(d).cross(d).normalized() * -1 + Vector((0, 0, 0.8))
        bolt(x, k, to, tuple(b), w, up=tuple(up.normalized()), n=4, amp=0.3, th=0.09, edge=B4)
    helix(x, B4, [to, (1.4, 6.0, -0.3), (1.9, 6.2, -0.5)], 0.1, 3.0, rad=0.035, seg=24)
    puff(x, B4, (1.95, 6.22, -0.5), 0.09, n=6)
    if R.at(1): x.bc(GL, (0.95, 5.62, 0.16), 0.07)
    if R.at(2): motes(x, (2.0, 5.7, 0.1), 0.5, 5, (GL, B4), seed=6, size=0.045, yr=0.3)


def shoulders(x, R):                              # FRUITS: ribbed lantern pods with glowing tips
    to = twig(x, R, B3, to=(1.4, 6.65, 0.05))
    x.tube(B3, [to, (1.95, 6.85, 0.08), (2.45, 6.68, 0.1)], 0.07, 0.05)
    POD = [(0.0, 0.0), (0.12, 0.18), (0.32, 0.34), (0.55, 0.4), (0.78, 0.34), (0.95, 0.18), (1.02, 0.06)]
    for (top, s, ks) in (((1.4, 6.65, 0.05), 1.15, (B, B2)), ((2.45, 6.68, 0.1), 0.85, (B2, B))):
        b = (top[0], top[1] - 0.1, top[2]); x.st(B3, top, b, 0.06, 0.06)
        c = (b[0], b[1] - 1.02 * s, b[2])
        lathe(x, B, c, [(y * s, r * s) for (y, r) in POD], n=10, lobes=5, dent=0.3, kinds=ks)
        x.cyl(B4, (b[0], b[1] - 0.03, b[2]), 0.12 * s, 0.07, n=5)
        puff(x, GL if R.at(1) else B4, (c[0], c[1] - 0.05, c[2]), 0.1 * s, n=6)
        zig(x, B4, (c[0] + 0.15 * s, c[1] + 0.35 * s, c[2] + 0.38 * s), (c[0] - 0.1 * s, c[1] + 0.75 * s, c[2] + 0.3 * s), 0.05, n=3, amp=0.5)
    if R.at(2): motes(x, (1.9, 5.7, 0.1), 0.65, 5, (GL, B4), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: sunburst fan of bolt leaves
    frond_mount(x, R, B2)
    for i in range(7):
        a = D(62 + 56 * i / 6); d = Vector((math.cos(a), math.sin(a), 0)); L = 2.0 if i % 2 == 0 else 1.55
        p0 = Vector((0, 4.85, -1.05 - 0.07 * (i % 2)))
        bolt(x, B4 if i % 2 else B, tuple(p0), tuple(p0 + d * L), 0.5 if i % 2 == 0 else 0.4, up=(0, 0, 1), n=4, amp=0.3, th=0.09,
             edge=B4 if i % 2 == 0 else None)
    puff(x, GL if R.at(1) else B4, (0, 4.85, -0.98), 0.16, 0.16, n=6)
    if R.at(2): motes(x, (0, 6.1, -1.3), 0.7, 6, (GL, B4), seed=9, size=0.05, yr=0.6)


def wings(x, R):                                  # VINES: corkscrew coil vines ending in spark balls
    s = vine_root(x, R, B2)
    p1 = [s, (1.4, 6.4, -1.25), (2.3, 6.85, -1.5), (3.1, 6.6, -1.6)]
    p2 = [s, (1.3, 5.3, -1.3), (2.1, 4.85, -1.5), (2.95, 4.95, -1.6)]
    x.tube(B2, p1, 0.07, 0.04); x.tube(B2, p2, 0.06, 0.04)
    helix(x, B, p1, 0.16, 6.0, rad=0.045, seg=48)
    helix(x, B, p2, 0.14, 5.0, rad=0.04, seg=40)
    for (c, r) in (((3.12, 6.6, -1.6), 0.2), ((2.97, 4.95, -1.6), 0.17)):
        puff(x, B4, c, r, n=8)
        for i in range(4):
            a = 2 * math.pi * i / 4 + 0.4; zig(x, B4, c, (c[0] + 0.4 * math.cos(a), c[1] + 0.4 * math.sin(a), c[2]), 0.04, n=3, amp=0.5)
    bolt(x, B3, (1.5, 6.45, -1.3), (2.1, 7.4, -1.4), 0.36, up=(0, 0, 1), n=3, th=0.07)
    bolt(x, B3, (1.6, 5.1, -1.4), (2.2, 4.2, -1.5), 0.32, up=(0, 0, 1), n=3, th=0.07)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.3, 6.85, -1.5)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.8, -1.4), 0.75, 6, (GL, B4), seed=23, size=0.045, yr=0.9)


def core(x, R):                                   # SEED: blue seed, bolt emblem, spark tuft, zigzag ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.82, 0), [(0.0, 0.25), (0.25, 0.62), (0.7, 0.82), (1.15, 0.78), (1.5, 0.55), (1.72, 0.15)], n=10, lobes=6, dent=0.12, kinds=(B, B2))
    bolt(x, B4, (-0.12, 0.62, 0.84), (0.1, -0.55, 0.84), 0.5, up=(0, 0, 1), n=3, amp=0.6, th=0.1)
    for i in range(5):
        a = D(50 + 20 * i); zig(x, B4, (0, 0.85, 0), (0.6 * math.cos(a), 0.85 + 0.6 * math.sin(a), 0.05 * i - 0.1), 0.05, n=3, amp=0.5)
    puff(x, GL if R.at(1) else B4, (0, 0.92, 0), 0.12, n=6)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 6, (GL,), seed=4, size=0.04, yr=0.7)
    pts = []
    for i in range(25):                                                             # zigzag ring (Ring1, XY plane)
        a = 2 * math.pi * i / 24; r = 1.2 + (0.1 if i % 2 else -0.1); pts.append((r * math.cos(a), r * math.sin(a), 0))
    for p0, p1 in zip(pts[:-1], pts[1:]): x.st('Ring1', p0, p1, 0.07, 0.07, up=(0, 0, 1))
