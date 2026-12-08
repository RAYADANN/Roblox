# VINYL - Overmind components (rank 15, T2 + strong glow), seed Kernel (rank 12, T2).
# Idea: black record lily. Plant first: a water lily whose pads are vinyl records (black, raised grooves, hot-pink
# label, V-notch like a real lily pad). Bloom = big pale-pink lily sitting on a tilted record pad; fruits = music-note
# berries (eighth notes, one beamed pair), frond = fan of upright record pads, vines = runner with mini pads and notes.
# Pot = black grooved pot with a pink label band and teal water. T2 adds a glowing groove and floating glow notes.
import math
from mathutils import Vector
from pbase import *

REC, GROOVE, PINK, LILY, TEAL, STEM, STEM2, WHITE, INK = (0.10, 0.10, 0.13), (0.34, 0.34, 0.42), (1.0, 0.28, 0.55), \
    (1.0, 0.84, 0.92), (0.16, 0.72, 0.78), (0.22, 0.62, 0.48), (0.14, 0.44, 0.40), (0.97, 0.97, 0.97), (0.06, 0.08, 0.16)
THEME = {
    'name': 'vinyl', 'tierup': (10, 2),
    'colors': {'Body': REC, 'Body2': GROOVE, 'Body3': PINK, 'Body4': STEM, 'Dark': INK, 'Ring1': PINK, 'Ring2': WHITE},
    'slot_colors': {
        'legs': {'Body': REC, 'Body2': GROOVE, 'Body3': PINK, 'Body4': TEAL},
        'torso': {'Body': STEM, 'Body2': STEM2, 'Body3': PINK, 'Body4': REC},
        'head': {'Body': REC, 'Body2': GROOVE, 'Body3': PINK, 'Body4': LILY},
        'shoulders': {'Body': STEM, 'Body2': REC, 'Body3': PINK, 'Body4': WHITE},
        'wings': {'Body': STEM, 'Body2': REC, 'Body3': PINK, 'Body4': GROOVE},
        'core': {'Body': REC, 'Body2': GROOVE, 'Body3': PINK, 'Body4': LILY},
    },
}


def pad(x, R, c, M, r, k=B, gk=B2, lk=B3, n=14, th=0.08, glow=False):
    # record lily pad: wedge sectors with a V-notch toward local -X, raised groove arcs, pink label
    f = x.sub(M, c)
    for i in range(n):
        if i == n // 2: continue
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n; t = th * (1.0 + 0.15 * (i % 2))
        f.hull(k, [(rr * math.cos(a), dy, rr * math.sin(a)) for a in (a0, a1) for rr in (0.0, r) for dy in (-t / 2, t / 2)])
    for j, q in enumerate((0.45, 0.72)):
        kk = GL if (glow and j == 1) else gk
        for i in range(n):
            if i in (n // 2 - 1, n // 2): continue
            a0 = 2 * math.pi * (i + 0.5) / n; a1 = 2 * math.pi * (i + 1.5) / n
            f.st(kk, (q * r * math.cos(a0), 0, q * r * math.sin(a0)), (q * r * math.cos(a1), 0, q * r * math.sin(a1)), 0.04, th * 1.3 + 0.04)
    f.cyl(lk, (0, 0, 0), 0.24 * r, th * 1.3 + 0.07, n=10)
    return f


def note(x, R, c, s=1.0, k=B2, flag=B3, M=None, glow=False):
    # eighth-note berry: round head, stem up, curled flag
    f = x.sub(M, c)
    puff(f, k, (0, 0, 0), 0.2 * s, ry=0.15 * s, n=8, M=Rz(D(25)))
    f.st(k, (0.16 * s, 0.02 * s, 0), (0.16 * s, 0.68 * s, 0), 0.06 * s)
    f.tube(flag, [(0.17 * s, 0.68 * s, 0), (0.34 * s, 0.5 * s, 0), (0.38 * s, 0.3 * s, 0)], 0.06 * s, 0.04 * s, seg=3)
    if glow: f.bc(GL, (-0.06 * s, 0.07 * s, 0.13 * s), (0.04 * s, 0.03 * s, 0.03 * s))
    return f


def lily(x, R, c, M, s=1.0):
    f = x.sub(M, c)
    petal_ring(f, (0, 0, 0), None, 10, 0.18 * s, 0.85 * s, 0.42 * s, kinds=(B4,), th=0.08, cup=0.5 * s, rot=0.1, tipk=B3)
    petal_ring(f, (0, 0.08, 0), None, 8, 0.12 * s, 0.6 * s, 0.34 * s, kinds=(B4, B3), th=0.07, cup=0.75 * s, rot=0.5, lift=0.05)
    puff(f, GL if R.at(2) else B3, (0, 0.22 * s, 0), 0.16 * s, ry=0.12 * s, n=8)
    for i in range(7):
        a = 2 * math.pi * i / 7; f.st(B3, (0.06 * s * math.cos(a), 0.2 * s, 0.06 * s * math.sin(a)), (0.22 * s * math.cos(a), 0.45 * s, 0.22 * s * math.sin(a)), 0.035)
    return f


def legs(x, R):                                   # POT: black grooved pot, pink label band, teal water
    prof = [(0.0, 0.92, B), (0.22, 1.06, B), (1.4, 1.2, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.26, rim_out=0.12, band=0.4, clumps=B4)
    for y in (0.7, 0.95, 2.05, 2.3):
        r = 1.06 + 0.14 * (y - 0.22) / 1.18 if y < 1.4 else 1.2 + 0.12 * (y - 1.4) / 1.16
        x.hring(GL if (R.at(2) and y == 2.05) else B2, y - 0.035, y + 0.035, r - 0.05, r + 0.03, 12)
    x.hring(B3, 1.25, 1.7, 1.12, 1.22, 12, ro1=1.26, ri1=1.16)
    pad(x, R, (0.55, SOIL_Y + 0.05, 0.4), Ry(D(30)), 0.32, k=B4, gk=B2, lk=B3, n=10, th=0.05)
    note(x, R, (0.75, SOIL_Y + 0.05, -0.45), 0.4, k=B, flag=B3)


def torso(x, R):                                  # STEM: lily stem with pink label rings and a small pad
    pts = [(0, 2.5, 0), (0.05, 3.7, 0.02), (-0.03, 4.9, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B2), n=8, collar=B3)
    for y in (3.4, 4.6):
        x.ring(B3, (0, y, 0), 0.3, 0.42, 0.12, n=8)
        x.ring(B4, (0, y, 0), 0.25, 0.46, 0.05, n=8)
    x.st(B, (0.25, 3.9, 0.15), (0.6, 4.2, 0.35), 0.07)
    pad(x, R, (0.62, 4.22, 0.36), Rx(D(-20)) @ Rz(D(-15)), 0.32, k=B4, gk=B2, lk=B3, n=10, th=0.05)


def head(x, R):                                   # BLOOM: big lily on a tilted vinyl record pad
    neck(x, R, B)
    f = disc(x, B, (0, 6.98, 0.05), Rx(D(25)), 1.85, 0.1, n=20,
             grooves=((0.78, 0.83), (1.05, 1.1), (1.33, 1.38), (1.6, 1.65)), gk=B2, label=0.62, lk=B3)
    if R.at(2): f.ring(GL, (0, 0, 0), 1.18, 1.23, 0.14, n=20)
    for a0 in (0.3, 3.4):                                            # vinyl sheen arcs
        for i in range(3):
            a = a0 + 0.22 * i; b = a + 0.22
            f.st(B4, (1.47 * math.cos(a), 0.06, 1.47 * math.sin(a)), (1.47 * math.cos(b), 0.06, 1.47 * math.sin(b)), 0.05, 0.03)
    lily(f, R, (0, 0.08, 0), None, 1.02)
    if R.at(2):
        note(x, R, (-1.55, 7.55, -0.5), 0.55, k=GL, flag=GL)
        note(x, R, (1.45, 7.4, 0.7), 0.45, k=GL, flag=B3)
        motes(x, (0, 7.3, 0), 1.9, 12, (GL, B3, AC), seed=85, size=0.065, yr=0.7, shard=True)


def arms(x, R):                                   # LEAVES: record lily pads with V-notch
    to = petiole(x, R, B4, to=(0.85, 5.5, 0.05))
    x.tube(B4, [to, (1.3, 5.55, 0.1), (1.62, 5.5, 0.12)], 0.08, 0.06)
    pad(x, R, (1.75, 5.48, 0.12), Rz(D(-10)) @ Rx(D(22)), 1.0, glow=R.at(2))
    x.tube(B4, [(0.5, 5.45, -0.05), (0.85, 5.95, -0.3), (1.0, 6.15, -0.4)], 0.06, 0.05)
    pad(x, R, (1.05, 6.2, -0.45), Rz(D(-25)) @ Rx(D(-15)) @ Ry(D(40)), 0.6)
    if R.at(2): motes(x, (2.0, 5.9, 0.1), 0.6, 6, (GL, B3), seed=6, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: music-note berries (a beamed pair + single notes)
    to = twig(x, R, B, to=(1.35, 6.4, 0.05))
    x.tube(B, [to, (1.95, 6.62, 0.08), (2.55, 6.42, 0.1)], 0.06, 0.045)
    for (p, s, k) in (((1.35, 6.38, 0.05), 0.9, B2), ((2.55, 6.4, 0.1), 0.85, B3)):
        note(x, R, (p[0] - 0.15 * s, p[1] - 0.7 * s, p[2]), s, k=k, flag=B3 if k == B2 else B2, glow=R.at(2))
    for (dx, k) in ((-0.2, B2), (0.25, B3)):                         # beamed pair
        c = (1.95 + dx, 6.62 - 0.85, 0.08)
        puff(x, k, c, 0.19, ry=0.14, n=8, M=Rz(D(25)))
        x.st(B2, (c[0] + 0.15, c[1] + 0.02, c[2]), (c[0] + 0.15, 6.5, c[2]), 0.06)
        if R.at(2): x.bc(GL, (c[0] - 0.06, c[1] + 0.07, c[2] + 0.13), (0.04, 0.03, 0.03))
    x.st(B3, (1.88, 6.47, 0.08), (2.43, 6.47, 0.08), 0.1, 0.08)
    if R.at(2): motes(x, (1.95, 5.5, 0.05), 0.6, 6, (GL, B3), seed=8, size=0.05, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: fan of upright record pads + reeds
    frond_mount(x, R, B2)
    for i, a in enumerate((65, 115)):
        vleaf(x, B4, 0, (0, 4.95, -1.15 - 0.06 * i), 1.75, 0.36, rise=0.0, droop=0.0, th=0.07, n=5, r0=0.1, M=Rz(D(a)) @ Rx(D(90)))
    for (c, r, tilt) in (((0.0, 6.0, -1.32), 0.95, 0), ((-0.44, 5.05, -1.55), 0.58, 12), ((0.44, 5.05, -1.6), 0.58, -12)):
        x.st(B4, (0, 4.95, -1.0), (c[0], c[1], c[2] + 0.05), 0.07)
        pad(x, R, c, Rz(D(tilt)) @ Rx(D(90)) @ Ry(D(90)), r, glow=R.at(2) and r > 0.9)
    if R.at(2):
        x.b(GL, -0.035, 0.035, 4.6, 5.25, -1.06, -1.0)
        motes(x, (0, 6.1, -1.4), 0.7, 8, (GL, B3), seed=10, size=0.05, yr=0.7, shard=True)


def wings(x, R):                                  # VINES: runner with mini record pads and notes
    s = vine_root(x, R, B)
    pts = [s, (1.4, 6.5, -1.2), (2.3, 6.95, -1.45), (2.95, 6.7, -1.6)]
    x.tube(B, pts, 0.08, 0.05, seg=10)
    for (p, r, yw) in (((1.45, 6.55, -1.2), 0.45, 20), ((2.4, 7.0, -1.45), 0.55, -30)):
        pad(x, R, (p[0], p[1] + 0.06, p[2]), Ry(D(yw)) @ Rx(D(15)), r, k=B2, gk=B4, lk=B3, n=12)
    q = [s, (1.3, 5.4, -1.3), (2.1, 5.0, -1.5)] + [(2.45 + 0.28 * (1 - 0.12 * k) * math.cos(t), 5.1 + 0.28 * (1 - 0.12 * k) * math.sin(t), -1.55) for k, t in enumerate([3.3, 2.2, 1.1, 0.0, -1.1])]
    x.tube(B, q, 0.08, 0.05, seg=12)
    note(x, R, (2.95, 5.6, -1.6), 0.65, k=B2, flag=B3, glow=R.at(2))
    note(x, R, (1.6, 4.6, -1.45), 0.5, k=B3, flag=B2)
    if R.at(2): motes(x, (2.2, 6.0, -1.3), 0.8, 8, (GL, B3, AC), seed=22, size=0.05, yr=0.9, shard=True)


def core(x, R):                                   # SEED: mini record with a lily bud on the label
    seed_base(x, R, DK)
    f = disc(x, B, (0, 0.0, 0), Rx(D(90)), 1.05, 0.22, n=18, grooves=((0.5, 0.55), (0.72, 0.77), (0.92, 0.96)), gk=B2, label=0.4, lk=B3)
    if R.at(2): f.ring(GL, (0, 0, 0), 0.62, 0.66, 0.26, n=18)
    for i in range(5):
        g = f.sub(Ry(D(72 * i)), (0, 0.12, 0)); cup_petal(g.sub(Rz(D(-6))), B4, 0.5, 0.22, 0.12, n=4, th=0.06, tipk=B3)
    if R.at(2): motes(x, (0, 0.1, 0), 1.0, 9, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
    for i in range(16):
        a = 2 * math.pi * i / 16; a2 = 2 * math.pi * (i + 1) / 16
        x.hull('Ring1' if i % 2 else 'Ring2', [(r * math.cos(b), r * math.sin(b), z) for b in (a + 0.03, a2 - 0.03) for r in (1.16, 1.34) for z in (-0.07, 0.07)])
