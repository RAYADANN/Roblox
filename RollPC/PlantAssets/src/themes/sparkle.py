# SPARKLE - Core Dump components (rank 24, T3 top tier), seed Core Dump (T3).
# Idea: GLITTER FAIRY BLOOM WITH RIBBON BOWS (plant first: a star-flowered fairy bloom tied with a ribbon bow).
# Pot = lavender pot with a pink ribbon band, side bow and gold glitter dots; stem = lavender stalk wrapped by a spiral
# pink ribbon with sparkles; bloom = big pink ribbon bow (two loops, V-cut tails, faceted aqua gem knot) on a white /
# lavender five-point star flower, 4-point glitter sparkles, glow halo + orbits (T3); leaves = aqua ribbon leaves with
# curled tips; fruits = hanging aqua gem buds with tiny bows; frond = fairy wings with aqua veins; vines = curling pink
# ribbon streamers with bows and sparkles. Seed = faceted gem with a bow + spinning sparkle ring.
# Differs from pixie (pink/lilac wing petals): the bow + gem + aqua/pink/white palette.
import math
from mathutils import Vector, Matrix
from pbase import *

PINK, AQUA, WHITE, GOLD, LAV = (1.0, 0.32, 0.70), (0.20, 0.84, 0.90), (0.99, 0.98, 1.0), (1.0, 0.80, 0.28), (0.70, 0.55, 1.0)
THEME = {
    'name': 'sparkle',
    'colors': {'Body': PINK, 'Body2': AQUA, 'Body3': WHITE, 'Body4': LAV, 'Dark': (0.16, 0.06, 0.22),
               'Ring1': GOLD, 'Ring2': PINK},
    'slot_colors': {
        'legs': {'Body': LAV, 'Body2': PINK, 'Body3': WHITE, 'Body4': GOLD},
        'torso': {'Body': LAV, 'Body2': PINK, 'Body3': WHITE, 'Body4': GOLD},
        'arms': {'Body': AQUA, 'Body2': WHITE, 'Body3': PINK, 'Body4': GOLD},
        'shoulders': {'Body': AQUA, 'Body2': PINK, 'Body3': WHITE, 'Body4': GOLD},
        'reactor': {'Body': LAV, 'Body2': AQUA, 'Body3': WHITE, 'Body4': PINK},
        'wings': {'Body': PINK, 'Body2': AQUA, 'Body3': WHITE, 'Body4': GOLD},
        'core': {'Body': AQUA, 'Body2': PINK, 'Body3': WHITE, 'Body4': GOLD},
    },
}


def bow(x, c, s, M=None, k=B, knot=B2, tails=True, n=10, glow=None, fill=None):
    """ribbon bow facing local +Z of frame (M, c): two elliptical loops, V-cut tails, faceted gem knot"""
    f = x.sub(M, c)
    for sd in (1, -1):
        cx, cy, rx, ry, tilt = sd * 0.52 * s, 0.1 * s, 0.52 * s, 0.32 * s, D(18 * sd)
        pts = []
        for i in range(n + 1):
            a = math.pi + 2 * math.pi * i / n if sd > 0 else 2 * math.pi * i / n
            u, v = rx * math.cos(a), ry * math.sin(a)
            pts.append(Vector((cx + u * math.cos(tilt) - v * math.sin(tilt), cy + u * math.sin(tilt) + v * math.cos(tilt), 0.0)))
        for i in range(n):
            a_, b_ = pts[i], pts[i + 1]; m = (a_ + b_) / 2; nn = (m - Vector((cx, cy, 0))).normalized()
            f.st(k, tuple(a_), tuple(b_ + (b_ - a_) * 0.1), 0.34 * s, 0.07 * s, up=tuple(nn))
        inner = [Vector((cx, cy, 0)).lerp(p, 0.92) for p in pts[:-1]]           # ribbon back face = filled loop
        f.hull(fill or k, [tuple(p + Vector((0, 0, dz))) for p in inner for dz in (-0.2 * s, -0.14 * s)])
        f.hull(fill or k, [tuple(Vector((cx, cy, 0)).lerp(p, 0.45) + Vector((0, 0, dz))) for p in pts[:-1] for dz in (-0.12 * s, -0.04 * s)])
        if glow: f.st(glow, tuple(pts[n // 2] * 0.98 + Vector((0, 0, 0.12 * s))), tuple(pts[n // 2 + 1] * 0.98 + Vector((0, 0, 0.12 * s))), 0.08 * s, 0.04, up=(0, 0, 1))
        if tails:
            a_ = Vector((0.05 * sd * s, -0.05 * s, 0.02)); b_ = Vector((0.5 * sd * s, -0.72 * s, 0.04))
            f.st(k, tuple(a_), tuple(b_), 0.3 * s, 0.06 * s, up=(0, 0, 1))
            for e in (-1, 1):
                p = b_ + Vector((e * 0.1 * s, 0, 0)); f.shard(k, tuple(p + Vector((0, 0.1 * s, 0))), tuple(p + Vector((e * 0.04 * s, -0.12 * s, 0))), 0.07 * s, n=4, tip=0.3)
    gem(f, knot, (0, 0.02 * s, 0.08 * s), 0.2 * s, 0.42 * s, M=Rx(D(90)))


def gem(x, k, c, r, h, M=None, n=6):
    """faceted bipyramid gem along local +Y, centred on c"""
    lathe(x, k, c, [(-h / 2, 0.0), (-h * 0.05, r), (h * 0.12, r * 0.9), (h / 2, 0.0)], n=n, M=M)


def sparkle(x, k, c, r, M=None):
    """4-point glitter sparkle (front facing)"""
    x.star(k, c, r, th=0.04, n=4, M=M)


def legs(x, R):                                   # POT: lavender pot, pink ribbon band + side bow, glitter dots
    prof = [(0.0, 0.95, B), (0.3, 1.08, B), (1.6, 1.24, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.5, clumps=B4)
    x.hring(B2, 1.55, 1.9, 1.2, 1.31, 12, ro1=1.32)
    bow(x, (1.0, 1.72, 0.95), 0.55, M=Ry(D(40)), k=B2, knot=B3, tails=True, n=8)
    for f in x.around(5, -84, 84):
        for (y, z) in ((0.75, 0.2), (1.15, -0.25), (2.25, 0.05)):
            f.bc(B4, (1.15 + (y - 0.3) * 0.1, y, z), (0.05, 0.05, 0.05))
    sparkle(x, GL if R.at(2) else B4, (0.6, SOIL_Y + 0.14, 0.4), 0.17)


def torso(x, R):                                  # STEM: lavender stalk wrapped by a spiral pink ribbon
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B), n=8, collar=B3)
    q = []
    for i in range(25):
        t = i / 24; a = t * 2 * math.pi * 2.2; r = 0.38 - 0.04 * t
        q.append(Vector((r * math.cos(a), 2.75 + 3.0 * t, r * math.sin(a))))
    for a_, b_ in zip(q[:-1], q[1:]):
        nn = Vector((a_.x + b_.x, 0, a_.z + b_.z)).normalized()
        x.st(B2, tuple(a_), tuple(b_ + (b_ - a_) * 0.1), 0.22, 0.05, up=tuple(nn))
    for i, y in enumerate((3.3, 4.4, 5.4)):
        a = D(60 + 130 * i)
        sparkle(x, GL if R.at(2) else B4, (0.5 * math.cos(a), y, 0.5 * math.sin(a)), 0.16, M=Ry(-a + D(90)))


def head(x, R):                                   # BLOOM: ribbon bow on a star flower + sparkles
    neck(x, R, B2)
    for i in range(5):                                                        # five-point star flower behind the bow
        a = D(90 + 72 * i); d = Vector((math.cos(a), math.sin(a), -0.15))
        b0 = Vector((0, 7.15, -0.3)); L = 1.02 if i == 0 else 1.15
        x.blade(B3 if i % 2 == 0 else B4, tuple(b0), tuple(b0 + d * L), 0.82, th=0.08, up=(0, 0, 1), mid=0.4, base=0.4)
        x.blade(B4 if i % 2 == 0 else B3, tuple(b0 + Vector((0, 0, 0.05))), tuple(b0 + d * L * 0.55 + Vector((0, 0, 0.05))), 0.35, th=0.08, up=(0, 0, 1), mid=0.5, base=0.6)
    for i in range(5):
        a = D(126 + 72 * i)
        x.shard(B2, (0.2 * math.cos(a), 7.15 + 0.2 * math.sin(a), -0.3), (0.7 * math.cos(a), 7.15 + 0.7 * math.sin(a), -0.32), 0.07, n=4, tip=0.4)
    bow(x, (0, 7.3, 0.05), 1.6, k=B, knot=B2, n=12, glow=GL if R.at(1) else None)
    for (p, r) in (((1.55, 7.85, 0.05), 0.2), ((-1.5, 7.6, 0.1), 0.16), ((0.9, 8.0, -0.1), 0.13), ((-0.95, 6.55, 0.3), 0.14), ((1.05, 6.6, 0.3), 0.12)):
        sparkle(x, GL if R.at(2) else B3, p, r)
    if R.at(3):
        torus(x, GL, (0, 8.08, -0.2), 0.45, 0.045, n=14, m=4)
        orbit(x, (0, 7.35, 0), 1.95, 12, M=Rx(D(12)), kinds=(GL, B3, AC, B2), size=0.085, shard=True)
        orbit(x, (0, 7.8, 0), 1.3, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: aqua ribbon leaves with curled tips
    petiole(x, R, B, to=(0.7, 5.45, 0.05))
    for j, (yaw, L, W) in enumerate(((-18, 2.0, 0.5), (14, 2.1, 0.46), (22, 1.6, 0.42))):
        f = vleaf(x, B, D(yaw), (0.7, 5.45 + 0.03 * j, 0.05), L, W, rise=0.55, droop=1.05, th=0.07, n=7, r0=0.0, rib=B2,
                  roll=D(45), ribw=0.04, tipk=B3)
        e = Vector(tip_of(L, 0.55, 1.05, 0.0))
        q = [tuple(e + Vector((0.18 * math.sin(t), -0.18 * (1 - math.cos(t)), 0))) for t in [i * 0.6 for i in range(8)]]
        f.tube(B3, q, 0.05, 0.035)
        if R.at(2): sparkle(f, GL, (L * 0.45, 0.2, 0.0), 0.12, M=Rx(D(-90)))
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging aqua gem buds with tiny bows
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.72, 0.05), (2.45, 6.6, 0.05)], 0.06, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.34), ((2.45, 6.6, 0.05), 0.28)):
        b = hang(x, B4, p, 0.12, 0.04)
        bow(x, (b[0], b[1] - 0.05, b[2] + 0.06), 0.3, k=B2, knot=B3, tails=False, n=8)
        gem(x, B, (b[0], b[1] - r * 1.4, b[2]), r, r * 2.4, n=6)
        x.ring(GL if R.at(2) else B3, (b[0], b[1] - r * 1.4 + 0.08 * r, b[2]), r * 0.86, r * 0.98, 0.06, n=6, rot=0.0)
    sparkle(x, B3, (1.9, 6.85, 0.1), 0.14)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def fwing(x, c, pts, k, vein, glow=None):
    """flat fairy-wing panel: fan hull of outline points in the XY plane at z = c[2], aqua veins on top"""
    P = [Vector((c[0], c[1], c[2]))] + [Vector((c[0] + p[0], c[1] + p[1], c[2])) for p in pts]
    for a_, b_ in zip(P[1:-1], P[2:]):
        x.hull(k, [tuple(v + Vector((0, 0, dz))) for v in (P[0], a_, b_) for dz in (-0.04, 0.04)])
    for p in P[1::2]:
        x.st(glow or vein, tuple(P[0] + Vector((0, 0, 0.06))), tuple(P[0].lerp(p, 0.85) + Vector((0, 0, 0.06))), 0.05, 0.04, up=(0, 0, 1))


def reactor(x, R):                                # FROND: fairy wings with aqua veins
    frond_mount(x, R, B)
    c = (0.0, 5.0, -1.25)
    up_ = [(0.1, 0.4), (0.3, 1.4), (0.65, 1.8), (0.95, 1.55), (1.0, 0.9), (0.6, 0.15)]
    lo_ = [(0.5, -0.1), (0.95, -0.45), (0.85, -1.15), (0.45, -1.4), (0.15, -0.7)]
    for sd in (1, -1):
        fwing(x, c, [(sd * px, py) for (px, py) in up_], B, B2, glow=GL if R.at(2) else None)
        fwing(x, (c[0], c[1], c[2] - 0.12), [(sd * px, py) for (px, py) in lo_], B3, B2)
    x.ball(B4, (0, 5.0, -1.18), (0.12, 0.5, 0.12), n=6)
    if R.at(3): orbit(x, (0, 5.7, -1.5), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: curling ribbon streamers with bows + sparkles
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.3, 6.1, -1.3), (1.95, 6.6, -1.6), (2.6, 6.5, -1.85), (3.05, 7.1, -2.0)],
                             [s, (1.25, 5.3, -1.4), (1.9, 4.9, -1.75), (2.5, 5.1, -1.95), (2.95, 4.5, -2.05)])):
        c = crv(pts, 14)
        for i in range(14):
            a_, b_ = c[i], c[i + 1]; tw = math.sin(i * 0.55 + j) * 0.6
            x.st(B if i % 4 else B3, tuple(a_), tuple(b_ + (b_ - a_) * 0.12), 0.3 - 0.008 * i, 0.05, up=(0, math.cos(tw), math.sin(tw)))
        bow(x, tuple(c[5] + Vector((0, 0.08, 0.1))), 0.42, k=B2, knot=B3, tails=False, n=8)
        sparkle(x, GL if R.at(2) else B4, tuple(c[-1] + Vector((0.1, 0.05, 0))), 0.22)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: faceted gem + bow + spinning sparkle ring
    seed_base(x, R, DK)
    gem(x, B, (0, -0.05, 0), 0.85, 2.0, n=8)
    gem(x, GL if R.at(1) else B3, (0, -0.05, 0.0), 0.5, 2.18, n=8, M=Ry(D(22.5)))
    bow(x, (0, 1.0, 0.25), 0.75, k=B2, knot=B4, tails=False, n=8)
    for i in range(6):                                                        # Ring1 sparkles in the XY plane
        a = 2 * math.pi * i / 6 + 0.3
        sparkle(x, 'Ring1' if i % 2 else 'Ring2', (1.2 * math.cos(a), 1.2 * math.sin(a), 0), 0.26 if i % 2 else 0.2)
    torus(x, 'Ring1', (0, 0, 0), 1.2, 0.03, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
