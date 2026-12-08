# CLICKY - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: MOUSE-EAR PLANT (plant first: a giant round-petalled mouse-ear flower whose centre is a cute mouse face).
# Pot = cheese-wheel pot with holes and a pink rim; stem = lilac-grey fuzzy stalk with pink rings and mini ear-leaves;
# bloom = wide ring of round grey mouse-ear petals with pink insides, pink stamens with cheese tips, a mouse face in the
# centre (big round ears, eyes, pink nose, whiskers), cheese crown + orbiting cheese bits (T3); leaves = stalk of round
# fuzzy mouse-ear leaves; fruits = hanging mouse-shaped pods (ears, eyes, curly tail); frond = fan of tall round ear
# leaves around a cheese moon; vines = pink mouse-tail vines with ear leaves and cheese tips. Seed = round mouse seed
# with big ears + spinning cheese ring.
import math
from mathutils import Vector, Matrix
from pbase import *

GREY, PINK, CHEESE, CREAM, ORNG = (0.64, 0.60, 0.78), (1.0, 0.55, 0.72), (1.0, 0.80, 0.22), (0.98, 0.95, 0.90), (0.93, 0.58, 0.10)
THEME = {
    'name': 'clicky',
    'colors': {'Body': GREY, 'Body2': PINK, 'Body3': CHEESE, 'Body4': CREAM, 'Dark': (0.13, 0.10, 0.17),
               'Ring1': CHEESE, 'Ring2': PINK},
    'slot_colors': {'legs': {'Body': CHEESE, 'Body2': ORNG, 'Body3': PINK, 'Body4': CREAM}},
}


def ear(x, c, r, M, outer=B, inner=B2, th=0.09, n=12):
    """round mouse ear / round leaf: flat disc (face = local +Y of M) + raised pink inner disc"""
    puff(x, outer, c, r, ry=th, n=n, M=M)
    f = x.sub(M, c)
    puff(f, inner, (0, th * 0.55, -r * 0.1), r * 0.68, ry=th * 0.6, n=max(6, n - 2))


def mouse(x, R, c, s=1.0, tail=True):
    """mouse-shaped pod: teardrop body along +Z (snout front), ears, eyes, nose, curly tail"""
    f = x.sub(None, c, s)
    lathe(f, B, (0, 0, -0.5), [(0.0, 0.0), (0.12, 0.3), (0.4, 0.38), (0.75, 0.28), (0.95, 0.12), (1.05, 0.0)], n=8, M=Rx(D(90)))
    puff(f, B2, (0, 0.0, 0.56), 0.07, n=6)
    for sd in (1, -1):
        puff(f, DK, (0.14 * sd, 0.15, 0.3), 0.075, ry=0.04, n=6, M=Rx(D(70)) @ Rz(D(-20 * sd)))
        puff(f, EY, (0.15 * sd, 0.17, 0.33), 0.03, n=4)
        ear(f, (0.21 * sd, 0.36, -0.02), 0.17, Rz(D(-25 * sd)) @ Rx(D(78)), th=0.05, n=8)
        f.st(DK, (0.06 * sd, -0.02, 0.5), (0.36 * sd, 0.02, 0.6), 0.02, 0.02)
    if tail: f.tube(B2, [(0, -0.05, -0.48), (0.05, -0.12, -0.7), (0.18, 0.05, -0.82), (0.08, 0.22, -0.78)], 0.035, 0.022)
    if R.at(2): puff(f, GL, (0, 0.33, -0.1), 0.06, n=6)


def legs(x, R):                                   # POT: cheese wheel with holes, pink rim
    prof = [(0.0, 1.0, B), (0.3, 1.16, B), (1.5, 1.26, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.55, clumps=B4)
    rp = lambda y: 1.16 + 0.1 * (y - 0.3) / 1.2 if y < 1.5 else 1.26 + 0.06 * (y - 1.5) / 1.06
    for row, y in enumerate((1.0, 1.6, 2.15)):
        for i, f in enumerate(x.around(3 if row % 2 else 4, -74, 74)):
            rr = 0.13 + 0.06 * ((i + row) % 2)
            puff(f, B2, (rp(y) - 0.02, y + 0.05 * (i % 2), 0), rr, ry=0.05, n=8, M=Rz(D(-90)))
    x.hull(B, [(0.55, SOIL_Y, -0.55), (0.95, SOIL_Y, -0.55), (0.75, SOIL_Y, -0.2), (0.55, SOIL_Y + 0.3, -0.55),
               (0.95, SOIL_Y + 0.3, -0.55), (0.75, SOIL_Y + 0.3, -0.2)])         # cheese wedge on the soil
    puff(x, B2, (0.75, SOIL_Y + 0.16, -0.47), 0.06, ry=0.03, n=6, M=Rx(D(-90)))
    for f in x.around(3, -60, 60): f.st(B3, (1.36, 2.86, -0.15), (1.36, 2.86, 0.15), 0.08, 0.08)


def torso(x, R):                                  # STEM: fuzzy grey stalk, pink rings, mini ear-leaves
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.03), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.32, kinds=(B, B), n=8, collar=B2)
    for y in (3.3, 4.3, 5.25): x.ring(B2, (0, y, 0), 0.28, 0.42, 0.12, n=8)
    for i, y in enumerate((2.95, 3.75, 4.75, 5.6)):
        for j in range(3):
            a = D(40 + 120 * j + 60 * i); r = 0.36
            x.shard(B4, (r * math.cos(a), y, r * math.sin(a)), (0.55 * math.cos(a), y + 0.12, 0.55 * math.sin(a)), 0.03, n=4, tip=0.5)
    for sd, y in ((1, 3.85), (-1, 4.55)):
        x.st(B, (0.25 * sd, y - 0.15, 0.05), (0.62 * sd, y + 0.08, 0.15), 0.07, 0.07)
        ear(x, (0.6 * sd, y + 0.18, 0.2), 0.22, Rz(D(-35 * sd)) @ Rx(D(40)), th=0.06)


def head(x, R):                                   # BLOOM: mouse-ear flower with a mouse face
    neck(x, R, B)
    x.cyl(B, (0, 6.45, 0.0), 0.36, 0.42, n=8, r2=0.5)
    petal_ring(x, (0, 6.85, -0.05), Rx(D(12)), 9, 0.35, 1.45, 1.05, kinds=(B,), th=0.1, cup=0.42, rot=0.17, seg=3,
               base=0.45, mid=0.62, tip=0.6)
    petal_ring(x, (0, 6.93, -0.05), Rx(D(12)), 9, 0.45, 1.12, 0.6, kinds=(B2,), th=0.06, cup=0.34, rot=0.17, seg=3,
               base=0.4, mid=0.6, tip=0.5)
    for i in range(8):                                                       # stamens
        a = D(22.5 + 45 * i); r0, r1 = 0.45, 0.95
        p0 = (r0 * math.cos(a), 7.1, r0 * math.sin(a) - 0.05); p1 = (r1 * math.cos(a), 7.55, r1 * math.sin(a) - 0.05)
        x.st(B2, p0, p1, 0.05, 0.05)
        puff(x, GL if (R.at(2) and i % 2) else B3, p1, 0.08, n=6)
    puff(x, B, (0, 7.42, 0.22), 0.55, ry=0.5, n=10)                          # mouse face
    lathe(x, B, (0, 7.32, 0.52), [(0.0, 0.36), (0.25, 0.3), (0.45, 0.16), (0.56, 0.0)], n=10, M=Rx(D(90)))
    puff(x, B2, (0, 7.33, 1.1), 0.1, n=8)
    for sd in (1, -1):
        eyeball(x, (0.21 * sd, 7.6, 0.63), 0.14, look=(0.25 * sd, 0.1, 1), white=B4, iris=DK, pupil=EY)
        ear(x, (0.66 * sd, 7.74, 0.1), 0.42, Rz(D(-28 * sd)) @ Rx(D(78)), n=10)
        puff(x, B2, (0.36 * sd, 7.28, 0.68), 0.09, ry=0.05, n=6, M=Rx(D(70)))
        for dy in (0.05, -0.05):
            x.st(DK, (0.16 * sd, 7.3 + dy, 1.0), (0.95 * sd, 7.32 + dy * 3, 1.12), 0.025, 0.025)
    x.hull(B3, [(sx, 7.93, z) for sx in (-0.2, 0.2) for z in (-0.12, 0.2)] + [(sx, 8.18, 0.0) for sx in (-0.03, 0.03)])  # cheese crown
    if R.at(2):
        for sd in (1, -1): x.shard(GL, (0.13 * sd, 7.97, 0.2), (0.25 * sd, 8.15, 0.25), 0.04, n=4, tip=0.5)
    if R.at(3):
        orbit(x, (0, 7.55, -0.05), 1.8, 10, M=Rx(D(14)), kinds=(B3, GL, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: stalk of round fuzzy mouse-ear leaves
    to = petiole(x, R, B, to=(1.0, 5.55, 0.1))
    x.tube(B, [to, (1.7, 5.4, 0.15), (2.35, 5.0, 0.2)], 0.07, 0.05)
    for (c, r, yaw, sd) in (((1.25, 5.72, 0.48), 0.36, 0, 1), ((1.3, 5.62, -0.3), 0.34, 0, -1),
                            ((1.95, 5.42, 0.55), 0.4, 0, 1), ((2.0, 5.3, -0.22), 0.38, 0, -1), ((2.62, 5.0, 0.3), 0.44, 0, 0)):
        ear(x, c, r, Rz(D(-18)) @ Rx(D(30 if sd >= 0 else 10)), th=0.07, n=10)
        for j in range(3):
            a = D(30 + 120 * j); x.shard(B4, (c[0] + r * 0.8 * math.cos(a), c[1] + 0.05, c[2] + r * 0.8 * math.sin(a)),
                                         (c[0] + r * 1.1 * math.cos(a), c[1] + 0.12, c[2] + r * 1.1 * math.sin(a)), 0.025, n=4, tip=0.5)
        if R.at(2): puff(x, GL, (c[0], c[1] + 0.12, c[2]), 0.06, n=6)
    if R.at(3): motes(x, (1.9, 5.6, 0.1), 0.75, 7, (GL, AC, B3), seed=5, size=0.05, yr=0.45)


def shoulders(x, R):                              # FRUITS: hanging mouse pods
    to = twig(x, R, B, to=(1.3, 6.45, 0.0))
    x.tube(B, [to, (1.9, 6.6, 0.0), (2.45, 6.35, 0.0)], 0.07, 0.05)
    b = hang(x, B2, (1.35, 6.45, 0.0), 0.32); mouse(x, R, (1.35, 5.75, 0.05), 0.95)
    b = hang(x, B2, (2.45, 6.35, 0.0), 0.3); mouse(x, R, (2.45, 5.72, 0.05), 0.75)
    ear(x, (1.9, 6.75, 0.05), 0.2, Rx(D(60)), th=0.05)
    if R.at(3): motes(x, (1.9, 5.6, 0.05), 0.6, 6, (GL, AC, B3), seed=8, size=0.045, yr=0.35)


def reactor(x, R):                                # FROND: tall round ear leaves around a cheese moon
    b = frond_mount(x, R, B)
    rnd = lambda t: max(0.3, math.sin(math.pi * (0.1 + 0.8 * t)) ** 0.5)
    for i, (a, L, W) in enumerate(((60, 1.35, 0.62), (75, 1.8, 0.7), (90, 1.9, 0.78), (105, 1.8, 0.7), (120, 1.35, 0.62))):
        vleaf(x, B if i % 2 == 0 else B2, 0, (0, 4.95, -1.05 - 0.07 * (i % 2)), L, W, rise=0.0, droop=0.0, th=0.1, n=6, r0=0.1,
              rib=B2 if i % 2 == 0 else B, shape=rnd, M=Rz(D(a)) @ Rx(D(90)))
    lathe(x, B3, (0, 5.45, -1.22), [(0.0, 0.0), (0.02, 0.46), (0.16, 0.5), (0.3, 0.46), (0.32, 0.0)], n=12, M=Rx(D(90)))
    for (px, py) in ((0.15, 5.6), (-0.2, 5.35), (0.05, 5.15)):
        puff(x, ORNG and B2, (px, py, -0.88), 0.07, ry=0.03, n=6, M=Rx(D(90)))
    if R.at(2): puff(x, GL, (0.0, 5.45, -0.9), 0.12, ry=0.04, n=8, M=Rx(D(90)))
    if R.at(3): orbit(x, (0, 5.5, -1.3), 0.85, 6, M=Rx(D(90)), kinds=(GL, B3), size=0.06)


def wings(x, R):                                  # VINES: pink mouse-tail vines with ear leaves
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.1, -1.35), (2.8, 7.5, -1.5), (3.2, 7.2, -1.6), (3.05, 6.95, -1.6)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.4, -1.45), (2.7, 4.0, -1.6), (3.2, 4.1, -1.65)], 0.1)):
        c = horn(x, B2, pts, r0, 0.035, n=6, seg=11, bands=2, bk=B)
        for i in (3, 6, 9):
            p = c[i]; ear(x, (p[0], p[1] + 0.22, p[2] + 0.12), 0.2 - 0.02 * (i // 3), Rx(D(55)), th=0.05)
        e = c[-1]
        x.hull(B3, [(e[0] + dx, e[1] + dy, e[2] + dz) for dx, dy, dz in ((-0.12, -0.1, -0.1), (0.12, -0.1, -0.1), (0.0, -0.1, 0.12),
                                                                      (-0.12, 0.08, -0.1), (0.12, 0.08, -0.1), (0.0, 0.08, 0.12))])
        if R.at(2): puff(x, GL, (c[5][0], c[5][1] - 0.12, c[5][2]), 0.06, n=6)
    if R.at(3): motes(x, (2.2, 5.7, -1.4), 0.8, 9, (GL, AC, B3), seed=22, size=0.05, yr=1.0)


def core(x, R):                                   # SEED: round mouse seed + spinning cheese ring
    seed_base(x, R, DK)
    puff(x, B, (0, 0.05, 0), 0.85, ry=0.8, n=12)
    lathe(x, B, (0, -0.05, 0.6), [(0.0, 0.42), (0.25, 0.3), (0.42, 0.0)], n=10, M=Rx(D(90)))
    puff(x, B2, (0, -0.05, 1.05), 0.12, n=8)
    for sd in (1, -1):
        eyeball(x, (0.3 * sd, 0.3, 0.68), 0.17, look=(0.2 * sd, 0.1, 1), white=B4, iris=DK, pupil=EY)
        ear(x, (0.62 * sd, 0.78, 0.0), 0.42, Rz(D(-30 * sd)) @ Rx(D(85)))
        x.st(DK, (0.2 * sd, -0.08, 0.95), (0.9 * sd, 0.0, 1.05), 0.03, 0.03)
    if R.at(1): x.st(GL, (-0.25, -0.4, 0.73), (0.25, -0.4, 0.73), 0.05, 0.05)
    torus(x, 'Ring1', (0, 0, 0), 1.2, 0.09, M=Rx(D(90)), n=18, m=5)
    orbit(x, (0, 0, 0), 1.2, 6, M=Rx(D(90)), kinds=('Ring2',), size=0.13)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
