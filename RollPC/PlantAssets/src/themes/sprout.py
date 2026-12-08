# SPROUT - Legendary components (rank 4, T0 = clean simple end), seed Uncommon (rank 1).
# Idea: classic oak sapling. Pot = acorn cap (scaly cup), slender green stem, the iconic two round sprout leaves on top,
# big drooping leaves, hanging acorns, oak-leaf fan behind, curly tendrils. Seed = acorn with a tiny sprout.
import math
from pbase import *

GREEN, LIGHT, TAN, BROWN, SOILC = (0.36, 0.74, 0.20), (0.64, 0.90, 0.30), (0.86, 0.62, 0.32), (0.50, 0.30, 0.13), (0.22, 0.13, 0.07)
THEME = {
    'name': 'sprout',
    'colors': {'Body': GREEN, 'Body2': LIGHT, 'Body3': TAN, 'Body4': BROWN, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': BROWN, 'Body2': TAN, 'Body3': (0.38, 0.22, 0.09), 'Body4': LIGHT},
        'shoulders': {'Body': TAN, 'Body2': BROWN, 'Body3': GREEN, 'Body4': (0.38, 0.22, 0.09)},
        'core': {'Body': TAN, 'Body2': BROWN, 'Body3': GREEN, 'Body4': (0.38, 0.22, 0.09)},
    },
}
round_leaf = lambda t: max(0.22, math.sqrt(max(0.0, 1 - (2 * t - 0.9) ** 2)))
oak = lambda t: max(0.2, math.sin(math.pi * (0.08 + 0.86 * t))) * (0.72 + 0.28 * abs(math.cos(t * math.pi * 3.5)))


def acorn(x, c, s, nut=B, cap=B2, scale=B3, tip=AC):
    """acorn centred on its cap joint c, size s (nut hangs below)"""
    x.ball(nut, (c[0], c[1] - 0.55 * s, c[2]), (0.42 * s, 0.55 * s, 0.42 * s), n=8)
    x.bc(scale, (c[0] - 0.18 * s, c[1] - 0.45 * s, c[2] + 0.36 * s), (0.07 * s, 0.14 * s, 0.05 * s))
    x.taper(tip, (c[0], c[1] - 1.0 * s, c[2]), (c[0], c[1] - 1.18 * s, c[2]), 0.14 * s, 0.03)
    x.cyl(cap, (c[0], c[1] - 0.12 * s, c[2]), 0.48 * s, 0.26 * s, n=8, r2=0.36 * s)
    x.cyl(cap, (c[0], c[1] + 0.05 * s, c[2]), 0.34 * s, 0.12 * s, n=8, r2=0.2 * s)
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2
        x.bc(scale, (c[0] + 0.47 * s * math.cos(a), c[1] - 0.12 * s + (0.05 * s if i % 2 else -0.05 * s), c[2] + 0.47 * s * math.sin(a)), 0.07 * s)
    x.st(cap, (c[0], c[1] + 0.08 * s, c[2]), (c[0] + 0.05 * s, c[1] + 0.32 * s, c[2]), 0.08 * s)


def legs(x, R):                                   # POT: acorn-cap cup
    prof = [(0.18, 0.62, B), (0.45, 0.98, B), (0.95, 1.22, B), (1.6, 1.33, B), (2.56, 1.34, B)]
    x.hcyl(DK, 0.0, 0.2, 0.5, 0.62)                           # foot
    x.hring(AC, 0.08, 0.2, 0.5, 0.66)                         # gold foot band
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.26, rim_out=0.12, clumps=B4)
    for j, y in enumerate((0.62, 1.02, 1.42, 1.82, 2.22)):    # cap scales, staggered rows
        r = 1.0 if y < 0.8 else (1.22 if y < 1.2 else 1.32)
        for i, f in enumerate(x.around(6, -84 + (7 if j % 2 else 0), 84 + (7 if j % 2 else 0))):
            k = B3 if (i + j) % 2 else B
            f.b(k, r - 0.03, r + 0.09, y - 0.16, y + 0.12, -0.17, 0.17)
            f.b(B2, r + 0.09, r + 0.12, y - 0.16, y - 0.1, -0.1, 0.1)
    for f in x.around(3, -50, 50):                            # little sprigs in the soil
        f.taper(B4, (0.75, SOIL_Y, 0), (0.86, SOIL_Y + 0.32, 0), 0.08, 0.02)


def torso(x, R):                                  # STEM: slender sapling stem
    pts = [(0, 2.5, 0), (0.07, 3.4, 0.02), (-0.06, 4.4, 0.0), (0.03, 5.3, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B, B2), collar=B4)
    for y in (3.35, 4.65):
        x.cyl(B2, (0, y, 0), 0.42, 0.1, n=8)
    for (a, y, L) in ((0.5, 3.6, 0.55), (3.6, 4.15, 0.5), (2.0, 5.0, 0.45)):   # side buds + baby leaves
        f = x.sub(Ry(a), (0, y, 0))
        f.st(B, (0.25, 0, 0), (0.5, 0.18, 0), 0.08)
        vleaf(f, B2, 0, (0.45, 0.18, 0), L, 0.32, rise=0.25, droop=0.1, th=0.07, n=3, r0=0.02, pitch=D(20))
    x.b(DK, -0.12, 0.12, 2.9, 3.0, 0.3, 0.36)                 # little bark scar (front)


def head(x, R):                                   # BLOOM: the iconic two round sprout leaves
    neck(x, R, B)
    x.tube(B, [(0, 6.1, 0), (0.02, 6.4, 0.02), (0, 6.55, 0)], 0.16, 0.14)
    for side in (1, -1):
        vleaf(x, B, 0 if side > 0 else math.pi, (0, 6.45, 0.05), 1.45, 1.4, rise=0.3, droop=0.2, th=0.14, n=7,
              r0=0.08, rib=B2, pitch=D(30), shape=round_leaf, ribw=0.05, roll=side * D(55))
        vleaf(x, B2, 0 if side > 0 else math.pi, (0, 6.5, 0.12), 0.85, 0.7, rise=0.2, droop=0.12, th=0.08, n=4,
              r0=0.2, pitch=D(30), shape=round_leaf, roll=side * D(55))
    f = x.sub(Rz(D(8)), (0, 6.5, 0))                           # curled new bud in the middle
    f.taper(B2, (0, 0, 0), (0.02, 0.5, 0.05), 0.24, 0.16)
    f.taper(B2, (0.02, 0.5, 0.05), (0.18, 0.78, 0.08), 0.16, 0.08)
    f.taper(B, (0.18, 0.78, 0.08), (0.3, 0.72, 0.1), 0.08, 0.03)
    x.bc(AC, (0, 6.32, 0.17), (0.08, 0.08, 0.04))              # gold dew drop


def arms(x, R):                                   # LEAVES: big drooping leaf + small one
    to = petiole(x, R, B, to=(1.0, 5.62, 0.08))
    vleaf(x, B, D(-8), to, 1.75, 1.3, rise=0.35, droop=1.75, th=0.13, n=8, r0=0.05, rib=B2, shape=oak, roll=D(30))
    vleaf(x, B2, D(-55), (0.55, 5.45, 0.05), 1.15, 0.75, rise=0.3, droop=1.0, th=0.1, n=6, r0=0.05, rib=B, roll=D(25))
    x.bc(AC, (2.55, 5.12, 0.02), (0.06, 0.06, 0.06))           # dew drop on the leaf


def shoulders(x, R):                              # FRUITS: hanging acorns
    to = twig(x, R, B4, to=(1.45, 6.5, 0.05))
    x.tube(B4, [to, (1.9, 6.6, 0.1), (2.3, 6.5, 0.18)], 0.06, 0.045)
    acorn(x, hang(x, B4, (1.45, 6.5, 0.05), 0.18), 1.0)
    acorn(x, hang(x, B4, (2.3, 6.5, 0.18), 0.12), 0.72)
    vleaf(x, B3, D(30), (1.8, 6.6, 0.1), 0.75, 0.42, rise=0.3, droop=0.1, th=0.08, n=4, r0=0.0, shape=oak)


def reactor(x, R):                                # FROND: oak-leaf fan behind
    b = frond_mount(x, R, B4)
    for i, a in enumerate((64, 90, 116)):
        vleaf(x, B if i != 1 else B2, 0, (0, b[1], -1.12 - 0.08 * (i == 1)), 1.55 if i != 1 else 1.75, 0.8, rise=0.0,
              droop=0.0, th=0.12, n=7, r0=0.1, rib=B2 if i != 1 else B, shape=oak, M=Rz(D(a)) @ Rx(D(90)))
    x.st(B4, (0, b[1], -1.0), (0, b[1] + 0.3, -1.12), 0.14)
    x.bc(AC, (0, b[1] + 0.05, -1.22), (0.08, 0.08, 0.05))


def wings(x, R):                                  # VINES: curly tendril with round leaflets
    s = vine_root(x, R, B)
    pts = [s, (1.3, 6.25, -1.25), (2.05, 6.55, -1.45), (2.7, 6.3, -1.55), (2.9, 5.75, -1.5), (2.6, 5.45, -1.45), (2.35, 5.7, -1.42)]
    x.tube(B, pts, 0.09, 0.05)
    for (p, yaw, L) in (((1.3, 6.25, -1.25), 40, 0.55), ((2.05, 6.55, -1.45), -60, 0.5), ((2.8, 6.05, -1.55), 10, 0.45)):
        vleaf(x, B2, D(yaw), p, L, 0.4, rise=0.3, droop=0.2, th=0.08, n=4, r0=0.03, shape=round_leaf, pitch=D(20))


def core(x, R):                                   # SEED: acorn with a tiny sprout
    x.ball(B, (0, -0.15, 0), (0.78, 0.95, 0.78), n=10)
    x.taper(AC, (0, -1.08, 0), (0, -1.32, 0), 0.26, 0.05)
    x.cyl(B2, (0, 0.62, 0), 0.9, 0.42, n=10, r2=0.7)
    x.cyl(B2, (0, 0.92, 0), 0.66, 0.2, n=10, r2=0.42)
    for j, y in enumerate((0.5, 0.75)):
        for i in range(10):
            a = 2 * math.pi * (i + 0.5 * j) / 10
            x.bc(B4 if (i + j) % 2 else B2, ((0.88 - 0.12 * j) * math.cos(a), y, (0.88 - 0.12 * j) * math.sin(a)), 0.1)
    x.st(B4, (0, 1.0, 0), (0.06, 1.2, 0), 0.14)
    x.tube(B3, [(0.06, 1.18, 0), (0.1, 1.3, 0.05), (0.02, 1.36, 0.1)], 0.06, 0.05)
    for side in (1, -1):
        vleaf(x, B3, 0 if side > 0 else math.pi, (0.03, 1.34, 0.08), 0.45, 0.4, rise=0.08, droop=0.05, th=0.06, n=3, r0=0.02,
              pitch=D(25), shape=round_leaf)
    x.ball(B4, (-0.32, 0.0, 0.66), (0.14, 0.2, 0.08))           # highlight spot
