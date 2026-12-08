# ROCKET - Kernel components (rank 12, T2), seed Overflow (T1).
# Idea: rocket larkspur. Plant first: a real larkspur (delphinium) - tall spikes of spurred five-petal florets and
# finely divided leaves - whose spikes read as rockets: nose-cone tip, three leafy bract fins and a reflexed ring of
# flame-coloured petals as the exhaust. Pot = navy capsule pot with fin feet and a porthole, stem = tall stalk with
# spurred buds, bloom = BIG launching flower spike (florets in rings, nose bud, bract fins, flame petal ring), leaves =
# divided larkspur leaves, fruits = two rocket buds standing on the twig with flame sepals, frond = three mini flower
# spikes launching, vines = contrail tendrils with floret clusters and a rocket bud. Seed = rocket seed pod with leaf
# fins and flame petals + a spinning orbit ring with stars (Ring1).
import math
from mathutils import Vector
from pbase import *

LARK, LARK2, FLAME, FLAME2, LEAF, LEAF2, NAVY = (0.38, 0.36, 0.96), (0.72, 0.42, 0.96), (1.0, 0.50, 0.10), (1.0, 0.84, 0.20), (0.22, 0.56, 0.30), (0.40, 0.74, 0.36), (0.16, 0.22, 0.46)
THEME = {
    'name': 'rocket', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': LARK, 'Body4': FLAME, 'Dark': (0.14, 0.12, 0.20), 'Ring1': FLAME2},
    'slot_colors': {
        'legs': {'Body': NAVY, 'Body2': FLAME, 'Body3': LARK2, 'Body4': FLAME2},
        'head': {'Body': LARK, 'Body2': LARK2, 'Body3': FLAME, 'Body4': FLAME2},
        'shoulders': {'Body': LARK, 'Body2': LARK2, 'Body3': FLAME, 'Body4': LEAF},
        'reactor': {'Body': LEAF, 'Body2': LARK, 'Body3': LARK2, 'Body4': FLAME},
        'wings': {'Body': LEAF, 'Body2': LARK, 'Body3': LARK2, 'Body4': FLAME},
        'core': {'Body': LARK, 'Body2': LARK2, 'Body3': FLAME, 'Body4': LEAF},
    },
}
NOSE = [(0.0, 0.0), (0.04, 0.5), (0.3, 0.6), (0.7, 0.55), (1.0, 0.4), (1.25, 0.2), (1.4, 0.0)]


def floret(x, R, c, M, s, k=B, k2=B2, eye=None):
    # larkspur floret facing local +Y: 5 petals, a spur behind (-Y) and a bee centre
    petal_ring(x, c, M, 5, 0.04 * s, 0.34 * s, 0.32 * s, kinds=(k,), th=0.07, cup=0.07 * s, seg=1, base=0.6, mid=0.6, tip=0.5, rot=D(90))
    f = x.sub(M, c)
    f.shard(k, (0, 0.0, 0), (0, -0.42 * s, 0), 0.07 * s, n=4, tip=0.7)
    f.bc(eye or k2, (0, 0.06, 0), (0.07 * s, 0.05, 0.07 * s))


def spike(x, R, c, h, r, rings, M=None, core=B, k=B, k2=B2, fin=B3, flame=(B3, B4), fins=3):
    # rocket flower spike along local +Y from c: green/violet core, rings [(y_frac, n, rad_frac, s)], nose bud,
    # bract fins and the reflexed flame-petal ring at the base
    f = x.sub(M, c)
    lathe(f, core, (0, 0, 0), [(y * h / 1.4, q * r) for (y, q) in NOSE], n=8)
    for j, (yf, n, rf, s) in enumerate(rings):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / n + 0.3
            floret(f, R, (rf * r * math.cos(a), yf * h, rf * r * math.sin(a)), Ry(-a) @ Rz(D(-68)), s, k=k, k2=k2)
    f.shard(k2, (0, h * 0.9, 0), (0, h * 1.06, 0), 0.12 * r / 0.6, n=5, tip=0.6)          # nose bud
    for i in range(fins):                                                            # leafy bract fins
        a = 2 * math.pi * i / fins + math.pi / 2; ca, sa = math.cos(a), math.sin(a); t = 0.05
        f.hull(fin, [(ca * rr - sa * dz, yy, sa * rr + ca * dz) for (rr, yy) in ((r * 0.5, h * 0.42), (r * 0.5, 0.02), (r * 1.85, -0.12 * h / 2), (r * 1.6, h * 0.12)) for dz in (-t, t)])
    petal_ring(f, (0, 0.02, 0), None, 9, r * 0.45, r * 1.6, r * 0.7, kinds=flame, th=0.08, cup=-r * 0.3, seg=2, mid=0.4, tip=0.15, rot=0.2)
    if R.at(1):
        for i in range(fins): a = 2 * math.pi * (i + 0.5) / fins + math.pi / 2; f.st(GL, (r * 0.58 * math.cos(a), h * 0.1, r * 0.58 * math.sin(a)), (r * 0.3 * math.cos(a), h * 0.8, r * 0.3 * math.sin(a)), 0.05, 0.05)
    return f


def legs(x, R):                                   # POT: navy capsule pot, fin feet, porthole
    prof = [(0.0, 0.88, B), (0.35, 1.16, B), (1.4, 1.3, B), (2.2, 1.26, B), (2.56, 1.2, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.12, band=0.7, clumps=B3)
    x.hring(B2, 1.75, 1.92, 1.28, 1.34, 12)
    for f in x.around(2, -60, 60):                                                   # fin feet
        f.hull(B2, [(rr, yy, z) for (rr, yy) in ((1.0, 1.25), (1.12, 0.3), (1.46, 0.0), (1.46, 0.35)) for z in (-0.07, 0.07)])
    p = x.sub(Ry(-D(55)) @ Rz(D(-90)))                                               # porthole on the front-left face
    p.cyl(B4, (-1.25, 1.27, 0.0), 0.3, 0.1, n=10)
    p.cyl(GL if R.at(1) else B3, (-1.25, 1.33, 0.0), 0.2, 0.06, n=10)
    floret(x, R, (0.6, SOIL_Y + 0.12, 0.35), Rx(D(20)), 0.7, k=B3, k2=B4)
    vleaf(x, B3, D(-40), (0.4, SOIL_Y + 0.05, -0.3), 0.6, 0.18, rise=0.25, droop=0.3, n=4, r0=0.0)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.35, 2.42, 0), (0.035, 0.05, 0.07))


def torso(x, R):                                  # STEM: tall stalk with spurred buds
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=DK)
    for (y, a) in ((3.3, 0.5), (3.9, 2.6), (4.5, 4.6), (5.1, 1.4)):
        ca, sa = math.cos(a), math.sin(a)
        x.tube(B, [(0.3 * ca, y, 0.3 * sa), (0.55 * ca, y + 0.2, 0.55 * sa)], 0.05, 0.04)
        floret(x, R, (0.62 * ca, y + 0.28, 0.62 * sa), Ry(-a) @ Rz(D(-60)), 0.7, k=B3, k2=B4)
    for a in (0.2, 3.6):
        lobed_leaf(x, B2, (0.3 * math.cos(a), 2.9, 0.3 * math.sin(a)), Ry(-a) @ Rz(D(25)), 0.6, 0.12, lobes=5, spread=100, droop=0.2)


def head(x, R):                                   # BLOOM: big launching flower spike
    neck(x, R, DK)
    spike(x, R, (0, 6.25, 0), 1.85, 0.55, ((0.1, 6, 1.05, 1.15), (0.33, 6, 0.98, 1.0), (0.55, 5, 0.86, 0.85), (0.75, 4, 0.66, 0.7)),
          core=DK, k=B, k2=B4, fin=B2, flame=(B3, B4), fins=3)
    if R.at(2): motes(x, (0, 7.2, 0), 1.7, 8, (GL,), seed=65, size=0.05, yr=0.8, shard=True)


def arms(x, R):                                   # LEAVES: finely divided larkspur leaves
    to = petiole(x, R, B, to=(0.95, 5.7, 0.05))
    lobed_leaf(x, B, to, Ry(D(-5)) @ Rz(D(-6)) @ Rx(D(40)), 1.9, 0.34, lobes=7, spread=150, rib=GL if R.at(1) else B2, droop=0.4)
    x.tube(B, [(0.5, 5.45, 0.0), (0.8, 5.05, 0.25), (1.05, 4.7, 0.35)], 0.07, 0.06)
    lobed_leaf(x, B2, (1.05, 4.7, 0.35), Ry(D(-30)) @ Rz(D(-20)) @ Rx(D(45)), 1.2, 0.26, lobes=7, spread=140, rib=B, droop=0.3)
    x.tube(B, [(0.6, 5.5, -0.1), (0.9, 5.95, -0.3), (1.0, 6.3, -0.35)], 0.05, 0.04)
    for i, y in enumerate((5.95, 6.25)): floret(x, R, (0.95 + 0.06 * i, y, -0.35 + 0.1 * i), Rx(D(60)), 0.75, k=B3, k2=B4)
    if R.at(2): motes(x, (2.0, 6.1, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def rocket_bud(x, R, c, h, r, M=None):
    # standing rocket bud (nose cone) with 3 leafy sepal fins and a flame tuft below
    f = x.sub(M, c)
    lathe(f, B, (0, 0, 0), [(y * h / 1.4, q * r) for (y, q) in NOSE], n=8, kinds=(B, B2, B, B, B2, B))
    for i in range(3):
        a = 2 * math.pi * i / 3 + math.pi / 2; ca, sa = math.cos(a), math.sin(a)
        f.hull(B4, [(ca * rr - sa * dz, yy, sa * rr + ca * dz) for (rr, yy) in ((r * 0.5, h * 0.4), (r * 0.5, 0.0), (r * 1.6, -0.1 * h), (r * 1.4, h * 0.12)) for dz in (-0.04, 0.04)])
    for i in range(5):
        a = 2 * math.pi * i / 5; f.shard(GL if (R.at(1) and i % 2 == 0) else B3, (0.3 * r * math.cos(a), 0.05, 0.3 * r * math.sin(a)),
                                          (0.55 * r * math.cos(a), -0.42 * h, 0.55 * r * math.sin(a)), 0.09 * r / 0.3, n=4, tip=0.6)
    if R.at(1): f.ring(GL, (0, h * 0.45, 0), r * 0.98, r * 1.04, 0.06, n=8)


def shoulders(x, R):                              # FRUITS: two rocket buds standing on the twig
    to = twig(x, R, B4, to=(1.35, 5.45, 0.05))
    x.tube(B4, [to, (1.9, 5.25, 0.08), (2.38, 5.15, 0.1)], 0.07, 0.05)
    rocket_bud(x, R, (1.35, 5.55, 0.05), 1.35, 0.42)
    rocket_bud(x, R, (2.38, 5.25, 0.1), 1.0, 0.32, M=Rz(D(-10)))
    vleaf(x, B4, D(30), (1.9, 5.25, 0.08), 0.45, 0.14, rise=0.1, droop=0.25, n=4, r0=0.0, roll=D(20))
    if R.at(2): motes(x, (1.9, 5.8, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: three mini flower spikes launching
    frond_mount(x, R, B)
    for i, (a, h) in enumerate(((66, 1.35), (90, 1.62), (114, 1.35))):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); base = Vector((0, 4.7, -1.2 - 0.12 * (i == 1)))
        x.st(B, tuple(base), tuple(base + d * 0.35), 0.09, 0.09)
        spike(x, R, tuple(base + d * 0.35), h, 0.3, ((0.18, 4, 1.05, 0.62), (0.55, 3, 0.85, 0.5)),
              M=Rz(D(a - 90)), core=B, k=B2, k2=B4, fin=B, flame=(B4,), fins=3)
    lobed_leaf(x, B, (0, 4.7, -1.05), Rz(D(-90)) @ Rx(D(-70)), 0.9, 0.18, lobes=5, spread=140, droop=0.2)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: contrail tendrils with florets + rocket bud
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.3, 6.4, -1.2), (2.1, 6.95, -1.45), (2.9, 7.3, -1.6)], 0.09, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.7, 4.95, -1.6)], 0.08, 0.05)
    for i, p in enumerate(((1.3, 6.4, -1.2), (2.1, 6.95, -1.45), (2.0, 5.0, -1.5))):   # contrail puffs
        puff(x, B3, (p[0], p[1] - 0.05, p[2] - 0.18), 0.22 - 0.03 * i, ry=0.16, n=8)
    for p, M in (((1.6, 6.75, -1.3), Rx(D(70))), ((2.45, 7.2, -1.5), Rz(D(-30)) @ Rx(D(60))), ((1.65, 5.25, -1.4), Rx(D(80))), ((2.4, 4.98, -1.55), Rz(D(-40)) @ Rx(D(70)))):
        floret(x, R, p, M, 0.75, k=B2, k2=B4)
    rocket_bud(x, R, (2.9, 7.3, -1.6), 0.65, 0.2, M=Rz(D(-35)))
    lobed_leaf(x, B, (1.7, 5.2, -1.4), Ry(D(-30)) @ Rx(D(70)), 0.7, 0.14, lobes=5, spread=120, droop=0.2)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.4, 4.98, -1.55)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8, shard=True)


def core(x, R):                                   # SEED: rocket seed pod + orbit ring with stars
    seed_base(x, R, DK)
    f = x.sub(None, (0, -0.5, 0))
    lathe(f, B, (0, 0, 0), [(y * 1.55 / 1.4, q * 0.62) for (y, q) in NOSE], n=10, kinds=(B, B2, B, B, B2, B))
    f.ring(B4, (0, 0.8, 0), 0.5, 0.58, 0.12, n=10)
    for i in range(3):
        a = 2 * math.pi * i / 3 + math.pi / 2; ca, sa = math.cos(a), math.sin(a)
        f.hull(B4, [(ca * rr - sa * dz, yy, sa * rr + ca * dz) for (rr, yy) in ((0.32, 0.6), (0.32, 0.0), (0.95, -0.15), (0.85, 0.15)) for dz in (-0.05, 0.05)])
    for i in range(5):
        a = 2 * math.pi * i / 5 + 0.4; f.shard(B3, (0.18 * math.cos(a), 0.05, 0.18 * math.sin(a)), (0.32 * math.cos(a), -0.45, 0.32 * math.sin(a)), 0.1, n=4, tip=0.6)
    f.b(DK, -0.17, 0.17, 0.42, 0.76, 0.5, 0.56)
    f.b(GL if R.at(1) else B2, -0.11, 0.11, 0.48, 0.7, 0.55, 0.6)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7, shard=True)
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.25
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.4; x.star('Ring1', (1.25 * math.cos(a), 1.25 * math.sin(a), 0), 0.2, th=0.1)
