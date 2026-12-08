# HARDHAT - Zero-Day components (rank 11 -> T2 via THEME['tierup']), seed Encrypted (T1).
# Idea: oak sapling with acorn helmets. Plant first: a sturdy little oak with real lobed oak leaves (pbase.oak_leaf)
# whose acorns wear bright yellow construction hard hats (pbase.helmet_dome = cap of the acorn) with a head-lamp.
# Pot = yellow hazard bucket with black diagonal stripes + orange rim, stem = gnarled oak trunk with bark ridges and
# root flare, bloom = BIG acorn in a hard hat with a glowing head-lamp on a collar of oak leaves, leaves = big oak
# leaves + small helmeted acorn, fruits = two helmeted acorns hanging from an oak twig, frond = fan of oak leaves with
# an acorn pair, vines = oak branch with leaves and helmeted acorns. Seed = helmeted acorn with a spinning hazard-stripe
# ring (Ring1 yellow / Ring2 graphite alternate).
import math
from mathutils import Vector
from pbase import *

OAK, OAK2, NUT, NUT2, BARK, YEL, ORG, INK = (0.30, 0.56, 0.18), (0.50, 0.72, 0.24), (0.80, 0.52, 0.22), (0.62, 0.38, 0.16), (0.42, 0.28, 0.15), (1.0, 0.76, 0.06), (1.0, 0.48, 0.06), (0.15, 0.14, 0.13)
THEME = {
    'name': 'hardhat', 'tierup': (10, 2),
    'colors': {'Body': OAK, 'Body2': OAK2, 'Body3': YEL, 'Body4': NUT, 'Dark': (0.20, 0.13, 0.08), 'Ring1': YEL, 'Ring2': INK},
    'slot_colors': {
        'legs': {'Body': YEL, 'Body2': ORG, 'Body3': INK, 'Body4': OAK},
        'torso': {'Body': BARK, 'Body2': (0.55, 0.38, 0.2), 'Body3': OAK, 'Body4': NUT},
        'head': {'Body': NUT, 'Body2': NUT2, 'Body3': YEL, 'Body4': OAK},
        'shoulders': {'Body': NUT, 'Body2': NUT2, 'Body3': YEL, 'Body4': BARK},
        'wings': {'Body': BARK, 'Body2': OAK, 'Body3': YEL, 'Body4': NUT},
        'core': {'Body': NUT, 'Body2': NUT2, 'Body3': YEL, 'Body4': OAK},
    },
}
ACORN = [(0.0, 0.0), (0.06, 0.3), (0.22, 0.66), (0.45, 0.9), (0.7, 1.0), (0.9, 0.98), (1.0, 0.92)]


def acorn(x, R, c, s, nut=B, nut2=B2, hat=B3, lamp=True, M=None):
    # helmeted acorn standing on its point at c (local +Y up): nut h 1.25s r 0.72s, hard hat on top (returns hat top)
    f = lathe(x, nut, c, [(y * 1.25 * s, q * 0.72 * s) for (y, q) in ACORN], n=10, M=M, kinds=(nut, nut, nut2, nut))
    f.st(nut2, (0, -0.12 * s, 0), (0, 0.06 * s, 0), 0.08 * s, 0.08 * s)                         # acorn tip
    h = f.sub(None, (0, 1.18 * s, 0))
    helmet_dome(h, (0, 0, 0), 0.78 * s, 0.62 * s, shell=hat, brim=hat, ridge=hat, n=12, peak=0.3)
    if lamp:
        h.b(DK, -0.15 * s, 0.15 * s, 0.17 * s, 0.43 * s, 0.6 * s, 0.82 * s)
        h.b(GL if R.at(1) else B4, -0.1 * s, 0.1 * s, 0.22 * s, 0.38 * s, 0.8 * s, 0.87 * s)
    return f


def legs(x, R):                                   # POT: yellow hazard bucket
    prof = [(0.0, 1.08, B), (0.12, 1.12, B), (2.0, 1.3, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.3, clumps=B4)
    x.hring(B2, 0.0, 0.14, 1.0, 1.16, 12)                                            # foot ring
    for i, f in enumerate(x.around(6, -84, 84)):                                     # black diagonal hazard stripes
        f.hull(B3, [(r, y, z) for (r, y, z) in ((1.17, 0.7, -0.26), (1.17, 0.7, -0.05), (1.29, 2.05, 0.18), (1.29, 2.05, 0.39))] +
               [(r + 0.05, y, z) for (r, y, z) in ((1.17, 0.7, -0.26), (1.17, 0.7, -0.05), (1.29, 2.05, 0.18), (1.29, 2.05, 0.39))])
    x.hring(B3, 2.12, 2.24, 1.28, 1.34, 12)
    for f in x.around(3, -60, 60): f.b(DK, 1.28, 1.36, 2.32, 2.48, -0.06, 0.06)          # rivets on the rim band
    acorn(x, R, (0.5, SOIL_Y + 0.05, 0.45), 0.26, nut=B4, nut2=B4, hat=B, M=Rz(D(-72)))  # fallen acorn
    oak_leaf(x, B4, (0.35, SOIL_Y + 0.04, -0.3), Ry(D(30)) @ Rx(D(8)), 0.7, 0.45, lobes=2, th=0.07)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.36, 2.18, 0), (0.035, 0.05, 0.07))


def torso(x, R):                                  # STEM: gnarled oak trunk
    pts = [(0, 2.5, 0), (0.1, 3.5, 0.04), (-0.06, 4.7, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.46, 0.32, kinds=(B, B, B2), n=8, collar=B4)
    for i in range(5):                                                               # bark ridges
        a = 2 * math.pi * i / 5 + 0.3; ca, sa = math.cos(a), math.sin(a)
        x.st(B2, (0.44 * ca, 2.7, 0.44 * sa), (0.36 * ca, 4.1 + 0.3 * (i % 2), 0.36 * sa), 0.1, 0.09, up=(ca, 0, sa))
    for i in range(4):                                                               # root flare
        a = 2 * math.pi * i / 4 + 0.7; ca, sa = math.cos(a), math.sin(a)
        x.tube(B, [(0.3 * ca, 3.0, 0.3 * sa), (0.6 * ca, 2.75, 0.6 * sa), (0.86 * ca, 2.6, 0.86 * sa)], 0.13, 0.07)
    x.b(DK, -0.14, 0.14, 3.9, 4.15, 0.36, 0.44)                                        # knot hole
    x.tube(B, [(0.2, 4.6, 0.1), (0.42, 4.9, 0.25), (0.5, 5.0, 0.35)], 0.08, 0.05)  # little branch
    oak_leaf(x, B3, (0.5, 5.0, 0.35), Ry(D(-70)) @ Rx(D(30)), 0.5, 0.36, lobes=2, th=0.07)
    oak_leaf(x, B3, (-0.3, 3.4, 0.25), Ry(D(200)) @ Rx(D(35)), 0.48, 0.34, lobes=2, th=0.07)


def head(x, R):                                   # BLOOM: big helmeted acorn on an oak-leaf collar
    neck(x, R, B4)
    for i in range(5):
        a = 2 * math.pi * i / 5 + 0.3
        oak_leaf(x, B4, (0.25 * math.cos(a), 6.28, 0.25 * math.sin(a)), Ry(-a) @ Rz(D(28)), 1.05, 0.62, lobes=3, th=0.08,
                 rib=GL if R.at(1) else None, droop=0.35)
    acorn(x, R, (0, 6.18, 0.0), 0.95)
    if R.at(2): motes(x, (0, 7.2, 0), 1.7, 8, (GL,), seed=61, size=0.05, yr=0.7)


def arms(x, R):                                   # LEAVES: big oak leaves + small helmeted acorn
    to = petiole(x, R, B, to=(1.0, 5.65, 0.05))
    oak_leaf(x, B, to, Ry(D(-5)) @ Rz(D(-6)) @ Rx(D(40)), 1.95, 1.05, lobes=4, th=0.1, rib=GL if R.at(1) else B2, droop=0.35)
    x.tube(B, [(0.5, 5.45, 0.0), (0.85, 5.05, 0.25), (1.1, 4.7, 0.35)], 0.07, 0.06)
    oak_leaf(x, B2, (1.1, 4.7, 0.35), Ry(D(-30)) @ Rz(D(-25)) @ Rx(D(45)), 1.2, 0.7, lobes=3, th=0.09, rib=B)
    x.st(B4, (0.9, 5.6, -0.2), (0.95, 5.25, -0.35), 0.05, 0.05)
    acorn(x, R, (0.95, 4.45, -0.35), 0.4, nut=B4, nut2=B4, hat=B3)
    if R.at(2): motes(x, (2.0, 6.0, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: two helmeted acorns on an oak twig
    to = twig(x, R, B4, to=(1.35, 6.75, 0.05))
    x.tube(B4, [to, (1.9, 6.9, 0.08), (2.4, 6.78, 0.1)], 0.07, 0.05)
    acorn(x, R, (1.35, 4.55, 0.1), 0.74, M=Rx(D(8)))
    acorn(x, R, (2.4, 5.35, 0.1), 0.5, M=Rz(D(-8)))
    oak_leaf(x, B4, (1.9, 6.88, 0.08), Ry(D(20)) @ Rx(D(30)), 0.6, 0.38, lobes=2, th=0.07)
    if R.at(2): motes(x, (1.9, 5.6, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of oak leaves + acorn pair
    b = frond_mount(x, R, B)
    for i, (a, L) in enumerate(((52, 1.45), (72, 1.95), (90, 2.0), (108, 1.95), (128, 1.45))):
        oak_leaf(x, B if i % 2 == 0 else B2, (0, 4.95, -1.05 - 0.05 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, L * 0.5, lobes=3,
                 th=0.09, rib=GL if R.at(1) else B2, droop=0.05)
    x.st(B4, (0.0, 5.0, -1.2), (0.25, 4.7, -1.35), 0.06, 0.06)
    acorn(x, R, (0.42, 3.75, -1.4), 0.45, nut=B4, nut2=B4, hat=B3)
    acorn(x, R, (-0.4, 3.9, -1.35), 0.38, nut=B4, nut2=B4, hat=B3, M=Rz(D(12)))
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: oak branch with leaves and helmeted acorns
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.4, -1.2), (2.3, 6.9, -1.45), (3.0, 6.8, -1.6)], 0.11, 0.06)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.6, 4.95, -1.6)], 0.09, 0.05)
    for (p, M, L) in (((2.95, 6.8, -1.6), Ry(D(-10)) @ Rz(D(55)) @ Rx(D(70)), 0.75), ((1.5, 6.45, -1.25), Ry(D(-80)) @ Rz(D(35)) @ Rx(D(60)), 0.8),
                      ((2.6, 4.95, -1.6), Ry(D(-5)) @ Rz(D(-25)) @ Rx(D(70)), 0.8), ((2.1, 6.85, -1.45), Ry(D(-120)) @ Rz(D(30)) @ Rx(D(60)), 0.7)):
        oak_leaf(x, B2, p, M, L, L * 0.55, lobes=3, th=0.08, rib=GL if R.at(1) else None)
    x.st(B, (2.3, 6.85, -1.45), (2.3, 6.55, -1.45), 0.05, 0.05)
    acorn(x, R, (2.3, 5.55, -1.45), 0.5, nut=B4, nut2=B4, hat=B3)
    x.st(B, (2.0, 5.0, -1.5), (2.0, 4.75, -1.5), 0.05, 0.05)
    acorn(x, R, (2.0, 3.95, -1.5), 0.4, nut=B4, nut2=B4, hat=B3)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: helmeted acorn + hazard-stripe ring
    seed_base(x, R, DK)
    acorn(x, R, (0, -0.75, 0), 0.9)
    vleaf(x, B4, D(160), (0.1, -0.6, 0.5), 0.5, 0.3, rise=0.15, droop=0.1, n=4, r0=0.0, roll=D(-20))
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(16):                                                              # hazard ring: alternate Ring1 / Ring2
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.24
        x.st('Ring1' if i % 2 else 'Ring2', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.12,
             0.08 + 0.01 * (i % 2), up=(0, 0, 1))
