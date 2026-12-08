# DONUT - Overmind components (rank 15, T2 + strong glow), seed Kernel (rank 12, T2).
# Idea: donut-ring succulent. Plant first: an echeveria-type succulent whose rosette grows through a giant frosted donut
# (tan dough ring, pink frosting cap with drips, rainbow sprinkles), cradled by a ring of fat mint succulent leaves.
# Leaves = chubby succulent paddles with frosting tips, fruits = hanging mini donuts, frond = fan of fat leaves,
# vines = string-of-pearls with mini donut beads. Pot = dough pot with chocolate glaze drips and sprinkles.
# T2: glowing sprinkles + core glow + floating sprinkles.
import math, random
from mathutils import Vector
from pbase import *

DOUGH, DOUGH2, PINK, CHOC, MINT, MINT2, SKY, YEL, CREAM = (0.93, 0.68, 0.38), (0.78, 0.50, 0.26), (1.0, 0.52, 0.74), \
    (0.42, 0.22, 0.12), (0.46, 0.88, 0.68), (0.28, 0.66, 0.56), (0.36, 0.72, 1.0), (1.0, 0.88, 0.25), (1.0, 0.95, 0.86)
THEME = {
    'name': 'donut', 'tierup': (10, 2),
    'colors': {'Body': MINT, 'Body2': PINK, 'Body3': SKY, 'Body4': YEL, 'Dark': CHOC, 'Ring1': PINK, 'Ring2': SKY},
    'slot_colors': {
        'legs': {'Body': DOUGH, 'Body2': CHOC, 'Body3': PINK, 'Body4': SKY},
        'torso': {'Body': MINT, 'Body2': MINT2, 'Body3': PINK, 'Body4': YEL},
        'head': {'Body': DOUGH, 'Body2': PINK, 'Body3': MINT, 'Body4': SKY},
        'shoulders': {'Body': MINT2, 'Body2': DOUGH, 'Body3': PINK, 'Body4': SKY},
        'core': {'Body': DOUGH, 'Body2': PINK, 'Body3': MINT, 'Body4': SKY},
    },
}


def sprinkles(f, R, pts_dirs, kinds, seed=1, L=0.14, w=0.045):
    rnd = random.Random(seed)
    for i, (p, nrm) in enumerate(pts_dirs):
        p = Vector(p); nrm = Vector(nrm).normalized()
        t = nrm.cross(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))).normalized()
        k = GL if (R.at(2) and i % 4 == 0) else kinds[i % len(kinds)]
        f.st(k, tuple(p + nrm * 0.015 - t * L / 2), tuple(p + nrm * 0.015 + t * L / 2), w, w, up=tuple(nrm))


def donut(x, R, c, M, R0, r, dough=B, icing=B2, sk=(B3, B4), ns=20, drips=8, n=16, seed=1, m=8):
    # frosted donut around local +Y of frame (M, c): dough torus, icing half-torus cap, drips, sprinkles
    f = x.sub(M, c)
    torus(f, dough, (0, 0, 0), R0, r, n=n, m=m)
    torus(f, icing, (0, 0.03, 0), R0, r * 1.08, n=n, m=max(3, m - 2), top=True)
    for i in range(drips):
        a = 2 * math.pi * (i + 0.3) / drips; L = 0.12 + 0.08 * (i % 3)
        puff(f, icing, ((R0 + r * 1.02) * math.cos(a), -L * r * 1.5 + 0.03, (R0 + r * 1.02) * math.sin(a)), r * 0.22, ry=r * 0.22 + L * r, n=6)
    rnd = random.Random(seed); pd = []
    for i in range(ns):
        a = 2 * math.pi * i / ns + rnd.uniform(-0.1, 0.1); b = rnd.uniform(D(35), D(145))
        q = Vector((math.cos(a), 0, math.sin(a))); nrm = q * math.cos(b) + Vector((0, math.sin(b), 0))
        pd.append((tuple(q * R0 + nrm * r * 1.08 + Vector((0, 0.03, 0))), tuple(nrm)))
    sprinkles(f, R, pd, sk, seed=seed, L=0.16 * r / 0.46 + 0.02, w=0.035 + 0.02 * r)
    return f


def fat_leaf(x, k, yaw, base, L, W, rise, droop, tip=B2, roll=0.0, M=None):
    return vleaf(x, k, yaw, base, L, W, rise=rise, droop=droop, th=0.2, n=5, r0=0.0, tipk=tip, roll=roll, M=M,
                 shape=lambda t: max(0.35, math.sin(math.pi * (0.2 + 0.75 * t))) ** 0.5)


def legs(x, R):                                   # POT: dough pot with chocolate glaze drips and sprinkles
    prof = [(0.0, 0.92, B), (0.25, 1.06, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.5, clumps=B4)
    x.hcyl(B2, 1.9, 2.56, 1.25 + 0.05, 1.3 + 0.05, 12)
    for i, f in enumerate(x.around(7, -80, 80)):
        L = (0.25, 0.4, 0.3)[i % 3]
        puff(f, B2, (1.27, 1.9 - L * 0.5, 0), 0.11, ry=L * 0.6, n=6)
    pd = []
    for i in range(10):
        a = -math.pi / 2 + math.pi * (i + 0.5) / 10; y = 2.1 + 0.25 * (i % 2)
        q = Vector((math.cos(a), 0, math.sin(a))); pd.append((tuple(q * 1.34 + Vector((0, y, 0))), tuple(q)))
    sprinkles(x, R, pd, (B3, B4, B), seed=3, L=0.16, w=0.05)


def torso(x, R):                                  # STEM: crassula stem with pairs of fat leaves
    pts = [(0, 2.5, 0), (0.05, 3.7, 0.02), (-0.03, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B2), n=8, collar=B3)
    for j, y in enumerate((3.2, 4.1, 5.0)):
        for sg in (0, math.pi):
            a = sg + j * 1.2 + 0.4
            fat_leaf(x, (B, B2)[j % 2], -a, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.55, 0.34, 0.35, 0.1, tip=B3)


def head(x, R):                                   # BLOOM: giant frosted donut cradled by succulent leaves
    neck(x, R, B3)
    M = Rx(D(18)); c = (0, 7.1, 0.05)
    petal_ring(x, c, M, 10, 1.05, 0.62, 0.5, kinds=(B3,), th=0.16, cup=-0.12, rot=0.15, tipk=B2, lift=-0.28)
    donut(x, R, c, M, 1.05, 0.46, ns=26, drips=10, seed=7)
    f = x.sub(M, c)
    rosette(f, (0, -0.1, 0), [(7, 0.42, 0.3, 40, 0.04, 0.0), (5, 0.3, 0.24, 62, 0.02, 0.1)], kinds=(B3,), tipk=B2, th=0.12)
    puff(f, GL if R.at(2) else B2, (0, 0.28, 0), 0.12, n=6)
    if R.at(2): motes(x, (0, 7.3, 0), 1.9, 14, (GL, B2, B4, AC), seed=87, size=0.065, yr=0.7)


def arms(x, R):                                   # LEAVES: chubby succulent paddles with frosting tips
    to = petiole(x, R, B, to=(0.7, 5.45, 0.05))
    f = fat_leaf(x, B, D(-8), to, 1.7, 0.85, 0.35, 0.55, roll=D(22))
    pd = [((0.3 + 0.25 * i, 0.35 * (0.2 + 0.15 * i) - 0.55 * (0.2 + 0.15 * i) ** 2 + 0.1, (-0.15, 0.18)[i % 2]), (0, 1, 0)) for i in range(5)]
    sprinkles(f, R, pd, (B3, B4), seed=5)
    fat_leaf(x, B2, D(32), (0.55, 5.4, -0.1), 1.15, 0.6, 0.5, 0.35, roll=D(-12))
    fat_leaf(x, B, D(-40), (0.55, 5.35, 0.15), 0.85, 0.5, 0.1, 0.5, roll=D(20))
    x.st(B, (0.7, 5.45, 0.1), (1.1, 5.75, 0.45), 0.08)
    rosette(x, (1.12, 5.78, 0.48), [(6, 0.32, 0.24, 30, 0.03, 0.0), (4, 0.22, 0.18, 58, 0.02, 0.07)], kinds=(B, B3), tipk=B2, th=0.12)
    if R.at(2): puff(x, GL, (1.12, 5.92, 0.48), 0.06, n=6)
    if R.at(2): motes(x, (1.9, 5.8, 0.2), 0.55, 6, (GL, B3), seed=6, size=0.05, yr=0.4)


def shoulders(x, R):                              # FRUITS: hanging mini donuts
    to = twig(x, R, B, to=(1.35, 6.4, 0.05))
    x.tube(B, [to, (1.95, 6.6, 0.08), (2.5, 6.42, 0.1)], 0.06, 0.045)
    for i, (p, s) in enumerate((((1.35, 6.4, 0.05), 1.0), ((1.95, 6.6, 0.08), 0.85), ((2.5, 6.42, 0.1), 0.95))):
        b = hang(x, B, p, 0.18)
        donut(x, R, (b[0], b[1] - 0.36 * s, b[2] + 0.02), Rx(D(80)), 0.25 * s, 0.13 * s, dough=B2, icing=(B3, DK)[i % 2], sk=(B4, B, B3),
              ns=5, drips=3, n=10, seed=i, m=6)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4)


def reactor(x, R):                                # FROND: fan of fat succulent leaves with frosting tips
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((50, 1.15), (70, 1.45), (90, 1.6), (110, 1.45), (130, 1.15))):
        fat_leaf(x, (B, B2)[i % 2], 0, (0, 4.95, -1.15 - 0.1 * (i % 2)), L, 0.55, 0.0, 0.0, M=Rz(D(a)) @ Rx(D(90)))
    for i, a in enumerate((70, 90, 110)):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0))
        p = Vector((0, 4.95, -1.04 - 0.1 * (i % 2))) + d * (0.6 + 0.3 * i % 2)
        sprinkles(x, R, [(tuple(p + d * 0.25 * j), (0, 0, 1)) for j in range(3)], (B3, B4), seed=11 + i)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.1, -1.4), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: string-of-pearls with mini donut beads
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.4, 6.55, -1.2), (2.3, 6.95, -1.45), (3.0, 6.6, -1.6)],
                             [s, (1.3, 5.4, -1.3), (2.1, 4.75, -1.5), (2.7, 4.2, -1.6)])):
        x.tube(B, pts, 0.04, 0.03, seg=10)
        c = crv(pts, 10)
        for i, p in enumerate(c[1:], 1):
            if i in (4, 8):
                donut(x, R, tuple(p), Rx(D(80)), 0.14, 0.075, dough=B4 if j else B2, icing=B2 if j else B3, sk=(B, B4), ns=3, drips=0, n=8, seed=i + j, m=6)
            else:
                puff(x, (B, B2)[i % 2], tuple(p), 0.1, n=5)
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B3, AC), seed=22, size=0.05, yr=0.9)


def core(x, R):                                   # SEED: frosted donut seed with a succulent sprout
    seed_base(x, R, DK)
    donut(x, R, (0, -0.02, 0), Rx(D(90)), 0.68, 0.36, ns=14, drips=6, n=14, seed=2)
    rosette(x, (0, 0.82, 0), [(5, 0.3, 0.22, 55, 0.03, 0.0)], kinds=(B3,), tipk=B2, th=0.1)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8)
    for i in range(16):
        a = 2 * math.pi * i / 16 + 0.1
        x.st('Ring1' if i % 2 else 'Ring2', (1.18 * math.cos(a), 1.18 * math.sin(a), 0), (1.34 * math.cos(a + 0.1), 1.34 * math.sin(a + 0.1), 0), 0.08, 0.08)
