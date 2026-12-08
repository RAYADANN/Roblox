# CARROT - Corrupted components (rank 22, T3 top tier), seed Corrupted (T3).
# Idea: GIANT MAGICAL CARROT TOP (plant first: a real carrot - orange taproot + feathery pinnate tops + cream umbel
# flowers - made giant and magical: the root floats point-down above the neck and is the bloom). Pot = cream burlap sack
# pot with stitches, green twine and baby carrots poking out of the soil; stem = bundle of twisted green petioles;
# bloom = giant floating orange carrot with groove rings (glowing at T2+) + feathery top crown, two purple heirloom
# carrots flanking it, glowing root threads to the neck, orbit (T3); leaves = feathery carrot fern leaves; fruits =
# hanging baby carrots (orange + purple); frond = cream carrot-flower umbel fan; vines = fern tendrils with mini
# umbels and a baby carrot. Seed = carrot seed with groove rings + sprout + spinning mini-carrot ring.
import math
from mathutils import Vector
from pbase import *

ORANGE, LEAF, CREAM, PURPLE = (1.0, 0.50, 0.10), (0.36, 0.76, 0.22), (0.98, 0.94, 0.80), (0.52, 0.16, 0.58)
THEME = {
    'name': 'carrot',
    'colors': {'Body': ORANGE, 'Body2': LEAF, 'Body3': CREAM, 'Body4': PURPLE, 'Dark': (0.14, 0.08, 0.05),
               'Ring1': ORANGE, 'Ring2': LEAF},
    'slot_colors': {
        'legs': {'Body': CREAM, 'Body2': LEAF, 'Body3': ORANGE, 'Body4': PURPLE},
        'torso': {'Body': LEAF, 'Body2': ORANGE, 'Body3': CREAM, 'Body4': PURPLE},
        'arms': {'Body': LEAF, 'Body2': ORANGE, 'Body3': CREAM, 'Body4': PURPLE},
        'wings': {'Body': LEAF, 'Body2': ORANGE, 'Body3': CREAM, 'Body4': PURPLE},
        'reactor': {'Body': CREAM, 'Body2': LEAF, 'Body3': ORANGE, 'Body4': PURPLE},
    },
}


def carrot(x, k, c, L, r, M=None, groove=DK, rings=4, n=10):
    """carrot taproot along local +Y of frame (M, c): tip at c, shoulder at +L (radius r); groove rings"""
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(0.0, 0.0), (0.06 * L, r * 0.18), (0.4 * L, r * 0.6), (0.8 * L, r * 0.92), (0.96 * L, r), (L, r * 0.7)], n=n)
    for i in range(rings):
        t = 0.3 + 0.6 * i / max(1, rings - 1); rr = r * (0.18 + 0.82 * min(1, t / 0.9) ** 0.8) + 0.012
        f.ring(groove, (0, t * L, 0), rr - 0.05, rr, 0.035, n=n, rot=0.3 * i)
    return f


def tuft(f, k, c, L, n=3, k2=None):
    for i in range(n):
        a = 2 * math.pi * i / n + 0.4
        f.blade(k2 if (k2 and i % 2) else k, c, (c[0] + 0.35 * L * math.cos(a), c[1] + L, c[2] + 0.35 * L * math.sin(a)), 0.16 * L + 0.04, th=0.05,
                up=(math.cos(a + 1.57), 0, math.sin(a + 1.57)), mid=0.4)


def umbel(x, c, M, R_, n, k=B3, ray=B2, flo=None, R=None):
    """flat-topped carrot umbel: n rays from c to florets (small balls) on a dome; local +Y = facing"""
    f = x.sub(M, c)
    for i in range(n):
        a = 2 * math.pi * i / n + 0.2; e = (R_ * math.cos(a), R_ * 0.35, R_ * math.sin(a))
        f.st(ray, (0, 0, 0), e, 0.035, 0.035)
        f.ball(k, e, 0.11 * R_ / 0.5 * 0.5 + 0.06, n=6)
        f.ball(flo or k, (e[0] * 0.55, e[1] * 1.2 + 0.05, e[2] * 0.55), 0.07, n=5)
    f.ball(GL if (R and R.at(2)) else B4, (0, R_ * 0.42, 0), 0.08, n=6)
    return f


def legs(x, R):                                   # POT: cream burlap sack + stitches + twine + baby carrots
    prof = [(0.0, 1.0, B), (0.3, 1.16, B), (1.5, 1.24, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B, soil=DK, n=12, rim_h=0.3, rim_out=0.12, band=0.4, clumps=B2)
    x.hring(B2, 1.88, 2.02, 1.24, 1.32, 12)
    for f in x.around(6, -84, 84): f.st(DK, (1.2, 0.7, 0), (1.27, 1.7, 0), 0.04, 0.04, up=(1, 0, 0))
    for f in x.around(1, 30, 30): f.st(B2, (1.33, 1.95, 0), (1.42, 1.5, 0.12), 0.07, 0.07)                       # twine bow
    for (px, pz, k, s) in ((0.55, 0.35, B3, 1.0), (0.8, -0.4, B4, 0.85), (0.35, -0.75, B3, 0.75)):
        g = x.sub(None, (px, SOIL_Y - 0.16, pz))
        lathe(g, k, (0, 0, 0), [(0.0, 0.2 * s), (0.18 * s, 0.17 * s), (0.25 * s, 0.0)], n=8)
        tuft(g, B2, (0, 0.2 * s, 0), 0.22 * s)


def torso(x, R):                                  # STEM: twisted bundle of green petioles
    for j in range(3):
        a0 = 2 * math.pi * j / 3
        q = [(0.2 * math.cos(a0 + 2.4 * t), 2.6 + 3.3 * t, 0.2 * math.sin(a0 + 2.4 * t)) for t in [i / 8 for i in range(9)]]
        x.tube((B, B, B2)[j] if j else B, q, 0.17, 0.15)
    stem(x, R, [(0, 2.5, 0), (0, 4.2, 0), (0, 5.95, 0)], 0.2, 0.3, kinds=(B,), n=6, collar=B2, veins=True)
    for (sd, y) in ((1, 3.7), (-1, 4.6), (1, 5.25)):
        palm_frond(x, B, (0.18 * sd, y, 0.05), Ry(D(0 if sd > 0 else 180)) @ Rz(D(35)), 0.55, 0.3, n=3, rise=0.2, droop=0.3, th=0.05, r=0.03)


def head(x, R):                                   # BLOOM: giant floating carrot + feathery crown + heirloom carrots
    neck(x, R, B2)
    carrot(x, B, (0, 6.3, 0.05), 1.22, 0.76, groove=GL if R.at(2) else DK, rings=4, n=12)
    x.cyl(B2, (0, 7.52, 0.05), 0.5, 0.1, n=10)
    for i in range(7):                                                       # feathery crown
        a = 2 * math.pi * i / 7 + 0.3
        palm_frond(x, B2, (0.12 * math.cos(a), 7.52, 0.05 + 0.12 * math.sin(a)), Ry(-a) @ Rz(D(42)), 1.15, 0.36, n=5,
                   rise=0.45, droop=0.75, th=0.05, r=0.045, tipk=B2)
    for sd in (1, -1):                                                       # purple heirloom carrots
        carrot(x, B4, (0.95 * sd, 6.72, -0.05), 0.8, 0.3, M=Rz(D(-28 * sd)), groove=B3, rings=3, n=8)
        f = x.sub(Rz(D(-28 * sd)), (0.95 * sd, 6.72, -0.05)); tuft(f, B2, (0, 0.8, 0), 0.42)
    if R.at(2):                                                              # glowing root threads
        for sd in (1, -1): x.tube(GL, [(0, 6.32, 0.05), (0.18 * sd, 6.25, 0.1), (0.15 * sd, 6.12, 0.2)], 0.025, 0.02)
    if R.at(3):
        orbit(x, (0, 7.25, 0.05), 1.88, 10, M=Rx(D(12)), kinds=(GL, B, AC), size=0.08, shard=True)
        orbit(x, (0, 8.08, 0.05), 0.55, 5, kinds=(GL, AC), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: feathery carrot fern leaf
    petiole(x, R, B, to=(0.7, 5.5, 0.1))
    palm_frond(x, B, (0.7, 5.5, 0.1), Rz(D(18)) @ Rx(D(-25)), 2.2, 0.62, n=7, rise=0.6, droop=1.5, th=0.06, r=0.06, rib=B3)
    palm_frond(x, B, (0.75, 5.55, 0.05), Ry(D(25)) @ Rz(D(30)), 1.3, 0.42, n=5, rise=0.4, droop=0.9, th=0.05, r=0.045)
    if R.at(2): x.tube(GL, [(0.75, 5.62, 0.12), (1.5, 5.95, -0.05), (2.3, 5.7, -0.25)], 0.03, 0.025)
    if R.at(3): motes(x, (2.0, 5.3, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging baby carrots (orange + purple)
    to = twig(x, R, B2, to=(1.3, 6.6, 0.0))
    x.tube(B2, [to, (1.9, 6.78, 0.05), (2.4, 6.6, 0.05)], 0.07, 0.05)
    for (p, L, r, k) in (((1.3, 6.6, 0.0), 1.15, 0.33, B), ((2.4, 6.6, 0.05), 0.95, 0.27, B4)):
        carrot(x, k, (p[0], p[1] - 0.05, p[2]), L, r, M=Rx(D(180)), groove=GL if R.at(2) else DK, rings=3, n=8)
        f = x.sub(None, (p[0], p[1] - 0.05, p[2])); tuft(f, B2, (0, 0.0, 0), 0.3)
    if R.at(3): motes(x, (1.85, 5.4, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: carrot-flower umbel fan (cream lace)
    frond_mount(x, R, B2)
    c = Vector((0, 4.9, -1.2))
    x.tube(B2, [(0, 4.9, -0.95), tuple(c)], 0.08, 0.08)
    for (a, L, s) in ((90, 1.3, 0.55), (58, 1.0, 0.4), (122, 1.0, 0.4)):
        d = Vector((math.cos(D(a)) * 0.75, math.sin(D(a)), -0.25)).normalized(); e = c + d * L
        x.st(B2, tuple(c), tuple(e), 0.06, 0.06)
        umbel(x, tuple(e), Rx(D(-70)), s, 8, k=B, R=R)
    if R.at(3): orbit(x, (0, 5.3, -1.6), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: fern tendrils + mini umbels + baby carrot
    s = vine_root(x, R, B)
    for (pts, top) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.9, 7.0, -1.5)], True),
                       ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.3, -1.6)], False)):
        c = crv(pts, 10)
        x.tube(B, [tuple(p) for p in pts], 0.07, 0.05)
        for i in (3, 6):
            palm_frond(x, B, tuple(c[i]), Ry(D(-60)) @ Rz(D(30)), 0.6, 0.25, n=3, rise=0.2, droop=0.4, th=0.05, r=0.03)
        e = c[-1]
        if top: umbel(x, tuple(e), None, 0.4, 7, R=R)
        else:
            carrot(x, B2, tuple(e - Vector((0, 0.05, 0))), 0.7, 0.22, M=Rx(D(180)), groove=GL if R.at(2) else DK, rings=2, n=8)
            tuft(x.sub(None, tuple(e)), B, (0, 0, 0), 0.25)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: carrot seed + sprout + spinning mini-carrot ring
    seed_base(x, R, DK)
    carrot(x, B, (0, -0.95, 0), 1.85, 0.78, groove=GL if R.at(1) else DK, rings=4, n=12)
    tuft(x, B2, (0, 0.9, 0), 0.6, n=4)
    for i in range(6):                                                       # Ring1 mini carrots in the XY plane
        a = 2 * math.pi * i / 6 + 0.25; d = Vector((math.cos(a), math.sin(a), 0))
        carrot(x, 'Ring1', tuple(d * 1.36), 0.42, 0.11, M=Rz(a + D(90)), groove='Ring2', rings=1, n=6)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
