# EMBER - Root components (rank 10, T1), seed Overflow (rank 9, T1).
# Idea: fire lily (Gloriosa) with ember fruits. Plant first: a big gloriosa whose reflexed red petals with yellow
# margins rise like flames, long spreading stamens; ember fruits = charcoal pods with glowing cracks.
# (Differs from imp = chili + devil horns: here a lily crown of flame petals, charcoal + ember palette.)
# Pot = charcoal brazier with lava cracks and embers, stem = dark stalk with ember knots and a tendril leaf,
# bloom = big flame-petal gloriosa, leaves = lance leaves with curling tendril tips, fruits = cracked ember pods with
# a flame tip, frond = fan of flame leaves, vines = climbing tendrils with small fire lilies. Seed = cracked coal seed
# with a spinning ring of flame tongues (Ring1).
import math
from mathutils import Vector
from pbase import *

RED, ORANGE, YELLOW, CHAR, CHAR2, LEAF, LEAF2 = (0.92, 0.15, 0.10), (1.0, 0.50, 0.10), (1.0, 0.86, 0.26), (0.16, 0.12, 0.12), (0.30, 0.20, 0.18), (0.26, 0.50, 0.22), (0.44, 0.66, 0.26)
SOILC = (0.12, 0.08, 0.07)
THEME = {
    'name': 'ember',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ORANGE, 'Body4': RED, 'Dark': SOILC, 'Ring1': ORANGE},
    'slot_colors': {
        'legs': {'Body': CHAR, 'Body2': CHAR2, 'Body3': ORANGE, 'Body4': YELLOW},
        'torso': {'Body': (0.36, 0.20, 0.14), 'Body2': (0.48, 0.28, 0.16), 'Body3': ORANGE, 'Body4': LEAF},
        'head': {'Body': RED, 'Body2': YELLOW, 'Body3': ORANGE, 'Body4': LEAF},
        'shoulders': {'Body': CHAR, 'Body2': ORANGE, 'Body3': YELLOW, 'Body4': LEAF},
        'reactor': {'Body': RED, 'Body2': ORANGE, 'Body3': YELLOW, 'Body4': LEAF},
        'wings': {'Body': LEAF, 'Body2': RED, 'Body3': YELLOW, 'Body4': ORANGE},
        'core': {'Body': CHAR, 'Body2': CHAR2, 'Body3': ORANGE, 'Body4': YELLOW},
    },
}


def flame(x, k, c, h, w, kinds=None, M=None, n=3):
    """stacked flame tongue (local +Y up): n tapered blades fanned, the middle one tallest"""
    f = x.sub(M, c)
    for i in range(n):
        o = (i - (n - 1) / 2); hh = h * (1.0 - 0.3 * abs(o)); kk = kinds[i % len(kinds)] if kinds else k
        f.blade(kk, (o * w * 0.35, 0, 0.02 * i), (o * w * 0.6, hh, 0.02 * i), w * (1.0 - 0.25 * abs(o)), th=w * 0.4, up=(0, 0, 1), mid=0.3, base=0.7)


def gloriosa(x, R, c, M, s, red=B, edge=B2, mid=B3, stamen=B4):
    """fire lily facing local +Y: yellow-margined reflexed petals rising like flames + spreading stamens"""
    petal_ring(x, c, M, 6, 0.15 * s, 1.45 * s, 0.62 * s, kinds=(edge,), th=0.1, cup=1.25 * s, seg=4, mid=0.45, tip=0.08,
               lift=-0.04, rot=math.pi / 6)
    petal_ring(x, c, M, 6, 0.15 * s, 1.38 * s, 0.46 * s, kinds=(red,), th=0.12, cup=1.25 * s, seg=4, mid=0.45, tip=0.06,
               lift=0.07, rot=math.pi / 6, rib=mid)
    f = x.sub(M, c)
    f.cyl(mid, (0, 0.05, 0), 0.24 * s, 0.24, n=6)
    for i in range(6):                                                              # spreading stamens
        a = 2 * math.pi * i / 6; e = (0.95 * s * math.cos(a), 0.35 * s, 0.95 * s * math.sin(a))
        f.st(stamen, (0, 0.1, 0), e, 0.05, 0.05)
        f.st(edge, (e[0] - 0.1 * math.sin(a), e[1], e[2] + 0.1 * math.cos(a)), (e[0] + 0.1 * math.sin(a), e[1], e[2] - 0.1 * math.cos(a)), 0.07, 0.07)
    f.st(stamen, (0, 0.1, 0), (0.15 * s, 0.75 * s, 0.1 * s), 0.05, 0.05)
    return f


def legs(x, R):                                   # POT: charcoal brazier with lava cracks + embers
    prof = [(0.0, 0.8, B2), (0.25, 0.9, B2), (0.45, 1.0, B), (1.6, 1.3, B), (2.56, 1.36, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.3, rim_out=0.12, band=0.35, clumps=B3)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):                      # zigzag lava cracks
        q = [(1.1, 0.7, -0.15), (1.17, 1.05, 0.12), (1.22, 1.4, -0.1), (1.28, 1.8, 0.14), (1.31, 2.2, -0.05)]
        for p0, p1 in zip(q[:-1], q[1:]): f.st(B3 if i % 2 else B4, (p0[0] + 0.02, p0[1], p0[2]), (p1[0] + 0.02, p1[1], p1[2]), 0.09, 0.06, up=(1, 0, 0))
    for f in x.around(5, -80, 80): f.b(B3, 1.38, 1.5, RIM_Y - 0.22, RIM_Y - 0.08, -0.06, 0.06)
    for (px, pz, k) in ((0.6, 0.45, B3), (0.9, -0.2, B4), (0.35, -0.6, B3), (1.0, 0.35, B4)):
        x.bc(k, (px, SOIL_Y + 0.06, pz), (0.1, 0.07, 0.1))
    flame(x, B3, (0.7, SOIL_Y, 0.1), 0.3, 0.2, kinds=(B3, B4, B3))


def torso(x, R):                                  # STEM: dark stalk with ember knots + tendril leaf
    pts = [(0, 2.5, 0), (0.08, 3.6, 0.04), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B, B2), n=8, collar=B3)
    for (y, a) in ((3.3, 0.5), (4.3, 2.6), (5.2, 4.6)):
        x.bc(B3, (0.33 * math.cos(a), y, 0.33 * math.sin(a)), (0.1, 0.12, 0.1))
        x.bc(B2, (0.36 * math.cos(a), y + 0.14, 0.36 * math.sin(a)), (0.08, 0.05, 0.08))
    vleaf(x, B4, D(-25), (0.25, 3.7, 0.05), 0.62, 0.3, rise=0.4, droop=0.3, n=5, r0=0.0, roll=D(15))
    vleaf(x, B4, D(160), (-0.25, 4.7, 0.0), 0.62, 0.28, rise=0.4, droop=0.3, n=4, r0=0.0, roll=D(-15))


def head(x, R):                                   # BLOOM: big flame-petal gloriosa
    neck(x, R, B4)
    gloriosa(x, R, (0, 6.42, 0.0), Rx(D(10)), 1.04)
    if R.at(1):
        f = x.sub(Rx(D(10)), (0, 6.42, 0.0)); f.ball(GL, (0, 0.25, 0), 0.18, n=6)
        motes(x, (0, 7.6, 0.1), 1.5, 6, (GL,), seed=7, size=0.05, yr=0.4)


def arms(x, R):                                   # LEAVES: lance leaves with curling tendril tips
    to = petiole(x, R, B, to=(0.85, 5.55, 0.05))
    for (yaw, L, W, rise, droop, roll, k) in ((-8, 1.82, 0.72, 0.4, 0.9, 25, B), (-40, 1.4, 0.5, 0.5, 0.7, 15, B2), (32, 1.25, 0.46, 0.75, 0.35, -10, B2)):
        vleaf(x, k, D(yaw), to, L, W, rise=rise, droop=droop, n=7, r0=0.0, rib=B3 if R.at(1) else B2, roll=D(roll))
        tip = Vector(to) + Ry(D(yaw)) @ (Rx(D(roll)) @ Vector((L, rise - droop, 0)))
        d = (Ry(D(yaw)) @ Vector((1, 0, 0))); up = Vector((0, 1, 0))
        q = [tip, tip + d * 0.18 + up * 0.08, tip + d * 0.25 + up * 0.25, tip + d * 0.12 + up * 0.35, tip + d * 0.02 + up * 0.25]
        x.tube(k, [tuple(p) for p in q], 0.04, 0.03)


def shoulders(x, R):                              # FRUITS: cracked ember pods with a flame tip
    to = twig(x, R, B4, to=(1.45, 6.6, 0.05))
    x.tube(B4, [to, (1.95, 6.78, 0.1), (2.45, 6.6, 0.12)], 0.07, 0.05)
    for (top, r, L) in (((1.45, 6.6, 0.05), 0.48, 0.35), ((2.45, 6.6, 0.12), 0.36, 0.25)):
        b = hang(x, B4, top, L, w=0.05); c = (b[0], b[1] - r * 1.15, b[2])
        x.cyl(B4, (b[0], b[1] - 0.04, b[2]), r * 0.35, 0.12, n=6)
        x.vball(B, c, (r, r * 1.2, r), n=4)
        for i in range(3):                                                          # glowing cracks
            a = D(30 + 60 * i); ca, sa = math.cos(a), math.sin(a)
            q = [(c[0] + r * 1.0 * ca, c[1] + r * 0.7, c[2] + r * 1.0 * sa), (c[0] + r * 1.05 * math.cos(a + 0.3), c[1], c[2] + r * 1.05 * math.sin(a + 0.3)),
                 (c[0] + r * 1.0 * ca, c[1] - r * 0.7, c[2] + r * 1.0 * sa)]
            for p0, p1 in zip(q[:-1], q[1:]): x.st(B2 if i != 1 else B3, p0, p1, 0.07, 0.07)
        flame(x, B2, (c[0], c[1] - r * 1.15, c[2]), r * 1.0, r * 0.5, kinds=(B2, B3, B2), M=Rz(math.pi))
        if R.at(1): x.bc(GL, (c[0], c[1], c[2] + r * 1.02), r * 0.18)


def reactor(x, R):                                # FROND: fan of flame leaves
    b = frond_mount(x, R, B4)
    for j, (n, L, W, z, kinds) in enumerate(((7, 2.3, 0.62, -1.2, (B, B2)), (5, 1.55, 0.5, -1.07, (B2, B3)))):
        for i in range(n):
            a = D(70 + 40 * i / (n - 1)); d = Vector((math.cos(a), math.sin(a), 0)); p0 = Vector((0, 4.5, z - 0.05 * (i % 2)))
            ll = L * (0.85 + 0.15 * math.sin(math.pi * i / (n - 1)))
            c = crv([tuple(p0), tuple(p0 + d * ll * 0.5 + Vector((0.12 * (1 if i % 2 else -1), 0, 0))), tuple(p0 + d * ll)], 6)
            for s_ in range(6):                                                     # wavy flame blade
                w = W * (1 - s_ / 6) + 0.04
                x.st(kinds[(i + s_) % 2] if s_ > 3 else kinds[0], tuple(c[s_]), tuple(c[s_ + 1] + (c[s_ + 1] - c[s_]) * 0.15), w, 0.1, up=(0, 0, 1))
    x.bc(GL if R.at(1) else B3, (0, 4.55, -0.95), (0.14, 0.14, 0.06))


def wings(x, R):                                  # VINES: climbing tendrils with small fire lilies
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.35, 6.3, -1.3), (2.05, 6.7, -1.5), (2.8, 6.45, -1.5)], 0.09, 0.05)
    x.tube(B, [s, (1.25, 5.3, -1.4), (1.95, 4.85, -1.5), (2.5, 4.6, -1.5)], 0.08, 0.05)
    for (p, M, s_) in (((2.8, 6.45, -1.5), Rz(D(-35)), 0.4), ((2.5, 4.6, -1.5), Rz(D(-60)), 0.36), ((1.5, 6.38, -1.32), Rz(D(10)), 0.3)):
        gloriosa(x, R, p, M, s_, red=B2, edge=B3, mid=B4, stamen=B3)
    for c0 in ((2.05, 6.7, -1.5), (1.95, 4.85, -1.5)):
        q = [c0, (c0[0] + 0.15, c0[1] + 0.3, c0[2]), (c0[0] + 0.35, c0[1] + 0.35, c0[2]), (c0[0] + 0.38, c0[1] + 0.15, c0[2])]
        x.tube(B, q, 0.04, 0.03)
    vleaf(x, B, D(-20), (1.35, 6.3, -1.3), 0.7, 0.28, rise=0.4, droop=0.3, n=4, r0=0.0)
    if R.at(1):
        for p in ((1.7, 6.55, -1.45), (1.6, 5.05, -1.55)): x.bc(GL, p, 0.06)


def core(x, R):                                   # SEED: cracked coal seed + spinning ring of flame tongues
    seed_base(x, R, DK)
    x.vball(B, (0, -0.05, 0), (0.78, 0.9, 0.72), n=5, kinds=(B, B2))
    for i in range(4):                                                              # glowing cracks
        a = D(20 + 50 * i); ca, sa = math.cos(a), math.sin(a)
        q = [(0.6 * ca, 0.6, 0.6 * sa + 0.15), (0.78 * math.cos(a + 0.25), 0.0, 0.78 * math.sin(a + 0.25)), (0.6 * ca, -0.6, 0.6 * sa + 0.1)]
        for p0, p1 in zip(q[:-1], q[1:]): x.st(B3 if i % 2 else B4, p0, p1, 0.09, 0.09)
    flame(x, B3, (0, 0.8, 0), 0.6, 0.3, kinds=(B3, B4, B3))
    if R.at(1): x.b(GL, -0.15, 0.15, -0.2, 0.2, 0.72, 0.78)
    for i in range(16):                                                              # ring of flame tongues (Ring1, XY plane)
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.18
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.08, 0.08, up=(0, 0, 1))
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        p = d * 1.18; x.blade('Ring1', tuple(p), tuple(p + d * 0.22 + sd * 0.12), 0.18, th=0.06, up=(0, 0, 1), mid=0.3)
