# MAJESTY - Overflow components (rank 9, T1), seed Overflow (rank 9, T1).
# Idea: golden king protea crown. Plant first: a huge king protea (wide bowl of pointed pink bracts around a cream
# fuzzy dome); the royalty is the gold crown rising from the dome, velvet + ermine pot and gold trims.
# Pot = crimson velvet pot with ermine rim and gold jewels, stem = woody protea stem with leathery leaves and a gold
# ring, bloom = big open king protea + gold crown, leaves = leathery oval leaves with gold edges, fruits = nodding protea
# buds with tiny crowns, frond = throne-back fan of pointed bracts, vines = crimson sash vine with gold tassels and a
# small protea. Seed = cream seed with a crown and a spinning gold laurel ring (Ring1).
import math
from mathutils import Vector
from pbase import *

PINK, ROSE, CREAM, GOLD, VELVET, LEAF, LEAF2, ERMINE = (0.96, 0.52, 0.62), (0.82, 0.24, 0.42), (0.99, 0.92, 0.80), (1.0, 0.78, 0.22), (0.58, 0.07, 0.18), (0.30, 0.52, 0.34), (0.46, 0.66, 0.42), (0.98, 0.97, 0.95)
SOILC, INK = (0.20, 0.13, 0.10), (0.10, 0.08, 0.10)
THEME = {
    'name': 'majesty',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ROSE, 'Body4': GOLD, 'Dark': SOILC, 'Ring1': GOLD},
    'slot_colors': {
        'legs': {'Body': VELVET, 'Body2': ERMINE, 'Body3': GOLD, 'Body4': PINK, 'Dark': INK},
        'head': {'Body': PINK, 'Body2': ROSE, 'Body3': CREAM, 'Body4': GOLD},
        'shoulders': {'Body': PINK, 'Body2': ROSE, 'Body3': CREAM, 'Body4': GOLD},
        'reactor': {'Body': PINK, 'Body2': ROSE, 'Body3': CREAM, 'Body4': GOLD},
        'wings': {'Body': VELVET, 'Body2': PINK, 'Body3': CREAM, 'Body4': GOLD},
        'core': {'Body': CREAM, 'Body2': VELVET, 'Body3': PINK, 'Body4': GOLD},
    },
}
oval = lambda t: max(0.25, math.sin(math.pi * (0.08 + 0.88 * t))) ** 0.7


def crown(x, c, r, h, k=B4, jewel=B2, n=5, M=None, glow=False):
    """gold crown: band + n points with ball tips + jewels; base centred at c (local +Y up)"""
    f = x.sub(M, c)
    f.ring(k, (0, h * 0.15, 0), r * 0.82, r, h * 0.3, n=max(8, 2 * n))
    for i in range(n):
        a = 2 * math.pi * i / n + math.pi / 2; ca, sa = math.cos(a), math.sin(a)
        f.hull(k, [(r * 0.9 * math.cos(a + s_ * math.pi / n * 0.8), h * 0.25, r * 0.9 * math.sin(a + s_ * math.pi / n * 0.8)) for s_ in (-1, 1)] +
               [(r * 0.8 * math.cos(a + s_ * math.pi / n * 0.8), h * 0.25, r * 0.8 * math.sin(a + s_ * math.pi / n * 0.8)) for s_ in (-1, 1)] +
               [(r * 1.02 * ca, h, r * 1.02 * sa), (r * 0.94 * ca, h, r * 0.94 * sa)])
        f.ball(GL if glow else k, (r * 1.0 * ca, h + 0.06, r * 1.0 * sa), 0.07 + 0.03 * r, n=6)
        f.bc(jewel, (r * 1.0 * math.cos(a + math.pi / n), h * 0.15, r * 1.0 * math.sin(a + math.pi / n)), 0.05 + 0.04 * r)


def protea(x, R, c, M, s, br=(B, B2), dome=B3, tip=B4, crown_on=True):
    """king protea facing local +Y: 3 rings of pointed bracts + fuzzy cream dome (+ crown)"""
    petal_ring(x, c, M, 9, 0.5 * s, 1.3 * s, 0.5 * s, kinds=(br[0],), th=0.1, cup=0.85 * s, seg=4, mid=0.35, tip=0.05,
               tipk=br[1], rot=0.0)
    petal_ring(x, c, M, 9, 0.4 * s, 0.95 * s, 0.42 * s, kinds=(br[1],), th=0.1, cup=0.95 * s, seg=3, mid=0.35, tip=0.05,
               tipk=br[0], rot=math.pi / 9, lift=0.08 * s)
    petal_ring(x, c, M, 7, 0.35 * s, 0.55 * s, 0.32 * s, kinds=(br[0],), th=0.08, cup=0.7 * s, seg=2, mid=0.4, tip=0.08,
               lift=0.2 * s)
    f = x.sub(M, c)
    f.vball(dome, (0, 0.38 * s, 0), (0.55 * s, 0.38 * s, 0.55 * s), n=4)
    for i in range(10):                                                         # fuzzy dome tufts
        a = 2 * math.pi * i / 10; r = 0.36 * s
        f.bc(dome, (r * math.cos(a), 0.62 * s, r * math.sin(a)), 0.06 * s + 0.02)
    if crown_on: crown(f, (0, 0.6 * s, 0), 0.38 * s, 0.6 * s, k=tip, jewel=br[1], glow=R.at(1))
    return f


def legs(x, R):                                   # POT: crimson velvet pot, ermine rim, gold jewels
    prof = [(0.0, 0.9, B3), (0.22, 0.98, B3), (0.4, 0.95, B), (1.6, 1.28, B), (2.4, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.5, rim_out=0.12, band=0.32, clumps=B4)
    x.hring(B3, 2.18, 2.3, 1.28, 1.34, 12)
    for i, f in enumerate(x.around(7, -84, 84)):                                     # ermine spots
        f.b(DK, 1.4, 1.44, RIM_Y - 0.36 + 0.14 * (i % 2), RIM_Y - 0.2 + 0.14 * (i % 2), -0.04, 0.04)
    for i, f in enumerate(x.around(3, -60, 60)):                                     # gold fleur jewels
        f.b(B3, 1.24, 1.32, 1.05, 1.65, -0.08, 0.08)
        f.b(B3, 1.24, 1.32, 1.28, 1.42, -0.24, 0.24)
        f.bc(B4, (1.33, 1.35, 0), (0.06, 0.1, 0.1))
    for (px, pz) in ((0.55, 0.5), (0.9, -0.3)): x.b(B4, px - 0.1, px + 0.1, SOIL_Y, SOIL_Y + 0.05, pz - 0.15, pz + 0.15)


def torso(x, R):                                  # STEM: woody protea stem, leathery leaves, gold ring
    pts = [(0, 2.5, 0), (0.08, 3.6, 0.04), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B, B2), n=8, collar=B4)
    for y in (4.2,): x.ring(B4, (0, y, 0), 0.34, 0.46, 0.14, n=8)
    for i, (y, a) in enumerate(((3.2, 20), (3.6, 150), (4.7, 260), (5.2, 60), (3.9, 300))):
        vleaf(x, B2 if i % 2 else B, D(a), (0, y, 0), 0.65, 0.34, rise=0.5, droop=0.2, n=4, r0=0.25, shape=oval, tipk=B3)


def head(x, R):                                   # BLOOM: big open king protea + gold crown
    neck(x, R, B4)
    x.cyl(B2, (0, 6.32, 0), 0.4, 0.16, n=9)
    protea(x, R, (0, 6.5, -0.05), Rx(D(23)), 1.0)


def arms(x, R):                                   # LEAVES: leathery oval leaves with gold edges
    to = petiole(x, R, B, to=(0.85, 5.55, 0.05))
    for (yaw, L, W, rise, droop, roll, k) in ((-10, 2.1, 0.95, 0.4, 0.85, 25, B), (-42, 1.35, 0.6, 0.45, 0.65, 15, B2), (30, 1.3, 0.58, 0.7, 0.35, -10, B2)):
        f = vleaf(x, k, D(yaw), to, L, W, rise=rise, droop=droop, n=7, r0=0.0, shape=oval, rib=B4 if R.at(1) else B2, roll=D(roll), tipk=B3)
    x.ring(B4, (0.85, 5.55, 0.05), 0.12, 0.2, 0.12, n=6)


def shoulders(x, R):                              # FRUITS: nodding protea buds with tiny crowns
    to = twig(x, R, B4, to=(1.45, 6.6, 0.05))
    x.tube(B4, [to, (1.95, 6.78, 0.1), (2.45, 6.6, 0.12)], 0.07, 0.05)
    for (top, s, L) in (((1.45, 6.6, 0.05), 0.55, 0.35), ((2.45, 6.6, 0.12), 0.42, 0.25)):
        b = hang(x, B4, top, L, w=0.05)
        c = (b[0], b[1] - 0.08, b[2])
        for j in range(8):                                                          # closed bract cone pointing down
            a = 2 * math.pi * j / 8
            x.hull(B if j % 2 else B2, [(c[0] + 0.25 * s * math.cos(a + d_), c[1], c[2] + 0.25 * s * math.sin(a + d_)) for d_ in (-0.4, 0.4)] +
                   [(c[0] + 0.85 * s * math.cos(a + d_), c[1] - 0.9 * s, c[2] + 0.85 * s * math.sin(a + d_)) for d_ in (-0.35, 0.35)] +
                   [(c[0] + 0.95 * s * math.cos(a), c[1] - 1.2 * s, c[2] + 0.95 * s * math.sin(a))])
        x.vball(B3, (c[0], c[1] - 1.05 * s, c[2]), (0.62 * s, 0.32 * s, 0.62 * s), n=4)
        crown(x, (c[0], c[1] - 1.35 * s, c[2]), 0.32 * s, 0.4 * s, M=Rz(math.pi), k=B4, jewel=B2, glow=R.at(1))


def reactor(x, R):                                # FROND: throne-back fan of pointed bracts
    b = frond_mount(x, R, B4)
    for j, (n, L, W, z, k, tk) in enumerate(((7, 2.35, 0.62, -1.2, B2, B4), (5, 1.65, 0.55, -1.08, B, B3))):
        for i in range(n):
            a = D(70 + 40 * i / (n - 1)); d = Vector((math.cos(a), math.sin(a), 0)); p0 = Vector((0, 4.55, z - 0.05 * (i % 2)))
            x.blade(k, tuple(p0 + d * 0.15), tuple(p0 + d * L), W, th=0.1, up=(0, 0, -1), mid=0.5, base=0.4)
            x.blade(tk, tuple(p0 + d * (L * 0.72) + Vector((0, 0, 0.07))), tuple(p0 + d * (L + 0.02) + Vector((0, 0, 0.07))), W * 0.5, th=0.08, up=(0, 0, -1), mid=0.2, base=0.95)
    x.vball(B3, (0, 4.6, -1.0), (0.38, 0.3, 0.2), n=4)
    x.bc(GL if R.at(1) else B4, (0, 4.6, -0.78), (0.12, 0.12, 0.05))


def wings(x, R):                                  # VINES: crimson sash vine, gold tassels, small protea
    s = vine_root(x, R, B4)
    c = crv([s, (1.3, 6.2, -1.35), (2.0, 6.6, -1.6), (2.7, 6.2, -1.85), (3.1, 5.6, -1.9)], 14)
    for i in range(14):                                                              # velvet sash with gold edge
        a, b = c[i], c[i + 1]; tw = math.sin(i * 0.5) * 0.5
        x.st(B, tuple(a), tuple(b + (b - a) * 0.15), 0.42, 0.07, up=(0, math.cos(tw), math.sin(tw)))
        if i % 2 == 0: x.st(B4, tuple(a + Vector((0, 0.2, 0))), tuple(b + Vector((0, 0.2, 0))), 0.06, 0.09, up=(0, math.cos(tw), math.sin(tw)))
    for p in (tuple(c[5]), tuple(c[14])):                                            # gold tassels
        x.st(B4, p, (p[0], p[1] - 0.4, p[2]), 0.05, 0.05)
        x.cyl(B4, (p[0], p[1] - 0.55, p[2]), 0.1, 0.3, n=6, r2=0.16)
    x.tube(B4, [s, (1.4, 6.6, -1.2), (2.1, 7.2, -1.4)], 0.07, 0.05)
    protea(x, R, (2.1, 7.2, -1.4), Rz(D(-25)) @ Rx(D(-20)), 0.42, br=(B2, B2), dome=B3, tip=B4)
    if R.at(1):
        for p in (tuple(c[3]), tuple(c[9])): x.bc(GL, (p[0], p[1] + 0.05, p[2] + 0.06), 0.06)


def core(x, R):                                   # SEED: crowned cream seed + spinning gold laurel ring
    seed_base(x, R, DK)
    x.ball(B, (0, -0.2, 0), (0.75, 0.9, 0.72), n=12)
    x.ring(B2, (0, -0.35, 0), 0.7, 0.8, 0.24, n=12)
    for i in range(4): x.bc(B4, (0.8 * math.cos(math.pi / 4 + i * math.pi / 2), -0.35, 0.8 * math.sin(math.pi / 4 + i * math.pi / 2)), 0.07)
    crown(x, (0, 0.55, 0), 0.45, 0.55, k=B4, jewel=B2, glow=R.at(1))
    for i in range(18):                                                              # laurel ring (Ring1, XY plane)
        t0 = 2 * math.pi * i / 18; t1 = 2 * math.pi * (i + 1) / 18; r = 1.22
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
        a = (t0 + t1) / 2
        for sg in (-1, 1):
            p = Vector((r * math.cos(a), r * math.sin(a), 0)); q = p + Vector((math.cos(a + sg * 0.9), math.sin(a + sg * 0.9), 0)) * 0.2
            x.blade('Ring1', tuple(p), tuple(q), 0.12, th=0.05, up=(0, 0, 1))
