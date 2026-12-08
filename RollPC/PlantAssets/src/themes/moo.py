# MOO - Fatal Error components (rank 16, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: cow-spotted milkweed. Plant first: a milkweed with broad white leaves splashed with black cow patches, pink star
# umbels and spiky milkweed pods bursting with silk floss. Bloom = a round white COW-HEAD flower: big pink muzzle with
# nostrils, big eyes on dark patches (front), floppy ear petals with pink insides, golden horns, a crest of pink milkweed
# umbel florets and a golden cowbell under the chin. Leaves = cow-spotted milkweed leaves, fruits = spotted milkweed
# pods (one split, silk floss), frond = fan of spotted leaves with pink umbel balls, vines = drifting silk-floss seeds.
# Pot = white milk bucket with cow spots, pink band and a cowbell. Seed = milkweed seed with a silk parachute.
import math, random
from mathutils import Vector
from pbase import *

WHITE, BLACK, PINK, GOLD, SAGE, BROWN = (0.97, 0.96, 0.93), (0.12, 0.11, 0.13), (1.0, 0.58, 0.70), (1.0, 0.78, 0.26), \
    (0.30, 0.56, 0.50), (0.50, 0.32, 0.20)
THEME = {
    'name': 'moo', 'tierup': (10, 2),
    'colors': {'Body': WHITE, 'Body2': BLACK, 'Body3': PINK, 'Body4': GOLD, 'Dark': (0.18, 0.12, 0.12), 'Ring1': BLACK, 'Ring2': WHITE},
    'slot_colors': {
        'torso': {'Body': SAGE, 'Body2': BLACK, 'Body3': WHITE, 'Body4': PINK},
        'core': {'Body': BROWN, 'Body2': WHITE, 'Body3': PINK, 'Body4': GOLD},
    },
}


def spots(x, k, c, r, n, seed, size=0.26, ry=None, front=False):
    """flattened cow patches on a sphere/ellipsoid surface (c, r, ry)"""
    rnd = random.Random(seed); ry = ry or r
    for i in range(n):
        a = rnd.uniform(0, 2 * math.pi); e = rnd.uniform(-0.6, 0.8)
        if front and math.sin(a) > 0.55 and e < 0.5: a += math.pi
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        p = Vector(c) + Vector((d.x * r, d.y * ry, d.z * r)) * 0.97
        M = d.to_track_quat('Y', 'Z').to_matrix()
        s = size * rnd.uniform(0.7, 1.2)
        puff(x, k, tuple(p), s, ry=0.07, n=7, M=M, rot=rnd.random())


def leaf_spots(f, k, L, W, rise, droop, th, n, seed, r0=0.1):
    """cow patches on top of a vleaf frame"""
    rnd = random.Random(seed)
    for i in range(n):
        t = rnd.uniform(0.2, 0.8); w = W / 2 * math.sin(math.pi * (0.12 + 0.85 * t)) * 0.6
        z = rnd.uniform(-w, w); y = rise * t - droop * t * t; u = r0 + L * t; s = rnd.uniform(0.12, 0.2) * (W / 1.0)
        f.b(k, u - s, u + s * 0.8, y + th / 2 - 0.02, y + th / 2 + 0.03, z - s * 0.8, z + s)


def umbel(x, R, c, r, k=B3, n=9, seed=0, glow=False):
    """milkweed umbel: ball of small pink star florets on short pedicels"""
    rnd = random.Random(seed)
    puff(x, B, c, r * 0.4, n=6)
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.random() * 0.3; e = rnd.uniform(-0.1, 1.0)
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        p = Vector(c) + d * r
        x.st(k, tuple(Vector(c) + d * r * 0.3), tuple(p), 0.04, 0.04)
        x.star(GL if (glow and i % 3 == 0) else k, tuple(p), r * 0.32, th=0.06, n=5, M=d.to_track_quat('Y', 'Z').to_matrix() @ Rx(D(90)))


def pod(x, R, c, M, s, split=False):
    f = x.sub(M, c)
    lathe(f, B, (0, 0, 0), [(0.0, 0.0), (0.1 * s, 0.22 * s), (0.4 * s, 0.32 * s), (0.75 * s, 0.26 * s), (1.05 * s, 0.12 * s), (1.25 * s, 0.0)], n=8,
          lobes=0, kinds=(B,))
    rnd = random.Random(int(s * 100))
    for i in range(10):
        a = rnd.uniform(0, 6.28); y = rnd.uniform(0.15, 1.0) * s; rr = 0.3 * s * math.sin(math.pi * min(1, y / (1.25 * s) + 0.1))
        d = Vector((math.cos(a), 0.3, math.sin(a))).normalized()
        f.shard(B if i % 3 else B2, (rr * math.cos(a) * 0.85, y, rr * math.sin(a) * 0.85), tuple(Vector((rr * math.cos(a), y, rr * math.sin(a))) + d * 0.12 * s), 0.035 * s + 0.01, n=3, tip=0.6)
    for (a, y) in ((0.6, 0.45), (2.6, 0.7), (4.4, 0.35)):
        rr = 0.3 * s; f.sub(Ry(-a)).b(B2, rr - 0.03, rr + 0.04 * s, y * s - 0.1 * s, y * s + 0.12 * s, -0.12 * s, 0.1 * s)
    if split:
        for (dx, dy, r) in ((0.0, 1.2, 0.22), (0.15, 1.42, 0.16), (-0.12, 1.36, 0.15)):
            puff(f, GL if R.at(2) else B, (dx * s, dy * s, 0.12 * s), r * s, n=6)
    return f


def legs(x, R):                                   # POT: white milk bucket, cow spots, pink band, cowbell
    prof = [(0.0, 0.95, B), (0.3, 1.08, B), (1.3, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.35, clumps=B3)
    x.hring(B3, 2.2, 2.38, 1.2, 1.33, 12)
    for (a, y, s) in ((-60, 1.6, 0.34), (-15, 0.8, 0.28), (25, 1.75, 0.3), (60, 0.95, 0.26), (-80, 0.6, 0.22), (80, 1.9, 0.24)):
        g = x.sub(Ry(-D(a)))
        r = 1.0 + 0.2 * y / 2.56
        puff(g, B2, (r + 0.03, y, 0.0), s, ry=0.05, n=7, M=Rz(D(-90)), rot=a * 0.1)
    g = x.sub(Ry(-D(90)))                                                    # cowbell on the front (half)
    g.st(B2, (1.26, 2.2, 0.0), (1.33, 1.95, 0.0), 0.08, 0.06)
    gg = g.sub(None, (1.36, 1.55, 0.0))
    for i in range(4):
        a0 = -math.pi / 2 + math.pi * i / 4 * 0.5 - 0.0; pts = []
        for a in (-math.pi / 2 + math.pi / 2 * i / 4, -math.pi / 2 + math.pi / 2 * (i + 1) / 4):
            for (yy, r) in ((-0.22, 0.24), (0.22, 0.15)):
                pts.append((r * math.sin(a + math.pi / 2) * 0.0 + 0.12 * math.cos(a + math.pi / 2), yy, -r * math.sin(a + math.pi / 2) if False else 0.0))
    gg.b(B4, -0.06, 0.1, -0.25, 0.22, -0.2, 0.0)
    gg.b(B4, -0.04, 0.12, -0.32, -0.22, -0.26, 0.0)
    gg.b(DK, 0.0, 0.14, -0.4, -0.31, -0.05, 0.0)
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.42, 2.66, 0), (0.04, 0.06, 0.06))


def torso(x, R):                                  # STEM: sage milkweed stalk with white cow patches and pink umbel
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B2)
    rnd = random.Random(3)
    for i in range(7):
        a = rnd.uniform(0, 6.28); y = 2.9 + 0.42 * i; r = 0.36 - 0.05 * (y - 2.5) / 3.4
        d = Vector((math.cos(a), 0, math.sin(a)))
        puff(x, B3, tuple(d * r + Vector((0, y, 0))), 0.17, ry=0.05, n=6, M=d.to_track_quat('Y', 'Z').to_matrix())
    for (a, y) in ((0.7, 3.4), (3.7, 4.3)):
        f = vleaf(x, B3, -a, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.8, 0.42, rise=0.3, droop=0.4, th=0.08, n=4, r0=0.0)
        leaf_spots(f, B2, 0.8, 0.42, 0.3, 0.4, 0.08, 2, seed=int(a * 10), r0=0.0)
    umbel(x, R, (0.42, 5.0, 0.32), 0.28, k=B4, n=7, seed=2)


def head(x, R):                                   # BLOOM: cow-head milkweed flower
    neck(x, R, B2)
    c = (0, 7.0, 0.05)
    puff(x, B, c, 0.95, ry=0.82, n=12)
    spots(x, B2, c, 0.95, 6, seed=7, size=0.32, ry=0.82, front=True)
    puff(x, B3, (0, 6.72, 0.78), 0.56, ry=0.36, n=10, M=Rx(D(15)))                  # muzzle
    for sd in (1, -1):
        puff(x, DK, (0.2 * sd, 6.78, 1.2), 0.09, ry=0.06, n=6, M=Rx(D(70)))       # nostrils
        puff(x, B2, (0.36 * sd, 7.3, 0.86), 0.24, ry=0.26, n=8, M=Rx(D(75)))     # eye patch
        puff(x, EY, (0.36 * sd, 7.32, 0.95), 0.12, ry=0.14, n=6, M=Rx(D(75)))
        f = vleaf(x, B, D(0 if sd > 0 else 180), (0.82 * sd, 7.38, 0.0), 0.85, 0.5, rise=0.05, droop=0.35, th=0.1, n=5, r0=0.0, roll=D(25 * sd) if False else D(20))
        vleaf(x, B3, D(0 if sd > 0 else 180), (0.86 * sd, 7.42, 0.0), 0.65, 0.3, rise=0.05, droop=0.3, th=0.06, n=4, r0=0.06, roll=D(20))
        q = [(0.5 * sd, 7.62, -0.05), (0.85 * sd, 7.82, -0.05), (1.02 * sd, 8.08, -0.02)]
        x.tube(B4, q, 0.1, 0.05, seg=4)
    umbel(x, R, (0, 7.92, -0.05), 0.3, n=9, seed=5, glow=R.at(2))
    x.cyl(B2, (0, 6.32, 0.08), 0.48, 0.12, n=10)                                     # collar + cowbell
    bell(x, (0, 6.1, 0.62), None, 0.22, 0.34, k=B4, clap=DK, n=8) if False else None
    lathe(x, B4, (0, 5.98, 0.62), [(0.0, 0.2), (0.12, 0.2), (0.3, 0.14), (0.4, 0.06), (0.45, 0.0)], n=8)
    if R.at(2): motes(x, (0, 7.3, 0), 1.85, 14, (GL, B3, AC), seed=71, size=0.065, yr=0.75, shard=True)


def arms(x, R):                                   # LEAVES: broad cow-spotted milkweed leaves
    to = petiole(x, R, B, to=(0.75, 5.5, 0.0))
    f = vleaf(x, B, D(-5), to, 2.1, 1.05, rise=0.45, droop=1.0, th=0.1, n=7, r0=0.0, rib=B3, roll=D(18))
    leaf_spots(f, B2, 2.1, 1.05, 0.45, 1.0, 0.1, 6, seed=11, r0=0.0)
    g = vleaf(x, B, D(40), (0.55, 5.45, -0.05), 1.3, 0.7, rise=0.4, droop=0.7, th=0.1, n=5, r0=0.0, rib=B3, roll=D(-12))
    leaf_spots(g, B2, 1.3, 0.7, 0.4, 0.7, 0.1, 3, seed=12, r0=0.0)
    if R.at(2): motes(x, (2.0, 5.6, 0.1), 0.7, 7, (GL, B3), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: spotted milkweed pods, one split with floss
    to = twig(x, R, B, to=(1.2, 5.7, 0.0))
    x.tube(B, [to, (1.85, 5.75, 0.05), (2.32, 5.5, 0.05)], 0.07, 0.05)
    for (p, s, a, sp) in (((1.2, 5.7, 0.0), 0.95, -10, False), ((1.85, 5.75, 0.05), 0.85, -22, True), ((2.32, 5.5, 0.05), 0.85, -30, False)):
        pod(x, R, p, Rz(D(a)), s, split=sp)
    if R.at(2): motes(x, (1.85, 6.4, 0.05), 0.6, 6, (GL, B), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: fan of spotted leaves with pink umbel balls
    frond_mount(x, R, B2)
    for i, a in enumerate((52, 72, 90, 108, 128)):
        f = vleaf(x, B, 0, (0, 4.95, -1.1 - 0.06 * (i % 2)), 1.6 if i in (1, 3) else 1.85 if i == 2 else 1.35, 0.55, rise=0.0, droop=0.1,
                  th=0.08, n=5, r0=0.1, rib=B3, M=Rz(D(a)) @ Rx(D(90)))
        leaf_spots(f, B2, 1.5, 0.55, 0.0, 0.1, 0.08, 2, seed=20 + i)
    for (p, r) in (((-0.5, 6.35, -1.55), 0.26), ((0.55, 6.2, -1.55), 0.24), ((0.0, 6.72, -1.5), 0.22)):
        umbel(x, R, p, r, n=7, seed=int(p[0] * 10 + 5), glow=R.at(2))
    if R.at(2): motes(x, (0, 6.2, -1.4), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.6, shard=True)


def floss(x, k, c, r, n=7, seed=0):
    rnd = random.Random(seed)
    for i in range(n):
        a = 2 * math.pi * i / n; e = rnd.uniform(0.1, 0.9)
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        x.st(k, tuple(Vector(c)), tuple(Vector(c) + d * r), 0.03, 0.03)


def wings(x, R):                                  # VINES: drifting silk-floss seeds on silk threads
    s = vine_root(x, R, B)
    for (pts, end) in (([s, (1.4, 6.6, -1.2), (2.4, 7.25, -1.45)], (3.15, 7.1, -1.6)),
                       ([s, (1.3, 5.3, -1.3), (2.2, 4.6, -1.5)], (2.9, 4.4, -1.6))):
        P = list(pts) + [end]
        x.tube(B, P, 0.05, 0.035, seg=10)
        c = crv(P, 8)
        for i in (3, 6, 8):
            p = c[i]
            x.shard(DK, tuple(p), tuple(p + Vector((0.02, -0.25, 0.0))), 0.08, n=4, tip=0.5, btip=0.3)
            floss(x, B if i != 6 else (GL if R.at(2) else B), tuple(p + Vector((0, 0.04, 0))), 0.38, n=7, seed=i)
        pod(x, R, tuple(c[4]), Rz(D(-30)), 0.5, split=False)
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.8, 8, (GL, B, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: milkweed seed with a silk parachute, spotted ring
    seed_base(x, R, DK)
    f = x.sub(None, (0, -0.35, 0.1))
    f.hull(B, [(r * math.cos(2 * math.pi * i / 10) * (1.0 if math.sin(2 * math.pi * i / 10) < 0.5 else 0.75), 0.55 * math.sin(2 * math.pi * i / 10) * 1.3, z)
               for i in range(10) for (r, z) in ((0.5, -0.1), (0.5, 0.1))])
    f.hull(B3, [(0.3 * math.cos(2 * math.pi * i / 8), 0.38 * math.sin(2 * math.pi * i / 8), z) for i in range(8) for z in (0.09, 0.14)])
    floss(x, B2, (0, 0.38, 0.1), 0.95, n=11, seed=3)
    if R.at(2): puff(x, GL, (0, 0.4, 0.1), 0.1, n=6)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    torus(x, 'Ring1', (0, 0, 0), 1.2, 0.09, M=Rx(D(90)), n=18, m=6, kinds=('Ring1', 'Ring1', 'Ring2', 'Ring2', 'Ring2'))
