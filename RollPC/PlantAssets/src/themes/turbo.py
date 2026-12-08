# TURBO - Exploit components (rank 13, T2), seed Zero-Day (T2 via THEME['tierup']).
# Idea: pinwheel wind-flower. Plant first: a wind-swept flower whose petals are the folded vanes of a paper pinwheel
# (4 big candy vanes + 4 inner vanes, each with a curled-forward corner), green sepal star behind, gold pin hub with
# stamens. Leaves = wind-swept ribbon leaves + a pinwheel bud, fruits = round striped seed pods with propeller caps,
# frond = fan of blades with candy tips around a spinning pinwheel, vines = spiral wind tendrils with pinwheel flowers.
import math
from mathutils import Vector
from pbase import *

RED, YEL, BLUE, MINT, GRN, GRN2, WHITE, GOLD, INK = (0.97, 0.26, 0.28), (1.0, 0.82, 0.18), (0.22, 0.55, 0.98), (0.32, 0.88, 0.66), \
    (0.22, 0.66, 0.30), (0.42, 0.82, 0.36), (0.97, 0.97, 1.0), (1.0, 0.72, 0.16), (0.14, 0.14, 0.24)
THEME = {
    'name': 'turbo', 'tierup': (10, 2),
    'colors': {'Body': GRN, 'Body2': RED, 'Body3': YEL, 'Body4': BLUE, 'Dark': INK, 'Ring1': RED, 'Ring2': YEL},
    'slot_colors': {
        'legs': {'Body': WHITE, 'Body2': RED, 'Body3': BLUE, 'Body4': YEL},
        'torso': {'Body': GRN, 'Body2': GRN2, 'Body3': YEL, 'Body4': RED},
        'head': {'Body': RED, 'Body2': YEL, 'Body3': BLUE, 'Body4': MINT},
        'shoulders': {'Body': GRN, 'Body2': RED, 'Body3': YEL, 'Body4': BLUE},
        'core': {'Body': YEL, 'Body2': RED, 'Body3': BLUE, 'Body4': GRN},
    },
}


def vane(f, k, a, r, curl, th, seg=4, z=0.0):
    # pinwheel vane: flat triangle hub -> edge middle (a + 45 deg, 0.72 r) -> half corner, plus the corner flap that
    # curls toward +Z (one solid slab each -> reads as folded paper, not shards)
    P1 = Vector((r * math.cos(a), r * math.sin(a), 0)); P2 = Vector((0.72 * r * math.cos(a + D(45)), 0.72 * r * math.sin(a + D(45)), 0))
    H = P1.normalized() * 0.03; Z = Vector((0, 0, 1))
    def slab(pts, t):
        f.hull(k, [tuple(p + Z * (z + dz)) for p in pts for dz in (-t / 2, t / 2)])
    slab([H, P2, P1 * 0.5], th)
    slab([P1 * 0.5, P2 * 0.98, P1 * 0.78 + Z * curl * 0.35, P1 + Z * curl, (P1 + P2) * 0.5 + Z * curl * 0.45], th * 0.9)


def pinwheel(x, c, r, M=None, kinds=(B, B2, B3, B4), inner=None, curl=0.45, th=0.08, hub=GOLD, rot=D(45), stam=True):
    f = x.sub(M, c)
    for i in range(4): vane(f, kinds[i % len(kinds)], rot + i * math.pi / 2, r, curl * r, th, z=0.0)
    if inner:
        for i in range(4): vane(f, inner[i % len(inner)], rot + D(45) + i * math.pi / 2, r * 0.58, curl * r * 0.7, th, seg=3, z=th * 1.1)
    hk = hub if hub in KINDS else B3
    f.hull(hk, [(0.16 * r * math.cos(2 * math.pi * i / 8), 0.16 * r * math.sin(2 * math.pi * i / 8), zz) for i in range(8) for zz in (-0.05, 0.16 * r + 0.1)])
    if stam:
        for i in range(8):
            a = 2 * math.pi * i / 8
            f.shard(hk, (0.12 * r * math.cos(a), 0.12 * r * math.sin(a), 0.14 * r), (0.24 * r * math.cos(a), 0.24 * r * math.sin(a), 0.3 * r + 0.08), 0.025, n=4, tip=0.5)
    return f


def legs(x, R):                                   # POT: white pot with candy swirl stripes and a blue rim
    prof = [(0.0, 0.95, B3), (0.2, 1.08, B), (1.5, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.3, clumps=B4)
    for i in range(6):                                                                 # swirl stripes
        a0 = -math.pi / 2 + 0.12 + i * 0.52
        q = []
        for j in range(7):
            t = j / 6; y = 0.35 + 2.1 * t; r = 1.1 + 0.18 * t + 0.035; a = a0 + 0.9 * t
            if -math.pi / 2 + 0.05 < a < math.pi / 2 - 0.05: q.append((r * math.cos(a), y, r * math.sin(a)))
        for p0, p1 in zip(q[:-1], q[1:]): x.st(B2 if i % 2 else B4, p0, p1, 0.2, 0.06, up=(p0[0], 0, p0[2]))
    for i, f in enumerate(x.around(3, -60, 60)):
        pinwheel(f, (1.3, 2.0, 0), 0.3, M=Ry(D(90)), kinds=(B2, B4, B2, B4), curl=0.15, th=0.05, hub=B3, stam=False)


def torso(x, R):                                  # STEM: green stem twisted by the wind, leaf flags, yellow nodes
    pts = [(0, 2.5, 0), (0.08, 3.6, 0.04), (-0.07, 4.8, -0.03), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B3)
    for (y, a, k) in ((3.3, 0.3, B), (3.95, 2.4, B2), (4.6, 4.4, B), (5.2, 1.4, B2)):
        x.cyl(B3, (0, y - 0.15, 0), 0.4, 0.1, n=8)
        vleaf(x, k, -a, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.55, 0.28, rise=0.35, droop=0.1, th=0.08, n=5, r0=0.0, roll=D(40), tipk=B4)


def head(x, R):                                   # BLOOM: big pinwheel flower, sepal star behind, gold pin hub
    neck(x, R, 'Body4')
    f = x.sub(Rx(D(-8)), (0, 7.02, 0.15))
    petal_ring(f, (0, 0, -0.16), Rx(D(90)), 8, 0.3, 0.72, 0.4, kinds=(DK,), th=0.07, cup=-0.1, rot=D(22.5))   # dark sepal star
    pinwheel(f, (0, 0, -0.15), 1.12, kinds=(B3, B4, B, B2), curl=0.25, th=0.08, hub=B2, rot=0.0, stam=False)   # back layer
    pinwheel(f, (0, 0, 0), 1.55, kinds=(B, B2, B3, B4), inner=None, curl=0.42, th=0.1, hub=GOLD if False else B2)
    x.tube('Body4', [(0, 6.2, 0), (0, 6.7, 0.05), (0, 7.0, 0.05)], 0.12, 0.1)
    if R.at(2):
        for i in range(4):
            a = D(45) + i * math.pi / 2
            f.st(GL, (0.3 * math.cos(a), 0.3 * math.sin(a), 0.09), (1.1 * math.cos(a), 1.1 * math.sin(a), 0.09 + 0.42 * 1.55 * 0.5), 0.05, 0.03)
        motes(x, (0, 7.3, 0), 1.85, 10, (GL, B3), seed=75, size=0.06, yr=0.6, shard=True)


def arms(x, R):                                   # LEAVES: wind-swept ribbon leaves + a pinwheel bud
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    for (L, W, yaw, roll, rise, k) in ((2.1, 0.5, -10, 50, 0.6, B), (1.6, 0.42, 25, 20, 0.2, B2), (1.4, 0.38, -38, 70, 0.75, B2)):
        f = vleaf(x, k, D(yaw), to, L, W, rise=rise, droop=0.75, th=0.08, n=7, r0=0.0, roll=D(roll), rib=B3)
    x.tube(B, [to, (1.3, 6.05, 0.3), (1.6, 6.3, 0.45)], 0.05, 0.04)
    pinwheel(x, (1.6, 6.3, 0.5), 0.42, kinds=(B2, B3, B4, B3), curl=0.4, th=0.06, hub=B3, stam=False)
    if R.at(2): motes(x, (2.0, 5.7, 0.2), 0.6, 6, (GL,), seed=6, size=0.05, yr=0.4, shard=True)


def seed_pod(x, R, c, r, M=None):
    f = x.sub(M, c)
    puff(f, B2, (0, 0, 0), r, ry=r * 1.1, n=10, kinds=(B2, B3, B2, B3, B2, B3))
    f.cyl(B, (0, r * 1.1, 0), 0.07, 0.14, n=6)
    for i in range(4):                                                                 # propeller cap
        a = 2 * math.pi * i / 4 + 0.4
        f.blade(B4, (0, r * 1.18, 0), (r * 1.05 * math.cos(a), r * 1.32, r * 1.05 * math.sin(a)), r * 0.55, th=0.04, up=(0, 1, 0), mid=0.6, base=0.3)
    return f


def shoulders(x, R):                              # FRUITS: round striped seed pods with propeller caps
    to = twig(x, R, B, to=(1.4, 6.2, 0.05))
    x.tube(B, [to, (1.95, 6.3, 0.08), (2.45, 6.1, 0.1)], 0.06, 0.045)
    for (p, L, r) in (((1.4, 6.2, 0.05), 0.3, 0.3), ((1.95, 6.3, 0.08), 0.5, 0.24), ((2.45, 6.1, 0.1), 0.28, 0.27)):
        b = hang(x, B, p, L)
        seed_pod(x, R, (b[0], b[1] - r * 1.2, b[2]), r)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL,), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: blade fan with candy tips around a spinning pinwheel
    frond_mount(x, R, B2)
    fan(x, B, (0, 4.95, -1.05), 7, 1.6, 0.36, 60, 120, z=0.0, rib=B3, tipk=B2, th=0.08, dz=-0.09, kinds=(B, B))
    pinwheel(x, (0, 5.55, -1.5), 0.7, M=Ry(D(180)), kinds=(B2, B3, B4, B3), inner=None, curl=0.35, th=0.07, hub=B3, stam=False)
    pinwheel(x, (0, 5.55, -1.22), 0.5, kinds=(B2, B3, B4, B3), curl=0.3, th=0.06, hub=B3, stam=False)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.75, 8, (GL, B3), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: spiral wind tendrils ending in pinwheel flowers
    s = vine_root(x, R, B)
    q = []
    for i in range(25):
        t = i / 24; q.append((0.66 + 2.0 * t + 0.25 * math.sin(t * 9), 5.74 + 1.1 * t + 0.28 * math.cos(t * 9), -0.96 - 0.6 * t))
    x.tube(B, q, 0.08, 0.05, seg=20)
    q2 = []
    for i in range(21):
        t = i / 20; q2.append((0.66 + 1.8 * t + 0.22 * math.sin(t * 8 + 1), 5.74 - 0.9 * t + 0.22 * math.cos(t * 8 + 1), -0.96 - 0.55 * t))
    x.tube(B, q2, 0.07, 0.05, seg=16)
    pinwheel(x, q[-1], 0.55, M=Ry(D(-20)), kinds=(B2, B3, B4, B3), curl=0.4, th=0.06, hub=B3, stam=False)
    pinwheel(x, q2[-1], 0.45, M=Ry(D(-20)), kinds=(B4, B3, B2, B3), curl=0.4, th=0.06, hub=B3, stam=False)
    for (t, a) in ((0.35, 30), (0.6, -20)):
        p = q[int(t * 24)]; vleaf(x, B, 0, p, 0.6, 0.24, rise=0.15, droop=0.2, th=0.07, n=4, r0=0.0, M=Rz(D(a)) @ Rx(D(75)))
    if R.at(2):
        for i in range(3):
            y = 6.5 + 0.35 * i
            x.st(GL, (1.2 + 0.2 * i, y, -1.6), (2.0 + 0.2 * i, y + 0.1, -1.7), 0.04, 0.04)
        motes(x, (2.2, 6.0, -1.25), 0.8, 6, (GL, B3), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: striped seed with pinwheel cap + spinning vane ring
    seed_base(x, R, DK)
    puff(x, B, (0, -0.1, 0), 0.72, ry=0.78, n=12, kinds=(B, B2, B, B2, B, B2))
    pinwheel(x, (0, 0.05, 0.72), 0.62, kinds=(B3, B4, B3, B4), curl=0.35, th=0.06, hub=B, stam=False)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL,), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.2
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.07, 0.07, up=(0, 0, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6
        x.blade('Ring2' if i % 2 else 'Ring1', (1.2 * math.cos(a), 1.2 * math.sin(a), 0.04), (1.42 * math.cos(a + 0.35), 1.42 * math.sin(a + 0.35), 0.1), 0.24, th=0.05, up=(0, 0, 1))
