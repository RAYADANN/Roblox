# ROOSTER - Blackhat components (rank 14, T2 + extra glow: near the top), seed Kernel (rank 12, T2).
# Idea: cockscomb celosia. Plant first: a real crested celosia (fasciated velvet fan crest with wavy folds and rounded
# lobes on the top edge, lance leaves with red midribs, feathery plume-celosia flames) where the crest IS a rooster's
# comb: glowing eyes, yellow beak and red wattles at its base. Bold silhouette: wide fan crest, arching iridescent
# tail-feather frond behind, floating embers + feathers (Blackhat). Pot = straw nest with eggs.
import math
from mathutils import Vector
from pbase import *

CREST, CREST2, FOLD, PLUME, YEL, TEAL, TEAL2, COPPER, LEAF, LEAF2, STRAW, STRAW2, EGG, INK = (0.92, 0.10, 0.22), (1.0, 0.34, 0.52), \
    (0.66, 0.04, 0.18), (1.0, 0.58, 0.10), (1.0, 0.84, 0.22), (0.06, 0.56, 0.56), (0.10, 0.36, 0.46), (0.80, 0.40, 0.14), \
    (0.22, 0.58, 0.26), (0.36, 0.72, 0.30), (0.90, 0.72, 0.36), (0.70, 0.50, 0.22), (1.0, 0.95, 0.84), (0.14, 0.08, 0.10)
THEME = {
    'name': 'rooster', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': CREST, 'Body3': PLUME, 'Body4': YEL, 'Dark': INK, 'Ring1': TEAL, 'Ring2': COPPER},
    'slot_colors': {
        'legs': {'Body': STRAW, 'Body2': STRAW2, 'Body3': EGG, 'Body4': CREST},
        'torso': {'Body': LEAF, 'Body2': FOLD, 'Body3': CREST, 'Body4': LEAF2},
        'head': {'Body': CREST, 'Body2': CREST2, 'Body3': FOLD, 'Body4': YEL},
        'arms': {'Body': LEAF, 'Body2': CREST, 'Body3': LEAF2, 'Body4': CREST2},
        'shoulders': {'Body': LEAF, 'Body2': PLUME, 'Body3': YEL, 'Body4': CREST},
        'reactor': {'Body': TEAL, 'Body2': TEAL2, 'Body3': COPPER, 'Body4': CREST},
        'wings': {'Body': LEAF2, 'Body2': TEAL, 'Body3': COPPER, 'Body4': CREST},
        'core': {'Body': EGG, 'Body2': CREST, 'Body3': YEL, 'Body4': CREST2},
    },
}


def comb(x, c, W, H, th, kinds=(B, B2), back=B3, M=None, lobes=7, zw=0.12, cols=17, bot=None, R=None):
    # celosia crest / rooster comb: fan of velvet columns in the local XY plane (face +Z), wavy folds in z, rounded
    # lobes on the top edge; bot(x) = bottom y of the column at x (fan narrows to the stalk)
    f = x.sub(M, c); bot = bot or (lambda xx: 0.0)
    top = lambda u: H * (1.0 - 0.12 * u * u - 0.26 * (1 - abs(math.cos(math.pi * lobes * u / 2))))
    for i in range(cols):
        u0 = -1 + 2 * i / cols; u1 = -1 + 2 * (i + 1) / cols; x0 = W * u0 - 0.01; x1 = W * u1 + 0.01
        zo = zw * math.sin(i * 1.7); k = kinds[(i // 2) % len(kinds)]
        pts = []
        for (xx, u) in ((x0, u0), (x1, u1)):
            for z in (zo - th / 2, zo + th / 2):
                pts += [(xx, bot(xx), z), (xx, top(u), z)]
        um = (u0 + u1) / 2
        pts += [(W * um, top(um) + 0.06, zo - th * 0.3), (W * um, top(um) + 0.06, zo + th * 0.3)]
        f.hull(k, pts)
        if i % 2 == 0:                                                                  # velvet fold ridge on the front
            f.b(back, W * um - 0.05, W * um + 0.05, bot(W * um) + 0.15, top(um) - 0.12, zo + th / 2 - 0.02, zo + th / 2 + 0.05)
            if R is not None and R.at(2) and i % 4 == 0:
                f.b(GL, W * um - 0.025, W * um + 0.025, bot(W * um) + 0.35, top(um) - 0.25, zo + th / 2 + 0.04, zo + th / 2 + 0.07)
    return f


def plume(x, c, s, M=None, k=B2, k2=B3):
    # plume celosia flame: lobed lathe cone with a curled tip
    f = x.sub(M, c)
    lathe(f, k, (0, 0, 0), [(0, 0.18 * s), (0.25 * s, 0.3 * s), (0.6 * s, 0.24 * s), (0.95 * s, 0.12 * s), (1.2 * s, 0.0)], n=8, lobes=6, dent=0.3, kinds=(k, k2))
    f.shard(k2, (0, 1.05 * s, 0), (0.12 * s, 1.45 * s, 0.05 * s), 0.07 * s, n=4, tip=0.6)
    return f


def legs(x, R):                                   # POT: woven straw nest with eggs
    prof = [(0.0, 0.92, B2), (0.25, 1.08, B), (1.5, 1.24, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.28, rim_out=0.14, band=0.5, clumps=B2)
    for j in range(5):                                                                   # weave
        y = 0.55 + 0.42 * j
        for i in range(7):
            a0 = -math.pi / 2 + 0.05 + (math.pi - 0.1) * (i + 0.5 * (j % 2)) / 7; a1 = a0 + 0.4
            if a1 > math.pi / 2: continue
            r = 1.1 + 0.05 * j + 0.05
            x.st(B2 if (i + j) % 2 else B, (r * math.cos(a0), y - 0.08, r * math.sin(a0)), (r * math.cos(a1), y + 0.08, r * math.sin(a1)), 0.12, 0.07,
                 up=(math.cos(a0), 0, math.sin(a0)))
    for (px, pz, a) in ((0.55, 0.35, 20), (0.75, -0.3, -15), (0.35, -0.75, 5)):
        lathe(x, B3, (px, SOIL_Y - 0.05, pz), [(0, 0.0), (0.04, 0.13), (0.15, 0.18), (0.28, 0.14), (0.37, 0.0)], n=8, M=Rz(D(a)))
    for f in x.around(4, -70, 70): f.shard(B, (1.28, 2.72, 0), (1.42, 2.92, 0.1), 0.03, n=3, tip=0.5)


def torso(x, R):                                  # STEM: fasciated red-ribbed celosia stem + leaves
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.33, kinds=(B, B4), n=8, collar=B2)
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.4
        x.tube(B2, [(0.36 * math.cos(a), 2.8, 0.36 * math.sin(a)), (0.35 * math.cos(a + 0.4), 4.2, 0.35 * math.sin(a + 0.4)), (0.33 * math.cos(a + 0.8), 5.6, 0.33 * math.sin(a + 0.8))], 0.05, 0.04, seg=6)
    for (y, a) in ((3.5, 0.4), (4.4, 2.7), (5.2, 4.9)):
        vleaf(x, B, -a, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.62, 0.3, rise=0.3, droop=0.25, th=0.07, n=5, r0=0.0, rib=B3)


def head(x, R):                                   # BLOOM: wide velvet crest = rooster comb, face at its base
    neck(x, R, B3)
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3
        vleaf(x, 'Dark' if False else B3, -a, (0.2 * math.cos(a), 6.28, 0.2 * math.sin(a)), 0.7, 0.32, rise=0.35, droop=0.25, th=0.07, n=4, r0=0.0)
    bot = lambda xx: 0.05 + max(0.0, abs(xx) - 0.55) * 1.05
    comb(x, (0, 6.25, 0), 1.92, 1.9, 0.42, kinds=(B, B2), back=B3, cols=17, bot=bot, R=R, lobes=5)
    for u in (-0.8, -0.4, 0.0, 0.4, 0.8):                                               # velvet knobs on the lobe peaks
        puff(x, B2 if abs(u) == 0.4 else B, (1.92 * u, 6.25 + 1.9 * (1 - 0.12 * u * u) - 0.12, 0.08), 0.2, ry=0.17, n=8)
    comb(x, (0, 6.32, -0.32), 1.6, 1.62, 0.3, kinds=(B3, B), back=B2, cols=13, bot=lambda xx: 0.05 + max(0.0, abs(xx) - 0.5) * 1.05, lobes=5)
    zf = 0.36
    for sg in (-1, 1):                                                                    # round eyes
        puff(x, DK, (sg * 0.42, 7.06, zf - 0.02), 0.2, ry=0.2, n=10, M=Rx(D(90)))
        puff(x, EY, (sg * 0.42, 7.06, zf + 0.06), 0.13, ry=0.12, n=10, M=Rx(D(90)))
        puff(x, B4, (sg * 0.42 + 0.04, 7.1, zf + 0.15), 0.045, n=6)
    x.shard(B4, (0, 6.75, zf), (0, 6.66, zf + 0.5), 0.13, n=4, tip=0.95, rot=D(45))     # beak
    for sg in (-1, 1): puff(x, B2, (sg * 0.13, 6.42, zf + 0.12), 0.13, ry=0.2, n=8)       # wattles
    if R.at(2):
        motes(x, (0, 7.45, 0), 1.9, 16, (GL, B4, AC), seed=78, size=0.065, yr=0.65, shard=True)
        for sg in (-1, 1): x.shard(GL, (sg * 1.75, 7.95, 0.0), (sg * 2.0, 8.15, 0.0), 0.05, n=4, tip=0.5, btip=0.5)


def arms(x, R):                                   # LEAVES: lance leaves with red midribs + a crest bud
    to = petiole(x, R, B, to=(0.8, 5.6, 0.05))
    vleaf(x, B, 0, to, 1.9, 0.68, rise=0.4, droop=0.65, th=0.1, n=7, r0=0.0, rib=B2, M=Ry(D(-8)) @ Rx(D(40)), tipk=B3)
    vleaf(x, B3, 0, (0.55, 5.5, -0.1), 1.3, 0.48, rise=0.3, droop=0.5, th=0.09, n=6, r0=0.0, rib=B2, M=Ry(D(35)) @ Rx(D(-20)))
    x.tube(B, [(0.6, 5.55, 0.0), (0.9, 6.0, 0.25), (1.05, 6.15, 0.35)], 0.05, 0.04)
    comb(x, (1.05, 6.12, 0.35), 0.34, 0.42, 0.14, kinds=(B2, B4), back=B4, cols=7, lobes=3, zw=0.04, bot=lambda xx: 0.05 + abs(xx) * 0.4)
    if R.at(2):
        vein(x, R, [(0.85, 5.68, 0.1), (1.7, 5.75, 0.25), (2.5, 5.3, 0.25)], t=2, w=0.04)
        motes(x, (2.0, 5.9, 0.2), 0.6, 7, (GL, B4), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: plume-celosia flames on a twig
    to = twig(x, R, B, to=(1.35, 5.4, 0.05))
    x.tube(B, [to, (1.9, 5.25, 0.08), (2.4, 5.35, 0.1)], 0.06, 0.045)
    for (p, s, a) in (((1.35, 5.42, 0.05), 0.7, 8), ((1.9, 5.27, 0.08), 0.55, -5), ((2.4, 5.37, 0.1), 0.62, -18)):
        x.cyl(B, p, 0.1, 0.12, n=6)
        plume(x, p, s, M=Rz(D(a)), k=B2 if s != 0.55 else B4, k2=B3)
    if R.at(2): motes(x, (1.9, 6.0, 0.05), 0.65, 7, (GL, B3), seed=8, size=0.05, yr=0.45, shard=True)


def reactor(x, R):                                # FROND: arching iridescent rooster-tail feather fan
    frond_mount(x, R, B2)
    for i, (a, L, k) in enumerate(((52, 1.35, B2), (66, 1.7, B), (80, 1.95, B3), (95, 2.0, B), (110, 1.85, B2), (124, 1.5, B3))):
        aa = D(a); z = -1.08 - 0.1 * (i % 2) - 0.25 * math.sin(math.pi * i / 5)
        b = (math.cos(aa) * L * 0.55, 4.95 + math.sin(aa) * L * 0.95, z - 0.55)
        feather(x, k, (0, 4.95, z), b, 0.34, quill=B4 if R.at(2) else B2, up=(0, 0.3, 1), n=6, vk=None)
    if R.at(2):
        for i in range(3): x.st(GL, (0, 5.0, -1.12 - 0.1 * i), ((i - 1) * 0.45, 6.6, -1.5 - 0.1 * i), 0.04, 0.04)
        motes(x, (0, 6.1, -1.35), 0.75, 9, (GL, B4, AC), seed=10, size=0.05, yr=0.8, shard=True)


def wings(x, R):                                  # VINES: curling tendrils with drifting feathers + crest buds
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.5, -1.2), (2.2, 6.95, -1.4), (2.85, 6.75, -1.5)], 0.08, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 4.95, -1.5), (2.7, 5.05, -1.55)], 0.07, 0.05)
    for (p, a) in (((1.4, 6.5, -1.2), 25), ((1.3, 5.4, -1.3), -35)):
        vleaf(x, B, 0, p, 0.65, 0.28, rise=0.1, droop=0.2, th=0.07, n=5, r0=0.0, M=Rz(D(a)) @ Rx(D(75)), rib=B4)
    for p in ((2.85, 6.75, -1.5), (2.7, 5.05, -1.55)):
        comb(x, p, 0.3, 0.38, 0.12, kinds=(B4, B4), back=B3, cols=6, lobes=3, zw=0.03, bot=lambda xx: 0.04 + abs(xx) * 0.4)
    for (a, b, k) in (((2.3, 7.4, -1.5), (3.0, 7.75, -1.6), B2), ((3.05, 6.0, -1.6), (3.45, 6.55, -1.65), B3), ((1.7, 4.5, -1.45), (2.3, 4.2, -1.6), B2)):
        feather(x, k, a, b, 0.2, quill=B4, up=(0, 0, 1), n=5)
    if R.at(2): motes(x, (2.2, 6.0, -1.25), 0.8, 8, (GL, B4, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: speckled egg with a little comb + feather ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.68, 0), [(0, 0.0), (0.12, 0.5), (0.45, 0.74), (0.85, 0.7), (1.2, 0.5), (1.45, 0.0)], n=12)
    for i in range(9):
        a = 2.3 * i; y = -0.4 + 0.12 * (i % 6); r = 0.72
        x.bc(B4, (r * math.cos(a), y, r * math.sin(a)), 0.05)
    comb(x, (0, 0.6, 0), 0.45, 0.55, 0.18, kinds=(B2, B4), back=B4, cols=7, lobes=3, zw=0.04, bot=lambda xx: abs(xx) * 0.5)
    x.shard(B3, (0, 0.15, 0.62), (0, 0.1, 0.92), 0.07, n=4, tip=0.95, rot=D(45))
    for sg in (-1, 1): x.b(EY if R.at(1) else DK, sg * 0.25 - 0.06, sg * 0.25 + 0.06, 0.25, 0.37, 0.6, 0.66)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.7, shard=True)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.1
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(8):
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0)); e = Vector((math.cos(a + 0.5), math.sin(a + 0.5), 0))
        feather(x, 'Ring2' if i % 2 else 'Ring1', tuple(d * 1.1 + Vector((0, 0, 0.04))), tuple(d * 1.1 + e * 0.26 + Vector((0, 0, 0.04))), 0.12, up=(0, 0, 1), n=3)
