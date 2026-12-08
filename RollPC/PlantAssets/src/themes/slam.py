# SLAM - Kernel components (rank 12, T2), seed Root (T2 via THEME['tierup']).
# Idea: orange tree with ball-like oranges. Plant first: a little citrus tree with glossy oval leaves and white orange
# blossoms whose oranges are basketballs (orange puff + graphite seams: equator, meridian and the two curved side seams).
# Pot = wicker basket ("panier") with an orange hoop rim and a cream net woven over it, stem = citrus trunk with a fork
# and a small orange, bloom = BIG round crown (few large leaf puffs + leaf tips, not a busy voxel crown) holding three
# basketball oranges and blossoms, leaves = citrus leaf spray + blossom, fruits = two hanging basketball oranges,
# frond = hoop-and-net trellis framed by leaves with an orange "dunked" in it, vines = fruiting branches.
# Seed = basketball orange seed with a leaf + a spinning hoop ring with net knots (Ring1).
import math
from mathutils import Vector
from pbase import *

ORG, ORG2, LEAF, LEAF2, BARK, WICK, WICK2, CREAM, SEAM = (1.0, 0.52, 0.10), (0.96, 0.40, 0.06), (0.12, 0.46, 0.20), (0.30, 0.64, 0.24), (0.50, 0.33, 0.18), (0.86, 0.64, 0.34), (0.66, 0.44, 0.20), (1.0, 0.94, 0.80), (0.20, 0.11, 0.07)
THEME = {
    'name': 'slam', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ORG, 'Body4': BARK, 'Dark': SEAM, 'Ring1': ORG},
    'slot_colors': {
        'legs': {'Body': WICK, 'Body2': WICK2, 'Body3': ORG, 'Body4': CREAM},
        'torso': {'Body': BARK, 'Body2': (0.62, 0.42, 0.22), 'Body3': ORG, 'Body4': LEAF},
        'head': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ORG, 'Body4': CREAM},
        'arms': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ORG, 'Body4': CREAM},
        'shoulders': {'Body': ORG, 'Body2': ORG2, 'Body3': BARK, 'Body4': LEAF},
        'reactor': {'Body': LEAF, 'Body2': LEAF2, 'Body3': ORG, 'Body4': CREAM},
        'wings': {'Body': BARK, 'Body2': LEAF, 'Body3': ORG, 'Body4': CREAM},
        'core': {'Body': ORG, 'Body2': ORG2, 'Body3': LEAF, 'Body4': BARK},
    },
}


def bball(x, R, c, r, k=B, k2=B2, M=None, leaf=None, rot=0.0):
    # basketball orange: puff + seams (equator, meridian, two curved side seams), stem nub + leaf on top
    f = x.sub((M or Matrix.Identity(3)) @ Ry(rot), c)
    puff(f, k, (0, 0, 0), r, n=10 if r > 0.5 else 8, kinds=(k, k, k2, k, k, k2))
    w = max(0.035, 0.05 * r)
    f.ring(DK, (0, 0, 0), r * 0.97, r * 1.025, w, n=12)
    f.sub(Rx(D(90))).ring(DK, (0, 0, 0), r * 0.97, r * 1.025, w * 1.1, n=12)
    for sg in (-1, 1):
        f.sub(Rz(D(90)), (sg * 0.62 * r, 0, 0)).ring(DK, (0, 0, 0), r * 0.76, r * 0.81, w * 0.9, n=8)
    f.cyl(DK, (0, r * 1.0, 0), 0.06 * r / 0.5, 0.1, n=6)
    if leaf: vleaf(f, leaf, D(30), (0.03, r * 1.02, 0), 0.55 * r / 0.5, 0.28 * r / 0.5, rise=0.12, droop=0.2, n=4, r0=0.0, roll=D(15))
    if R.at(2): f.bc(GL, (0, r * 0.32, r * 0.96), (0.05, 0.05, 0.03))
    return f


def blossom(x, R, c, M, s, k=B4, mid=B3):
    petal_ring(x, c, M, 5, 0.05 * s, 0.32 * s, 0.2 * s, kinds=(k,), th=0.06, cup=0.08 * s, seg=2, rot=0.3)
    x.sub(M, c).cyl(GL if R.at(1) else mid, (0, 0.06, 0), 0.07 * s, 0.1, n=6)


def citrus_leaf(x, k, base, M, L, W, rib=None):
    return vleaf(x, k, 0, base, L, W, rise=0.12, droop=0.25, th=0.09, n=5, r0=0.0, rib=rib, M=M,
                 shape=lambda t: max(0.2, math.sin(math.pi * (0.08 + 0.88 * t))) ** 0.8)


def legs(x, R):                                   # POT: wicker basket, orange hoop rim, cream net
    prof = [(0.0, 0.95, B), (0.2, 1.1, B), (1.2, 1.24, B), (2.56, 1.34, B)]
    for (y0, y1, r0, r1, kk) in ((0.0, 0.2, 0.95, 1.1, B2),):
        x.hcyl(kk, y0, y1, r0 + 0.02, r1 + 0.02, 12)
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.34, clumps=B2)
    for j in range(5):                                                               # basket weave: offset bricks
        y = 0.45 + 0.4 * j; rr = 1.1 + 0.2 * (y - 0.2) / 2.36 + 0.04
        for i, f in enumerate(x.around(6, -84, 84)):
            if (i + j) % 2: f.b(B2, rr - 0.03, rr + 0.03, y - 0.15, y + 0.15, -0.22, 0.22)
    for i, f in enumerate(x.around(5, -80, 80)):                                     # hoop net strands
        f.st(B4, (1.36, 2.5, -0.25), (1.23, 1.3, 0.25), 0.05, 0.05, up=(1, 0, 0))
        f.st(B4, (1.36, 2.5, 0.25), (1.23, 1.3, -0.25), 0.055, 0.055, up=(1, 0, 0))
    for f in x.around(4, -75, 75): f.b(B4, 1.42, 1.5, 2.6, 2.74, -0.05, 0.05)            # net hooks
    bball(x, R, (0.62, SOIL_Y + 0.08, 0.42), 0.22, k=B3, k2=B3)
    citrus_leaf(x, B2, (0.3, SOIL_Y + 0.05, -0.35), Ry(D(40)), 0.65, 0.3)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.46, 2.67, 0), (0.035, 0.05, 0.07))


def torso(x, R):                                  # STEM: citrus trunk with a fork and a small orange
    pts = [(0, 2.5, 0), (0.08, 3.6, 0.04), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.32, kinds=(B, B, B2), n=8, collar=B4)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.4; ca, sa = math.cos(a), math.sin(a)
        x.tube(B, [(0.28 * ca, 2.95, 0.28 * sa), (0.62 * ca, 2.72, 0.62 * sa), (0.85 * ca, 2.6, 0.85 * sa)], 0.12, 0.06)
    x.tube(B, [(0.2, 4.4, 0.1), (0.5, 4.85, 0.25), (0.6, 5.15, 0.3)], 0.09, 0.06)
    for (p, M) in (((0.6, 5.15, 0.3), Ry(D(-60)) @ Rz(D(25))), ((0.55, 5.0, 0.3), Ry(D(-150)) @ Rz(D(15)))):
        citrus_leaf(x, B4, p, M, 0.45, 0.22)
    bball(x, R, (0.5, 4.65, 0.45), 0.22, k=B3, k2=B3)
    x.tube(B, [(-0.2, 3.8, 0.0), (-0.4, 4.1, 0.15), (-0.48, 4.2, 0.2)], 0.08, 0.05)
    citrus_leaf(x, B4, (-0.48, 4.2, 0.2), Ry(D(-110)) @ Rz(D(10)), 0.4, 0.2)


def head(x, R):                                   # BLOOM: big round citrus crown with basketball oranges
    neck(x, R, B)
    x.tube(B, [(0, 6.1, 0), (0.0, 6.4, 0.0), (0.0, 6.7, 0.0)], 0.2, 0.17)
    for (c, r, ry) in (((0, 7.3, -0.1), 1.05, 0.8), ((0.85, 7.12, -0.05), 0.62, 0.55), ((-0.85, 7.15, 0.0), 0.62, 0.55),
                       ((0.05, 7.12, 0.72), 0.62, 0.5), ((0.0, 7.1, -0.85), 0.65, 0.55), ((0.2, 7.8, 0.0), 0.6, 0.3)):
        puff(x, B, c, r, ry=ry, n=8, kinds=(B2, B, B, B, B2, B))
    for i in range(8):                                                               # leaf tips sticking out of the crown
        a = 2 * math.pi * i / 8 + 0.2; e = 0.35 * math.sin(i * 1.7)
        p = (0.95 * math.cos(a) * math.cos(e), 7.25 + 0.6 * math.sin(e), 0.95 * math.cos(e) * math.sin(a))
        citrus_leaf(x, B2 if i % 2 else B, p, Ry(-a) @ Rz(D(10 + 25 * math.sin(i))), 0.55, 0.26)
    for (c, r, rot) in (((0.48, 6.95, 0.9), 0.42, 0.4), ((-0.55, 7.35, 0.82), 0.38, -0.5), ((0.15, 7.72, 0.72), 0.32, 1.0)):
        bball(x, R, c, r, k=B3, k2=B3, rot=rot)
    for (p, M) in (((-0.75, 6.9, 0.65), Rx(D(60))), ((0.85, 7.6, 0.45), Rx(D(50)) @ Rz(D(-30))), ((-0.45, 7.75, 0.45), Rx(D(40)))):
        blossom(x, R, p, M, 1.0)
    if R.at(2): motes(x, (0, 7.3, 0), 1.75, 8, (GL,), seed=69, size=0.05, yr=0.7)


def arms(x, R):                                   # LEAVES: citrus leaf spray + blossom + small orange
    to = petiole(x, R, B, to=(1.0, 5.65, 0.05))
    x.tube(B, [to, (1.65, 5.75, 0.1), (2.3, 5.55, 0.15)], 0.07, 0.05)
    for i, (t, side) in enumerate(((0.15, 1), (0.3, -1), (0.5, 1), (0.65, -1), (0.85, 1))):
        p = Vector((1.0, 5.65, 0.05)).lerp(Vector((2.3, 5.55, 0.15)), t)
        citrus_leaf(x, B if i % 2 else B2, tuple(p), Ry(D(-10 - 60 * side)) @ Rz(D(-15)) @ Rx(D(30 * side)), 0.95 - 0.08 * i, 0.46,
                    rib=GL if R.at(1) else B2)
    citrus_leaf(x, B, (2.3, 5.55, 0.15), Ry(D(-5)) @ Rz(D(-20)), 0.75, 0.4, rib=B2)
    blossom(x, R, (1.6, 6.0, 0.35), Rx(D(45)), 1.1)
    x.st(B, (1.9, 5.7, 0.1), (1.9, 5.3, 0.1), 0.05, 0.05)
    bball(x, R, (1.9, 5.05, 0.15), 0.26, k=B3, k2=B3)
    if R.at(2): motes(x, (2.0, 6.1, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: two hanging basketball oranges
    to = twig(x, R, B3, to=(1.35, 6.75, 0.05))
    x.tube(B3, [to, (1.9, 6.9, 0.08), (2.38, 6.78, 0.1)], 0.07, 0.05)
    x.st(B3, (1.35, 6.75, 0.05), (1.35, 6.45, 0.05), 0.06, 0.06)
    bball(x, R, (1.35, 5.85, 0.1), 0.62, rot=0.3)
    x.st(B3, (2.38, 6.78, 0.1), (2.38, 6.55, 0.1), 0.05, 0.05)
    bball(x, R, (2.38, 6.1, 0.12), 0.46, rot=-0.4)
    for (p, M) in (((1.9, 6.88, 0.08), Ry(D(30)) @ Rx(D(25))), ((1.5, 6.75, 0.05), Ry(D(150)) @ Rx(D(-20)))):
        citrus_leaf(x, B4, p, M, 0.55, 0.26)
    if R.at(2): motes(x, (1.9, 5.6, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: hoop-and-net trellis framed by leaves
    frond_mount(x, R, B)
    fan(x, B, (0, 4.85, -1.6), 5, 1.4, 0.5, 58, 122, rib=GL if R.at(1) else B2, droop=0.08, seg=5, kinds=(B, B2), dz=-0.05)
    f = x.sub(Rx(D(90)), (0, 5.95, -1.45))
    f.ring(B3, (0, 0, 0), 0.56, 0.7, 0.1, n=14)                                     # hoop rim
    for i in range(8):                                                               # net strands
        a0 = 2 * math.pi * i / 8; a1 = a0 + 2 * math.pi / 8 * 1.5
        p0 = (0.66 * math.cos(a0), -0.06, 0.66 * math.sin(a0)); p1 = (0.3 * math.cos(a1), -0.1, 0.3 * math.sin(a1) + 0.0)
        if math.sin(a0) < 0.3: f.st(B4, p0, (p1[0], -0.08 - 0.02 * (i % 2), p1[2] - 0.75), 0.04, 0.04)
    x.st(B, (0, 5.0, -1.2), (0, 5.4, -1.4), 0.1, 0.1)
    bball(x, R, (0.0, 5.55, -1.3), 0.34, k=B3, k2=B3)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: fruiting branches
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.4, -1.2), (2.3, 6.85, -1.45), (2.85, 6.75, -1.6)], 0.1, 0.06)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.05, -1.5), (2.65, 5.0, -1.6)], 0.09, 0.05)
    for (p, M, L) in (((2.85, 6.75, -1.6), Ry(D(-10)) @ Rz(D(45)) @ Rx(D(60)), 0.65), ((1.5, 6.45, -1.25), Ry(D(-80)) @ Rz(D(25)) @ Rx(D(60)), 0.65),
                      ((2.65, 5.0, -1.6), Ry(D(-5)) @ Rz(D(-20)) @ Rx(D(60)), 0.65), ((2.0, 6.75, -1.4), Ry(D(-130)) @ Rz(D(30)), 0.6),
                      ((1.8, 5.15, -1.45), Ry(D(-100)) @ Rz(D(-10)) @ Rx(D(50)), 0.55)):
        citrus_leaf(x, B2, p, M, L, L * 0.48, rib=GL if R.at(1) else None)
    x.st(B, (2.3, 6.83, -1.45), (2.3, 6.5, -1.45), 0.05, 0.05)
    bball(x, R, (2.3, 6.1, -1.45), 0.4, k=B3, k2=B3)
    x.st(B, (2.2, 5.03, -1.5), (2.2, 4.75, -1.5), 0.05, 0.05)
    bball(x, R, (2.2, 4.42, -1.5), 0.33, k=B3, k2=B3)
    blossom(x, R, (1.25, 6.5, -1.0), Rx(D(70)), 0.9)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: basketball orange seed + hoop ring
    seed_base(x, R, DK)
    bball(x, R, (0, 0.0, 0), 0.92, leaf=B3, rot=0.4)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.25
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.09, 0.09, up=(0, 0, 1))
    for i in range(10):                                                              # net knots
        a = 2 * math.pi * i / 10; d = Vector((math.cos(a), math.sin(a), 0))
        x.st('Ring1', tuple(d * 1.3), tuple(d * 1.42), 0.07, 0.07, up=(0, 0, 1))
