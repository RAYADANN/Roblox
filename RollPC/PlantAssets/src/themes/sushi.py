# SUSHI - Meltdown components (rank 23, T3 top tier), seed Meltdown (T3).
# Idea: SEAWEED PLANT WITH RICE-BALL BLOOMS (plant first: a giant kelp / nori seaweed whose flowers are rice balls).
# Pot = red lacquer sushi bowl with gold seigaiha wave chevrons and chopsticks in the rice-soil; stem = twisting nori
# kelp stalk with glowing roe floats; bloom = big onigiri (rice triangle, nori wrap) in a ring of six nigiri petals
# (salmon slices with white fat stripes) on a nori calyx, two serrated baran leaves, roe crown + halo + orbits (T3);
# leaves = wide wavy kelp blades; fruits = hanging maki-roll buds; frond = baran + nori fan; vines = kelp ribbons
# with roe clusters and a mini nigiri. Seed = onigiri seed with a spinning maki ring.
import math
from mathutils import Vector, Matrix
from pbase import *

RICE, NORI, SALMON, WASABI, LACQ, SEA, GOLD = (0.97, 0.96, 0.92), (0.06, 0.24, 0.22), (1.0, 0.47, 0.30), (0.52, 0.80, 0.20), \
    (0.76, 0.07, 0.10), (0.16, 0.66, 0.60), (1.0, 0.76, 0.22)
THEME = {
    'name': 'sushi',
    'colors': {'Body': RICE, 'Body2': NORI, 'Body3': SALMON, 'Body4': WASABI, 'Dark': (0.05, 0.06, 0.07),
               'Ring1': RICE, 'Ring2': NORI},
    'slot_colors': {
        'legs': {'Body': LACQ, 'Body2': GOLD, 'Body3': RICE, 'Body4': SALMON},
        'torso': {'Body': NORI, 'Body2': SEA, 'Body3': SALMON, 'Body4': RICE},
        'arms': {'Body': SEA, 'Body2': NORI, 'Body3': SALMON, 'Body4': RICE},
        'reactor': {'Body': WASABI, 'Body2': NORI, 'Body3': SALMON, 'Body4': RICE},
        'wings': {'Body': SEA, 'Body2': NORI, 'Body3': SALMON, 'Body4': RICE},
    },
}


def onigiri(x, c, M, w, h, th, k=B, nori=B2, rc=0.18):
    """rice triangle in frame (M, c): base centre at local origin, apex up +Y, faces +-Z; nori wrap on the bottom"""
    f = x.sub(M, c); pts = []
    for (px, py) in ((-w / 2 + rc, rc), (w / 2 - rc, rc), (0, h - rc)):
        for i in range(8):
            a = 2 * math.pi * i / 8
            for z in (-th / 2, th / 2): pts.append((px + rc * math.cos(a), py + rc * math.sin(a), z * (0.8 if i in (2, 6) else 1)))
    f.hull(k, pts)
    f.b(nori, -w * 0.3, w * 0.3, -0.02, h * 0.38, -th / 2 - 0.035, th / 2 + 0.035)
    return f


def nigiri(f, k_rice=B, k_top=B3, k_fat=B4, L=0.8, glow=None):
    """nigiri along local +X from 0 to L: rice pillow + draped fish slice with fat stripes (+ glowing roe)"""
    f.ball(k_rice, (L * 0.5, 0.0, 0), (L * 0.46, 0.15, L * 0.26), n=6)
    f.taper(k_top, (L * 0.02, 0.12, 0), (L * 1.02, 0.08, 0), L * 0.62, L * 0.5, up=(0, 1, 0), t0=0.09, t1=0.07)
    for i in range(3):
        u = L * (0.25 + 0.25 * i)
        f.st(k_fat, (u - 0.05, 0.175, -L * 0.24), (u + 0.05, 0.175, L * 0.24), 0.045, 0.03, up=(0, 1, 0))
    if glow: f.ball(glow, (L * 0.5, 0.24, 0), 0.07, n=5)


def kelp(x, k, pts, w0, w1, n=12, edge=None, ph=0.0, up0=(0, 0, 1)):
    """wavy kelp ribbon along a curve: flat slats twisting a little, width w0 -> w1"""
    c = crv(pts, n)
    for i in range(n):
        a, b = c[i], c[i + 1]; tw = math.sin(i * 0.8 + ph) * 0.45; t = i / n; w = w0 + (w1 - w0) * t
        up = (math.sin(tw) * 0.6 + up0[0], math.cos(tw) * 0.3 + up0[1], up0[2])
        x.st(k if (edge is None or i % 3) else edge, tuple(a), tuple(b + (b - a) * 0.12), w * (1 + 0.15 * math.sin(i * 1.7 + ph)), 0.06, up=up)
    return c


def maki(x, c, M, r, L, rice=B, nori=B2, fill=B3, fill2=B4, glow=None):
    """maki roll along local +Y: nori skin, rice ring end, salmon + cucumber centre"""
    f = x.sub(M, c)
    f.cyl(nori, (0, 0, 0), r, L, n=10)
    f.cyl(rice, (0, L / 2 + 0.02, 0), r * 0.9, 0.04, n=10)
    f.cyl(fill, (0.0, L / 2 + 0.045, r * 0.18), r * 0.34, 0.03, n=6)
    f.cyl(glow or fill2, (r * 0.2, L / 2 + 0.045, -r * 0.2), r * 0.2, 0.03, n=6)


def legs(x, R):                                   # POT: red lacquer bowl + gold wave chevrons + chopsticks
    prof = [(0.0, 0.8, B), (0.25, 0.86, B), (0.45, 1.05, B), (1.4, 1.26, B), (2.56, 1.36, B)]
    x.hcyl(DK, 0.0, 0.25, 0.84, 0.84, 12)
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.22, rim_out=0.08, band=0.62, clumps=B3)
    for f in x.around(6, -84, 84):                                            # seigaiha waves: stacked gold arcs
        for j, y in enumerate((1.25, 1.75)):
            for s_ in (-1, 1):
                f.st(B2, (1.2 + 0.03 * j, y, 0.0), (1.2 + 0.03 * j, y - 0.17, 0.2 * s_), 0.06, 0.05, up=(1, 0, 0))
    x.hcyl(B3, SOIL_Y - 0.02, SOIL_Y + 0.07, 1.12, 1.0, 12)                    # rice heap
    f = x.sub(Ry(D(-30)), (0.62, SOIL_Y + 0.1, 0.35))                         # a nigiri + wasabi dab on the rice
    f.ball(B3, (0.0, 0.0, 0), (0.28, 0.1, 0.16), n=6)
    f.taper(B4, (-0.3, 0.08, 0), (0.3, 0.06, 0), 0.36, 0.3, up=(0, 1, 0), t0=0.07, t1=0.06)
    x.ball(GL if R.at(2) else B4, (0.75, SOIL_Y + 0.12, -0.45), (0.14, 0.1, 0.14), n=6)


def torso(x, R):                                  # STEM: twisting nori kelp stalk with roe floats
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.02), (-0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B), n=8, collar=B4)
    for j in range(2):                                                         # two kelp ribbons spiralling up
        q = []
        for i in range(9):
            t = i / 8; a = t * 2 * math.pi * 1.1 + j * math.pi
            q.append((0.44 * math.cos(a), 2.7 + 3.0 * t, 0.44 * math.sin(a)))
        kelp(x, B2, q, 0.32, 0.2, n=14, ph=j)
    for i, y in enumerate((3.2, 4.2, 5.2)):
        a = D(40 + 140 * i); p = (0.62 * math.cos(a), y, 0.62 * math.sin(a))
        x.st(B, (0.3 * math.cos(a), y - 0.1, 0.3 * math.sin(a)), p, 0.06, 0.06)
        puff(x, GL if R.at(2) else B3, p, 0.14, n=6)


def head(x, R):                                   # BLOOM: onigiri in a ring of nigiri petals
    neck(x, R, B2)
    petal_ring(x, (0, 6.32, 0), None, 6, 0.2, 0.62, 0.42, kinds=(B2,), th=0.06, cup=0.25, rot=D(30), seg=2, tip=0.3)  # nori calyx
    for i in range(6):
        a = D(90 + 60 * i)
        f = x.sub(Ry(-a) @ Rz(D(28)), (0.3 * math.cos(a), 6.5, 0.3 * math.sin(a)))
        nigiri(f, B, B3 if i % 2 == 0 else B4, B, L=1.0, glow=GL if R.at(2) else None)
    for sd in (1, -1):                                                         # serrated baran leaves behind
        a = Vector((0.2 * sd, 6.5, -0.45)); b = Vector((1.5 * sd, 8.05, -0.75))
        x.blade(B4, tuple(a), tuple(b), 0.5, th=0.06, up=(0.4 * sd, -0.2, 1), mid=0.45, base=0.3)
        for t in (0.3, 0.5, 0.7):
            p = a.lerp(b, t) + Vector((0.2 * sd, -0.12, 0.0))
            x.shard(B4, tuple(p - Vector((0.1 * sd, -0.08, 0))), tuple(p + Vector((0.08 * sd, -0.05, 0))), 0.05, n=4, tip=0.4)
    onigiri(x, (0, 6.55, 0.05), None, 1.55, 1.38, 0.6, rc=0.22)
    x.ball(B4, (0.0, 7.45, 0.34), (0.15, 0.14, 0.05), n=6)                     # wasabi dab on the front
    for i in range(5):                                                         # roe crown on the apex
        a = 2 * math.pi * i / 5
        x.ball(GL if R.at(1) else B3, (0.14 * math.cos(a), 7.95, 0.05 + 0.14 * math.sin(a)), 0.09, n=5)
    if R.at(3):
        torus(x, GL, (0, 8.08, 0.05), 0.42, 0.045, n=14, m=4)
        orbit(x, (0, 7.3, 0), 1.9, 12, M=Rx(D(12)), kinds=(GL, B3, AC, B), size=0.085, shard=True)
        orbit(x, (0, 7.75, 0), 1.2, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: wide wavy kelp blades
    petiole(x, R, B2, to=(0.7, 5.45, 0.05))
    s = (0.7, 5.45, 0.05)
    kelp(x, B, [s, (1.5, 5.9, 0.3), (2.3, 5.9, 0.45), (3.0, 5.5, 0.5)], 0.5, 0.26, n=10, edge=B2, ph=0.3, up0=(0, 0.5, 1))
    kelp(x, B, [s, (1.4, 5.0, 0.35), (2.1, 4.3, 0.5), (2.7, 3.6, 0.55)], 0.46, 0.24, n=10, edge=B2, ph=1.4, up0=(0, 0.5, 1))
    if R.at(2):
        for p in ((2.2, 5.95, 0.52), (2.0, 4.4, 0.6)): puff(x, GL, p, 0.08, n=6)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging maki-roll buds
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r, L) in (((1.3, 6.55, 0.0), 0.34, 0.5), ((2.45, 6.6, 0.05), 0.28, 0.42)):
        b = hang(x, B2, p, 0.18, 0.05)
        maki(x, (b[0], b[1] - r - 0.02, b[2] + 0.02), Rx(D(80)), r, L, glow=GL if R.at(2) else None)
    b = hang(x, B2, (1.9, 6.7, 0.05), 0.45, 0.04)
    maki(x, (b[0], b[1] - 0.2, b[2] + 0.02), Rx(D(80)) @ Rz(D(15)), 0.18, 0.3, glow=GL if R.at(2) else None)
    x.ball(B3, (1.9, 6.82, 0.06), 0.1, n=5)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: baran leaf + nori sheet fan
    frond_mount(x, R, B2)
    p0 = Vector((0, 4.55, -1.15))
    for i, a in enumerate((62, 76, 90, 104, 118)):
        L = 2.3 - abs(i - 2) * 0.2; d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); z = -0.07 * (i % 2)
        a0 = p0 + Vector((0, 0, z))
        if i % 2 == 0:
            x.blade(B, tuple(a0), tuple(a0 + d * L), 0.62, th=0.07, up=(0, 0, 1), mid=0.45, base=0.3)
            x.st(B2, tuple(a0 + d * 0.2 + Vector((0, 0, 0.03))), tuple(a0 + d * L * 0.8 + Vector((0, 0, 0.03))), 0.05, 0.1, up=(0, 0, 1))
        else:
            x.st(B2, tuple(a0 + d * 0.1), tuple(a0 + d * L * 0.9), 0.5, 0.06, up=(0, 0, 1))
            x.st(B4, tuple(a0 + d * L * 0.55 - Vector((0, 0, 0.02))), tuple(a0 + d * L * 0.7 - Vector((0, 0, 0.02))), 0.54, 0.08, up=(0, 0, 1))
        if R.at(2): x.ball(GL, tuple(a0 + d * L * 0.92 + Vector((0, 0, 0.06))), 0.07, n=5)
    onigiri(x, (0, 4.35, -1.32), None, 0.7, 0.72, 0.3, k=B4, nori=B2, rc=0.1)
    if R.at(3): orbit(x, (0, 5.7, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: kelp ribbons with roe clusters + mini nigiri
    s = vine_root(x, R, B2)
    c1 = kelp(x, B, [s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.1, 7.2, -1.5)], 0.3, 0.18, n=12, edge=B2, ph=0.5, up0=(0, 0.6, 1))
    c2 = kelp(x, B, [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.2, -1.6)], 0.3, 0.18, n=12, edge=B2, ph=1.9, up0=(0, 0.6, 1))
    f = x.sub(Rz(D(10)), tuple(c1[-1] + Vector((0.0, 0.15, 0.0))))
    nigiri(f.sub(None, (-0.4, 0, 0)), B4, B3, B4, L=0.7, glow=GL if R.at(2) else None)
    e = c2[-1]
    for i in range(6):                                                         # roe cluster
        a = 2 * math.pi * i / 6
        x.ball(GL if (R.at(2) and i % 2) else B3, (e[0] + 0.14 * math.cos(a), e[1] - 0.12 + 0.08 * (i % 3), e[2] + 0.14 * math.sin(a)), 0.09, n=5)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: onigiri seed + spinning maki ring
    seed_base(x, R, DK)
    f = onigiri(x, (0, -1.05, 0), None, 1.9, 2.05, 0.9, rc=0.3)
    f.ball(B3, (0, 1.42, 0.44), (0.22, 0.2, 0.06), n=6)
    if R.at(1):
        for i in range(4): f.ball(GL, (-0.3 + 0.2 * i, 0.75 - 0.08 * (i % 2), 0.47), 0.07, n=5)
    for i in range(6):                                                         # Ring1 maki in the XY plane
        a = 2 * math.pi * i / 6 + 0.26; c = (1.2 * math.cos(a), 1.2 * math.sin(a), 0)
        f2 = x.sub(Rx(D(90)), c)
        f2.cyl('Ring2', (0, 0, 0), 0.22, 0.24, n=10)
        f2.cyl('Ring1', (0, 0.13, 0), 0.19, 0.03, n=10)
        f2.cyl('Ring1', (0, -0.13, 0), 0.19, 0.03, n=10)
    torus(x, 'Ring2', (0, 0, 0), 1.2, 0.035, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
