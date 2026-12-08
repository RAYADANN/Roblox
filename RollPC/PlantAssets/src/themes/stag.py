# STAG - Cracked components (rank 6, T1), seed Legendary (rank 4, T0).
# Idea: staghorn fern. Forked flat "antler" fronds are the signature (recursive fork), round shield fronds hug the base.
# Pot = slatted wooden crate (staghorns grow on boards) with shield fronds, stem = fibrous trunk with shield fronds,
# bloom = crown of forked antler fronds, leaves = long drooping fertile antler with rust spore tips, fruits = hanging spore
# pods, frond = big round shield frond with lobed antler top, vines = antler tendrils. Seed = brown spore seed + antler sprout.
import math
from pbase import *

FERN, FERN2, BARK, SPORE, SOILC = (0.50, 0.72, 0.40), (0.72, 0.87, 0.55), (0.55, 0.36, 0.20), (0.80, 0.40, 0.14), (0.22, 0.14, 0.08)
WOOD, WOOD2, SHIELD, MOSS = (0.46, 0.29, 0.15), (0.74, 0.54, 0.32), (0.66, 0.72, 0.40), (0.38, 0.60, 0.24)
THEME = {
    'name': 'stag',
    'colors': {'Body': FERN, 'Body2': FERN2, 'Body3': BARK, 'Body4': SPORE, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': WOOD, 'Body2': WOOD2, 'Body3': SHIELD, 'Body4': MOSS},
        'torso': {'Body': BARK, 'Body2': (0.64, 0.45, 0.27), 'Body3': SHIELD, 'Body4': FERN},
        'shoulders': {'Body': (0.62, 0.32, 0.14), 'Body2': (0.92, 0.58, 0.26), 'Body3': FERN, 'Body4': BARK},
        'reactor': {'Body': SHIELD, 'Body2': FERN2, 'Body3': BARK, 'Body4': FERN},
        'core': {'Body': BARK, 'Body2': SPORE, 'Body3': FERN, 'Body4': FERN2},
    },
}


def antler(x, k, p, ang, L, w, depth, th=0.11, spread=28, tipk=None, z=0.0, lf=0.72):
    """flat forked staghorn frond in the local XY plane (face +Z); recursive 2-way fork"""
    a = D(ang); q = (p[0] + L * math.cos(a), p[1] + L * math.sin(a))
    x.taper(tipk if (depth == 0 and tipk) else k, (p[0], p[1], z), (q[0], q[1], z), w, w * 0.8, up=(0, 0, 1), t0=th, t1=th)
    if depth > 0:
        for s, f in ((1, 1.0), (-1, 0.84)):
            antler(x, k, q, ang + s * spread, L * lf * f, w * 0.8, depth - 1, th * 0.88, spread, tipk, z + s * 0.012, lf)
    else:
        x.bc(tipk or k, (q[0], q[1], z), (w * 0.38, w * 0.38, th * 0.4))


def shield(x, k, c, M, r, vein=None, n=10):
    """round flat shield frond (disc, axis = local Y of M) with radial veins"""
    f = x.sub(M, c); f.cyl(k, (0, 0, 0), r, 0.09, n=n)
    if vein:
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3
            f.st(vein, (0, 0.05, 0), (r * 0.8 * math.cos(a), 0.05, r * 0.8 * math.sin(a)), 0.05, 0.04)


def legs(x, R):                                   # POT: slatted wooden crate with shield fronds
    prof = [(0.0, 1.1, B), (0.2, 1.2, B), (2.56, 1.34, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.22, rim_out=0.1, band=0.2, clumps=B4)
    for y in (0.32, 0.8, 1.28, 1.76):
        r = 1.2 + 0.14 * (y - 0.2) / 2.36
        x.hring(B2, y, y + 0.38, r - 0.06, r + 0.06, 8)
    for f in x.around(3, -70, 70):
        f.b(B, 1.26, 1.4, 0.0, 2.45, -0.1, 0.1)
        for y in (0.5, 1.0, 1.5, 1.95): f.bc(DK, (1.41, y, 0), (0.025, 0.04, 0.04))
    for a, y, r in ((16, 2.0, 0.48), (54, 1.62, 0.42)):
        q = Ry(-D(a)); c = q @ Vector((1.33, y, 0))
        shield(x, B3, tuple(c), q @ Rz(D(-90)), r, vein=B4)
    for (px, pz) in ((0.5, 0.4), (0.85, -0.3)):
        x.b(B4, px - 0.2, px + 0.2, SOIL_Y - 0.02, SOIL_Y + 0.1, pz - 0.18, pz + 0.18)


def torso(x, R):                                  # STEM: fibrous trunk with shield fronds
    pts = [(0, 2.5, 0), (0.06, 3.5, 0.02), (-0.05, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.4, 0.32, kinds=(B, B2, B), n=8, collar=B4)
    for a in (0.6, 2.7, 4.8):
        q = Ry(-a); c = q @ Vector((0.5, 3.05, 0))
        shield(x, B3, tuple(c), q @ Rz(D(-80)), 0.42, vein=B)
    f = x.sub(Ry(-D(60)), (0.3, 4.55, 0.0))
    antler(f, B4, (0, 0), 50, 0.35, 0.18, 1, th=0.07, spread=30)


def head(x, R):                                   # BLOOM: crown of forked antler fronds
    neck(x, R, B3)
    for a in (0.4, 2.0, 3.6, 5.2):
        q = Ry(-a); c = q @ Vector((0.3, 6.32, 0))
        shield(x, B2, tuple(c), q @ Rz(D(-55)), 0.3)
    antler(x, B, (0, 6.3), 90, 0.55, 0.62, 2, th=0.14, spread=22, tipk=B2, lf=0.9)
    for s in (1, -1):
        antler(x, B, (0.12 * s, 6.28), 90 - s * 52, 0.7, 0.66, 2, th=0.14, spread=24, tipk=B2, z=0.03 * s, lf=0.92)
    f = x.sub(Ry(D(90)))
    for s in (1, -1):
        antler(f, B2, (0.1 * s, 6.3), 90 - s * 40, 0.55, 0.5, 1, th=0.12, spread=26, tipk=B4, z=0.0, lf=0.95)
    if R.at(1):
        for p in ((0.0, 7.2), (1.05, 7.05), (-1.05, 7.05)): x.bc(GL, (p[0], p[1], 0.07), (0.05, 0.05, 0.03))


def arms(x, R):                                   # LEAVES: long drooping fertile antler frond
    to = petiole(x, R, B3, to=(0.9, 5.5, 0.05))
    f = x.sub(Ry(D(-12)), to)
    antler(f, B, (0, 0), -15, 0.8, 0.62, 2, th=0.13, spread=24, tipk=B4, lf=0.95)
    g = x.sub(Ry(D(-30)), (0.6, 5.42, 0.05))
    antler(g, B2, (0, 0), -62, 0.62, 0.44, 2, spread=28, tipk=B4)


def shoulders(x, R):                              # FRUITS: hanging spore pods
    to = twig(x, R, B4, to=(1.4, 6.55, 0.05))
    x.tube(B4, [to, (1.9, 6.68, 0.1), (2.35, 6.55, 0.12)], 0.06, 0.045)
    for (top, L, r) in (((1.4, 6.55, 0.05), 0.15, 0.4), ((2.35, 6.55, 0.12), 0.12, 0.3)):
        b = hang(x, B4, top, L)
        c = (b[0], b[1] - r * 1.05, b[2])
        x.ball(B, c, (r, r * 1.15, r), n=8)
        x.cyl(B3, (b[0], b[1] - 0.04, b[2]), r * 0.5, 0.12, n=6)
        for j in range(4):
            a = 2 * math.pi * j / 4 + 0.4
            x.bc(B2 if not R.at(1) or j % 2 else GL, (c[0] + r * 0.85 * math.cos(a), c[1] - r * 0.2, c[2] + r * 0.85 * math.sin(a)), 0.06)
    f = x.sub(Ry(D(-10)), (1.9, 6.68, 0.1))
    antler(f, B3, (0, 0), 35, 0.24, 0.16, 1, th=0.07, spread=30)


def reactor(x, R):                                # FROND: round shield frond with lobed antler top
    b = frond_mount(x, R, B4)
    x.st(B4, (0, b[1], -0.95), (0, 5.25, -1.3), 0.2)
    shield(x, B, (0, 5.25, -1.38), Rx(D(90)), 1.0, vein=B3, n=12)
    shield(x, B2, (0, 5.15, -1.29), Rx(D(90)), 0.62, vein=B3, n=10)
    for px, ang, L in ((0.0, 90, 0.42), (0.55, 70, 0.4), (-0.55, 110, 0.4)):
        antler(x, B, (px, 6.05), ang, L, 0.4, 1, th=0.1, spread=32, tipk=B2, z=-1.4)
    if R.at(1): x.bc(GL, (0, 5.15, -1.22), (0.08, 0.08, 0.03))


def wings(x, R):                                  # VINES: antler tendrils
    s = vine_root(x, R, B)
    f = x.sub(Ry(D(28)), s)
    antler(f, B, (0, 0), 30, 0.85, 0.54, 2, th=0.12, spread=24, tipk=B2, lf=0.95)
    g = x.sub(Ry(D(40)), s)
    antler(g, B2, (0, 0), -38, 0.7, 0.42, 2, spread=28, tipk=B4)


def core(x, R):                                   # SEED: brown spore seed with an antler sprout
    x.ball(B, (0, -0.2, 0), (0.9, 1.0, 0.85), n=10)
    x.ring(B4, (0, -0.2, 0), 0.6, 0.93, 0.16, n=10)
    for (a, y) in ((0.5, 0.25), (1.6, -0.55), (2.7, 0.1), (3.9, -0.4), (5.0, 0.3), (5.9, -0.7)):
        x.bc(B2, (0.82 * math.cos(a), y, 0.78 * math.sin(a)), (0.1, 0.1, 0.1))
    x.st(B3, (0, 0.72, 0), (0, 0.95, 0), 0.14)
    antler(x, B3, (0, 0.92), 90, 0.25, 0.22, 2, th=0.09, spread=34, tipk=B4)
