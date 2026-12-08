# INVADER - Kill Switch components (rank 17, T2 hero: strong glow, floating spores), seed Exploit (rank 13, T2 via tierup).
# Idea: alien space-invader carnivorous plant (ORGANIC, not a robot). Plant first: a magenta alien flytrap whose bloom is
# a bulbous gaping MAW (domed upper and lower jaws hinged at the back, red throat, cream fangs on both lips), three
# eyestalks with big eyeballs on top, crab-like hooked feelers to the sides (the space-invader sprite silhouette) and
# cyan glowing spots. Leaves = curling teal tentacles with pink suckers + a frilled alien leaf, fruits = alien eggs
# (one cracked with an eye peeking out), frond = spiny frill membrane fan, vines = tentacle vines ending in mini maws.
# Pot = crashed meteor rock pot with glowing craters and cyan slime over the rim. Seed = alien egg with an eye.
# Differs from servo (green claw flytrap) and saucer (UFO mushroom): magenta maw + eyestalks + tentacles.
import math, random
from mathutils import Vector
from pbase import *

MAG, MAG2, TEAL, CREAM, THROAT, CYAN, ROCK, PINK = (0.64, 0.16, 0.82), (0.32, 0.10, 0.52), (0.10, 0.70, 0.78), \
    (0.98, 0.94, 0.82), (0.95, 0.18, 0.36), (0.30, 0.96, 0.92), (0.30, 0.24, 0.38), (1.0, 0.55, 0.75)
THEME = {
    'name': 'invader', 'tierup': (10, 2),
    'colors': {'Body': MAG, 'Body2': MAG2, 'Body3': CYAN, 'Body4': CREAM, 'Dark': (0.10, 0.05, 0.14), 'Ring1': MAG2, 'Ring2': CYAN},
    'slot_colors': {
        'legs': {'Body': ROCK, 'Body2': MAG2, 'Body3': CYAN, 'Body4': MAG},
        'head': {'Body': MAG, 'Body2': THROAT, 'Body3': CYAN, 'Body4': CREAM},
        'arms': {'Body': TEAL, 'Body2': MAG, 'Body3': PINK, 'Body4': CYAN},
        'wings': {'Body': TEAL, 'Body2': THROAT, 'Body3': PINK, 'Body4': CREAM},
    },
}
DOME = [(0.0, 1.0), (0.3, 0.95), (0.6, 0.78), (0.85, 0.5), (1.0, 0.0)]


def maw(x, R, hinge, s, M=None, gape=22, skin=B, throat=B2, fang=B4, spot=B3, nteeth=7, glow=True):
    """gaping maw: domed upper + lower jaw hinged at 'hinge' (back), throat, fangs on both lips; mouth faces +Z"""
    base = x.sub(M, hinge)
    up = base.sub(Rx(D(-gape)), (0, 0, 0)); lo = base.sub(Rx(D(gape * 0.8)), (0, 0, 0))
    lathe(up, skin, (0, 0, 0.5 * s), [(y * 0.62 * s, q * 0.95 * s) for (y, q) in DOME], n=12)
    lathe(lo, skin, (0, 0, 0.5 * s), [(-y * 0.42 * s, q * 0.85 * s) for (y, q) in reversed(DOME)], n=12)
    up.cyl(throat, (0, -0.02 * s, 0.5 * s), 0.82 * s, 0.05 * s, n=12)
    lo.cyl(throat, (0, 0.02 * s, 0.5 * s), 0.72 * s, 0.05 * s, n=12)
    puff(base, throat, (0, 0.0, 0.32 * s), 0.6 * s, ry=0.22 * s, n=8)
    for i in range(nteeth):                                                  # fangs on the front half of both lips
        a = math.pi * (i + 0.5) / nteeth; ca, sa = math.cos(a), math.sin(a)
        L = (0.26 if i in (1, nteeth - 2) else 0.17) * s
        up.shard(fang, (0.86 * s * ca, -0.02 * s, 0.5 * s + 0.86 * s * sa), (0.84 * s * ca, -0.02 * s - L, 0.5 * s + 0.84 * s * sa), 0.06 * s, n=4, tip=0.6)
        if i % 2 == 0:
            lo.shard(fang, (0.76 * s * ca, 0.02 * s, 0.5 * s + 0.76 * s * sa), (0.74 * s * ca, 0.02 * s + L * 0.8, 0.5 * s + 0.74 * s * sa), 0.05 * s, n=4, tip=0.6)
    rnd = random.Random(int(s * 37))
    for i in range(6):                                                       # glowing skin spots on the dome
        a = rnd.uniform(0.2, math.pi - 0.2) + (math.pi if i % 3 == 2 else 0); e = rnd.uniform(0.25, 0.75)
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        p = Vector((0, 0, 0.5 * s)) + Vector((d.x * 0.95 * s, d.y * 0.62 * s, d.z * 0.95 * s)) * 0.97
        puff(up, GL if (glow and R.at(2) and i % 2 == 0) else spot, tuple(p), 0.13 * s, ry=0.05 * s, n=6, M=d.to_track_quat('Y', 'Z').to_matrix())
    return up, lo


def eyeball(x, c, r, look=(0, 0, 1), white=B4, iris=DK, pupil=EY):
    puff(x, white, c, r, n=8)
    d = Vector(look).normalized(); M = d.to_track_quat('Y', 'Z').to_matrix()
    p = Vector(c) + d * r * 0.72
    puff(x, iris, tuple(p), r * 0.62, ry=r * 0.3, n=8, M=M)
    puff(x, pupil, tuple(Vector(c) + d * r * 0.93), r * 0.32, ry=r * 0.14, n=6, M=M)


def tentacle(x, pts, r0, r1, k=B, sk=B3, n=12, suck=True, curl=0.0):
    c = crv(pts, n)
    for i in range(n):
        a, b = c[i], c[i + 1]; t = i / n; r = r0 + (r1 - r0) * t
        x.st(k, tuple(a - (b - a) * 0.15), tuple(b + (b - a) * 0.15), 2 * r, 2 * r, up=(0, 0, 1))
        if suck and i % 2 == 1 and i < n - 2:
            d = (b - a).normalized(); nrm = d.cross(Vector((0, 0, 1))).normalized()
            if nrm.y > 0: nrm = -nrm
            puff(x, sk, tuple((a + b) / 2 + nrm * r * 0.9), r * 0.55, ry=r * 0.25, n=6, M=nrm.to_track_quat('Y', 'Z').to_matrix())
    return c


def egg(x, R, c, M, s, cracked=False):
    f = x.sub(M, c)
    lathe(f, B, (0, 0, 0), [(0.0, 0.0), (0.15 * s, 0.3 * s), (0.45 * s, 0.4 * s), (0.8 * s, 0.34 * s), (1.05 * s, 0.18 * s), (1.15 * s, 0.0)], n=10)
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.3; y = (0.35 + 0.25 * (i % 2)) * s; r = 0.39 * s
        puff(f, GL if R.at(2) else B3, (r * math.cos(a), y, r * math.sin(a)), 0.08 * s, ry=0.04 * s, n=6,
             M=Vector((math.cos(a), 0, math.sin(a))).to_track_quat('Y', 'Z').to_matrix())
    if cracked:
        for i in range(6):
            a = 2 * math.pi * i / 6
            f.shard(B, (0.3 * s * math.cos(a), 0.75 * s, 0.3 * s * math.sin(a)), (0.34 * s * math.cos(a), 1.02 * s, 0.34 * s * math.sin(a)), 0.07 * s, n=3, tip=0.6)
        eyeball(f, (0, 0.82 * s, 0.05 * s), 0.2 * s, look=(0, 0.4, 1))
    return f


def legs(x, R):                                   # POT: crashed meteor rock pot, glowing craters, cyan slime
    prof = [(0.0, 0.92, B), (0.3, 1.12, B), (1.0, 1.26, B), (1.8, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=10, rim_h=0.24, rim_out=0.1, band=0.6, clumps=B3)
    rnd = random.Random(9)
    for f in x.around(5, -84, 84):                                           # rock facets + craters
        y = rnd.uniform(0.6, 1.9)
        f.b(B2 if rnd.random() < 0.5 else B, 1.1, 1.28 + 0.02 * rnd.random(), y - 0.3, y + 0.3, -0.22, 0.22)
        f.cyl(DK, (1.31, y + 0.0, 0.0), 0.0, 0.0, n=3) if False else None
        g = f.sub(Rz(D(-90)), (1.31, y, 0.0))
        g.ring(B2, (0, 0.0, 0), 0.08, 0.17, 0.08, n=8)
        g.cyl(GL if R.at(2) else B3, (0, -0.02, 0), 0.09, 0.05, n=8)
    for f, L in zip(x.around(4, -70, 70), (0.6, 0.35, 0.8, 0.5)):           # cyan slime over the rim
        f.st(B3, (1.36, 2.8, 0), (1.36, 2.8 - L, 0), 0.18, 0.08, up=(1, 0, 0))
        puff(f, B3, (1.38, 2.76 - L, 0), 0.1, n=6)
    for (px, pz) in ((0.55, 0.5), (0.8, -0.35)):
        x.shard(B3, (px, SOIL_Y - 0.05, pz), (px + 0.08, SOIL_Y + 0.3, pz), 0.08, n=4, tip=0.5)


def torso(x, R):                                  # STEM: magenta stalk wound by a teal tentacle, eye bud
    pts = [(0, 2.5, 0), (0.06, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B2), n=8, collar=B2)
    q = []
    for i in range(24):
        t = i / 23; a = t * 2 * math.pi * 1.4 + 0.5; r = 0.4 - 0.06 * t
        q.append((r * math.cos(a), 2.8 + 2.9 * t, r * math.sin(a)))
    x.chain(B3, q, 0.09, 0.06, step=0.12)
    for (a, y) in ((0.9, 3.3), (2.9, 4.0), (4.9, 4.7)):
        x.shard(B4, (0.33 * math.cos(a), y, 0.33 * math.sin(a)), (0.6 * math.cos(a), y + 0.18, 0.6 * math.sin(a)), 0.07, n=4, tip=0.5)
    puff(x, B2, (0.0, 4.4, 0.36), 0.2, n=8)
    eyeball(x, (0.0, 4.4, 0.44), 0.17)


def head(x, R):                                   # BLOOM: gaping alien maw with eyestalks and invader feelers
    neck(x, R, B)
    x.cyl(B, (0, 6.38, -0.25), 0.4, 0.3, n=8)
    maw(x, R, (0, 6.95, -0.6), 1.12)
    for (p, r) in (((-0.5, 7.95, -0.05), 0.2), ((0.5, 7.95, -0.05), 0.2), ((0.0, 8.02, -0.32), 0.17)):
        x.tube(B, [(p[0] * 0.5, 7.45, p[2] - 0.15), (p[0] * 0.85, 7.7, p[2] - 0.1), (p[0], p[1] - r * 0.8, p[2])], 0.07, 0.055, seg=4)
        eyeball(x, p, r)
    for sd in (1, -1):                                                       # invader feelers (hooked claws)
        tentacle(x, [(0.75 * sd, 7.1, -0.35), (1.3 * sd, 7.35, -0.3), (1.75 * sd, 7.3, -0.15), (1.85 * sd, 7.05, 0.05)], 0.12, 0.05, k=B, sk=B3, n=8)
        x.shard(B4, (1.84 * sd, 7.08, 0.04), (1.72 * sd, 7.02, 0.25), 0.05, n=4, tip=0.6)
        x.shard(B3, (0.6 * sd, 7.55, -0.65), (0.95 * sd, 8.0, -0.85), 0.09, n=4, tip=0.5)
    if R.at(2): motes(x, (0, 7.3, 0), 1.85, 18, (GL, B3, AC), seed=81, size=0.07, yr=0.75, shard=True)


def arms(x, R):                                   # LEAVES: curling teal tentacle + frilled alien leaf
    to = petiole(x, R, B, to=(0.6, 5.5, 0.0))
    c = tentacle(x, [to, (1.3, 5.7, 0.1), (2.1, 5.45, 0.2), (2.65, 4.9, 0.25), (2.7, 4.35, 0.2), (2.45, 4.15, 0.2), (2.3, 4.35, 0.2)], 0.17, 0.05, n=16)
    f = vleaf(x, B2, D(30), (0.5, 5.4, -0.05), 1.55, 0.75, rise=0.35, droop=0.8, th=0.08, n=6, r0=0.0, rib=B4 if not R.at(2) else GL, roll=D(-10))
    for i in range(5):
        t = (i + 0.5) / 5; y = 0.35 * t - 0.8 * t * t; w = 0.75 / 2 * math.sin(math.pi * (0.12 + 0.85 * t))
        for sd in (1, -1):
            f.shard(B2, (1.55 * t, y, sd * w * 0.9), (1.55 * t + 0.1, y, sd * (w + 0.16)), 0.04, n=3, tip=0.6)
    if R.at(2): motes(x, (2.0, 5.3, 0.15), 0.7, 7, (GL, B4), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging alien eggs, one cracked with an eye
    to = twig(x, R, B2, to=(1.25, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.7, 0.05), (2.45, 6.5, 0.05)], 0.07, 0.05)
    for (p, s, cr) in (((1.25, 6.55, 0.0), 0.95, False), ((1.9, 6.7, 0.05), 0.85, True), ((2.45, 6.5, 0.05), 0.9, False)):
        bot = hang(x, B2, p, 0.12, 0.05)
        if cr:
            egg(x, R, (bot[0], bot[1] - 1.12 * s, bot[2]), None, s, cracked=True)
        else:
            egg(x, R, bot, Rz(D(180)), s)
            x.st(B3, (bot[0], bot[1] - 1.1 * s, bot[2]), (bot[0], bot[1] - 1.1 * s - 0.2, bot[2]), 0.06, 0.06)
    if R.at(2): motes(x, (1.85, 5.4, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: spiny frill membrane fan
    frond_mount(x, R, B2)
    cx, cy, z = 0.0, 4.85, -1.3
    n = 9; tips = []
    for i in range(n):
        a = D(34 + 112 * i / (n - 1)); L = 1.75 if i % 2 == 0 else 1.45
        if i in (0, n - 1): L = 1.2
        tips.append((cx + L * math.cos(a), cy + L * math.sin(a)))
    for i in range(n - 1):                                                   # membrane panels between spines
        (x0, y0), (x1, y1) = tips[i], tips[i + 1]
        m = ((x0 + x1) / 2 * 0.86, (y0 - cy + y1 - cy) / 2 * 0.86 + cy)
        x.hull(B if i % 2 else B2, [(cx, cy, z + dz) for dz in (-0.04, 0.04)] + [(px, py, z + dz + 0.01 * (i % 2)) for (px, py) in ((x0 * 0.92, (y0 - cy) * 0.92 + cy), m, (x1 * 0.92, (y1 - cy) * 0.92 + cy)) for dz in (-0.04, 0.04)])
    for i, (tx, ty) in enumerate(tips):                                      # spines
        x.shard(B4 if i % 2 == 0 else B3, (cx, cy, z - 0.08), (tx, ty, z - 0.08), 0.07, n=4, tip=0.25)
        if R.at(2) and i % 2 == 0: puff(x, GL, (tx * 0.6, (ty - cy) * 0.6 + cy, z - 0.14), 0.07, n=6)
    eyeball(x, (0, cy, z + 0.1), 0.26, look=(0, -0.2, -1)) if False else puff(x, B3, (0, cy, z + 0.06), 0.24, n=8)
    if R.at(2): motes(x, (0, 6.1, -1.4), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.6, shard=True)


def wings(x, R):                                  # VINES: tentacle vines ending in mini maws
    s = vine_root(x, R, B)
    for (pts, end, M) in (([s, (1.4, 6.6, -1.2), (2.3, 7.1, -1.4)], (2.85, 7.0, -1.5), Ry(D(70))),
                          ([s, (1.3, 5.3, -1.3), (2.1, 4.65, -1.5)], (2.6, 4.45, -1.55), Ry(D(80)) @ Rx(D(20)))):
        P = list(pts) + [end]
        tentacle(x, P, 0.11, 0.07, k=B, sk=B3, n=10)
        maw(x, R, end, 0.42, M=M, gape=26, skin=B, throat=B2, fang=B4, spot=B3, nteeth=5, glow=True)
    if R.at(2): motes(x, (2.2, 6.0, -1.4), 0.8, 9, (GL, B3, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: alien egg seed with an eye, spinning claw ring
    seed_base(x, R, DK)
    egg(x, R, (0, -0.6, 0), None, 1.25, cracked=True)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    torus(x, 'Ring1', (0, 0, 0), 1.18, 0.08, M=Rx(D(90)), n=18, m=6)
    for i in range(8):
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0)); tng = Vector((-d.y, d.x, 0))
        x.shard('Ring1', tuple(d * 1.18), tuple(d * 1.42 + tng * 0.12), 0.07, n=4, tip=0.5)
        puff(x, 'Ring2', tuple(d.lerp(Vector((math.cos(a + 0.39), math.sin(a + 0.39), 0)), 0.5) * 1.18 + Vector((0, 0, 0.07))), 0.07, n=6)
