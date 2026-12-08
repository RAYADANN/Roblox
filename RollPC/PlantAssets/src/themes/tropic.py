# TROPIC - Exploit components (rank 13, T2), seed Zero-Day (T2 via THEME['tierup']).
# Idea: tropical palm with a giant hibiscus. Plant first: ringed palm trunk, arching palm fronds (leaves), a split
# monstera fan behind (frond), mangoes (fruits) and a flowering vine with small hibiscus + a flower-lei garland.
# Bloom = one HUGE hot-pink hibiscus (5 broad cupped petals, dark throat, long yellow staminal column with red stigma
# pads) facing front-up in a small palm-leaf collar. Pot = carved tiki pot (face on the front, turquoise bands).
import math
from mathutils import Vector
from pbase import *

HIB, HIB2, THROAT, YEL, PALM, PALM2, TIKI, TIKI2, TURQ, MANGO, MRED, INK = (0.99, 0.26, 0.52), (1.0, 0.50, 0.70), (0.66, 0.06, 0.26), \
    (1.0, 0.86, 0.2), (0.16, 0.70, 0.30), (0.40, 0.86, 0.30), (0.72, 0.46, 0.22), (0.50, 0.30, 0.14), (0.14, 0.80, 0.80), \
    (1.0, 0.60, 0.14), (0.95, 0.28, 0.18), (0.16, 0.10, 0.10)
THEME = {
    'name': 'tropic', 'tierup': (10, 2),
    'colors': {'Body': PALM, 'Body2': PALM2, 'Body3': HIB, 'Body4': YEL, 'Dark': INK, 'Ring1': HIB, 'Ring2': YEL},
    'slot_colors': {
        'legs': {'Body': TIKI, 'Body2': TIKI2, 'Body3': TURQ, 'Body4': YEL},
        'torso': {'Body': TIKI, 'Body2': TIKI2, 'Body3': PALM, 'Body4': TURQ},
        'head': {'Body': HIB, 'Body2': THROAT, 'Body3': PALM, 'Body4': YEL},
        'shoulders': {'Body': PALM, 'Body2': MANGO, 'Body3': MRED, 'Body4': PALM2},
        'reactor': {'Body': PALM, 'Body2': PALM2, 'Body3': HIB, 'Body4': YEL},
        'wings': {'Body': PALM, 'Body2': HIB, 'Body3': HIB2, 'Body4': YEL},
        'core': {'Body': TIKI2, 'Body2': TIKI, 'Body3': HIB, 'Body4': YEL},
    },
}


def hibiscus(x, c, s, M=None, k=B, throat=B2, col=B4, stig=B2, n=5, cup=0.3, rot=0.0, R=None, seg=3):
    # hibiscus: 5 broad cupped petals + dark throat + long staminal column (pollen bits, stigma pads); faces local +Y
    f = x.sub(M, c)
    petal_ring(f, (0, 0, 0), None, n, 0.12 * s, 1.45 * s, 1.15 * s, kinds=(k,), th=0.1 * min(1, s * 1.4) + 0.02, cup=cup * s, rot=rot,
               seg=seg, base=0.3, mid=0.62, tip=0.55)
    petal_ring(f, (0, 0.07 * s + 0.03, 0), None, n, 0.08 * s, 0.5 * s, 0.5 * s, kinds=(throat,), th=0.06, cup=0.08 * s, rot=rot, seg=2, base=0.5)
    pts = [(0, 0, 0), (0, 0.5 * s, 0.05 * s), (0.04 * s, 0.95 * s, 0.18 * s)]
    f.tube(col, pts, 0.07 * s + 0.01, 0.05 * s + 0.01, seg=3)
    for i in range(8):
        t = 0.45 + 0.06 * i; a = i * 2.4
        p = Vector((0.02 * s, t * s * 1.05, 0.05 * s + 0.12 * s * (t - 0.4)))
        f.bc(col, tuple(p + Vector((0.1 * s * math.cos(a), 0, 0.1 * s * math.sin(a)))), 0.035 * s + 0.012)
    for i in range(5):
        a = 2 * math.pi * i / 5
        f.bc(stig, (0.04 * s + 0.09 * s * math.cos(a), 1.0 * s, 0.2 * s + 0.09 * s * math.sin(a)), 0.04 * s + 0.012)
    if R is not None and R.at(2): f.st(GL, (0, 0.1 * s, 0.0), (0.0, 0.55 * s, 0.07 * s), 0.05, 0.05)
    return f


def mango(x, c, s, M=None):
    f = x.sub(M, c)
    lathe(f, B2, (0, 0, 0), [(-0.62 * s, 0.0), (-0.5 * s, 0.3 * s), (-0.2 * s, 0.44 * s), (0.15 * s, 0.42 * s), (0.42 * s, 0.32 * s), (0.6 * s, 0.14 * s), (0.66 * s, 0.0)],
          n=10, kinds=(B2, B2, B2, B3, B3, B3))
    f.cyl(B, (0, 0.68 * s, 0), 0.05, 0.12, n=6)
    return f


def legs(x, R):                                   # POT: carved tiki pot - face on the front, turquoise bands
    prof = [(0.0, 0.95, B2), (0.2, 1.08, B), (1.5, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.42, clumps=B3)
    x.hring(B3, 0.6, 0.74, 1.1, 1.17, 12); x.hring(B3, 2.18, 2.3, 1.27, 1.34, 12)
    r = 1.2; ex = 0.42; ez = math.sqrt(r * r - ex * ex)
    x.b(B2, ex - 0.27, ex + 0.27, 1.45, 1.95, ez - 0.05, ez + 0.08)               # eye socket
    x.b(EY if R.at(1) else B4, ex - 0.13, ex + 0.13, 1.58, 1.82, ez + 0.06, ez + 0.13)
    x.b(B2, 0.0, 0.12, 1.15, 1.5, 1.2, 1.32)                                          # nose
    x.b(B2, 0.0, 0.55, 0.85, 1.05, 1.08, 1.2)                                         # mouth
    for i in range(3): x.b(B4, 0.04 + 0.17 * i, 0.15 + 0.17 * i, 0.88, 1.02, 1.18, 1.24)
    for f in x.around(3, -75, 15):
        for j in range(3): f.b(B2, 1.24, 1.3, 1.25 + 0.25 * j, 1.37 + 0.25 * j, -0.18, 0.18)
    hibiscus(x, (0.62, SOIL_Y + 0.08, 0.35), 0.28, M=Rx(D(15)), k=B3, throat=B2, col=B4, stig=B2)


def torso(x, R):                                  # STEM: ringed palm trunk with diamond scale rows
    pts = [(0, 2.5, 0), (0.1, 3.6, 0.02), (0.05, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B2), n=8, step=0.24, collar=B3)
    for j in range(6):
        y = 2.95 + 0.48 * j
        for i in range(6):
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / 6; r = 0.4 - 0.014 * j + 0.03
            x.hull(B2, [(r * math.cos(a), y - 0.12, r * math.sin(a)), (r * math.cos(a + 0.28), y, r * math.sin(a + 0.28)), (r * math.cos(a - 0.28), y, r * math.sin(a - 0.28)),
                        ((r + 0.07) * math.cos(a), y + 0.02, (r + 0.07) * math.sin(a))])
    x.ring(B4, (0, 5.5, 0), 0.34, 0.42, 0.1, n=8)


def head(x, R):                                   # BLOOM: huge hibiscus in a palm-leaf collar
    neck(x, R, B3)
    for i in range(4):
        a = 2 * math.pi * i / 4 + D(45)
        palm_frond(x, B3, (0.15 * math.cos(a), 6.3, 0.15 * math.sin(a)), Ry(-a), 1.15, 0.38, n=5, rise=0.25, droop=0.45, th=0.06)
    hibiscus(x, (0, 6.98, 0.1), 1.2, M=Rx(D(28)), cup=0.26, rot=D(-90), R=R)
    if R.at(2): motes(x, (0, 7.4, 0.2), 1.85, 12, (GL, B4), seed=77, size=0.06, yr=0.6, shard=True)


def arms(x, R):                                   # LEAVES: big arching palm frond + a smaller one
    to = petiole(x, R, B, to=(0.75, 5.75, 0.05))
    palm_frond(x, B, to, Ry(D(-6)) @ Rz(D(12)), 2.12, 0.75, n=9, rise=0.55, droop=1.65, th=0.07, rib=B2, kinds=(B, B2))
    palm_frond(x, B, (0.55, 5.6, -0.1), Ry(D(28)) @ Rz(D(20)), 1.35, 0.5, n=7, rise=0.4, droop=1.0, th=0.07, rib=B2, kinds=(B2, B))
    if R.at(2):
        vein(x, R, [(0.8, 5.83, 0.05), (1.6, 6.05, 0.0), (2.4, 5.6, -0.1)], t=2, w=0.04)
        motes(x, (2.0, 5.8, 0.2), 0.6, 6, (GL,), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: two mangoes + a leaf
    to = twig(x, R, B, to=(1.4, 6.3, 0.05))
    x.tube(B, [to, (1.95, 6.35, 0.08), (2.4, 6.15, 0.1)], 0.06, 0.045)
    for (p, L, s, a) in (((1.45, 6.3, 0.05), 0.25, 0.6, 8), ((2.35, 6.15, 0.1), 0.2, 0.52, -10)):
        b = hang(x, B, p, L)
        mango(x, (b[0], b[1] - 0.68 * s - 0.05, b[2]), s, M=Rz(D(a)))
    vleaf(x, B4, 0, (1.95, 6.35, 0.08), 0.75, 0.3, rise=0.2, droop=0.25, th=0.07, n=5, r0=0.0, rib=B, M=Ry(D(-30)) @ Rx(D(30)))
    if R.at(2): motes(x, (1.9, 5.6, 0.05), 0.6, 6, (GL,), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: split monstera leaves fanned behind + hibiscus
    frond_mount(x, R, B)
    for (a, L, W, k, z) in ((62, 1.25, 0.95, B, -1.15), (90, 1.55, 1.1, B2, -1.3), (118, 1.25, 0.95, B, -1.15)):
        lobed_leaf(x, k, (0, 5.0, z), Rz(D(a)) @ Rx(D(80)), L, W, lobes=7, spread=150, th=0.08, rib=B2 if k == B else B, seg=5, droop=0.1)
    hibiscus(x, (0, 5.25, -1.5), 0.45, M=Rx(D(-70)), k=B3, throat=DK, col=B4, stig=B3)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.75, 8, (GL, B4), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: hibiscus vine + flower-lei garland
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.5, -1.2), (2.2, 6.95, -1.4), (2.9, 6.8, -1.5)], 0.08, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 4.95, -1.5), (2.7, 5.05, -1.55)], 0.07, 0.05)
    for (p, sc, a) in (((2.9, 6.8, -1.5), 0.36, -60), ((2.7, 5.05, -1.55), 0.3, -70), ((2.2, 6.95, -1.4), 0.26, -40)):
        hibiscus(x, p, sc, M=Rx(D(a)), k=B2 if sc > 0.3 else B3, throat=DK, col=B4, stig=B3, seg=2)
    for (p, a) in (((1.4, 6.5, -1.2), 25), ((1.3, 5.4, -1.3), -35), ((2.0, 4.95, -1.5), 10)):
        vleaf(x, B, 0, p, 0.65, 0.3, rise=0.1, droop=0.2, th=0.07, n=5, r0=0.0, M=Rz(D(a)) @ Rx(D(75)))
    q = [(1.0 + 1.6 * t, 6.1 - 0.75 * math.sin(math.pi * t), -1.25 - 0.3 * t) for t in [i / 12 for i in range(13)]]
    for i, p in enumerate(q):                                                            # lei garland
        puff(x, (B2, B4, B3)[i % 3], p, 0.1, ry=0.08, n=6)
    if R.at(2): motes(x, (2.2, 6.0, -1.25), 0.8, 6, (GL, B4), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: coconut seed crowned with a hibiscus + lei ring
    seed_base(x, R, DK)
    puff(x, B, (0, -0.1, 0), 0.78, ry=0.74, n=12, kinds=(B, B, B2, B, B2, B))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 1.57; x.bc(DK, (0.2 * math.cos(a), 0.55, 0.2 * math.sin(a) + 0.3), 0.07)
    hibiscus(x, (0, 0.45, 0.25), 0.55, M=Rx(D(35)), k=B3, throat=DK, col=B4, stig=B3, R=R)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL,), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(18):
        a = 2 * math.pi * i / 18; d = Vector((math.cos(a), math.sin(a), 0))
        puff(x, 'Ring1' if i % 2 else 'Ring2', tuple(d * 1.26), 0.13, ry=0.1, n=6, M=Rx(D(90)))
