# MELON - Corrupted components (rank 22, T3 top tier), seed Corrupted (T3).
# Idea: GIANT MAGICAL WATERMELON VINE (plant first: a real watermelon vine - lobed leaves, yellow flowers, curly
# tendrils, striped melons - made giant: the bloom is a CROWN of watermelon wedges standing point-up). Pot = dark green
# melon-rind pot with pale zigzag stripes and a red flesh rim; stem = striped vine stalk with curly tendrils; bloom =
# crown of 7 wedges (red flesh, black seeds, pale + dark rind arc) around a yellow melon flower with a glow core,
# glowing seed sparks, orbit + inner halo (T3); leaves = deeply lobed melon leaves; fruits = hanging striped melons;
# frond = giant half-moon slice fan; vines = curly tendrils with flowers and a mini melon. Seed = black watermelon
# seed + spinning ring of mini wedges. Differs from slam (orange tree) / gourd (gourd vine): red wedge crown.
import math
from mathutils import Vector
from pbase import *

FLESH, RIND, PALE, YELLOW = (0.98, 0.27, 0.35), (0.10, 0.44, 0.20), (0.80, 0.95, 0.60), (1.0, 0.85, 0.20)
THEME = {
    'name': 'melon',
    'colors': {'Body': FLESH, 'Body2': RIND, 'Body3': PALE, 'Body4': YELLOW, 'Dark': (0.06, 0.05, 0.05),
               'Ring1': FLESH, 'Ring2': RIND},
    'slot_colors': {
        'legs': {'Body': RIND, 'Body2': FLESH, 'Body3': PALE, 'Body4': YELLOW},
        'torso': {'Body': RIND, 'Body2': PALE, 'Body3': FLESH, 'Body4': YELLOW},
        'arms': {'Body': RIND, 'Body2': PALE, 'Body3': FLESH, 'Body4': YELLOW},
        'shoulders': {'Body': RIND, 'Body2': PALE, 'Body3': FLESH, 'Body4': YELLOW},
        'wings': {'Body': RIND, 'Body2': PALE, 'Body3': FLESH, 'Body4': YELLOW},
        'core': {'Body': (0.10, 0.08, 0.08), 'Body2': PALE, 'Body3': FLESH, 'Body4': YELLOW},
    },
}


def wedge(f, H, w, th=0.16, flesh=B, pale=B3, rind=B2, seeds=DK, ns=5, glow=None):
    """watermelon wedge in frame f: point up at (0, H, 0), rind arc at the bottom (x -w..w), face +Z"""
    arc = lambda u, d: (u * w * (1 - d), -0.18 * w * (1 - u * u) + d * 0.5, 0)
    def layer(k, d0, d1, z):
        top = [arc(u, d1) for u in (-1, -0.5, 0, 0.5, 1)]; bot = [arc(u, d0) for u in (-1, -0.5, 0, 0.5, 1)]
        f.hull(k, [(p[0], p[1], dz * z) for p in top + bot for dz in (-1, 1)])
    layer(rind, 0.0, 0.12, th / 2)
    layer(pale, 0.12, 0.2, th / 2 * 0.96)
    f.hull(flesh, [(p[0], p[1], dz * th / 2 * 0.92) for p in [arc(u, 0.2) for u in (-1, -0.5, 0, 0.5, 1)] + [(0, H, 0)] for dz in (-1, 1)])
    for i in range(ns):
        t = 0.3 + 0.45 * (i // 2) / max(1, (ns - 1) // 2); s_ = (-1 if i % 2 else 1) * (0.32 if i < ns - 1 else 0.0)
        y = 0.1 + t * (H - 0.1); xx = s_ * w * (1 - t) * 1.2
        f.hull(glow if (glow and i == ns - 1) else seeds, [(xx + a * 0.035, y + b * 0.06, th / 2 * 0.92 + dz) for a in (-1, 1) for b in (-1, 1) for dz in (0.0, 0.03)])


def melon(x, c, r, ry, kinds=(B, B3), n=12):
    lathe(x, kinds[0], (c[0], c[1], c[2]), [(y * ry, q * r) for (y, q) in SPHERE], n=n, lobes=n // 2, dent=0.06, kinds=kinds)


def flower(x, c, M, s, R):
    petal_ring(x, c, M, 5, 0.06 * s, 0.38 * s, 0.26 * s, kinds=(B4,), th=0.05, cup=0.12 * s, rot=0.3, seg=2)
    f = x.sub(M, c); f.ball(GL if R.at(2) else B2, (0, 0.04, 0), 0.08 * s, n=6)


def legs(x, R):                                   # POT: rind pot + pale zigzag stripes + flesh rim
    prof = [(0.0, 1.0, B), (0.35, 1.18, B), (1.5, 1.26, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.1, band=0.38, clumps=B4)
    x.hring(B3, RIM_Y - 0.32, RIM_Y - 0.26, 1.27, 1.34, 12)
    for f in x.around(6, -84, 84):                                           # zigzag stripes
        pts = [(1.2 + 0.03 * (i % 2), 0.65 + 0.3 * i, 0.08 * (1 if i % 2 else -1)) for i in range(7)]
        for a, b in zip(pts[:-1], pts[1:]): f.st(B3, a, (b[0], b[1] + 0.03, b[2]), 0.1, 0.05, up=(1, 0, 0))
    for f in x.around(4, -70, 70): f.bc(DK, (1.41, 2.68, 0), (0.035, 0.05, 0.03))   # seed dots on the flesh rim


def torso(x, R):                                  # STEM: striped vine stalk + curly tendrils + flower
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B2), n=8, collar=B3)
    for (sd, y) in ((1, 3.6), (-1, 4.6)):
        q = [(0.32 * sd + 0.04 * i * sd + 0.1 * math.cos(i * 1.2) * sd, y + 0.05 * i, 0.1 * math.sin(i * 1.2) + 0.1) for i in range(10)]
        x.chain(B2, q, 0.04, 0.03, step=0.05)
    x.st(B, (0.25, 5.1, 0.1), (0.45, 5.3, 0.25), 0.06, 0.06)
    flower(x, (0.48, 5.33, 0.28), Rx(D(50)), 0.8, R)


def head(x, R):                                   # BLOOM: crown of watermelon wedges + melon flower
    neck(x, R, B2)
    melon(x, (0, 6.62, 0), 0.62, 0.42, kinds=(B2, B3), n=12)                 # half-melon base cup
    x.cyl(B, (0, 7.02, 0), 0.58, 0.06, n=12)
    for i in range(8):
        a = 2 * math.pi * i / 8 + D(90); r = 0.82
        f = x.sub(Ry(-a + D(90)) @ Rx(D(-24)), (r * math.cos(a), 6.98, r * math.sin(a)))
        wedge(f, 1.3, 0.6, th=0.18, glow=GL if R.at(2) else None)
    for i in range(5):                                                       # inner wedge ring (layered crown)
        a = 2 * math.pi * i / 5 + D(126); r = 0.36
        f = x.sub(Ry(-a + D(90)) @ Rx(D(-8)), (r * math.cos(a), 7.02, r * math.sin(a)))
        wedge(f, 0.78, 0.3, th=0.12, ns=3)
    flower(x, (0, 7.12, 0), None, 1.4, R)
    puff(x, GL, (0, 7.3, 0), 0.14, n=6)
    if R.at(3):
        orbit(x, (0, 7.45, 0), 1.9, 10, M=Rx(D(12)), kinds=(GL, B, AC), size=0.08, shard=True)
        orbit(x, (0, 8.05, 0), 0.62, 6, kinds=(GL, AC), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: deeply lobed melon leaf
    petiole(x, R, B, to=(0.7, 5.5, 0.1))
    lobed_leaf(x, B, (0.7, 5.5, 0.1), Rz(D(-12)) @ Rx(D(-30)), 1.8, 0.5, lobes=5, spread=120, th=0.08, rib=B2, droop=0.5)
    if R.at(2): x.st(GL, (0.75, 5.55, 0.15), (2.1, 5.15, 0.0), 0.04, 0.03)
    q = [(1.0 + 0.08 * i, 5.2 - 0.04 * i + 0.08 * math.cos(i * 1.3), 0.35 + 0.08 * math.sin(i * 1.3)) for i in range(10)]
    x.chain(B2, q, 0.035, 0.03, step=0.05)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging striped melons
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.44), ((2.4, 6.55, 0.05), 0.36)):
        b = hang(x, B, p, 0.1, 0.04)
        melon(x, (b[0], b[1] - r * 0.95, b[2]), r, r * 0.92, kinds=(B, B2), n=12)
        x.cyl(B, (b[0], b[1] - 0.02, b[2]), 0.06, 0.08, n=6)
        if R.at(2): x.st(GL, (b[0] - r * 0.25, b[1] - r * 0.6, b[2] + r * 0.9), (b[0] + r * 0.25, b[1] - r * 1.1, b[2] + r * 0.88), 0.04, 0.03, up=(0, 0, 1))
    flower(x, (1.9, 6.7, 0.1), Rx(D(60)), 0.7, R)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: giant half-moon slice fan
    frond_mount(x, R, B2)
    c = (0, 4.75, -1.3)
    x.tube(B2, [(0, 4.85, -0.95), c], 0.1, 0.1)
    f = x.sub(Rz(D(180)), (0, 4.65, -1.3))                                   # slice: rind arc at the top
    W = 1.0
    arc = lambda a, rr: (rr * math.cos(a) * 1.0, -rr * math.sin(a) * 2.2 * 0.95, 0)
    angs = [math.pi * i / 10 for i in range(11)]
    for (k, r0, r1, dz) in ((B2, 0.88, 1.0, 0.07), (B3, 0.8, 0.88, 0.075), (B, 0.0, 0.8, 0.08)):
        for a0, a1 in zip(angs[:-1], angs[1:]):
            f.hull(k, [(p[0], p[1], z) for p in (arc(a0, r0), arc(a1, r0), arc(a0, r1), arc(a1, r1)) for z in (-dz, dz)])
    for i in range(9):
        a = math.pi * (i + 0.5) / 9; rr = 0.5 + 0.12 * (i % 2)
        p = arc(a, rr); f.hull(GL if (R.at(2) and i % 3 == 1) else DK, [(p[0] + u * 0.04, p[1] + v * 0.07, z) for u in (-1, 1) for v in (-1, 1) for z in (0.0, -0.11)])
    if R.at(3): orbit(x, (0, 5.5, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: curly tendrils + flowers + mini melon
    s = vine_root(x, R, B)
    for (pts, top) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.9, 7.0, -1.5)], True),
                       ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.85, 4.3, -1.6)], False)):
        c = crv(pts, 10)
        x.tube(B, [tuple(p) for p in pts], 0.08, 0.05)
        for i in (3, 7):
            q = [tuple(c[i] + Vector((0.03 * j, 0.12 * math.cos(j * 1.3) - 0.03 * j, 0.12 * math.sin(j * 1.3)))) for j in range(9)]
            x.chain(B2, q, 0.03, 0.025, step=0.05)
        e = c[-1]
        if top: flower(x, tuple(e), Rx(D(55)), 1.0, R)
        else: melon(x, (e[0], e[1] - 0.28, e[2]), 0.3, 0.26, kinds=(B, B2), n=10)
        x.blade(B, tuple(c[5]), tuple(c[5] + Vector((0.2, 0.35, 0.15))), 0.3, th=0.05, up=(0, 0.3, 1))
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: black watermelon seed + spinning wedge ring
    seed_base(x, R, DK)
    f = x.sub(None, (0, 0.05, 0))
    lathe(f, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.42), (0.8, 0.68), (1.4, 0.55), (1.8, 0.25), (1.95, 0.0)], n=12, M=None)
    x.st(B2, (0, -0.6, 0.62), (0, 0.6, 0.5), 0.12, 0.05, up=(0, 0, 1))
    if R.at(1): x.st(GL, (0, -0.4, 0.66), (0, 0.4, 0.56), 0.05, 0.05, up=(0, 0, 1))
    for i in range(6):                                                       # Ring1 mini wedges in the XY plane
        a = 2 * math.pi * i / 6 + 0.25; d = Vector((math.cos(a), math.sin(a), 0))
        g = x.sub(Rz(a - D(90)), tuple(d * 1.0))
        wedge(g, 0.42, 0.2, th=0.08, flesh='Ring1', pale='Ring2', rind='Ring2', seeds='Ring2', ns=1)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
