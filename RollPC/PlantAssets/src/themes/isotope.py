# ISOTOPE - Fatal Error components (rank 16, T2 + strong glow, floating bits), seed Exploit (rank 13, T2 via tierup).
# Idea: radioactive glowing pod plant. Plant first: a dark plum plant with lime-rimmed TREFOIL leaves (3 broad blades like
# the radiation sign) and toxic lime pods. Bloom = a huge lime pod bursting out of a peeled plum husk, wearing a
# yellow/black hazard band and a trefoil badge, circled by two tilted atom ORBIT rings with electron beads.
# Leaves = trefoil leaves on a runner, fruits = hanging lime pods with hazard bands and goo drips, frond = big trefoil of
# three yellow fan-leaves around a glowing seed ball, vines = tendrils strung with glowing beads. Pot = yellow hazard
# barrel with black stripes, ridges and toxic goo spilling over the rim. Seed = lime pod in a spinning electron orbit.
import math
from mathutils import Vector
from pbase import *

PLUM, PLUM2, TOX, HAZ, INK = (0.30, 0.15, 0.44), (0.50, 0.26, 0.66), (0.74, 0.98, 0.16), (1.0, 0.80, 0.10), (0.10, 0.09, 0.13)
THEME = {
    'name': 'isotope', 'tierup': (10, 2),
    'colors': {'Body': PLUM, 'Body2': PLUM2, 'Body3': TOX, 'Body4': HAZ, 'Dark': INK, 'Ring1': PLUM2, 'Ring2': TOX},
    'slot_colors': {
        'legs': {'Body': HAZ, 'Body2': INK, 'Body3': TOX, 'Body4': PLUM},
        'reactor': {'Body': PLUM, 'Body2': PLUM2, 'Body3': TOX, 'Body4': HAZ},
        'core': {'Body': TOX, 'Body2': PLUM2, 'Body3': PLUM, 'Body4': HAZ},
    },
}
POD = [(0.0, 0.0), (0.1, 0.5), (0.35, 0.86), (0.7, 1.0), (1.05, 0.9), (1.4, 0.58), (1.62, 0.25), (1.72, 0.0)]


def trefoil(f, k, r0, r1, th, disc=None, rot=D(90)):
    """radiation trefoil in the local XY plane (faces +Z): 3 sector blades + optional dark disc behind"""
    if disc: f.cyl(disc, (0, 0, -th), r1 * 1.12, th, n=12) if False else None
    for i in range(3):
        a = rot + 2 * math.pi * i / 3; pts = []
        for t in range(5):
            b = a - D(30) + D(60) * t / 4
            for r in (r0, r1):
                for z in (-th / 2, th / 2): pts.append((r * math.cos(b), r * math.sin(b), z))
        f.hull(k, pts)
    f.hull(k, [(r0 * 0.6 * math.cos(2 * math.pi * i / 8), r0 * 0.6 * math.sin(2 * math.pi * i / 8), z) for i in range(8) for z in (-th / 2, th / 2)])


def badge(x, c, M, s, k=B4, bg=DK):
    f = x.sub(M, c)
    f.hull(bg, [(s * math.cos(2 * math.pi * i / 10), s * math.sin(2 * math.pi * i / 10), z) for i in range(10) for z in (0.0, 0.05)])
    trefoil(f.sub(None, (0, 0, 0.07)), k, 0.2 * s, 0.85 * s, 0.05)
    return f


def pod(x, R, c, M, s, k=B3, band=(B4, DK), glow=True, w=0.55):
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(y * s, r * s * w) for (y, r) in POD], n=10, lobes=6, dent=0.1)
    torus(f, band[0], (0, 0.72 * s, 0), w * s, 0.07 * s, n=12, m=6, kinds=band)
    if glow and R.at(2):
        for i in range(4):
            a = 2 * math.pi * i / 4 + 0.4; y = (0.35 + 0.2 * (i % 2)) * s; r = w * 0.9 * s
            f.bc(GL, (r * math.cos(a), y, r * math.sin(a)), 0.05 * s + 0.02)
    return f


def drip(x, k, top, L, r=0.07):
    x.st(k, top, (top[0], top[1] - L, top[2]), r * 1.2, r * 1.2)
    puff(x, k, (top[0], top[1] - L - r * 0.5, top[2]), r * 1.5, n=6)


def trefoil_leaf(x, k, base, M, s, rim=B3, rib=None):
    f = x.sub(M, base)
    for i, a in enumerate((-55, 0, 55)):
        vleaf(f, k, D(a), (0, 0.02 * (i % 2), 0), 0.75 * s, 0.68 * s, rise=0.12, droop=0.15, th=0.08, n=4, r0=0.05, tipk=rim, rib=rib,
              shape=lambda t: 0.35 + 0.65 * math.sin(math.pi * min(1.0, 0.25 + 0.8 * t)))
    f.cyl(rim, (0, 0.0, 0), 0.12 * s, 0.1, n=6)
    return f


def legs(x, R):                                   # POT: hazard barrel, ridges, black stripes, goo spill
    prof = [(0.0, 1.12, B), (0.3, 1.18, B), (1.3, 1.26, B), (2.56, 1.28, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.22, rim_out=0.1, band=1.3, clumps=B3)
    for y in (0.35, 2.3): x.hring(B2, y - 0.07, y + 0.07, 1.14, 1.32, 12)
    for f in x.around(6, -86, 86):                                           # diagonal hazard stripes
        f.st(B2, (1.27, 1.72, -0.2), (1.27, 2.12, 0.16), 0.17, 0.06, up=(1, 0, 0))
        f.st(B2, (1.25, 0.55, -0.2), (1.25, 0.95, 0.16), 0.17, 0.06, up=(1, 0, 0))
    badge(x, (0.0001, 1.3, 1.29), None, 0.34, k=B, bg=B2) if False else None
    g = x.sub(Ry(-D(90)))
    f = g.sub(Ry(D(90)), (1.29, 1.3, 0.0))
    f.hull(B2, [(0.36 * math.cos(-math.pi / 2 + math.pi * i / 6), 0.36 * math.sin(-math.pi / 2 + math.pi * i / 6), z) for i in range(7) for z in (0.0, 0.05)])
    for (a, L) in ((0.0, 0.85), (-50.0, 0.0)):
        pass
    tf = f.sub(None, (0, 0, 0.07))
    for i in range(3):                                                       # half trefoil (mirrored -> full)
        a = D(90) + 2 * math.pi * i / 3; pts = []
        for t in range(5):
            b = a - D(30) + D(60) * t / 4; cb = math.cos(b)
            for r in (0.07, 0.3):
                px = max(0.0, r * cb)
                for z in (-0.025, 0.025): pts.append((px, r * math.sin(b), z))
        if max(p[0] for p in pts) > 0.02: tf.hull(B, pts)
    for f2, L in zip(x.around(4, -70, 70), (0.5, 0.8, 0.35, 0.65)):         # goo spilling over the rim
        f2.st(B3, (1.36, 2.82, 0), (1.36, 2.82 - L, 0), 0.16, 0.08, up=(1, 0, 0))
        puff(f2, B3, (1.38, 2.78 - L, 0), 0.1, n=6)
    x.hring(B3, 2.62, 2.74, 0.0, 1.16, 12)


def torso(x, R):                                  # STEM: plum stalk with lime nodes and glowing blisters
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B2), n=8, collar=B3)
    for y in (3.3, 4.2, 5.1): x.ring(B3, (0, y, 0), 0.3, 0.44, 0.12, n=8)
    for i, (a, y) in enumerate(((0.7, 2.95), (2.6, 3.75), (4.6, 4.6), (1.5, 5.45))):
        puff(x, GL if R.at(2) and i % 2 == 0 else B3, (0.38 * math.cos(a), y, 0.38 * math.sin(a)), 0.13, ry=0.16, n=8)
    for (a, y, s) in ((1.0, 3.0, 0.6), (3.8, 4.0, 0.55)):
        trefoil_leaf(x, B, (0.32 * math.cos(a), y, 0.32 * math.sin(a)), Ry(-a) @ Rz(D(35)), s)


def head(x, R):                                   # BLOOM: lime pod bursting from a plum husk, atom orbits
    neck(x, R, B)
    petal_ring(x, (0, 6.3, 0), None, 6, 0.45, 0.85, 0.62, kinds=(B, B2), th=0.09, cup=0.15, rot=0.3, tipk=B3, seg=3)
    pod(x, R, (0, 6.28, 0), None, 1.1, glow=True, w=0.98)
    badge(x, (0, 7.15, 1.02), Rx(D(-8)), 0.36)
    for (M, kk) in ((Rx(D(-16)), B2), (Rz(D(10)) @ Rx(D(18)), B4)):
        torus(x, GL if R.at(2) and kk == B2 else kk, (0, 7.38, 0), 1.62, 0.055, M=M, n=20, m=5)
        f = x.sub(M, (0, 7.38, 0))
        for i in range(3):
            a = 2 * math.pi * i / 3 + (0.5 if kk == B4 else 0.0)
            puff(f, B3, (1.62 * math.cos(a), 0, 1.62 * math.sin(a)), 0.13, n=6)
    for (a, L) in ((0.9, 0.35), (2.5, 0.5), (4.3, 0.3)):
        drip(x, B3, (0.6 * math.cos(a), 6.6, 0.6 * math.sin(a)), L, 0.05)
    if R.at(2): motes(x, (0, 7.3, 0), 1.95, 16, (GL, B3, AC), seed=31, size=0.065, yr=0.8, shard=True)


def arms(x, R):                                   # LEAVES: trefoil leaves on a plum runner
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    x.tube(B, [to, (1.5, 5.6, 0.1), (1.95, 5.35, 0.15)], 0.07, 0.05)
    trefoil_leaf(x, B, (1.95, 5.35, 0.15), Rz(D(-12)) @ Rx(D(25)), 1.25, rib=GL if R.at(2) else B3)
    trefoil_leaf(x, B2, (1.2, 5.62, -0.1), Ry(D(-40)) @ Rz(D(20)) @ Rx(D(-20)), 0.9)
    for (p, L) in (((2.5, 5.05, 0.3), 0.3), ((2.25, 5.0, -0.2), 0.45)):
        drip(x, B3, p, L, 0.045)
    if R.at(2): motes(x, (2.1, 5.7, 0.1), 0.75, 7, (GL, B3), seed=6, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging lime pods with hazard bands
    to = twig(x, R, B, to=(1.3, 6.5, 0.0))
    x.tube(B, [to, (1.95, 6.65, 0.05), (2.5, 6.45, 0.05)], 0.07, 0.05)
    for (p, s) in (((1.3, 6.5, 0.0), 0.62), ((1.95, 6.65, 0.05), 0.52), ((2.5, 6.45, 0.05), 0.58)):
        bot = hang(x, B, p, 0.15, 0.05)
        pod(x, R, bot, Rz(D(180)), s)
        drip(x, B3, (bot[0], bot[1] - 1.72 * s + 0.05, bot[2]), 0.16, 0.04)
    if R.at(2): motes(x, (1.9, 5.3, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: trefoil of three yellow fan-leaves around a glowing ball
    frond_mount(x, R, B)
    fan(x, B, (0, 4.9, -1.15), 5, 1.3, 0.36, 50, 130, rib=B3, tipk=B2, th=0.07, seg=5, kinds=(B, B2), dz=-0.06)
    f = x.sub(None, (0, 5.4, -1.42))
    for i in range(3):
        a = D(90) + 2 * math.pi * i / 3
        vleaf(f, B4, 0, (0, 0, 0.04 * i), 0.78, 0.85, rise=0.0, droop=0.0, th=0.07, n=4, r0=0.22, tipk=B3, rib=DK,
              M=Rz(a) @ Rx(D(90)), shape=lambda t: 0.3 + 0.7 * math.sin(math.pi * min(1.0, 0.3 + 0.75 * t)))
    puff(f, GL if R.at(2) else B3, (0, 0, 0.12), 0.24, n=8)
    if R.at(2): motes(x, (0, 5.7, -1.3), 0.7, 9, (GL, B3), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: tendrils strung with glowing beads and pods
    s = vine_root(x, R, B)
    for (pts, end) in (([s, (1.4, 6.6, -1.2), (2.4, 7.2, -1.45)], (3.2, 6.9, -1.6)),
                       ([s, (1.3, 5.3, -1.3), (2.2, 4.6, -1.5)], (2.9, 4.4, -1.6))):
        P = list(pts) + [end]
        x.tube(B, P, 0.06, 0.04, seg=10)
        c = crv(P, 9)
        for i in range(1, 10, 2):
            puff(x, GL if (R.at(2) and i % 4 == 1) else B3, tuple(c[i] + Vector((0, 0.1, 0))), 0.11, n=6)
        for i in (4, 8):
            trefoil_leaf(x, B2, tuple(c[i]), Rz(D(-20)) @ Rx(D(30)), 0.6)
        pod(x, R, end, Rz(D(170)), 0.42)
    if R.at(2): motes(x, (2.3, 6.0, -1.4), 0.8, 8, (GL, B3, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: lime pod seed in a spinning electron orbit
    seed_base(x, R, DK)
    pod(x, R, (0, -0.62, 0), None, 0.95, k=B, band=(B4, DK))
    badge(x, (0, 0.02, 0.5), None, 0.24)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    torus(x, 'Ring1', (0, 0, 0), 1.18, 0.06, M=Rx(D(90)), n=18, m=5, kinds=('Ring1',))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.3
        puff(x, 'Ring2', (1.18 * math.cos(a), 1.18 * math.sin(a), 0), 0.15, n=6)
