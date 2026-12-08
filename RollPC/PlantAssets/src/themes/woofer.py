# WOOFER - Kernel components (rank 12, T2), seed Root (T2 via THEME['tierup']).
# Idea: puppy snapdragon. Plant first: snapdragons really look like little faces - here every snapdragon flower is a
# puppy: round tan "head" petal, a cream lower-lip snout with a nose, big eyes on dark backing, and two floppy brown
# dog-ear petals (pbase.heart). Pot = red dog-bowl pot with bone decals and paw prints, stem = stalk with a red collar +
# tag and a raceme of puppy buds, bloom = BIG puppy snapdragon with floppy ears and a tongue on a leaf collar,
# leaves = lance leaves + floppy ear leaf, fruits = two hanging puppy buds, frond = snapdragon raceme with floppy ear
# leaves, vines = tendril with paw-print leaves and a puppy bud. Seed = puppy-face seed with a spinning bone ring (Ring1).
import math
from mathutils import Vector
from pbase import *

TAN, CREAM, PINK, EAR, LEAF, LEAF2, RED, NOSE = (0.96, 0.70, 0.38), (1.0, 0.88, 0.64), (1.0, 0.48, 0.58), (0.56, 0.32, 0.15), (0.26, 0.58, 0.26), (0.46, 0.76, 0.30), (0.90, 0.16, 0.16), (0.16, 0.10, 0.09)
THEME = {
    'name': 'woofer', 'tierup': (10, 2),
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': RED, 'Body4': TAN, 'Dark': NOSE, 'Ring1': CREAM},
    'slot_colors': {
        'legs': {'Body': RED, 'Body2': CREAM, 'Body3': EAR, 'Body4': LEAF},
        'head': {'Body': TAN, 'Body2': CREAM, 'Body3': PINK, 'Body4': EAR},
        'shoulders': {'Body': TAN, 'Body2': CREAM, 'Body3': PINK, 'Body4': EAR},
        'reactor': {'Body': LEAF, 'Body2': TAN, 'Body3': CREAM, 'Body4': EAR},
        'wings': {'Body': LEAF, 'Body2': PINK, 'Body3': TAN, 'Body4': EAR},
        'core': {'Body': TAN, 'Body2': CREAM, 'Body3': PINK, 'Body4': EAR},
    },
}


def puppy(x, R, c, s, head=B, snout=B2, tongue=B3, ear=B4, eyes=True, M=None):
    # puppy snapdragon flower centred on c (face +Z): head petal, snout lip + nose, eyes, floppy ear petals
    f = x.sub(M, c)
    puff(f, head, (0, 0, 0), 0.95 * s, ry=0.86 * s, n=10)
    puff(f, snout, (0, -0.28 * s, 0.72 * s), 0.5 * s, ry=0.34 * s, n=8)
    f.ball(DK, (0, -0.12 * s, 1.18 * s), (0.17 * s, 0.12 * s, 0.1 * s), n=6)
    if tongue: vleaf(f, tongue, D(-90), (0, -0.55 * s, 0.86 * s), 0.32 * s, 0.26 * s, rise=-0.05 * s, droop=0.12 * s, th=0.06, n=3, r0=0.0)
    if eyes:
        for sg in (-1, 1):
            f.ball(DK, (sg * 0.36 * s, 0.2 * s, 0.8 * s), (0.19 * s, 0.24 * s, 0.1 * s), n=6)
            f.bc(EY if R.at(1) else snout, (sg * 0.32 * s, 0.28 * s, 0.89 * s), (0.06 * s, 0.07 * s, 0.025))
    for sg in (-1, 1):                                                               # floppy dog-ear petals, face front-out
        ex = Vector((sg * 0.45, -0.9, 0.0)).normalized(); ey = Vector((sg * 0.45, 0.22, 0.86)); ey = (ey - ex * ey.dot(ex)).normalized()
        Me = Matrix((ex, ey, ex.cross(ey))).transposed()
        heart(f, ear, (sg * 0.86 * s, 0.5 * s, 0.05 * s), 1.4 * s, 0.95 * s, Me, rise=0.3 * s, droop=0.25 * s, th=0.1, n=6)
    return f


def bone(x, k, a, b, r):
    a = Vector(a); b = Vector(b); d = (b - a).normalized(); n = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0)); sd = d.cross(n).normalized()
    x.st(k, tuple(a), tuple(b), r, r, up=tuple(n))
    for p in (a, b):
        for sg in (-1, 1): x.ball(k, tuple(p + sd * sg * r * 0.7 - d * 0.0), r * 0.75, n=6)


def paw(x, k, pad, c, M, s):
    # paw-print leaf: round green leaf disc + 4 toe lobes, pink pads on the front (local +Y)
    f = x.sub(M, c)
    f.cyl(k, (0, 0, 0), 0.42 * s, 0.1, n=10)
    for i in range(4):
        a = D(50 + 27 * i); p = (0.55 * s * math.cos(a), 0.0, 0.55 * s * math.sin(a))
        f.cyl(k, p, 0.18 * s, 0.1 - 0.01 * (i % 2), n=8)
        f.cyl(pad, (p[0] * 1.02, 0.06, p[2] * 1.02), 0.11 * s, 0.04, n=8)
    f.cyl(pad, (0, 0.06, -0.05 * s), 0.22 * s, 0.04, n=8)


def legs(x, R):                                   # POT: red dog-bowl pot with bones + paw prints
    prof = [(0.0, 1.22, B), (0.18, 1.28, B), (1.2, 1.2, B), (2.0, 1.18, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B, soil=DK, n=12, rim_h=0.3, rim_out=0.12, band=0.5, clumps=B4)
    x.hring(B2, 2.0, 2.12, 1.18, 1.24, 12)
    for i, f in enumerate(x.around(3, -70, 70)):
        if i == 1:
            g = f.sub(None, (1.27, 1.25, 0)); bone(g, B2, (0.0, 0.0, -0.36), (0.0, 0.0, 0.36), 0.14)
        else:
            g = f.sub(Rz(D(-90)), (1.24, 1.3, 0)); paw(g, B3, B3, (0, 0, 0), None, 0.4)
    bone(x, B2, (0.45, SOIL_Y + 0.08, -0.4), (0.9, SOIL_Y + 0.08, 0.2), 0.1)
    vleaf(x, B4, D(-40), (0.4, SOIL_Y + 0.05, 0.3), 0.6, 0.25, rise=0.2, droop=0.3, n=4, r0=0.0)
    if R.at(2):
        for f in x.around(3, -50, 50): f.bc(GL, (1.42, 2.65, 0), (0.035, 0.06, 0.07))


def torso(x, R):                                  # STEM: stalk with red collar + tag, puppy buds
    pts = [(0, 2.5, 0), (0.05, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B, B2), n=8, collar=B3)
    x.cyl(B3, (0, 5.55, 0), 0.4, 0.2, n=8)                                           # red collar
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3; x.bc(B4, (0.41 * math.cos(a), 5.55, 0.41 * math.sin(a)), 0.04)
    x.st(DK, (0, 5.45, 0.38), (0, 5.3, 0.4), 0.04, 0.04)
    x.sub(Rx(D(90))).cyl(GL if R.at(1) else B4, (0, 0.43, -5.15), 0.14, 0.05, n=8)
    for (y, a) in ((3.6, 0.9), (4.6, 2.6)):
        ca, sa = math.cos(a), math.sin(a)
        x.tube(B, [(0.3 * ca, y, 0.3 * sa), (0.45 * ca, y + 0.15, 0.45 * sa)], 0.05, 0.04)
        g = x.sub(Ry(-a + math.pi / 2), (0.55 * ca, y + 0.24, 0.55 * sa))
        puff(g, B4, (0, 0, 0), 0.2, ry=0.18, n=8); puff(g, B4, (0, -0.06, 0.15), 0.1, ry=0.07, n=6)
        for sg in (-1, 1): g.st(B3, (sg * 0.13, 0.12, 0), (sg * 0.22, -0.16, 0.02), 0.12, 0.05, up=(0, 0, 1))
    for a in (0.2, 3.5):
        vleaf(x, B2, -a, (0.3 * math.cos(a), 2.85, 0.3 * math.sin(a)), 0.5, 0.2, rise=0.3, droop=0.3, n=5)


def head(x, R):                                   # BLOOM: big puppy snapdragon
    neck(x, R, B4)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        vleaf(x, B4, -a, (0.2 * math.cos(a), 6.2, 0.2 * math.sin(a)), 0.75, 0.32, rise=0.25, droop=0.2, n=4)
    puppy(x, R, (0, 7.3, 0.05), 0.86)
    if R.at(2): motes(x, (0, 7.2, 0), 1.75, 8, (GL,), seed=67, size=0.05, yr=0.7)


def arms(x, R):                                   # LEAVES: lance leaves + floppy ear leaf + puppy bud
    to = petiole(x, R, B, to=(0.95, 5.7, 0.05))
    heart(x, B, to, 1.9, 1.05, Ry(D(-5)) @ Rz(D(8)) @ Rx(D(50)), rise=0.35, droop=1.2, vein=GL if R.at(1) else B2, th=0.1, n=7)
    x.tube(B, [(0.5, 5.45, 0.0), (0.8, 5.05, 0.25), (1.05, 4.75, 0.35)], 0.07, 0.06)
    vleaf(x, B2, D(-30), (1.05, 4.75, 0.35), 1.2, 0.36, rise=0.3, droop=0.6, n=6, rib=B, roll=D(30))
    x.tube(B, [(0.6, 5.5, -0.1), (0.9, 5.95, -0.3), (1.0, 6.2, -0.35)], 0.05, 0.04)
    puppy(x, R, (1.0, 6.4, -0.3), 0.24, head=B3, snout=B3, tongue=None, ear=DK, eyes=False)
    if R.at(2): motes(x, (2.0, 6.1, 0.1), 0.45, 4, (GL,), seed=6, size=0.045, yr=0.2)


def shoulders(x, R):                              # FRUITS: two hanging puppy buds
    to = twig(x, R, B4, to=(1.35, 6.75, 0.05))
    x.tube(B4, [to, (1.9, 6.9, 0.08), (2.38, 6.78, 0.1)], 0.07, 0.05)
    x.st(B4, (1.35, 6.75, 0.05), (1.35, 6.4, 0.05), 0.06, 0.06)
    puppy(x, R, (1.35, 5.95, 0.1), 0.48)
    x.st(B4, (2.38, 6.78, 0.1), (2.38, 6.55, 0.1), 0.05, 0.05)
    puppy(x, R, (2.38, 6.2, 0.12), 0.36, M=Rz(D(-10)))
    if R.at(2): motes(x, (1.9, 5.6, 0.1), 0.65, 4, (GL,), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: snapdragon raceme + floppy ear leaves
    frond_mount(x, R, B)
    for (a, k) in ((D(135), B), (D(45), B)):
        heart(x, k, (0, 5.0, -1.05), 1.3, 0.8, Rz(a) @ Rx(D(90)), rise=0.2, droop=0.35, vein=GL if R.at(1) else B2, th=0.1, n=6)
    x.tube(B, [(0, 4.9, -1.2), (0.05, 5.8, -1.3), (0, 6.75, -1.3)], 0.1, 0.07)
    for i, y in enumerate((5.35, 5.95, 6.5)):
        sg = 1 if i % 2 else -1; s = 0.36 - 0.05 * i
        puppy(x, R, (sg * 0.3, y, -1.15), s, head=B2, snout=B3, tongue=None, ear=B4, eyes=i < 2)
    x.st(B, (0, 6.7, -1.3), (0, 6.95, -1.3), 0.08, 0.08)
    if R.at(2): motes(x, (0, 6.0, -1.4), 0.7, 6, (GL,), seed=10, size=0.05, yr=0.7)


def wings(x, R):                                  # VINES: tendril with paw-print leaves + puppy bud
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.35, -1.2), (2.2, 6.8, -1.45), (2.9, 6.65, -1.55)], 0.09, 0.05)
    x.tube(B, [s, (1.3, 5.4, -1.3), (2.0, 5.0, -1.5), (2.6, 5.0, -1.55)], 0.08, 0.05)
    for (p, M, s_) in (((1.45, 6.5, -1.15), Rx(D(80)), 0.7), ((2.3, 7.0, -1.42), Rz(D(-20)) @ Rx(D(75)), 0.6),
                       ((1.8, 5.2, -1.3), Rx(D(80)), 0.6), ((2.65, 5.15, -1.5), Rz(D(-30)) @ Rx(D(75)), 0.5)):
        paw(x, B, B2, p, M, s_)
    x.st(B, (2.9, 6.65, -1.55), (3.0, 6.3, -1.55), 0.05, 0.05)
    puppy(x, R, (3.0, 6.0, -1.5), 0.3, head=B3, snout=B3, tongue=None, ear=B4, eyes=False)
    if R.at(1):
        for p in ((1.0, 6.05, -1.12), (2.0, 5.0, -1.5)): x.bc(GL, p, 0.06)
    if R.at(2): motes(x, (2.4, 5.9, -1.4), 0.75, 5, (GL,), seed=22, size=0.045, yr=0.8)


def core(x, R):                                   # SEED: puppy-face seed + bone ring
    seed_base(x, R, DK)
    puppy(x, R, (0, 0.0, 0.0), 0.82)
    vleaf(x, B4, D(160), (-0.05, 0.7, -0.1), 0.45, 0.26, rise=0.25, droop=0.1, n=4, r0=0.0)
    if R.at(2): motes(x, (0, 0.1, 0), 1.05, 6, (GL,), seed=4, size=0.04, yr=0.7)
    for i in range(20):
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.25
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.4; d = Vector((math.cos(a), math.sin(a), 0)); sd = Vector((-d.y, d.x, 0)); p = d * 1.25
        bone(x, 'Ring1', tuple(p - sd * 0.18), tuple(p + sd * 0.18), 0.08)
