# WADDLE - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: PENGUIN CALLA LILY (plant first: a giant calla whose navy spathe is a penguin body - white belly front,
# orange spadix = beak, eyes on the spathe, curled spathe tip = crest, navy flipper bracts). Pot = igloo pot of ice
# bricks with a door and icicles; stem = navy stalk with a white belly stripe and ice rings; bloom = penguin calla +
# two small white callas, ice-crystal crown and orbiting snowflakes (T3); leaves = teal arrow-heart calla leaf with
# white speckles; fruits = closed calla buds = baby penguins; frond = ice-crystal fan with navy feather leaves; vines =
# icy vines with icicles and mini white callas. Seed = penguin egg with peeking face + spinning snowflake ring.
import math
from mathutils import Vector, Matrix
from pbase import *

WHITE, NAVY, ORANGE, ICE, TEAL, ICE2 = (0.96, 0.97, 1.0), (0.10, 0.13, 0.26), (1.0, 0.55, 0.10), (0.55, 0.82, 1.0), \
    (0.10, 0.48, 0.60), (0.80, 0.92, 1.0)
THEME = {
    'name': 'waddle',
    'colors': {'Body': WHITE, 'Body2': NAVY, 'Body3': ORANGE, 'Body4': ICE, 'Dark': (0.05, 0.06, 0.11),
               'Ring1': ICE, 'Ring2': WHITE},
    'slot_colors': {
        'legs': {'Body': ICE2, 'Body2': ICE, 'Body3': ORANGE, 'Body4': WHITE},
        'arms': {'Body': TEAL, 'Body2': WHITE, 'Body3': ORANGE, 'Body4': ICE},
        'torso': {'Body': NAVY, 'Body2': WHITE, 'Body3': ORANGE, 'Body4': ICE},
        'wings': {'Body': NAVY, 'Body2': WHITE, 'Body3': ORANGE, 'Body4': ICE},
    },
}
BODY = [(0.0, 0.3), (0.35, 0.56), (0.8, 0.86), (1.2, 0.95), (1.5, 0.84), (1.75, 0.55), (1.9, 0.18)]


def calla(x, R, c, M, s, spathe=B, spadix=B3):
    """small white calla: funnel spathe along local +Y, open-looking front lip, orange spadix"""
    f = x.sub(M, c, s)
    lathe(f, spathe, (0, 0, 0), [(0.0, 0.08), (0.4, 0.22), (0.8, 0.38), (1.0, 0.42)], n=8)
    f.blade(spathe, (0, 0.9, -0.3), (0, 1.45, -0.55), 0.55, th=0.06, up=(0, 0.4, 1), mid=0.35, base=0.8)
    f.ring(spathe, (0, 1.0, 0), 0.3, 0.46, 0.08, n=8)
    horn(f, GL if R.at(2) else spadix, [(0, 0.5, 0.02), (0, 0.95, 0.08), (0, 1.25, 0.15)], 0.1, 0.04, n=5, seg=3)


def penguin(x, R, c, s, big=False):
    """penguin face bud: navy body along +Y, white belly front, eyes, orange beak"""
    f = x.sub(None, c, s)
    lathe(f, B2, (0, 0, 0), [(y * 0.62, r) for (y, r) in BODY], n=10)
    puff(f, B, (0, 0.5, 0.32), 0.48, ry=0.25, n=10, M=Rx(D(90)))
    for sd in (1, -1):
        puff(f, B, (0.16 * sd, 0.88, 0.36), 0.15, ry=0.06, n=6, M=Rx(D(75)))
        puff(f, DK, (0.16 * sd, 0.9, 0.42), 0.07, ry=0.04, n=6, M=Rx(D(75)))
        f.blade(B2, (0.5 * sd, 0.6, 0.0), (0.72 * sd, 0.15, 0.05), 0.24, th=0.06, up=(1, 0, 0.2))
    horn(f, B3, [(0, 0.78, 0.45), (0, 0.76, 0.62)], 0.09, 0.0, n=4, seg=2)


def legs(x, R):                                   # POT: igloo of ice bricks, door, icicles
    prof = [(0.0, 1.05, B), (0.3, 1.2, B), (1.5, 1.27, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.4, clumps=B4)
    for row in range(5):                                                      # staggered ice-brick courses
        y0 = 0.45 + 0.42 * row; rr = 1.22 + 0.016 * row; off = 13 if row % 2 else 0
        for i, f in enumerate(x.around(6, -81 + off, 81 + off)):
            if abs(-81 + off + 162 * (i + 0.5) / 6) > 75: continue
            f.b(B4 if (i + row) % 3 == 0 else B, rr - 0.04, rr + 0.05 + 0.02 * ((i + row) % 2), y0 + 0.03, y0 + 0.37, -0.26, 0.26)
    x.hb(DK, 0.32, 0.5, 1.55, 1.18, 1.36)                                     # igloo door (half)
    x.hb(B4, 0.42, 1.55, 1.72, 1.16, 1.4)
    for f in x.around(5, -80, 80):                                            # icicles
        f.shard(B4, (1.36, 2.6, 0), (1.38, 2.15, 0), 0.07, n=4, tip=0.7)
    lathe(x, B3, (0.7, SOIL_Y + 0.08, -0.35), [(0.0, 0.0), (0.12, 0.09), (0.3, 0.1), (0.42, 0.0)], n=6, M=Rz(D(-90)))   # fish
    x.hull(B3, [(0.78, SOIL_Y + 0.08, -0.35), (0.95, SOIL_Y + 0.2, -0.35), (0.95, SOIL_Y - 0.02, -0.35), (0.95, SOIL_Y + 0.2, -0.3), (0.95, SOIL_Y - 0.02, -0.3)])
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.33, 2.0, 0), (0.04, 0.06, 0.06))


def torso(x, R):                                  # STEM: navy stalk, white belly stripe, ice rings
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B), n=8, collar=B4)
    for i, y in enumerate((2.95, 3.45, 3.95, 4.45, 4.95, 5.45)):
        puff(x, B2, (0, y, 0.3), 0.2 - 0.01 * i, ry=0.08, n=6, M=Rx(D(90)))
    for y in (3.7, 4.7): x.ring(B4, (0, y, 0), 0.3, 0.43, 0.1, n=8)
    for (sd, y) in ((1, 3.95), (-1, 4.9)):
        x.st(B, (0.25 * sd, y - 0.2, -0.05), (0.55 * sd, y + 0.1, 0.0), 0.07, 0.07)
        calla(x, R, (0.58 * sd, y + 0.08, 0.0), Rz(D(-25 * sd)), 0.42, spathe=B2)


def head(x, R):                                   # BLOOM: penguin calla
    neck(x, R, B2)
    lathe(x, B2, (0, 6.18, 0), BODY, n=12)                                     # navy spathe body
    puff(x, B, (0, 6.95, 0.5), 0.66, ry=0.42, n=12, M=Rx(D(84)))              # white belly
    for sd in (1, -1):
        puff(x, B, (0.25 * sd, 7.62, 0.55), 0.24, ry=0.1, n=8, M=Rx(D(65)))   # white eye patches
        eyeball(x, (0.25 * sd, 7.64, 0.66), 0.14, look=(0.2 * sd, 0.05, 1), white=B, iris=DK, pupil=EY)
        x.blade(B2, (0.8 * sd, 7.25, 0.0), (1.25 * sd, 6.45, 0.25), 0.55, th=0.1, up=(1, 0.2, 0.15), mid=0.4, base=0.7)   # flipper bracts
        x.blade(B, (0.86 * sd, 7.12, 0.08), (1.18 * sd, 6.6, 0.28), 0.3, th=0.12, up=(1, 0.2, 0.15), mid=0.4, base=0.6)
        calla(x, R, (1.2 * sd, 7.0, -0.45), Rz(D(-35 * sd)) @ Rx(D(-10)), 0.75)  # side white callas
        x.st(B2, (0.6 * sd, 6.6, -0.3), (1.2 * sd, 7.0, -0.45), 0.08, 0.08)
    horn(x, GL if R.at(2) else B3, [(0, 7.42, 0.78), (0, 7.45, 1.15), (0, 7.4, 1.45)], 0.15, 0.03, n=6, seg=4)   # spadix beak
    for t in (0.92, 1.12, 1.3): x.bc(B3, (0, 7.5, t), 0.04)
    horn(x, B2, [(0, 7.84, -0.1), (0, 8.0, -0.5), (0, 7.95, -0.85), (0, 7.78, -0.95)], 0.18, 0.04, n=6, seg=5)     # curled spathe tip
    if R.at(3):
        for i in range(7):                                                    # ice-crystal crown
            a = D(200 + 140 * i / 6); r = 0.5
            x.shard(B4, (r * math.cos(a), 7.92, r * math.sin(a) + 0.05), (0.62 * math.cos(a), 8.18 - 0.08 * abs(i - 3) / 3, 0.62 * math.sin(a) + 0.05), 0.07, n=4, tip=0.5)
        orbit(x, (0, 7.5, -0.1), 1.82, 10, M=Rx(D(12)), kinds=(B4, GL, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: teal arrow-heart calla leaf, white speckles
    petiole(x, R, B, to=(0.9, 5.65, 0.1))
    heart(x, B, (0.88, 5.7, 0.12), 1.85, 0.95, Ry(D(-10)) @ Rx(D(18)), rise=0.35, droop=0.85, vein=B4, th=0.1)
    rnd = [(0.45, 0.2), (0.7, -0.25), (0.95, 0.15), (1.2, -0.12), (0.55, -0.05), (1.35, 0.2), (0.8, 0.32)]
    f = x.sub(Ry(D(-10)) @ Rx(D(18)), (0.88, 5.7, 0.12))
    for (t, w) in rnd:
        u = t / 1.85; y = 0.35 * u - 0.85 * u * u + 0.07
        f.bc(B2, (t, y, w), (0.05, 0.02, 0.05))
    if R.at(3): motes(x, (1.9, 5.5, 0.2), 0.75, 7, (GL, AC, B4), seed=5, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: baby-penguin calla buds
    to = twig(x, R, B2, to=(1.3, 5.55, 0.0))
    x.tube(B2, [to, (1.8, 5.35, 0.0), (2.3, 5.15, 0.0)], 0.07, 0.05)
    penguin(x, R, (1.3, 5.52, 0.05), 0.62)
    penguin(x, R, (2.3, 5.12, 0.05), 0.52)
    for p_ in ((1.3, 6.25), (2.3, 5.75)): x.shard(B4, (p_[0], p_[1], 0.05), (p_[0], p_[1] + 0.3, 0.05), 0.06, n=4, tip=0.6)
    if R.at(2): puff(x, GL, (1.8, 5.42, 0.0), 0.07, n=6)
    if R.at(3): motes(x, (1.9, 6.3, 0.05), 0.6, 6, (GL, AC, B4), seed=8, size=0.045, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: ice-crystal fan + navy feather leaves
    frond_mount(x, R, B2)
    for i in range(7):
        a = D(60 + 60 * i / 6); L = 1.9 - 0.35 * abs(i - 3) / 3
        d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((0, 4.95, -1.15 - 0.1 * (i % 2)))
        if i % 2 == 0: x.shard(B4, tuple(p + d * 0.2), tuple(p + d * L), 0.14, n=6, tip=0.3)
        else: feather(x, B2, tuple(p + d * 0.2), tuple(p + d * L * 0.95), 0.42, quill=B, n=5)
    x.star(GL if R.at(2) else B, (0, 5.0, -0.95), 0.32, th=0.08, n=6)
    if R.at(3): orbit(x, (0, 5.8, -1.3), 0.85, 6, M=Rx(D(90)), kinds=(GL, B4), size=0.06, shard=True)


def wings(x, R):                                  # VINES: icy vines, icicles, mini white callas
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.7, 7.25, -1.5), (3.05, 7.05, -1.6)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.4, -1.45), (2.55, 4.05, -1.6), (2.95, 3.95, -1.65)], 0.1)):
        c = crv(pts, 8); x.tube(B, pts, r0, 0.05, kinds=(B, B, B4))
        for i in (2, 4, 6): x.shard(B4, tuple(c[i]), (c[i][0], c[i][1] - 0.35, c[i][2]), 0.05, n=4, tip=0.7)
        e = c[-1]; calla(x, R, (e[0], e[1], e[2]), Rz(D(-30)), 0.5, spathe=B2)
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B4), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: penguin egg + spinning snowflake ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.95, 0), [(0.0, 0.0), (0.3, 0.62), (0.8, 0.82), (1.25, 0.76), (1.6, 0.6), (1.82, 0.35), (1.95, 0.0)], n=12,
          kinds=(B, B, B, B, B2, B2))
    for sd in (1, -1):
        puff(x, B, (0.22 * sd, 0.5, 0.62), 0.14, ry=0.05, n=6, M=Rx(D(60)))
        puff(x, DK, (0.22 * sd, 0.52, 0.66), 0.07, ry=0.04, n=6, M=Rx(D(60)))
    horn(x, B3, [(0, 0.35, 0.72), (0, 0.3, 0.95)], 0.1, 0.0, n=4, seg=2)
    if R.at(1): x.st(GL, (-0.3, -0.2, 0.8), (0.3, -0.25, 0.79), 0.05, 0.05)
    torus(x, 'Ring1', (0, 0, 0), 1.18, 0.08, M=Rx(D(90)), n=18, m=5)
    for i in range(6):
        a = 2 * math.pi * i / 6; x.star('Ring2', (1.18 * math.cos(a), 1.18 * math.sin(a), 0.0), 0.2, th=0.06, n=6)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
