# JEWEL - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: GEM FLOWER WITH JEWEL BUDS (plant first: a crystal lotus whose petals are long faceted gem shards and whose heart
# is a brilliant-cut diamond in a gold prong setting; buds are gold-capped jewels). Pot = deep amethyst geode pot with
# crystal clusters, gold rim and inset pink gems; stem = amethyst stalk with gold rings and diamond thorns; bloom = two
# rings of gem petals (amethyst outer, pink inner) on a gold tiara calyx, tilted brilliant diamond with gold prongs,
# glowing inner shards, orbiting gem shards (T3); leaves = faceted amethyst blade leaves with diamond cores and gold
# midribs; fruits = hanging gold-capped jewel buds; frond = crystal tiara fan; vines = gold vines with gem beads and a
# crystal blossom. Seed = brilliant-cut diamond in gold prongs + spinning gem ring.
# Differs from ruby (red faceted rose) / glacier (ice fern): diamond + amethyst + pink + gold, cut gems on gold settings.
import math
from mathutils import Vector, Matrix
from pbase import *

DIAMOND, AMETHYST, GOLD, PINK, DEEP = (0.78, 0.95, 1.0), (0.58, 0.24, 0.92), (1.0, 0.78, 0.22), (1.0, 0.38, 0.68), (0.36, 0.14, 0.60)
THEME = {
    'name': 'jewel',
    'colors': {'Body': DIAMOND, 'Body2': AMETHYST, 'Body3': GOLD, 'Body4': PINK, 'Dark': (0.10, 0.06, 0.16),
               'Ring1': PINK, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': DEEP, 'Body2': AMETHYST, 'Body3': GOLD, 'Body4': PINK},
        'torso': {'Body': DEEP, 'Body2': AMETHYST, 'Body3': GOLD, 'Body4': DIAMOND},
    },
}
FACE = Rx(D(90))
CUT = [(0.0, 0.0), (0.55, 0.62), (0.63, 0.62), (0.86, 0.42), (0.87, 0.0)]     # brilliant cut: culet -> girdle -> table


def brilliant(x, R, c, s, M=None, k=B, prong=B3, glow=True):
    """brilliant-cut gem along local +Y of (M, c): culet at c, table on top; gold prongs + setting ring"""
    lathe(x, k, c, [(y * s, r * s) for (y, r) in CUT], n=8, M=M, rot=math.pi / 8)
    f = x.sub(M, c)
    torus(f, prong, (0, 0.52 * s, 0), 0.6 * s, 0.05 * s + 0.02, n=8, m=4)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2; ca, sa = math.cos(a), math.sin(a)
        f.st(prong, (0.5 * s * ca, 0.4 * s, 0.5 * s * sa), (0.62 * s * ca, 0.66 * s, 0.62 * s * sa), 0.07 * s + 0.02, 0.07 * s + 0.02)
        f.st(prong, (0.62 * s * ca, 0.66 * s, 0.62 * s * sa), (0.5 * s * ca, 0.74 * s, 0.5 * s * sa), 0.06 * s + 0.02, 0.06 * s + 0.02)
    if glow and R.at(1): f.cyl(GL, (0, 0.872 * s, 0), 0.22 * s, 0.02, n=8, rot=math.pi / 8)
    return f


def gem(x, k, a, b, r, n=4):
    """bipyramid jewel (octahedron for n=4) from a to b"""
    x.shard(k, a, b, r, n=n, tip=0.5, btip=0.5, rot=math.pi / n)


def legs(x, R):                                   # POT: amethyst geode pot + crystal clusters + gold rim + pink gems
    prof = [(0.0, 0.95, B), (0.3, 1.12, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=8, rim_h=0.26, rim_out=0.1, band=0.55, clumps=B2)
    for i, f in enumerate(x.around(5, -84, 84)):                             # facet bands + inset gems
        f.b(B3, 1.14, 1.24, 1.05, 1.15, -0.25, 0.25)
        if i % 2 == 0: gem(f, B4 if not R.at(2) else GL, (1.2, 1.65, 0), (1.42, 1.65, 0), 0.13, n=4)
        else: gem(f, B4, (1.2, 1.65, 0), (1.38, 1.65, 0), 0.09, n=4)
    for (px, pz, h, a, k) in ((0.55, 0.45, 0.3, 15, B2), (0.75, 0.2, 0.24, -20, B2), (0.4, -0.55, 0.28, 10, B4), (0.95, -0.3, 0.2, -25, B2)):
        x.shard(k, (px, SOIL_Y - 0.05, pz), (px + h * math.sin(D(a)), SOIL_Y + h, pz + 0.05), 0.11, n=6, tip=0.3)


def torso(x, R):                                  # STEM: amethyst stalk + gold rings + diamond thorns
    pts = [(0, 2.5, 0), (0.0, 3.6, 0.0), (0.0, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=6, collar=B3)
    for y in (3.3, 4.5, 5.5): x.ring(B3, (0, y, 0), 0.28, 0.42, 0.12, n=6)
    for i, y in enumerate((3.0, 3.9, 4.95)):
        a = D(30 + 120 * i); d = Vector((math.cos(a), 0, math.sin(a)))
        gem(x, B4, tuple(d * 0.3 + Vector((0, y, 0))), tuple(d * 0.68 + Vector((0, y + 0.2, 0))), 0.09, n=4)
        a2 = a + math.pi; d2 = Vector((math.cos(a2), 0, math.sin(a2)))
        x.shard(B4 if i == 1 else B4, tuple(d2 * 0.3 + Vector((0, y + 0.4, 0))), tuple(d2 * 0.55 + Vector((0, y + 0.6, 0))), 0.06, n=4, tip=0.5)


def head(x, R):                                   # BLOOM: crystal lotus + brilliant diamond
    neck(x, R, B3)
    x.cyl(B3, (0, 6.42, 0), 0.42, 0.18, n=8)
    for i in range(8):                                                       # gold tiara calyx
        a = 2 * math.pi * i / 8 + math.pi / 8; d = Vector((math.cos(a), 0, math.sin(a)))
        x.shard(B3, tuple(d * 0.42 + Vector((0, 6.48, 0))), tuple(d * 0.62 + Vector((0, 6.82, 0))), 0.07, n=4, tip=0.5)
    for i in range(8):                                                       # outer amethyst gem petals
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), 0, math.sin(a)))
        x.shard(B2, tuple(d * 0.32 + Vector((0, 6.58, 0))), tuple(d * 1.58 + Vector((0, 7.72, 0))), 0.17, n=6, tip=0.3, rot=0.2)
        if R.at(2): x.shard(GL, tuple(d * 0.36 + Vector((0, 6.66, 0))), tuple(d * 1.1 + Vector((0, 7.35, 0))), 0.07, n=4, tip=0.3)
    for i in range(8):                                                       # diamond petals between them
        a = 2 * math.pi * (i + 0.5) / 8; d = Vector((math.cos(a), 0, math.sin(a)))
        x.shard(B, tuple(d * 0.4 + Vector((0, 6.6, 0))), tuple(d * 1.32 + Vector((0, 7.12, 0))), 0.13, n=6, tip=0.3, rot=0.4)
        gem(x, B4, tuple(d * 0.5 + Vector((0, 6.56, 0))), tuple(d * 0.68 + Vector((0, 6.6, 0))), 0.07, n=4)
    for i in range(6):                                                       # inner pink petals
        a = 2 * math.pi * i / 6 + 0.26; d = Vector((math.cos(a), 0, math.sin(a)))
        x.shard(B4, tuple(d * 0.22 + Vector((0, 6.72, 0))), tuple(d * 0.9 + Vector((0, 7.92, 0))), 0.14, n=6, tip=0.3)
    brilliant(x, R, (0, 6.82, 0.12), 0.95, M=Rx(D(28)))
    if R.at(3):
        orbit(x, (0, 7.45, -0.2), 1.78, 10, M=Rx(D(12)), kinds=(GL, B4, AC, B), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: faceted amethyst blade + diamond core + gold midrib
    petiole(x, R, B3, to=(0.7, 5.55, 0.1))
    for (a, b, w, k, th) in (((0.75, 5.55, 0.12), (2.95, 4.95, 0.35), 0.95, B2, 0.1), ((0.85, 5.6, 0.12), (2.3, 5.2, 0.3), 0.5, B, 0.16)):
        x.blade(k, a, b, w, th=th, up=(0, 0.45, 1), mid=0.4, base=0.3)
    x.st(B3, (0.8, 5.58, 0.25), (2.55, 5.08, 0.42), 0.05, 0.05)
    x.blade(B2, (0.8, 5.7, 0.05), (1.95, 6.45, 0.0), 0.45, th=0.09, up=(0, 0.3, 1), mid=0.4)
    gem(x, B4 if not R.at(2) else GL, (1.6, 5.38, 0.32), (1.6, 5.38, 0.6), 0.1, n=4)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: gold-capped jewel buds
    to = twig(x, R, B3, to=(1.3, 6.55, 0.0))
    x.tube(B3, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r, k) in (((1.3, 6.55, 0.0), 0.95, 0.32, B4), ((2.4, 6.55, 0.05), 0.8, 0.27, B)):
        b = hang(x, B3, p, 0.1, 0.04)
        x.cyl(B3, (b[0], b[1] - 0.08, b[2]), r * 0.55, 0.14, n=6, r2=r * 0.35)
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            x.st(B3, (b[0] + r * 0.45 * math.cos(a), b[1] - 0.1, b[2] + r * 0.45 * math.sin(a)),
                 (b[0] + r * 0.8 * math.cos(a), b[1] - h * 0.35, b[2] + r * 0.8 * math.sin(a)), 0.05, 0.05)
        x.shard(k, (b[0], b[1] - 0.12, b[2]), (b[0], b[1] - h, b[2]), r, n=6, tip=0.55, btip=0.25, rot=0.26)
        if R.at(2): puff(x, GL, (b[0], b[1] - h * 0.38, b[2] + r * 0.62), r * 0.14, ry=r * 0.05, n=6, M=FACE)
    gem(x, B2, (1.9, 6.72, 0.05), (1.9, 6.98, 0.05), 0.09, n=4)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: crystal tiara fan
    frond_mount(x, R, B3)
    base = Vector((0, 4.85, -1.3))
    torus(x, B3, tuple(base), 0.55, 0.07, M=FACE, n=12, m=4, a0=0.0, a1=math.pi)
    for i, a in enumerate((90, 72, 108, 54, 126, 38, 142)):
        L = (2.05, 1.75, 1.75, 1.4, 1.4, 0.95, 0.95)[i]; d = Vector((math.cos(D(a)), math.sin(D(a)), 0))
        x.shard(B2 if i % 2 == 0 else B, tuple(base + d * 0.4 + Vector((0, 0, -0.06 * (i % 2)))), tuple(base + d * L), 0.15 if i < 3 else 0.12, n=6, tip=0.3)
    brilliant(x, R, tuple(base + Vector((0, -0.2, 0.08))), 0.42, M=FACE)
    if R.at(3): orbit(x, (0, 5.8, -1.5), 0.9, 7, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: gold vines with gem beads + crystal blossom
    s = vine_root(x, R, B3)
    for j, pts in enumerate(([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.05, 7.1, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.1, -1.6)])):
        c = crv(pts, 10)
        x.chain(B3, [tuple(p) for p in c], 0.07, 0.045, step=0.1)
        for t in (3, 6):
            p = c[t]; gem(x, B4 if t == 3 else B2, tuple(p + Vector((0, -0.05, 0))), tuple(p + Vector((0, -0.42, 0))), 0.09, n=4)
        e = c[10]
        for i in range(5):
            a = D(90 + 72 * i); d = Vector((math.cos(a), math.sin(a), 0.25))
            x.shard(B if i % 2 else B2, tuple(Vector(e)), tuple(Vector(e) + d * 0.42), 0.08, n=4, tip=0.4)
        gem(x, GL if R.at(2) else B4, tuple(Vector(e) + Vector((0, 0, 0.05))), tuple(Vector(e) + Vector((0, 0, 0.25))), 0.08, n=4)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: brilliant-cut diamond in gold prongs + gem ring
    seed_base(x, R, DK)
    brilliant(x, R, (0, -0.95, 0), 1.85, M=None, k=B)
    for i in range(8):                                                       # Ring1 gems in the XY plane
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0))
        gem(x, 'Ring1', tuple(d * 1.3 - Vector((0, 0, 0.14))), tuple(d * 1.3 + Vector((0, 0, 0.14))), 0.1 if i % 2 else 0.07, n=4)
    torus(x, 'Ring2', (0, 0, 0), 1.3, 0.04, M=Rx(D(90)), n=20, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
