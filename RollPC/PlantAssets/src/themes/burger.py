# BURGER - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: BURGER-LAYER LETTUCE / TOMATO PLANT (plant first: a frilly lettuce rosette that blooms in burger layers).
# Pot = bottom-bun pot with a patty band, cheese drips and a lettuce skirt; stem = lime lettuce stalk with ruffled
# sheaths; bloom = big ruffled lettuce rosette carrying a stacked bloom: tomato-slice petal ring, melting cheese petals,
# grilled patty, sesame top-bun dome and a cocktail-pick flag, glowing sauce drips + orbiting sesame/onion ring (T3);
# leaves = big ruffled lettuce leaves with red veins; fruits = small cherry-tomato truss; frond = fan of ruffled lettuce
# with a tomato-slice hub; vines = tomato tendrils with onion rings and pickle slices. Seed = mini burger seed with a
# spinning onion ring (Ring1) and tomato slices (Ring2).
import math
from mathutils import Vector
from pbase import *

LET, TOM, CHEESE, BUN, PATTY, ONION, PICKLE = (0.70, 0.95, 0.25), (0.92, 0.18, 0.14), (1.0, 0.80, 0.15), \
    (0.95, 0.62, 0.26), (0.40, 0.21, 0.10), (0.98, 0.92, 0.78), (0.36, 0.52, 0.12)
THEME = {
    'name': 'burger',
    'colors': {'Body': LET, 'Body2': TOM, 'Body3': CHEESE, 'Body4': BUN, 'Dark': (0.30, 0.15, 0.07),
               'Ring1': ONION, 'Ring2': TOM},
    'slot_colors': {
        'legs': {'Body': BUN, 'Body2': PATTY, 'Body3': CHEESE, 'Body4': LET},
        'wings': {'Body': LET, 'Body2': TOM, 'Body3': ONION, 'Body4': PICKLE},
        'core': {'Body': BUN, 'Body2': TOM, 'Body3': CHEESE, 'Body4': LET},
    },
}
BUNTOP = [(0.0, 1.0), (0.25, 0.98), (0.5, 0.88), (0.75, 0.66), (0.92, 0.36), (1.0, 0.0)]


def ruffle(x, k, base, M, L, W, n=7, wave=18, rib=None, th=0.07, kinds=None):
    """ruffled lettuce leaf in frame (M, base): midrib along local +X, n transverse slats tilted alternately (wavy edge),
    face +Y"""
    f = x.sub(M, base)
    for i in range(n):
        t0 = i / n; t1 = (i + 1) / n; tm = (t0 + t1) / 2
        w = W * 0.5 * math.sin(math.pi * (0.12 + 0.8 * tm)) ** 0.7
        a = D(wave if i % 2 else -wave)
        kk = kinds[i % len(kinds)] if kinds else k
        g = f.sub(Rx(a), (L * tm, 0.012 * (i % 2), 0))
        g.hull(kk, [(dx, dy, dz) for dx in (-L / n * 0.62, L / n * 0.62) for dy in (-th / 2, th / 2) for dz in (-w, w)])
    if rib: f.st(rib, (0, 0.05, 0), (L * 0.85, 0.05, 0), 0.06, 0.06)
    return f


def tomato_slice(x, c, M, r, th=0.1, seeds=True):
    f = x.sub(M, c)
    f.cyl(B2, (0, 0, 0), r, th, n=10)
    f.ring(B, (0, 0.0, 0), r * 0.9, r * 0.97, th + 0.03, n=10)
    if seeds:
        for i in range(4):
            a = 2 * math.pi * i / 4 + 0.4
            puff(f, B3, (r * 0.5 * math.cos(a), th / 2 + 0.01, r * 0.5 * math.sin(a)), r * 0.14, ry=0.025, n=6)
    return f


def legs(x, R):                                   # POT: bottom-bun pot, patty band, cheese drips, lettuce skirt
    prof = [(0.0, 0.95, B), (0.3, 1.18, B), (0.9, 1.28, B), (1.25, 1.24, B), (1.3, 1.1, B2), (1.75, 1.18, B2), (1.8, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.2, rim_out=0.12, band=0.5, clumps=B3)
    x.hring(B2, 1.3, 1.75, 1.1, 1.32, n=12)                                     # grilled patty band
    for f in x.around(6, -82, 82):
        f.b(DK, 1.3, 1.34, 1.42, 1.48, -0.18, 0.18)
        f.b(DK, 1.3, 1.34, 1.58, 1.64, -0.18, 0.18)
    x.hring(B3, 1.76, 1.84, 1.18, 1.34, n=12)                                   # cheese layer + drips
    for f, L in zip(x.around(5, -75, 75), (0.5, 0.3, 0.7, 0.35, 0.55)):
        f.st(B3, (1.33, 1.8, 0), (1.33, 1.8 - L, 0), 0.2, 0.06, up=(1, 0, 0))
        puff(f, B3, (1.34, 1.78 - L, 0), 0.11, ry=0.08, n=6)
    for i, f in enumerate(x.around(7, -84, 84)):                                # lettuce skirt under the rim
        f.sub(Rz(D(-70 - 10 * (i % 2))), (1.3, 2.52, 0)).b(B4, 0.0, 0.32, -0.04, 0.04, -0.18, 0.18)
    if R.at(2):
        for f in x.around(4, -70, 70): puff(f, GL, (1.3, 0.62, 0), 0.07, n=6)


def torso(x, R):                                  # STEM: lettuce stalk with ruffled sheaths + tomato beads
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B), n=8, collar=B3)
    for i in range(5):
        a = D(90 + 72 * i)
        ruffle(x, B, (0.28 * math.cos(a), 2.65, 0.28 * math.sin(a)), Ry(-a) @ Rz(D(62)), 1.1, 0.55, n=5, wave=22)
    for (a, y) in ((0.6, 3.9), (2.7, 4.5), (4.6, 5.1)):
        puff(x, B2, (0.36 * math.cos(a), y, 0.36 * math.sin(a)), 0.14, n=8)


def head(x, R):                                   # BLOOM: lettuce rosette + stacked burger bloom
    neck(x, R, B)
    for i in range(8):                                                       # ruffled lettuce rosette
        a = D(90 + 45 * i + 22)
        ruffle(x, B, (0.3 * math.cos(a), 6.45 + 0.03 * (i % 2), 0.3 * math.sin(a)), Ry(-a) @ Rz(D(-6 if i % 2 else -16)),
               1.3, 0.9, n=6, wave=20, rib=GL if R.at(2) else None)
    for i in range(7):                                                       # tomato slice petals
        a = 2 * math.pi * i / 7
        tomato_slice(x, (0.9 * math.cos(a), 6.85, 0.9 * math.sin(a)), Ry(-a) @ Rz(D(-32)), 0.46, th=0.1, seeds=False)
    for i in range(4):                                                       # melting cheese petals
        a = D(45 + 90 * i); f = x.sub(Ry(-a), (0, 7.02, 0))
        f.b(B3, 0.0, 1.05, -0.04, 0.04, -0.6, 0.6)
        f.st(B3, (1.02, 0.0, 0.3), (1.22, -0.5, 0.3), 0.18, 0.07, up=(1, 0.3, 0))
        puff(f, B3, (1.24, -0.53, 0.3), 0.1, n=6)
        f.st(B3, (1.02, 0.0, -0.35), (1.1, -0.25, -0.35), 0.14, 0.07, up=(1, 0.3, 0))
    x.cyl(DK, (0, 7.18, 0), 0.95, 0.26, n=14)                                   # grilled patty
    lathe(x, B4, (0, 7.3, 0), [(y * 0.78, q * 1.02) for (y, q) in BUNTOP], n=14)   # sesame top bun
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.2; e = 0.35 + 0.35 * (i % 3) / 2
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        p = Vector((0, 7.3, 0)) + Vector((d.x * 1.0, d.y * 0.76, d.z * 1.0))
        puff(x, B3, tuple(p), 0.07, ry=0.035, n=6, M=d.to_track_quat('Y', 'Z').to_matrix())
    x.st(B4, (0.05, 7.9, 0.05), (0.08, 8.18, 0.05), 0.04, 0.04)                 # cocktail pick + flag
    x.b(B2, 0.1, 0.42, 7.98, 8.16, 0.03, 0.07)
    if R.at(2):
        for a in (0.4, 1.9, 3.3, 5.0):                                       # glowing sauce drips
            x.st(GL, (0.98 * math.cos(a), 7.32, 0.98 * math.sin(a)), (1.0 * math.cos(a), 7.0, 1.0 * math.sin(a)), 0.08, 0.06)
            puff(x, GL, (1.0 * math.cos(a), 6.97, 1.0 * math.sin(a)), 0.07, n=6)
    if R.at(3):
        orbit(x, (0, 7.65, 0), 1.55, 10, M=Rx(D(10)), kinds=(GL, B3, AC), size=0.07, shard=True)
        motes(x, (0, 7.4, 0), 1.75, 8, (GL, AC), seed=19, size=0.05, yr=0.5)


def arms(x, R):                                   # LEAVES: big ruffled lettuce leaves with red veins
    petiole(x, R, B, to=(0.6, 5.45, 0.05))
    ruffle(x, B, (0.6, 5.45, 0.08), Rz(D(-8)) @ Rx(D(70)), 1.6, 1.0, n=7, wave=20, rib=B2 if not R.at(2) else GL)
    ruffle(x, B, (0.6, 5.3, 0.02), Rz(D(-52)) @ Rx(D(76)), 1.2, 0.8, n=6, wave=22, rib=B2)
    if R.at(3): motes(x, (2.0, 5.2, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5)


def shoulders(x, R):                              # FRUITS: cherry-tomato truss
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.06, 0.05)
    for (p, r, L) in (((1.3, 6.55, 0.0), 0.3, 0.2), ((1.9, 6.72, 0.05), 0.24, 0.55), ((2.4, 6.55, 0.05), 0.28, 0.25)):
        b = hang(x, B, p, L, 0.04)
        c = (b[0], b[1] - r * 0.9, b[2])
        puff(x, B2, c, r, ry=r * 0.88, n=10)
        x.star(B, (b[0], b[1] - 0.02, b[2]), r * 0.6, th=0.05, n=5, M=Rx(D(90)))
        if R.at(2): puff(x, GL, (c[0] - r * 0.35, c[1] + r * 0.3, c[2] + r * 0.82), r * 0.15, n=6)
    if R.at(3): motes(x, (1.85, 5.7, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: fan of ruffled lettuce + tomato-slice hub
    frond_mount(x, R, B)
    for i, (a, L) in enumerate(((60, 1.45), (75, 1.85), (90, 2.05), (105, 1.85), (120, 1.45))):
        ruffle(x, B, (0, 4.75, -1.2 - 0.07 * (i % 2)), Rz(D(a)) @ Rx(D(90)), L, 0.9, n=6, wave=22, rib=GL if R.at(2) else B2)
    tomato_slice(x, (0, 4.75, -1.05), Rx(D(90)), 0.42, th=0.1)
    if R.at(3): orbit(x, (0, 5.9, -1.4), 0.8, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: tomato tendrils with onion rings + pickle slices
    s = vine_root(x, R, B)
    for (pts, j) in (([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.0, 7.2, -1.5)], 0), ([s, (1.3, 5.1, -1.3), (2.2, 4.4, -1.5), (2.9, 4.0, -1.6)], 1)):
        c = crv(pts, 10)
        x.chain(B, [tuple(p) for p in c], 0.08, 0.05, step=0.1)
        e = c[-1]
        curl = [tuple(e + Vector((0.3 * (1 - t) * math.cos(t * 7 + j), 0.3 * (1 - t) * math.sin(t * 7 + j), 0))) for t in [i / 8 for i in range(9)]]
        x.chain(B, curl, 0.05, 0.03, step=0.08)
        torus(x, B3, tuple(c[4]), 0.26, 0.07, M=Rx(D(80)) @ Rz(D(20)), n=12, m=5)
        x.cyl(B4, tuple(c[7] + Vector((0, 0.05, 0.05))), 0.24, 0.07, n=10)
        x.cyl(B, tuple(c[7] + Vector((0, 0.05, 0.05))), 0.18, 0.09, n=10)
        puff(x, B2, tuple(c[9] + Vector((0, -0.25, 0))), 0.16, n=8)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: mini burger seed + onion ring (Ring1) + tomato slices (Ring2)
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.05, 0.7), (0.3, 0.8), (0.45, 0.8), (0.5, 0.0)], n=14)
    x.cyl(DK, (0, -0.38, 0), 0.86, 0.26, n=14)
    x.cyl(B3, (0, -0.2, 0), 0.8, 0.06, n=4, rot=0.0)
    ruffle_ring = [D(45 * i) for i in range(8)]
    for a in ruffle_ring:
        ruffle(x, B4, (0.4 * math.cos(a), -0.12, 0.4 * math.sin(a)), Ry(-a) @ Rz(D(-10)), 0.55, 0.45, n=4, wave=24)
    x.cyl(B2, (0, -0.05, 0), 0.78, 0.1, n=12)
    lathe(x, B, (0, 0.02, 0), [(y * 1.05, q * 0.86) for (y, q) in BUNTOP], n=14)
    for i in range(7):
        a = 2 * math.pi * i / 7; e = 0.4 + 0.3 * (i % 2)
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        puff(x, B3, tuple(Vector((0, 0.02, 0)) + Vector((d.x * 0.85, d.y * 1.03, d.z * 0.85))), 0.07, ry=0.035, n=6, M=d.to_track_quat('Y', 'Z').to_matrix())
    if R.at(1): x.ring(GL, (0, -0.55, 0), 0.8, 0.88, 0.05, n=14)
    torus(x, 'Ring1', (0, 0, 0), 1.2, 0.1, M=Rx(D(90)), n=18, m=6)
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.4
        disc(x, 'Ring2', (1.2 * math.cos(a), 1.2 * math.sin(a), 0.0), Rx(D(90)), 0.22, 0.07, n=10)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
