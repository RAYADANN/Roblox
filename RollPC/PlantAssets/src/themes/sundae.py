# SUNDAE - Kernel components (rank 12, T2), seed Root (T2 via THEME['tierup']).
# Idea: ice-cream cone flowers with scoop blooms. Plant first: a leafy mint-green plant whose flowers are built like
# ice-cream cones - green sepals hold a waffle-cone receptacle (lattice strips), a frilly ring of pink petals, a round
# strawberry scoop bloom with drips, sprinkles (Glow at T2) and a cherry. Pot = waffle bowl with chocolate drip rim,
# stem = mint stalk with leaf pairs and a pink syrup drip, bloom = BIG cone flower with scoop, frill, drips and cherry,
# leaves = serrated mint leaves + a wafer-stick bud, fruits = two mini cone flowers (strawberry + chocolate),
# frond = fan of mint leaves with wafer rolls and cherries, vines = syrup tendrils with cherries and a mini cone.
# Seed = mini cone + scoop + cherry with a spinning sprinkle ring (Ring1 pink / Ring2 mint).
import math
from mathutils import Vector
from pbase import *

PINK, PINK2, CHOC, WAF, WAF2, MINT, LEAF, CHERRY = (1.0, 0.52, 0.70), (1.0, 0.72, 0.84), (0.46, 0.24, 0.12), (0.92, 0.64, 0.32), (0.72, 0.44, 0.18), (0.50, 0.88, 0.66), (0.22, 0.60, 0.32), (0.88, 0.08, 0.16)
THEME = {
    'name': 'sundae', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': MINT, 'Body3': PINK, 'Body4': WAF, 'Dark': CHERRY, 'Ring1': PINK, 'Ring2': MINT},
    'slot_colors': {
        'legs': {'Body': WAF, 'Body2': WAF2, 'Body3': CHOC, 'Body4': PINK, 'Dark': (0.30, 0.15, 0.08)},
        'torso': {'Body': LEAF, 'Body2': MINT, 'Body3': PINK, 'Body4': WAF},
        'head': {'Body': WAF, 'Body2': WAF2, 'Body3': PINK, 'Body4': PINK2},
        'arms': {'Body': MINT, 'Body2': LEAF, 'Body3': WAF, 'Body4': PINK},
        'shoulders': {'Body': WAF, 'Body2': WAF2, 'Body3': PINK, 'Body4': CHOC},
        'reactor': {'Body': MINT, 'Body2': LEAF, 'Body3': WAF, 'Body4': PINK},
        'wings': {'Body': LEAF, 'Body2': PINK, 'Body3': WAF, 'Body4': MINT},
        'core': {'Body': WAF, 'Body2': WAF2, 'Body3': PINK, 'Body4': PINK2},
    },
}


def cone(x, R, c, h, r, k=B, k2=B2, M=None, lat=4):
    # waffle-cone receptacle: tip at c, opening r at height h (local +Y); crossing lattice strips + rim
    f = lathe(x, k, c, [(0.0, 0.03), (h * 0.5, r * 0.52), (h, r)], n=8, M=M)
    for i in range(lat):
        for sg in (-1, 1):
            q = []
            for j in range(4):
                t = 0.12 + 0.86 * j / 3; a = 2 * math.pi * i / lat + sg * t * 1.6
                q.append((r * t * 1.04 * math.cos(a), h * t, r * t * 1.04 * math.sin(a)))
            for p0, p1 in zip(q[:-1], q[1:]): f.st(k2, p0, p1, 0.06 * r / 0.6, 0.05 + 0.006 * (sg > 0), up=(0, 1, 0))
    f.ring(k2, (0, h, 0), r * 0.9, r * 1.08, 0.12 * h / 1.0 + 0.03, n=8)
    return f


def scoop(x, R, c, r, k=B3, drip=None, M=None, sprinkles=10):
    # round ice-cream scoop bloom with a ruffled base, drips and (glowing) sprinkles
    f = x.sub(M, c)
    puff(f, k, (0, 0, 0), r, ry=0.78 * r, n=10 if r > 0.5 else 8)
    nl = 10 if r > 0.5 else 7
    lathe(f, k, (0, -0.6 * r, 0), [(0.0, 0.85 * r), (0.12 * r, 1.04 * r), (0.26 * r, 0.9 * r)], n=nl, lobes=nl, dent=0.12)
    nd = 7 if r > 0.5 else 5
    for i in range(nd):                                                              # drips
        a = 2 * math.pi * i / nd + 0.2; L = (0.16 + 0.12 * ((i * 3) % 4) / 3) * r
        puff(f, drip or k, (0.98 * r * math.cos(a), -0.55 * r - L * 0.6, 0.98 * r * math.sin(a)), 0.13 * r, ry=L, n=6)
    if sprinkles:
        rnd = (0.3, 1.4, 2.5, 3.6, 4.7, 5.8, 0.9, 2.0, 3.1, 4.2)
        for i, a in enumerate(rnd[:sprinkles]):
            e = 0.25 + 0.5 * ((i * 7) % 5) / 5; d = Vector((math.cos(a) * math.cos(e), math.sin(e) * 0.78, math.sin(a) * math.cos(e)))
            p = d * r * 1.0; t = d.cross(Vector((0, 1, 0)) if i % 2 else Vector((1, 0, 0))).normalized() * 0.09 * r
            f.st(GL if R.at(2) else (B4 if i % 2 else DK), tuple(p - t), tuple(p + t), 0.05 * r / 0.6 + 0.01, 0.05 * r / 0.6 + 0.01)
    return f


def cherry(x, c, r, k=DK, st=B):
    x.ball(k, c, r, n=8)
    x.tube(st, [(c[0], c[1] + r * 0.8, c[2]), (c[0] + 0.05, c[1] + r * 1.2, c[2]), (c[0] + 0.16, c[1] + r * 1.45, c[2] - 0.03)], 0.03, 0.025)


def cone_flower(x, R, c, s, cone_k=B, lat_k=B2, sc=B3, frill=B4, M=None, cher=True, sepal=None, big=1.0):
    f = x.sub(M, c)
    if sepal: petal_ring(f, (0, 0.05, 0), None, 5, 0.05, 0.35 * s, 0.18 * s, kinds=(sepal,), th=0.06, cup=0.15 * s, seg=2)
    cone(f, R, (0, 0, 0), 0.85 * s, 0.62 * s, k=cone_k, k2=lat_k, lat=4 if s > 0.5 else 3)
    petal_ring(f, (0, 0.85 * s, 0), None, 9 if s > 0.5 else 7, 0.5 * s, 0.5 * s, 0.34 * s, kinds=(frill, sc), th=0.07, cup=0.2 * s, seg=2 if s > 0.5 else 1, rot=0.2, tip=0.45)
    r = 0.66 * s * big; cy = 0.85 * s + 0.56 * r
    scoop(f, R, (0, cy, 0), r, k=sc, sprinkles=10 if s > 0.7 else 5)
    if cher: cherry(f, (0.06 * s, cy + 0.78 * r + 0.06 * s, 0.05 * s), 0.13 * s / 0.9 + 0.02, st=lat_k)
    return f


def mint_leaf(x, k, base, M, L, W, rib=None, tipk=None):
    f = vleaf(x, k, 0, base, L, W, rise=0.15, droop=0.3, th=0.09, n=6, r0=0.0, rib=rib, M=M, tipk=tipk)
    for i in range(1, 5):                                                            # serrations
        t = i / 6 + 0.04; w = W / 2 * max(0.18, math.sin(math.pi * (0.12 + 0.85 * t))); y = 0.15 * t - 0.3 * t * t
        for sg in (-1, 1): f.b(k, L * t - 0.04, L * t + 0.06, y - 0.035, y + 0.035, sg * w, sg * (w + 0.07)) if sg > 0 else \
            f.b(k, L * t - 0.04, L * t + 0.06, y - 0.035, y + 0.035, -(w + 0.07), -w)
    return f


def legs(x, R):                                   # POT: waffle bowl with chocolate drip rim
    prof = [(0.0, 0.8, B), (0.25, 1.0, B), (1.4, 1.22, B), (2.56, 1.38, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.3, rim_out=0.1, band=0.6, clumps=B4)
    for i, f in enumerate(x.around(6, -84, 84)):                                     # waffle lattice
        f.st(B2, (1.06, 0.45, -0.28), (1.32, 2.1, 0.28), 0.07, 0.06, up=(1, 0, 0))
        f.st(B2, (1.06, 0.45, 0.28), (1.33, 2.1, -0.28), 0.075, 0.065, up=(1, 0, 0))
    for i, f in enumerate(x.around(7, -84, 84)):                                     # chocolate drips
        L = 0.25 + 0.2 * ((i * 3) % 3) / 2
        puff(f, B3, (1.38, 2.5 - L * 0.5, 0), 0.09, ry=L * 0.55, n=6)
    for (p, k) in (((0.5, SOIL_Y + 0.04, 0.4), B4), ((0.8, SOIL_Y + 0.04, -0.2), GL if R.at(2) else B4), ((0.35, SOIL_Y + 0.04, -0.7), B2)):
        x.st(k, (p[0] - 0.08, p[1], p[2]), (p[0] + 0.08, p[1], p[2] + 0.05), 0.05, 0.05)
    cherry(x, (0.7, SOIL_Y + 0.1, 0.6), 0.12, k=B4, st=B2)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.42, 1.25, 0), (0.035, 0.06, 0.06))


def torso(x, R):                                  # STEM: mint stalk with leaf pairs and a syrup drip
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    for (y, a) in ((3.4, 0.4), (4.5, 2.0)):
        for sg in (0, math.pi):
            aa = a + sg; mint_leaf(x, B2, (0.3 * math.cos(aa), y, 0.3 * math.sin(aa)), Ry(-aa) @ Rz(D(20)), 0.62, 0.36)
    q = [(0.31 * math.cos(1.3 - 0.3 * t), 5.9 - 1.6 * t, 0.31 * math.sin(1.3 - 0.3 * t)) for t in (0.0, 0.3, 0.6, 1.0)]
    x.tube(B3, q, 0.09, 0.07)
    puff(x, B3, q[-1], 0.1, ry=0.14, n=6)
    x.cyl(B3, (0, 5.75, 0), 0.38, 0.18, n=8)


def head(x, R):                                   # BLOOM: big ice-cream cone flower
    neck(x, R, B2)
    petal_ring(x, (0, 6.2, 0), None, 5, 0.1, 0.55, 0.3, kinds=(B2,), th=0.07, cup=0.25, seg=2)    # sepals (waffle-brown)
    cone_flower(x, R, (0, 6.12, 0), 0.88, cone_k=B, lat_k=B2, sc=B3, frill=B4, big=1.32)
    if R.at(2): motes(x, (0, 7.4, 0), 1.7, 8, (GL,), seed=71, size=0.05, yr=0.6)


def arms(x, R):                                   # LEAVES: serrated mint leaves + wafer-stick bud
    to = petiole(x, R, B2, to=(0.95, 5.7, 0.05))
    mint_leaf(x, B, to, Ry(D(-5)) @ Rz(D(-5)) @ Rx(D(40)), 1.85, 1.0, rib=GL if R.at(1) else B2)
    x.tube(B2, [(0.5, 5.45, 0.0), (0.8, 5.05, 0.25), (1.05, 4.75, 0.35)], 0.07, 0.06)
    mint_leaf(x, B, (1.05, 4.75, 0.35), Ry(D(-30)) @ Rz(D(-20)) @ Rx(D(45)), 1.15, 0.64, rib=B2)
    x.tube(B2, [(0.6, 5.5, -0.1), (0.85, 5.75, -0.3), (0.95, 5.85, -0.35)], 0.05, 0.04)
    cone_flower(x, R, (0.95, 5.82, -0.35), 0.36, cone_k=B3, lat_k=B3, sc=B4, frill=B4, cher=False)
    x.st(B3, (1.3, 5.9, -0.3), (1.6, 6.35, -0.35), 0.12, 0.12)                       # wafer stick
    if R.at(2): motes(x, (2.0, 6.1, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: two mini cone flowers (strawberry + chocolate)
    to = twig(x, R, B2, to=(1.35, 5.35, 0.05))
    x.tube(B2, [to, (1.9, 5.15, 0.08), (2.38, 5.0, 0.1)], 0.07, 0.05)
    cone_flower(x, R, (1.35, 5.3, 0.05), 0.62)
    cone_flower(x, R, (2.38, 5.0, 0.1), 0.48, sc=B4, frill=B3, M=Rz(D(-10)))
    vleaf(x, B2, D(30), (1.9, 5.15, 0.08), 0.4, 0.2, rise=0.1, droop=0.25, n=4, r0=0.0, roll=D(20))
    if R.at(2): motes(x, (1.9, 6.0, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of mint leaves, wafer rolls, cherries
    frond_mount(x, R, B2)
    for i, (a, L) in enumerate(((55, 1.4), (75, 1.85), (90, 2.0), (105, 1.85), (125, 1.4))):
        mint_leaf(x, B if i % 2 == 0 else B2, (0, 4.95, -1.05 - 0.06 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, L * 0.5, rib=GL if R.at(1) else B2)
    for sg in (-1, 1):
        x.sub(Rz(D(-sg * 18)), (sg * 0.32, 5.3, -1.25)).cyl(B3, (0, 0.6, 0), 0.11, 1.3, n=8)    # wafer rolls
        x.sub(Rz(D(-sg * 18)), (sg * 0.32, 5.3, -1.25)).cyl(B4, (0, 1.2, 0), 0.12, 0.08, n=8)
    cherry(x, (0.18, 4.55, -1.2), 0.17)
    cherry(x, (-0.2, 4.45, -1.25), 0.15)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: syrup tendrils with cherries and a mini cone
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.2), (2.2, 6.75, -1.45), (2.85, 6.55, -1.55)], 0.09, 0.05)
    x.tube(B2, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.6, 5.0, -1.55)], 0.1, 0.07)         # syrup tendril
    for i, p in enumerate(((1.65, 5.18, -1.4), (2.3, 4.98, -1.52))):
        puff(x, B2, (p[0], p[1] - 0.2, p[2]), 0.08, ry=0.2, n=6)
    for p in ((1.9, 6.6, -1.35), (2.6, 4.95, -1.55)):
        x.st(B, p, (p[0], p[1] - 0.28, p[2]), 0.03, 0.03); cherry(x, (p[0], p[1] - 0.42, p[2]), 0.16)
    mint_leaf(x, B4, (1.4, 6.35, -1.2), Ry(D(-10)) @ Rz(D(25)) @ Rx(D(70)), 0.85, 0.45)
    mint_leaf(x, B4, (2.2, 6.75, -1.45), Ry(D(-100)) @ Rz(D(25)) @ Rx(D(60)), 0.7, 0.38)
    cone_flower(x, R, (2.85, 6.5, -1.55), 0.42, cone_k=B3, lat_k=B3, sc=B2, frill=B4, M=Rz(D(-15)))
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: mini cone + scoop + cherry + sprinkle ring
    seed_base(x, R, DK)
    cone_flower(x, R, (0, -0.9, 0), 0.92)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.28
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(12):                                                              # sprinkles on the ring
        a = 2 * math.pi * i / 12 + 0.1; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        p = d * 1.28; x.st('Ring2' if i % 2 else 'Ring1', tuple(p - sd * 0.1 + d * 0.06), tuple(p + sd * 0.1 - d * 0.06), 0.08, 0.1, up=(0, 0, 1))
