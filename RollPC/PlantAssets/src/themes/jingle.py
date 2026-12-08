# JINGLE - Overflow components (rank 9, T1), seed Encrypted (rank 8, T1).
# Idea: holly with bell flowers. Plant first: a spiky holly shrub with red berries; the bloom is a big golden
# bellflower (campanula) cluster crowned with holly and a red bow. Pot = red pot with white snow rim and little gold
# bells, stem = woody holly stem with a red ribbon spiral, bloom = 3 golden bell flowers under a holly ruff + bow,
# leaves = big spiky holly leaves, fruits = red berry clusters + a hanging bell, frond = holly fan with snow tips,
# vines = ribbon garland vine with bells. Seed = golden bell seed with a holly sprig and a spinning ribbon ring (Ring1).
import math
from mathutils import Vector
from pbase import *

HOLLY, HOLLY2, RED, GOLD, GOLD2, SNOW, BARK = (0.10, 0.44, 0.24), (0.20, 0.60, 0.30), (0.86, 0.10, 0.14), (1.0, 0.78, 0.22), (0.86, 0.56, 0.12), (0.97, 0.98, 1.0), (0.42, 0.26, 0.16)
SOILC = (0.20, 0.13, 0.10)
THEME = {
    'name': 'jingle',
    'colors': {'Body': HOLLY, 'Body2': HOLLY2, 'Body3': RED, 'Body4': GOLD, 'Dark': SOILC, 'Ring1': RED},
    'slot_colors': {
        'legs': {'Body': RED, 'Body2': SNOW, 'Body3': GOLD, 'Body4': HOLLY},
        'torso': {'Body': BARK, 'Body2': (0.55, 0.36, 0.2), 'Body3': RED, 'Body4': HOLLY},
        'head': {'Body': GOLD, 'Body2': GOLD2, 'Body3': HOLLY, 'Body4': RED},
        'shoulders': {'Body': RED, 'Body2': HOLLY, 'Body3': GOLD, 'Body4': BARK},
        'reactor': {'Body': HOLLY, 'Body2': HOLLY2, 'Body3': SNOW, 'Body4': RED},
        'wings': {'Body': HOLLY, 'Body2': RED, 'Body3': GOLD, 'Body4': SNOW},
        'core': {'Body': GOLD, 'Body2': GOLD2, 'Body3': HOLLY, 'Body4': RED},
    },
}


def holly(x, k, a, b, W, up=(0, 1, 0), spikes=4, th=0.1, rib=None):
    """spiky holly leaf a->b: lozenge segments with pointed spikes on both edges (face normal = up)"""
    a = Vector(a); b = Vector(b); d = b - a; L = d.length; d.normalize(); n = Vector(up).normalized()
    side = d.cross(n).normalized(); n = side.cross(d).normalized()
    x.blade(k, tuple(a), tuple(b), W, th=th, up=tuple(n), mid=0.5, base=0.3)
    for i in range(spikes):
        t = (i + 0.7) / (spikes + 0.6); p = a + d * L * t; w = W / 2 * max(0.35, math.sin(math.pi * (0.15 + 0.75 * t)))
        for sg in (-1, 1):
            q = p + side * sg * (w + W * 0.2) + d * 0.1 * L / spikes
            x.hull(k, [tuple(p - d * 0.11 * L / spikes + side * sg * w * 0.5 + n * z) for z in (-th / 2, th / 2)] +
                   [tuple(p + d * 0.35 * L / spikes + side * sg * w * 0.5 + n * z) for z in (-th / 2, th / 2)] + [tuple(q)])
    if rib: x.st(rib, tuple(a + d * 0.1 * L + n * th * 0.5), tuple(a + d * 0.8 * L + n * th * 0.5), 0.05, 0.04, up=tuple(n))


def berries(x, c, r, n=3, k=B3, seed=1, spread=0.2, hi=GL, R=None):
    rnd = random.Random(seed)
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.random(); p = (c[0] + spread * math.cos(a), c[1] - rnd.random() * spread * 0.6, c[2] + spread * math.sin(a))
        x.ball(k, p, r, n=8)
        x.bc(DK, (p[0], p[1] - r * 0.96, p[2]), (r * 0.18, 0.03, r * 0.18))
        if R is not None and R.at(1) and i == 0: x.bc(hi, (p[0] + r * 0.35, p[1] + r * 0.45, p[2] + r * 0.6), r * 0.18)


def legs(x, R):                                   # POT: red pot, snow rim, little gold bells
    prof = [(0.0, 0.9, B), (0.3, 1.0, B), (2.2, 1.3, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.4, rim_out=0.16, band=0.7, clumps=B2)
    for i, f in enumerate(x.around(6, -84, 84)):                                    # snow drips under the rim
        f.b(B2, 1.3, 1.42, RIM_Y - 0.55 - 0.12 * (i % 2), RIM_Y - 0.35, -0.12, 0.12)
    for i, f in enumerate(x.around(3, -60, 60)):                                    # hanging gold bells
        f.st(B4, (1.3, 2.3, 0), (1.31, 2.0, 0), 0.04, 0.04)
        bell(f, (1.31, 2.0, 0), None, 0.13, 0.28, k=B3, k2=B3, clap=DK, n=8)
    for f in x.around(2, -40, 40): holly(f, B4, (1.32, 1.35, -0.05), (1.38, 1.3, 0.55), 0.3, up=(1, 0, 0), spikes=2)
    berries(x, (0.6, SOIL_Y + 0.12, 0.45), 0.1, n=3, k=B, seed=4)


def torso(x, R):                                  # STEM: woody holly stem with a red ribbon spiral
    pts = [(0, 2.5, 0), (0.1, 3.5, 0.05), (-0.06, 4.7, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B, B2), n=8, collar=B4)
    c = []
    for i in range(19):
        t = i / 18; c.append(Vector((0.42 * math.cos(t * 2 * math.pi * 1.5), 2.9 + 2.7 * t, 0.42 * math.sin(t * 2 * math.pi * 1.5))))
    for i in range(18):
        a, b = c[i], c[i + 1]; out = Vector((a.x, 0, a.z)).normalized()
        x.st(B3, tuple(a), tuple(b + (b - a) * 0.12), 0.22, 0.06, up=tuple(out))
    holly(x, B4, (0.3, 3.5, 0.1), (0.95, 3.9, 0.45), 0.4, spikes=3)
    holly(x, B4, (-0.3, 4.6, 0.05), (-0.95, 5.0, 0.4), 0.36, spikes=3)
    berries(x, (0.42, 3.55, 0.42), 0.09, n=3, k=B3, seed=2, spread=0.12)


def head(x, R):                                   # BLOOM: 3 golden bellflowers under a holly ruff + red bow
    neck(x, R, B3)
    for i in range(8):                                                              # holly ruff
        a = 2 * math.pi * (i + 0.5) / 8; d = Vector((math.cos(a), 0, math.sin(a)))
        holly(x, B3, tuple(Vector((0, 7.25, 0)) + d * 0.3), tuple(Vector((0, 7.25 + 0.18 * (i % 2), 0)) + d * 1.95),
              0.6, up=(0, 1, 0), spikes=3, rib=GL if R.at(1) else None)
    bell(x, (0, 7.62, 0.15), Rx(D(22)), 0.95, 1.22, k=B, k2=B2, clap=B4, n=12)        # big centre bell, mouth front-down
    for sg in (-1, 1):
        bell(x, (sg * 1.05, 7.3, 0.35), Rz(D(-30 * sg)) @ Rx(D(18)), 0.48, 0.75, k=B, k2=B2, clap=B4, n=10)
    for f in (x.sub(Rx(D(22)), (0, 7.62, 0.15)),):
        for j in range(5):                                                          # bell ridges
            a = 2 * math.pi * j / 5 + 0.3
            f.st(B2, (0.5 * math.cos(a), -0.25, 0.5 * math.sin(a)), (0.98 * math.cos(a), -1.12, 0.98 * math.sin(a)), 0.09, 0.09)
    bx = (0, 7.95, 0.35)                                                            # red bow
    x.bc(B4, bx, (0.16, 0.14, 0.12))
    for sg in (-1, 1):
        x.hull(B4, [(sg * 0.12, bx[1] + dy, bx[2] + dz) for dy in (-0.1, 0.1) for dz in (-0.08, 0.08)] +
               [(sg * 0.6, bx[1] + 0.22, bx[2] + dz) for dz in (-0.1, 0.1)] + [(sg * 0.6, bx[1] - 0.12, bx[2] + dz) for dz in (-0.1, 0.1)])
        x.st(B4, (sg * 0.08, bx[1] - 0.05, bx[2] + 0.05), (sg * 0.35, bx[1] - 0.55, bx[2] + 0.25), 0.14, 0.06)
    berries(x, (0.85, 7.55, 0.75), 0.11, n=3, k=B4, seed=5, spread=0.14)
    berries(x, (-0.85, 7.55, 0.7), 0.11, n=3, k=B4, seed=6, spread=0.14)


def arms(x, R):                                   # LEAVES: big spiky holly leaves
    to = petiole(x, R, B, to=(0.85, 5.55, 0.05))
    holly(x, B, to, (2.95, 5.0, 0.55), 0.95, up=(-0.1, 0.8, 0.6), spikes=5, rib=B2)
    holly(x, B2, (0.8, 5.55, 0.0), (2.2, 6.45, -0.35), 0.66, up=(0.2, 0.8, 0.3), spikes=4, rib=B)
    holly(x, B, (0.8, 5.5, 0.1), (2.0, 3.9, 0.8), 0.6, up=(0.5, 0.5, 0.7), spikes=4, rib=B2)
    berries(x, (0.95, 5.55, 0.32), 0.12, n=3, k=B3, seed=3, spread=0.14, R=R)


def shoulders(x, R):                              # FRUITS: red holly berry clusters + a hanging bell
    to = twig(x, R, B4, to=(1.45, 6.55, 0.05))
    x.tube(B4, [to, (1.95, 6.7, 0.1), (2.45, 6.55, 0.12)], 0.07, 0.05)
    holly(x, B2, (1.45, 6.6, 0.05), (1.95, 6.95, 0.65), 0.42, spikes=3)
    holly(x, B2, (2.45, 6.6, 0.12), (2.85, 6.8, -0.4), 0.36, spikes=2)
    berries(x, (1.4, 6.12, 0.15), 0.24, n=4, k=B, seed=7, spread=0.26, R=R)
    berries(x, (2.45, 6.2, 0.2), 0.2, n=3, k=B, seed=9, spread=0.2, R=R)
    hang(x, B3, (1.95, 6.68, 0.1), 0.6)
    bell(x, (1.95, 6.06, 0.1), None, 0.3, 0.5, k=B3, k2=B3, clap=B4, n=10)


def reactor(x, R):                                # FROND: holly fan with snow tips
    b = frond_mount(x, R, B4)
    for i in range(7):
        a = D(68 + 44 * i / 6); d = Vector((math.cos(a), math.sin(a), 0)); L = 2.1 if i % 2 else 2.4
        p0 = Vector((0, 4.5, -1.1 - 0.06 * (i % 2))); p1 = p0 + d * L
        holly(x, B if i % 2 else B2, tuple(p0 + d * 0.2), tuple(p1), 0.52, up=(0, 0, -1), spikes=4, rib=B3)
        x.vball(B3, tuple(p1 - d * 0.18 + Vector((0, 0.06, 0))), (0.16, 0.1, 0.12), n=4)
    for p in ((0.4, 6.0, -1.35), (-0.45, 5.6, -1.35), (0.0, 6.5, -1.35)):
        berries(x, p, 0.13, n=3, k=B4, seed=int(p[1] * 10), spread=0.14, R=R)


def wings(x, R):                                  # VINES: ribbon garland vine with bells
    s = vine_root(x, R, B)
    pts = [s, (1.3, 6.3, -1.3), (2.0, 6.7, -1.6), (2.75, 6.4, -1.85), (3.15, 5.7, -1.78)]
    x.tube(B, pts, 0.08, 0.05)
    c = crv([s, (1.2, 5.6, -1.4), (1.9, 5.0, -1.6), (2.6, 5.15, -1.8), (3.1, 4.7, -1.9)], 14)
    for i in range(14):                                                              # red ribbon garland
        a, b = c[i], c[i + 1]; tw = math.sin(i * 0.7) * 0.7
        x.st(B2, tuple(a), tuple(b + (b - a) * 0.15), 0.26, 0.06, up=(0, math.cos(tw), math.sin(tw)))
    for (p, r) in (((2.0, 6.62, -1.6), 0.26), ((3.15, 5.62, -1.78), 0.3), ((1.9, 4.92, -1.6), 0.22)):
        bell(x, p, None, r, r * 1.6, k=B3, k2=B3, clap=B4, n=8)
    for (a, b_) in (((1.3, 6.3, -1.3), (1.6, 7.1, -1.5)), ((2.75, 6.4, -1.85), (3.15, 7.05, -2.0))):
        holly(x, B, a, b_, 0.4, up=(0, 0, 1), spikes=3)
    if R.at(1):
        for p in ((1.55, 6.5, -1.42), (2.4, 6.6, -1.75), (2.4, 5.1, -1.7)): x.bc(GL, p, 0.06)


def core(x, R):                                   # SEED: golden bell seed + holly sprig + ribbon ring
    seed_base(x, R, DK)
    bell(x, (0, 0.75, 0), None, 0.85, 1.4, k=B, k2=B2, clap=B4, n=12)
    for j in range(5):
        a = 2 * math.pi * j / 5 + 0.3
        x.st(B2, (0.5 * math.cos(a), 0.45, 0.5 * math.sin(a)), (0.95 * math.cos(a), -0.6, 0.95 * math.sin(a)), 0.08, 0.08)
    holly(x, B3, (0.05, 0.85, 0.0), (0.75, 1.3, 0.25), 0.38, spikes=2)
    holly(x, B3, (-0.05, 0.85, 0.0), (-0.7, 1.35, 0.1), 0.34, spikes=2)
    berries(x, (0, 0.95, 0.25), 0.12, n=3, k=B4, seed=11, spread=0.12)
    if R.at(1): x.ring(GL, (0, -0.1, 0), 0.82, 0.92, 0.08, n=12)
    for i in range(20):                                                              # ribbon ring (Ring1, XY plane)
        t0 = 2 * math.pi * i / 20; t1 = 2 * math.pi * (i + 1) / 20; r = 1.3
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0) + 0.1, 0.0), (r * math.cos(t1), r * math.sin(t1) + 0.1, 0.0), 0.2, 0.05, up=(math.cos(t0), math.sin(t0), 0.4))
