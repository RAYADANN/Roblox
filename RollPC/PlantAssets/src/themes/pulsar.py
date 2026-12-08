# PULSAR - Overflow components (rank 9, T1), seed Overflow (rank 9, T1).
# Idea: pulsing blue star orchid with orbit rings. Plant first: a big front-facing moth orchid (dorsal + lateral sepals,
# two wide petals, lip) in blue/cyan with a white star heart; the cosmic part is the tilted orbit ring with planet beads.
# Pot = navy planet pot with a flat ring and star dots, stem = slim orchid stalk with glowing nodes and two orbit rings,
# bloom = big star orchid + orbit ring, leaves = broad orchid leaves with an aerial root, fruits = hanging round star buds
# with orbit hoops, frond = star burst on a fan of orchid leaves, vines = arching orchid spray with small orchids.
# Seed = striped planet seed with two spinning orbits (Ring1, Ring2).
import math
from mathutils import Vector
from pbase import *

NAVY, BLUE, CYAN, WHITE, VIOLET, LEAF, LEAF2 = (0.12, 0.16, 0.46), (0.22, 0.46, 0.96), (0.40, 0.86, 1.0), (0.95, 0.97, 1.0), (0.56, 0.38, 0.96), (0.14, 0.44, 0.40), (0.26, 0.62, 0.52)
SOILC = (0.12, 0.10, 0.18)
THEME = {
    'name': 'pulsar',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': CYAN, 'Body4': NAVY, 'Dark': SOILC, 'Ring1': CYAN, 'Ring2': VIOLET},
    'slot_colors': {
        'legs': {'Body': NAVY, 'Body2': BLUE, 'Body3': WHITE, 'Body4': CYAN},
        'head': {'Body': BLUE, 'Body2': CYAN, 'Body3': WHITE, 'Body4': VIOLET, 'Dark': NAVY},
        'shoulders': {'Body': BLUE, 'Body2': CYAN, 'Body3': WHITE, 'Body4': LEAF},
        'reactor': {'Body': LEAF, 'Body2': LEAF2, 'Body3': WHITE, 'Body4': BLUE},
        'wings': {'Body': LEAF, 'Body2': BLUE, 'Body3': WHITE, 'Body4': CYAN},
        'core': {'Body': BLUE, 'Body2': NAVY, 'Body3': WHITE, 'Body4': LEAF},
    },
}
oval = lambda t: max(0.2, math.sin(math.pi * (0.06 + 0.9 * t))) ** 0.6
petal = lambda t: max(0.22, math.sin(math.pi * (0.1 + 0.86 * t))) ** 0.8


def orchid(x, R, c, s, M=None, pet=B, rib=B2, sep=B4, star=B3, lip=B4):
    """front-facing moth orchid (face +Z of frame M at c), s = scale (1 = petal span ~3.4)"""
    f = x.sub(M, c)
    leafM = lambda a: Rz(D(a)) @ Rx(D(90))
    for a, L, W, z, k in ((90, 0.92, 0.5, 0.0, sep), (-58, 0.95, 0.46, 0.0, sep), (-122, 0.95, 0.46, 0.0, sep)):
        vleaf(f, k, 0, (0, 0, z), L * s, W * s, rise=0.0, droop=0.0, th=0.1 * s + 0.02, n=5, r0=0.1 * s, tipk=star, M=leafM(a))
    for a in (12, 168):                                                         # two wide petals
        vleaf(f, pet, 0, (0, 0, 0.1 * s), 1.5 * s, 1.2 * s, rise=0.0, droop=0.0, th=0.1 * s + 0.02, n=8, r0=0.12 * s, shape=petal,
              rib=rib, M=leafM(a), ribw=0.05 * s, tipk=rib)
    f.bc(star, (0, 0, 0.2 * s), (0.2 * s, 0.2 * s, 0.08 * s))                         # white star heart
    for i in range(5):
        a = math.pi / 2 + 2 * math.pi * i / 5
        f.taper(star, (0, 0, 0.22 * s), (0.5 * s * math.cos(a), 0.5 * s * math.sin(a), 0.22 * s), 0.22 * s, 0.02, up=(0, 0, 1))
    f.hull(lip, [(sx * 0.22 * s, -0.12 * s, 0.26 * s) for sx in (-1, 1)] + [(sx * 0.3 * s, -0.55 * s, 0.42 * s) for sx in (-1, 1)] +
           [(0, -0.75 * s, 0.4 * s), (0, -0.3 * s, 0.5 * s)])
    for sx in (-1, 1): f.bc(lip, (sx * 0.3 * s, -0.12 * s, 0.32 * s), 0.09 * s)
    f.bc(GL if R.at(1) else rib, (0, 0.02 * s, 0.32 * s), (0.08 * s, 0.12 * s, 0.06 * s))
    return f


def orbit(x, R, c, M, r, k=B3, beads=(B4, B2), n=20, w=0.08):
    f = x.sub(M, c); f.ring(k, (0, 0, 0), r - w, r + w * 0.6, w, n=n)
    for i, bk in enumerate(beads):
        a = 0.6 + 2.4 * i; f.ball(bk, (r * math.cos(a), 0, r * math.sin(a)), 0.13 + 0.05 * (i == 0), n=8)
    return f


def legs(x, R):                                   # POT: navy planet pot, flat ring, star dots
    prof = [(0.0, 0.8, B), (0.3, 1.06, B), (1.0, 1.3, B), (1.8, 1.28, B), (2.56, 1.18, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=2.1, clumps=B4)
    x.hring(B4, 1.12, 1.2, 1.28, 1.45, 12)                                          # planet ring
    x.hring(B2, 1.2, 1.26, 1.28, 1.38, 12)
    for i, f in enumerate(x.around(7, -82, 82)):                                     # stars + craters
        y = 0.55 + 0.25 * (i % 3) + (1.0 if i % 2 else 0.0)
        r = 1.0 + 0.3 * min(1, y / 1.0) if y < 1.0 else 1.3
        if i % 2: f.b(B3, r, r + 0.05, y - 0.05, y + 0.05, -0.05, 0.05)
        else: f.b(B2, r - 0.02, r + 0.04, y - 0.12, y + 0.12, -0.12, 0.12)


def torso(x, R):                                  # STEM: orchid stalk, glowing nodes, two orbit rings
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.32, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    for y in (3.5, 4.5, 5.4): x.cyl(B4, (0, y, 0), 0.36, 0.1, n=8)
    orbit(x, R, (0, 4.0, 0), Rx(D(18)) @ Rz(D(12)), 0.68, k=B3, beads=(B4, B2), n=16, w=0.06)
    orbit(x, R, (0, 5.0, 0), Rx(D(-16)) @ Rz(D(-10)), 0.62, k=B3, beads=(B2,), n=14, w=0.05)
    vleaf(x, B2, D(-20), (0.25, 3.0, 0.1), 0.6, 0.4, rise=0.3, droop=0.25, n=4, r0=0.0, shape=oval, roll=D(15))


def head(x, R):                                   # BLOOM: big star orchid + orbit ring
    neck(x, R, DK)
    x.tube(DK, [(0, 6.2, 0), (0, 6.55, 0.15), (0, 6.85, 0.4)], 0.1, 0.08)
    orchid(x, R, (0, 7.15, 0.45), 1.0, M=Rx(D(-10)))
    for i in range(2):                                                              # buds on the spike
        p = (0.0 + 0.0 * i, 6.55 + 0.2 * i, -0.25 - 0.3 * i); x.vball(B, p, (0.18, 0.2, 0.18), n=4)
    orbit(x, R, (0, 7.3, 0.15), Rx(D(16)) @ Rz(D(-8)), 1.82, k=B3, beads=(B4, B2, GL if R.at(1) else B3), n=24, w=0.08)


def arms(x, R):                                   # LEAVES: broad orchid leaves + aerial root
    to = petiole(x, R, B, to=(0.75, 5.5, 0.05))
    vleaf(x, B, D(-10), to, 2.15, 1.05, rise=0.35, droop=0.95, n=7, r0=0.0, shape=oval, rib=B3 if R.at(1) else B2, roll=D(25))
    vleaf(x, B2, D(-42), (0.7, 5.45, 0.05), 1.4, 0.72, rise=0.3, droop=0.7, n=5, r0=0.0, shape=oval, rib=B, roll=D(15))
    vleaf(x, B2, D(30), (0.7, 5.45, -0.05), 1.3, 0.66, rise=0.55, droop=0.45, n=5, r0=0.0, shape=oval, rib=B, roll=D(-10))
    x.tube(B4, [(0.75, 5.4, 0.15), (1.0, 4.6, 0.45), (0.95, 3.8, 0.55), (1.15, 3.2, 0.5)], 0.07, 0.05)
    x.bc(B3, (1.15, 3.12, 0.5), 0.07)


def shoulders(x, R):                              # FRUITS: hanging round star buds with orbit hoops
    to = twig(x, R, B4, to=(1.45, 6.6, 0.05))
    x.tube(B4, [to, (1.95, 6.78, 0.1), (2.32, 6.6, 0.12)], 0.07, 0.05)
    for (top, r, L) in (((1.45, 6.6, 0.05), 0.5, 0.45), ((2.32, 6.6, 0.12), 0.38, 0.3)):
        b = hang(x, B4, top, L, w=0.05); c = (b[0], b[1] - r, b[2])
        x.vball(B, c, r, n=4)
        for i in range(5):                                                          # star seam on the bud
            a = math.pi / 2 + 2 * math.pi * i / 5
            x.taper(B2, (c[0], c[1], c[2] + r * 0.85), (c[0] + r * 0.85 * math.cos(a), c[1] + r * 0.85 * math.sin(a), c[2] + r * 0.62), r * 0.34, 0.02, up=(0, 0, 1))
        x.bc(B3, (c[0], c[1], c[2] + r * 0.92), r * 0.2)
        orbit(x, R, c, Rx(D(20)) @ Rz(D(25)), r * 1.45, k=B3 if not R.at(1) else GL, beads=(B2,), n=14, w=0.05)


def reactor(x, R):                                # FROND: star burst on a fan of orchid leaves
    b = frond_mount(x, R, B4)
    fan(x, B, (0, 4.5, -1.05), 5, 2.1, 0.7, 68, 112, rib=B2, th=0.1, seg=6, kinds=(B, B2), dz=-0.06)
    c = (0, 5.75, -1.45)
    x.star(B3, c, 0.82, th=0.1, n=6)
    x.star(B4, (c[0], c[1], c[2] - 0.08), 1.0, th=0.08, n=6, M=Rz(D(30)))
    x.sub(Rx(D(90)), c).ring(B4, (0, 0.1, 0), 0.32, 0.42, 0.1, n=10)
    x.bc(GL if R.at(1) else B3, (c[0], c[1], c[2] + 0.12), (0.15, 0.15, 0.05))


def wings(x, R):                                  # VINES: arching orchid spray with small orchids
    s = vine_root(x, R, B)
    pts = [s, (1.3, 6.6, -1.2), (2.1, 7.1, -1.45), (2.85, 6.9, -1.7), (3.05, 6.3, -1.75)]
    x.tube(B, pts, 0.08, 0.05)
    for (p, sc_) in (((1.7, 6.95, -1.12), 0.36), ((2.6, 6.9, -1.45), 0.4), ((3.0, 6.05, -1.6), 0.3)):
        orchid(x, R, p, sc_, M=Ry(D(25)) @ Rx(D(-10)))
    x.tube(B, [s, (1.2, 5.3, -1.3), (1.9, 4.6, -1.6), (2.2, 3.9, -1.7)], 0.07, 0.04)
    for (p, r) in (((1.9, 4.55, -1.6), 0.16), ((2.2, 3.85, -1.7), 0.12)): x.vball(B2, p, r, n=4)
    if R.at(1):
        for p in ((1.25, 6.62, -1.2), (2.1, 7.12, -1.45)): x.bc(GL, p, 0.06)


def core(x, R):                                   # SEED: striped planet seed + two spinning orbits
    seed_base(x, R, DK)
    x.vball(B, (0, 0.05, 0), 0.82, n=6, kinds=(B, B2, B, B3, B, B2))
    vleaf(x, B4, D(30), (0.05, 0.85, 0), 0.5, 0.3, rise=0.45, droop=0.1, n=4, r0=0.0)
    vleaf(x, B4, D(170), (-0.05, 0.85, 0), 0.42, 0.26, rise=0.5, droop=0.1, n=4, r0=0.0)
    if R.at(1): x.b(GL, -0.15, 0.15, -0.15, 0.15, 0.82, 0.88)
    for (rr, kk, w, dz) in ((1.32, 'Ring1', 0.09, 0.0), (1.08, 'Ring2', 0.07, 0.05)):
        for i in range(22):
            t0 = 2 * math.pi * i / 22; t1 = 2 * math.pi * (i + 1) / 22
            x.st(kk, (rr * math.cos(t0), rr * math.sin(t0) + 0.05, dz), (rr * math.cos(t1), rr * math.sin(t1) + 0.05, dz), w, w, up=(0, 0, 1))
    x.ball('Ring1', (1.32 * math.cos(0.8), 1.32 * math.sin(0.8) + 0.05, 0), 0.16, n=6)
    x.ball('Ring2', (1.08 * math.cos(3.6), 1.08 * math.sin(3.6) + 0.05, 0.05), 0.12, n=6)
