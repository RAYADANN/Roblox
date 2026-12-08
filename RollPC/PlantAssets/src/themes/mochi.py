# MOCHI - Cracked components (rank 6, T1), seed Legendary (rank 4, T0).
# Idea: round pastel echeveria succulents. Pot = plump pink mochi bowl with a cute face, stem = chubby sage stalk with
# baby rosette pups, bloom = big echeveria ball rosette (pink-tipped) with an arching coral flower stalk, leaves = drooping
# stalk with two rosette balls, fruits = hanging dango (pink / cream / mint mochi balls), frond = fan of paddle leaves,
# vines = string-of-pearls. Seed = pink mochi ball with a face and a baby rosette.
import math
from pbase import *

PINK, MINT, CREAM, LILAC, SAGE, SOILC = (1.0, 0.68, 0.78), (0.60, 0.88, 0.70), (1.0, 0.95, 0.86), (0.80, 0.68, 0.96), (0.46, 0.72, 0.55), (0.30, 0.20, 0.18)
BLUSH, CORAL = (0.98, 0.46, 0.62), (1.0, 0.55, 0.45)
THEME = {
    'name': 'mochi',
    'colors': {'Body': MINT, 'Body2': PINK, 'Body3': CREAM, 'Body4': SAGE, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': PINK, 'Body2': CREAM, 'Body3': BLUSH, 'Body4': MINT},
        'torso': {'Body': SAGE, 'Body2': MINT, 'Body3': PINK, 'Body4': CREAM},
        'head': {'Body': MINT, 'Body2': PINK, 'Body3': CORAL, 'Body4': SAGE},
        'shoulders': {'Body': PINK, 'Body2': CREAM, 'Body3': MINT, 'Body4': SAGE},
        'reactor': {'Body': MINT, 'Body2': PINK, 'Body3': LILAC, 'Body4': SAGE},
        'wings': {'Body': SAGE, 'Body2': MINT, 'Body3': PINK, 'Body4': LILAC},
        'core': {'Body': PINK, 'Body2': CREAM, 'Body3': MINT, 'Body4': BLUSH},
    },
}
paddle = lambda t: max(0.35, math.sin(math.pi * (0.1 + 0.8 * t))) ** 0.5


def ball_rosette(x, c, s, kinds=(B,), tipk=None):
    """small echeveria ball of size s"""
    rosette(x, c, [(7, 0.42 * s, 0.34 * s, 14, 0.08 * s, 0.0), (6, 0.36 * s, 0.32 * s, 42, 0.06 * s, 0.08 * s),
                   (4, 0.24 * s, 0.24 * s, 72, 0.04 * s, 0.18 * s)], kinds=kinds, tipk=tipk, th=0.14 * s)


def face(x, c, s, eye=DK, blush=B3, z=0.0):
    """kawaii mochi face on a +Z facing surface at c (full, not for paired parts)"""
    cx, cy, cz = c
    for sx in (-1, 1):
        x.b(eye, cx + sx * 0.22 * s - 0.05 * s, cx + sx * 0.22 * s + 0.05 * s, cy, cy + 0.14 * s, cz - 0.04, cz + 0.03)
        x.b(blush, cx + sx * 0.36 * s - 0.07 * s, cx + sx * 0.36 * s + 0.07 * s, cy - 0.1 * s, cy - 0.04 * s, cz - 0.05, cz + 0.02)
    x.b(eye, cx - 0.05 * s, cx + 0.05 * s, cy - 0.1 * s, cy - 0.06 * s, cz - 0.04, cz + 0.03)


def legs(x, R):                                   # POT: plump mochi bowl with a face
    prof = [(0.0, 0.72, B), (0.22, 1.12, B), (0.7, 1.36, B), (1.5, 1.40, B), (2.2, 1.28, B), (2.56, 1.18, B)]
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.24, rim_out=0.12, band=0.45, clumps=B4)
    x.hcyl(B2, 0.0, 0.06, 0.6, 0.7)                                              # cream foot
    x.b(DK, 0.28, 0.46, 1.55, 1.82, 1.28, 1.39)                                   # eye (mirrored)
    x.b(B2, 0.34, 0.42, 1.72, 1.78, 1.36, 1.41)                                   # eye shine
    x.b(B3, 0.55, 0.82, 1.36, 1.46, 1.18, 1.31)                                   # blush
    x.hb(DK, 0.12, 1.28, 1.36, 1.3, 1.4)                                          # mouth
    x.b(DK, 0.1, 0.2, 1.36, 1.44, 1.3, 1.4)
    for i, f in enumerate(x.around(4, -75, 30)):                                  # cream dusting flecks
        f.bc(B2, (1.38 + 0.02, 2.0 + 0.18 * (i % 2), 0), (0.05, 0.07, 0.09))
    ball_rosette(x, (0.62, SOIL_Y - 0.02, -0.45), 0.62, kinds=(B4,), tipk=B3)              # baby rosette in the soil


def torso(x, R):                                  # STEM: chubby stalk with rosette pups
    pts = [(0, 2.5, 0), (0.06, 3.5, 0.03), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.46, 0.36, kinds=(B, B, B2), n=8, collar=B4)
    for y in (3.3, 4.3, 5.2):                                                     # leaf scars rings
        x.ring(B2, (0, y, 0), 0.36, 0.52 - 0.03 * (y - 3), 0.08, n=8)
    ball_rosette(x, (0.5, 3.75, 0.3), 0.85, kinds=(B2,), tipk=B3)
    ball_rosette(x, (-0.48, 4.75, 0.22), 0.7, kinds=(B2,), tipk=B3)


def head(x, R):                                   # BLOOM: echeveria ball + arching coral flower stalk
    neck(x, R, B4)
    x.ball(B, (0, 6.75, 0), (0.8, 0.62, 0.8), n=10)
    rosette(x, (0, 6.25, 0), [(11, 1.05, 0.72, -6, 0.32, 0.0), (10, 0.98, 0.68, 22, 0.26, 0.14), (8, 0.86, 0.62, 46, 0.2, 0.34),
                            (6, 0.66, 0.52, 68, 0.12, 0.56), (4, 0.46, 0.38, 84, 0.06, 0.76)], kinds=(B,), tipk=B2, th=0.22)
    x.ball(B2, (0, 7.45, 0), (0.16, 0.18, 0.16), n=6)
    stalk = [(0.15, 6.7, -0.2), (0.6, 7.5, -0.45), (1.1, 7.85, -0.4), (1.5, 7.7, -0.25)]
    x.tube(B4, stalk, 0.06, 0.045)
    for i, p in enumerate(((0.75, 7.62, -0.45), (1.1, 7.85, -0.4), (1.45, 7.62, -0.25), (1.58, 7.4, -0.2))):
        x.cyl(B3, (p[0], p[1] - 0.12, p[2]), 0.14, 0.24, n=6, r2=0.07)            # coral bell flowers
        x.cyl(B2, (p[0], p[1] - 0.26, p[2]), 0.15, 0.06, n=6)
    if R.at(1):
        for a in (0.4, 2.5, 4.6): x.bc(GL, (0.55 * math.cos(a), 6.95, 0.55 * math.sin(a)), 0.05)


def arms(x, R):                                   # LEAVES: drooping stalk with rosette balls + paddle leaf
    to = petiole(x, R, B4, to=(0.95, 5.55, 0.05))
    x.tube(B4, [to, (1.55, 5.45, 0.1), (2.05, 4.95, 0.15), (2.4, 4.25, 0.2)], 0.1, 0.07)
    ball_rosette(x, (1.65, 5.42, 0.12), 1.25, kinds=(B,), tipk=B2)
    ball_rosette(x, (2.45, 4.1, 0.22), 1.05, kinds=(B,), tipk=B2)
    vleaf(x, B, D(-25), (1.0, 5.45, 0.08), 1.0, 0.55, rise=0.1, droop=0.9, th=0.16, n=5, r0=0.0, shape=paddle, tipk=B2, roll=D(30))


def dango(x, R, top, rs, kinds):
    """hanging skewer of mochi balls"""
    y = top[1]
    x.st(B4, top, (top[0], top[1] - sum(r * 1.8 for r in rs) - 0.12, top[2]), 0.06)
    for r, k in zip(rs, kinds):
        c = (top[0], y - r * 0.95, top[2]); x.ball(k, c, (r, r * 0.9, r), n=8); y -= r * 1.8
        x.bc(B2 if k != B2 else B, (c[0] - r * 0.4, c[1] + r * 0.45, c[2] + r * 0.6), (0.05, 0.05, 0.03))
    return y


def shoulders(x, R):                              # FRUITS: hanging dango mochi
    to = twig(x, R, B4, to=(1.4, 6.6, 0.05))
    x.tube(B4, [to, (1.9, 6.7, 0.1), (2.4, 6.6, 0.15)], 0.06, 0.045)
    dango(x, R, (1.4, 6.55, 0.05), (0.32, 0.3, 0.28), (B, B2, B3))
    dango(x, R, (2.4, 6.55, 0.15), (0.28, 0.26), (B3, B))
    face(x, (1.4, 6.14, 0.05 + 0.31), 0.7)
    vleaf(x, B3, D(30), (1.9, 6.7, 0.1), 0.55, 0.36, rise=0.3, droop=0.1, th=0.1, n=4, r0=0.0, shape=paddle)
    if R.at(1): x.bc(GL, (1.9, 6.62, 0.1), 0.05)


def reactor(x, R):                                # FROND: fan of plump paddle leaves
    b = frond_mount(x, R, B4)
    fan(x, B, (0, b[1] - 0.1, -1.1), 5, 1.55, 0.78, 62, 118, rib=B3, tipk=B2, th=0.16, kinds=(B, B3))
    ball_rosette(x, (0, b[1] - 0.05, -1.3), 1.1, kinds=(B,), tipk=B2)
    if R.at(1): x.bc(GL, (0, 6.45, -1.14), (0.06, 0.06, 0.04))


def wings(x, R):                                  # VINES: string-of-pearls
    s = vine_root(x, R, B)
    for k, pts in ((B2, [s, (1.4, 6.4, -1.3), (2.2, 6.7, -1.5), (2.9, 6.3, -1.65), (3.2, 5.6, -1.75)]),
                   (B4, [s, (1.3, 5.3, -1.35), (1.9, 4.6, -1.6), (2.4, 3.9, -1.85), (2.5, 3.4, -1.9)])):
        x.tube(B, pts, 0.05, 0.04)
        c = crv(pts, 13)
        for i, p in enumerate(c[1:]):
            x.ball(k if i % 3 else B3 if k == B4 else k, tuple(p), 0.14 - 0.004 * i, n=6)
    for p in ((3.2, 5.45, -1.75), (2.5, 3.25, -1.9)):
        x.cyl(B3, p, 0.14, 0.12, n=5, r2=0.05)


def core(x, R):                                   # SEED: mochi ball with a face and baby rosette
    x.ball(B, (0, -0.2, 0), (1.0, 0.82, 0.95), n=12)
    x.cyl(B2, (0, -0.98, 0), 0.6, 0.12, n=10)
    face(x, (0, -0.15, 0.9), 1.6)
    for (a, y) in ((0.5, 0.25), (2.0, 0.35), (3.6, 0.2), (5.0, 0.3)):
        x.bc(B2, (0.75 * math.cos(a), y, 0.75 * math.sin(a)), (0.08, 0.05, 0.08))
    ball_rosette(x, (0, 0.55, 0), 1.6, kinds=(B3,), tipk=B4)
