# BEAKER - Exploit components (rank 13, T2), seed Zero-Day (T2 via THEME['tierup']).
# Idea: pitcher plant with potion pitchers. Plant first: a Nepenthes - lance leaves whose tendrils end in hanging
# pitchers, pitchers = round-bottom potion flasks (lime with wine-red mottling, purple potion band, ribbed red peristome
# rim, tilted lid leaf), glowing potion bubbles rising out of them. Bloom = one BIG flask pitcher (the hero), fruits =
# two small hanging test-tube pitchers. Lab props: beaker pot with tick marks + spout, condenser-coil tendril on the stem.
import math
from mathutils import Vector
from pbase import *

PIT, PIT2, WINE, POTN, POTN2, GLASS, GLASS2, LEAF, LEAF2, WHITE, INK = (0.66, 0.88, 0.24), (0.44, 0.72, 0.18), (0.70, 0.14, 0.40), \
    (0.66, 0.26, 0.96), (0.88, 0.50, 1.0), (0.42, 0.82, 0.90), (0.22, 0.56, 0.72), (0.18, 0.56, 0.32), (0.30, 0.72, 0.36), \
    (0.95, 0.98, 1.0), (0.14, 0.12, 0.22)
THEME = {
    'name': 'beaker', 'tierup': (10, 2),
    'colors': {'Body': PIT, 'Body2': WINE, 'Body3': POTN, 'Body4': LEAF, 'Dark': INK, 'Ring1': GLASS, 'Ring2': POTN},
    'slot_colors': {
        'legs': {'Body': GLASS, 'Body2': GLASS2, 'Body3': POTN, 'Body4': WHITE},
        'torso': {'Body': LEAF, 'Body2': GLASS, 'Body3': LEAF2, 'Body4': WINE},
        'arms': {'Body': LEAF, 'Body2': WINE, 'Body3': POTN, 'Body4': PIT},
        'reactor': {'Body': LEAF2, 'Body2': WINE, 'Body3': POTN, 'Body4': PIT},
        'wings': {'Body': LEAF2, 'Body2': WINE, 'Body3': POTN, 'Body4': PIT},
    },
}


def pitcher(x, R, c, s, M=None, k=B, rim=B2, potion=B3, lid=None, spots=True, tube=False, bub=3, bs=1.0, la=-62):
    # potion-flask pitcher along local +Y from its bottom c: round belly (or test tube), purple potion band, ribbed red
    # peristome, tilted lid leaf, mottled spots, glowing bubbles
    f = x.sub(M, c)
    if tube: prof = [(0, 0.0), (0.06, 0.2), (0.2, 0.3), (1.1, 0.3), (1.22, 0.26), (1.32, 0.22)]
    else: prof = [(0, 0.0), (0.08, 0.45), (0.3, 0.82), (0.55, 0.9), (0.8, 0.78), (1.0, 0.52), (1.2, 0.38), (1.42, 0.36)]
    prof = [(y * s, r * s) for (y, r) in prof]
    kinds = [potion, potion, potion, k, k, k, k] if not tube else [potion, potion, k, k, k]
    lathe(f, k, (0, 0, 0), prof, n=12, kinds=kinds)
    yt = prof[-1][0]; rt = prof[-1][1]
    f.ring(rim, (0, yt + 0.03 * s, 0), rt * 0.9, rt * 1.45, 0.12 * s, n=12)           # peristome
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        f.bc(rim, (rt * 1.3 * math.cos(a), yt + 0.08 * s, rt * 1.3 * math.sin(a)), (0.03 * s, 0.05 * s, 0.03 * s))
    if lid is not None:                                                               # lid leaf tilted back
        g = f.sub(Rx(D(la)), (0, yt + 0.1 * s, -rt * 1.25))
        g.hull(lid, [(rt * 1.5 * math.cos(2 * math.pi * i / 10), 0.0, -rt * 1.7 * (0.5 + 0.5 * math.sin(2 * math.pi * i / 10)))
                     for i in range(10) for _ in (0,)] + [(0, 0.06 * s, -rt * 0.8)])
        g.st(lid, (0, 0, 0), (0, 0.02, -rt * 2.0), 0.08 * s, 0.07 * s)
    if spots:
        for i in range(9):
            a = 2.4 * i + 0.4; yy = prof[3][0] + (prof[5][0] - prof[3][0]) * ((i * 0.37) % 1.0)
            rr = 0.0
            for (y0, r0), (y1, r1) in zip(prof[:-1], prof[1:]):
                if y0 <= yy <= y1: rr = r0 + (r1 - r0) * (yy - y0) / max(1e-6, y1 - y0)
            f.bc(rim, (rr * math.cos(a), yy, rr * math.sin(a)), (0.05 * s, 0.05 * s, 0.05 * s))
    if R.at(2):
        f.cyl(GL, (0, yt - 0.06 * s, 0), rt * 0.85, 0.06 * s, n=10)                  # glowing potion surface
        for i in range(bub):
            puff(f, GL, (0.08 * s * math.cos(i * 2.1), yt + (0.35 + 0.32 * i) * s * bs, 0.08 * s * math.sin(i * 2.1)), (0.09 - 0.015 * i) * s * 1.6, n=8)
    return f


def legs(x, R):                                   # POT: lab beaker, tick marks, spout, potion level band, bubbles
    prof = [(0.0, 1.08, B2), (0.18, 1.2, B), (2.56, 1.26, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.75, clumps=B3)
    x.hcyl(B3, 0.18, 1.0, 1.215, 1.23, 12)                                             # potion level band
    for f in x.around(5, -70, 70):                                                      # graduation ticks
        for j, y in enumerate((1.25, 1.55, 1.85, 2.15)):
            f.b(B4, 1.24, 1.3, y - 0.03, y + 0.03, -0.0, 0.3 if j % 2 == 0 else 0.16)
    g = x.sub(Ry(-D(45))); g.hull(B2, [(1.2, 2.55, -0.2), (1.2, 2.55, 0.2), (1.44, 2.84, 0.0), (1.25, 2.84, -0.24), (1.25, 2.84, 0.24)])
    for (px, pz, r) in ((0.5, 0.3, 0.16), (0.75, -0.35, 0.12), (0.3, -0.7, 0.1)):
        puff(x, B3, (px, SOIL_Y + r * 0.6, pz), r, n=8)
    pitcher(x, R, (0.62, SOIL_Y - 0.05, 0.62), 0.22, k=B, rim=B2, potion=B3, spots=False, tube=True, bub=0)


def torso(x, R):                                  # STEM: green stem wrapped by a glass condenser-coil tendril
    pts = [(0, 2.5, 0), (0.05, 3.7, 0.0), (-0.04, 4.9, 0.0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B3), n=8, collar=B4)
    q = []
    for i in range(41):
        t = i / 40; y = 2.9 + 2.7 * t; a = t * 2 * math.pi * 3.2; r = 0.52
        q.append((r * math.cos(a), y, r * math.sin(a)))
    x.tube(B2, q, 0.07, 0.07, seg=44)
    for (y, a) in ((3.4, 0.4), (4.4, 2.6), (5.2, 4.8)):                                # leaf nodes
        vleaf(x, B3, -a, (0.25 * math.cos(a), y, 0.25 * math.sin(a)), 0.5, 0.26, rise=0.2, droop=0.2, th=0.08, n=4, r0=0.0)
    for (y, a) in ((3.0, 1.0), (3.9, 3.3), (4.8, 5.5)):
        x.bc(B4, (0.36 * math.cos(a), y, 0.36 * math.sin(a)), 0.06)


def head(x, R):                                   # BLOOM: one big potion-flask pitcher + leaf skirt + bubbles
    neck(x, R, B4)
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.5
        vleaf(x, B4, -a, (0.2 * math.cos(a), 6.3, 0.2 * math.sin(a)), 0.9, 0.42, rise=0.15, droop=0.35, th=0.08, n=5, r0=0.0, tipk=B2)
    f = pitcher(x, R, (0, 6.18, 0), 1.16, lid=B2, bub=1, bs=0.4, la=-22)
    for sg in (-1, 1):                                                                 # fringed front wings
        for i in range(6):
            y = 6.5 + 0.18 * i; z = 1.12 - 0.08 * abs(i - 2.5)
            x.b(B2, sg * 0.2 - 0.04, sg * 0.2 + 0.04, y, y + 0.14, z - 0.02, z + 0.1)
            x.b(B2, sg * 0.2 - 0.03 + sg * 0.08, sg * 0.2 + 0.03 + sg * 0.08, y + 0.03, y + 0.09, z + 0.0, z + 0.06)
    if R.at(2):
        motes(x, (0, 7.3, 0), 1.8, 12, (GL, B3), seed=74, size=0.06, yr=0.75, shard=False)


def arms(x, R):                                   # LEAVES: Nepenthes lance leaf, tendril, hanging pitcher
    to = petiole(x, R, B, to=(0.8, 5.55, 0.05))
    vleaf(x, B, 0, to, 1.5, 0.66, rise=0.35, droop=0.5, th=0.1, n=7, r0=0.0, rib=B2, M=Ry(D(-8)) @ Rx(D(35)))
    tip = Vector(to) + Ry(D(-8)) @ Vector((1.5, 0.35 - 0.5, 0))
    x.tube(B, [tuple(tip), tuple(tip + Vector((0.3, 0.0, 0.2))), tuple(tip + Vector((0.35, -0.5, 0.35))), tuple(tip + Vector((0.2, -0.9, 0.35)))], 0.045, 0.035)
    pitcher(x, R, tuple(tip + Vector((0.2, -1.45, 0.35))), 0.44, k=B4, rim=B2, potion=B3, lid=B2, bub=2)
    vleaf(x, B, 0, (0.55, 5.45, -0.1), 1.2, 0.48, rise=0.25, droop=0.45, th=0.09, n=6, r0=0.0, rib=B2, M=Ry(D(35)) @ Rx(D(-25)))
    if R.at(2): vein(x, R, [(to[0] + 0.1, to[1] + 0.06, to[2] + 0.05), (1.6, 5.5, 0.2), (2.4, 5.1, 0.2)], t=2, w=0.035)


def shoulders(x, R):                              # FRUITS: two small hanging test-tube pitchers
    to = twig(x, R, B4, to=(1.45, 6.45, 0.05))
    x.tube(B4, [to, (2.0, 6.55, 0.08), (2.45, 6.4, 0.1)], 0.06, 0.045)
    for (p, L, s) in (((1.45, 6.45, 0.05), 0.35, 0.55), ((2.45, 6.4, 0.1), 0.25, 0.48)):
        b = hang(x, B4, p, L)
        pitcher(x, R, (b[0], b[1] - 1.42 * s, b[2]), s, k=B, rim=B2, potion=B3, tube=True, spots=True, lid=B2, bub=2)
    if R.at(2): motes(x, (1.95, 5.6, 0.05), 0.65, 6, (GL, B3), seed=8, size=0.05, yr=0.45)


def reactor(x, R):                                # FROND: fan of mottled strap leaves + two slim organ-pipe pitchers
    b = frond_mount(x, R, B2)
    fan(x, B, (0, 4.95, -1.05), 7, 1.6, 0.46, 55, 125, z=0.0, rib=B2, tipk=B4, th=0.08, dz=-0.09, kinds=(B, B4))
    for (px, s) in ((-0.42, 0.42), (0.42, 0.36)):
        pitcher(x, R, (px, 5.0, -1.4), s, k=B4, rim=B2, potion=B3, tube=True, spots=True, bub=2)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.75, 8, (GL, B3), seed=10, size=0.05, yr=0.8)


def wings(x, R):                                  # VINES: curling tendrils with mini flasks + rising bubbles
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.4, -1.2), (2.2, 6.9, -1.4), (2.85, 6.7, -1.5)], 0.08, 0.05)
    x.tube(B, [s, (1.3, 5.3, -1.3), (2.0, 4.85, -1.5), (2.7, 4.95, -1.55)], 0.07, 0.05)
    q = [(2.85 + 0.25 * math.cos(t), 6.45 + 0.25 * math.sin(t), -1.5) for t in [i * 0.5 for i in range(12)]]
    x.chain(B, q, 0.04, 0.035, step=0.06)
    for (p, sc) in (((2.2, 6.9, -1.4), 0.34), ((2.7, 4.95, -1.55), 0.3)):
        e = hang(x, B, p, 0.3)
        pitcher(x, R, (e[0], e[1] - 1.42 * sc, e[2]), sc, k=B4, rim=B2, potion=B3, spots=False, lid=B2, bub=0)
    for (p, a) in (((1.4, 6.4, -1.2), 25), ((1.3, 5.3, -1.3), -35)):
        vleaf(x, B, 0, p, 0.7, 0.3, rise=0.1, droop=0.2, th=0.08, n=5, r0=0.0, rib=B2, M=Rz(D(a)) @ Rx(D(75)))
    for i, c in enumerate(((2.0, 7.35, -1.45), (2.6, 7.6, -1.5), (3.2, 7.25, -1.55), (3.3, 5.6, -1.6))):
        puff(x, GL if R.at(2) else B3, c, 0.11 - 0.015 * (i % 2), n=8)


def core(x, R):                                   # SEED: round potion flask seed + bubble ring
    seed_base(x, R, DK)
    pitcher(x, R, (0, -0.62, 0), 0.92, k=B, rim=B2, potion=B3, lid=None, bub=0)
    x.cyl(B4, (0, 0.82, 0), 0.24, 0.26, n=8, r2=0.3)                                   # leafy cork
    for i in range(4):
        a = 2 * math.pi * i / 4 + 0.4
        vleaf(x, B4, -a, (0.1 * math.cos(a), 0.95, 0.1 * math.sin(a)), 0.4, 0.22, rise=0.25, droop=0.2, th=0.06, n=3, r0=0.0)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL,), seed=4, size=0.045, yr=0.7)
    for i in range(16):
        t0 = 2 * math.pi * i / 16; t1 = 2 * math.pi * (i + 1) / 16; r = 1.25
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0.02 * (i % 2)), (r * math.cos(t1), r * math.sin(t1), 0.02 * (i % 2)), 0.07, 0.07, up=(0, 0, 1))
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2; d = Vector((math.cos(a), math.sin(a), 0))
        puff(x, 'Ring2', tuple(d * 1.25), 0.11 if i % 2 else 0.08, n=8)
