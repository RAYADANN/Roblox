# CLAP - Core Dump components (rank 24, T3 top tier), seed Core Dump (T3).
# Idea: CLAPPING-LEAF APPLAUSE PLANT (plant first: a palmate plant whose two big lobed bloom petals are shaped like
# palms and clap together). Pot = royal-blue pot with a white rim, gold star band and confetti on the soil; stem = mint
# stalk with yellow rings and confetti buds; bloom = two orange palm petals (4 finger lobes + thumb, yellow creases) in a
# V meeting at the fingertips over a blue calyx, yellow comic impact burst between them, white clap lines, halo +
# confetti orbits (T3); leaves = waving palmate (hand) leaves; fruits = hanging castanet pods; frond = confetti
# streamer burst; vines = curly streamers with stars. Seed = castanet seed with a glowing gap + spinning star ring.
import math
from mathutils import Vector, Matrix
from pbase import *

ORANGE, BLUE, YELLOW, WHITE, MINT, DMINT = (1.0, 0.50, 0.12), (0.22, 0.38, 0.95), (1.0, 0.88, 0.20), (0.99, 0.98, 0.96), \
    (0.32, 0.82, 0.56), (0.10, 0.52, 0.40)
THEME = {
    'name': 'clap',
    'colors': {'Body': ORANGE, 'Body2': BLUE, 'Body3': YELLOW, 'Body4': WHITE, 'Dark': (0.06, 0.06, 0.14),
               'Ring1': YELLOW, 'Ring2': WHITE},
    'slot_colors': {
        'legs': {'Body': BLUE, 'Body2': YELLOW, 'Body3': WHITE, 'Body4': ORANGE},
        'torso': {'Body': MINT, 'Body2': YELLOW, 'Body3': ORANGE, 'Body4': BLUE},
        'arms': {'Body': MINT, 'Body2': YELLOW, 'Body3': ORANGE, 'Body4': DMINT},
        'shoulders': {'Body': BLUE, 'Body2': WHITE, 'Body3': YELLOW, 'Body4': ORANGE},
        'reactor': {'Body': YELLOW, 'Body2': BLUE, 'Body3': WHITE, 'Body4': ORANGE},
        'wings': {'Body': MINT, 'Body2': YELLOW, 'Body3': WHITE, 'Body4': BLUE},
    },
}


def S(a, b, c): return Matrix(((a, 0, 0), (0, b, 0), (0, 0, c)))


def palm(x, base, M, s, k=B, crease=B3, tip=None):
    """palm petal in frame (M, base): grows along +Y, face +Z: oval palm, 4 finger lobes, thumb, creases"""
    f = x.sub(M, base)
    puff(f, k, (0, 0.5 * s, 0), 1.0, ry=1.0, n=10, M=S(0.38 * s, 0.48 * s, 0.09 * s))
    for i, (fx, fl) in enumerate(((-0.27, 0.42), (-0.09, 0.5), (0.09, 0.48), (0.27, 0.38))):
        c = (fx * s, (0.86 + fl / 2) * s, 0)
        puff(f, k, c, 1.0, ry=1.0, n=8, M=Rz(D(-fx * 25)) @ S(0.085 * s, fl / 2 * s + 0.05, 0.075 * s))
    puff(f, k, (0.42 * s, 0.5 * s, 0.0), 1.0, ry=1.0, n=8, M=Rz(D(-50)) @ S(0.09 * s, 0.24 * s, 0.07 * s))
    for (a, b) in (((-0.25, 0.62), (0.22, 0.78)), ((-0.22, 0.42), (0.18, 0.5))):
        f.st(crease, (a[0] * s, a[1] * s, 0.085 * s), (b[0] * s, b[1] * s, 0.085 * s), 0.045, 0.03, up=(0, 0, 1))
    return f


def castanet(x, c, r, M=None, k=B, k2=B2, gap=None):
    """two shell halves with a gap (castanet pod) in frame (M, c), hinge string on top"""
    f = x.sub(M, c)
    puff(f, k, (0, 0.09 * r / 0.3, 0), r, ry=r * 0.35, n=10)
    puff(f, k2, (0, -0.09 * r / 0.3, 0), r, ry=r * 0.35, n=10)
    f.cyl(gap or DK, (0, 0, 0), r * 0.7, 0.04, n=8)
    f.st(B3, (0, 0.18 * r / 0.3, r * 0.85), (0, 0.18 * r / 0.3, -r * 0.85), 0.05, 0.05)


def legs(x, R):                                   # POT: royal-blue pot, star band, confetti on the soil
    prof = [(0.0, 0.95, B), (0.3, 1.08, B), (1.6, 1.24, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.28, rim_out=0.12, band=0.42, clumps=B2)
    x.hring(B2, 1.55, 1.68, 1.2, 1.3, 12, ro1=1.3)
    x.hring(B2, 2.12, 2.25, 1.27, 1.335, 12, ro1=1.335)
    for f in x.around(5, -84, 84):
        f.star(B4, (1.31, 1.9, 0), 0.17, th=0.08, M=Ry(D(90)))
    for i, (px, pz) in enumerate(((0.5, 0.45), (0.8, -0.3), (0.35, -0.7), (0.95, 0.4), (0.6, 0.05))):
        x.sub(Ry(D(37 * i)), (px, SOIL_Y + 0.04, pz)).b((B2, B3, B4)[i % 3], -0.08, 0.08, 0, 0.03, -0.05, 0.05)


def torso(x, R):                                  # STEM: mint stalk, yellow rings, confetti buds
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B), n=8, collar=B4)
    for y in (3.3, 4.3, 5.3): x.ring(B2, (0, y, 0), 0.32, 0.42, 0.12, n=8)
    for i, y in enumerate((3.8, 4.8)):
        a = D(70 + 160 * i); p = (0.6 * math.cos(a), y + 0.15, 0.6 * math.sin(a))
        x.st(B, (0.28 * math.cos(a), y - 0.1, 0.28 * math.sin(a)), p, 0.06, 0.06)
        x.star(GL if R.at(2) else B3, p, 0.17, th=0.06, M=Ry(-a + D(90)))


def head(x, R):                                   # BLOOM: two palm petals clapping + impact burst
    neck(x, R, B2)
    petal_ring(x, (0, 6.32, 0), None, 6, 0.2, 0.72, 0.4, kinds=(B2,), th=0.07, cup=0.35, rot=D(30), seg=2, tip=0.25, tipk=B3)
    for sd in (1, -1):
        palm(x, (0.42 * sd, 6.38, 0.0), Rz(D(15 * sd)) @ Ry(D(-28 * sd)), 1.3, k=B, crease=B3)
        for j in range(3):                                                    # white clap lines
            a0 = D(-25 + 25 * j); r0 = 1.45 + 0.05 * j
            q = [(sd * (r0 + 0.25 * t) * math.cos(a0 + 0.15 * t), 7.55 + (r0 + 0.25 * t) * math.sin(a0 + 0.15 * t) * 0.6, 0.1) for t in (0, 0.5, 1)]
            x.tube(B4, q, 0.055, 0.04)
    x.star(B3, (0, 7.62, 0.15), 0.48, th=0.08, n=8)                            # impact burst
    x.star(GL if R.at(1) else B4, (0, 7.62, 0.22), 0.27, th=0.08, n=8, M=Rz(D(22.5)))
    if R.at(2):
        for (p, r) in (((0.75, 6.75, 0.5), 0.12), ((-0.75, 6.75, 0.5), 0.12), ((0.0, 7.25, 0.55), 0.1)):
            x.star(GL, p, r, th=0.04, n=4)
    if R.at(3):
        torus(x, GL, (0, 8.1, 0.0), 0.5, 0.045, n=14, m=4)
        orbit(x, (0, 7.3, 0), 1.95, 14, M=Rx(D(12)), kinds=(GL, B3, AC, B4, B2), size=0.085, shard=True)
        orbit(x, (0, 7.75, 0), 1.35, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: waving palmate (hand) leaves
    petiole(x, R, B, to=(0.75, 5.45, 0.05))
    lobed_leaf(x, B, (0.75, 5.45, 0.05), Ry(D(-10)) @ Rz(D(25)) @ Rx(D(60)), 1.25, 1.0, lobes=5, spread=120, th=0.09, rib=B4, seg=5, droop=0.15, tipk=B2)
    x.tube(B, [(0.75, 5.45, 0.05), (1.1, 5.0, 0.15), (1.35, 4.6, 0.2)], 0.06, 0.05)
    lobed_leaf(x, B4, (1.35, 4.6, 0.2), Ry(D(15)) @ Rz(D(-30)) @ Rx(D(60)), 1.0, 0.8, lobes=5, spread=110, th=0.09, rib=B, seg=4, droop=0.2, tipk=B2)
    if R.at(2): x.star(GL, (2.0, 6.25, 0.35), 0.13, th=0.04, n=4)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging castanet pods
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.36), ((2.45, 6.6, 0.05), 0.3)):
        b = hang(x, B2, p, 0.2, 0.04)
        castanet(x, (b[0], b[1] - r * 0.95, b[2]), r, M=Rx(D(75)), gap=GL if R.at(2) else None)
    x.star(B3, (1.9, 6.85, 0.08), 0.13, th=0.05)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: confetti streamer burst
    frond_mount(x, R, B2)
    p0 = Vector((0, 4.55, -1.15))
    for i, a in enumerate((65, 75, 85, 95, 105, 115)):
        L = 2.2 - abs(i - 2.5) * 0.16; d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); z = -0.06 * (i % 2)
        a0 = p0 + Vector((0, 0, z)); kk = (B, B3, B2, B4, B, B3)[i]
        c = [a0 + d * L * t + Vector((-d.y, d.x, 0)) * 0.1 * math.sin(t * 9) for t in [j / 8 for j in range(9)]]
        for j in range(8): x.st(kk, tuple(c[j]), tuple(c[j + 1]), 0.2, 0.05, up=(0, 0, 1))
        x.star(GL if (R.at(2) and i % 2) else B, tuple(c[-1] + Vector((0, 0, 0.04))), 0.16, th=0.06)
    castanet(x, (0, 4.55, -1.32), 0.28, M=Rx(D(90)), k=B4, k2=B2)
    if R.at(3): orbit(x, (0, 5.7, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: curly streamers with stars
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.3, 6.1, -1.3), (1.95, 6.6, -1.6), (2.6, 6.5, -1.85), (3.05, 7.1, -2.0)],
                             [s, (1.25, 5.3, -1.4), (1.9, 4.9, -1.75), (2.5, 5.1, -1.95), (2.95, 4.5, -2.05)])):
        c = crv(pts, 14)
        x.tube(B, [tuple(p) for p in c[:5]], 0.08, 0.06)
        for i in range(4, 14):
            a_, b_ = c[i], c[i + 1]; tw = i * 0.9 + j
            x.st(B2 if j == 0 else B3, tuple(a_), tuple(b_ + (b_ - a_) * 0.12), 0.22, 0.05, up=(0, math.cos(tw), math.sin(tw)))
        x.star(GL if R.at(2) else B2, tuple(c[-1] + Vector((0.08, 0.05, 0))), 0.24, th=0.07)
        lobed_leaf(x, B, tuple(c[3]), Ry(D(-30)) @ Rx(D(70)), 0.6, 0.5, lobes=5, spread=110, th=0.06, seg=3, droop=0.1)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: castanet seed + spinning star ring
    seed_base(x, R, DK)
    f = x.sub(Rx(D(80)), (0, 0.0, 0))
    puff(f, B, (0, 0.28, 0), 0.92, ry=0.36, n=12)
    puff(f, B2, (0, -0.28, 0), 0.92, ry=0.36, n=12)
    f.cyl(GL if R.at(1) else DK, (0, 0, 0), 0.68, 0.08, n=10)
    for sd in (1, -1): f.cyl(B3, (0, 0.62 * sd, 0), 0.28, 0.06, n=8)
    for i in range(6):                                                        # Ring1 stars in the XY plane
        a = 2 * math.pi * i / 6 + 0.3
        x.star('Ring1' if i % 2 else 'Ring2', (1.2 * math.cos(a), 1.2 * math.sin(a), 0), 0.24, th=0.08)
    torus(x, 'Ring1', (0, 0, 0), 1.2, 0.03, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
