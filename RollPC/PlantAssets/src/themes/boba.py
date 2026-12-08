# BOBA - Cracked components (rank 6, T1), seed Supercharged (rank 5, T0).
# Idea: bubble-tea plant = tea camellia whose berries are tapioca pearls. Pot = milk-tea cup with pearls at the bottom,
# lid ring and pink sleeve, stem = tea stem with a striped pink straw stuck beside it, bloom = open cream camellia with a
# dome of tapioca pearls in the centre, leaves = glossy serrated tea leaves, fruits = hanging tapioca-pearl bunches,
# frond = tea-leaf fan with a big striped straw, vines = tendril with pearl bubbles. Seed = tapioca pearl with milk splash.
import math
from pbase import *

MILK, CREAM, TEA, TEA2, PEARL, PINK = (0.86, 0.68, 0.50), (1.0, 0.95, 0.86), (0.30, 0.60, 0.26), (0.52, 0.78, 0.34), (0.20, 0.11, 0.08), (1.0, 0.45, 0.66)
SOILC = (0.24, 0.15, 0.10)
THEME = {
    'name': 'boba',
    'colors': {'Body': TEA, 'Body2': TEA2, 'Body3': PEARL, 'Body4': PINK, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': MILK, 'Body2': CREAM, 'Body3': PEARL, 'Body4': PINK},
        'torso': {'Body': TEA, 'Body2': TEA2, 'Body3': PINK, 'Body4': CREAM},
        'head': {'Body': CREAM, 'Body2': (1.0, 0.78, 0.84), 'Body3': PEARL, 'Body4': TEA},
        'shoulders': {'Body': PEARL, 'Body2': CREAM, 'Body3': TEA, 'Body4': (0.40, 0.24, 0.14)},
        'reactor': {'Body': TEA, 'Body2': TEA2, 'Body3': PINK, 'Body4': CREAM},
        'wings': {'Body': TEA, 'Body2': PEARL, 'Body3': TEA2, 'Body4': CREAM},
        'core': {'Body': PEARL, 'Body2': CREAM, 'Body3': TEA, 'Body4': PINK},
    },
}
serr = lambda t: max(0.2, math.sin(math.pi * (0.1 + 0.85 * t))) * (0.88 + 0.12 * (int(t * 8) % 2))


def pearl(x, c, r, k=B, hi=B2):
    x.ball(k, c, r, n=6)
    x.bc(hi, (c[0] - r * 0.35, c[1] + r * 0.45, c[2] + r * 0.62), (r * 0.18, r * 0.18, r * 0.12))


def straw(x, a, b, w, k1, k2, n=6):
    a = Vector(a); b = Vector(b)
    for i in range(n):
        p0 = a.lerp(b, i / n); p1 = a.lerp(b, (i + 1) / n)
        x.st(k1 if i % 2 == 0 else k2, tuple(p0), tuple(p1), w, w)


def legs(x, R):                                   # POT: milk-tea cup
    prof = [(0.0, 1.0, B), (0.15, 1.04, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.2, rim_out=0.08, band=1.5, clumps=B3)
    x.hring(B2, 2.25, 2.4, 1.27, 1.33, 12)                                       # lid seam
    x.hring(B4, 1.05, 1.42, 1.15, 1.22, 12)                                      # pink sleeve
    for f in x.around(3, -70, 70): f.b(B2, 1.18, 1.24, 1.15, 1.32, -0.14, 0.14)  # sleeve stickers
    for row, (y, rr) in enumerate(((0.3, 1.04), (0.62, 1.08))):                  # tapioca pearls in the cup
        for i, f in enumerate(x.around(5 - row, -84 + 12 * row, 84 - 12 * row)):
            f.ball(B3, (rr + 0.02, y, 0), (0.17, 0.17, 0.17), n=6)
    x.hcyl(B2, 0.0, 0.05, 0.85, 0.95)


def torso(x, R):                                  # STEM: tea stem + striped pink straw
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B2)
    straw(x, (0.42, 2.45, 0.36), (0.78, 5.7, 0.6), 0.2, B3, B4, n=8)
    x.st(B3, (0.78, 5.7, 0.6), (0.72, 5.95, 0.62), 0.2)
    for (a, y) in ((2.2, 3.7), (4.3, 4.6), (1.0, 5.2)):
        f = x.sub(Ry(a), (0, y, 0))
        vleaf(f, B2, 0, (0.28, 0, 0), 0.6, 0.36, rise=0.25, droop=0.12, th=0.07, n=4, r0=0.0, pitch=D(20), shape=serr, rib=B)


def head(x, R):                                   # BLOOM: open camellia with a pearl dome
    neck(x, R, B4)
    x.cyl(B4, (0, 6.32, 0), 0.3, 0.2, n=8, r2=0.5)
    for (r, y, H, W, lean, off, k) in ((0.4, 6.36, 0.85, 1.0, 0.85, 0, B), (0.26, 6.45, 0.8, 0.85, 0.55, 36, B2)):
        for i in range(5):
            a = D(90 + 72 * i + off)
            f = x.sub(Ry(-a), (r * math.cos(a), y, r * math.sin(a)))
            cup_petal(f, k, H, W, lean, n=5, th=0.13, tipk=B2 if k == B else B)
    x.cyl(B4, (0, 6.65, 0), 0.42, 0.3, n=8)
    for j, (rr, y, nn) in enumerate(((0.38, 6.88, 6), (0.2, 7.12, 3))):          # tapioca pearl dome
        for i in range(nn):
            a = 2 * math.pi * i / nn + 0.3 * j
            pearl(x, (rr * math.cos(a), y, rr * math.sin(a)), 0.17, k=B3, hi=B)
    pearl(x, (0, 7.32, 0), 0.18, k=B3, hi=B)
    if R.at(1):
        for a in (0.6, 2.7, 4.8): x.bc(GL, (0.52 * math.cos(a), 6.78, 0.52 * math.sin(a)), 0.05)


def arms(x, R):                                   # LEAVES: glossy serrated tea leaves
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    vleaf(x, B, D(-10), to, 1.6, 0.95, rise=0.4, droop=1.2, th=0.12, n=8, r0=0.0, rib=B2, shape=serr, roll=D(30))
    vleaf(x, B2, D(-50), (0.6, 5.45, 0.06), 1.05, 0.6, rise=0.3, droop=0.8, th=0.1, n=6, r0=0.0, rib=B, shape=serr, roll=D(25))
    vleaf(x, B2, D(35), (1.0, 5.6, 0.02), 0.8, 0.45, rise=0.5, droop=0.2, th=0.08, n=5, r0=0.0, shape=serr)


def bunch(x, top, s):
    """grape-like bunch of tapioca pearls hanging under top"""
    cx, cy, cz = top
    x.cyl(B3, (cx, cy - 0.05, cz), 0.1 * s, 0.1, n=6)
    for (rr, dy, n) in ((0.24, -0.25, 5), (0.18, -0.55, 4), (0.0, -0.8, 1)):
        for i in range(n):
            a = 2 * math.pi * i / n + dy
            pearl(x, (cx + rr * s * math.cos(a), cy + dy * s, cz + rr * s * math.sin(a)), 0.17 * s)
    x.ball(B, (cx, cy - 0.4 * s, cz), (0.18 * s, 0.25 * s, 0.18 * s), n=6)


def shoulders(x, R):                              # FRUITS: hanging tapioca-pearl bunches
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.72, 0.1), (2.35, 6.6, 0.12)], 0.06, 0.045)
    bunch(x, hang(x, B3, (1.4, 6.6, 0.05), 0.12), 1.15)
    bunch(x, hang(x, B3, (2.35, 6.6, 0.12), 0.1), 0.9)
    vleaf(x, B3, D(30), (1.9, 6.72, 0.1), 0.6, 0.36, rise=0.3, droop=0.1, th=0.08, n=4, r0=0.0, shape=serr)
    if R.at(1): x.bc(GL, (1.4, 6.38, 0.3), (0.05, 0.05, 0.03))


def reactor(x, R):                                # FROND: tea-leaf fan with a big striped straw
    b = frond_mount(x, R, B)
    fan(x, B, (0, b[1] - 0.1, -1.1), 5, 1.5, 0.7, 64, 116, rib=B2, th=0.1, kinds=(B, B2))
    straw(x, (-0.35, 4.6, -1.35), (0.62, 6.95, -1.45), 0.26, B3, B4, n=9)
    if R.at(1): x.bc(GL, (0, b[1], -1.2), (0.06, 0.06, 0.04))


def wings(x, R):                                  # VINES: tendril with rising pearl bubbles
    s = vine_root(x, R, B)
    p1 = [s, (1.4, 6.4, -1.3), (2.2, 6.8, -1.5), (2.9, 6.6, -1.65), (3.2, 6.1, -1.75)]
    p2 = [s, (1.25, 5.3, -1.4), (1.95, 4.75, -1.7), (2.55, 4.4, -1.9)]
    x.tube(B, p1, 0.09, 0.06); x.tube(B, p2, 0.08, 0.05)
    for p, r in (((3.2, 5.9, -1.75), 0.2), ((3.15, 6.45, -1.5), 0.13), ((2.55, 4.2, -1.9), 0.18), ((2.3, 5.0, -1.75), 0.12), ((1.8, 7.0, -1.45), 0.12)):
        pearl(x, p, r, k=B2, hi=B4)
    for (p, yaw) in (((1.4, 6.4, -1.3), 40), ((2.2, 6.8, -1.5), -50), ((1.95, 4.75, -1.7), 30)):
        vleaf(x, B3, D(yaw), p, 0.6, 0.36, rise=0.3, droop=0.2, th=0.08, n=4, r0=0.03, shape=serr)


def core(x, R):                                   # SEED: tapioca pearl with a milk splash and tea sprout
    x.ball(B, (0, -0.25, 0), (0.95, 0.9, 0.95), n=12)
    x.bc(B2, (-0.35, 0.2, 0.75), (0.16, 0.12, 0.1))
    x.ring(B2, (0, -0.55, 0), 0.7, 1.05, 0.16, n=10)
    for a in (0.4, 1.7, 3.0, 4.3, 5.6): x.ball(B2, (1.05 * math.cos(a), -0.38, 1.05 * math.sin(a)), 0.12, n=6)
    straw(x, (0.3, 0.3, -0.2), (0.62, 1.35, -0.32), 0.18, B4, B2, n=4)
    x.st(B3, (0, 0.6, 0), (0.02, 0.85, 0), 0.1)
    for yaw in (0.3, math.pi - 0.3):
        vleaf(x, B3, yaw, (0.02, 0.82, 0.0), 0.5, 0.36, rise=0.12, droop=0.06, th=0.06, n=3, r0=0.02, pitch=D(25), shape=serr)
