# RAMEN - Meltdown components (rank 23, T3 top tier), seed Meltdown (T3).
# Idea: NOODLE VINE IN A BOWL POT (plant first: a climbing vine whose stems are noodles, growing out of a ramen bowl;
# its flower is a soft-boiled egg in a ring of naruto petals). Pot = indigo ramen bowl with a white key (raimon) band,
# amber broth, naruto, egg half, nori sheet and scallions on top; stem = amber stalk braided with cream noodle strands and
# scallion rings; bloom = front-facing ajitama-egg flower in a ring of naruto petals over nori sepals, crossed chopsticks
# lifting noodles behind, glow ring + halo + orbits (T3); leaves = bok choy leaves; fruits = hanging gyoza dumplings +
# naruto; frond = nori sheet + noodle-wave fan; vines = wavy noodle vines with scallions and naruto.
# Seed = marinated egg with a yolk window + spinning noodle / naruto ring.
import math
from mathutils import Vector, Matrix
from pbase import *

WHITE, NOODLE, PINK, YOLK, INDIGO, BROTH, SCAL, NORI, BOK, STALK, GYOZA, CRISP, AJI = (0.98, 0.97, 0.95), (1.0, 0.86, 0.45), \
    (0.95, 0.35, 0.55), (1.0, 0.55, 0.08), (0.16, 0.24, 0.62), (0.94, 0.60, 0.22), (0.36, 0.76, 0.26), (0.07, 0.20, 0.16), \
    (0.24, 0.62, 0.22), (0.88, 0.96, 0.78), (0.97, 0.84, 0.58), (0.76, 0.45, 0.15), (0.72, 0.44, 0.20)
THEME = {
    'name': 'ramen',
    'colors': {'Body': WHITE, 'Body2': NOODLE, 'Body3': PINK, 'Body4': YOLK, 'Dark': (0.06, 0.07, 0.10),
               'Ring1': NOODLE, 'Ring2': PINK},
    'slot_colors': {
        'legs': {'Body': INDIGO, 'Body2': WHITE, 'Body3': PINK, 'Body4': BROTH},
        'torso': {'Body': BROTH, 'Body2': NOODLE, 'Body3': SCAL, 'Body4': NORI},
        'arms': {'Body': BOK, 'Body2': STALK, 'Body3': NOODLE, 'Body4': PINK},
        'shoulders': {'Body': GYOZA, 'Body2': NOODLE, 'Body3': PINK, 'Body4': CRISP},
        'reactor': {'Body': NORI, 'Body2': NOODLE, 'Body3': WHITE, 'Body4': PINK},
        'wings': {'Body': NOODLE, 'Body2': SCAL, 'Body3': PINK, 'Body4': WHITE},
        'core': {'Body': AJI, 'Body2': WHITE, 'Body3': YOLK, 'Body4': NOODLE},
    },
}


def S(a, b, c): return Matrix(((a, 0, 0), (0, b, 0), (0, 0, c)))


def naruto(x, c, M, r, th, k=B, sw=B3, n=10):
    """naruto fishcake disc (face = local +Y of frame M) with a pink spiral and a scalloped rim"""
    f = x.sub(M, c)
    f.cyl(k, (0, 0, 0), r, th, n=n)
    pts = [(r * 0.72 * t * math.cos(t * 4.0 * math.pi), th / 2 + 0.012, r * 0.72 * t * math.sin(t * 4.0 * math.pi)) for t in [i / 12 for i in range(1, 13)]]
    for a, b in zip(pts[:-1], pts[1:]): f.st(sw, a, b, r * 0.13, r * 0.06, up=(0, 1, 0))
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        f.bc(k, (r * math.cos(a), 0, r * math.sin(a)), (r * 0.12, th * 0.42, r * 0.12))
    return f


def egg_half(x, c, M, r, white=B, yolk=B4, glow=None):
    """halved soft egg: flat cut face toward -local Y of frame M (use Rx(-90) for a front-facing egg)"""
    f = x.sub(M, c)
    lathe(f, white, (0, 0, 0), [(0.0, r), (0.25 * r, 0.96 * r), (0.5 * r, 0.83 * r), (0.75 * r, 0.55 * r), (0.95 * r, 0.0)], n=12)
    f.cyl(glow or yolk, (0, -0.02, 0), 0.56 * r, 0.08, n=10)
    return f


def noodle(x, k, a, b, amp, waves=3, r=0.045, n=16, side=(1, 0, 0)):
    """wavy noodle strand from a to b"""
    A = Vector(a); Bv = Vector(b); sd = Vector(side).normalized()
    pts = [tuple(A.lerp(Bv, i / n) + sd * amp * math.sin(i / n * waves * 2 * math.pi)) for i in range(n + 1)]
    x.tube(k, pts, r, r)


def legs(x, R):                                   # POT: indigo ramen bowl, white key band, broth + toppings
    prof = [(0.0, 0.72, B), (0.3, 0.74, B), (0.45, 0.95, B), (1.3, 1.24, B), (2.56, 1.38, B)]
    x.hcyl(B2, 0.0, 0.3, 0.76, 0.76, 12)
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.2, rim_out=0.08, band=0.38, clumps=B2)
    for f in x.around(7, -88, 88):                                            # raimon key band
        r0 = 1.31
        f.st(B2, (r0, 1.75, -0.2), (r0, 1.75, 0.2), 0.06, 0.06, up=(1, 0, 0))
        f.st(B2, (r0, 1.75, 0.17), (r0, 2.2, 0.17), 0.06, 0.06, up=(1, 0, 0))
        f.st(B2, (r0 + 0.005, 2.17, 0.17), (r0 + 0.005, 2.17, -0.08), 0.06, 0.06, up=(1, 0, 0))
        f.st(B2, (r0 + 0.01, 2.17, -0.06), (r0 + 0.01, 1.95, -0.06), 0.06, 0.06, up=(1, 0, 0))
    x.hcyl(B4, SOIL_Y - 0.05, SOIL_Y + 0.04, 1.2, 1.2, 12)                    # broth
    naruto(x, (0.75, SOIL_Y + 0.1, 0.4), Rx(D(-20)), 0.28, 0.08, k=B2, sw=B3)
    egg_half(x, (0.45, SOIL_Y + 0.04, -0.5), Rx(D(-60)) @ Ry(D(20)), 0.27, white=B2, yolk=B4, glow=GL if R.at(2) else None)
    x.st(DK, (1.0, SOIL_Y, -0.15), (1.05, SOIL_Y + 0.26, -0.3), 0.36, 0.04, up=(1, 0, 0.2))     # nori sheet
    for (px, pz) in ((0.3, 0.2), (0.55, 0.05), (0.95, 0.75)):
        x.ring(B2, (px, SOIL_Y + 0.07, pz), 0.04, 0.09, 0.05, n=6)


def torso(x, R):                                  # STEM: amber stalk braided with noodles + scallion rings
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.3, 0.27, kinds=(B, B), n=8, collar=B4)
    for j in range(3):
        q = []
        for i in range(17):
            t = i / 16; a = t * 2 * math.pi * 1.6 + j * 2 * math.pi / 3
            q.append((0.36 * math.cos(a), 2.7 + 3.1 * t, 0.36 * math.sin(a)))
        x.tube(B2, q, 0.085, 0.075)
    for y in (3.3, 4.5, 5.55):
        x.ring(B3, (0, y, 0), 0.4, 0.52, 0.12, n=8)
    if R.at(2):
        for y in (3.9, 5.05): x.ring(GL, (0, y, 0), 0.38, 0.46, 0.05, n=8)


def head(x, R):                                   # BLOOM: egg flower in naruto petals, chopsticks + noodles
    neck(x, R, B2)
    F = Rx(D(90))                                                             # local +Y -> +Z (front)
    c = Vector((0, 7.1, 0.0))
    for sd in (1, -1):                                                        # crossed chopsticks lifting noodles
        a = Vector((-1.15 * sd, 6.45, -0.45)); b = Vector((1.75 * sd, 8.12, -0.45 - 0.08 * sd))
        x.st(DK, tuple(a), tuple(b), 0.11, 0.11)
        x.st(B4, tuple(a.lerp(b, 0.03)), tuple(a.lerp(b, 0.2)), 0.125, 0.125)
        top = a.lerp(b, 0.93)
        for i in range(2):
            noodle(x, B2, tuple(top + Vector((-0.08 * sd * i, -0.05, 0.1 + 0.06 * i))), (1.55 * sd - 0.12 * sd * i, 7.08, 0.1 + 0.08 * i),
                   0.06, waves=3, r=0.05, n=12, side=(1, 0, 0))
    for i in range(6):                                                        # nori sepals behind
        a = D(30 + 60 * i)
        x.sub(Rz(a), tuple(c + Vector((0, 0, -0.22)))).b(DK, 0.35, 1.0, -0.22, 0.22, -0.03, 0.03)
    for i in range(6):                                                        # naruto petals
        a = D(60 * i)
        naruto(x, tuple(c + Vector((0.74 * math.cos(a), 0.74 * math.sin(a), -0.08 + 0.02 * (i % 2)))), F, 0.3, 0.1, k=B, sw=B3)
    egg_half(x, tuple(c + Vector((0, 0, 0.1))), Rx(D(-90)), 0.5, white=B, yolk=B4, glow=GL if R.at(2) else None)
    if R.at(1): torus(x, GL, tuple(c + Vector((0, 0, -0.05))), 1.1, 0.04, M=F, n=18, m=4)
    if R.at(3):
        torus(x, GL, (0, 8.08, -0.1), 0.42, 0.045, n=14, m=4)
        orbit(x, (0, 7.3, 0), 1.95, 12, M=Rx(D(12)), kinds=(GL, B2, AC, B3), size=0.085, shard=True)
        orbit(x, (0, 7.75, 0), 1.3, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: bok choy leaves (pale thick stalk + green blade)
    petiole(x, R, B2, to=(0.65, 5.45, 0.05))
    for j, (yaw, L, W) in enumerate(((-20, 1.95, 0.95), (12, 1.8, 0.85), (24, 1.4, 0.7))):
        f = vleaf(x, B, D(yaw), (0.65, 5.45 + 0.04 * j, 0.05), L, W, rise=0.55, droop=1.05, th=0.08, n=7, r0=0.45, rib=B2,
                  roll=D(45), ribw=0.09)
        f.taper(B2, (0.0, 0.0, 0), (0.6, 0.55 * 0.2 - 1.05 * 0.04 + 0.02, 0), 0.24, 0.18, up=(0, 1, 0), t0=0.14, t1=0.12)
        if R.at(2): f.b(GL, 0.7, L * 0.7, 0.05, 0.09, -0.015, 0.015)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def gyoza(x, c, r, yaw=0.0, glow=None):
    """crescent dumpling: flattened puff + pleat ridge + crispy bottom"""
    M = Ry(yaw)
    puff(x, B, c, r, ry=r * 0.55, n=10, M=M @ S(1.45, 1, 0.8))
    for i in range(5):
        u = -0.9 + 0.45 * i
        p = Vector(c) + M @ Vector((u * r * 1.2, r * 0.48 - abs(u) * 0.12 * r, 0))
        x.shard(B, tuple(p), tuple(p + M @ Vector((0.05, r * 0.3, 0))), r * 0.16, n=4, tip=0.5)
    puff(x, B4, (c[0], c[1] - r * 0.42, c[2]), r * 0.85, ry=r * 0.12, n=8, M=M @ S(1.4, 1, 0.75))
    if glow: x.ball(glow, (c[0], c[1] + r * 0.62, c[2]), 0.06, n=5)


def shoulders(x, R):                              # FRUITS: hanging gyoza dumplings + naruto
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.34), ((2.45, 6.6, 0.05), 0.28)):
        b = hang(x, B2, p, 0.25, 0.05)
        gyoza(x, (b[0], b[1] - r * 0.55, b[2]), r, yaw=D(-15), glow=GL if R.at(2) else None)
    naruto(x, (1.9, 6.45, 0.12), Rx(D(80)), 0.2, 0.07, k=B2, sw=B3)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: nori sheets + noodle waves fan
    frond_mount(x, R, B)
    p0 = Vector((0, 4.5, -1.15))
    for i, a in enumerate((63, 76.5, 90, 103.5, 117)):
        L = 2.25 - abs(i - 2) * 0.18; d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); z = -0.06 * (i % 2)
        a0 = p0 + Vector((0, 0, z)); sd = Vector((-d.y, d.x, 0))
        if i % 2 == 0:
            x.st(B, tuple(a0 + d * 0.2), tuple(a0 + d * L), 0.55, 0.06, up=(0, 0, 1))
            for t in (0.45, 0.75): x.st(B3, tuple(a0 + d * L * t + sd * 0.2 + Vector((0, 0, 0.04))), tuple(a0 + d * L * t - sd * 0.2 + Vector((0, 0, 0.04))), 0.05, 0.03, up=(0, 0, 1))
        else:
            noodle(x, B2, tuple(a0 + d * 0.2), tuple(a0 + d * L), 0.12, waves=3, r=0.065, n=14, side=tuple(sd))
            if R.at(2): x.ball(GL, tuple(a0 + d * (L + 0.08)), 0.08, n=5)
    naruto(x, (0, 4.5, -1.32), Rx(D(90)), 0.36, 0.1, k=B3, sw=B4)
    if R.at(3): orbit(x, (0, 5.7, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: wavy noodle vines with scallions + naruto
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.0, 7.15, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.25, -1.6)])):
        c = crv(pts, 14)
        for k_ in range(2):
            q = [tuple(p + Vector((0, 0.07 * math.sin(i * 1.3 + k_ * 2.0), 0.06 * k_))) for i, p in enumerate(c)]
            x.tube(B, q, 0.07, 0.05)
        for t in (4, 8): x.ring(B2, tuple(c[t]), 0.08, 0.14, 0.08, n=6)
        e = c[-1]
        if j == 0: naruto(x, tuple(e + Vector((0.1, 0, 0.05))), Rx(D(80)), 0.3, 0.09, k=B4, sw=B3)
        else: egg_half(x, tuple(e), Rx(D(-70)), 0.28, white=B4, yolk=B, glow=GL if R.at(2) else None)
        vleaf(x, B2, D(-25), tuple(c[6]), 0.6, 0.18, rise=0.3, droop=0.3, th=0.05, n=4, r0=0.0, roll=D(60))
        if R.at(2): x.ball(GL, tuple(c[10] + Vector((0, 0.1, 0.05))), 0.07, n=5)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: marinated egg with yolk window + noodle / naruto ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.1, 0), [(0.0, 0.0), (0.2, 0.6), (0.7, 0.8), (1.3, 0.74), (1.8, 0.48), (2.1, 0.0)], n=12)
    f = x.sub(Rx(D(90)), (0, -0.15, 0.72))
    f.cyl(B2, (0, 0, 0), 0.46, 0.1, n=10)
    f.cyl(GL if R.at(1) else B3, (0, 0.04, 0), 0.26, 0.1, n=10)
    for i in range(10):                                                       # Ring1 wavy noodle ring + naruto (Ring2)
        a0 = 2 * math.pi * i / 10; a1 = 2 * math.pi * (i + 1) / 10; r0 = 1.18 + 0.06 * (1 if i % 2 else -1); r1 = 1.18 - 0.06 * (1 if i % 2 else -1)
        x.st('Ring1', (r0 * math.cos(a0), r0 * math.sin(a0), 0), (r1 * math.cos(a1), r1 * math.sin(a1), 0), 0.09, 0.09, up=(0, 0, 1))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        naruto(x, (1.18 * math.cos(a), 1.18 * math.sin(a), 0.0), Rx(D(90)), 0.24, 0.12, k='Ring2', sw='Ring1')
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
