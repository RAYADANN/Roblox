# FRIES - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: POTATO PLANT (plant first: purple-leaved potato with a giant lilac potato-flower whose yellow anther cone is a
# burst of golden fry sticks). Pot = red-white striped fry-carton pot with fries poking from the soil; stem = sturdy tan
# potato stalk with baby tubers; bloom = big 5-point lilac potato star flower behind a red carton calyx bursting with a
# fan of golden fries (salt grains, glowing tips T2), orbiting salt crystals (T3); leaves = plum compound potato leaf
# (ovate leaflets, gold veins); fruits = hanging mini fry cartons + a potato tuber; frond = sunburst fan of giant fries;
# vines = plum potato vines with small star flowers. Seed = potato with sprouting eyes + spinning carton ring of fries.
import math
from mathutils import Vector, Matrix
from pbase import *

RED, FRY, TAN, CREAM, LILAC, PLUM = (0.88, 0.13, 0.12), (1.0, 0.80, 0.24), (0.80, 0.58, 0.32), (0.99, 0.96, 0.88), \
    (0.82, 0.70, 1.0), (0.40, 0.18, 0.45)
THEME = {
    'name': 'fries',
    'colors': {'Body': RED, 'Body2': FRY, 'Body3': TAN, 'Body4': CREAM, 'Dark': (0.16, 0.08, 0.08),
               'Ring1': RED, 'Ring2': FRY},
    'slot_colors': {
        'head': {'Body': RED, 'Body2': FRY, 'Body3': LILAC, 'Body4': CREAM},
        'arms': {'Body': PLUM, 'Body2': FRY, 'Body3': TAN, 'Body4': LILAC},
        'wings': {'Body': PLUM, 'Body2': FRY, 'Body3': LILAC, 'Body4': CREAM},
        'torso': {'Body': TAN, 'Body2': FRY, 'Body3': PLUM, 'Body4': CREAM},
        'core': {'Body': TAN, 'Body2': FRY, 'Body3': PLUM, 'Body4': CREAM},
    },
}


def fry(x, k, a, b, w=0.13, tipk=None):
    """one fry stick a->b (square stick), crispy tip in tipk"""
    a = Vector(a); b = Vector(b)
    if tipk:
        m = a.lerp(b, 0.85); x.st(k, tuple(a), tuple(m), w, w); x.st(tipk, tuple(m), tuple(b), w * 0.92, w * 0.92)
    else: x.st(k, tuple(a), tuple(b), w, w)


def burst(x, R, c, n, r, L, spread=35, w=0.13, k=B2, tipk=B3, salt=B4, seed=1, glow=True):
    """bundle of fries bursting up/outward from a ring of radius r at c"""
    for i in range(n):
        a = 2 * math.pi * (i + 0.37 * (i % 3)) / n; t = (i % 3) / 2.0
        el = D(90 - spread * (0.35 + 0.65 * ((i * 7) % 5) / 4.0))
        d = Vector((math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el)))
        p = Vector((c[0] + r * math.cos(a) * 0.8, c[1], c[2] + r * math.sin(a) * 0.8)); ll = L * (0.82 + 0.18 * ((i * 3) % 4) / 3)
        fry(x, k, tuple(p), tuple(p + d * ll), w, tipk=(GL if (glow and R.at(2) and i % 3 == 0) else tipk))
        if salt and i % 4 == 1: x.bc(salt, tuple(p + d * ll * 0.55 + Vector((0, 0, w * 0.55))), 0.03)


def star_flower(x, c, M, r0, L, W, k=B3, n=5, rot=0.0, rib=None):
    return petal_ring(x, c, M, n, r0, L, W, kinds=(k,), th=0.1, cup=0.12, rot=rot, seg=3, base=0.55, mid=0.4, tip=0.08, rib=rib)


def legs(x, R):                                   # POT: striped fry carton
    prof = [(0.0, 0.95, B), (0.3, 1.02, B), (1.5, 1.18, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.42, clumps=B3)
    for i, f in enumerate(x.around(5, -80, 80)):                              # white carton stripes
        f.hull(B4, [(1.0 + 0.012, 0.55, dz) for dz in (-0.1, 0.1)] + [(1.33 + 0.012, 2.5, dz) for dz in (-0.13, 0.13)] +
               [(0.96, 0.55, dz) for dz in (-0.1, 0.1)] + [(1.27, 2.5, dz) for dz in (-0.13, 0.13)])
    for (px, pz, a, L) in ((0.55, 0.3, 20, 0.3), (0.75, -0.3, -25, 0.26), (0.35, -0.65, 10, 0.24), (0.85, 0.55, 35, 0.22)):
        q = (px + 0.25 * math.sin(D(a)), SOIL_Y + L, pz); fry(x, B2, (px, SOIL_Y - 0.1, pz), q, 0.11, tipk=B3)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.3, 1.95, 0), (0.04, 0.06, 0.06))


def torso(x, R):                                  # STEM: potato stalk with baby tubers
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.03), (-0.04, 4.8, 0.02), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B), n=8, collar=B3)
    for (a, y, r) in ((0.6, 3.0, 0.2), (2.6, 3.45, 0.17), (4.4, 4.05, 0.19), (1.4, 4.6, 0.15), (3.5, 5.2, 0.14)):
        c = (0.38 * math.cos(a), y, 0.38 * math.sin(a))
        lathe(x, B, c, [(-r * 0.8, 0.0), (-r * 0.5, r * 0.8), (0.0, r), (r * 0.5, r * 0.85), (r * 0.8, 0.0)], n=7, lobes=0, rot=a)
        x.bc(DK, (c[0] + r * 0.9 * math.cos(a), y + 0.03, c[2] + r * 0.9 * math.sin(a)), 0.025)
    for sd, y in ((1, 3.9), (-1, 4.85)):
        x.st(B3, (0.25 * sd, y - 0.1, 0.0), (0.6 * sd, y + 0.15, 0.1), 0.07, 0.07)
        vleaf(x, B3, D(-20 if sd > 0 else 200), (0.5 * sd, y + 0.12, 0.1), 0.32, 0.3, rise=0.1, droop=0.15, th=0.07, n=4, r0=0.0)
    for y in (3.7, 4.95): x.ring(B2, (0, y, 0), 0.3, 0.41, 0.08, n=8)


def head(x, R):                                   # BLOOM: potato star flower with a fry-burst cone
    neck(x, R, B)
    petal_ring(x, (0, 6.62, 0.05), Rx(D(12)), 5, 0.45, 1.38, 1.05, kinds=(B3,), th=0.1, cup=0.55, rot=D(90 + 36), seg=3,
               base=0.5, mid=0.4, tip=0.08, rib=B4)                           # lilac potato-flower star collar
    petal_ring(x, (0, 6.7, 0.05), Rx(D(12)), 5, 0.5, 0.95, 0.5, kinds=(B4,), th=0.06, cup=0.42, rot=D(90 + 36), seg=3,
               base=0.5, mid=0.4, tip=0.1)
    lathe(x, B, (0, 6.2, 0.05), [(0.0, 0.32), (0.25, 0.42), (0.5, 0.62), (0.72, 0.82), (0.78, 0.86)], n=12)     # carton
    for i in range(12):                                                      # scalloped rim + white stripes
        a = 2 * math.pi * (i + 0.5) / 12
        x.shard(B, (0.8 * math.cos(a), 6.92, 0.05 + 0.8 * math.sin(a)), (0.84 * math.cos(a), 7.08, 0.05 + 0.84 * math.sin(a)), 0.09, n=4, tip=0.6)
        if i % 2 == 0:
            x.hull(B4, [(rr * math.cos(a + s_ * 0.1), y, 0.05 + rr * math.sin(a + s_ * 0.1)) for (rr, y) in ((0.45, 6.5), (0.47, 6.5), (0.8, 6.92), (0.83, 6.92)) for s_ in (-1, 1)])
    puff(x, B2, (0, 6.62, 0.75), 0.17, ry=0.05, n=5, M=Rx(D(72)))           # gold star badge
    burst(x, R, (0, 6.85, 0.05), 20, 0.62, 1.25, spread=42, seed=3)
    burst(x, R, (0, 6.9, 0.05), 8, 0.25, 1.28, spread=12, seed=4, salt=None)
    for sd in (1, -1):                                                       # side buds
        x.st(B, (0.3 * sd, 6.4, -0.2), (1.05 * sd, 6.55, -0.3), 0.08, 0.08)
        star_flower(x, (1.15 * sd, 6.62, -0.25), Rz(D(-30 * sd)) @ Rx(D(55)), 0.06, 0.3, 0.3, k=B3, rot=D(90))
        fry(x, B2, (1.15 * sd, 6.6, -0.2), (1.2 * sd, 6.9, -0.1), 0.08, tipk=B3)
    if R.at(3):
        orbit(x, (0, 7.55, 0.0), 1.82, 10, M=Rx(D(10)), kinds=(B4, GL, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: plum compound potato leaf
    to = petiole(x, R, B, to=(0.9, 5.6, 0.1))
    x.tube(B2, [to, (1.6, 5.55, 0.15), (2.3, 5.25, 0.2)], 0.055, 0.04)
    for i, (t, L) in enumerate(((0.95, 0.55), (1.55, 0.62), (2.1, 0.55))):
        y = 5.6 - 0.15 * i * i - 0.02 * i; z = 0.12 + 0.03 * i
        for sd in (1, -1):
            vleaf(x, B, D(-sd * 70), (t, y, z), L, 0.42, rise=0.1, droop=0.2, th=0.08 + 0.01 * (sd > 0), n=4, r0=0.03, rib=B2, roll=D(15))
    vleaf(x, B, D(-15), (2.3, 5.25, 0.2), 0.7, 0.5, rise=0.05, droop=0.3, th=0.09, n=5, r0=0.0, rib=B2, roll=D(15))
    if R.at(2):
        for t in (1.25, 1.85): puff(x, GL, (t, 5.62 - 0.2 * (t - 1.2), 0.15), 0.06, n=6)
    if R.at(3): motes(x, (1.8, 5.75, 0.2), 0.75, 7, (GL, AC, B2), seed=5, size=0.05, yr=0.4, shard=True)


def carton(x, R, c, s=1.0):
    f = x.sub(None, c, s)
    lathe(f, B, (0, -0.4, 0), [(0.0, 0.18), (0.4, 0.3), (0.42, 0.33)], n=8)
    burst(f, R, (0, -0.05, 0), 7, 0.22, 0.55, spread=28, w=0.09, seed=7, salt=None)


def shoulders(x, R):                              # FRUITS: hanging fry cartons + potato
    to = twig(x, R, B3, to=(1.3, 6.5, 0.0))
    x.tube(B3, [to, (1.9, 6.62, 0.0), (2.45, 6.4, 0.0)], 0.07, 0.05)
    hang(x, B3, (1.3, 6.5, 0.0), 0.15); carton(x, R, (1.3, 6.0, 0.0), 1.05)
    x.bc(B4, (1.3, 5.75, 0.33), (0.12, 0.08, 0.02))
    hang(x, B3, (2.45, 6.4, 0.0), 0.2)
    lathe(x, B3, (2.45, 5.55, 0.0), [(0.0, 0.0), (0.1, 0.24), (0.35, 0.32), (0.6, 0.28), (0.72, 0.15), (0.75, 0.0)], n=8, lobes=4, dent=0.12)
    for (dx, dy, dz) in ((0.2, 0.2, 0.22), (-0.15, 0.4, 0.25), (0.05, 0.55, 0.2)): x.bc(DK, (2.45 + dx, 5.55 + dy, dz), 0.025)
    fry(x, B2, (2.45, 6.3, 0.0), (2.6, 6.9, 0.05), 0.08, tipk=B3)
    if R.at(2): puff(x, GL, (2.45, 5.9, 0.3), 0.06, n=6)
    if R.at(3): motes(x, (1.9, 5.7, 0.05), 0.6, 6, (GL, AC, B4), seed=8, size=0.045, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: sunburst fan of giant fries
    frond_mount(x, R, B)
    for i in range(9):
        a = D(58 + 64 * i / 8); L = 1.85 - 0.25 * abs(i - 4) / 4
        d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((0, 4.95, -1.05 - 0.09 * (i % 2)))
        fry(x, B2 if i % 2 == 0 else B3, tuple(p + d * 0.15), tuple(p + d * L), 0.17, tipk=(GL if R.at(2) and i % 2 == 0 else B3))
    lathe(x, B, (0, 4.95, -1.25), [(0.0, 0.42), (0.18, 0.45), (0.2, 0.0)], n=10, M=Rx(D(90)))
    puff(x, B2, (0, 4.95, -1.02), 0.16, ry=0.04, n=5, M=Rx(D(90)))
    if R.at(3): orbit(x, (0, 5.8, -1.25), 0.85, 6, M=Rx(D(90)), kinds=(GL, B4), size=0.06, shard=True)


def wings(x, R):                                  # VINES: plum potato vines with star flowers
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.7, 7.3, -1.5), (3.0, 7.05, -1.6)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.4, -1.45), (2.55, 4.0, -1.6), (2.95, 3.85, -1.65)], 0.1)):
        c = x.tube(B, pts, r0, 0.05) or crv(pts, 8)
        for j, i in enumerate((3, 6)):
            p = c[i]; vleaf(x, B, D(-30 if j else 30), (p[0], p[1], p[2]), 0.5, 0.34, rise=0.15, droop=0.2, th=0.07, n=4, r0=0.0, rib=B2, roll=D(30))
        e = c[-1]
        star_flower(x, (e[0], e[1] + 0.05, e[2] + 0.1), Rx(D(70)), 0.08, 0.4, 0.38, k=B3, rot=D(90))
        burst(x, R, (e[0], e[1] + 0.02, e[2] + 0.2), 4, 0.06, 0.32, spread=20, w=0.07, salt=None, glow=True)
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B2), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: sprouting potato + spinning carton ring of fries
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.85, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.85), (1.2, 0.8), (1.55, 0.55), (1.72, 0.0)], n=10, lobes=5, dent=0.08)
    for (a, y) in ((0.4, -0.2), (1.9, 0.35), (3.3, -0.05), (4.6, 0.45), (5.6, -0.4), (1.2, -0.5)):
        c = (0.84 * math.cos(a), y, 0.84 * math.sin(a)); x.bc(DK, c, 0.05)
        if R.at(1) and a < 3.5: x.shard(B3, c, (1.1 * math.cos(a), y + 0.35, 1.1 * math.sin(a)), 0.04, n=4, tip=0.5)
    for sd in (1, -1): puff(x, DK, (0.24 * sd, 0.2, 0.8), 0.09, n=6)
    x.st(DK, (-0.12, -0.12, 0.84), (0.12, -0.12, 0.84), 0.06, 0.04)
    torus(x, 'Ring1', (0, 0, 0), 1.18, 0.09, M=Rx(D(90)), n=18, m=5)
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0))
        fry(x, 'Ring2', tuple(d * 1.05 + Vector((0, 0, 0.0))), tuple(d * 1.42), 0.11)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
