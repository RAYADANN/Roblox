# GEODE - Bricked components (rank 21, T3 top tier), seed Bricked (T3).
# Idea: GEODE CRYSTAL CACTUS (plant first: a ribbed barrel cactus whose cracked stone skin reveals amethyst geode
# crystals). Pot = rough stone geode-half pot with orange agate bands and crystals breaking out of the rim; stem = ribbed
# stone barrel cactus with quartz spine tufts and crystal clusters bursting from cracks; bloom = cracked-open geode cup
# (stone shell, agate rim band, amethyst lining) erupting into a tall crystal crown with quartz tips, glowing heart,
# floating shard halo + orbit (T3); leaves = amethyst opuntia pads with quartz spines + crystal tips; fruits = split
# geode eggs with crystal hearts; frond = crystal fan from a stone; vines = crystal-spiked stone cactus limbs.
# Seed = split geode egg + spinning crystal ring. Differs from jewel (cut gems + gold) / glacier (ice): raw stone + amethyst.
import math, random
from mathutils import Vector, Matrix
from pbase import *

AMETH, STONE, QUARTZ, AGATE = (0.62, 0.30, 0.92), (0.55, 0.50, 0.47), (0.93, 0.89, 1.0), (1.0, 0.56, 0.28)
THEME = {
    'name': 'geode',
    'colors': {'Body': AMETH, 'Body2': STONE, 'Body3': QUARTZ, 'Body4': AGATE, 'Dark': (0.10, 0.08, 0.12),
               'Ring1': AMETH, 'Ring2': QUARTZ},
    'slot_colors': {
        'legs': {'Body': STONE, 'Body2': AGATE, 'Body3': AMETH, 'Body4': QUARTZ},
        'torso': {'Body': STONE, 'Body2': AMETH, 'Body3': QUARTZ, 'Body4': AGATE},
        'core': {'Body': STONE, 'Body2': AMETH, 'Body3': QUARTZ, 'Body4': AGATE},
    },
}
EGG = [(0.0, 0.0), (0.15, 0.62), (0.4, 0.9), (0.65, 0.88), (0.85, 0.66), (1.0, 0.3), (1.06, 0.0)]


def cluster(x, c, dirs, kinds, r=0.09, tipk=None):
    """crystal cluster: dirs = [(dx, dy, dz, L)], hexagonal shards from c; tipk = quartz cap on the longest"""
    c = Vector(c)
    for i, (dx, dy, dz, L) in enumerate(dirs):
        d = Vector((dx, dy, dz)).normalized(); k = kinds[i % len(kinds)]
        x.shard(k, tuple(c - d * 0.05), tuple(c + d * L), r * (0.7 + 0.5 * L), n=6, tip=0.3, rot=0.3 * i)


def fan_dirs(n, spread, L0, L1, seed, tilt=(0, 1, 0)):
    rnd = random.Random(seed); out = []
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.3, 0.3); s = spread * (0.4 + 0.6 * ((i * 7) % n) / n)
        out.append((math.cos(a) * s + tilt[0], tilt[1], math.sin(a) * s + tilt[2], rnd.uniform(L0, L1)))
    return out


def legs(x, R):                                   # POT: rough stone pot + agate bands + rim crystals
    prof = [(0.0, 0.98, B), (0.3, 1.14, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B, soil=DK, n=10, rim_h=0.26, rim_out=0.1, band=0.45, clumps=B3)
    for y, r in ((1.05, 1.17), (1.65, 1.21)): x.hring(B2, y - 0.07, y + 0.07, r - 0.04, r + 0.04, 10)
    for i, f in enumerate(x.around(5, -80, 80)):                              # stone knobs
        puff(f, B, (1.2, 0.55 + 0.35 * (i % 2), 0), 0.17, ry=0.13, n=6)
    for (a, y, L) in ((-40, 2.3, 0.45), (25, 2.32, 0.55), (70, 2.28, 0.4)):    # crystals breaking out of the rim
        f = x.around(1, a, a)[0]
        cluster(f, (1.18, y, 0), [(0.4, 1.0, 0.0, L), (0.5, 0.8, 0.35, L * 0.7), (0.45, 0.8, -0.4, L * 0.6)], (B3, B4), r=0.07)


def torso(x, R):                                  # STEM: ribbed stone barrel cactus + crystal cracks
    lathe(x, B, (0, 2.5, 0), [(0.0, 0.5), (0.8, 0.6), (2.0, 0.55), (3.0, 0.42), (3.4, 0.36)], n=10, lobes=8, dent=0.16, kinds=(B, B))
    x.cyl(DK, (0, COLLAR_Y, 0), 0.40, 0.22, n=8)
    stem(x, R, [(0, 5.6, 0), (0, 5.95, 0)], 0.32, 0.3, kinds=(B,), n=8, collar=B2, veins=False)
    for (a, y) in ((0.6, 3.3), (2.5, 4.1), (4.3, 3.7), (1.5, 4.9), (5.4, 5.0)):
        p = (0.52 * math.cos(a), y, 0.52 * math.sin(a))
        cluster(x, p, [(math.cos(a), 0.6, math.sin(a), 0.35), (math.cos(a + 0.4), 1.0, math.sin(a + 0.4), 0.28), (math.cos(a - 0.4), 0.2, math.sin(a - 0.4), 0.24)], (B2, B2, B3), r=0.06)
    for i in range(8):                                                       # quartz spine tufts on the ribs
        a = 2 * math.pi * i / 8 + math.pi / 8 * 0
        for y in ((3.0, 4.5) if i % 2 else (3.75, 5.2)):
            r = 0.6 - 0.05 * (y - 2.5)
            p = Vector((r * math.cos(a), y, r * math.sin(a)))
            x.shard(B3, tuple(p), tuple(p + Vector((math.cos(a) * 0.2, 0.1, math.sin(a) * 0.2))), 0.035, n=4, tip=0.6)
    if R.at(1):
        for (a, y) in ((0.6, 3.3), (2.5, 4.1), (1.5, 4.9)): puff(x, GL, (0.5 * math.cos(a), y, 0.5 * math.sin(a)), 0.08, n=6)


def head(x, R):                                   # BLOOM: cracked geode cup erupting into a crystal crown
    neck(x, R, B2)
    lathe(x, B2, (0, 6.2, 0), [(0.0, 0.3), (0.3, 0.75), (0.6, 1.05), (0.82, 1.22), (0.9, 1.24)], n=10, lobes=7, dent=0.1)   # stone shell
    x.ring(B4, (0, 7.08, 0), 1.08, 1.3, 0.12, n=14)                          # agate rim band
    x.ring(B3, (0, 7.17, 0), 0.98, 1.16, 0.08, n=14)                         # quartz lining
    lathe(x, B, (0, 6.95, 0), [(0.0, 1.0), (0.12, 0.98), (0.2, 0.0)], n=14)  # amethyst floor
    cluster(x, (0, 7.0, 0), [(0, 1, 0, 1.15), (0.3, 1, 0.1, 1.0), (-0.3, 1, -0.05, 0.98), (0.1, 1, -0.35, 0.95), (-0.1, 1, 0.35, 0.92)],
            (B, B, B3), r=0.17)
    cluster(x, (0, 7.0, 0), fan_dirs(12, 1.5, 0.85, 1.1, 5), (B, B, B3, B), r=0.14)
    for i in range(7):                                                       # rim crystals leaning out
        a = 2 * math.pi * i / 7 + 0.2; p = (0.95 * math.cos(a), 7.12, 0.95 * math.sin(a))
        cluster(x, p, [(math.cos(a), 0.9, math.sin(a), 0.78), (math.cos(a + 0.5), 0.5, math.sin(a + 0.5), 0.5)], (B, B3), r=0.1)
    puff(x, GL, (0, 7.3, 0), 0.22, n=8)
    if R.at(2):
        for i in range(5):
            a = 2 * math.pi * i / 5; x.shard(GL, (0.25 * math.cos(a), 7.12, 0.25 * math.sin(a)), (0.45 * math.cos(a), 7.6, 0.45 * math.sin(a)), 0.05, n=4, tip=0.4)
    if R.at(3):
        orbit(x, (0, 7.5, 0), 1.88, 10, M=Rx(D(12)), kinds=(GL, B3, AC), size=0.085, shard=True)
        for i in range(5):                                                   # floating shard halo
            a = 2 * math.pi * i / 5 + 0.6; p = Vector((0.75 * math.cos(a), 7.95, 0.75 * math.sin(a)))
            x.shard((GL, B, AC)[i % 3], tuple(p - Vector((0, 0.1, 0))), tuple(p + Vector((0, 0.18, 0))), 0.06, n=4, tip=0.4, btip=0.3)


def arms(x, R):                                   # LEAVES: amethyst opuntia pads with quartz spines
    petiole(x, R, B2, to=(0.65, 5.45, 0.1))
    for (c, r, ry, tilt, sz) in (((1.4, 5.15, 0.15), 0.5, 0.7, -55, 0.9), ((2.15, 4.45, 0.25), 0.36, 0.5, -110, 0.7), ((1.85, 5.85, 0.1), 0.28, 0.38, -20, 0.55)):
        M = Rz(D(tilt)) @ Matrix.Diagonal((1.0, 1.0, 0.36))
        puff(x, B2, c, r, ry=ry, n=10, M=M)
        x.sub(Rz(D(tilt)), c).st(B, (0, -ry * 0.6, 0.2 * r), (0, ry * 0.6, 0.2 * r), 0.07, 0.04, up=(0, 0, 1))
        f = x.sub(Rz(D(tilt)), c)
        for (u, v) in ((0.0, 0.45), (0.3, 0.1), (-0.3, 0.1), (0.2, -0.4), (-0.2, -0.4)):
            q = (u * r, v * ry, 0.21 * r)
            puff(f, B3, q, 0.05 * sz, n=5); f.shard(B3, q, (q[0] * 1.1, q[1] + 0.05, q[2] + 0.18 * sz), 0.025, n=4, tip=0.6)
        cluster(f, (0, ry * 0.92, 0), [(0, 1, 0.1, 0.3 * sz), (0.4, 1, 0, 0.22 * sz), (-0.4, 1, 0, 0.2 * sz)], (B3, B), r=0.05)
    x.tube(B2, [(0.65, 5.45, 0.1), (1.0, 5.3, 0.12), (1.2, 5.2, 0.14)], 0.07, 0.06)
    if R.at(2): x.st(GL, (1.45, 4.75, 0.38), (1.45, 5.6, 0.38), 0.05, 0.03, up=(0, 0, 1))
    if R.at(3): motes(x, (2.1, 5.5, 0.3), 0.55, 6, (GL, AC), seed=5, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: split geode eggs with crystal hearts
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.9, 0.38), ((2.4, 6.55, 0.05), 0.74, 0.31)):
        b = hang(x, B2, p, 0.12, 0.04)
        f = x.sub(Rx(D(35)), (b[0], b[1] - h * 0.55, b[2]))               # opening tilted toward the front
        lathe(f, B2, (0, -h * 0.45, 0), [(y * h * 0.94, q * r) for (y, q) in EGG[:4]] + [(0.62 * h, r * 0.86)], n=10, lobes=5, dent=0.08)
        f.ring(B4, (0, 0.17 * h, 0), r * 0.7, r * 0.9, 0.06, n=10)
        f.ring(B3, (0, 0.19 * h, 0), r * 0.55, r * 0.72, 0.05, n=10)
        cluster(f, (0, 0.14 * h, 0), [(0, 1, 0, 0.32 * h / 0.9), (0.4, 1, 0.2, 0.25), (-0.4, 1, -0.1, 0.24), (0.1, 1, -0.45, 0.22)], (B, B, B3), r=0.06)
        if R.at(2): puff(f, GL, (0, 0.2 * h, 0), r * 0.25, n=6)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: crystal fan from a stone
    frond_mount(x, R, B2)
    c = Vector((0, 4.7, -1.3))
    x.tube(B2, [(0, 4.85, -0.95), tuple(c)], 0.12, 0.12)
    puff(x, B2, tuple(c), 0.38, ry=0.32, n=8)
    for i in range(7):
        a = D(40 + 100 * i / 6); L = 1.4 + 0.75 * math.sin(math.pi * i / 6)
        d = Vector((math.cos(a) * 0.55, math.sin(a), -0.08 * (i % 2))).normalized()
        x.shard(B if i % 2 == 0 else B3, tuple(c + d * 0.1), tuple(c + d * L), 0.14 + 0.05 * (i % 2 == 0), n=6, tip=0.25, rot=0.2 * i)
    if R.at(2):
        for i in (1, 3, 5):
            a = D(40 + 100 * i / 6); d = Vector((math.cos(a) * 0.55, math.sin(a), 0.15)).normalized()
            x.shard(GL, tuple(c + d * 0.2), tuple(c + d * 1.0), 0.06, n=4, tip=0.4)
    if R.at(3): orbit(x, (0, 5.6, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: crystal-spiked stone cactus limbs
    s = vine_root(x, R, B2)
    for (pts, sc) in (([s, (1.4, 6.3, -1.1), (2.2, 6.75, -1.35), (2.75, 7.0, -1.5)], 1.0),
                      ([s, (1.3, 5.1, -1.3), (2.1, 4.55, -1.5), (2.7, 4.35, -1.6)], 0.85)):
        c = crv(pts, 8)
        x.trunk(B2, [tuple(p) for p in pts], 0.17 * sc, 0.12 * sc, n=6, step=0.22)
        for i in (2, 4, 6):
            p = c[i]; d = (c[i + 1] - c[i - 1]).normalized(); up = (Vector((0, 1, 0)) - d * d.y).normalized()
            cluster(x, tuple(p), [tuple(up) + (0.32 * sc,), tuple(up + d * 0.5) + (0.24 * sc,)], (B, B3), r=0.06)
        e = c[-1]; d = (c[-1] - c[-2]).normalized()
        cluster(x, tuple(e), [tuple(d + Vector((0, 0.4, 0))) + (0.5 * sc,), tuple(d + Vector((0, 1.0, 0.2))) + (0.36 * sc,), tuple(d + Vector((0, -0.4, 0.2))) + (0.3 * sc,)], (B, B, B3), r=0.08)
        if R.at(2): puff(x, GL, tuple(e), 0.08, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: split geode egg + spinning crystal ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(y * 2.3, q * 0.8) for (y, q) in EGG[:4]] + [(1.5, 0.7)], n=12, lobes=6, dent=0.08)
    x.ring(B4, (0, 0.5, 0), 0.52, 0.72, 0.08, n=12)
    x.ring(B3, (0, 0.53, 0), 0.4, 0.55, 0.06, n=12)
    cluster(x, (0, 0.45, 0), [(0, 1, 0, 0.9), (0.4, 1, 0.2, 0.62), (-0.4, 1, -0.1, 0.6), (0.1, 1, -0.45, 0.55), (-0.2, 1, 0.45, 0.5)], (B2, B2, B3), r=0.11)
    if R.at(1): puff(x, GL, (0, 0.62, 0), 0.18, n=8)
    for i in range(8):                                                       # Ring1 crystals in the XY plane
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0))
        x.shard('Ring1' if i % 2 else 'Ring2', tuple(d * 0.98), tuple(d * 1.38), 0.08, n=6, tip=0.35, btip=0.25)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
