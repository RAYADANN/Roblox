# JUMBO - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: COLOSSAL ELEPHANT-EAR PLANT (Colocasia) with a trunk vine. Plant first: the huge heart leaves ARE elephant ears.
# Pot = elephant-foot pot (grey wrinkled skin, ivory toenails, pink/gold howdah blanket); stem = wrinkled grey trunk with
# gold bangles and rolled young leaves; bloom = elephant face bud between two giant heart-leaf ears (pink inner ears,
# glowing veins), curling trunk spadix, ivory tusks, gold tiara with a pink jewel, orbiting gold/pink shards (T3);
# leaves = giant plum elephant-ear leaf with pink veins; fruits = hanging peanut pods; frond = fan of three ear leaves;
# vines = raised trunk vines (wrinkle bands, pink blossom tips). Seed = grey seed with ear leaves, trunk + leaf ring.
import math
from mathutils import Vector, Matrix
from pbase import *

GREY, PINK, IVORY, GOLD, PLUM, TAN = (0.50, 0.55, 0.68), (0.96, 0.42, 0.64), (0.97, 0.93, 0.82), (1.0, 0.76, 0.22), \
    (0.38, 0.16, 0.46), (0.86, 0.64, 0.38)
THEME = {
    'name': 'jumbo',
    'colors': {'Body': GREY, 'Body2': PINK, 'Body3': IVORY, 'Body4': GOLD, 'Dark': (0.10, 0.09, 0.15),
               'Ring1': PINK, 'Ring2': GOLD},
    'slot_colors': {
        'arms': {'Body': PLUM, 'Body2': PINK, 'Body3': IVORY, 'Body4': GOLD},
        'reactor': {'Body': PLUM, 'Body2': PINK, 'Body3': IVORY, 'Body4': GOLD},
        'shoulders': {'Body': GREY, 'Body2': PINK, 'Body3': TAN, 'Body4': GOLD},
    },
}
FACE = Rx(D(90))                     # heart leaf face -> +Z


def ear(x, R, base, a, L, W, k=B, inner=B2, glow=True, droop=0.35):
    """heart-leaf ear in the XY plane (face +Z) pointing at angle a (deg); pink inner heart + glow veins"""
    heart(x, k, base, L, W, Rz(D(a)) @ FACE, rise=0.0, droop=droop, vein=None, th=0.1, n=7)
    b2 = (base[0], base[1], base[2] + 0.07)
    heart(x, inner, b2, L * 0.72, W * 0.66, Rz(D(a)) @ FACE, rise=0.0, droop=droop * 0.6, th=0.08, n=5)
    if glow and R.at(2):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); s = Vector((-d.y, d.x, 0)); p0 = Vector(base) + Vector((0, 0, 0.14))
        for sg in (0,):
            x.st(GL, tuple(p0 + d * 0.12), tuple(p0 + d * L * 0.62 + s * sg * W * 0.2 + Vector((0, 0, -0.05))), 0.04, 0.05, up=(0, 0, 1))


def wrinkles(x, ys, rf, k=DK):
    for y in ys:
        r = rf(y); x.ring(k, (0, y, 0), r - 0.03, r + 0.035, 0.05, n=8)


def legs(x, R):                                   # POT: elephant foot + ivory toenails + howdah blanket
    prof = [(0.0, 1.18, B), (0.3, 1.27, B), (1.5, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=1.6, clumps=B2)
    for f in x.around(3, -62, 62):                                           # toenails
        puff(f, B3, (1.27, 0.34, 0), 0.24, ry=0.07, n=8, M=Rz(D(-90)))
    for y in (0.85, 1.05, 1.25):                                             # skin wrinkles
        x.hring(DK, y - 0.025, y + 0.025, 1.18, 1.265, 12)
    x.hring(B2, 1.9, 2.42, 1.2, 1.33, 12)                                    # howdah blanket
    x.hring(B4, 1.86, 1.94, 1.2, 1.35, 12)
    for f in x.around(6, -84, 84):
        f.shard(B4, (1.34, 1.88, 0), (1.36, 1.62, 0), 0.05, n=4, tip=0.5)     # gold tassels
    for f in x.around(2, -40, 40): puff(f, B4, (1.34, 2.16, 0), 0.13, ry=0.05, n=6, M=Rz(D(-90)))
    if R.at(2):
        for f in x.around(2, -40, 40): puff(f, GL, (1.39, 2.16, 0), 0.06, ry=0.03, n=6, M=Rz(D(-90)))


def torso(x, R):                                  # STEM: wrinkled trunk stem, gold bangles, rolled young leaves
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.44, 0.34, kinds=(B, B), n=8, collar=B4)
    rf = lambda y: 0.44 + (0.34 - 0.44) * (y - 2.5) / 3.45
    wrinkles(x, (3.0, 3.25, 3.5, 4.55, 4.8), rf)
    for y in (3.95, 5.35): x.ring(B4, (0, y, 0), rf(y) - 0.04, rf(y) + 0.07, 0.14, n=8)
    if R.at(2):
        for y in (3.95, 5.35):
            for i in range(4):
                a = math.pi / 4 + i * math.pi / 2; r = rf(y) + 0.08
                x.bc(GL, (r * math.cos(a), y, r * math.sin(a)), 0.04)
    for (sd, y) in ((1, 3.7), (-1, 4.55)):                                    # rolled young leaves (cigars)
        x.st(B, (0.3 * sd, y - 0.25, 0.1), (0.55 * sd, y + 0.1, 0.18), 0.08, 0.08)
        lathe(x, B2, (0.55 * sd, y + 0.05, 0.18), [(0.0, 0.05), (0.15, 0.12), (0.45, 0.1), (0.7, 0.0)], n=6, M=Rz(D(-22 * sd)))


def head(x, R):                                   # BLOOM: elephant-face bud between giant ear leaves
    neck(x, R, B)
    puff(x, B, (0, 6.95, 0.05), 0.64, ry=0.62, n=12)                         # head bud
    puff(x, B, (0, 7.42, 0.08), 0.46, ry=0.3, n=10)                          # brow dome
    for sd in (1, -1):
        ear(x, R, (0.4 * sd, 7.36, -0.18), 90 - 81 * sd, 1.6, 1.5)
        eyeball(x, (0.27 * sd, 7.18, 0.55), 0.15, look=(0.1 * sd, 0, 1), white=B3, iris=DK, pupil=EY)
        x.st(DK, (0.12 * sd, 7.4, 0.55), (0.42 * sd, 7.34, 0.5), 0.07, 0.06)                  # brows
        horn(x, B3, [(0.24 * sd, 6.72, 0.45), (0.4 * sd, 6.42, 0.82), (0.36 * sd, 6.48, 1.2)], 0.09, 0.02, n=6, seg=5)  # tusks
        x.cyl(B4, (0.27 * sd, 6.67, 0.5), 0.1, 0.08, n=6)
    c = horn(x, B, [(0, 6.92, 0.55), (0, 6.55, 0.82), (0, 6.28, 0.98), (0, 6.3, 1.25), (0, 6.55, 1.38), (0, 6.75, 1.3)],
             0.22, 0.08, n=8, seg=10, bands=4, bk=DK)                          # trunk spadix, curled up
    puff(x, B2, tuple(c[-1] + Vector((0, 0.05, 0))), 0.1, n=6)
    x.ring(B4, (0, 7.6, 0.02), 0.36, 0.5, 0.14, n=10)                          # gold tiara
    for i in range(5):
        a = D(30 + 30 * i); p = Vector((0.45 * math.cos(a), 7.62, 0.45 * math.sin(a) + 0.02))
        x.shard(B4, tuple(p), tuple(p + Vector((0, 0.3 if i == 2 else 0.2, 0.03))), 0.05, n=4, tip=0.5)
    x.shard(GL if R.at(1) else B2, (0, 7.5, 0.47), (0, 7.5, 0.66), 0.1, n=6, tip=0.4, btip=0.3)   # pink jewel
    if R.at(3):
        orbit(x, (0, 7.45, -0.25), 1.72, 9, M=Rx(D(12)), kinds=(GL, B4, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: giant elephant-ear leaf
    petiole(x, R, B, to=(0.7, 5.55, 0.1))
    heart(x, B, (0.7, 5.55, 0.15), 2.2, 1.75, Rz(D(-24)) @ Rx(D(72)), rise=0.15, droop=0.7, vein=B2, th=0.1, n=8)
    if R.at(2):
        d = Vector((math.cos(D(-24)), math.sin(D(-24)), 0))
        x.st(GL, (0.8, 5.62, 0.33), tuple(Vector((0.8, 5.62, 0.3)) + d * 1.45 + Vector((0, 0, -0.32))), 0.045, 0.05, up=(0, 0.35, 1))
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def peanut(x, R, top, h, r):
    prof = [(0.0, 0.0), (0.12, 0.8), (0.28, 0.98), (0.45, 0.72), (0.6, 0.9), (0.8, 0.86), (0.95, 0.45), (1.0, 0.0)]
    lathe(x, B3, (top[0], top[1] - h, top[2]), [(y * h, q * r) for (y, q) in prof], n=8, lobes=4, dent=0.08)
    x.cyl(B, (top[0], top[1] - 0.02, top[2]), r * 0.35, 0.08, n=6)


def shoulders(x, R):                              # FRUITS: hanging peanut pods
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.95, 0.3), ((2.4, 6.55, 0.05), 0.8, 0.26)):
        b = hang(x, B, p, 0.12, 0.05); peanut(x, R, b, h, r)
        if R.at(2): puff(x, GL, (b[0], b[1] - h * 0.45, b[2] + r * 0.72), r * 0.16, ry=r * 0.07, n=6, M=Rx(D(90)))
    lathe(x, B2, (1.9, 6.72, 0.05), [(0.0, 0.05), (0.08, 0.14), (0.2, 0.0)], n=6)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: fan of three ear leaves
    frond_mount(x, R, B)
    for (a, L, W, dz) in ((90, 2.0, 1.25, 0.0), (64, 1.45, 0.95, 0.06), (116, 1.45, 0.95, 0.06)):
        heart(x, B, (0, 4.85, -1.3 - dz), L, W, Rz(D(a)) @ FACE, rise=0.0, droop=0.3, vein=B2, th=0.1, n=7)
    puff(x, B4, (0, 4.85, -1.18), 0.22, ry=0.12, n=8, M=FACE)
    if R.at(2): x.st(GL, (0, 5.0, -1.2), (0, 6.4, -1.32), 0.05, 0.06, up=(0, 0, 1))
    if R.at(3): orbit(x, (0, 5.8, -1.45), 0.85, 6, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: raised trunk vines with pink blossoms
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.3, -1.1), (2.1, 7.0, -1.35), (2.7, 7.45, -1.5), (3.15, 7.3, -1.55), (3.2, 6.95, -1.55), (2.95, 6.85, -1.5)], 0.17),
                      ([s, (1.3, 5.2, -1.25), (2.1, 4.5, -1.45), (2.75, 4.2, -1.6), (3.15, 4.4, -1.65), (3.1, 4.75, -1.62)], 0.14)):
        c = horn(x, B, pts, r0, 0.06, n=7, seg=11, bands=5, bk=DK)
        e = c[-1]
        for i in range(5):
            a = D(72 * i); x.st(B2, tuple(e), tuple(Vector(e) + Vector((0.2 * math.cos(a), 0.2 * math.sin(a), 0.05))), 0.12, 0.05, up=(0, 0, 1))
        puff(x, B4, tuple(Vector(e) + Vector((0, 0, 0.06))), 0.07, n=6)
        if R.at(2): puff(x, GL, tuple(c[5] + Vector((0, 0.16, 0))), 0.07, n=6)
    if R.at(3): motes(x, (2.3, 5.7, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: grey seed with ear leaves, trunk, tusks + leaf ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.6), (0.7, 0.8), (1.3, 0.72), (1.8, 0.42), (2.05, 0.0)], n=12)
    for sd in (1, -1):
        heart(x, B2, (0.45 * sd, 0.55, -0.15), 0.62, 0.62, Rz(D(90 - 70 * sd)) @ FACE, rise=0.0, droop=0.15, th=0.08, n=5)
        eyeball(x, (0.24 * sd, 0.42, 0.62), 0.16, look=(0, 0.05, 1), white=B3, iris=DK, pupil=EY)
        horn(x, B3, [(0.18 * sd, 0.05, 0.7), (0.3 * sd, -0.2, 0.92), (0.26 * sd, -0.12, 1.12)], 0.07, 0.02, n=5, seg=4)
    horn(x, B, [(0, 0.2, 0.72), (0, -0.15, 0.9), (0, -0.4, 1.05), (0, -0.3, 1.25), (0, -0.1, 1.25)], 0.15, 0.06, n=6, seg=7, bands=3, bk=DK)
    x.ring(B4, (0, 1.0, 0), 0.22, 0.34, 0.1, n=8)
    if R.at(1): x.shard(GL, (0, 1.05, 0.0), (0, 1.4, 0.0), 0.09, n=6, tip=0.45, btip=0.2)
    for i in range(6):                                                       # Ring1: heart leaves in the XY plane
        a = 2 * math.pi * i / 6 + 0.26
        heart(x, 'Ring1', (0.98 * math.cos(a), 0.98 * math.sin(a), 0), 0.42, 0.4, Rz(a) @ FACE, rise=0.0, droop=0.0, th=0.07, n=4)
    torus(x, 'Ring2', (0, 0, 0), 0.98, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
