# MAINFRAME - Root components (rank 10, T1), seed Root (rank 10, T1).
# Idea: mossy monolith bonsai with a glowing rune cube. Plant first: an old gnarled bonsai with flat cloud-pad foliage;
# the magic is a teal rune cube hovering on the canopy, rune carvings and a standing stone. No tech look: stone, moss,
# bark, carved glyphs only. Pot = stacked stone plinth with moss drapes and carved runes, stem = gnarled twin bonsai
# trunk with moss and roots over the rim, bloom = three moss cloud pads + hovering rune cube with orbiting pebbles,
# leaves = bonsai branch with a foliage pad, fruits = juniper berry clusters + a hanging rune stone,
# frond = mossy standing stone with a rune circle and ferns, vines = hanging aerial roots and moss strands.
# Seed = mossy rune-cube seed with a spinning ring of rune pebbles (Ring1).
import math
from mathutils import Vector
from mathutils import Matrix
from pbase import *

STONE, STONE2, MOSS, MOSS2, BARK, BARK2, RUNE, SLATE = (0.56, 0.58, 0.62), (0.40, 0.42, 0.48), (0.30, 0.58, 0.24), (0.52, 0.76, 0.30), (0.42, 0.30, 0.22), (0.56, 0.42, 0.30), (0.28, 0.92, 0.84), (0.16, 0.18, 0.24)
THEME = {
    'name': 'mainframe',
    'colors': {'Body': MOSS, 'Body2': MOSS2, 'Body3': BARK, 'Body4': RUNE, 'Dark': SLATE, 'Ring1': STONE},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': STONE2, 'Body3': MOSS, 'Body4': RUNE},
        'torso': {'Body': BARK, 'Body2': BARK2, 'Body3': MOSS, 'Body4': RUNE},
        'head': {'Body': MOSS, 'Body2': MOSS2, 'Body3': BARK, 'Body4': RUNE},
        'shoulders': {'Body': (0.36, 0.48, 0.80), 'Body2': MOSS, 'Body3': STONE, 'Body4': RUNE},
        'reactor': {'Body': STONE, 'Body2': STONE2, 'Body3': MOSS, 'Body4': RUNE},
        'wings': {'Body': BARK, 'Body2': MOSS, 'Body3': STONE, 'Body4': RUNE},
        'core': {'Body': STONE, 'Body2': STONE2, 'Body3': MOSS, 'Body4': RUNE},
    },
}


def pad(x, c, r, h, k=B, k2=B2, n=10, seed=1, under=None):
    """bonsai cloud pad: flat stepped disc (2 tiers) + lumpy edge bricks; under = kind of the shaded underside"""
    rnd = random.Random(seed); cx, cy, cz = c
    x.cyl(under or k, (cx, cy - h * 0.3, cz), r * 0.82, h * 0.4, n=n)
    x.cyl(k, (cx, cy + h * 0.05, cz), r, h * 0.45, n=n)
    x.cyl(k2, (cx, cy + h * 0.42, cz), r * 0.66, h * 0.35, n=n, rot=0.3)
    for i in range(n):
        a = 2 * math.pi * (i + rnd.random() * 0.4) / n; rr = r * rnd.uniform(0.82, 0.95)
        kk = k2 if i % 3 == 0 else k; s = h * rnd.uniform(0.28, 0.38)
        x.bc(kk, (cx + rr * math.cos(a), cy + h * rnd.uniform(0.1, 0.3), cz + rr * math.sin(a)), (s * 1.3, s, s * 1.3))


def rune_face(f, k, s, y, seed=1):
    """carved glyph on the local +Y face (size s): a few bars and dots"""
    rnd = random.Random(seed)
    f.b(k, -s * 0.5, s * 0.5, y, y + 0.03, -0.04, 0.04)
    for i in range(3):
        u = rnd.uniform(-0.4, 0.4) * s; L = rnd.uniform(0.25, 0.5) * s
        f.b(k, u - 0.035, u + 0.035, y, y + 0.03, -L, L * 0.3 if i % 2 else L)
    f.bc(k, (0.35 * s, y + 0.015, 0.35 * s), (0.05, 0.015, 0.05))


def rune_cube(x, R, c, h, M=None, body=B4, ink=DK, seed=1):
    """carved rune cube (half size h) with glyphs on all 6 faces and glowing edge pips"""
    f = x.sub(M, c)
    f.bc(body, (0, 0, 0), h)
    frames = [Matrix.Identity(3), Rx(math.pi), Rx(math.pi / 2), Rx(-math.pi / 2), Rz(math.pi / 2), Rz(-math.pi / 2)]
    for i, F in enumerate(frames): rune_face(f.sub(F), ink, h * 1.1, h, seed=seed + i)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1): f.bc(GL if R.at(1) else body, (sx * h, sy * h, sz * h), h * 0.14)
    return f


def legs(x, R):                                   # POT: stacked stone plinth, moss drapes, carved runes
    prof = [(0.0, 1.22, B2), (0.35, 1.22, B2), (0.38, 1.08, B), (2.2, 1.18, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.3, rim_out=0.1, band=1.0, clumps=B3)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):                      # stone blocks + runes
        f.b(B2, 1.08, 1.16, 1.2, 1.24, -0.45, 0.45)
        f.b(B, 1.1, 1.17, 0.5, 1.15, -0.42 + 0.06 * (i % 2), 0.4)
        rune_face(f.sub(Rz(-math.pi / 2), (1.15, 1.75, 0)), B4, 0.5, 0.0, seed=10 + i)
    for j, f in enumerate(x.around(3, -70, 70)):                                    # moss drapes
        L = 0.55 + 0.25 * (j % 2)
        f.b(B3, 1.32, 1.42, RIM_Y - 0.1 - L, RIM_Y + 0.04, -0.2, 0.2)
        f.b(B3, 1.3, 1.4, RIM_Y - 0.1 - L - 0.2, RIM_Y - 0.1 - L + 0.05, -0.08, 0.1)
    for (px, pz, s) in ((0.7, 0.5, 0.18), (0.95, -0.25, 0.14), (0.4, -0.7, 0.12)): x.bc(B2, (px, SOIL_Y + s * 0.5, pz), (s, s * 0.8, s))
    x.b(B, 0.85, 1.05, SOIL_Y, SOIL_Y + 0.3, 0.05, 0.25)                             # tiny standing stone


def torso(x, R):                                  # STEM: gnarled twin bonsai trunk, moss, roots
    pts = [(0, 2.5, 0), (0.35, 3.3, 0.1), (-0.25, 4.2, 0.05), (0.2, 5.1, -0.05), (0, 5.95, 0)]
    stem(x, R, pts, 0.46, 0.32, kinds=(B, B2, B), n=8, collar=B)
    q = []
    for i in range(16):
        t = i / 15; y = 2.65 + 3.0 * t; a = t * 2 * math.pi * 1.1
        base = crv(pts, 15)[i]; q.append((base.x + 0.32 * math.cos(a), y, base.z + 0.32 * math.sin(a)))
    x.tube(B2, q, 0.16, 0.1)
    for a in (0.3, 2.4, 4.3):                                                       # roots over the rim
        x.tube(B, [(0.3 * math.cos(a), 2.85, 0.3 * math.sin(a)), (0.75 * math.cos(a), 2.7, 0.75 * math.sin(a)), (0.95 * math.cos(a), 2.6, 0.95 * math.sin(a))], 0.13, 0.07)
    for (y, a) in ((3.6, 0.6), (4.6, 3.6), (5.4, 1.8)):                             # moss patches
        x.bc(B3, (0.38 * math.cos(a), y, 0.38 * math.sin(a)), (0.16, 0.12, 0.16))
    x.bc(B4, (0.12, 4.4, 0.42), (0.1, 0.12, 0.04))                                   # carved rune in the bark


def head(x, R):                                   # BLOOM: three moss cloud pads + hovering rune cube
    neck(x, R, B3)
    for (a, b, w) in (((0, 6.1, 0), (0.1, 6.9, 0.0), 0.2), ((0.05, 6.5, 0), (-1.15, 7.0, 0.4), 0.14), ((0.05, 6.6, 0), (1.15, 7.45, -0.3), 0.13)):
        x.tube(B3, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.1, (a[2] + b[2]) / 2), b], w, w * 0.7)
    pad(x, (0.0, 7.02, 0.05), 1.6, 0.5, k=B, k2=B2, n=12, seed=3, under=DK)
    pad(x, (-1.2, 7.08, 0.45), 0.78, 0.38, k=B2, k2=B, n=9, seed=5, under=DK)
    pad(x, (1.2, 7.55, -0.35), 0.7, 0.34, k=B2, k2=B, n=9, seed=7, under=DK)
    rune_cube(x, R, (0.0, 7.7, 0.15), 0.38, M=Ry(D(45)) @ Rx(D(12)), body=B4, ink=DK, seed=1)
    for i in range(3):                                                              # orbiting pebbles
        a = D(40 + 120 * i); x.bc(DK, (0.8 * math.cos(a), 7.7 + 0.12 * (i % 2), 0.15 + 0.8 * math.sin(a)), 0.08)
    if R.at(1): motes(x, (0, 7.7, 0.15), 0.9, 5, (GL,), seed=9, size=0.04, yr=0.25)


def arms(x, R):                                   # LEAVES: bonsai branch with a foliage pad
    to = petiole(x, R, B3, to=(0.9, 5.6, 0.05))
    x.tube(B3, [to, (1.6, 5.75, 0.2), (2.3, 5.55, 0.35)], 0.11, 0.07)
    x.tube(B3, [(1.5, 5.72, 0.18), (1.75, 5.2, 0.5), (1.65, 4.6, 0.6)], 0.07, 0.05)
    pad(x, (2.2, 5.75, 0.3), 0.82, 0.4, k=B, k2=B2, n=10, seed=11, under=DK)
    pad(x, (1.6, 4.55, 0.6), 0.5, 0.3, k=B2, k2=B, n=8, seed=12, under=DK)
    x.b(B2, 2.55, 2.68, 4.9, 5.6, 0.05, 0.17)                                        # hanging moss strand
    if R.at(1): x.bc(GL, (2.2, 6.12, 0.3), 0.06)


def shoulders(x, R):                              # FRUITS: juniper berry clusters + hanging rune stone
    to = twig(x, R, DK, to=(1.45, 6.6, 0.05))
    x.tube(DK, [to, (1.95, 6.75, 0.1), (2.45, 6.6, 0.12)], 0.07, 0.05)
    rnd = random.Random(4)
    for (c, n, r) in (((1.45, 6.1, 0.1), 7, 0.2), ((2.5, 6.15, 0.15), 5, 0.17)):
        x.st(DK, (c[0], c[1] + 0.5, c[2]), (c[0], c[1] + 0.1, c[2]), 0.05, 0.05)
        for i in range(n):
            a = 2 * math.pi * i / max(1, n - 1); rr = 0.0 if i == n - 1 else 0.26
            p = (c[0] + rr * math.cos(a), c[1] - 0.1 * (i % 3) - (0.18 if i == n - 1 else 0), c[2] + rr * math.sin(a))
            x.ball(B, p, r, n=8); x.bc(B3, (p[0], p[1] + r * 0.95, p[2]), r * 0.2)
        x.vball(B2, (c[0], c[1] + 0.22, c[2]), (0.3, 0.1, 0.3), n=4)
    b = hang(x, DK, (1.95, 6.72, 0.1), 0.55)
    rune_cube(x, R, (b[0], b[1] - 0.22, b[2]), 0.2, M=Ry(D(30)), body=B4, ink=DK, seed=20)


def reactor(x, R):                                # FROND: mossy standing stone with a rune circle + ferns
    b = frond_mount(x, R, B)
    f = x.sub(Rx(D(-8)), (0, 3.4, -1.32))
    f.b(B, -0.72, 0.72, 0.0, 3.0, -0.22, 0.22)
    f.b(B, -0.55, 0.55, 3.0, 3.35, -0.2, 0.2)
    f.b(B2, -0.76, 0.76, 0.0, 0.25, -0.26, 0.26)
    f.b(B3, -0.6, 0.62, 3.25, 3.45, -0.24, 0.24)                                    # moss cap
    f.b(B3, 0.45, 0.62, 2.6, 3.3, 0.2, 0.26)
    for zs in (1, -1):                                                             # rune circle on both faces
        g = f.sub(Rx(D(90 * zs)), (0, 1.9, 0.22 * zs))
        g.ring(B4, (0, 0, 0), 0.38, 0.48, 0.06, n=12)
        rune_face(g, B4, 0.5, 0.0, seed=30)
    for sg in (-1, 1):                                                              # ferns at the foot
        for j in range(3):
            a = D(90 + sg * (25 + 20 * j)); d = Vector((math.cos(a), math.sin(a), 0))
            vleaf(x, B3, 0, (sg * 0.55, 3.45, -1.15 - 0.05 * j), 0.75 - 0.12 * j, 0.24, rise=0.0, droop=0.2, th=0.08, n=4, r0=0.0, M=Rz(a) @ Rx(D(90)))
    if R.at(1): x.sub(Rx(D(-8)), (0, 3.4, -1.32)).bc(GL, (0, 1.9, 0.26), (0.1, 0.1, 0.03))


def wings(x, R):                                  # VINES: hanging aerial roots and moss strands
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.3, 6.25, -1.25), (2.1, 6.55, -1.55), (2.9, 6.35, -1.8), (3.2, 5.9, -1.9)], 0.11, 0.07)
    for (p, L, k) in (((1.3, 6.2, -1.25), 1.5, B), ((1.75, 6.42, -1.4), 2.2, B2), ((2.3, 6.52, -1.62), 1.7, B), ((2.75, 6.4, -1.75), 2.4, B2), ((3.2, 5.88, -1.9), 1.4, B)):
        q = [p, (p[0] + 0.08, p[1] - L * 0.5, p[2] + 0.05), (p[0] - 0.05, p[1] - L, p[2])]
        x.tube(k, q, 0.06 if k == B else 0.08, 0.04)
        if k == B2: x.bc(B2, (q[2][0], q[2][1] + 0.1, q[2][2]), (0.1, 0.16, 0.1))
    pad(x, (2.1, 6.75, -1.55), 0.6, 0.3, k=B2, k2=B2, n=8, seed=21, under=B)
    for (p, s_) in (((1.78, 4.2, -1.35), 0.12), ((2.7, 3.95, -1.75), 0.14)):
        rune_cube(x, R, p, s_, M=Ry(D(30)), body=B3, ink=B4, seed=int(p[0] * 10))


def core(x, R):                                   # SEED: mossy rune-cube seed + spinning ring of rune pebbles
    seed_base(x, R, DK)
    rune_cube(x, R, (0, -0.05, 0), 0.68, M=Ry(D(20)), body=B, ink=B4, seed=40)
    x.sub(Ry(D(20))).b(B3, -0.72, 0.72, 0.6, 0.78, -0.72, 0.72)
    x.sub(Ry(D(20))).b(B3, -0.5, 0.2, 0.2, 0.62, 0.69, 0.75)
    vleaf(x, B3, D(30), (0.05, 0.75, 0), 0.5, 0.3, rise=0.45, droop=0.1, n=4, r0=0.0)
    vleaf(x, B3, D(170), (-0.05, 0.75, 0), 0.42, 0.26, rise=0.5, droop=0.1, n=4, r0=0.0)
    for i in range(10):                                                              # rune pebble ring (Ring1, XY plane)
        a = 2 * math.pi * i / 10; p = (1.28 * math.cos(a), 1.28 * math.sin(a) - 0.05, 0.0)
        x.sub(Rz(a + 0.785), p).bc('Ring1', (0, 0, 0), (0.12, 0.12, 0.1))
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20
        x.st('Ring1', (1.28 * math.cos(t0), 1.28 * math.sin(t0) - 0.05, 0), (1.28 * math.cos(t1), 1.28 * math.sin(t1) - 0.05, 0), 0.05, 0.05, up=(0, 0, 1))
