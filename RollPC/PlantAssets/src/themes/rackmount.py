# RACKMOUNT - Supercharged components (rank 5, T0), seed Epic (rank 3).
# Idea: tiered bamboo stack. Pot = bamboo-stave tub (alternating tall staves) with rope bands and young shoots,
# stem = segmented culm with a thin side culm, bloom = three tiers of drooping bamboo-leaf whorls on the culm tip
# (pagoda silhouette), leaves = bamboo twig with two leaf sprays, fruits = hanging bamboo wind-chime tubes, frond =
# stack of five culms of different heights tied with rope, vines = bamboo whip with leaf sprays.
# Seed = cut bamboo segment with a rope wrap, young shoot and leaves.
import math
from pbase import *

BAM, BAM2, LEAF, LEAF2 = (0.56, 0.78, 0.26), (0.82, 0.88, 0.44), (0.22, 0.56, 0.22), (0.42, 0.76, 0.30)
ROPE, DKG = (0.68, 0.45, 0.24), (0.14, 0.22, 0.10)
THEME = {
    'name': 'rackmount',
    'colors': {'Body': BAM, 'Body2': BAM2, 'Body3': LEAF, 'Body4': ROPE, 'Dark': DKG},
    'slot_colors': {
        'head': {'Body': BAM, 'Body2': BAM2, 'Body3': LEAF, 'Body4': LEAF2},
        'arms': {'Body': BAM, 'Body2': BAM2, 'Body3': LEAF, 'Body4': LEAF2},
        'wings': {'Body': BAM, 'Body2': BAM2, 'Body3': LEAF, 'Body4': LEAF2},
    },
}
lanc = lambda t: max(0.1, math.sin(math.pi * min(1.0, 0.06 + 0.9 * t)) ** 0.7 * (1.0 - 0.5 * t))


def culm(x, base, top, r, k=B, node=B2, step=0.7, cut=DK, n0=0.6):
    """vertical bamboo culm from base up to y=top, node rings every 'step', dark cut top"""
    bx, by, bz = base
    x.cyl(k, (bx, (by + top) / 2, bz), r, top - by, n=8)
    y = by + step * n0
    while y < top - 0.2:
        x.cyl(node, (bx, y, bz), r * 1.15, 0.09, n=8); y += step
    x.cyl(node, (bx, top - 0.04, bz), r * 1.12, 0.1, n=8)
    x.cyl(cut, (bx, top + 0.005, bz), r * 0.7, 0.06, n=8)


def spray(x, p, yaws, L, W, kinds, droop=0.7, roll=20):
    for i, yw in enumerate(yaws):
        vleaf(x, kinds[i % len(kinds)], D(yw), p, L, W, rise=0.15, droop=droop, th=0.07, n=6, r0=0.03, shape=lanc, roll=D(roll))


def legs(x, R):                                   # POT: bamboo-stave tub with rope bands and shoots
    prof = [(0.0, 1.16, DK), (2.56, 1.2, DK)]
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.2, rim_out=0.12, band=1.3, clumps=B3)
    for i, f in enumerate(x.around(7, -84, 84)):
        top = 2.92 if i % 2 == 0 else 2.6
        f.b(B, 1.14, 1.34, 0.0, top, -0.17, 0.17)
        f.b(B2, 1.13, 1.37, 0.95 + 0.14 * (i % 3), 1.04 + 0.14 * (i % 3), -0.18, 0.18)
        if i % 2 == 0: f.b(DK, 1.18, 1.3, top, top + 0.03, -0.12, 0.12)
    for y in (0.5, 2.05):
        x.hring(B4, y - 0.09, y + 0.09, 1.3, 1.42)
    for (px, pz, h) in ((0.78, -0.35, 0.3), (0.42, -0.75, 0.22)):              # young shoots
        for j in range(3):
            x.cyl(B3, (px, SOIL_Y + h * (j + 0.5) / 3, pz), 0.16 * (1 - j / 3.5), h / 3 + 0.01, n=6, r2=0.16 * (1 - (j + 1) / 3.5))


def torso(x, R):                                  # STEM: segmented culm + thin side culm
    pts = [(0, 2.5, 0), (0.0, 4.2, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.34, kinds=(B,), n=8, collar=B2)
    for y in (3.2, 3.95, 4.7, 5.45): x.cyl(B2, (0, y, 0), 0.43, 0.09, n=8)
    culm(x, (0.56, 2.6, -0.22), 4.9, 0.14, step=0.55)
    spray(x, (0.56, 4.82, -0.22), (70, -80, 170), 0.55, 0.22, (B3, B4), droop=0.4)
    vleaf(x, B3, D(-120), (0, 3.95, 0), 0.6, 0.24, rise=0.3, droop=0.3, th=0.06, n=5, r0=0.38, shape=lanc)


def head(x, R):                                   # BLOOM: three tiers of drooping bamboo-leaf whorls (pagoda)
    neck(x, R, B)
    culm(x, (0, 6.0, 0), 7.9, 0.2, step=0.62, n0=0.4)
    for (y, n, L, W, droop, off) in ((6.5, 7, 1.0, 0.36, 0.45, 0), (7.3, 8, 1.42, 0.4, 0.5, 22), (7.72, 6, 0.75, 0.3, 0.3, 10)):
        x.cyl(B2, (0, y, 0), 0.3, 0.12, n=8)
        for i in range(n):
            a = D(off + 360 * i / n)
            vleaf(x, B3 if i % 2 else B4, -a, (0, y, 0), L, W, rise=0.25, droop=droop, th=0.08, n=6, r0=0.15, shape=lanc)
    for a in (0, 120, 240):
        vleaf(x, B4, -D(a), (0, 7.9, 0), 0.2, 0.14, rise=0.05, droop=0.0, th=0.05, n=3, r0=0.02, shape=lanc, pitch=D(45))
    if R.at(1):
        for y in (6.5, 7.3, 7.72): x.ring(GL, (0, y, 0), 0.3, 0.34, 0.05)


def arms(x, R):                                   # LEAVES: bamboo twig with two leaf sprays
    to = petiole(x, R, B, to=(1.0, 5.55, 0.05))
    x.tube(B, [to, (1.6, 5.75, 0.12), (2.1, 5.72, 0.18)], 0.07, 0.05)
    for p in ((1.0, 5.55, 0.05), (1.6, 5.75, 0.12)): x.bc(B2, p, (0.09, 0.09, 0.09))
    spray(x, (1.6, 5.75, 0.12), (-50, -15, 25), 1.1, 0.34, (B3, B4), droop=0.75, roll=25)
    spray(x, (2.1, 5.72, 0.18), (-35, 5, 45), 0.95, 0.3, (B4, B3), droop=0.7, roll=25)


def shoulders(x, R):                              # FRUITS: hanging bamboo wind-chime tubes
    to = twig(x, R, B, to=(1.2, 6.55, 0.05))
    x.st(B, (1.1, 6.55, 0.05), (2.7, 6.62, 0.15), 0.12)
    for px in (1.1, 2.7): x.bc(B2, (px, 6.56 + 0.04 * (px > 2), 0.05 + 0.1 * (px > 2)), (0.08, 0.09, 0.09))
    for (px, L, k, nd) in ((1.4, 0.95, B, B2), (1.92, 1.3, B2, B), (2.42, 0.8, B, B2)):
        z = 0.05 + 0.1 * (px - 1.1) / 1.6
        b = hang(x, B4, (px, 6.52, z), 0.18, w=0.035)
        x.cyl(k, (px, b[1] - L / 2, z), 0.14, L, n=6)
        x.cyl(nd, (px, b[1] - L * 0.4, z), 0.165, 0.08, n=6)
        x.cyl(DK, (px, b[1] + 0.005, z), 0.09, 0.03, n=6)
        x.cyl(DK, (px, b[1] - L - 0.005, z), 0.09, 0.03, n=6)
    vleaf(x, B3, D(-60), (2.68, 6.6, 0.15), 0.5, 0.2, rise=0.1, droop=0.3, th=0.06, n=4, r0=0.03, shape=lanc)
    vleaf(x, B3, D(40), (1.12, 6.56, 0.05), 0.45, 0.2, rise=0.1, droop=0.3, th=0.06, n=4, r0=0.03, shape=lanc)


def reactor(x, R):                                # FROND: stack of five culms tied with rope
    b = frond_mount(x, R, B4)
    for i, (px, top, r) in enumerate(((-0.78, 5.7, 0.15), (-0.4, 6.45, 0.18), (0.0, 6.95, 0.2), (0.4, 6.3, 0.18), (0.78, 5.5, 0.15))):
        culm(x, (px, 3.3, -1.2 - 0.04 * (i % 2)), top, r, k=B if i % 2 == 0 else B2, node=B2 if i % 2 == 0 else B,
             step=0.58 + 0.05 * i, n0=0.5 + 0.1 * i)
    for y in (4.1, 5.1):
        x.b(B4, -0.98, 0.98, y - 0.08, y + 0.08, -1.46, -0.96)
    for (p, a, L) in (((-0.4, 6.0, -0.95), 150, 0.55), ((0.4, 5.9, -0.97), 30, 0.5), ((0.0, 6.5, -0.93), 60, 0.5), ((0.0, 6.45, -0.99), 120, 0.5)):
        vleaf(x, B3, 0, p, L, 0.22, rise=0, droop=0, th=0.05, n=5, r0=0.05, shape=lanc, M=Rz(D(a)) @ Rx(D(90)))


def wings(x, R):                                  # VINES: bamboo whip with leaf sprays
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.2, -1.3), (2.0, 6.5, -1.5), (2.6, 6.5, -1.6)], 0.08, 0.05)
    x.tube(B, [s, (1.2, 5.3, -1.45), (1.9, 4.8, -1.75)], 0.07, 0.05)
    for p in ((1.4, 6.2, -1.3), (2.0, 6.5, -1.5), (1.2, 5.3, -1.45)): x.bc(B2, p, (0.08, 0.08, 0.08))
    spray(x, (2.6, 6.5, -1.6), (0, 30, -60), 0.7, 0.26, (B3, B4), droop=0.6)
    spray(x, (1.9, 4.8, -1.75), (10, 25, -50), 0.65, 0.24, (B4, B3), droop=0.55)
    spray(x, (1.4, 6.2, -1.3), (-70,), 0.55, 0.22, (B3,), droop=0.4)


def core(x, R):                                   # SEED: cut bamboo segment with a young shoot
    x.cyl(B, (0, -0.3, 0), 0.62, 1.4, n=8)
    x.cyl(B2, (0, -0.85, 0), 0.7, 0.14, n=8)
    x.cyl(B2, (0, 0.36, 0), 0.68, 0.12, n=8)
    x.cyl(DK, (0, 0.41, 0), 0.48, 0.06, n=8)
    x.cyl(B4, (0, -0.35, 0), 0.66, 0.16, n=8)
    x.cyl(B4, (0, -0.55, 0), 0.66, 0.08, n=8)
    for j in range(4):
        x.cyl(B3, (0, 0.5 + 0.2 * j, 0), 0.34 * (1 - j / 4.5), 0.21, n=6, r2=0.34 * (1 - (j + 1) / 4.5))
    for yaw in (0, math.pi):
        vleaf(x, B3, yaw, (0.05 * math.cos(yaw), 0.95, 0), 0.75, 0.26, rise=0.25, droop=0.45, th=0.06, n=5, r0=0.05, shape=lanc, pitch=D(30))
    x.st(B, (0.6, -0.15, 0.1), (0.95, 0.1, 0.25), 0.07)
    vleaf(x, B3, D(-30), (0.95, 0.1, 0.25), 0.45, 0.2, rise=0.1, droop=0.3, th=0.05, n=4, r0=0.02, shape=lanc)
