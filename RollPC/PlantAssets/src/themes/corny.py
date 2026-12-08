# CORNY - Corrupted components (rank 22, T3 top tier), seed Corrupted (T3).
# Idea: GIANT MAGICAL CORN STALK (plant first: a real corn plant - jointed stalk, long arching blades, husked cobs,
# golden tassel - made magical as "glass gem" rainbow corn). Pot = woven corn-husk basket; stem = jointed stalk with
# node rings and prop roots; bloom = giant upright cob of rainbow kernels (gold / blue / magenta rows with groove rings)
# bursting out of peeled-back husk leaves, silk tuft on top, glowing kernels, orbit of golden kernels + halo (T3);
# leaves = long arching corn blades; fruits = small husked cobs; frond = golden tassel fan; vines = husk ribbons with a
# baby cob. Seed = giant corn kernel + spinning kernel ring. Differs from popcorn/fries/burger: rainbow cob + husk.
import math
from mathutils import Vector
from pbase import *

CORN, HUSK, BLUEK, MAGK, LEAF = (1.0, 0.80, 0.18), (0.88, 0.90, 0.58), (0.25, 0.45, 0.95), (0.90, 0.25, 0.55), (0.30, 0.68, 0.24)
THEME = {
    'name': 'corny',
    'colors': {'Body': CORN, 'Body2': HUSK, 'Body3': BLUEK, 'Body4': MAGK, 'Dark': (0.14, 0.09, 0.04),
               'Ring1': CORN, 'Ring2': MAGK},
    'slot_colors': {
        'legs': {'Body': HUSK, 'Body2': CORN, 'Body3': BLUEK, 'Body4': MAGK},
        'torso': {'Body': LEAF, 'Body2': HUSK, 'Body3': CORN, 'Body4': MAGK},
        'arms': {'Body': LEAF, 'Body2': HUSK, 'Body3': CORN, 'Body4': MAGK},
        'reactor': {'Body': CORN, 'Body2': LEAF, 'Body3': HUSK, 'Body4': MAGK},
    },
}
COB = [(0.0, 0.0), (0.06, 0.55), (0.25, 0.92), (0.6, 1.0), (0.85, 0.82), (0.97, 0.45), (1.0, 0.0)]


def cob(x, c, L, r, M=None, kinds=(B, B, B3, B, B4), groove=DK, rings=5, glow=None):
    """corn cob along local +Y of frame (M, c), base at c: kernel rows = lobes (rainbow per row) + groove rings"""
    f = x.sub(M, c)
    lathe(f, kinds[0], (0, 0, 0), [(y * L, q * r) for (y, q) in COB], n=12, lobes=12, dent=0.1, kinds=kinds)
    for i in range(rings):
        t = 0.18 + 0.66 * i / max(1, rings - 1)
        q = next(q1 + (q2 - q1) * (t - y1) / (y2 - y1) for (y1, q1), (y2, q2) in zip(COB[:-1], COB[1:]) if y1 <= t <= y2)
        f.ring(groove, (0, t * L, 0), r * q * 0.88, r * q + 0.012, 0.03, n=12)
    if glow:
        for i in range(4):
            a = 2 * math.pi * i / 4 + 0.4; t = 0.35 + 0.15 * i
            f.ball(glow, (r * 0.98 * math.cos(a), t * L, r * 0.98 * math.sin(a)), 0.06, n=5)
    return f


def husk(x, k, base, a, L, W, out, rise, rib=None):
    """peeled husk leaf from base, yaw a (deg), arching out and up"""
    d = Vector((math.cos(D(a)), 0, math.sin(D(a))))
    p0 = Vector(base); p1 = p0 + d * out * 0.5 + Vector((0, rise * 0.7, 0)); p2 = p0 + d * out + Vector((0, rise, 0))
    x.blade(k, tuple(p0), tuple(p1), W, th=0.06, up=tuple(d), mid=0.7, base=0.6)
    x.blade(k, tuple(p1 - (p1 - p0) * 0.1), tuple(p2), W * 0.9, th=0.055, up=tuple((d * 0.6 + Vector((0, -0.8, 0))).normalized()), mid=0.25, base=0.95)
    if rib: x.st(rib, tuple(p0 + d * 0.06), tuple(p1 + d * 0.05), 0.04, 0.03)


def legs(x, R):                                   # POT: woven corn-husk basket
    prof = [(0.0, 1.0, B), (0.3, 1.14, B), (1.5, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.1, band=0.4, clumps=B2)
    for j in range(5):                                                       # weave bands (alternating half-pieces)
        y = 0.65 + 0.38 * j; r = 1.15 + 0.03 * j
        for i, f in enumerate(x.around(6, -84, 84)):
            if (i + j) % 2: f.b(B2, r - 0.02, r + 0.05, y - 0.13, y + 0.13, -0.2, 0.2)
    for f in x.around(3, -60, 60):
        f.st(B4, (1.34, 2.55, 0), (1.42, 2.2, 0.0), 0.06, 0.05, up=(1, 0, 0))
        f.ball(B3, (1.43, 2.15, 0.0), 0.06, n=5)


def torso(x, R):                                  # STEM: jointed corn stalk + node rings + prop roots
    pts = [(0, 2.5, 0), (0.02, 3.6, 0.02), (-0.02, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B), n=8, collar=B2)
    for y in (3.25, 4.05, 4.85, 5.55): x.ring(B2, (0, y, 0), 0.26, 0.4, 0.1, n=8)
    for i in range(4):                                                       # prop roots
        a = 2 * math.pi * i / 4 + 0.4
        x.st(B3, (0.3 * math.cos(a), 3.2, 0.3 * math.sin(a)), (0.62 * math.cos(a), 2.62, 0.62 * math.sin(a)), 0.07, 0.07)
    for (sd, y) in ((1, 3.6), (-1, 4.4), (1, 5.2)):                          # leaf sheaths
        x.blade(B, (0.28 * sd, y - 0.1, 0.05), (0.62 * sd, y + 0.5, 0.12), 0.28, th=0.05, up=(0, 0, 1), mid=0.3)


def head(x, R):                                   # BLOOM: rainbow cob bursting from peeled husks + silk + tassel
    neck(x, R, B2)
    x.cyl(B2, (0, 6.35, 0), 0.38, 0.3, n=8, r2=0.48)
    for i in range(5):                                                       # peeled husks (open, low)
        a = 360 * i / 5 + 54
        husk(x, B2, (0.32 * math.cos(D(a)), 6.42, 0.32 * math.sin(D(a))), a, 1.15, 0.52, 1.25, 0.55, rib=GL if R.at(2) else None)
    cob(x, (0, 6.4, 0), 1.5, 0.66, glow=GL if R.at(2) else None)
    for i in range(7):                                                       # silk tuft
        a = 2 * math.pi * i / 7
        x.st(B4 if i % 2 else B3, (0, 7.85, 0), (0.28 * math.cos(a), 8.12, 0.28 * math.sin(a)), 0.035, 0.035)
    if R.at(3):
        orbit(x, (0, 7.25, 0), 1.9, 12, M=Rx(D(12)), kinds=(B, GL, AC, B3), size=0.085)
        torus(x, GL, (0, 7.95, 0), 0.62, 0.045, n=14, m=4)


def arms(x, R):                                   # LEAVES: long arching corn blades
    petiole(x, R, B, to=(0.6, 5.45, 0.05))
    vleaf(x, B, D(-4), (0.6, 5.45, 0.05), 2.45, 0.42, rise=0.9, droop=2.4, th=0.07, n=9, r0=0.0, rib=B2, roll=D(35), ribw=0.04)
    vleaf(x, B, D(30), (0.6, 5.5, 0.1), 1.6, 0.32, rise=0.8, droop=1.6, th=0.06, n=6, r0=0.0, rib=B2, roll=D(40))
    if R.at(2): vleaf(x, GL, D(-4), (0.6, 5.45, 0.05), 1.6, 0.06, rise=0.9 * 0.65, droop=2.4 * 0.43, th=0.1, n=5, r0=0.0, roll=D(35))
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: small husked cobs
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, L, r) in (((1.3, 6.55, 0.0), 1.0, 0.3), ((2.4, 6.55, 0.05), 0.85, 0.26)):
        cob(x, (p[0], p[1] - 0.1, p[2]), L, r, M=Rx(D(180)), rings=3, glow=GL if R.at(2) else None)
        for i in range(3):
            a = 2 * math.pi * i / 3 + 0.5; d = Vector((math.cos(a), 0, math.sin(a)))
            x.blade(B2, (p[0], p[1] - 0.05, p[2]), tuple(Vector((p[0], p[1] - 0.6 * L, p[2])) + d * r * 1.15), r * 1.2, th=0.05, up=tuple(d), mid=0.5)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: golden tassel fan
    frond_mount(x, R, B2)
    c = Vector((0, 4.8, -1.2))
    x.tube(B2, [(0, 4.85, -0.95), tuple(c)], 0.1, 0.1)
    for i in range(9):
        a = D(35 + 110 * i / 8); L = 1.4 + 0.65 * math.sin(math.pi * i / 8)
        d = Vector((math.cos(a) * 0.55, math.sin(a), -0.1 * (i % 2))).normalized()
        e = c + d * L
        x.st(B, tuple(c), tuple(e), 0.06, 0.06)
        for j in range(4):
            q = c + d * (L * (0.45 + 0.15 * j))
            for sg in (1, -1): x.st(B3 if j % 2 else B, tuple(q), tuple(q + d * 0.12 + Vector((sg * 0.1, -0.05, 0))), 0.04, 0.04)
        x.ball(GL if (R.at(2) and i % 2 == 0) else B4, tuple(e), 0.06, n=5)
    if R.at(3): orbit(x, (0, 5.5, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: husk ribbons + baby cob
    s = vine_root(x, R, B2)
    for (pts, cobtip) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.9, 7.0, -1.5)], False),
                          ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.35, -1.6)], True)):
        c = crv(pts, 12)
        for i in range(12):
            a, b = c[i], c[i + 1]; d = (b - a).normalized()
            up = Vector((0, math.cos(i * 0.6), math.sin(i * 0.6)))
            x.st(B2 if i % 2 else B, tuple(a - d * 0.02), tuple(b + d * 0.02), 0.2, 0.04, up=tuple(up))
        e = c[-1]
        if cobtip: cob(x, tuple(e), 0.6, 0.18, M=Rz(D(-70)), rings=2)
        else:
            for j in range(5): x.st(B, tuple(e), tuple(e + Vector((0.15 + 0.05 * j, 0.25 - 0.1 * j, 0.03 * j))), 0.035, 0.035)
        if R.at(2): x.ball(GL, tuple(c[6]), 0.07, n=5)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: giant corn kernel + spinning kernel ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.25), (0.3, 0.6), (1.0, 0.82), (1.6, 0.86), (1.85, 0.6), (1.95, 0.0)], n=12, lobes=4, dent=0.05, kinds=(B, B))
    x.hull(B2, [(u * 0.32, y, 0.82 + 0.06 * (1 - abs(u))) for u in (-1, 0, 1) for y in (-0.6, 0.5)] + [(0, 0.75, 0.75), (0, -0.85, 0.7)])
    if R.at(1): x.st(GL, (0, -0.45, 0.9), (0, 0.4, 0.9), 0.08, 0.05, up=(0, 0, 1))
    for i in range(10):                                                      # Ring1 kernels in the XY plane
        a = 2 * math.pi * i / 10 + 0.2; d = Vector((math.cos(a), math.sin(a), 0))
        lathe(x, 'Ring1' if i % 2 else 'Ring2', tuple(d * 1.12), [(0.0, 0.05), (0.12, 0.14), (0.24, 0.0)], n=6, M=Rz(a - D(90)))
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
