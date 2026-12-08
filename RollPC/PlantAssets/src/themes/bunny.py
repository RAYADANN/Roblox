# BUNNY - Legendary components (rank 4, T0), seed Rare (rank 2).
# Idea: lamb's-ear plant whose leaves are bunny ears. Pot = round cream bunny-belly pot with a paw and a pink band,
# carrot tops in the soil; stem = fuzzy sage stalk with a lamb's-ear rosette; bloom = fuzzy bunny-head bud with two tall
# pink-lined ear leaves, a cute face and a leaf collar; leaves = long floppy lop-ear leaves; fruits = hanging carrots;
# frond = fan of upright bunny-ear leaves; vines = trailing tendril with ear leaflets and a baby carrot.
# Seed = fluffy bunny-tail puff with ears and a face.
import math
from pbase import *

SAGE, SILVER, PINK, CARROT = (0.60, 0.76, 0.58), (0.86, 0.92, 0.82), (1.0, 0.60, 0.70), (1.0, 0.52, 0.12)
CREAM, LGREEN, COCOA = (0.98, 0.95, 0.88), (0.40, 0.74, 0.26), (0.30, 0.20, 0.17)
THEME = {
    'name': 'bunny',
    'colors': {'Body': SAGE, 'Body2': PINK, 'Body3': CARROT, 'Body4': SILVER, 'Dark': COCOA},
    'slot_colors': {
        'legs': {'Body': CREAM, 'Body2': PINK, 'Body3': CARROT, 'Body4': LGREEN},
        'shoulders': {'Body': CARROT, 'Body2': LGREEN, 'Body3': (0.84, 0.36, 0.06), 'Body4': SAGE},
        'core': {'Body': CREAM, 'Body2': PINK, 'Body3': SAGE, 'Body4': CARROT},
    },
}
ear = lambda t: max(0.32, math.sin(math.pi * (0.06 + 0.86 * t)) ** 0.45)


def upleaf(x, k, base, a, L, W, th=0.12, rib=None, ribw=0.08, n=7):
    """flat ear-shaped leaf in the XY plane (face +Z) pointing at angle a (deg, 90 = up)"""
    vleaf(x, k, 0, base, L, W, rise=0, droop=0, th=th, n=n, r0=0.05, rib=rib, ribw=ribw, shape=ear, M=Rz(D(a)) @ Rx(D(90)))


def carrot(x, c, s, k=B, ring=B3, top=B2):
    """carrot hanging point-down under c, greens sprouting up from c"""
    cx, cy, cz = c
    for i, (a, l) in enumerate(((50, 0.5), (90, 0.62), (130, 0.5))):
        x.taper(top, (cx, cy - 0.05 * s, cz), (cx + l * s * math.cos(D(a)), cy + l * s * math.sin(D(a)) * 0.8, cz + 0.08 * s * (i - 1)),
                0.13 * s, 0.05 * s, up=(0, 0, 1))
    for i in range(4):
        r = 0.3 * s * (1 - i / 4.6); y = cy - 0.2 * s - i * 0.24 * s; a = 0.6 + 1.7 * i
        x.cyl(k, (cx, y, cz), r * 0.82, 0.25 * s, n=8, r2=r)
        x.bc(ring, (cx + r * 0.92 * math.cos(a), y + 0.02 * s, cz + r * 0.92 * math.sin(a)), (0.05 * s, 0.03 * s, 0.05 * s))
    x.taper(k, (cx, cy - 1.02 * s, cz), (cx, cy - 1.3 * s, cz), 0.16 * s, 0.03 * s)


def legs(x, R):                                   # POT: round cream bunny-belly pot with a paw, carrots in the soil
    prof = [(0.0, 0.85, B), (0.3, 1.1, B), (0.8, 1.32, B), (1.6, 1.36, B), (2.3, 1.26, B), (2.56, 1.24, B)]
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.26, rim_out=0.14, band=1.2, clumps=B4)
    x.hring(B2, 1.55, 1.7, 1.33, 1.4)
    for f in x.around(4, -70, 70): f.bc(B2, (1.4, 1.62, 0), (0.04, 0.05, 0.05))      # stitch dots on the band
    f = x.sub(Ry(-D(62)))                                                          # front paw
    f.ball(B, (1.12, 0.16, 0), (0.36, 0.17, 0.3), n=8)
    for j in (-1, 0, 1): f.bc(B2, (1.44, 0.17, j * 0.14), (0.04, 0.05, 0.05))
    for (px, pz, h) in ((0.78, -0.3, 0.12), (0.4, -0.72, 0.1)):                    # carrot tops at the back
        x.cyl(B3, (px, SOIL_Y + h / 2, pz), 0.17, h, n=8, r2=0.13)
        for a in (60, 90, 120):
            x.taper(B4, (px, SOIL_Y + h, pz), (px + 0.3 * math.cos(D(a)), SOIL_Y + h + 0.2 * math.sin(D(a)), pz), 0.09, 0.03, up=(0, 0, 1))


def torso(x, R):                                  # STEM: fuzzy sage stalk with a lamb's-ear rosette
    pts = [(0, 2.5, 0), (0.05, 3.5, 0), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.33, kinds=(B, B4), n=8, collar=B4)
    for i in range(5):
        a = D(90 + 72 * i + 20)
        vleaf(x, B4 if i % 2 else B, -a, (0, 2.78, 0), 0.6, 0.42, rise=0.3, droop=0.25, th=0.1, n=4, r0=0.25, shape=ear, pitch=D(20))
    for (a, y) in ((0.6, 4.1), (3.7, 4.9)):
        vleaf(x, B4, a, (0, y, 0), 0.5, 0.32, rise=0.35, droop=0.15, th=0.08, n=3, r0=0.3, shape=ear, pitch=D(30))


def head(x, R):                                   # BLOOM: bunny-head bud with tall ear leaves
    neck(x, R, B)
    for i in range(6):                                                              # leaf collar
        a = D(60 * i + 30)
        vleaf(x, B if i % 2 else B4, -a, (0, 6.28, 0), 0.85, 0.5, rise=0.2, droop=0.35, th=0.1, n=5, r0=0.2, shape=ear)
    x.ball(B4, (0, 6.68, 0.02), (0.66, 0.56, 0.6), n=10)
    for s in (1, -1):
        upleaf(x, B, (0.24 * s, 6.95, -0.06), 82 if s > 0 else 98, 1.1, 0.5, th=0.14)               # ears
        upleaf(x, B2, (0.24 * s, 7.1, 0.0), 82 if s > 0 else 98, 0.85, 0.26, th=0.1, n=6)           # pink inner
        x.ball(B4, (0.3 * s, 6.5, 0.36), (0.28, 0.22, 0.22), n=8)                                    # cheeks
        x.b(DK, 0.24 * s - 0.08, 0.24 * s + 0.08, 6.72, 6.92, 0.5, 0.62)                             # eyes
        x.bc(B4, (0.21 * s, 6.87, 0.63), (0.035, 0.035, 0.015))
    x.bc(B2, (0, 6.6, 0.64), (0.08, 0.055, 0.04))                                                   # nose
    if R.at(1): x.bc(GL, (0, 7.2, 0.25), (0.08, 0.05, 0.08))


def arms(x, R):                                   # LEAVES: long floppy lop-ear leaves
    to = petiole(x, R, B, to=(0.95, 5.58, 0.05))
    vleaf(x, B, D(-12), to, 1.95, 0.8, rise=0.45, droop=1.75, th=0.15, n=8, r0=0.05, rib=B2, ribw=0.1, shape=ear, roll=D(40))
    vleaf(x, B4, D(-28), (0.85, 5.45, 0.05), 1.4, 0.62, rise=0.3, droop=1.2, th=0.13, n=7, r0=0.05, rib=B2, ribw=0.08, shape=ear, roll=D(30))
    vleaf(x, B, D(20), (0.9, 5.62, 0.0), 1.05, 0.48, rise=0.6, droop=0.35, th=0.12, n=6, r0=0.05, rib=B2, ribw=0.07,
          shape=ear, pitch=D(25), roll=D(25))


def shoulders(x, R):                              # FRUITS: hanging carrots
    to = twig(x, R, B4, to=(1.4, 6.6, 0.05))
    x.tube(B4, [to, (1.9, 6.72, 0.1), (2.4, 6.6, 0.15)], 0.06, 0.045)
    carrot(x, hang(x, B4, (1.4, 6.6, 0.05), 0.12), 1.0)
    carrot(x, hang(x, B4, (2.4, 6.6, 0.15), 0.1), 0.78)
    vleaf(x, B4, D(30), (1.9, 6.72, 0.1), 0.55, 0.34, rise=0.25, droop=0.1, th=0.08, n=4, r0=0.0, shape=ear)


def reactor(x, R):                                # FROND: fan of upright bunny-ear leaves
    b = frond_mount(x, R, B)
    for i, (a, L) in enumerate(((66, 1.75), (78, 1.9), (90, 1.95), (102, 1.9), (114, 1.75))):
        upleaf(x, B if i % 2 == 0 else B4, (0, 4.95, -1.1 - 0.06 * i), a, L, 0.62, rib=B2, ribw=0.09)
    x.ball(B4, (0, 4.95, -1.42), (0.3, 0.3, 0.2), n=8)                                # cotton-tail knot


def wings(x, R):                                  # VINES: trailing tendril with ear leaflets and a baby carrot
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.35, 6.25, -1.3), (2.15, 6.6, -1.5), (2.85, 6.35, -1.65), (3.15, 5.75, -1.7)], 0.1, 0.06)
    x.tube(B, [s, (1.2, 5.3, -1.4), (1.85, 4.8, -1.7), (2.4, 4.55, -1.9)], 0.09, 0.05)
    for (p, yaw, L) in (((1.35, 6.25, -1.3), 35, 0.55), ((2.15, 6.6, -1.5), -60, 0.5), ((1.85, 4.8, -1.7), 30, 0.5)):
        vleaf(x, B4, D(yaw), p, L, 0.36, rise=0.3, droop=0.2, th=0.08, n=4, r0=0.03, shape=ear, pitch=D(15))
    carrot(x, (3.15, 5.7, -1.7), 0.6, k=B3, ring=DK, top=B)
    x.ball(B2, (2.45, 4.55, -1.9), 0.13, n=6)


def core(x, R):                                   # SEED: fluffy bunny-tail puff with ears and a face
    x.vball(B, (0, -0.2, 0), (0.88, 0.85, 0.85), n=4)
    for s in (1, -1):
        upleaf(x, B, (0.28 * s, 0.4, -0.1), 80 if s > 0 else 100, 0.8, 0.4, th=0.14, n=6)
        upleaf(x, B2, (0.28 * s, 0.5, -0.03), 80 if s > 0 else 100, 0.6, 0.2, th=0.1, n=5)
        x.b(DK, 0.28 * s - 0.08, 0.28 * s + 0.08, 0.0, 0.2, 0.8, 0.9)
        x.bc(B2, (0.5 * s, -0.22, 0.86), (0.1, 0.05, 0.03))
    x.bc(B2, (0, -0.22, 0.88), (0.08, 0.06, 0.04))
    vleaf(x, B3, D(-90), (0, 0.62, 0.0), 0.35, 0.3, rise=0.3, droop=0.05, th=0.06, n=3, r0=0.0, pitch=D(40), shape=ear)
