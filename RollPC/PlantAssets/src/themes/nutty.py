# NUTTY - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: HAZEL TREE (plant first: an autumn hazel/oak bonsai crowned with a stepped brick canopy; squirrel = accent).
# Pot = scaly acorn-cap pot; stem = gnarly chestnut trunk with bark ridges, roots and a knot hole with glowing squirrel
# eyes; bloom = wide stepped autumn canopy (amber / rust tiers, leaf tufts, oak leaves round the rim), a golden acorn
# heart in front, hazelnut clusters hanging under it, glowing leaf veins, orbiting nuts (T3); leaves = big amber oak
# leaf + rust leaf; fruits = big acorn + hazelnut pair in frilly husks; frond = fluffy curled squirrel tail in front of
# hazel leaves; vines = twiggy vines with hanging catkins and nuts. Seed = acorn + spinning ring of autumn leaves.
import math
from mathutils import Vector, Matrix
from pbase import *

BROWN, AMBER, RUST, TAN, CREAM, GOLD = (0.50, 0.28, 0.14), (1.0, 0.62, 0.12), (0.86, 0.28, 0.12), (0.80, 0.62, 0.36), \
    (0.98, 0.92, 0.78), (1.0, 0.80, 0.25)
THEME = {
    'name': 'nutty',
    'colors': {'Body': BROWN, 'Body2': AMBER, 'Body3': RUST, 'Body4': TAN, 'Dark': (0.14, 0.08, 0.05),
               'Ring1': AMBER, 'Ring2': BROWN},
    'slot_colors': {
        'legs': {'Body': TAN, 'Body2': BROWN, 'Body3': AMBER, 'Body4': CREAM},
        'head': {'Body': BROWN, 'Body2': AMBER, 'Body3': RUST, 'Body4': GOLD},
    },
}
NUT = [(0.0, 0.0), (0.1, 0.55), (0.35, 0.95), (0.6, 1.0), (0.85, 0.8), (1.0, 0.0)]


def acorn(x, R, c, s, nut=B, cap=B4, M=None):
    """acorn hanging down: cap on top (scaly rim), nut below, little stalk; c = top of the cap"""
    f = x.sub(M, c, s)
    lathe(f, nut, (0, -0.95, 0), [(0.0, 0.0), (0.12, 0.2), (0.4, 0.34), (0.75, 0.36), (0.8, 0.0)], n=8)
    f.hull(nut, [(0, -1.02, 0), (0.05, -0.94, 0), (-0.05, -0.94, 0), (0, -0.94, 0.05), (0, -0.94, -0.05)])
    lathe(f, cap, (0, -0.3, 0), [(0.0, 0.38), (0.12, 0.42), (0.25, 0.34), (0.32, 0.14), (0.34, 0.0)], n=10, lobes=5, dent=0.1)
    f.st(cap, (0, 0.0, 0), (0.03, 0.18, 0), 0.06, 0.06)


def hazelnut(x, R, c, s, k=B, husk=B4):
    f = x.sub(None, c, s)
    puff(f, k, (0, 0, 0), 0.26, ry=0.3, n=7)
    f.hull(k, [(0, 0.38, 0), (0.08, 0.25, 0), (-0.08, 0.25, 0), (0, 0.25, 0.08), (0, 0.25, -0.08)])
    for i in range(5):
        a = 2 * math.pi * i / 5
        f.shard(husk, (0.15 * math.cos(a), 0.2, 0.15 * math.sin(a)), (0.32 * math.cos(a), 0.36, 0.32 * math.sin(a)), 0.07, n=4, tip=0.5)


def legs(x, R):                                   # POT: scaly acorn cap
    prof = [(0.0, 0.85, B), (0.35, 1.08, B), (1.4, 1.24, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.11, band=0.3, clumps=B3)
    for row in range(5):
        y = 0.6 + 0.42 * row; rr = 1.12 + 0.04 * row
        for i, f in enumerate(x.around(5, -80 + 8 * (row % 2), 80 + 8 * (row % 2))):
            if abs(-80 + 8 * (row % 2) + 160 * (i + 0.5) / 5) > 84: continue
            f.hull(B if (row + i) % 2 else B4, [(rr - 0.05, y - 0.22, dz) for dz in (-0.22, 0.22)] + [(rr + 0.06, y - 0.15, dz) for dz in (-0.2, 0.2)] +
                   [(rr + 0.1, y + 0.18, 0), (rr - 0.02, y + 0.2, 0)])
    acorn(x, R, (0.72, SOIL_Y + 0.18, 0.42), 0.42, M=Rz(D(-95)))
    oak_leaf(x, B3, (0.4, SOIL_Y + 0.03, -0.3), Ry(D(40)), 0.6, 0.4, lobes=2, th=0.05)


def torso(x, R):                                  # STEM: gnarly trunk, roots, knot hole with eyes
    pts = [(0, 2.5, 0), (0.08, 3.4, 0.04), (-0.07, 4.4, -0.02), (0.04, 5.2, 0.02), (0, 5.95, 0)]
    stem(x, R, pts, 0.48, 0.33, kinds=(B, B), n=8, collar=B3)
    for i in range(6):                                                        # bark ridges
        a = D(30 + 60 * i); r = 0.44
        x.st(DK if i % 2 else B4, (r * math.cos(a), 2.8, r * math.sin(a)), (0.34 * math.cos(a + 0.2), 5.6, 0.34 * math.sin(a + 0.2)), 0.07, 0.07)
    for a in (D(20), D(140), D(260)):                                         # roots
        x.tube(B, [(0.35 * math.cos(a), 2.95, 0.35 * math.sin(a)), (0.65 * math.cos(a), 2.7, 0.65 * math.sin(a)), (0.76 * math.cos(a), 2.6, 0.76 * math.sin(a))], 0.13, 0.07)
    puff(x, DK, (0, 4.15, 0.36), 0.22, ry=0.27, n=8, M=Rx(D(90)))            # knot hole
    lathe(x, B4, (0, 4.15, 0.28), [(0.0, 0.3), (0.12, 0.27)], n=8, M=Rx(D(90)))
    for sd in (1, -1): puff(x, EY if R.at(1) else B4, (0.08 * sd, 4.2, 0.56), 0.05, n=6)
    for (sd, y) in ((1, 3.7), (-1, 4.75)):                                    # side twig with a leaf + catkin
        x.st(B, (0.3 * sd, y - 0.1, 0), (0.6 * sd, y + 0.15, 0.1), 0.08, 0.08)
        oak_leaf(x, B2, (0.58 * sd, y + 0.15, 0.1), Ry(D(-20 if sd > 0 else 200)), 0.25, 0.25, lobes=2, th=0.05)
        x.chain(B4, [(0.55 * sd, y + 0.05, 0.08), (0.57 * sd, y - 0.3, 0.12)], 0.04, 0.03)


def head(x, R):                                   # BLOOM: stepped autumn canopy + golden acorn heart
    neck(x, R, B)
    for (a, L) in ((0.4, 0.95), (2.3, 0.9), (4.2, 0.95)):                     # branches
        x.tube(B, [(0, 6.2, 0), (0.45 * math.cos(a), 6.65, 0.45 * math.sin(a)), (L * math.cos(a), 7.05, L * math.sin(a))], 0.13, 0.08)
    tiers = ((6.75, 6.98, 1.15, B3), (6.98, 7.22, 1.75, B2), (7.2, 7.46, 1.9, B3), (7.44, 7.7, 1.7, B2), (7.68, 7.92, 1.3, B3), (7.9, 8.12, 0.75, B2))
    for j, (y0, y1, r, k) in enumerate(tiers):
        x.cyl(k, (0, (y0 + y1) / 2, 0), r, y1 - y0, n=12, rot=D(15 * (j % 2)))
        m = int(r * 5)
        for i in range(m):                                                    # leaf tufts on each tier edge
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / m
            x.bc(B2 if (i + j) % 3 else B3, ((r + 0.02) * math.cos(a), y1 - 0.02, (r + 0.02) * math.sin(a)), (0.09, 0.07, 0.09))
    for i in range(8):                                                        # oak leaves round the rim
        a = 2 * math.pi * (i + 0.5) / 8
        oak_leaf(x, B3 if i % 2 else B2, (1.55 * math.cos(a), 7.12 + 0.03 * (i % 2), 1.55 * math.sin(a)), Ry(-a) @ Rz(D(-8)), 0.42, 0.34, lobes=2, th=0.06)
    if R.at(1):
        for i in range(6):                                                    # glowing leaf veins on the dome
            a = 2 * math.pi * i / 6 + 0.3
            q = [(0.5 * math.cos(a), 8.14, 0.5 * math.sin(a)), (1.32 * math.cos(a), 7.94, 1.32 * math.sin(a)), (1.72 * math.cos(a), 7.72, 1.72 * math.sin(a))]
            for p0, p1 in zip(q[:-1], q[1:]): x.st(GL, p0, p1, 0.06, 0.05)
    acorn(x, R, (0, 7.75, 1.72), 0.62, nut=B4, cap=B)                         # golden acorn heart
    if R.at(2): puff(x, GL, (0, 7.05, 1.95), 0.08, n=6)
    for (px, pz) in ((0.75, 0.55), (-0.8, 0.35), (0.1, -0.85)):              # hazelnut clusters under the canopy
        x.st(B, (px, 6.75, pz), (px, 6.55, pz), 0.04, 0.04)
        hazelnut(x, R, (px - 0.08, 6.35, pz), 0.55); hazelnut(x, R, (px + 0.12, 6.4, pz + 0.05), 0.48)
    if R.at(3): orbit(x, (0, 7.55, 0.0), 1.95, 10, M=Rx(D(8)), kinds=(B4, GL, AC), size=0.075, shard=True)


def arms(x, R):                                   # LEAVES: amber oak leaf + rust leaf
    petiole(x, R, B, to=(0.85, 5.6, 0.1))
    oak_leaf(x, B2, (0.85, 5.62, 0.12), Ry(D(-8)) @ Rx(D(20)), 1.85, 0.95, lobes=3, th=0.1, rib=B3, droop=0.45)
    oak_leaf(x, B3, (0.8, 5.55, 0.0), Ry(D(-40)) @ Rx(D(10)), 1.1, 0.62, lobes=2, th=0.08, rib=B4, droop=0.3)
    hazelnut(x, R, (0.75, 5.35, 0.2), 0.5)
    if R.at(2): vein(x, R, [(1.0, 5.75, 0.18), (1.7, 5.7, 0.2), (2.4, 5.45, 0.22)], t=2, w=0.035)
    if R.at(3): motes(x, (1.8, 5.65, 0.2), 0.75, 7, (GL, AC, B2), seed=5, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: big acorn + hazelnut pair
    to = twig(x, R, B, to=(1.35, 6.5, 0.0))
    x.tube(B, [to, (1.9, 6.65, 0.0), (2.4, 6.45, 0.0)], 0.07, 0.05)
    acorn(x, R, (1.35, 6.45, 0.0), 0.95)
    hang(x, B, (2.4, 6.45, 0.0), 0.15)
    hazelnut(x, R, (2.28, 5.95, 0.05), 0.85); hazelnut(x, R, (2.55, 6.05, 0.0), 0.7)
    oak_leaf(x, B2, (1.9, 6.66, 0.0), Ry(D(-80)) @ Rx(D(30)), 0.45, 0.32, lobes=2, th=0.05)
    if R.at(2): puff(x, GL, (1.35, 5.95, 0.33), 0.06, n=6)
    if R.at(3): motes(x, (1.9, 5.7, 0.05), 0.6, 6, (GL, AC, B2), seed=8, size=0.045, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: curled squirrel tail + hazel leaves
    frond_mount(x, R, B)
    for (a, k) in ((60, B2), (120, B3)):
        oak_leaf(x, k, (0, 5.0, -1.55), Rz(D(a)) @ Rx(D(90)), 1.25, 0.7, lobes=2, th=0.07, rib=B4, droop=0.1)
    pts = [(0.0, 4.85, -1.2), (0.25, 5.4, -1.25), (0.5, 5.95, -1.3), (0.4, 6.42, -1.35), (0.0, 6.55, -1.4), (-0.3, 6.3, -1.4), (-0.15, 6.0, -1.4)]
    c = crv(pts, 12)
    for i, p in enumerate(c):
        r = 0.36 - 0.012 * i
        puff(x, B3 if i % 3 else B2, tuple(p), r, n=8, rot=0.3 * i)
        if i % 2: x.shard(B4, tuple(p), tuple(Vector(p) + (Vector(p) - Vector((0.05, 5.9, -1.3))).normalized() * (r + 0.15)), 0.06, n=4, tip=0.5)
    if R.at(2): puff(x, GL, tuple(c[-1]), 0.12, n=6)
    if R.at(3): orbit(x, (0, 5.8, -1.3), 0.95, 6, M=Rx(D(90)), kinds=(GL, B4), size=0.06, shard=True)


def wings(x, R):                                  # VINES: twiggy vines with catkins and nuts
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.75, 7.25, -1.5), (3.15, 7.05, -1.6)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.5, -1.45), (2.6, 4.2, -1.6), (3.05, 4.15, -1.65)], 0.1)):
        c = crv(pts, 8); x.tube(B, pts, r0, 0.05)
        for i in (2, 4, 6):
            p = c[i]; x.chain(B4, [tuple(p), (p[0] + 0.05, p[1] - 0.25, p[2]), (p[0] + 0.02, p[1] - 0.5, p[2] + 0.03)], 0.055, 0.035, kinds=(B4, B2))
        oak_leaf(x, B2, tuple(c[3]), Ry(D(-30)) @ Rx(D(25)), 0.45, 0.35, lobes=2, th=0.05)
        e = c[-1]; hazelnut(x, R, (e[0], e[1] - 0.25, e[2]), 0.6)
        if R.at(2): puff(x, GL, tuple(c[5]), 0.06, n=6)
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B2), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: big acorn + spinning leaf ring
    seed_base(x, R, DK)
    acorn(x, R, (0, 1.05, 0), 1.9, nut=B, cap=B4)
    if R.at(1): x.st(GL, (-0.3, -0.25, 0.66), (0.3, -0.25, 0.66), 0.05, 0.05)
    torus(x, 'Ring2', (0, 0, 0), 1.18, 0.07, M=Rx(D(90)), n=18, m=5)
    for i in range(6):
        a = 2 * math.pi * i / 6
        oak_leaf(x, 'Ring1', (1.0 * math.cos(a), 1.0 * math.sin(a), 0.0), Rz(a) @ Rx(D(90)), 0.42, 0.32, lobes=2, th=0.06)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
