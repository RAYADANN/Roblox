# STORM - Exploit components (rank 13, T2), seed Zero-Day (T2 via THEME['tierup']).
# Idea: storm-cloud cotton plant. Plant first: a cotton plant (lobed leaves, pointed bracts cupping each boll) whose
# bolls are storm clouds - slate puffs underneath, white cotton tops - with yellow lightning bolts and glowing rain
# under them. Bloom = one big storm-cloud boll in a teal bract cup (hero), fruits = hanging raindrops, frond = cloud
# bank with a giant lightning bolt over a leaf fan, vines = rain-chain tendrils with drops and small cotton bolls.
import math
from mathutils import Vector
from pbase import *

SLATE, CLOUD, CLOUD2, COTTON, BOLT, RAIN, RAIN2, TEAL, TEAL2, INK = (0.30, 0.32, 0.50), (0.44, 0.46, 0.70), (0.64, 0.66, 0.90), \
    (0.95, 0.97, 1.0), (1.0, 0.86, 0.18), (0.30, 0.62, 1.0), (0.62, 0.84, 1.0), (0.12, 0.46, 0.50), (0.22, 0.62, 0.60), (0.12, 0.12, 0.22)
THEME = {
    'name': 'storm', 'tierup': (10, 2),
    'colors': {'Body': TEAL, 'Body2': COTTON, 'Body3': BOLT, 'Body4': RAIN, 'Dark': INK, 'Ring1': RAIN, 'Ring2': BOLT},
    'slot_colors': {
        'legs': {'Body': SLATE, 'Body2': CLOUD2, 'Body3': BOLT, 'Body4': RAIN},
        'torso': {'Body': TEAL, 'Body2': TEAL2, 'Body3': COTTON, 'Body4': CLOUD},
        'head': {'Body': CLOUD, 'Body2': COTTON, 'Body3': BOLT, 'Body4': TEAL},
        'shoulders': {'Body': TEAL, 'Body2': RAIN2, 'Body3': BOLT, 'Body4': RAIN},
        'reactor': {'Body': TEAL, 'Body2': COTTON, 'Body3': BOLT, 'Body4': CLOUD},
        'wings': {'Body': TEAL2, 'Body2': COTTON, 'Body3': BOLT, 'Body4': RAIN},
        'core': {'Body': CLOUD, 'Body2': COTTON, 'Body3': BOLT, 'Body4': TEAL},
    },
}


def bolt(x, k, top, L, w, M=None, th=0.08, n=4):
    # zig-zag lightning bolt hanging down from 'top' in the local XY plane (face +Z), ends in a point
    f = x.sub(M, top); pts = [(0, 0)]
    for i in range(1, n + 1):
        pts.append(((0.22 if i % 2 else -0.08) * L * (1 - 0.15 * i), -L * i / (n + 0.5)))
    pts.append((0.05 * L, -L))
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        ww = w * (1 - 0.55 * i / len(pts))
        if i == len(pts) - 2: f.taper(k, (a[0], a[1], 0), (b[0], b[1], 0), ww, 0.01, up=(0, 0, 1), t0=th, t1=th)
        else: f.st(k, (a[0], a[1], 0), (b[0], b[1], 0), ww, th + 0.01 * (i % 2), up=(0, 0, 1))


def cloud(x, c, s, k=B, top=B2, glow=True, R=None, n=10, ring=6):
    # storm-cloud boll: slate puffs below, white cotton puffs on top (puff colour bands)
    f = x.sub(None, c)
    puff(f, k, (0, 0.05 * s, 0), 0.66 * s, ry=0.62 * s, n=n + 2, kinds=(k, k, k, top, top, top))
    for i in range(ring):
        a = 2 * math.pi * i / ring + 0.3
        puff(f, k, (0.8 * s * math.cos(a), -0.18 * s + 0.06 * s * (i % 2), 0.8 * s * math.sin(a)), 0.5 * s, ry=0.44 * s, n=n, kinds=(k, k, k, top, top, top), rot=0.2 * i)
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.9
        puff(f, top, (0.45 * s * math.cos(a), 0.4 * s, 0.45 * s * math.sin(a)), 0.4 * s, ry=0.36 * s, n=n, rot=0.3 * i)
    return f


def drop(x, k, c, r, M=None, hi=None, n=10):
    # teardrop: round bottom, pointed top (lathe), optional highlight dot
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(-r, 0.0), (-0.8 * r, 0.6 * r), (-0.35 * r, 0.95 * r), (0.15 * r, 0.92 * r), (0.6 * r, 0.6 * r), (1.1 * r, 0.25 * r), (1.55 * r, 0.0)], n=n)
    if hi: f.bc(hi, (0.35 * r, 0.1 * r, 0.75 * r), 0.07 * r + 0.02)


def legs(x, R):                                   # POT: slate pot with a zig-zag lightning band + rain puddle soil
    prof = [(0.0, 0.92, B), (0.22, 1.06, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.45, clumps=B4)
    q = []
    for i in range(13):
        a = -math.pi / 2 + 0.05 + (math.pi - 0.1) * i / 12; y = 1.55 + (0.28 if i % 2 else -0.28); r = 1.2 + 0.01 * y + 0.06
        q.append((r * math.cos(a), y, r * math.sin(a)))
    for p0, p1 in zip(q[:-1], q[1:]): x.st(B3, p0, p1, 0.16, 0.08, up=(p0[0], 0, p0[2]))
    for i, f in enumerate(x.around(4, -70, 70)):
        drop(f, B4, (1.32, 0.95 + 0.18 * (i % 2), 0), 0.12, M=Ry(D(90)), n=6)
    for (px, pz, r) in ((0.55, 0.3, 0.2), (0.35, -0.5, 0.17), (0.85, -0.15, 0.14)):
        puff(x, B2, (px, SOIL_Y + 0.12, pz), r, ry=r * 0.8, n=8)


def torso(x, R):                                  # STEM: teal stem with little cotton bolls + bolt nodes
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.02), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B4)
    for (y, a) in ((3.4, 0.5), (4.3, 2.8), (5.15, 5.0)):
        c = (0.42 * math.cos(a), y, 0.42 * math.sin(a))
        for j in range(3):
            b = a + 2 * math.pi * j / 3
            vleaf(x, B2, -b, c, 0.28, 0.18, rise=0.25, droop=0.0, th=0.05, n=3, r0=0.0)
        puff(x, B3, (c[0], y + 0.14, c[2]), 0.17, n=8)
        puff(x, B3, (c[0] * 1.2, y + 0.1, c[2] * 1.2 + 0.05), 0.12, n=8)


def head(x, R):                                   # BLOOM: big storm-cloud boll in a teal bract cup, bolts, rain
    neck(x, R, B4)
    for i in range(5):
        a = 2 * math.pi * i / 5 + 0.3
        vleaf(x, B4, -a, (0.18 * math.cos(a), 6.3, 0.18 * math.sin(a)), 1.05, 0.62, rise=0.75, droop=0.15, th=0.09, n=5, r0=0.0, tipk=B4)
    cloud(x, (0, 7.38, 0), 1.06, n=9)
    for (px, pz, L, a) in ((-0.55, 0.62, 0.95, 8), (0.42, 0.7, 0.8, -12), (0.0, -0.75, 0.75, 5)):
        bolt(x, B3, (px, 7.0, pz), L, 0.22, M=Rz(D(a)))
    if R.at(2):
        for (px, pz) in ((-0.95, 0.15), (0.95, 0.1), (0.7, -0.5), (-0.6, -0.55), (0.0, 0.95)):
            for j in range(2): drop(x, GL, (px, 6.65 - 0.32 * j, pz), 0.07, n=5)
        motes(x, (0, 7.5, 0), 1.85, 10, (GL, B3), seed=76, size=0.06, yr=0.6, shard=True)


def arms(x, R):                                   # LEAVES: big lobed cotton leaf dripping rain + a small boll
    to = petiole(x, R, B, to=(0.85, 5.55, 0.05))
    lobed_leaf(x, B, to, Ry(D(-5)) @ Rz(D(-4)) @ Rx(D(55)), 1.55, 1.0, lobes=5, spread=120, th=0.1, rib=B4, seg=5, droop=0.35, kinds=(B, B))
    for (p, r) in (((2.5, 5.0, 0.15), 0.11), ((2.25, 4.7, 0.6), 0.09)):
        drop(x, GL if R.at(2) else B4, p, r, n=6)
    x.tube(B, [(0.5, 5.45, 0.0), (0.75, 5.95, -0.2), (0.95, 6.15, -0.3)], 0.05, 0.04)
    for j in range(3):
        b = 2 * math.pi * j / 3
        vleaf(x, B, -b, (0.95, 6.15, -0.3), 0.3, 0.2, rise=0.25, droop=0.0, th=0.05, n=3, r0=0.0)
    cloud(x, (0.95, 6.36, -0.3), 0.32, k='Dark', top=B2, n=6, ring=4)
    if R.at(2): motes(x, (2.0, 5.7, 0.2), 0.6, 6, (GL,), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: hanging glossy raindrops
    to = twig(x, R, B, to=(1.4, 6.35, 0.05))
    x.tube(B, [to, (1.95, 6.45, 0.08), (2.45, 6.25, 0.1)], 0.06, 0.045)
    for (p, L, r) in (((1.4, 6.35, 0.05), 0.3, 0.3), ((1.95, 6.45, 0.08), 0.55, 0.24), ((2.45, 6.25, 0.1), 0.3, 0.27)):
        b = hang(x, B, p, L)
        x.cyl(B, (b[0], b[1], b[2]), 0.08, 0.08, n=6)
        drop(x, B4, (b[0], b[1] - r * 1.6, b[2]), r, hi=B2)
        if R.at(2): x.bc(GL, (b[0], b[1] - r * 1.7, b[2] + r * 0.93), (0.05, 0.08, 0.02))
    if R.at(2): motes(x, (1.95, 5.6, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: leaf fan under a cloud bank + one giant lightning bolt
    frond_mount(x, R, B4)
    fan(x, B, (0, 4.95, -1.05), 5, 1.4, 0.5, 60, 120, z=0.0, rib=B4, th=0.08, dz=-0.09)
    for (px, py, r) in ((-0.55, 6.4, 0.42), (0.0, 6.55, 0.5), (0.55, 6.4, 0.42), (-0.28, 6.15, 0.34), (0.3, 6.18, 0.36)):
        puff(x, B4, (px, py, -1.55), r, ry=r * 0.85, n=10, kinds=(B4, B4, B4, B2, B2, B2))
    bolt(x, B3, (0.05, 6.1, -1.25), 2.7, 0.42, th=0.12, n=5)
    if R.at(2):
        bolt(x, GL, (0.05, 6.05, -1.17), 2.5, 0.16, th=0.03, n=5)
        motes(x, (0, 6.0, -1.3), 0.75, 8, (GL, B3), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: rain-chain tendrils with drops and small cotton bolls
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.45, -1.2), (2.2, 6.9, -1.4), (2.9, 6.8, -1.5)], 0.08, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.7, 5.1, -1.55)], 0.07, 0.05)
    for (p, n) in (((1.4, 6.45, -1.2), 2), ((2.2, 6.9, -1.4), 3), ((2.0, 5.0, -1.5), 2)):
        e = hang(x, B, p, 0.1)
        for j in range(n): drop(x, B4 if j % 2 else (GL if R.at(2) else B4), (e[0], e[1] - 0.2 - 0.3 * j, e[2]), 0.08, n=6)
        x.st(B, e, (e[0], e[1] - 0.3 * n, e[2]), 0.025, 0.025)
    for p in ((2.9, 6.8, -1.5), (2.7, 5.1, -1.55)):
        for j in range(3):
            b = 2 * math.pi * j / 3
            vleaf(x, B, -b, p, 0.26, 0.18, rise=0.25, droop=0.0, th=0.05, n=3, r0=0.0)
        cloud(x, (p[0], p[1] + 0.25, p[2]), 0.26, k='Dark', top=B2, n=6, ring=4)
    bolt(x, B3, (3.25, 7.6, -1.6), 0.7, 0.16, M=Rz(D(-10)))
    if R.at(2): motes(x, (2.2, 6.0, -1.25), 0.8, 6, (GL, B3), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: storm-cloud seed with a bolt + raindrop ring
    seed_base(x, R, DK)
    cloud(x, (0, 0.15, 0), 0.72, n=9)
    bolt(x, B3, (0.0, -0.25, 0.55), 0.9, 0.24, th=0.08)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL,), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.28
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0))
        drop(x, 'Ring1' if i % 2 else 'Ring2', tuple(d * 1.28 + Vector((0, 0, 0.05))), 0.09, n=6)
