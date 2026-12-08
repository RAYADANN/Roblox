# GRIDLOCK - Hacked components (rank 7, T1), seed Cracked (rank 6, T1).
# Idea: cube topiary hedge on a garden lattice. Everything is clipped into cubes; white garden trellis lattice + neon grid.
# Pot = square planter box with lattice panels, stem = square trunk with a clipped cube ball, bloom = stacked cube topiary
# (big hedge cube + diamond cube on top, pink cube flowers), leaves = branch of clipped cubes + square leaves,
# fruits = hanging cube berry clusters, frond = diamond garden trellis with climbing leaf cubes,
# vines = right-angle zigzag lattice vine with a cube bloom. Seed = cube seed with grid grooves and a cube sprout.
import math
from pbase import *

HEDGE, HEDGE2, HEDGE3, WHITE, PINK = (0.22, 0.60, 0.26), (0.40, 0.76, 0.30), (0.15, 0.44, 0.22), (0.95, 0.95, 0.90), (1.0, 0.42, 0.62)
SLATE, SLATE2, WOOD, SOILC = (0.28, 0.40, 0.62), (0.40, 0.54, 0.76), (0.60, 0.42, 0.26), (0.20, 0.13, 0.10)
THEME = {
    'name': 'gridlock',
    'colors': {'Body': HEDGE, 'Body2': HEDGE2, 'Body3': WHITE, 'Body4': PINK, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': SLATE, 'Body2': WHITE, 'Body3': HEDGE, 'Body4': SLATE2},
        'torso': {'Body': WOOD, 'Body2': (0.48, 0.32, 0.18), 'Body3': HEDGE, 'Body4': HEDGE2},
        'head': {'Body': HEDGE, 'Body2': HEDGE2, 'Body3': HEDGE3, 'Body4': PINK},
        'shoulders': {'Body': PINK, 'Body2': (0.80, 0.22, 0.45), 'Body3': WOOD, 'Body4': HEDGE2},
        'reactor': {'Body': WHITE, 'Body2': HEDGE, 'Body3': HEDGE2, 'Body4': PINK},
        'wings': {'Body': HEDGE3, 'Body2': HEDGE2, 'Body3': WHITE, 'Body4': PINK},
        'core': {'Body': HEDGE, 'Body2': HEDGE2, 'Body3': WOOD, 'Body4': PINK},
    },
}


def tiles(x, R, c, h, kinds, n=3, glow=False):
    """clipped hedge cube: core cube + an n x n grid of raised tiles on its 4 sides and top (no bottom)"""
    x.bc(kinds[0], c, h)
    st = 2 * h / n; t = 0.06
    for face in range(5):
        for i in range(n):
            for j in range(n):
                u = -h + st * (i + 0.5); v = -h + st * (j + 0.5); k = kinds[(i + j + face) % len(kinds)]
                hh = st * 0.42; e = h + t / 2
                if face == 0: q, s_ = (c[0] + u, c[1] + v, c[2] + e), (hh, hh, t / 2)
                elif face == 1: q, s_ = (c[0] + u, c[1] + v, c[2] - e), (hh, hh, t / 2)
                elif face == 2: q, s_ = (c[0] + e, c[1] + v, c[2] + u), (t / 2, hh, hh)
                elif face == 3: q, s_ = (c[0] - e, c[1] + v, c[2] + u), (t / 2, hh, hh)
                else: q, s_ = (c[0] + u, c[1] + e, c[2] + v), (hh, t / 2, hh)
                x.bc(k, q, s_)
    if glow and R.at(1):
        for sx in (-1, 1):
            for sz in (-1, 1): x.b(GL, c[0] + sx * h - 0.03, c[0] + sx * h + 0.03, c[1] - h * 0.9, c[1] + h * 0.9, c[2] + sz * h - 0.03, c[2] + sz * h + 0.03)


def flower(x, c, s, k=B4, eye=B3, face=(0, 0, 1)):
    x.bc(k, c, s)
    x.bc(eye, (c[0] + face[0] * s, c[1] + face[1] * s, c[2] + face[2] * s), s * 0.45)


def legs(x, R):                                   # POT: square planter box (HALF, x >= 0)
    h = 1.3
    x.hb(B, h, 0.22, 2.5, -h, h)
    for sz in (-1, 1): x.hb(B4, h + 0.05, 0.0, 0.26, sz * h - 0.17 if sz > 0 else -h - 0.05, sz * h + 0.05 if sz > 0 else -h + 0.17)
    x.b(B4, h - 0.17, h + 0.05, 0.0, 0.26, -h + 0.18, h - 0.18)
    x.hb(B2, 1.42, 2.5, RIM_Y, 1.16, 1.42); x.hb(B2, 1.42, 2.5, RIM_Y, -1.42, -1.16)   # white rim frame
    x.b(B2, 1.16, 1.42, 2.5, RIM_Y, -1.16, 1.16)
    x.hb(DK, 1.16, 2.2, SOIL_Y, -1.16, 1.16)
    for (px, pz) in ((0.5, 0.5), (0.85, -0.45)): x.bc(B3, (px, SOIL_Y + 0.14, pz), 0.16)
    for (ax, d) in ((0, 1), (2, 1)):                                                # lattice panels: front (+z) and side (+x)
        for i in range(5):
            u = 0.1 + 0.24 * i
            if ax == 0:
                x.b(B2, u - 0.035, u + 0.035, 0.5, 2.2, h, h + 0.06)
            else:
                x.b(B2, h, h + 0.06, 0.5, 2.2, -1.0 + 0.5 * i - 0.035, -1.0 + 0.5 * i + 0.035)
        for j in range(4):
            y = 0.6 + 0.48 * j
            if ax == 0: x.b(B2, 0.0, 1.18, y - 0.035, y + 0.035, h + 0.06, h + 0.1)
            else: x.b(B2, h + 0.06, h + 0.1, y - 0.035, y + 0.035, -1.18, 1.18)
    if R.at(1):
        x.b(GL, h + 0.0, h + 0.06, 2.3, 2.38, -1.25, 1.25); x.b(GL, 0.0, 1.25, 2.3, 2.38, h, h + 0.06)
    for (q, s_) in (((1.2, 0.7, 1.32), 0.14), ((1.34, 1.6, 0.6), 0.12), ((0.5, 1.9, 1.38), 0.1)):   # hedge cubes creeping up
        x.bc(B3, q, s_)


def torso(x, R):                                  # STEM: square trunk with a clipped ball
    pts = [(0, 2.5, 0), (0, 3.4, 0), (0, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.28, kinds=(B, B2), n=4, step=0.3, collar=B2)
    tiles(x, R, (0, 4.05, 0), 0.62, (B3, B4), n=3, glow=True)
    for (q, s_) in (((0.3, 2.8, 0.35), 0.16), ((-0.35, 2.78, -0.2), 0.13)): x.bc(B3, q, s_)


def head(x, R):                                   # BLOOM: stacked cube topiary
    neck(x, R, B3)
    tiles(x, R, (0, 6.95, 0), 0.95, (B, B2, B3), n=3, glow=True)
    f = x.sub(Ry(D(45)) @ Rx(D(0)), (0, 7.98, 0))                                    # diamond cube on top
    f.bc(B2, (0, 0, 0), 0.22)
    x.bc(B, (0, 8.05, 0), (0.36, 0.12, 0.36))
    for (q, ax) in (((0.45, 7.35, 1.02), 2), ((-0.4, 6.6, 1.02), 2), ((0.05, 6.95, 1.02), 2), ((1.02, 7.2, 0.3), 0), ((-1.02, 6.75, -0.2), 0)):
        face = (0, 0, 1) if ax == 2 else ((1, 0, 0) if q[0] > 0 else (-1, 0, 0))
        flower(x, q, 0.12, k=B4, eye=GL if R.at(1) else B2, face=face)


def arms(x, R):                                   # LEAVES: branch of clipped cubes + square leaves
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    x.st(B, to, (1.55, 5.6, 0.1), 0.14); x.st(B, (1.55, 5.6, 0.1), (1.55, 4.7, 0.1), 0.12); x.st(B, (1.55, 4.7, 0.1), (2.35, 4.7, 0.15), 0.1)
    tiles(x, R, (1.65, 5.95, 0.1), 0.42, (B, B2), n=2)
    tiles(x, R, (2.5, 4.75, 0.15), 0.5, (B2, B), n=2, glow=True)
    for (q, a) in (((1.2, 5.35, 0.2), 20), ((1.95, 4.45, 0.25), -15), ((1.75, 5.15, 0.2), 35)):
        x.sub(Rz(D(a)) @ Ry(D(45)), q).bc(B2, (0, 0, 0), (0.2, 0.03, 0.2))
    flower(x, (2.5, 5.32, 0.32), 0.1, k=B4, eye=B3)


def shoulders(x, R):                              # FRUITS: hanging cube berry clusters
    to = twig(x, R, B3, to=(1.4, 6.65, 0.05))
    x.st(B3, to, (2.35, 6.65, 0.1), 0.1)
    for (top, s, L) in (((1.4, 6.65, 0.05), 0.2, 0.25), ((2.35, 6.65, 0.1), 0.16, 0.2)):
        b = hang(x, B3, top, L)
        x.bc(B4, (b[0], b[1] - 0.04, b[2]), (s * 1.1, 0.06, s * 1.1))
        for n_, (i, j, k) in enumerate(((-1, -1, -1), (1, -1, 1), (-1, -1, 1), (1, -1, -1), (0, -3, 0), (-1, -2.2, 0), (1, -2.2, 0), (0, -2.2, 1), (0, -2.2, -1))):
            kk = (B, B2)[n_ % 2]
            x.bc(kk, (b[0] + i * s * 1.02, b[1] + j * s * 1.02 - 0.06, b[2] + k * s * 1.02), s * 0.96)
        x.bc(GL if R.at(1) else B2, (b[0], b[1] - 2.2 * s * 1.02 - 0.06, b[2]), s * 1.2)


def reactor(x, R):                                # FROND: diamond garden trellis with climbing cubes
    b = frond_mount(x, R, B)
    z = -1.3; y0 = 3.45; H = 3.45; W = 1.0
    x.b(B, -0.07, 0.07, y0, y0 + H, z - 0.05, z + 0.05)
    for sx in (-1, 1): x.b(B, sx * W - 0.06, sx * W + 0.06, y0 + 0.3, y0 + H - 0.4, z - 0.05, z + 0.05)
    for i in range(-3, 4):                                                          # diagonal lattice
        for sg in (-1, 1):
            a = Vector((-W, y0 + 1.6 + 0.62 * i - sg * W * 0.8, z)); bb = Vector((W, y0 + 1.6 + 0.62 * i + sg * W * 0.8, z))
            if a.y < y0 + 0.1 or bb.y < y0 + 0.1 or a.y > y0 + H - 0.1 or bb.y > y0 + H - 0.1: continue
            x.st(B, tuple(a + Vector((0, 0, 0.07 * sg))), tuple(bb + Vector((0, 0, 0.07 * sg))), 0.08, 0.06, up=(0, 0, 1))
    x.b(B, -W - 0.05, W + 0.05, y0 + H - 0.4, y0 + H - 0.3, z - 0.06, z + 0.06)
    x.bc(B, (0, y0 + H - 0.2, z), (0.14, 0.14, 0.06))
    for (q, s) in (((-0.55, 4.2, -1.12), 0.24), ((0.4, 4.9, -1.12), 0.28), ((-0.25, 5.75, -1.12), 0.22), ((0.55, 6.3, -1.14), 0.18)):
        x.bc(B2 if s > 0.2 else B3, q, s)
    if R.at(1):
        for sx in (-1, 1): x.b(GL, sx * W - 0.03, sx * W + 0.03, y0 + 0.5, y0 + H - 0.6, z + 0.05, z + 0.09)
    flower(x, (0.0, 6.55, -1.15), 0.12, k=B4, eye=B)


def wings(x, R):                                  # VINES: right-angle zigzag lattice vine
    s = vine_root(x, R, B)
    pts = [s, (1.2, 5.74, -1.2), (1.2, 6.5, -1.35), (1.95, 6.5, -1.5), (1.95, 7.2, -1.6), (2.75, 7.2, -1.7), (2.75, 6.4, -1.8), (3.3, 6.4, -1.85)]
    for i, (a, b2) in enumerate(zip(pts[:-1], pts[1:])):
        x.st(B if i % 2 else B2, a, b2, 0.14)
        x.bc(B3 if i % 2 else B, b2, 0.12)
        if i > 0:
            q = Vector(b2); x.sub(Ry(D(45)) @ Rz(D(20 if i % 2 else -20)), tuple(q + Vector((0.0, 0.22, 0.0)))).bc(B2, (0, 0, 0), (0.18, 0.03, 0.18))
    x.st(B, (1.2, 5.74, -1.2), (1.2, 4.6, -1.5), 0.12); x.st(B2, (1.2, 4.6, -1.5), (2.2, 4.6, -1.8), 0.12)
    x.bc(B3, (1.2, 4.6, -1.5), 0.12)
    tiles(x, R, (3.3, 6.4, -1.85), 0.26, (B4, B4), n=2)
    tiles(x, R, (2.4, 4.6, -1.8), 0.24, (B, B2), n=2)
    if R.at(1):
        for q in pts[2::2]: x.bc(GL, (q[0], q[1] + 0.14, q[2] + 0.13), 0.05)


def core(x, R):                                   # SEED: cube seed with grid grooves and a cube sprout
    seed_base(x, R, DK)
    f = x.sub(Ry(D(30)), (0, -0.05, 0))
    f.bc(B3, (0, 0, 0), 0.66)
    for i in (-1, 0, 1):                                                            # raised grid tiles
        for j in (-1, 0, 1):
            k = (B, B2)[(i + j) % 2]
            f.bc(k, (i * 0.44, j * 0.44, 0.7), (0.19, 0.19, 0.05)); f.bc(k, (0.7, j * 0.44, i * 0.44), (0.05, 0.19, 0.19))
            f.bc(k, (i * 0.44, j * 0.44, -0.7), (0.19, 0.19, 0.05)); f.bc(k, (-0.7, j * 0.44, i * 0.44), (0.05, 0.19, 0.19))
            f.bc(k, (i * 0.44, 0.7, j * 0.44), (0.19, 0.05, 0.19))
    if R.at(1):
        for u in (-0.22, 0.22): f.b(GL, u - 0.025, u + 0.025, -0.66, 0.66, 0.66, 0.69); f.b(GL, -0.66, 0.66, u - 0.025, u + 0.025, 0.66, 0.69)
    x.st(B, (0, 0.7, 0), (0, 1.05, 0), 0.12)
    x.sub(Ry(D(45)), (0, 1.18, 0)).bc(B2, (0, 0, 0), 0.16)
    for sg in (-1, 1): x.sub(Rz(D(sg * 30)), (sg * 0.25, 1.02, 0)).bc(B, (0, 0, 0), (0.18, 0.03, 0.14))
