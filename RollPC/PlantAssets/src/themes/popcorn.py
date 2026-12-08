# POPCORN - Meltdown components (rank 23, T3 top tier), seed Meltdown (T3).
# Idea: POPCORN FLOWER WITH POPPING KERNELS (plant first: a corn plant whose flower is a burst of popped corn spilling
# out of a peeled husk). Pot = red / white striped popcorn bucket with a butter star and popcorn spilling on the soil;
# stem = golden corn stalk with butter nodes and green leaf sheaths; bloom = big lumpy popcorn dome bursting from a
# green husk cup, butter patches, flying golden kernels and glowing "pop" sparks, halo + orbits (T3); leaves = long
# corn leaves with butter midribs; fruits = hanging mini cobs popping at the tip; frond = red / white striped burst fan
# tipped with popcorn; vines = tendrils with popcorn clusters. Seed = golden kernel popping open + spinning popcorn ring.
import math
from mathutils import Vector, Matrix
from pbase import *

CREAM, GREEN, BUTTER, RED, WHITE, HUSK, KERNEL = (1.0, 0.95, 0.80), (0.30, 0.66, 0.22), (1.0, 0.80, 0.18), (0.90, 0.10, 0.14), \
    (0.98, 0.97, 0.95), (0.90, 0.70, 0.30), (0.98, 0.58, 0.10)
THEME = {
    'name': 'popcorn',
    'colors': {'Body': CREAM, 'Body2': GREEN, 'Body3': BUTTER, 'Body4': RED, 'Dark': (0.12, 0.06, 0.04),
               'Ring1': CREAM, 'Ring2': RED},
    'slot_colors': {
        'legs': {'Body': WHITE, 'Body2': RED, 'Body3': CREAM, 'Body4': BUTTER},
        'torso': {'Body': HUSK, 'Body2': GREEN, 'Body3': BUTTER, 'Body4': RED},
        'arms': {'Body': GREEN, 'Body2': BUTTER, 'Body3': HUSK, 'Body4': RED},
        'shoulders': {'Body': BUTTER, 'Body2': GREEN, 'Body3': CREAM, 'Body4': KERNEL},
        'reactor': {'Body': RED, 'Body2': WHITE, 'Body3': CREAM, 'Body4': BUTTER},
        'wings': {'Body': GREEN, 'Body2': CREAM, 'Body3': BUTTER, 'Body4': RED},
        'core': {'Body': KERNEL, 'Body2': CREAM, 'Body3': BUTTER, 'Body4': RED},
    },
}

_LUMPS = ((0.8, 0.5, 0.3), (-0.7, 0.6, 0.4), (0.1, 0.4, -0.9), (0.2, -0.6, 0.75), (-0.5, -0.4, -0.6))


def pop(x, c, s, k=B, k2=B3, rot=0.0, n=6):
    """popped kernel: centre ball + 5 lumps (cauliflower look), one lump butter-coloured"""
    x.ball(k, c, 0.2 * s, n=n)
    ca, sa = math.cos(rot), math.sin(rot)
    for i, (dx, dy, dz) in enumerate(_LUMPS):
        d = Vector((dx * ca - dz * sa, dy, dx * sa + dz * ca)).normalized()
        x.ball(k2 if i == 2 else k, tuple(Vector(c) + d * 0.17 * s), 0.14 * s, n=5)


def kernel(x, c, d, s, k=B4, tip=B2):
    """unpopped golden kernel: teardrop pointing along d"""
    d = Vector(d).normalized(); M = d.to_track_quat('Y', 'Z').to_matrix()
    lathe(x, k, c, [(0.0, 0.0), (0.1 * s, 0.1 * s), (0.25 * s, 0.12 * s), (0.36 * s, 0.0)], n=6, M=M)


def legs(x, R):                                   # POT: red / white striped popcorn bucket
    prof = [(0.0, 0.92, B), (0.3, 0.98, B), (2.56, 1.34, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.2, clumps=B3)
    for i, f in enumerate(x.around(5, -90, 90)):
        if i % 2 == 0: f.st(B2, (0.99 + 0.03, 0.35, 0), (1.31 + 0.03, 2.5, 0), 0.4, 0.05, up=(1, 0, 0))
    f = x.sub(Ry(-D(36)))
    f.star(B4, (1.24, 1.4, 0), 0.36, th=0.1, M=Ry(D(90)) @ Rz(D(0)))
    for (px, pz, s, r) in ((0.5, 0.45, 0.9, 0.2), (0.85, -0.2, 0.8, 1.3), (0.3, -0.65, 0.75, 2.2), (0.95, 0.5, 0.65, 0.8)):
        pop(x, (px, SOIL_Y + 0.12, pz), s, B3, B4, rot=r, n=5)


def torso(x, R):                                  # STEM: golden corn stalk, butter nodes, green sheaths
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B2)
    for i, y in enumerate((3.15, 3.95, 4.75, 5.5)):
        x.cyl(B3, (0, y, 0), 0.4, 0.12, n=8)
        a = D(70 + 150 * i); dx, dz = math.cos(a), math.sin(a)
        x.blade(B2, (dx * 0.3, y, dz * 0.3), (dx * 0.86, y + min(0.85, 6.05 - y), dz * 0.86), 0.42, th=0.07, up=(dx, -0.3, dz), mid=0.3, base=0.8)
        if R.at(2): x.ball(GL, (dx * -0.38, y, dz * -0.38), 0.07, n=5)
    pop(x, (0.38, 4.4, 0.42), 0.6, B3, B4, rot=0.4, n=5)


def head(x, R):                                   # BLOOM: lumpy popcorn dome bursting from a husk cup
    neck(x, R, B2)
    petal_ring(x, (0, 6.32, 0), None, 7, 0.25, 0.95, 0.46, kinds=(B2,), th=0.07, cup=0.55, rot=D(10), seg=3, tip=0.12, tipk=B3)
    puff(x, B, (0, 7.15, 0), 0.82, ry=0.62, n=10)
    pieces = [(0, 7.78, 0.2, 1.4), (0.55, 7.55, 0.45, 1.2), (-0.55, 7.55, 0.45, 1.2), (0.95, 7.3, -0.05, 1.2), (-0.95, 7.3, -0.05, 1.2),
              (0.0, 7.35, 0.75, 1.15), (0.45, 7.72, -0.5, 1.1), (-0.45, 7.72, -0.5, 1.1), (0.0, 7.8, -0.25, 0.95), (0.0, 6.95, 0.8, 1.0)]
    for i, (px, py, pz, s) in enumerate(pieces): pop(x, (px, py, pz), s, B, B3, rot=0.9 * i)
    for i, (px, py, pz, s) in enumerate(((1.55, 7.75, 0.2, 0.75), (-1.55, 7.75, 0.2, 0.75))):   # popping out
        pop(x, (px, py, pz), s, B, B3, rot=2.0 + i)
        sd = 1 if px > 0 else -1
        x.shard(GL if R.at(1) else B3, (1.1 * sd, 7.6, 0.15), (1.35 * sd, 7.7, 0.18), 0.04, n=4, tip=0.5, btip=0.5)
    for (p, d) in (((1.3, 7.2, 0.45), (1, 0.4, 0.3)), ((-1.3, 7.2, 0.45), (-1, 0.4, 0.3)), ((0.9, 7.8, -0.15), (1, 0.5, 0))):
        kernel(x, p, d, 0.7, k=B3)
    if R.at(2):                                                                   # pop sparks
        for i in range(6):
            a = D(30 + 60 * i); p = Vector((1.45 * math.cos(a), 7.15, 1.45 * math.sin(a)))
            x.star(GL, tuple(p), 0.13, th=0.04, M=Ry(-a + D(90)))
    if R.at(3):
        torus(x, GL, (0, 8.12, 0.0), 0.45, 0.045, n=14, m=4)
        orbit(x, (0, 7.4, 0), 1.95, 12, M=Rx(D(12)), kinds=(GL, B3, AC, B4), size=0.085, shard=True)
        orbit(x, (0, 7.9, 0), 1.25, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: long corn leaves with butter midribs
    petiole(x, R, B, to=(0.7, 5.45, 0.05))
    for j, (yaw, L, W, k) in enumerate(((-18, 2.35, 0.46, B), (12, 2.4, 0.42, B3), (22, 1.9, 0.4, B))):
        vleaf(x, k, D(yaw), (0.7, 5.45 + 0.03 * j, 0.05), L, W, rise=0.6, droop=1.4, th=0.08, n=7, r0=0.0, rib=B2,
              roll=D(40), ribw=0.04, tipk=B4 if j == 1 else None)
    pop(x, (1.0, 5.65, 0.25), 0.55, B3, B2, rot=1.0, n=5)
    if R.at(2): x.ball(GL, (0.7, 5.62, 0.2), 0.08, n=5)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def cob(x, c, r, h, glow=None):
    """mini corn cob hanging tip-down from c: lobed kernel rows + peeled husk + popcorn popping at the tip"""
    lathe(x, B, (c[0], c[1] - h, c[2]), [(0.0, 0.0), (0.08 * h, 0.6 * r), (0.4 * h, r), (0.8 * h, 0.9 * r), (h, 0.5 * r)], n=10,
          lobes=8, dent=0.18, kinds=(B, B4))
    for i in range(3):
        a = D(120 * i + 20); d = Vector((math.cos(a), 0, math.sin(a)))
        x.blade(B2, tuple(Vector(c) + d * r * 0.4), tuple(Vector(c) + d * r * 1.25 + Vector((0, -h * 0.55, 0))), r * 1.1, th=0.05,
                up=tuple(d), mid=0.4, base=0.6)
    pop(x, (c[0], c[1] - h - 0.12, c[2]), r * 2.4, B3, B, rot=c[0], n=5)
    if glow: x.ball(glow, (c[0] + r * 0.5, c[1] - h - 0.3, c[2] + r * 0.4), 0.06, n=5)


def shoulders(x, R):                              # FRUITS: hanging mini cobs popping at the tip
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r, h) in (((1.3, 6.55, 0.0), 0.24, 0.85), ((2.45, 6.6, 0.05), 0.2, 0.7)):
        b = hang(x, B2, p, 0.1, 0.05)
        cob(x, b, r, h, glow=GL if R.at(2) else None)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: red / white striped burst fan tipped with popcorn
    frond_mount(x, R, B)
    p0 = Vector((0, 4.45, -1.15))
    for i, a in enumerate((63, 76, 90, 104, 117)):
        L = 2.05 - abs(i - 2) * 0.17; d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); z = -0.06 * (i % 2)
        a0 = p0 + Vector((0, 0, z))
        x.blade(B if i % 2 == 0 else B2, tuple(a0), tuple(a0 + d * L), 0.5, th=0.08, up=(0, 0, 1), mid=0.75, base=0.35)
        x.st(B2 if i % 2 == 0 else B, tuple(a0 + d * 0.3 + Vector((0, 0, 0.03))), tuple(a0 + d * L * 0.8 + Vector((0, 0, 0.03))), 0.12, 0.1, up=(0, 0, 1))
        pop(x, tuple(a0 + d * (L + 0.12) - Vector((0, 0, 0.05))), 0.7, B3, B4, rot=i, n=5)
    x.star(B4, (0, 4.45, -1.32), 0.35, th=0.1)
    if R.at(2): x.ball(GL, (0, 4.45, -1.42), 0.09, n=5)
    if R.at(3): orbit(x, (0, 5.7, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: green tendrils with popcorn clusters
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.05, 7.15, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.95, 4.25, -1.6)])):
        c = crv(pts, 10)
        x.chain(B, [tuple(p) for p in c], 0.09, 0.05, step=0.1)
        e = c[-1]
        pop(x, tuple(e), 1.0, B2, B3, rot=j)
        pop(x, tuple(c[6] + Vector((0, 0.18, 0.05))), 0.7, B2, B3, rot=j + 1, n=5)
        vleaf(x, B, D(-30), tuple(c[3]), 0.7, 0.2, rise=0.25, droop=0.4, th=0.05, n=4, r0=0.0, roll=D(60), rib=B3, ribw=0.03)
        kernel(x, tuple(c[8] + Vector((0.05, -0.2, 0.0))), (0.3, -1, 0), 0.6, k=B3)
        if R.at(2): x.ball(GL, tuple(c[4] + Vector((0, 0.1, 0.06))), 0.07, n=5)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: golden kernel popping open + spinning popcorn ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.05, 0), [(0.0, 0.0), (0.25, 0.42), (0.9, 0.78), (1.45, 0.8), (1.8, 0.62)], n=12)
    x.cyl(B3, (0, 0.78, 0), 0.62, 0.08, n=12)
    for i, (px, py, pz, s) in enumerate(((0, 1.02, 0, 1.35), (0.42, 0.95, 0.28, 0.9), (-0.42, 0.95, 0.28, 0.9), (0.0, 0.92, -0.45, 0.9))):
        pop(x, (px, py, pz), s, B2, B3, rot=i)
    x.ball(B4, (0, -0.95, 0.0), (0.2, 0.12, 0.2), n=6)
    if R.at(1):
        for a in (0.6, 2.0, 3.6, 5.0): x.st(GL, (0.79 * math.cos(a), -0.2, 0.79 * math.sin(a)), (0.81 * math.cos(a), 0.5, 0.81 * math.sin(a)), 0.06, 0.06, up=(math.cos(a), 0, math.sin(a)))
    for i in range(8):                                                           # Ring1 popcorn in the XY plane
        a = 2 * math.pi * i / 8 + 0.2
        p = (1.22 * math.cos(a), 1.22 * math.sin(a), 0)
        pop(x, p, 0.9, 'Ring1' if i % 2 else 'Ring2', 'Ring1', rot=i, n=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
