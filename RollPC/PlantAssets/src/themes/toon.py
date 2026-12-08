# TOON - Core Dump components (rank 24, T3 top tier), seed Core Dump (T3).
# Idea: CARTOON DAISY WITH BIG EYES (plant first: a classic white daisy, drawn like an old cartoon). Pot = bulgy
# sky-blue cartoon flowerpot with a fat white rim, magenta band and yellow star; stem = wiggly lime stem with white
# straw rings; bloom = front-facing daisy: oval ring of white petals with dark "ink outline" backs, yellow face with
# huge oval eyes (glint = Eyes), brows, big smile with tongue, rosy cheeks; glow ring, halo of dizzy stars + orbits (T3);
# leaves = fat cartoon leaves with ink outlines and shine streaks; fruits = magenta googly-eye berries; frond = comic POW burst
# with mini daisies; vines = springy coil vines with mini daisies. Seed = orange cartoon seed with big eyes + dizzy-star ring.
import math
from mathutils import Vector, Matrix
from pbase import *

WHITE, YELLOW, MAGENTA, SKY, LIME, LEAFD, ORANGE = (0.99, 0.99, 0.99), (1.0, 0.84, 0.10), (0.95, 0.20, 0.60), (0.22, 0.64, 1.0), \
    (0.46, 0.86, 0.20), (0.18, 0.56, 0.16), (0.98, 0.55, 0.15)
THEME = {
    'name': 'toon',
    'colors': {'Body': WHITE, 'Body2': YELLOW, 'Body3': MAGENTA, 'Body4': SKY, 'Dark': (0.05, 0.05, 0.07),
               'Ring1': YELLOW, 'Ring2': WHITE},
    'slot_colors': {
        'legs': {'Body': SKY, 'Body2': WHITE, 'Body3': MAGENTA, 'Body4': YELLOW},
        'torso': {'Body': LIME, 'Body2': WHITE, 'Body3': MAGENTA, 'Body4': YELLOW},
        'arms': {'Body': LIME, 'Body2': WHITE, 'Body3': LEAFD, 'Body4': YELLOW},
        'shoulders': {'Body': MAGENTA, 'Body2': LIME, 'Body3': WHITE, 'Body4': YELLOW},
        'reactor': {'Body': YELLOW, 'Body2': MAGENTA, 'Body3': WHITE, 'Body4': SKY},
        'wings': {'Body': LIME, 'Body2': WHITE, 'Body3': YELLOW, 'Body4': MAGENTA},
        'core': {'Body': ORANGE, 'Body2': WHITE, 'Body3': MAGENTA, 'Body4': YELLOW},
    },
}
F = Rx(D(90))                                                                 # lathe +Y -> world +Z (face front)


def S(a, b, c): return Matrix(((a, 0, 0), (0, b, 0), (0, 0, c)))


def toon_eye(x, c, rx, ry, look=(0.0, -0.2), white=B, ink=DK, glint=EY):
    """big cartoon oval eye on a front face: white oval with ink rim, big pupil (look offset), glint"""
    puff(x, ink, (c[0], c[1], c[2] - 0.03), 1.0, ry=0.05, n=8, M=F @ S(rx + 0.04, 1, ry + 0.04))
    puff(x, white, c, 1.0, ry=0.07, n=8, M=F @ S(rx, 1, ry))
    pc = (c[0] + look[0] * rx, c[1] + look[1] * ry, c[2] + 0.05)
    puff(x, ink, pc, 1.0, ry=0.05, n=8, M=F @ S(rx * 0.55, 1, ry * 0.5))
    puff(x, glint, (pc[0] + rx * 0.18, pc[1] + ry * 0.2, pc[2] + 0.04), rx * 0.16, ry=0.03, n=6, M=F)


def daisy(x, c, s, R, petal=B, ink=DK, face=B2, eyes=True, n=10):
    """mini front-facing daisy (scale s), optional tiny eyes"""
    for i in range(n):
        a = 2 * math.pi * i / n
        puff(x, petal, (c[0] + 0.3 * s * math.cos(a), c[1] + 0.3 * s * math.sin(a), c[2] - 0.02), 1.0, ry=0.035, n=6,
             M=F @ Rz(0) @ Matrix.Rotation(-a, 3, 'Y') @ S(0.22 * s, 1, 0.1 * s))
    puff(x, face, (c[0], c[1], c[2] + 0.02), 0.17 * s, ry=0.06, n=8, M=F)
    if eyes:
        for sd in (1, -1): x.ball(ink, (c[0] + 0.06 * s * sd, c[1] + 0.03 * s, c[2] + 0.07), (0.03 * s, 0.05 * s, 0.02), n=5)


def legs(x, R):                                   # POT: bulgy cartoon flowerpot
    prof = [(0.0, 0.92, B), (0.25, 1.06, B), (0.9, 1.28, B), (1.7, 1.26, B), (2.4, 1.16, B), (2.56, 1.2, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.42, rim_out=0.2, band=1.35, clumps=B4)
    x.hring(B3, 1.15, 1.55, 1.2, 1.32, 12, ro1=1.32)
    f = x.sub(Ry(-D(45)))
    f.star(B4, (1.31, 0.62, 0), 0.3, th=0.1, M=Ry(D(90)))
    for (px, pz) in ((0.5, 0.5), (0.9, -0.35)):
        x.st(B4, (px, SOIL_Y, pz), (px, SOIL_Y + 0.22, pz), 0.05, 0.05)
        x.ball(B2, (px, SOIL_Y + 0.27, pz), 0.09, n=5)


def torso(x, R):                                  # STEM: wiggly lime stem with white straw rings
    pts = [(0, 2.5, 0), (0.22, 3.4, 0.05), (-0.22, 4.4, 0), (0.15, 5.3, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B), n=8, collar=B4)
    c = crv(pts, 10)
    for i in (2, 4, 6, 8):
        x.ring(B2, tuple(c[i]), 0.3, 0.42, 0.14, n=8)
    if R.at(2):
        for i in (3, 7): x.ring(GL, tuple(c[i]), 0.3, 0.38, 0.06, n=8)


def head(x, R):                                   # BLOOM: cartoon daisy face
    neck(x, R, B2)
    c = Vector((0, 7.1, 0.0))
    for i in range(12):                                                       # oval petal ring with ink backs
        a = 2 * math.pi * i / 12 + D(15)
        p = c + Vector((1.18 * math.cos(a), 0.66 * math.sin(a), -0.15))
        rot = Matrix.Rotation(-math.atan2(0.66 * math.sin(a), 1.18 * math.cos(a)), 3, 'Y')
        L = 0.36 if abs(math.sin(a)) > 0.7 else 0.5
        puff(x, B, tuple(p), 1.0, ry=0.08, n=7, M=F @ rot @ S(L, 1, 0.24))
        x.sub(F @ rot, tuple(p + Vector((0, 0, -0.07)))).ball(DK, (0, 0, 0), (L + 0.05, 0.04, 0.29), n=7)
    puff(x, B2, tuple(c), 0.78, ry=0.22, n=12, M=F @ S(1.0, 1, 0.9))           # yellow face disc
    for sd in (1, -1):
        toon_eye(x, (0.25 * sd, 7.3, 0.24), 0.2, 0.3, look=(-0.15 * sd, -0.25))
        x.st(DK, (0.1 * sd, 7.68, 0.24), (0.42 * sd, 7.62, 0.22), 0.07, 0.06, up=(0, 0.2, 1))   # brows
        puff(x, B3, (0.52 * sd, 6.95, 0.18), 0.12, ry=0.03, n=6, M=F)                          # cheeks
    q = [(0.36 * math.cos(t), 6.98 + 0.26 * math.sin(t) - 0.12, 0.23) for t in [math.pi + math.pi * i / 8 for i in range(9)]]
    for a, b in zip(q[:-1], q[1:]): x.st(DK, a, b, 0.06, 0.06, up=(0, 0, 1))            # smile
    puff(x, B3, (0.0, 6.68, 0.2), 0.1, ry=0.03, n=6, M=F @ S(1.4, 1, 0.8))              # tongue
    if R.at(1): torus(x, GL, (0, 7.1, -0.2), 0.86, 0.035, M=F, n=18, m=4)
    if R.at(3):
        for i in range(5):                                                    # dizzy-star halo
            a = 2 * math.pi * i / 5
            x.star(GL if i % 2 else AC, (0.65 * math.cos(a), 8.0, 0.65 * math.sin(a) - 0.1), 0.14, th=0.05)
        orbit(x, (0, 7.3, 0), 1.95, 12, M=Rx(D(12)), kinds=(GL, B2, AC, B3), size=0.085, shard=True)
        orbit(x, (0, 7.75, 0), 1.35, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def toon_leaf(x, R, base, yaw, pitch, s):
    """fat cartoon leaf with an ink outline back, dark midrib, white shine streak and a curled tip"""
    f = x.sub(Ry(D(yaw)) @ Rz(D(pitch)) @ Rx(D(70)), base)
    puff(f, B, (0.62 * s, 0, 0), 1.0, ry=0.07, n=10, M=S(0.6 * s, 1, 0.3 * s))
    f.ball(DK, (0.62 * s, -0.05, 0), (0.65 * s, 0.035, 0.35 * s), n=8)
    f.shard(B, (1.1 * s, 0, 0), (1.42 * s, 0.12 * s, 0), 0.1 * s, n=4, tip=0.3)
    f.st(B3, (0.1 * s, 0.07, 0), (1.15 * s, 0.07, 0), 0.05, 0.03)
    for t in (0.35, 0.65): f.st(B3, (t * s + 0.2 * s, 0.065, 0), (t * s + 0.38 * s, 0.065, 0.18 * s), 0.035, 0.025)
    f.st(B2, (0.35 * s, 0.075, -0.15 * s), (0.75 * s, 0.075, -0.2 * s), 0.06, 0.03)
    if R.at(2): f.st(GL, (0.3 * s, 0.08, 0.12 * s), (0.6 * s, 0.08, 0.2 * s), 0.035, 0.03)


def arms(x, R):                                   # LEAVES: fat cartoon leaves with ink outlines
    to = petiole(x, R, B, to=(0.7, 5.45, 0.05))
    x.tube(B, [(0.7, 5.45, 0.05), (1.05, 5.7, 0.15), (1.3, 5.85, 0.2)], 0.07, 0.06)
    toon_leaf(x, R, (1.3, 5.85, 0.2), -10, 18, 1.15)
    x.tube(B, [(0.7, 5.45, 0.05), (1.2, 4.9, 0.2), (1.5, 4.4, 0.3)], 0.07, 0.06)
    toon_leaf(x, R, (1.5, 4.4, 0.3), -15, -25, 1.05)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def googly(x, R, c, r):
    puff(x, B, c, r, n=8)
    for sd in (1, -1):
        e = (c[0] + 0.32 * r * sd, c[1] + 0.25 * r, c[2] + 0.82 * r)
        puff(x, B3, e, r * 0.3, ry=0.04, n=8, M=F)
        puff(x, DK, (e[0] - 0.05 * r * sd, e[1] - 0.1 * r, e[2] + 0.04), r * 0.15, ry=0.03, n=6, M=F)
    x.st(DK, (c[0] - 0.2 * r, c[1] - 0.25 * r, c[2] + 0.95 * r), (c[0] + 0.2 * r, c[1] - 0.25 * r, c[2] + 0.95 * r), 0.04, 0.04)
    x.shard(B2, (c[0], c[1] + r * 0.9, c[2]), (c[0] + 0.1, c[1] + r * 1.35, c[2]), r * 0.15, n=4, tip=0.4)


def shoulders(x, R):                              # FRUITS: magenta googly-eye berries
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.36), ((2.45, 6.6, 0.05), 0.3)):
        b = hang(x, B2, p, 0.12, 0.05)
        googly(x, R, (b[0], b[1] - r, b[2]), r)
    daisy(x, (1.9, 6.62, 0.1), 0.5, R, petal=B3, face=B4, eyes=False, n=8)
    if R.at(2): x.ball(GL, (1.9, 6.62, 0.16), 0.05, n=5)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: comic POW burst with mini daisies
    frond_mount(x, R, B4)
    x.star(B2, (0, 5.25, -1.5), 1.02, th=0.1, n=11)
    x.star(B, (0, 5.25, -1.38), 0.84, th=0.1, n=11, M=Rz(D(16)))
    x.star(B2, (0, 5.25, -1.28), 0.5, th=0.1, n=7)
    for (p, s) in (((-0.55, 5.85, -1.15), 0.7), ((0.6, 4.75, -1.15), 0.6)):
        daisy(x, p, s, R, petal=B3, face=B2, eyes=False, n=8)
    if R.at(2):
        for i in range(4):
            a = D(45 + 90 * i); x.st(GL, (0.95 * math.cos(a), 5.25 + 0.95 * math.sin(a), -1.32), (1.0 * math.cos(a), 5.25 + 1.0 * math.sin(a), -1.32), 0.06, 0.06)
    if R.at(3): orbit(x, (0, 5.7, -1.7), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: springy coil vines with mini daisies
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (2.95, 7.1, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.3, -1.6)])):
        c = crv(pts, 40); q = []
        for i, p in enumerate(c):
            t = i / 40; a = t * 2 * math.pi * 5
            if i == 0 or i == 40: q.append(tuple(p)); continue
            d = (c[min(i + 1, 40)] - c[i - 1]).normalized(); u = d.cross(Vector((0, 0, 1))).normalized(); v = d.cross(u)
            q.append(tuple(p + (u * math.cos(a) + v * math.sin(a)) * 0.14 * math.sin(math.pi * t)))
        x.tube(B, q, 0.065, 0.05)
        daisy(x, tuple(c[-1] + Vector((0, 0.05, 0.12))), 1.0 if j == 0 else 0.85, R, petal=B2, face=B3, n=8)
        vleaf(x, B, D(-30), tuple(c[18]), 0.55, 0.3, rise=0.25, droop=0.35, th=0.05, n=4, r0=0.0, roll=D(60))
        if R.at(2): x.ball(GL, tuple(c[-1] + Vector((0, 0.05, 0.22))), 0.06, n=5)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: cartoon seed with big eyes + dizzy-star ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.05, 0), [(0.0, 0.0), (0.25, 0.55), (0.8, 0.82), (1.45, 0.72), (1.95, 0.32), (2.15, 0.0)], n=12)
    for sd in (1, -1):
        toon_eye(x, (0.24 * sd, 0.2, 0.74), 0.2, 0.3, look=(0.1 * sd, -0.2))
        x.st(DK, (0.1 * sd, 0.6, 0.72), (0.4 * sd, 0.55, 0.66), 0.07, 0.06, up=(0, 0.2, 1))
    q = [(0.25 * math.cos(t), -0.28 + 0.15 * math.sin(t), 0.76) for t in [math.pi + math.pi * i / 6 for i in range(7)]]
    for a, b in zip(q[:-1], q[1:]): x.st(DK, a, b, 0.05, 0.05, up=(0, 0, 1))
    x.shard(B3, (0, 1.05, 0), (0.25, 1.45, 0), 0.12, n=4, tip=0.3)
    vleaf(x, B3, D(20), (0.1, 1.05, 0), 0.5, 0.3, rise=0.3, droop=0.1, th=0.06, n=4, r0=0.0)
    for i in range(5):                                                        # Ring1 dizzy stars in the XY plane
        a = 2 * math.pi * i / 5 + 0.3
        x.star('Ring1', (1.18 * math.cos(a), 1.18 * math.sin(a), 0), 0.26, th=0.08)
    torus(x, 'Ring2', (0, 0, 0), 1.18, 0.035, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
