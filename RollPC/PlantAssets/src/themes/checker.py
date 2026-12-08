# CHECKER - Fatal Error components (rank 16, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: checkered race-flag tulips. Plant first: tulips whose petals are a black/white CHECKER (brick grid, alternating
# thickness so cells never fight), blue-teal stalks, long wavy tulip leaves that ripple like finish flags.
# Bloom = hero checker tulip with two red side tulips (podium bouquet) and a checker ribbon, leaves = rippling checker
# flag-leaves with red tips, fruits = checker tulip buds, frond = two crossed finish flags on poles over a leaf fan,
# vines = runners with checker pennant leaves and a red/white kerb ribbon. Pot = racing-tyre pot with tread blocks on
# red/white kerb stripes. Seed = checker tulip bulb in a spinning tyre ring. Differs from pylon (orange cone tulips).
import math
from mathutils import Vector
from pbase import *

WHITE, BLACK, TEAL, TEAL2, RED, GOLD = (0.97, 0.97, 0.97), (0.11, 0.11, 0.13), (0.10, 0.48, 0.55), (0.06, 0.32, 0.40), \
    (0.92, 0.12, 0.16), (1.0, 0.78, 0.2)
THEME = {
    'name': 'checker', 'tierup': (10, 2),
    'colors': {'Body': WHITE, 'Body2': BLACK, 'Body3': TEAL, 'Body4': RED, 'Dark': (0.16, 0.16, 0.18), 'Ring1': BLACK, 'Ring2': RED},
    'slot_colors': {
        'torso': {'Body': TEAL, 'Body2': TEAL2, 'Body3': WHITE, 'Body4': BLACK},
        'wings': {'Body': TEAL, 'Body2': BLACK, 'Body3': WHITE, 'Body4': RED},
    },
}


def checker_sheet(f, nu, nv, L, W, k1=B, k2=B2, th=0.07, prof=None, shape=None, wave=0.0, waves=1.2, tipk=None, r0=0.0):
    """checker grid along local +X (length L), width along Z; prof(t) = y offset, shape(t) = width factor"""
    for i in range(nu):
        t0, t1 = i / nu, (i + 1) / nu
        for j in range(nv):
            k = k1 if (i + j) % 2 == 0 else k2
            if tipk and i == nu - 1: k = tipk
            t_ = th * (1.0 if k == k1 else 1.3); pts = []
            for t in (t0, t1):
                w = W / 2 * (shape(t) if shape else 1.0)
                y = (prof(t) if prof else 0.0) + wave * math.sin(t * math.pi * 2 * waves + j * 0.0)
                for v in (j / nv, (j + 1) / nv):
                    z = -w + 2 * w * v
                    for dy in (-t_ / 2, t_ / 2): pts.append((r0 + L * t + (0.01 if t == t1 else -0.01), y + dy, z))
            f.hull(k, pts)


def tulip(x, R, c, M, s, k1=B, k2=B2, open_=0.25, n=6, rows=5):
    """tulip cup of n checker petals (2 columns per petal), rows bricks high"""
    f = x.sub(M, c)
    lathe(f, B3 if False else k2, (0, 0, 0), [(0.0, 0.18 * s), (0.2 * s, 0.32 * s), (0.25 * s, 0.0)], n=8)
    for p in range(n):
        a = 2 * math.pi * p / n + (0.0 if p % 2 == 0 else 0.0); inner = p % 2
        g = f.sub(Ry(-a))
        H = (1.45 if not inner else 1.32) * s; Wd = (1.05 if not inner else 0.85) * s; r = (0.3 if not inner else 0.2) * s
        for j in range(rows):
            t = (j + 0.5) / rows; y0 = H * j / rows; y1 = H * (j + 1) / rows + 0.01
            xo = r + open_ * s * t + 0.3 * s * math.sin(math.pi * min(1.0, t * 1.25))
            w = Wd / 2 * (0.6 + 0.4 * math.sin(math.pi * min(1.0, t * 1.1)))
            if j == rows - 1: w *= 0.62
            for cc in range(2):
                kk = k1 if (j + cc + p) % 2 == 0 else k2
                th = (0.08 if kk == k1 else 0.1) * (1 + 0.15 * inner)
                xi = xo - 0.06 * s * inner
                g.b(kk, xi - th / 2, xi + th / 2, y0, y1, -w + 2 * w * cc / 2 - 0.005, -w + 2 * w * (cc + 1) / 2 + 0.005)
    return f


def leafshape(t): return max(0.2, math.sin(math.pi * (0.12 + 0.85 * t)))


def legs(x, R):                                   # POT: racing tyre on red/white kerb stripes
    n = 8
    for i in range(n):                                                       # kerb stripes (half pot)
        a0 = -math.pi / 2 + math.pi * i / n; a1 = -math.pi / 2 + math.pi * (i + 1) / n; pts = []
        for (y, r) in ((0.0, 1.0), (2.1, 1.2)):
            for a in (a0, a1): pts += [(r * math.cos(a), y, r * math.sin(a)), (0.0, y, 0.0)]
        x.hull(B if i % 2 else B4, pts)
    x.hring(B2, 0.0, 0.18, 0.9, 1.06, 12)
    g = x.sub(None, (0, 2.42, 0))                                            # tyre (half torus) + tread
    for i in range(6):
        a0 = -math.pi / 2 + math.pi * i / 6; a1 = a0 + math.pi / 6; pts = []
        for a in (a0, a1):
            for j in range(8):
                b = 2 * math.pi * j / 8; rr = 1.04 + 0.34 * math.cos(b); pts.append((rr * math.cos(a), 0.34 * math.sin(b), rr * math.sin(a)))
        g.hull(B2, pts)
    for f in x.around(7, -84, 84): f.b(B2, 1.32, 1.44, 2.2, 2.64, -0.08, 0.08)
    x.hring(B4, 2.36, 2.48, 1.36, 1.43, 12)
    x.hcyl(DK, 2.5, SOIL_Y, 0.95, 0.95, 12)
    for (px, pz) in ((0.5, 0.4), (0.3, -0.5)): x.bc(B3, (px, SOIL_Y + 0.05, pz), (0.08, 0.05, 0.08))
    if R.at(1): x.hring(GL, 1.0, 1.08, 1.08, 1.13, 12)
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.42, 2.42, 0), (0.04, 0.06, 0.06))


def torso(x, R):                                  # STEM: teal tulip stalk with a checker wrap and sheath leaves
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B4)
    for j in range(2):                                                       # checker wrap band
        y = 4.55 + 0.2 * j
        for i in range(8):
            g = x.sub(Ry(-2 * math.pi * i / 8))
            g.b(B3 if (i + j) % 2 else B4, 0.3, 0.4 + 0.02 * ((i + j) % 2), y, y + 0.2, -0.14, 0.14)
    for (a, y, L) in ((0.6, 2.7, 1.5), (3.4, 2.75, 1.3)):
        f = x.sub(Ry(-a) @ Rz(D(70)), (0.3 * math.cos(a), y, 0.3 * math.sin(a)))
        checker_sheet(f, 5, 2, L, 0.5, B, B2, th=0.07, shape=leafshape, prof=lambda t: -0.25 * t * t, r0=0.0)


def head(x, R):                                   # BLOOM: hero checker tulip + two red side tulips + ribbon
    neck(x, R, B4)
    tulip(x, R, (0, 6.3, 0), None, 1.28, open_=0.22, rows=6)
    if R.at(2): puff(x, GL, (0, 6.75, 0), 0.32, n=8)
    for sd in (1, -1):
        x.tube(B2, [(0.25 * sd, 6.4, 0.05), (0.85 * sd, 6.8, 0.25), (1.38 * sd, 7.05, 0.3)], 0.06, 0.05)
        tulip(x, R, (1.4 * sd, 7.02, 0.3), Rz(D(-28 * sd)), 0.5, k1=B4, k2=B4, open_=0.15, rows=3)
    q = []
    for i in range(20):
        a = -math.pi / 2 - 1.2 + 2.4 * i / 19
        q.append((0.98 * math.cos(a + math.pi / 2) * 1.0, 6.55 + 0.1 * math.sin(i * 0.9), 0.98 * math.sin(a + math.pi / 2)))
    x.chain(B4, q, 0.06, 0.06, step=0.1, kinds=(B4, B))
    if R.at(2): motes(x, (0, 7.4, 0), 1.95, 14, (GL, B, AC), seed=41, size=0.065, yr=0.75, shard=True)


def arms(x, R):                                   # LEAVES: rippling checker flag-leaves
    to = petiole(x, R, B3 if False else B2, to=(0.75, 5.5, 0.0))
    f = x.sub(Rz(D(8)) @ Rx(D(12)), to)
    checker_sheet(f, 9, 3, 2.3, 0.82, B, B2, th=0.07, shape=leafshape, prof=lambda t: 0.4 * t - 1.0 * t * t, wave=0.07, waves=1.5, tipk=B4)
    g = x.sub(Ry(D(35)) @ Rz(D(-10)) @ Rx(D(-15)), (0.55, 5.45, -0.05))
    checker_sheet(g, 6, 2, 1.5, 0.55, B2, B, th=0.07, shape=leafshape, prof=lambda t: 0.3 * t - 0.7 * t * t, wave=0.05, tipk=B4)
    if R.at(2):
        q = [(0.8 + 2.2 * t, 5.56 + 0.4 * t - 1.0 * t * t + 0.06, 0.03 + 0.2 * t) for t in [i / 12 for i in range(13)]]
        motes(x, (2.0, 5.7, 0.1), 0.7, 7, (GL, B4), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: checker tulip buds
    to = twig(x, R, B2, to=(1.2, 6.0, 0.0))
    x.tube(B2, [to, (1.85, 6.1, 0.05), (2.45, 5.9, 0.05)], 0.07, 0.05)
    for (p, s, a) in (((1.2, 6.0, 0.0), 0.4, -5), ((1.85, 6.1, 0.05), 0.36, -10), ((2.45, 5.9, 0.05), 0.4, -16)):
        tulip(x, R, p, Rz(D(a)), s, open_=0.02, n=6, rows=4)
        if R.at(2): puff(x, GL, (p[0], p[1] + 0.75 * s, p[2]), 0.08, n=6)
    if R.at(2): motes(x, (1.85, 5.4, 0.05), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: two crossed finish flags over a leaf fan
    frond_mount(x, R, B2)
    for i, a in enumerate((60, 90, 120)):
        f = x.sub(Rz(D(a)) @ Rx(D(90)), (0, 4.9, -1.1 - 0.06 * i))
        checker_sheet(f, 5, 2, 1.5, 0.42, B3, B3 if False else B2, th=0.07, shape=leafshape)
    for sd in (1, -1):
        p0 = (0.08 * sd, 4.4, -1.45 - 0.08 * (sd > 0)); p1 = (-0.92 * sd, 6.85, -1.45 - 0.08 * (sd > 0))
        x.st(DK, p0, p1, 0.07, 0.07)
        x.bc(B4, p1, 0.07)
        f = x.sub(Rx(D(90)) if sd > 0 else Rx(D(90)), (p1[0], p1[1] - 0.04, p1[2]))
        g = f.sub(Rz(D(0)) if sd < 0 else Matrix(((-1, 0, 0), (0, 1, 0), (0, 0, 1))) @ FLIP if False else None)
        cl = x.sub(None, (p1[0] + 0.02 * sd, p1[1] - 0.06, p1[2] - 0.03 * sd))
        for i in range(5):
            for j in range(4):
                k = B if (i + j) % 2 == 0 else B2; t_ = 0.05 if k == B else 0.065
                xa = sd * (0.04 + 0.19 * i); xb = sd * (0.04 + 0.19 * (i + 1) + 0.01)
                z = 0.07 * math.sin(i * 1.3) - 0.03 * sd
                cl.b(k, min(xa, xb), max(xa, xb), -0.16 * (j + 1) - 0.01 + 0.05 * math.sin(i * 0.9), -0.16 * j + 0.05 * math.sin(i * 0.9), z - t_ / 2, z + t_ / 2)
    if R.at(2): motes(x, (0, 6.3, -1.4), 0.65, 8, (GL, B4), seed=10, size=0.05, yr=0.5, shard=True)


def wings(x, R):                                  # VINES: runners with checker pennant leaves and a kerb ribbon
    s = vine_root(x, R, B)
    for (pts, end) in (([s, (1.4, 6.6, -1.2), (2.4, 7.2, -1.45)], (3.2, 7.0, -1.6)),
                       ([s, (1.3, 5.3, -1.3), (2.2, 4.7, -1.5)], (2.9, 4.3, -1.6))):
        P = list(pts) + [end]
        x.tube(B, P, 0.06, 0.045, seg=10)
        c = crv(P, 8)
        for i in (2, 5, 8):
            p = c[i]
            f = x.sub(Rz(D(-35 + 10 * i)) @ Rx(D(70)), tuple(p))
            checker_sheet(f, 4, 2, 0.75 - 0.03 * i, 0.4, B3, B2, th=0.06, shape=lambda t: 1.0 - 0.8 * t, wave=0.03)
        q = [tuple(Vector(pp) + Vector((0, -0.08, 0.06 * math.sin(ii)))) for ii, pp in enumerate(c)]
        x.chain(B4, q, 0.05, 0.05, step=0.1, kinds=(B4, B3))
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: checker tulip bulb in a spinning tyre ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.6, 0), [(0.0, 0.3), (0.3, 0.72), (0.7, 0.8), (1.1, 0.55), (1.45, 0.18), (1.6, 0.0)], n=10, lobes=8, dent=0.12, kinds=(B, B2))
    for i in range(3):
        a = 2 * math.pi * i / 3
        x.shard(B3 if False else B4, (0.1 * math.cos(a), 0.8, 0.1 * math.sin(a)), (0.28 * math.cos(a), 1.3, 0.28 * math.sin(a)), 0.09, n=4, tip=0.4)
    if R.at(2): puff(x, GL, (0, 0.95, 0), 0.08, n=6)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    torus(x, 'Ring1', (0, 0, 0), 1.18, 0.12, M=Rx(D(90)), n=16, m=6, kinds=('Ring1',))
    for i in range(16):
        a = 2 * math.pi * (i + 0.5) / 16; d = Vector((math.cos(a), math.sin(a), 0))
        x.bc('Ring2' if i % 4 == 0 else 'Ring1', tuple(d * 1.31), (0.05, 0.05, 0.07)) if False else \
            x.st('Ring2' if i % 2 else 'Ring1', tuple(d * 1.26), tuple(d * 1.36), 0.12, 0.2, up=(0, 0, 1))
