# SUNNY - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: GIANT SMILING SUNFLOWER. Pot = sky-blue pot with white clouds and a gold sun-ray band; stem = teal stalk with
# leaf collars and gold rings; bloom = big wide sunflower (two rings of yellow / orange petals, longer at the sides),
# brown seed disc with a happy face (eyes with glowing highlights, smile, rosy cheeks), glowing sun-ray halo shards and
# orbiting sparks (T3); leaves = big teal heart leaves with gold veins; fruits = small round "sun berries" with rays;
# frond = sunburst fan of rays; vines = teal spiral sunbeam vines with mini sunflowers. Seed = striped sunflower seed
# with a spinning ring of sun rays.
# Differs from tinker (cog-shaped petals, metal look): soft round petals, face, sky/cloud pot, teal foliage.
import math
from mathutils import Vector
from pbase import *

YEL, ORA, SEED, SKY, WHITE, TEAL, TEAL2, GOLD = (1.0, 0.84, 0.12), (1.0, 0.52, 0.08), (0.42, 0.24, 0.10), (0.32, 0.62, 1.0), \
    (0.97, 0.98, 1.0), (0.08, 0.50, 0.62), (0.05, 0.34, 0.46), (1.0, 0.76, 0.20)
THEME = {
    'name': 'sunny',
    'colors': {'Body': YEL, 'Body2': ORA, 'Body3': SEED, 'Body4': TEAL, 'Dark': (0.18, 0.10, 0.05),
               'Ring1': YEL, 'Ring2': ORA},
    'slot_colors': {
        'legs': {'Body': SKY, 'Body2': WHITE, 'Body3': GOLD, 'Body4': ORA},
        'torso': {'Body': TEAL, 'Body2': TEAL2, 'Body3': GOLD, 'Body4': YEL},
        'arms': {'Body': TEAL, 'Body2': TEAL2, 'Body3': GOLD, 'Body4': YEL},
        'wings': {'Body': TEAL, 'Body2': YEL, 'Body3': ORA, 'Body4': SEED},
        'core': {'Body': (0.24, 0.17, 0.12), 'Body2': (0.95, 0.92, 0.82), 'Body3': GOLD, 'Body4': ORA},
    },
}


def sunflower(f, R, r_disc, rings, face=True, kd=B3):
    """sunflower in local frame f (face = local +Y, local -Z = 'up' on the face): rings = [(n, r0, Lmin, Lside, W, k, y, cup)]"""
    for (n, r0, L0, L1, W, k, y, cup) in rings:
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (k == B)) / n; ca, sa = math.cos(a), math.sin(a)
            L = L0 + (L1 - L0) * abs(ca)
            f.blade(k, (r0 * ca, y, r0 * sa), ((r0 + L) * ca, y + cup, (r0 + L) * sa), W, th=0.08, up=(0, 1, 0), mid=0.5, base=0.5)
    f.cyl(kd, (0, 0.04, 0), r_disc, 0.16, n=14)
    lathe(f, kd, (0, 0.1, 0), [(0.0, r_disc * 0.92), (0.05, r_disc * 0.8), (0.09, 0.0)], n=14)
    f.ring(DK, (0, 0.12, 0), r_disc * 0.86, r_disc * 0.95, 0.05, n=14)
    if face:
        for sd in (1, -1):
            puff(f, DK, (0.22 * sd * r_disc / 0.6, 0.18, -0.12 * r_disc / 0.6), 0.1 * r_disc / 0.6, ry=0.045, n=8)
            puff(f, EY, (0.25 * sd * r_disc / 0.6, 0.215, -0.15 * r_disc / 0.6), 0.035 * r_disc / 0.6, ry=0.02, n=6)
            puff(f, B2, (0.38 * sd * r_disc / 0.6, 0.17, 0.1 * r_disc / 0.6), 0.08 * r_disc / 0.6, ry=0.03, n=6)
        q = [((-0.3 + 0.6 * t) * r_disc / 0.6, 0.18, (0.1 + 0.16 * (1 - (2 * t - 1) ** 2)) * r_disc / 0.6) for t in [i / 6 for i in range(7)]]
        for a, b in zip(q[:-1], q[1:]): f.st(DK, a, b, 0.06 * r_disc / 0.6, 0.04, up=(0, 1, 0))


def legs(x, R):                                   # POT: sky-blue pot, white clouds, gold sun-ray band
    prof = [(0.0, 0.95, B), (0.3, 1.14, B), (1.4, 1.22, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.42, clumps=B4)
    for f, (y, s) in zip(x.around(3, -64, 64), ((1.35, 1.0), (1.85, 0.85), (1.2, 0.9))):   # clouds
        for (dy, dz, r) in ((0.0, 0.0, 0.22), (0.05, 0.25, 0.17), (0.04, -0.24, 0.16), (0.16, 0.08, 0.17)):
            puff(f, B2, (1.2, y + dy * s, dz * s), r * s, ry=r * s * 0.9, n=8, M=Rz(D(-90)))
    for f in x.around(6, -80, 80):                                           # sun-ray band
        f.shard(B3, (1.26, 2.3, 0), (1.32, 2.48, 0), 0.07, n=4, tip=0.4)
    for f in x.around(2, -40, 40):
        f.sub(Ry(D(90))).star(B4, (0, 0.85, 1.21), 0.15, th=0.06)


def torso(x, R):                                  # STEM: teal stalk with leaf collars + gold rings
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B2), n=8, collar=B3)
    for (y, a0) in ((3.3, 30), (4.4, 120)):
        for k in range(2):
            a = D(a0 + 180 * k)
            heart(x, B, (0.3 * math.cos(a), y, 0.3 * math.sin(a)), 0.6, 0.42, Ry(-a) @ Rz(D(25)), rise=0.1, droop=0.25, vein=B3, th=0.07, n=5)
    for y in (3.85, 5.0): x.cyl(B3, (0, y, 0), 0.4, 0.1, n=8)


def head(x, R):                                   # BLOOM: wide smiling sunflower + sun-ray halo
    neck(x, R, B4)
    x.cyl(B4, (0, 6.45, -0.1), 0.3, 0.4, n=8)
    f = x.sub(Rx(D(68)), (0, 7.1, 0.2))
    for i in range(10):                                                      # green-teal sepals behind
        a = 2 * math.pi * (i + 0.5) / 10
        f.blade(B4, (0.4 * math.cos(a), -0.12, 0.4 * math.sin(a)), (0.85 * math.cos(a), -0.2, 0.85 * math.sin(a)), 0.22, th=0.06, up=(0, 1, 0))
    sunflower(f, R, 0.62, [(16, 0.5, 0.5, 1.05, 0.34, B2, -0.04, -0.02), (14, 0.55, 0.42, 0.85, 0.32, B, 0.02, 0.05)])
    if R.at(2):
        for i in range(8):                                                   # glowing petal veins (front ring)
            a = 2 * math.pi * (i + 0.5) / 8 + 0.2; ca, sa = math.cos(a), math.sin(a)
            f.st(GL, (0.66 * ca, 0.09, 0.66 * sa), ((0.62 + 0.38 + 0.4 * abs(ca)) * ca, 0.11, (0.62 + 0.38 + 0.4 * abs(ca)) * sa), 0.04, 0.03, up=(0, 1, 0))
    if R.at(3):                                                              # sun-ray halo (sides) + sparks
        for i in range(10):
            a = D(-40 + 80 * (i % 5) / 4) + (math.pi if i >= 5 else 0); ca, sa = math.cos(a), math.sin(a)
            f.shard(GL if i % 2 else AC, (1.72 * ca, -0.15, 1.05 * sa), (1.98 * ca, -0.15, 1.2 * sa), 0.07, n=4, tip=0.5, btip=0.5)
        motes(x, (0, 7.2, 0), 1.6, 10, (GL, AC), seed=23, size=0.05, yr=0.6)


def arms(x, R):                                   # LEAVES: big teal heart leaves with gold veins
    petiole(x, R, B, to=(0.75, 5.5, 0.05))
    heart(x, B, (0.75, 5.5, 0.08), 1.65, 1.15, Rz(D(-10)) @ Rx(D(70)), rise=0.25, droop=0.7, vein=GL if R.at(2) else B3, th=0.09, n=7)
    heart(x, B2, (0.7, 5.3, 0.02), 1.15, 0.8, Rz(D(-58)) @ Rx(D(74)), rise=0.15, droop=0.5, vein=B3, th=0.09, n=6)
    if R.at(3): motes(x, (2.0, 5.1, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5)


def sunberry(x, R, c, r):
    puff(x, B, c, r, n=10, kinds=(B2, B, B))
    for i in range(8):
        a = 2 * math.pi * i / 8; d = Vector((math.cos(a), math.sin(a), 0))
        x.shard(B2, tuple(Vector(c) + d * r * 0.9), tuple(Vector(c) + d * r * 1.45), r * 0.16, n=4, tip=0.4)
    puff(x, GL if R.at(2) else B3, (c[0], c[1], c[2] + r * 0.86), r * 0.3, ry=r * 0.1, n=8, M=Rx(D(90)))


def shoulders(x, R):                              # FRUITS: sun berries
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.06, 0.05)
    for (p, r, L) in (((1.3, 6.55, 0.0), 0.3, 0.2), ((2.4, 6.55, 0.05), 0.26, 0.3)):
        b = hang(x, B4, p, L, 0.04)
        sunberry(x, R, (b[0], b[1] - r * 1.05, b[2]), r)
    x.star(B, (1.9, 6.85, 0.05), 0.14, th=0.05)
    if R.at(3): motes(x, (1.85, 5.7, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: sunburst fan of rays
    frond_mount(x, R, B4)
    for i in range(11):
        a = D(40 + 100 * i / 10); L = 2.0 if i % 2 == 0 else 1.45
        d = Vector((math.cos(a), math.sin(a), 0)); p0 = Vector((0, 4.85, -1.2 - 0.06 * (i % 2)))
        L = min(L, 1.0 / max(abs(d.x), 0.01))
        x.blade(B if i % 2 == 0 else B2, tuple(p0 + d * 0.2), tuple(p0 + d * L), 0.42, th=0.08, up=(0, 0, 1), mid=0.45)
        if R.at(2) and i % 2 == 0: x.st(GL, tuple(p0 + d * 0.35 + Vector((0, 0, 0.06))), tuple(p0 + d * L * 0.7 + Vector((0, 0, 0.06))), 0.05, 0.05, up=(0, 0, 1))
    disc(x, B3, (0, 4.85, -1.08), Rx(D(90)), 0.36, 0.14, n=12, grooves=((0.24, 0.29),))
    if R.at(3): orbit(x, (0, 5.9, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: teal spiral sunbeam vines + mini sunflowers
    s = vine_root(x, R, B)
    for (pts, j) in (([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.0, 7.2, -1.5)], 0), ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.1, -1.6)], 1)):
        c = crv(pts, 10)
        x.chain(B, [tuple(p) for p in c], 0.09, 0.05, step=0.1)
        for t in (3, 7):
            p = c[t]
            heart(x, B, tuple(p), 0.45, 0.32, Rz(D(60 if j == 0 else -60)) @ Rx(D(80)), rise=0.1, droop=0.2, th=0.06, n=4)
        g = x.sub(Rx(D(80)) @ Ry(D(0)), tuple(c[10] + Vector((0, 0.05, 0.12))), 0.55)
        sunflower(g, R, 0.42, [(10, 0.38, 0.38, 0.5, 0.3, B2, 0.0, 0.05)], face=False, kd=B4)
        if R.at(2): x.shard(GL, tuple(c[5] + Vector((0, 0.1, 0))), tuple(c[5] + Vector((0, 0.45, 0))), 0.06, n=4, tip=0.5, btip=0.5)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: striped sunflower seed + spinning sun-ray ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.05, 0), [(0.0, 0.0), (0.12, 0.5), (0.55, 0.7), (1.2, 0.6), (1.8, 0.3), (2.25, 0.0)], n=12,
          lobes=8, dent=0.06, kinds=(B, B2), M=Rz(D(0)))
    if R.at(1):
        for a in (0.4, 2.5, 4.5): puff(x, GL, (0.68 * math.cos(a), -0.3, 0.68 * math.sin(a)), 0.09, ry=0.14, n=6)
    for i in range(12):                                                      # Ring1 rays in the XY plane
        a = 2 * math.pi * i / 12; d = Vector((math.cos(a), math.sin(a), 0))
        x.shard('Ring1' if i % 2 == 0 else 'Ring2', tuple(d * 1.02), tuple(d * (1.42 if i % 2 == 0 else 1.28)), 0.09, n=4, tip=0.4)
    torus(x, 'Ring2', (0, 0, 0), 1.0, 0.06, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
