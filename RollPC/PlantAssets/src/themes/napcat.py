# NAPCAT - Supercharged components (rank 5, T0), seed Epic (rank 3).
# Idea: catnip with sleepy cat-ear buds. Pot = woven cat basket with a plush pink cushion rim, stem = square mint stalk
# with heart-leaf pairs (mint family), bloom = sleepy ginger cat-face bud napping in a lavender flower cup, leaves =
# toothed heart-shaped catnip leaves with a little flower spike, fruits = lavender buds with tiny cat ears and closed
# eyes, frond = fan of catnip flower spikes, vines = curling striped cat-tail tendrils.
# Seed = ginger kitten curled up asleep with a catnip sprout between the ears.
import math
from pbase import *

MINT, MINT2, LAV, LAV2 = (0.42, 0.78, 0.48), (0.66, 0.90, 0.60), (0.68, 0.56, 0.95), (0.86, 0.78, 1.0)
GINGER, GINGER2, CREAM, PINK, PLUM = (1.0, 0.60, 0.22), (0.82, 0.38, 0.10), (1.0, 0.91, 0.76), (1.0, 0.56, 0.66), (0.24, 0.17, 0.24)
WICKER, WICKER2 = (0.80, 0.60, 0.38), (0.60, 0.42, 0.24)
THEME = {
    'name': 'napcat',
    'colors': {'Body': MINT, 'Body2': LAV, 'Body3': MINT2, 'Body4': LAV2, 'Dark': PLUM},
    'slot_colors': {
        'legs': {'Body': WICKER, 'Body2': PINK, 'Body3': WICKER2, 'Body4': MINT},
        'head': {'Body': GINGER, 'Body2': CREAM, 'Body3': PINK, 'Body4': LAV},
        'shoulders': {'Body': LAV, 'Body2': LAV2, 'Body3': PINK, 'Body4': MINT},
        'wings': {'Body': GINGER, 'Body2': CREAM, 'Body3': GINGER2, 'Body4': MINT},
        'core': {'Body': GINGER, 'Body2': CREAM, 'Body3': PINK, 'Body4': MINT},
    },
}
heart = lambda t: max(0.14, 1.0 - t ** 1.7) * (0.9 + 0.1 * (int(t * 9) % 2))


def closed_eye(x, c, w, z0, z1):
    """sleepy closed eye: a little downward arc of three bricks"""
    cx, cy = c
    for (dx, dy) in ((-w, 0.035), (0.0, 0.0), (w, 0.035)):
        x.b(DK, cx + dx - w * 0.6, cx + dx + w * 0.6, cy + dy - 0.025, cy + dy + 0.025, z0, z1)


def kittybud(x, c, s):
    cx, cy, cz = c
    x.cyl(B4, (cx, cy - 0.3 * s, cz), 0.12 * s, 0.18 * s, n=6, r2=0.24 * s)
    x.ball(B, (cx, cy, cz), (0.3 * s, 0.28 * s, 0.27 * s), n=8)
    for sd in (1, -1):
        pointy_ear(x, B, (cx + 0.15 * s * sd, cy + 0.14 * s, cz - 0.02 * s), 0.55 * s, sd, inner=B3)
        x.b(DK, cx + sd * 0.1 * s - 0.055 * s, cx + sd * 0.1 * s + 0.055 * s, cy, cy + 0.03 * s, cz + 0.2 * s, cz + 0.29 * s)
    x.bc(B3, (cx, cy - 0.08 * s, cz + 0.26 * s), (0.035 * s, 0.025 * s, 0.025 * s))


def legs(x, R):                                   # POT: woven cat basket with a plush cushion rim
    prof = [(0.0, 1.05, B3), (0.25, 1.15, B), (2.3, 1.3, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.3, rim_out=0.12, band=1.3, clumps=B4)
    for j, y in enumerate((0.55, 0.95, 1.35, 1.75, 2.15)):
        r = 1.15 + 0.15 * (y - 0.25) / 2.05
        for i, f in enumerate(x.around(6, -84 + (7 if j % 2 else -7), 84 + (7 if j % 2 else -7))):
            f.b(B3 if (i + j) % 2 else B, r - 0.03, r + 0.07, y - 0.16, y + 0.16, -0.2, 0.2)
    x.hring(B2, RIM_Y - 0.1, RIM_Y + 0.12, 1.08, 1.46)
    for f in x.around(3, -60, 60): f.bc(B2, (1.42, RIM_Y - 0.14, 0), (0.06, 0.06, 0.08))     # cushion tufts


def torso(x, R):                                  # STEM: square mint stalk with heart-leaf pairs
    pts = [(0, 2.5, 0), (0.04, 3.6, 0), (-0.03, 4.7, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.33, kinds=(B, B, B3), n=4, collar=B3)
    for (y, a) in ((3.35, 0.0), (4.45, math.pi / 2), (5.3, 0.0)):
        for side in (0, math.pi):
            vleaf(x, B if side == 0 else B3, a + side, (0, y, 0), 0.56, 0.46, rise=0.3, droop=0.25, th=0.08, n=4, r0=0.3,
                  shape=heart, rib=B3 if side == 0 else B, pitch=D(15))


def head(x, R):                                   # BLOOM: sleepy ginger cat-face bud in a lavender flower cup
    neck(x, R, B4)
    x.cyl(B4, (0, 6.3, 0), 0.3, 0.2, n=10, r2=0.5)
    hc = (0, 7.15, 0.05)
    x.ball(B, hc, (0.66, 0.52, 0.55), n=10)
    for i in range(7):                                                              # lavender flower cup
        a = D(90 + 360 * i / 7)
        f = x.sub(Ry(-a), (0.32 * math.cos(a), 6.3, 0.32 * math.sin(a)))
        cup_petal(f, B4, 0.55, 0.62, 0.42, n=4, th=0.12)
    for sd in (1, -1):
        pointy_ear(x, B, (0.34 * sd, 7.5, 0.02), 1.1, sd, inner=B3, lean=-0.05)
        closed_eye(x, (0.25 * sd, 7.2), 0.06, 0.52, 0.6)
        x.bc(B3, (0.42 * sd, 7.02, 0.45), (0.08, 0.05, 0.04))                        # blush
        for dy in (0.04, -0.06):                                                    # whiskers
            x.st(DK, (0.24 * sd, 6.98, 0.52), (0.66 * sd, 6.98 + dy * 1.5, 0.46), 0.025)
    x.ball(B2, (0, 6.98, 0.48), (0.26, 0.15, 0.13), n=8)                             # muzzle
    x.bc(B3, (0, 7.06, 0.6), (0.06, 0.04, 0.03))                                    # nose
    for dx in (-0.13, 0.0, 0.13):                                                   # forehead stripes
        x.b(DK, dx - 0.035, dx + 0.035, 7.45, 7.6, 0.36, 0.44 - 0.04 * abs(dx) / 0.13)
    if R.at(1): x.ball(GL, (0, 7.7, 0.0), 0.08, n=6)


def arms(x, R):                                   # LEAVES: toothed heart-shaped catnip leaves
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    vleaf(x, B, D(-10), to, 1.7, 1.2, rise=0.4, droop=1.3, th=0.12, n=8, r0=0.05, rib=B3, shape=heart, roll=D(30))
    vleaf(x, B3, D(-35), (0.85, 5.45, 0.05), 1.2, 0.85, rise=0.3, droop=1.0, th=0.1, n=6, r0=0.05, rib=B, shape=heart, roll=D(25))
    vleaf(x, B, D(30), (0.9, 5.6, 0.0), 0.95, 0.7, rise=0.5, droop=0.5, th=0.1, n=5, r0=0.05, rib=B3, shape=heart, roll=D(15))
    x.st(B, (1.0, 5.6, -0.05), (1.12, 6.3, -0.1), 0.06)                             # little flower spike
    for j, y in enumerate((5.85, 6.02, 6.19, 6.36)):
        x.bc(B2 if j % 2 == 0 else B4, (1.0 + 0.12 * (y - 5.6) / 0.7, y, -0.07), (0.12 - 0.02 * j, 0.06, 0.12 - 0.02 * j))


def shoulders(x, R):                              # FRUITS: lavender buds with cat ears and closed eyes
    to = twig(x, R, B4, to=(1.35, 6.0, 0.08))
    x.tube(B4, [to, (1.9, 6.1, 0.15), (2.45, 5.95, 0.2)], 0.06, 0.045)
    for (p, h, s) in (((1.35, 6.0, 0.08), 0.22, 0.9), ((1.92, 6.1, 0.15), 0.26, 0.75), ((2.45, 5.95, 0.2), 0.2, 0.8)):
        x.st(B4, p, (p[0], p[1] + h, p[2]), 0.06)
        kittybud(x, (p[0], p[1] + h + 0.3 * s, p[2]), s)
    vleaf(x, B4, D(-20), (1.62, 6.03, 0.1), 0.6, 0.45, rise=0.1, droop=0.5, th=0.08, n=4, r0=0.02, shape=heart)


def reactor(x, R):                                # FROND: fan of catnip flower spikes + heart leaves
    b = frond_mount(x, R, B)
    for i, (a, L) in enumerate(((68, 1.75), (79, 2.0), (90, 2.1), (101, 2.0), (112, 1.75))):
        d = (math.cos(D(a)), math.sin(D(a))); z = -1.15 - 0.05 * (i % 2)
        x.st(B, (0.0, 4.75, z), (d[0] * L, 4.75 + d[1] * L, z), 0.08)
        for j in range(5):
            t = 0.45 + 0.13 * j; w = 0.22 - 0.025 * j
            x.bc(B2 if j % 2 == 0 else B4, (d[0] * L * t, 4.75 + d[1] * L * t, z), (w, 0.08, w))
        x.bc(B2, (d[0] * (L + 0.02), 4.75 + d[1] * (L + 0.02), z), 0.07)
    for (a, z) in ((38, -1.02), (142, -1.05)):
        vleaf(x, B3, 0, (0, 4.8, z), 0.8, 0.6, rise=0, droop=0, th=0.08, n=5, r0=0.1, rib=B, shape=heart, M=Rz(D(a)) @ Rx(D(90)))


def wings(x, R):                                  # VINES: curling striped cat-tail tendrils
    s = vine_root(x, R, B4)
    x.tube(B, [s, (1.3, 6.2, -1.3), (2.2, 6.6, -1.55), (2.95, 6.4, -1.7), (3.2, 5.85, -1.75), (2.95, 5.5, -1.75), (2.65, 5.7, -1.7)],
           0.15, 0.1, kinds=(B, B, B3))
    x.ball(B2, (2.62, 5.78, -1.7), 0.16, n=6)
    x.tube(B, [s, (1.2, 5.3, -1.45), (1.85, 4.75, -1.75), (2.45, 4.6, -1.95), (2.7, 4.95, -2.0)], 0.13, 0.09, kinds=(B, B, B3))
    x.ball(B2, (2.72, 5.02, -2.0), 0.14, n=6)
    for (p, yaw) in (((1.0, 5.95, -1.15), 50), ((0.95, 5.5, -1.2), -40)):
        vleaf(x, B4, D(yaw), p, 0.5, 0.42, rise=0.25, droop=0.2, th=0.07, n=4, r0=0.03, shape=heart)


def core(x, R):                                   # SEED: ginger kitten curled up asleep
    x.ball(B, (0, -0.45, -0.1), (1.0, 0.62, 0.85), n=10)
    x.ball(B, (0, 0.18, 0.32), (0.62, 0.5, 0.52), n=10)
    for sd in (1, -1):
        pointy_ear(x, B, (0.3 * sd, 0.5, 0.3), 0.9, sd, inner=B3, lean=-0.05)
        closed_eye(x, (0.24 * sd, 0.2), 0.055, 0.76, 0.84)
        x.bc(B3, (0.4 * sd, 0.04, 0.72), (0.07, 0.04, 0.04))
    x.ball(B2, (0, 0.02, 0.72), (0.24, 0.14, 0.13), n=8)
    x.bc(B3, (0, 0.1, 0.84), (0.05, 0.035, 0.03))
    for dx in (-0.3, 0.0, 0.3):
        x.b(DK, dx - 0.07, dx + 0.07, -0.05, 0.1, -0.85 + 0.2 * abs(dx), -0.6)
    x.tube(B, [(0.92, -0.62, -0.35), (1.05, -0.75, 0.2), (0.65, -0.85, 0.72), (0.05, -0.85, 0.85), (-0.35, -0.8, 0.78)],
           0.17, 0.13, kinds=(B, B, DK))
    x.ball(B2, (-0.4, -0.8, 0.76), 0.16, n=6)
    x.st(B4, (0, 0.6, 0.3), (0.02, 0.95, 0.28), 0.08)
    for yaw in (0, math.pi):
        vleaf(x, B4, yaw, (0.02 * math.cos(yaw), 0.92, 0.28), 0.42, 0.36, rise=0.12, droop=0.08, th=0.06, n=3, r0=0.02, pitch=D(25), shape=heart)
