# SURF - Fatal Error components (rank 16, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: wave kelp with surfboard leaves. Plant first: an olive-gold kelp (kelp is golden-brown, not green) with round
# golden floats (pneumatocysts) and rippled blades; its blades grow as SURFBOARDS (coral / turquoise, white stripe, fin).
# Bloom = a golden kelp float crowned by a fan of seven surfboard blades over a curling blue wave ring with white foam,
# leaves = big surfboard blade over a rippled kelp ribbon, fruits = hanging kelp floats with blade tails, frond = a big
# curling blue wave (Great-Wave curl, foam fingers) with an upright board, vines = wavy kelp ribbons with floats.
# Pot = ocean-blue pot with a white foam wave band, sand soil, starfish and shell. Seed = kelp float in a wave ring.
import math
from mathutils import Vector
from pbase import *

KELP, KELP2, CORAL, TURQ, WAVE, FOAM, SAND, GOLD = (0.70, 0.56, 0.14), (0.46, 0.30, 0.10), (1.0, 0.44, 0.32), \
    (0.12, 0.80, 0.82), (0.12, 0.40, 0.88), (0.96, 0.98, 1.0), (0.96, 0.84, 0.56), (1.0, 0.76, 0.24)
THEME = {
    'name': 'surf', 'tierup': (10, 2),
    'colors': {'Body': KELP, 'Body2': KELP2, 'Body3': CORAL, 'Body4': TURQ, 'Dark': (0.10, 0.16, 0.26), 'Ring1': WAVE, 'Ring2': FOAM},
    'slot_colors': {
        'legs': {'Body': WAVE, 'Body2': FOAM, 'Body3': SAND, 'Body4': CORAL},
        'head': {'Body': GOLD, 'Body2': FOAM, 'Body3': CORAL, 'Body4': TURQ},
        'arms': {'Body': KELP, 'Body2': FOAM, 'Body3': CORAL, 'Body4': TURQ},
        'reactor': {'Body': WAVE, 'Body2': FOAM, 'Body3': CORAL, 'Body4': KELP},
        'core': {'Body': GOLD, 'Body2': FOAM, 'Body3': KELP, 'Body4': TURQ},
    },
}


def board(x, k, c, M, L, W, stripe=None, fin=None, th=0.09, n=7, nose=0.85):
    """surfboard blade along local +Y from c (tail) to nose, width along X, face normal +Z"""
    f = x.sub(M, c)
    def w(t): return W / 2 * max(0.12, math.sin(math.pi * (0.06 + 0.94 * t)) ** 0.6 * (1.0 if t < nose else (1 - (t - nose) / (1 - nose)) ** 0.7))
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; pts = []
        for t in (t0, t1):
            ww = w(t)
            for sx in (-1, 1):
                for dz in (-th / 2, th / 2): pts.append((sx * ww, L * t, dz))
        f.hull(k, pts)
    if stripe:
        f.b(stripe, -0.045, 0.045, L * 0.1, L * 0.88, th / 2 - 0.01, th / 2 + 0.03)
        f.b(stripe, -w(0.32), w(0.32), L * 0.3, L * 0.36, th / 2 - 0.01, th / 2 + 0.025)
    if fin:
        f.hull(fin, [(dx, y, z) for dx in (-0.025, 0.025) for (y, z) in ((L * 0.04, -th / 2), (L * 0.2, -th / 2), (L * 0.06, -th / 2 - 0.22 * W / 0.6))])
    return f


def kelp_blade(x, k, pts, w, k2=None, amp=0.06):
    """rippled kelp ribbon along a curve (flat bricks that wave up and down)"""
    c = crv(pts, max(6, int(sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:])) / 0.14)))
    for i in range(len(c) - 1):
        a, b = c[i], c[i + 1]; o = Vector((0, amp * math.sin(i * 1.3), 0))
        t = i / max(1, len(c) - 2); ww = w * (0.4 + 0.6 * math.sin(math.pi * min(1.0, 0.15 + t)))
        x.st(k2 if (k2 and i % 2) else k, tuple(a + o), tuple(b + o), ww, 0.06 + 0.015 * (i % 2), up=(0, 1, 0))


def float_(x, R, c, r, k=B, glow=True):
    puff(x, k, c, r, ry=r * 1.1, n=10)
    if glow and R.at(2): puff(x, GL, (c[0], c[1] + r * 0.6, c[2] + r * 0.55), r * 0.25, n=6)


def legs(x, R):                                   # POT: ocean-blue pot, white foam wave band, sand, starfish
    prof = [(0.0, 0.95, B), (0.35, 1.1, B), (1.4, 1.24, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=B3, n=12, rim_h=0.22, rim_out=0.1, band=0.6, clumps=B4)
    for f in x.around(6, -86, 86):                                           # foam crests (curling scallops)
        puff(f, B2, (1.24, 2.05, 0.0), 0.2, ry=0.16, n=6)
        f.st(B2, (1.25, 1.85, -0.22), (1.27, 2.05, 0.0), 0.12, 0.1, up=(1, 0, 0))
    x.hring(B2, 1.72, 1.86, 1.15, 1.27, 12)
    g = x.sub(Ry(-D(60)))
    g.star(B4, (1.25, 1.0, 0.0), 0.3, th=0.1, n=5, M=Ry(D(90)))
    g2 = x.sub(Ry(-D(10)))
    for i in range(5):
        a = D(-60 + 30 * i)
        g2.st(B3 if i % 2 else B2, (1.18, 0.85, 0.0), (1.24 + 0.0, 0.85 + 0.32 * math.cos(a), 0.32 * math.sin(a)), 0.1, 0.06, up=(1, 0, 0))
    if R.at(2):
        for f in x.around(4, -70, 70): f.bc(GL, (1.28, 1.25, 0), (0.04, 0.06, 0.06))


def torso(x, R):                                  # STEM: kelp stipe with bulges and little blades
    pts = [(0, 2.5, 0), (0.08, 3.6, 0.03), (-0.06, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B2)
    for (a, y, L) in ((0.5, 3.0, 1.1), (2.4, 3.7, 1.0), (4.3, 4.4, 0.95), (1.4, 5.1, 0.85)):
        d = Vector((math.cos(a), 0, math.sin(a)))
        p0 = d * 0.3 + Vector((0, y, 0))
        kelp_blade(x, B, [tuple(p0), tuple(p0 + d * 0.3 + Vector((0, 0.35, 0))), tuple(p0 + d * 0.5 + Vector((0, L * 0.7, 0)))], 0.28, B2, amp=0.04)
    for y in (3.35, 4.25, 5.15): x.ring(B2, (0, y, 0), 0.28, 0.4, 0.1, n=8)


def head(x, R):                                   # BLOOM: kelp float crowned by a surfboard fan, wave ring
    neck(x, R, B)
    for i in range(7):
        a = D(32 + 116 * i / 6); L = 1.42 if i in (0, 6) else (1.4 if i in (1, 5) else 1.2)
        if i == 3: L = 1.15
        d = Vector((math.cos(a), math.sin(a), 0))
        M = Rz(a - D(90))
        board(x, B3 if i % 2 == 0 else B4, tuple(Vector((0, 6.62, -0.25 - 0.05 * (i % 2))) + d * 0.42), M, L, 0.5, stripe=B2, fin=None, th=0.09)
    float_(x, R, (0, 6.75, 0.1), 0.55)
    x.cyl(B, (0, 6.32, 0.05), 0.3, 0.2, n=8)
    q = []
    for i in range(22):                                                      # curling wave ring with foam
        a = 2 * math.pi * i / 22
        q.append((0.95 * math.cos(a), 6.38 + 0.08 * math.sin(3 * a), 0.95 * math.sin(a)))
    x.chain(GL if False else 'Body4', q, 0.11, 0.11, step=0.16)
    for i in range(8):
        a = 2 * math.pi * (i + 0.3) / 8
        puff(x, B2, (1.02 * math.cos(a), 6.55, 1.02 * math.sin(a)), 0.14, n=6)
    if R.at(2): motes(x, (0, 7.4, 0), 1.8, 16, (GL, B2, AC), seed=61, size=0.065, yr=0.75, shard=True)


def arms(x, R):                                   # LEAVES: surfboard blade over a rippled kelp ribbon
    to = petiole(x, R, B, to=(0.75, 5.5, 0.0))
    board(x, B3, (0.72, 5.5, 0.05), Rz(D(-72)) @ Ry(D(-50)), 2.3, 0.72, stripe=B2, fin=B4, th=0.1)
    kelp_blade(x, B, [(0.6, 5.4, -0.1), (1.3, 5.1, -0.35), (2.0, 4.75, -0.4), (2.6, 4.3, -0.3)], 0.36, None, amp=0.07)
    if R.at(2):
        for i in range(4): x.bc(GL, (1.2 + 0.4 * i, 5.62 - 0.12 * i, 0.52 - 0.03 * i), 0.04)
        motes(x, (2.0, 5.6, 0.2), 0.7, 7, (GL, B2), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging kelp floats with blade tails
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.95, 6.7, 0.05), (2.5, 6.5, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.36), ((1.95, 6.7, 0.05), 0.3), ((2.5, 6.5, 0.05), 0.34)):
        bot = hang(x, B2, p, 0.18, 0.05)
        c = (bot[0], bot[1] - r, bot[2])
        float_(x, R, c, r, k=B)
        kelp_blade(x, B2, [(c[0], c[1] - r * 0.8, c[2]), (c[0] + 0.12, c[1] - r - 0.35, c[2] + 0.05), (c[0] + 0.05, c[1] - r - 0.7, c[2] + 0.1)], 0.2, B, amp=0.03)
    if R.at(2): motes(x, (1.9, 5.4, 0.05), 0.6, 6, (GL, B2), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: curling blue wave with foam fingers + upright board
    frond_mount(x, R, B)
    curl = [(-0.6, 3.75, -1.3), (-0.55, 4.5, -1.35), (-0.35, 5.4, -1.4), (0.0, 6.25, -1.45), (0.42, 6.55, -1.45),
            (0.68, 6.25, -1.45), (0.6, 5.85, -1.45), (0.35, 5.8, -1.45)]
    c = crv(curl, 22)
    for i, p in enumerate(c):
        t = i / 22; r = 0.34 * (1 - t) + 0.1
        x.bc(B if i % 3 else B, tuple(p), (r, r, 0.22 + 0.05 * (i % 2)))
    for i in range(9, 22, 2):                                                # foam fingers on the crest
        p = c[i]; q = c[min(i + 1, 22)]; d = (q - p).normalized(); nrm = Vector((-d.y, d.x, 0))
        x.shard(B2, tuple(p + nrm * 0.1), tuple(p + nrm * 0.42 + d * 0.15), 0.08, n=4, tip=0.5)
    for i in range(0, 9, 2):
        puff(x, B2, tuple(c[i] + Vector((0.3, 0.15, 0.12))), 0.15, n=6)
    board(x, B3, (0.62, 3.6, -1.15), Rz(D(5)), 2.1, 0.56, stripe=B2, fin=None)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 8, (GL, B2), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: wavy kelp ribbons with floats
    s = vine_root(x, R, B)
    for (pts, end) in (([s, (1.4, 6.6, -1.2), (2.4, 7.25, -1.45)], (3.05, 6.9, -1.6)),
                       ([s, (1.3, 5.3, -1.3), (2.2, 4.6, -1.5)], (2.95, 4.25, -1.6))):
        P = list(pts) + [end]
        kelp_blade(x, B, P, 0.34, B2, amp=0.08)
        c = crv(P, 8)
        for i in (3, 6):
            float_(x, R, tuple(c[i] + Vector((0, 0.2, 0.05))), 0.16, k=B4 if False else B, glow=(i == 6))
        board(x, B4, end, Rz(D(-165)), 0.75, 0.3, stripe=B3, th=0.07)
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: golden kelp float in a spinning wave ring
    seed_base(x, R, DK)
    float_(x, R, (0, 0.05, 0), 0.72, k=B)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.4
        kelp_blade(x, B3, [(0.3 * math.cos(a), -0.4, 0.3 * math.sin(a)), (0.6 * math.cos(a), -0.6, 0.6 * math.sin(a))], 0.2, None, amp=0.02)
    board(x, B4, (0.0, 0.55, 0.15), Rz(D(10)), 0.75, 0.32, stripe=B2, th=0.08)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    torus(x, 'Ring1', (0, 0, 0), 1.18, 0.09, M=Rx(D(90)), n=18, m=6)
    for i in range(6):
        a = 2 * math.pi * i / 6; d = Vector((math.cos(a), math.sin(a), 0))
        puff(x, 'Ring2', tuple(d * 1.18 + Vector((0, 0, 0.06))), 0.13, n=6)
