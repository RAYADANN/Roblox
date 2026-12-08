# KRAKEN - Firmware components (rank 18, pushed to T3 via tierup), seed Blackhat (rank 14, T2).
# Idea: tentacle SEA-ANEMONE plant (plant first, the kraken is in the tentacles). Pot = navy reef-stone pot with cream
# spiral shells, coral sprigs and bubbles; stem = coral column wound by a tentacle with barnacles; bloom = big anemone:
# coral column + violet oral disc with a glowing mouth, a fountain of outer tentacles with suckers curling out and an
# inner crown of tentacles with glowing tips, orbiting bubble ring (T3); leaves = two curling kraken-arm tentacles +
# violet kelp ribbon; fruits = small clams holding glowing pearls; frond = violet sea-fan lattice with polyps; vines =
# long spiral tentacles with glowing tips. Seed = anemone polyp with a tentacle crown and a spinning tentacle ring.
# Differs from invader (magenta maw, teal tentacles): coral/violet anemone fountain, no mouth teeth, ocean palette.
import math
from mathutils import Vector
from pbase import *

CORAL, VIOLET, CREAM, AQUA, NAVY, DEEP = (1.0, 0.45, 0.36), (0.55, 0.25, 0.88), (0.98, 0.90, 0.80), (0.30, 0.90, 0.95), \
    (0.12, 0.18, 0.42), (0.20, 0.12, 0.45)
THEME = {
    'name': 'kraken', 'tierup': (18, 3),
    'colors': {'Body': CORAL, 'Body2': VIOLET, 'Body3': CREAM, 'Body4': AQUA, 'Dark': (0.05, 0.07, 0.16),
               'Ring1': CORAL, 'Ring2': VIOLET},
    'slot_colors': {
        'legs': {'Body': NAVY, 'Body2': DEEP, 'Body3': CREAM, 'Body4': CORAL},
        'reactor': {'Body': VIOLET, 'Body2': DEEP, 'Body3': CREAM, 'Body4': AQUA},
    },
}


def clam(x, R, c, M, s):
    """open clam (two scalloped half domes hinged at the back) holding a glowing pearl; opens along local +Z"""
    f = x.sub(M, c)
    lo = f.sub(Rx(D(8)))
    up = f.sub(Rx(D(-38)))
    for g, sg in ((lo, -1), (up, 1)):
        lathe(g, B, (0, 0, 0.0), [(0.0, 0.42 * s), (0.08 * s * sg if sg > 0 else 0.0, 0.4 * s), (0.16 * s, 0.0)] if sg > 0 else
              [(-0.16 * s, 0.0), (-0.08 * s, 0.4 * s), (0.0, 0.42 * s)], n=10, lobes=0, M=Rx(D(0)))
        for i in range(5):
            a = math.pi * (i + 0.5) / 5
            g.st(B2, (0, 0.02 * sg * s, 0), (0.4 * s * math.cos(a), 0.06 * sg * s, 0.4 * s * math.sin(a)), 0.05 * s, 0.05 * s)
    puff(f, GL if R.at(2) else B3, (0, 0.12 * s, 0.12 * s), 0.17 * s, n=8)


def legs(x, R):                                   # POT: navy reef stone, spiral shells, coral sprigs, bubbles
    prof = [(0.0, 0.95, B), (0.3, 1.14, B), (1.2, 1.22, B), (2.0, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=10, rim_h=0.24, rim_out=0.1, band=0.55, clumps=B3)
    for i, f in enumerate(x.around(4, -75, 75)):
        f.b(B2, 1.17, 1.3, 1.05, 1.35, -0.4, 0.4)
        if i % 2 == 0:
            lathe(f, B3, (1.2, 1.6, 0.0), [(0.0, 0.0), (0.05, 0.24), (0.14, 0.2), (0.2, 0.1), (0.24, 0.0)], n=8, M=Rz(D(-90)), lobes=0)
            f.st(B4, (1.36, 1.6, 0.0), (1.36, 1.8, 0.14), 0.05, 0.05, up=(1, 0, 0))
        else:
            for (dy, dz, h) in ((0, 0, 0.5), (0.2, 0.18, 0.32), (0.15, -0.16, 0.28)):
                f.st(B4, (1.27, 1.7 + dy * 0.3, dz * 0.4), (1.38, 1.7 + h, dz), 0.07, 0.07, up=(1, 0, 0))
        puff(f, GL if R.at(2) else B3, (1.3, 0.55, 0.25 * (1 if i % 2 else -1)), 0.08, n=6)
    for (px, pz) in ((0.55, 0.55), (0.9, -0.4)):
        puff(x, B4, (px, SOIL_Y + 0.08, pz), 0.14, ry=0.1, n=8)
        for j in range(5):
            a = 2 * math.pi * j / 5
            x.st(B4, (px + 0.08 * math.cos(a), SOIL_Y + 0.12, pz + 0.08 * math.sin(a)),
                 (px + 0.18 * math.cos(a), SOIL_Y + 0.28, pz + 0.18 * math.sin(a)), 0.04, 0.04)


def torso(x, R):                                  # STEM: coral column, tentacle wrap, barnacles
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.0), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.42, 0.33, kinds=(B, B), n=8, collar=B2)
    q = []
    for i in range(22):
        t = i / 21; a = t * 2 * math.pi * 1.3 + 1.0; r = 0.42 - 0.07 * t
        q.append((r * math.cos(a), 2.85 + 2.8 * t, r * math.sin(a)))
    x.chain(B2, q, 0.1, 0.06, step=0.12)
    for (a, y) in ((0.4, 3.3), (2.4, 3.9), (4.4, 4.55), (1.4, 5.1)):
        d = (math.cos(a), 0, math.sin(a))
        x.cyl(B3, (0.4 * d[0], y, 0.4 * d[2]), 0.11, 0.1, n=6) if False else \
            lathe(x, B3, (0.36 * d[0], y, 0.36 * d[2]), [(0.0, 0.12), (0.1, 0.1), (0.14, 0.05), (0.15, 0.0)], n=6,
                  M=Vector(d).to_track_quat('Y', 'Z').to_matrix())
    if R.at(1):
        for y in (3.0, 4.2, 5.4): x.ring(GL, (0, y, 0), 0.38, 0.45, 0.05, n=8)


def head(x, R):                                   # BLOOM: anemone fountain of tentacles + inner glowing crown
    neck(x, R, B)
    lathe(x, B, (0, 6.12, 0), [(0.0, 0.32), (0.35, 0.45), (0.62, 0.78), (0.8, 0.92), (0.88, 0.0)], n=12)
    x.cyl(B2, (0, 6.98, 0), 0.86, 0.1, n=12)
    for i in range(10):                                                      # stubby rim tentacles (petal ring)
        a = 2 * math.pi * (i + 0.5) / 10; d = Vector((math.cos(a), 0, math.sin(a)))
        p0 = Vector((0, 6.98, 0)) + d * 0.72; p1 = p0 + d * 0.32 + Vector((0, 0.32, 0))
        horn(x, B3 if i % 2 else B2, [tuple(p0), tuple(p0.lerp(p1, 0.5) + Vector((0, 0.08, 0))), tuple(p1)], 0.11, 0.05, n=4, seg=2)
        if i % 2 == 0: x.bc(GL if R.at(2) else B4, tuple(p1 + (p1 - p0).normalized() * 0.04), 0.05)
    x.ring(B4 if not R.at(1) else GL, (0, 7.06, 0), 0.12, 0.26, 0.06, n=10)
    x.cyl(DK, (0, 7.05, 0), 0.12, 0.06, n=8)
    for i in range(9):                                                       # outer fountain
        a = D(90 + 40 * i); ca, sa = math.cos(a), math.sin(a)
        P = [(0.55 * ca, 6.95, 0.55 * sa), (1.05 * ca, 7.45, 1.05 * sa), (1.55 * ca, 7.55, 1.55 * sa),
             (1.85 * ca, 7.15, 1.85 * sa), (1.75 * ca, 6.85, 1.75 * sa)]
        tentacle(x, P, 0.15, 0.04, k=B, sk=B3, n=8, suck=(i % 3 == 0), side=(-sa, 0, ca), tipk=B2)
    for i in range(6):                                                       # inner crown, glowing tips
        a = D(110 + 60 * i); ca, sa = math.cos(a), math.sin(a)
        P = [(0.3 * ca, 7.0, 0.3 * sa), (0.55 * ca, 7.55, 0.55 * sa), (0.8 * ca, 7.95, 0.8 * sa), (0.6 * ca, 8.05, 0.6 * sa)]
        c = tentacle(x, P, 0.1, 0.05, k=B2, sk=B3, n=6, suck=False)
        puff(x, GL if R.at(2) else B4, tuple(c[-1]), 0.09, n=6)
    if R.at(3):
        orbit(x, (0, 7.6, 0), 1.3, 10, M=Rx(D(10)), kinds=(B4, GL), size=0.08, shard=True)
        motes(x, (0, 7.6, 0), 1.6, 8, (GL, AC), seed=31, size=0.05, yr=0.5)


def arms(x, R):                                   # LEAVES: curling kraken-arm tentacles + kelp ribbon
    petiole(x, R, B, to=(0.55, 5.45, 0.05))
    tentacle(x, [(0.5, 5.45, 0.05), (1.3, 5.75, 0.25), (2.1, 5.55, 0.4), (2.7, 5.0, 0.45), (2.85, 4.4, 0.4),
                 (2.55, 4.15, 0.35), (2.35, 4.4, 0.35)], 0.17, 0.05, k=B2, sk=B3, n=16, side=(0, 0, 1), tipk=B4)
    tentacle(x, [(0.5, 5.35, 0.0), (1.1, 4.8, 0.2), (1.6, 3.9, 0.3), (1.6, 3.2, 0.25), (1.35, 2.95, 0.2), (1.25, 3.2, 0.2)],
             0.12, 0.04, k=B2, sk=B3, n=12, side=(0, 0, 1), tipk=B4)
    c = crv([(0.45, 5.4, -0.1), (1.1, 6.0, -0.3), (1.8, 6.35, -0.45), (2.5, 6.2, -0.6)], 8)
    for i in range(8):
        a, b = c[i], c[i + 1]; tw = math.sin(i * 0.8) * 0.5
        x.st(B4, tuple(a), tuple(b + (b - a) * 0.1), 0.36 - 0.025 * i, 0.06, up=(0, math.cos(tw), math.sin(tw) + 0.3))
    if R.at(2): vein(x, R, [(0.6, 5.45, -0.1), (1.2, 6.03, -0.3), (1.9, 6.38, -0.47)], t=2, w=0.05)
    if R.at(3):
        orbit(x, (2.4, 4.4, 0.35), 0.35, 5, M=Rx(D(80)), kinds=(GL, B4), size=0.05)


def shoulders(x, R):                              # FRUITS: clams with glowing pearls
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, s) in (((1.3, 6.55, 0.0), 1.0), ((2.4, 6.55, 0.05), 0.85)):
        b = hang(x, B2, p, 0.45, 0.05)
        clam(x, R, (b[0], b[1] - 0.25 * s, b[2]), Rx(D(-10)), s)
    puff(x, B3, (1.9, 6.82, 0.05), 0.1, n=6)
    if R.at(2): motes(x, (1.85, 5.6, 0.1), 0.6, 6, (GL, B4), seed=8, size=0.05, yr=0.4)


def reactor(x, R):                                # FROND: violet sea-fan lattice with polyps
    frond_mount(x, R, B2)
    cx, cy, z = 0.0, 4.75, -1.3
    tips = []
    for i in range(7):
        a = D(55 + 70 * i / 6); L = 2.05 if i == 3 else (1.85 if i in (2, 4) else 1.55)
        p0 = Vector((cx, cy, z)); p1 = p0 + Vector((math.cos(a), math.sin(a), 0)) * L
        mid = p0.lerp(p1, 0.5) + Vector((0.08 * (i - 3), 0.05, -0.04 * (i % 2)))
        x.tube(B, [tuple(p0), tuple(mid), tuple(p1)], 0.08, 0.04, seg=4)
        tips.append((p0, mid, p1))
        puff(x, GL if R.at(2) else B4, tuple(p1), 0.07, n=6)
    for t in (0.45, 0.75):
        for i in range(6):
            a = tips[i][0].lerp(tips[i][2], t) + Vector((0, 0, -0.06)); b = tips[i + 1][0].lerp(tips[i + 1][2], t) + Vector((0, 0, -0.06))
            x.st(B2, tuple(a), tuple(b), 0.05, 0.05, up=(0, 0, 1))
            if i % 2 == 0: puff(x, B3, tuple(a.lerp(b, 0.5) + Vector((0, 0, 0.06))), 0.06, n=6)
    puff(x, B4, (0, cy, z + 0.12), 0.2, n=8)
    if R.at(3): motes(x, (0, 6.0, -1.4), 0.75, 8, (GL, AC), seed=10, size=0.05, yr=0.6)


def wings(x, R):                                  # VINES: long spiral tentacles with glowing tips
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.4, 6.5, -1.2), (2.3, 7.2, -1.5), (3.1, 7.3, -1.6), (3.35, 6.85, -1.65), (3.1, 6.55, -1.65), (2.85, 6.8, -1.65)], 0.16),
                      ([s, (1.3, 5.2, -1.3), (2.2, 4.6, -1.6), (2.95, 4.0, -1.65), (3.25, 3.45, -1.7), (2.95, 3.25, -1.7), (2.8, 3.5, -1.7)], 0.13)):
        c = tentacle(x, pts, r0, 0.045, k=B, sk=B3, n=16, side=(0, 0, 1), tipk=B2)
        puff(x, GL if R.at(2) else B4, tuple(c[-1]), 0.09, n=6)
    if R.at(3): motes(x, (2.4, 5.6, -1.25), 0.85, 10, (GL, B4, AC), seed=22, size=0.055, yr=1.2)


def core(x, R):                                   # SEED: anemone polyp + tentacle crown + spinning tentacle ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.05, 0), [(0.0, 0.0), (0.15, 0.6), (0.6, 0.72), (1.1, 0.62), (1.45, 0.7), (1.6, 0.0)], n=12)
    x.ring(B2, (0, 0.3, 0), 0.55, 0.72, 0.12, n=12)
    x.cyl(B2, (0, 0.52, 0), 0.55, 0.06, n=12)
    puff(x, GL if R.at(1) else B4, (0, 0.58, 0), 0.18, ry=0.08, n=8)
    for i in range(8):
        a = 2 * math.pi * i / 8; ca, sa = math.cos(a), math.sin(a)
        c = tentacle(x, [(0.4 * ca, 0.5, 0.4 * sa), (0.62 * ca, 0.95, 0.62 * sa), (0.55 * ca, 1.35, 0.55 * sa), (0.4 * ca, 1.4, 0.4 * sa)],
                     0.09, 0.04, k=B2 if i % 2 else B, sk=B3, n=6, suck=False)
        if i % 2 == 0: puff(x, GL if R.at(2) else B4, tuple(c[-1]), 0.07, n=6)
    for i in range(6):                                                       # Ring1: curled tentacles, XY plane
        a = 2 * math.pi * i / 6; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        p0 = d * 1.12; P = [tuple(p0 - tg * 0.3), tuple(p0 + tg * 0.1), tuple(p0 + tg * 0.3 + d * 0.15), tuple(p0 + tg * 0.18 + d * 0.25)]
        tentacle(x, P, 0.07, 0.03, k='Ring1', sk='Ring2', n=6, suck=False)
    torus(x, 'Ring2', (0, 0, 0), 1.12, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
