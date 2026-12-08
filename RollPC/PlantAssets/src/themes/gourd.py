# GOURD - Root components (rank 10 -> T2 via THEME['tierup']), seed Root (T2).
# Idea: calabash gourd vine. Plant first: a twisting vine with huge palmate squash leaves, a big yellow squash blossom
# sitting on its baby gourd, and real BOTTLE GOURDS (lathe: bulb + waist + neck, striped) hanging from the vines.
# Pot = dried calabash bowl with burnt zigzag pattern and rope band, stem = twin twisting vines with tendril curls,
# bloom = squash blossom on a striped baby gourd, leaves = palmate squash leaves + tendril, fruits = bottle gourd +
# round striped gourd, frond = bamboo trellis with climbing vine, leaves, flower and a hanging gourd,
# vines = tendrils with small pear gourds and blossoms. Seed = striped bottle gourd seed with a curly stem topper (tige)
# and a spinning ring of leaves (Ring1).
import math
from mathutils import Vector
from pbase import *

GREEN, LEAF2, TAN, YEL, ORNG, BROWN, STRIPE, CREAM = (0.34, 0.60, 0.20), (0.52, 0.76, 0.30), (0.90, 0.72, 0.40), (1.0, 0.82, 0.16), (1.0, 0.56, 0.12), (0.46, 0.28, 0.14), (0.16, 0.40, 0.16), (0.92, 0.90, 0.62)
THEME = {
    'name': 'gourd', 'tierup': (10, 2),
    'colors': {'Body': GREEN, 'Body2': LEAF2, 'Body3': BROWN, 'Body4': YEL, 'Dark': (0.20, 0.13, 0.08), 'Ring1': LEAF2},
    'slot_colors': {
        'legs': {'Body': TAN, 'Body2': BROWN, 'Body3': (0.30, 0.17, 0.08), 'Body4': (0.80, 0.62, 0.34)},
        'torso': {'Body': GREEN, 'Body2': LEAF2, 'Body3': BROWN, 'Body4': YEL},
        'head': {'Body': YEL, 'Body2': ORNG, 'Body3': GREEN, 'Body4': CREAM},
        'shoulders': {'Body': (0.40, 0.66, 0.24), 'Body2': CREAM, 'Body3': BROWN, 'Body4': GREEN},
        'reactor': {'Body': GREEN, 'Body2': (0.78, 0.66, 0.36), 'Body3': BROWN, 'Body4': YEL},
        'wings': {'Body': GREEN, 'Body2': (0.40, 0.66, 0.24), 'Body3': CREAM, 'Body4': YEL},
        'core': {'Body': (0.40, 0.66, 0.24), 'Body2': CREAM, 'Body3': BROWN, 'Body4': GREEN},
    },
}
BOTTLE = [(0.0, 0.0), (0.08, 0.34), (0.3, 0.5), (0.58, 0.44), (0.84, 0.24), (1.04, 0.2), (1.26, 0.28), (1.44, 0.18), (1.52, 0.04)]


def scaled(prof, s, sr=None):
    sr = s if sr is None else sr
    return [(y * s, r * sr) for (y, r) in prof]


def curl(x, k, p, d, s=0.3, r=0.035):
    """little tendril corkscrew starting at p heading along d (XY-ish)"""
    p = Vector(p); d = Vector(d).normalized(); up = Vector((0, 1, 0))
    q = [p, p + d * s * 0.6 + up * s * 0.2, p + d * s * 0.9 + up * s * 0.7, p + d * s * 0.5 + up * s * 1.0, p + d * s * 0.3 + up * s * 0.6, p + d * s * 0.55 + up * s * 0.45]
    x.tube(k, [tuple(v) for v in q], r, r * 0.7)


def blossom(x, R, c, M, s, pet=B, vein=B2, sep=B3, mid=B2):
    """squash blossom facing local +Y: 5 cupped star petals with orange veins, sepals and a lobed stigma"""
    petal_ring(x, c, M, 5, 0.15 * s, 1.35 * s, 0.95 * s, kinds=(pet,), th=0.1, cup=0.75 * s, seg=4, mid=0.55, tip=0.2, rib=vein)
    petal_ring(x, c, M, 5, 0.1 * s, 0.75 * s, 0.14 * s, kinds=(sep,), th=0.06, cup=-0.2 * s, seg=2, lift=-0.12, rot=math.pi / 5)
    lathe(x, mid, c, [(0.0, 0.2 * s), (0.25 * s, 0.24 * s), (0.42 * s, 0.16 * s), (0.5 * s, 0.0)], n=6, M=M, lobes=4, dent=0.25)


def legs(x, R):                                   # POT: dried calabash bowl, burnt zigzag + rope band
    prof = [(0.0, 0.62, B), (0.25, 0.98, B), (0.8, 1.3, B), (1.6, 1.36, B), (2.3, 1.22, B), (2.56, 1.18, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.62, clumps=B4)
    for i, f in enumerate(x.around(5, -80, 80)):                                    # burnt zigzag band
        q = [(1.33, 1.25, -0.24), (1.37, 1.55, -0.08), (1.33, 1.25, 0.08), (1.37, 1.55, 0.24)]
        for p0, p1 in zip(q[:-1], q[1:]): f.st(B3, p0, p1, 0.08, 0.05, up=(1, 0, 0))
        f.bc(B3, (1.34, 1.0, 0), (0.04, 0.06, 0.06))
    for i, f in enumerate(x.around(9, -85, 85)):                                    # twisted rope band
        f.st(B4, (1.25, 2.08, -0.1), (1.27, 2.26, 0.1), 0.09, 0.09, up=(1, 0, 0))
    x.hring(B4, 2.12, 2.22, 1.15, 1.25, 12)
    curl(x, B4, (0.7, SOIL_Y + 0.05, 0.4), (1, 0, 0.3), 0.3)
    if R.at(2):
        for f in x.around(3, -60, 60): f.bc(GL, (1.38, 1.4, 0), (0.035, 0.06, 0.06))


def torso(x, R):                                  # STEM: twin twisting vines with tendril curls
    pts = [(0, 2.5, 0), (0.1, 3.6, 0.05), (-0.08, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B, B2), n=8, collar=B3)
    q = []
    for i in range(15):
        t = i / 14; a = t * 2 * math.pi * 1.3 + 0.5; r = 0.36 - 0.06 * t
        q.append((r * math.cos(a), 2.7 + 3.0 * t, r * math.sin(a)))
    x.tube(B2, q, 0.11, 0.08)
    curl(x, B2, (0.34, 3.4, 0.1), (1, 0, 0.4), 0.38)
    curl(x, B2, (-0.32, 4.6, 0.05), (-1, 0, 0.3), 0.32)
    lobed_leaf(x, B2, (0.32, 4.15, 0.15), Ry(D(-30)) @ Rx(D(40)), 0.55, 0.3, lobes=3, spread=80, rib=B)
    for y in (3.0, 4.0, 5.0): x.cyl(B3, (0, y, 0), 0.37, 0.08, n=8)


def head(x, R):                                   # BLOOM: squash blossom on a striped baby gourd
    neck(x, R, B3)
    lathe(x, B3, (0, 6.22, 0.03), [(0.0, 0.2), (0.12, 0.34), (0.3, 0.42), (0.5, 0.38), (0.65, 0.26), (0.75, 0.18)], n=8, lobes=8, dent=0.08, kinds=(B3, B4))
    blossom(x, R, (0, 6.8, 0.08), Rx(D(18)), 1.1)
    if R.at(1):
        f = x.sub(Rx(D(18)), (0, 6.8, 0.08)); f.ball(GL, (0, 0.58, 0), 0.12, n=6)
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3; f.bc(GL, (0.55 * math.cos(a), 0.3, 0.55 * math.sin(a)), 0.045)
    if R.at(2): motes(x, (0, 7.6, 0.1), 1.5, 7, (GL,), seed=17, size=0.045, yr=0.4)


def arms(x, R):                                   # LEAVES: palmate squash leaves + tendril
    to = petiole(x, R, B, to=(1.0, 5.65, 0.05))
    lobed_leaf(x, B, to, Ry(D(-5)) @ Rz(D(-8)) @ Rx(D(38)), 1.55, 0.72, lobes=5, spread=120, rib=B2, kinds=(B, B))
    x.tube(B, [(0.5, 5.45, 0.0), (0.85, 5.1, 0.2), (1.1, 4.75, 0.3)], 0.07, 0.06)
    lobed_leaf(x, B2, (1.1, 4.75, 0.3), Ry(D(-25)) @ Rz(D(-25)) @ Rx(D(45)), 1.05, 0.5, lobes=5, spread=110, rib=B)
    curl(x, B2, (1.0, 5.75, -0.1), (1, 0.3, -0.5), 0.4)
    if R.at(1):
        f = x.sub(Ry(D(-5)) @ Rz(D(-8)) @ Rx(D(38)), to); f.st(GL, (0.2, 0.15, 0), (1.15, 0.12, 0), 0.04, 0.04)
    if R.at(2): motes(x, (2.0, 6.2, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: bottle gourd + round striped gourd
    to = twig(x, R, B3, to=(1.35, 6.62, 0.05))
    x.tube(B3, [to, (1.9, 6.85, 0.08), (2.42, 6.68, 0.1)], 0.07, 0.05)
    x.st(B3, (1.35, 6.62, 0.05), (1.35, 6.48, 0.05), 0.07, 0.07)
    lathe(x, B, (1.35, 6.5 - 1.52 * 1.1, 0.05), scaled(BOTTLE, 1.1, 1.08), n=10, lobes=8, dent=0.05, kinds=(B, B2))
    x.st(B3, (2.42, 6.68, 0.1), (2.42, 6.48, 0.1), 0.06, 0.06)
    lathe(x, B, (2.42, 6.5 - 0.66, 0.1), [(0.0, 0.0), (0.06, 0.22), (0.18, 0.34), (0.34, 0.37), (0.5, 0.32), (0.62, 0.18), (0.68, 0.06)],
          n=8, lobes=8, dent=0.1, kinds=(B4, B2))
    vleaf(x, B4, D(30), (1.9, 6.8, 0.08), 0.5, 0.3, rise=0.05, droop=0.2, n=4, r0=0.0, roll=D(20))
    if R.at(1): x.bc(GL, (1.35, 5.4, 0.62), (0.08, 0.1, 0.03))
    if R.at(2): motes(x, (1.9, 5.6, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: bamboo trellis with climbing vine, leaves, flower, gourd
    frond_mount(x, R, B3)
    for xx in (-0.8, 0.0, 0.8):
        x.st(B2, (xx, 3.5, -1.3), (xx, 6.95, -1.3), 0.1, 0.1)
        for y in (4.3, 5.4, 6.5): x.cyl(B3, (xx, y, -1.3), 0.07, 0.06, n=6)
    for y in (4.0, 5.1, 6.2): x.st(B2, (-0.95, y, -1.42), (0.95, y, -1.42), 0.08, 0.08)
    x.st(B2, (-0.8, 4.0, -1.5), (0.8, 6.2, -1.5), 0.07, 0.07)
    x.tube(B, [(0, 4.85, -1.0), (0.4, 5.3, -1.2), (-0.3, 5.9, -1.22), (0.3, 6.5, -1.22), (-0.5, 6.85, -1.22)], 0.07, 0.05)
    for (p, rz, s) in (((0.35, 5.3, -1.2), 20, 0.55), ((-0.3, 5.9, -1.22), 160, 0.6), ((0.3, 6.5, -1.22), 40, 0.45)):
        lobed_leaf(x, B, p, Rz(D(rz)) @ Rx(D(80)), s, s * 0.5, lobes=3, spread=90, rib=B2 if not R.at(1) else GL)
    blossom(x, R, (-0.45, 6.25, -1.05), Rx(D(80)), 0.4, pet=B4, vein=B3, sep=B, mid=B3)
    x.st(B3, (0.6, 4.6, -1.45), (0.6, 4.4, -1.45), 0.05, 0.05)
    lathe(x, B, (0.6, 3.45, -1.5), scaled(BOTTLE, 0.65, 0.65), n=8, lobes=6, dent=0.05, kinds=(B, B2))
    if R.at(2): motes(x, (0, 5.9, -1.4), 0.65, 5, (GL,), seed=10, size=0.05, yr=0.8)


def wings(x, R):                                  # VINES: tendrils with small pear gourds + blossoms
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.3, -1.2), (2.2, 6.75, -1.45), (2.85, 6.55, -1.55)], 0.09, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 4.95, -1.5), (2.7, 4.9, -1.55)], 0.08, 0.05)
    for (top, sc_, ks) in (((2.2, 6.75, -1.45), 0.6, (B2, B3)), ((2.7, 4.9, -1.55), 0.5, (B2, B))):
        x.st(B, top, (top[0], top[1] - 0.12, top[2]), 0.05, 0.05)
        lathe(x, B2, (top[0], top[1] - 0.12 - 1.5 * sc_, top[2]), scaled(BOTTLE, sc_, sc_ * 1.1), n=8, lobes=6, dent=0.06, kinds=ks)
    blossom(x, R, (2.85, 6.55, -1.55), Rz(D(-50)) @ Rx(D(70)), 0.4, pet=B4, vein=B3, sep=B, mid=B3)
    lobed_leaf(x, B, (1.4, 6.3, -1.2), Ry(D(-10)) @ Rx(D(60)), 0.75, 0.4, lobes=3, spread=110, rib=B2)
    lobed_leaf(x, B, (1.7, 5.15, -1.4), Ry(D(-40)) @ Rx(D(70)), 0.65, 0.34, lobes=3, spread=110, rib=B2)
    curl(x, B, (3.05, 5.0, -1.55), (1, 0.4, 0), 0.4)
    curl(x, B, (1.8, 6.65, -1.35), (0.3, 1, 0), 0.35)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.4, 4.92, -1.53)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.8, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: striped bottle gourd + curly stem topper + leaf ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.62, 0), scaled(BOTTLE, 1.15, 1.45), n=10, lobes=8, dent=0.06, kinds=(B, B2))
    x.st(B3, (0, 1.05, 0), (0.05, 1.3, 0), 0.1, 0.1)
    curl(x, B3, (0.05, 1.28, 0), (1, 0, 0), 0.3, r=0.05)
    vleaf(x, B4, D(160), (-0.02, 1.25, 0), 0.5, 0.3, rise=0.2, droop=0.15, n=4, r0=0.0, roll=D(-20))
    if R.at(1): x.b(GL, -0.16, 0.16, -0.25, 0.05, 0.7, 0.75)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(16):                                                             # leaf ring (Ring1, XY plane)
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.18
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.07, 0.07, up=(0, 0, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.25; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0))
        p = d * 1.18; x.blade('Ring1', tuple(p), tuple(p + sd * 0.26 + d * 0.05), 0.18, th=0.06, up=(0, 0, 1), mid=0.45)
