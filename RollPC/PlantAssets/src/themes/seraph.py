# SERAPH - Encrypted components (rank 8, T1), seed Hacked (rank 7, T1).
# Idea: angel's trumpet (brugmansia) with a golden halo and feather-shaped petals/leaves. Plant first: big trumpet bloom,
# hanging trumpets; the angel is in the halo, feather vanes and the white wing-fan behind.
# Pot = white marble urn with gold bands and feather reliefs, stem = slim stem with gold filigree rings,
# bloom = upturned trumpet with 5 feather-tipped petals + floating halo, leaves = green feather leaves,
# fruits = hanging angel trumpets, frond = white angel-wing feather fan, vines = gold tendril with small trumpets.
# Seed = pearl seed with two little wings and a halo.
import math
from pbase import *

WHITE, PEACH, GOLD, LEAF, LEAF2, CREAM = (0.97, 0.96, 0.92), (1.0, 0.78, 0.60), (1.0, 0.80, 0.28), (0.32, 0.64, 0.40), (0.54, 0.80, 0.50), (0.90, 0.88, 0.82)
SOILC = (0.20, 0.13, 0.10)
THEME = {
    'name': 'seraph',
    'colors': {'Body': LEAF, 'Body2': LEAF2, 'Body3': WHITE, 'Body4': GOLD, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': WHITE, 'Body2': CREAM, 'Body3': LEAF2, 'Body4': GOLD},
        'head': {'Body': WHITE, 'Body2': PEACH, 'Body3': LEAF, 'Body4': GOLD},
        'shoulders': {'Body': WHITE, 'Body2': PEACH, 'Body3': LEAF, 'Body4': GOLD},
        'reactor': {'Body': WHITE, 'Body2': CREAM, 'Body3': PEACH, 'Body4': GOLD},
        'wings': {'Body': LEAF, 'Body2': WHITE, 'Body3': PEACH, 'Body4': GOLD},
        'core': {'Body': WHITE, 'Body2': PEACH, 'Body3': CREAM, 'Body4': GOLD},
    },
}


# feather() and trumpet() live in pbase.py since wave 4 (moved, unchanged).


def legs(x, R):                                   # POT: white marble urn
    prof = [(0.0, 0.92, B4), (0.18, 0.92, B4), (0.3, 0.6, B), (0.6, 0.95, B), (1.4, 1.34, B), (2.2, 1.22, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.2, rim_out=0.08, band=1.4, clumps=B3)
    x.hring(B4, 2.12, 2.24, 1.2, 1.27, 12)
    for i, f in enumerate(x.around(2, -50, 50)):                                    # feather reliefs on the belly
        g = f.sub(Ry(D(90)), (1.33, 1.25, 0))
        for j, (ang, L) in enumerate(((60, 0.65), (35, 0.55), (10, 0.42))):
            feather(g, B2, (0, 0, 0.02), (L * math.cos(D(ang)) * (1 if i else -1), L * math.sin(D(ang)), 0.02 + 0.02 * j), 0.22, n=3, th=0.05, quill=B4)
    for f in x.around(8, -84, 84): f.b(B2, 1.31, 1.39, 0.75, 1.15, -0.04, 0.04)     # fluting
    for (px, pz) in ((0.55, 0.45), (0.85, -0.3)): x.bc(B2, (px, SOIL_Y + 0.05, pz), (0.09, 0.05, 0.12))


def torso(x, R):                                  # STEM: slim stem with gold filigree rings
    pts = [(0, 2.5, 0), (0.06, 3.5, 0.03), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B4)
    for y in (3.3, 4.3, 5.3):
        x.ring(B4, (0, y, 0), 0.3, 0.42, 0.08, n=8)
        for a in (0.4, 2.5, 4.6): x.bc(B4, (0.42 * math.cos(a), y + 0.12, 0.42 * math.sin(a)), 0.05)
    feather(x, B2, (0.25, 3.7, 0.15), (0.7, 4.35, 0.45), 0.38, n=4, quill=B)
    feather(x, B2, (-0.25, 4.7, 0.1), (-0.68, 5.3, 0.35), 0.34, n=4, quill=B)


def head(x, R):                                   # BLOOM: upturned angel trumpet + halo
    neck(x, R, B3)
    for i in range(5):                                                              # green feather sepals
        a = 2 * math.pi * (i + 0.5) / 5
        feather(x, B3, (0, 6.3, 0), (0.85 * math.cos(a), 6.55, 0.85 * math.sin(a)), 0.32, n=3, up=(0, 1, 0))
    trumpet(x, R, (0, 6.2, 0.05), 1.5, 1.25, M=Rx(D(10)))
    for i in range(5):                                                              # feather petal tips around the mouth
        a = 2 * math.pi * i / 5 + D(90)
        p0 = Vector((1.2 * math.cos(a), 7.62, 1.2 * math.sin(a) + 0.25)); p1 = p0 + Vector((0.5 * math.cos(a), 0.22, 0.5 * math.sin(a)))
        feather(x, B, tuple(p0), tuple(p1), 0.36, n=3, up=(0, 1, 0), quill=B2)
    f = x.sub(Rx(D(-8)), (0, 7.96, -0.1))                                            # halo
    f.ring(B4, (0, 0, 0), 0.9, 1.1, 0.1, n=16)
    if R.at(1): f.ring(GL, (0, 0.065, 0), 0.95, 1.05, 0.03, n=16)


def arms(x, R):                                   # LEAVES: green feather leaves
    to = petiole(x, R, B, to=(0.85, 5.6, 0.05))
    feather(x, B, to, (2.75, 4.6, 0.45), 0.9, n=7, quill=B2, vk=B2)
    feather(x, B2, (0.7, 5.55, 0.05), (1.9, 6.35, -0.2), 0.6, n=5, quill=B)
    feather(x, B, (0.8, 5.5, 0.1), (1.75, 4.2, 0.75), 0.55, n=5, quill=B2)
    if R.at(1): x.bc(GL, (2.75, 4.6, 0.45), 0.05)


def shoulders(x, R):                              # FRUITS: hanging angel trumpets
    to = twig(x, R, B3, to=(1.4, 6.7, 0.05))
    x.tube(B3, [to, (1.95, 6.82, 0.1), (2.4, 6.7, 0.12)], 0.07, 0.05)
    trumpet(x, R, (1.4, 6.68, 0.08), 1.6, 0.48, M=Rz(math.pi) @ Rx(D(-8)))
    trumpet(x, R, (2.4, 6.68, 0.14), 1.25, 0.4, M=Rz(math.pi) @ Rz(D(-10)), k=B2, k2=B)
    x.bc(B4, (1.95, 6.8, 0.1), (0.08, 0.1, 0.08))


def reactor(x, R):                                # FROND: white angel-wing feather fan
    b = frond_mount(x, R, B4)
    for j, (n, L, W, z, k) in enumerate(((7, 1.8, 0.42, -1.35, B), (5, 1.25, 0.4, -1.22, B2))):
        for i in range(n):
            ang = D(64 + 52 * i / (n - 1)); c0 = Vector((0, b[1] - 0.2, z))
            feather(x, k, tuple(c0 + Vector((0.12 * math.cos(ang), 0.12 * math.sin(ang), 0))),
                    tuple(c0 + Vector((L * math.cos(ang), L * math.sin(ang), -0.04 * i))), W, n=5, quill=B4 if j == 0 else B3)
    x.bc(GL if R.at(1) else B4, (0, b[1] - 0.2, -1.15), (0.12, 0.12, 0.06))


def wings(x, R):                                  # VINES: gold tendril with small trumpets + feathers
    s = vine_root(x, R, B4)
    x.tube(B4, [s, (1.4, 6.35, -1.3), (2.2, 6.8, -1.5), (2.95, 6.65, -1.65), (3.25, 6.3, -1.75)], 0.08, 0.05)
    x.tube(B, [s, (1.25, 5.35, -1.4), (1.95, 4.95, -1.7), (2.5, 4.85, -1.85)], 0.08, 0.05)
    trumpet(x, R, (3.25, 6.3, -1.75), 0.95, 0.3, M=Rz(math.pi), k=B2, k2=B3, cal=B, gold=B4)
    trumpet(x, R, (2.5, 4.85, -1.85), 0.8, 0.26, M=Rz(math.pi - 0.3), k=B2, k2=B3, cal=B, gold=B4)
    feather(x, B2, (2.2, 6.8, -1.5), (2.6, 7.6, -1.6), 0.36, n=4, quill=B4)
    feather(x, B, (1.4, 6.35, -1.3), (1.55, 7.1, -1.35), 0.3, n=3, quill=B4)
    feather(x, B, (1.95, 4.95, -1.7), (1.8, 4.2, -1.8), 0.3, n=3, quill=B4)
    if R.at(1):
        for p in ((1.8, 6.62, -1.42), (2.6, 6.78, -1.6)): x.bc(GL, p, 0.05)


def core(x, R):                                   # SEED: pearl seed with little wings and a halo
    seed_base(x, R, DK)
    x.ball(B, (0, -0.2, 0), (0.78, 0.9, 0.74), n=12)
    x.ring(B4, (0, -0.65, 0), 0.62, 0.72, 0.1, n=10)
    if R.at(1): x.b(GL, -0.3, 0.3, -0.35, 0.15, 0.68, 0.74)
    for sg in (-1, 1):
        for j, (ang, L) in enumerate(((35, 0.95), (15, 0.78), (-5, 0.6))):
            a = D(ang); p0 = (sg * 0.55, 0.0 - 0.08 * j, -0.2)
            feather(x, B3 if j else B2, p0, (sg * (0.55 + L * math.cos(a)), p0[1] + L * math.sin(a), -0.3), 0.3, n=3, quill=B4)
    f = x.sub(Rx(D(-10)), (0, 1.05, 0))
    f.ring(B4, (0, 0, 0), 0.5, 0.64, 0.08, n=12)
