# REACTOR - Bricked components (rank 21, T3 top tier), seed Bricked (T3).
# Idea: GLOWING CORE LOTUS (plant first, organic - no machine parts): a sacred lotus whose seed pod holds a floating
# glowing energy core. Pot = plum pot ringed with carved rose lotus petals + gold rim; stem = plum lotus stalk with gold
# nodes; bloom = three-layer rose/peach lotus (outer wide, inner cupped gold) over a plum calyx, gold seed pod with
# glowing seeds, a floating glow core with energy filaments, vertical halo behind + orbit (T3); leaves = round lotus pads
# with a dew core + small bud; fruits = upright gold lotus pods with glowing seeds; frond = lotus petal sunburst fan;
# vines = segmented lotus rhizome with pads and a closed glowing bud. Seed = lotus pod seed + spinning petal ring.
# Differs from isotope (green radioactive pods) / skipper (water lily pads) / pulsar (blue orchid): rose-plum-gold lotus core.
import math
from mathutils import Vector
from pbase import *

ROSE, PLUM, PEACH, GOLD = (0.98, 0.36, 0.62), (0.38, 0.10, 0.44), (1.0, 0.86, 0.72), (1.0, 0.76, 0.22)
THEME = {
    'name': 'reactor',
    'colors': {'Body': ROSE, 'Body2': PLUM, 'Body3': PEACH, 'Body4': GOLD, 'Dark': (0.08, 0.03, 0.10),
               'Ring1': ROSE, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': PLUM, 'Body2': GOLD, 'Body3': ROSE, 'Body4': PEACH},
        'torso': {'Body': PLUM, 'Body2': GOLD, 'Body3': ROSE, 'Body4': PEACH},
        'core': {'Body': GOLD, 'Body2': PLUM, 'Body3': ROSE, 'Body4': PEACH},
    },
}
FACE = Rx(D(90))


def seedpod(x, R, c, h, r, k=B4, holes=7, tilt=None):
    """lotus seed pod: inverted cone, flat top with glowing seeds (local +Y up)"""
    f = x.sub(tilt, c)
    lathe(f, k, (0, -h, 0), [(0.0, 0.08), (0.5 * h, r * 0.6), (0.92 * h, r), (h, r * 0.96)], n=10)
    for i in range(holes):
        if i == 0: p = (0, 0.01, 0)
        else:
            a = 2 * math.pi * (i - 1) / (holes - 1); p = (r * 0.58 * math.cos(a), 0.01, r * 0.58 * math.sin(a))
        puff(f, GL if R.at(1) else B2, p, r * 0.17, ry=r * 0.08, n=6)
    return f


def bud(x, c, h, r, M=None, k=B, k2=B3, tip=GL):
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(0.0, r * 0.4), (0.3 * h, r), (0.7 * h, r * 0.7), (h, 0.0)], n=8, lobes=4, dent=0.12, kinds=(k, k2))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        f.blade(k, (r * 0.7 * math.cos(a), 0.05, r * 0.7 * math.sin(a)), (r * 1.15 * math.cos(a), h * 0.75, r * 1.15 * math.sin(a)), r * 0.9,
                th=0.05, up=(math.cos(a), 0, math.sin(a)), mid=0.4)
    if tip: f.shard(tip, (0, h * 0.85, 0), (0, h * 1.12, 0), r * 0.2, n=4, tip=0.5)


def legs(x, R):                                   # POT: plum pot + carved rose petals + gold rim
    prof = [(0.0, 0.92, B), (0.3, 1.1, B), (1.5, 1.22, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.42, clumps=B3)
    for i, f in enumerate(x.around(5, -84, 84)):                              # petal relief row
        f.blade(B3, (1.15, 0.65, 0), (1.3, 2.35, 0), 0.62, th=0.08, up=(1, 0, 0), mid=0.5)
        f.blade(B4, (1.22, 0.9, 0), (1.32, 1.95, 0), 0.24, th=0.06, up=(1, 0, 0), mid=0.5)
    for f in x.around(4, -70, 70): puff(f, B2, (1.42, 2.66, 0), 0.07, n=6)


def torso(x, R):                                  # STEM: plum lotus stalk + gold nodes
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B), n=8, collar=B2)
    for y in (3.3, 4.5): x.ring(B2, (0, y, 0), 0.28, 0.42, 0.12, n=8)
    for (sd, y) in ((1, 3.85), (-1, 4.95)):
        x.st(B, (0.25 * sd, y - 0.15, 0.1), (0.55 * sd, y + 0.15, 0.2), 0.07, 0.07)
        bud(x, (0.6 * sd, y + 0.12, 0.22), 0.4, 0.13, k=B3, k2=B4, tip=GL if R.at(2) else None)


def head(x, R):                                   # BLOOM: three-layer lotus + floating glow core + halo
    neck(x, R, B2)
    x.cyl(B, (0, 6.45, 0), 0.32, 0.4, n=8, r2=0.42)
    petal_ring(x, (0, 6.78, 0), None, 6, 0.25, 0.75, 0.42, kinds=(B2,), th=0.08, cup=-0.18, rot=0.3, tipk=B)     # calyx
    petal_ring(x, (0, 7.0, 0), None, 10, 0.3, 1.38, 0.6, kinds=(B, B), th=0.1, cup=0.42, rot=0.0, seg=3, tipk=B3, rib=B3)
    petal_ring(x, (0, 7.1, 0), None, 8, 0.25, 1.0, 0.52, kinds=(B3, B), th=0.1, cup=0.78, rot=D(22), seg=3, tipk=B)
    petal_ring(x, (0, 7.2, 0), None, 6, 0.2, 0.62, 0.4, kinds=(B4,), th=0.09, cup=0.7, rot=D(10), seg=2, tipk=B3)
    seedpod(x, R, (0, 7.5, 0), 0.32, 0.36)
    puff(x, GL, (0, 7.88, 0), 0.24, n=10)                                    # floating glow core
    if R.at(2):
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3
            x.st(GL, (0.3 * math.cos(a), 7.55, 0.3 * math.sin(a)), (0.12 * math.cos(a + 0.6), 7.8, 0.12 * math.sin(a + 0.6)), 0.03, 0.03)
    if R.at(3):
        torus(x, GL, (0, 7.52, -0.75), 0.6, 0.055, M=FACE, n=16, m=4)            # vertical halo behind
        orbit(x, (0, 7.35, 0), 1.9, 10, M=Rx(D(12)), kinds=(GL, B4, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: round lotus pad + dew core + small bud
    petiole(x, R, B2, to=(0.7, 5.5, 0.1))
    x.tube(B2, [(0.7, 5.5, 0.1), (1.2, 5.45, 0.1), (1.7, 5.25, 0.1)], 0.08, 0.07)
    dish(x, B3, (1.75, 5.25, 0.1), Rz(D(-12)) @ Rx(D(18)), 1.12, 0.22, n=14, rings=3, th=0.08, kinds=(B3, B3, B), rib=B2)
    puff(x, GL if R.at(2) else B, (1.75, 5.32, 0.12), 0.13, n=6)
    x.tube(B2, [(0.75, 5.5, 0.15), (0.9, 5.8, 0.35), (0.95, 6.05, 0.4)], 0.05, 0.045)
    bud(x, (0.95, 6.05, 0.4), 0.42, 0.14, k=B, k2=B3, tip=GL if R.at(2) else None)
    if R.at(3): motes(x, (2.0, 5.7, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: upright gold lotus pods with glowing seeds
    to = twig(x, R, B2, to=(1.3, 6.2, 0.0))
    x.tube(B2, [to, (1.9, 6.1, 0.05), (2.4, 5.9, 0.05)], 0.07, 0.05)
    for (p, h, r, tl) in (((1.3, 6.55, 0.0), 0.42, 0.36, Rz(D(-10)) @ Rx(D(12))), ((2.4, 6.25, 0.05), 0.36, 0.3, Rz(D(-18)) @ Rx(D(12)))):
        x.st(B2, (p[0], p[1] - 0.7 if p[0] < 2 else p[1] - 0.4, p[2]), (p[0], p[1] - 0.3, p[2]), 0.07, 0.07)
        seedpod(x, R, p, h, r, tilt=tl)
        petal_ring(x, (p[0], p[1] - h - 0.02, p[2]), None, 5, 0.06, 0.32, 0.18, kinds=(B,), th=0.05, cup=-0.12, rot=0.4, seg=2)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: lotus petal sunburst fan
    frond_mount(x, R, B2)
    c = Vector((0, 4.95, -1.3))
    x.tube(B2, [(0, 4.9, -0.95), tuple(c)], 0.1, 0.1)
    for i in range(7):
        a = D(35 + 110 * i / 6); L = 1.45 + 0.45 * math.sin(math.pi * i / 6)
        d = Vector((math.cos(a) * 0.5, math.sin(a), 0)).normalized()
        k = B if i % 2 == 0 else B3
        x.blade(k, tuple(c), tuple(c + d * L + Vector((0, 0, -0.08 * (i % 2)))), 0.5, th=0.08, up=(0, 0, 1), mid=0.55)
        if R.at(2): x.st(GL, tuple(c + d * 0.3 + Vector((0, 0, 0.06))), tuple(c + d * (L * 0.75) + Vector((0, 0, 0.06))), 0.04, 0.03, up=(0, 0, 1))
    seedpod(x, R, tuple(c + Vector((0, 0, 0.1))), 0.2, 0.3, tilt=FACE)
    if R.at(3): orbit(x, (0, 5.4, -1.55), 0.85, 6, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: segmented lotus rhizome + pads + glowing bud
    s = vine_root(x, R, B2)
    for (pts, top) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.9, 6.95, -1.5)], True),
                       ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.95, 4.2, -1.6)], False)):
        c = crv(pts, 8)
        for i in range(8):
            a, b = c[i], c[i + 1]
            x.st(B3, tuple(a.lerp(b, 0.06)), tuple(a.lerp(b, 0.94)), 0.16, 0.16)
            x.cyl(B2, tuple(b), 0.11, 0.1, n=6) if i < 7 else None
        e = c[-1]
        if top: bud(x, tuple(e), 0.55, 0.18, k=B, k2=B3, tip=GL if R.at(2) else None)
        else: dish(x, B3, tuple(e + Vector((0, 0.06, 0))), Rx(D(12)), 0.5, 0.1, n=10, rings=2, th=0.06, kinds=(B3, B), rib=B2)
        dish(x, B, tuple(c[4] + Vector((0, 0.12, 0))), Rx(D(-10)), 0.34, 0.07, n=8, rings=2, th=0.05)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: lotus pod seed + spinning petal ring
    seed_base(x, R, DK)
    seedpod(x, R, (0, 0.75, 0), 1.6, 0.86, k=B, holes=7)
    puff(x, GL if R.at(2) else B2, (0, 0.95, 0), 0.2, n=8)
    petal_ring(x, (0, 0.0, 0), FACE, 8, 0.95, 0.42, 0.26, kinds=('Ring1',), th=0.07, cup=0.0, rot=0.2, seg=2)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=FACE, n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
