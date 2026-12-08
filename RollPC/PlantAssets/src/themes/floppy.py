# FLOPPY - Zero-Day components (rank 11 -> T2 via THEME['tierup']), seed Encrypted (rank 8, T1).
# Idea: elephant-ear plant (Alocasia / Colocasia). Plant first: HUGE droopy heart leaves with pale veins on long arching
# stalks, a big calla-like cream spathe hooding a yellow spadix as the bloom, aroid berry clubs as fruits.
# Pot = teal glazed pot with cream drips, stem = clump of striped leaf stalks with sheaths and a rolled new leaf,
# bloom = hooded spathe + spadix flanked by two drooping heart leaves, leaves = one giant drooping heart leaf + a young
# one, fruits = berry clubs (bumpy stepped pods) under spent spathes, frond = fan of three upright arrowhead leaves,
# vines = trailing heart-leaf vines. Seed = ringed taro corm with a floppy heart sprout and a spinning ring of
# little hearts (Ring1).
import math
from mathutils import Vector
from pbase import *

LEAF, LEAF2, VEIN, STALK, TEAL, CREAM, SPAD, BERRY = (0.12, 0.42, 0.22), (0.22, 0.58, 0.30), (0.84, 0.95, 0.78), (0.74, 0.46, 0.46), (0.14, 0.58, 0.60), (0.97, 0.94, 0.80), (1.0, 0.78, 0.20), (0.94, 0.28, 0.12)
THEME = {
    'name': 'floppy', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': VEIN, 'Body4': STALK, 'Dark': (0.16, 0.11, 0.08), 'Ring1': LEAF2},
    'slot_colors': {
        'legs': {'Body': TEAL, 'Body2': CREAM, 'Body3': (0.08, 0.38, 0.42), 'Body4': LEAF2},
        'head': {'Body': CREAM, 'Body2': SPAD, 'Body3': LEAF, 'Body4': VEIN},
        'shoulders': {'Body': BERRY, 'Body2': (1.0, 0.55, 0.15), 'Body3': LEAF, 'Body4': STALK},
        'core': {'Body': (0.56, 0.38, 0.24), 'Body2': (0.42, 0.27, 0.16), 'Body3': LEAF2, 'Body4': VEIN},
    },
}


def _hs(t):
    return (0.86 + 0.14 * math.sin(math.pi / 2 * t / 0.3)) if t < 0.3 else max(0.08, math.cos(math.pi / 2 * (t - 0.3) / 0.7) ** 0.8)


def heart(x, k, base, L, W, M, rise=0.3, droop=0.8, vein=None, th=0.1, n=7):
    """heart / elephant-ear leaf in frame (M, base): blade along local +X (face +Y), two basal lobes back, pale veins"""
    f = x.sub(M, base)
    vleaf(f, k, 0.0, (0, 0, 0), L, W, rise=rise, droop=droop, th=th, n=n, r0=0.0, rib=vein, shape=_hs)
    for sg in (-1, 1):
        vleaf(f, k, D(150 * sg), (0.02, -0.02, 0), L * 0.3, W * 0.42, rise=0.05, droop=0.15, th=th * 0.9, n=3, r0=0.0)
    if vein:
        yv = lambda t: rise * t - droop * t * t + th * 0.25 + 0.015
        for t in (0.18, 0.36, 0.54):
            t2 = t + 0.14; w2 = W / 2 * _hs(t2) * 0.8
            for sg in (-1, 1): f.st(vein, (L * t, yv(t), 0), (L * t2, yv(t2), sg * w2), 0.05, th * 0.5 + 0.03, up=(0, 1, 0))
    return f


def legs(x, R):                                   # POT: teal glazed pot with cream drips
    prof = [(0.0, 0.8, B3), (0.25, 0.92, B3), (0.32, 0.95, B), (1.3, 1.3, B), (2.2, 1.36, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.1, band=0.75, clumps=B4)
    for i, f in enumerate(x.around(6, -85, 85)):                                    # glaze drips
        L = 0.35 + 0.25 * ((i * 7) % 3) / 2
        f.b(B2, 1.33, 1.41, RIM_Y - 0.25 - L, RIM_Y - 0.2, -0.09, 0.09)
        f.sub(None, (0, 0, 0)).hull(B2, [(1.33, RIM_Y - 0.25 - L, -0.09), (1.33, RIM_Y - 0.25 - L, 0.09), (1.4, RIM_Y - 0.25 - L, -0.09), (1.4, RIM_Y - 0.25 - L, 0.09),
                                         (1.34, RIM_Y - 0.36 - L, 0.0), (1.38, RIM_Y - 0.36 - L, 0.0)])
    heart(x, B4, (1.2, 1.15, 0.62), 0.45, 0.36, Ry(D(-28)) @ Rz(D(90)) @ Rx(D(90)) @ Ry(D(0)), rise=0.0, droop=0.0, th=0.06, n=4)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.42, 1.65, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: clump of striped stalks with sheaths + rolled new leaf
    pts = [(0, 2.5, 0), (0.02, 3.6, 0), (-0.02, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.3, kinds=(B4, B4, B), n=8, collar=B)
    for (a, h) in ((0.5, 5.6), (2.6, 5.4), (4.4, 5.7)):
        d = Vector((math.cos(a), 0, math.sin(a)))
        q = [Vector((0, 2.6, 0)) + d * 0.42, Vector((0, 3.8, 0)) + d * 0.5, Vector((0, h - 0.5, 0)) + d * 0.32, Vector((0, h, 0)) + d * 0.12]
        x.tube(B4, [tuple(v) for v in q], 0.14, 0.11, kinds=(B4, B4, B3))
    for i in range(3):                                                              # leaf sheaths at the base
        a = 2 * math.pi * i / 3 + 1.2
        f = x.sub(Ry(-a), (0, 2.6, 0)); cup_petal(f.sub(None, (0.3, 0, 0)), B2, 1.0, 0.5, 0.15, n=4, th=0.1)
    x.tube(B2, [(0.15, 4.6, 0.3), (0.35, 5.1, 0.45), (0.45, 5.6, 0.42)], 0.11, 0.05)   # rolled new leaf
    if R.at(2):
        for (a, y) in ((1.6, 3.9), (4.0, 5.1)): x.bc(GL, (0.4 * math.cos(a), y, 0.4 * math.sin(a)), 0.07)


def head(x, R):                                   # BLOOM: hooded cream spathe + spadix, flanked by heart leaves
    neck(x, R, B3)
    x.cyl(B3, (0, 6.42, 0), 0.24, 0.42, n=8)
    rows = 8
    for j in range(rows):                                                           # spathe shell (open to the front)
        for (t, tn) in ((j / rows, (j + 1) / rows),):
            def ring(t):
                ra = 0.22 + 0.72 * math.sin(math.pi * min(1.0, t * 1.05)) ** 0.8 * (1 - 0.6 * t * t); y = 6.55 + 1.6 * t; cz = 0.55 * t * t
                return ra, y, cz
            (ra0, y0, cz0), (ra1, y1, cz1) = ring(t), ring(tn)
            segs = 7; span = D(250) * (1 - 0.5 * t)
            for s_ in range(segs):
                a0 = D(90) + D(55) + (span * s_ / segs) + (D(250) - span) / 2; a1 = a0 + span / segs
                pts = []
                for (ra, y, cz) in ((ra0, y0, cz0), (ra1, y1 + 0.02, cz1)):
                    for a in (a0, a1):
                        for dr in (0.0, 0.08):
                            pts.append(((ra + dr) * math.cos(a), y, cz + (ra + dr) * math.sin(a)))
                x.hull(B if j > 0 else B3, pts)
    x.hull(B, [(0.0, 8.15, 0.62), (0.08, 8.08, 0.5), (-0.08, 8.08, 0.5), (0.0, 8.0, 0.4)] + [(0.12 * math.cos(a), 7.95, 0.5 + 0.12 * math.sin(a)) for a in (0, 2, 4)])
    lathe(x, B2, (0, 6.55, 0.12), [(0.0, 0.16), (0.2, 0.2), (0.35, 0.17), (0.5, 0.21), (0.65, 0.18), (0.8, 0.21), (0.95, 0.17), (1.1, 0.12), (1.2, 0.0)], n=8, kinds=(B2, B4))
    for sg in (-1, 1):                                                              # drooping heart leaves
        x.tube(B3, [(0.15 * sg, 6.5, -0.1), (0.5 * sg, 7.2, -0.2), (0.75 * sg, 7.55, -0.15)], 0.08, 0.06)
        heart(x, B3, (0.75 * sg, 7.55, -0.15), 1.22, 1.0, Ry(D(0 if sg > 0 else 180)) @ Rx(D(50 * sg)), rise=0.2, droop=0.7, vein=B4, th=0.09, n=6)
    if R.at(1):
        for y in (6.8, 7.2): x.bc(GL, (0.0, y, 0.33), (0.05, 0.05, 0.03))
    if R.at(2): motes(x, (0, 7.4, 0.2), 1.7, 8, (GL,), seed=71, size=0.045, yr=0.5)


def arms(x, R):                                   # LEAVES: one giant drooping heart leaf + a young one
    to = petiole(x, R, B4, to=(0.75, 5.85, 0.1), r0=0.12, r1=0.1)
    heart(x, B, to, 2.1, 1.65, Ry(D(-10)) @ Rx(D(58)), rise=0.45, droop=1.45, vein=B3, th=0.11, n=8)
    x.tube(B4, [(0.45, 5.45, 0.0), (0.7, 5.6, -0.2), (0.95, 5.9, -0.3)], 0.08, 0.07)
    heart(x, B2, (0.95, 5.9, -0.3), 1.0, 0.7, Ry(D(35)) @ Rz(D(25)) @ Rx(D(20)), rise=0.2, droop=0.6, vein=B3, th=0.09, n=6)
    if R.at(1): x.bc(GL, (0.8, 6.3, 0.22), 0.06)
    if R.at(2): motes(x, (2.0, 5.3, 0.4), 0.5, 5, (GL,), seed=6, size=0.045, yr=0.4)


def shoulders(x, R):                              # FRUITS: aroid berry clubs under spent spathes
    to = twig(x, R, B4, to=(1.4, 6.65, 0.05))
    x.tube(B4, [to, (1.95, 6.85, 0.08), (2.45, 6.7, 0.1)], 0.07, 0.05)
    for (top, s) in (((1.4, 6.65, 0.05), 1.0), ((2.45, 6.7, 0.1), 0.78)):
        b = (top[0], top[1] - 0.12, top[2]); x.st(B4, top, b, 0.07, 0.07)
        c = (b[0], b[1] - 1.35 * s, b[2]); prof = []
        for i in range(10):
            t = i / 9; r = s * (0.1 + 0.26 * math.sin(math.pi * (0.1 + 0.8 * t))) * (1.0 if i % 2 else 0.8)
            prof.append((1.3 * s * t, r if 0 < i < 9 else r * 0.5))
        lathe(x, B, c, prof, n=8, lobes=6, dent=0.3, kinds=(B, B2))
        cup_petal(x.sub(Ry(D(100)), (b[0], b[1] - 0.05, b[2])).sub(Rz(D(180)), (0.05, 0, 0)), B3, 0.55 * s, 0.45 * s, -0.12, n=3, th=0.07)
    if R.at(1): x.bc(GL, (1.4, 5.6, 0.32), (0.06, 0.06, 0.03))
    if R.at(2): motes(x, (1.9, 5.7, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of three upright arrowhead leaves
    frond_mount(x, R, B4)
    for (a, L, W, z, k) in ((90, 1.82, 1.0, -1.12, B), (68, 1.6, 0.8, -1.2, B2), (112, 1.6, 0.8, -1.26, B2)):
        p = Vector((0, 4.8, z)); d = Vector((math.cos(D(a)), math.sin(D(a)), 0))
        x.st(B4, tuple(p), tuple(p + d * 0.3), 0.08, 0.08)
        heart(x, k, tuple(p + d * 0.3), L, W, Rz(D(a)) @ Rx(D(90)), rise=0.0, droop=0.15, vein=GL if R.at(1) else B3, th=0.09, n=6)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: trailing heart-leaf vines
    s = vine_root(x, R, B4)
    p1 = [s, (1.4, 6.3, -1.2), (2.3, 6.3, -1.5), (2.95, 5.4, -1.6), (3.1, 4.3, -1.6)]
    p2 = [s, (1.2, 5.2, -1.3), (1.75, 4.3, -1.5), (2.0, 3.3, -1.6)]
    x.tube(B4, p1, 0.08, 0.05); x.tube(B4, p2, 0.07, 0.05)
    for path, nn, s0 in ((p1, 5, 0.66), (p2, 3, 0.58)):
        c = crv(path, nn * 2)
        for i in range(1, nn * 2, 2):
            p = c[i]; sg = 1 if (i // 2) % 2 else -1; sz = s0 * (1 - 0.06 * i / 2)
            heart(x, B if sg > 0 else B2, tuple(p), sz, sz * 0.8, Rz(D(-90 + 30 * sg)) @ Rx(D(90)), rise=0.05, droop=0.15, vein=B3, th=0.07, n=4)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.3, 6.3, -1.5), (1.75, 4.3, -1.5)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.3, 5.2, -1.4), 0.75, 6, (GL,), seed=23, size=0.045, yr=0.9)


def core(x, R):                                   # SEED: ringed taro corm + floppy heart sprout + ring of hearts
    seed_base(x, R, DK)
    prof = []
    for i in range(9):
        t = i / 8; r = 0.15 + 0.7 * math.sin(math.pi * (0.08 + 0.84 * t)) ** 0.7
        prof.append((1.55 * t, (r if i % 2 else r * 0.93) if 0 < i < 8 else r * 0.6))
    lathe(x, B, (0, -0.75, 0), prof, n=10, kinds=(B, B2))
    x.tube(B4, [(0, 0.75, 0), (0.05, 1.05, 0.05), (0.15, 1.25, 0.1)], 0.08, 0.06)
    heart(x, B3, (0.15, 1.25, 0.1), 0.75, 0.6, Ry(D(-40)) @ Rx(D(30)), rise=0.1, droop=0.45, vein=B4, th=0.07, n=5)
    if R.at(1): x.b(GL, -0.15, 0.15, -0.15, 0.15, 0.82, 0.87)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.26; p = (1.2 * math.cos(a), 1.2 * math.sin(a), 0)
        heart(x, 'Ring1', p, 0.3, 0.26, Rz(a - math.pi / 2) @ Rx(D(90)), rise=0.0, droop=0.0, th=0.06, n=3)
