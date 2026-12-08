# TWISTER - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: TORNADO SPIRAL VINE (plant first: a twining vine whose leaves spiral up into a tornado funnel). Pot = storm-slate
# pot wrapped in violet wind swirls; stem = two twisted vine strands around a core with tiny curl leaves; bloom = tornado
# funnel of spiralling teal/cloud leaf blades (outer) + violet inner spiral, glowing vortex helix in the eye, cloud puff
# rim on top, orbiting shards + lightning (T3); leaves = curled teal leaves ending in a corkscrew tendril; fruits =
# spinning-top whirl pods; frond = 3-arm cyclone swirl fan; vines = corkscrew tendrils with mini funnel buds.
# Seed = spinning-top seed with a glowing spiral groove + spinning swirl-blade ring.
# Differs from turbo (pinwheel) / storm (cloud + rain) / glacier (ice): teal-violet spiral funnel silhouette.
import math
from mathutils import Vector
from pbase import *

TEAL, CLOUD, VIOLET, SLATE = (0.08, 0.72, 0.78), (0.93, 0.96, 1.0), (0.45, 0.28, 0.82), (0.24, 0.29, 0.44)
THEME = {
    'name': 'twister',
    'colors': {'Body': TEAL, 'Body2': CLOUD, 'Body3': VIOLET, 'Body4': SLATE, 'Dark': (0.06, 0.07, 0.12),
               'Ring1': TEAL, 'Ring2': CLOUD},
    'slot_colors': {
        'legs': {'Body': SLATE, 'Body2': CLOUD, 'Body3': VIOLET, 'Body4': TEAL},
        'core': {'Body': SLATE, 'Body2': CLOUD, 'Body3': VIOLET, 'Body4': TEAL},
    },
}


def spiral(c, r0, r1, y0, y1, turns, n, a0=0.0):
    out = []
    for i in range(n + 1):
        t = i / n; a = a0 + 2 * math.pi * turns * t
        r = r0 + (r1 - r0) * t
        out.append((c[0] + r * math.cos(a), y0 + (y1 - y0) * t, c[2] + r * math.sin(a)))
    return out


def funnel(x, c, y0, y1, r0, r1, turns, n, kinds, L0, L1, W0, W1, a0=0.0, rise=0.12, th=0.07):
    """tornado funnel: n leaf blades along a rising spiral, each laid along the swirl tangent, face outward"""
    for i in range(n):
        t = i / (n - 1); a = a0 + 2 * math.pi * turns * t; r = r0 + (r1 - r0) * t ** 0.9; y = y0 + (y1 - y0) * t
        rad = Vector((math.cos(a), 0, math.sin(a))); tg = Vector((-math.sin(a), 0, math.cos(a)))
        p = Vector((c[0], y, c[2])) + rad * r; L = L0 + (L1 - L0) * t
        q = p + tg * L + Vector((0, rise + 0.1 * t, 0)) + rad * 0.12 * L
        x.blade(kinds[i % len(kinds)], tuple(p - tg * 0.08), tuple(q), W0 + (W1 - W0) * t, th=th, up=tuple(rad), mid=0.4, base=0.45)


def whirl(x, k, c, h, r, kinds=None):
    """spinning-top whirl pod (double cone, banded)"""
    lathe(x, k, (c[0], c[1] - h, c[2]), [(0.0, 0.0), (0.35 * h, r * 0.7), (0.55 * h, r), (0.7 * h, r * 0.8), (h, 0.0)], n=10, kinds=kinds)


def legs(x, R):                                   # POT: storm slate pot + violet wind swirls + cloud rim
    prof = [(0.0, 0.95, B), (0.3, 1.1, B), (1.5, 1.2, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.45, clumps=B3)
    for j in range(3):                                                       # diagonal swirl bands
        a0 = -1.4 + 1.0 * j
        pts = [(1.16 + 0.07 * t, 0.7 + 1.7 * t, 0) for t in (0.0, 1.0)]
        for i in range(6):
            t0, t1 = i / 6, (i + 1) / 6; aa, ab = a0 + 0.9 * t0, a0 + 0.9 * t1
            ya, yb = 0.7 + 1.7 * t0, 0.7 + 1.7 * t1; ra, rb = 1.18 + 0.08 * t0 + 0.03, 1.18 + 0.08 * t1 + 0.03
            if abs(aa) > 1.5 or abs(ab) > 1.5: continue
            x.st(B3, (ra * math.cos(aa), ya, ra * math.sin(aa)), (rb * math.cos(ab), yb, rb * math.sin(ab)), 0.12, 0.06, up=(1, 0, 0))
    for f in x.around(3, -55, 55): puff(f, B2, (1.3, 0.35, 0), 0.2, ry=0.16, n=6)            # cloud feet


def torso(x, R):                                  # STEM: twisted double vine strand around a core
    pts = [(0, 2.5, 0), (0.02, 3.6, 0.02), (-0.02, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.3, 0.28, kinds=(B4, B4), n=8, collar=B3, veins=False)
    for (k, a0) in ((B, 0.0), (B2, math.pi)):
        x.chain(k, spiral((0, 0, 0), 0.33, 0.3, 2.65, 5.75, 2.2, 40, a0), 0.1, 0.09, step=0.1)
    if R.at(1): x.chain(GL, spiral((0, 0, 0), 0.3, 0.29, 2.75, 5.65, 2.2, 36, math.pi / 2), 0.04, 0.04, step=0.07)
    for (sd, y) in ((1, 3.7), (-1, 4.7)):                                    # curl leaflets
        vleaf(x, B, D(0 if sd > 0 else 180), (0.3 * sd, y, 0.1), 0.45, 0.24, rise=0.3, droop=0.1, th=0.06, n=3, r0=0.0, roll=D(50))


def head(x, R):                                   # BLOOM: tornado funnel of spiralling leaves
    neck(x, R, B3)
    c = (0, 0, 0)
    lathe(x, B3, (0, 6.2, 0), [(0.0, 0.1), (0.6, 0.18), (1.2, 0.3), (1.45, 0.2), (1.55, 0.0)], n=8)          # eye column
    for i in range(8):                                                       # stacked wobbling funnel bands
        t = i / 7; y = 6.38 + 1.45 * t; r = 0.34 + 1.12 * t ** 1.15; a = 1.1 * i
        cc = (0.1 * t * math.cos(a), y, 0.1 * t * math.sin(a))
        x.ring((B, B2)[i % 2], cc, r - 0.16 - 0.06 * t, r, 0.2 + 0.03 * t, n=12, rot=0.25 * i)
    funnel(x, c, 6.45, 7.75, 0.5, 1.5, 1.7, 14, (B3, B, B2), 0.4, 0.75, 0.2, 0.36, a0=0.9, rise=0.05)
    x.chain(GL, spiral(c, 0.12, 0.55, 6.35, 7.75, 3.0, 40), 0.05, 0.045, step=0.07)                         # vortex
    for i in range(9):                                                       # cloud puff rim
        a = 2 * math.pi * i / 9 + 0.2
        puff(x, B2, (1.55 * math.cos(a), 7.93 + 0.05 * (i % 2), 1.55 * math.sin(a)), 0.2, ry=0.15, n=6)
    if R.at(2):
        for i in range(3):
            a = 2 * math.pi * i / 3 + 0.7; p = Vector((1.75 * math.cos(a), 7.3, 1.75 * math.sin(a)))
            x.shard(GL, tuple(p), tuple(p + Vector((0.06, -0.35, 0.02))), 0.05, n=4, tip=0.5, btip=0.3)
    if R.at(3):
        orbit(x, (0, 7.35, 0), 1.9, 10, M=Rx(D(10)), kinds=(GL, B2, AC), size=0.075, shard=True)
        orbit(x, (0, 8.08, 0), 0.75, 6, kinds=(GL, AC), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: curled teal leaf + corkscrew tendril
    petiole(x, R, B4, to=(0.7, 5.5, 0.1))
    f = vleaf(x, B, D(-8), (0.7, 5.5, 0.1), 1.75, 0.8, rise=0.6, droop=1.1, th=0.08, n=7, r0=0.0, rib=B2, roll=D(55))
    vleaf(x, B3, D(28), (0.7, 5.5, 0.2), 1.0, 0.45, rise=0.5, droop=0.7, th=0.07, n=5, r0=0.0, rib=B2, roll=D(55))
    q = [(2.35 + 0.22 * math.cos(2 * math.pi * 2.2 * t), 4.95 - 0.9 * t, 0.15 + 0.22 * math.sin(2 * math.pi * 2.2 * t)) for t in [i / 24 for i in range(25)]]
    x.chain(GL if R.at(2) else B2, q, 0.05, 0.035, step=0.06)
    if R.at(3): motes(x, (2.0, 5.3, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: spinning-top whirl pods
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.75, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.95, 0.38), ((2.4, 6.55, 0.05), 0.8, 0.32)):
        b = hang(x, B4, p, 0.12, 0.04)
        whirl(x, B, b, h, r, kinds=(B, B2, B3, B))
        x.chain(GL if R.at(2) else B3, spiral((b[0], 0, b[2]), r * 0.55, r * 0.95, b[1] - h * 0.3, b[1] - h * 0.62, 1.0, 12), 0.035, 0.035, step=0.05)
    puff(x, B2, (1.9, 6.78, 0.05), 0.15, ry=0.11, n=6)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: 3-arm cyclone swirl fan
    frond_mount(x, R, B4)
    c = Vector((0, 5.2, -1.35))
    x.tube(B4, [(0, 4.9, -0.95), tuple(c)], 0.1, 0.1)
    F = x.sub(Rx(D(90)), tuple(c))                                           # local XZ plane -> world XY plane
    for arm in range(3):
        for i in range(8):
            t = i / 7; a = arm * 2 * math.pi / 3 + 3.6 * t; r = 0.2 + 0.85 * t
            p = Vector((r * math.cos(a) * 0.95, -0.02 * (i % 2), r * math.sin(a) * 1.6))
            tg = Vector((-math.sin(a) * 0.95, 0, math.cos(a) * 1.6)).normalized()
            F.blade((B, B2, B3)[arm], tuple(p), tuple(p + tg * (0.3 + 0.3 * t)), 0.2 + 0.18 * t, th=0.07, up=(0, 1, 0), mid=0.4)
    puff(x, B3, tuple(c + Vector((0, 0, 0.05))), 0.24, n=8)
    if R.at(2): puff(x, GL, tuple(c + Vector((0, 0, 0.2))), 0.12, n=6)
    if R.at(3): orbit(x, (0, 5.2, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: corkscrew tendrils with mini funnel buds
    s = vine_root(x, R, B4)
    for (pts, sc) in (([s, (1.4, 6.3, -1.1), (2.3, 6.9, -1.35), (2.95, 7.1, -1.5)], 1.0),
                      ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.95, 4.1, -1.6)], 0.85)):
        c = crv(pts, 24); q = []
        for i, p in enumerate(c):
            a = i * 0.9; rr = 0.13 * sc
            q.append(tuple(Vector(p) + Vector((0, rr * math.cos(a), rr * math.sin(a)))))
        x.chain(B, q, 0.07 * sc, 0.05 * sc, step=0.08)
        x.chain(B2, [tuple(p) for p in c[:-2]], 0.04, 0.035, step=0.09)
        e = c[-1]
        funnel(x, (e[0], 0, e[2]), e[1] - 0.05, e[1] + 0.45 * sc, 0.06, 0.32 * sc, 1.4, 8, (B, B2), 0.15, 0.3 * sc, 0.1, 0.18 * sc, rise=0.05)
        if R.at(2): puff(x, GL, (e[0], e[1] + 0.12, e[2]), 0.07, n=6)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: spinning-top seed + spiral groove + swirl-blade ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.4, 0.45), (0.95, 0.82), (1.3, 0.72), (1.65, 0.35), (1.85, 0.0)], n=12, kinds=(B, B, B3, B, B2, B2))
    x.chain(GL if R.at(1) else B2, spiral((0, 0, 0), 0.5, 0.86, -0.55, 0.45, 1.6, 26), 0.06, 0.06, step=0.07)
    x.cyl(B2, (0, 0.92, 0), 0.08, 0.3, n=6)
    vleaf(x, B4, D(30), (0.0, 1.0, 0.0), 0.4, 0.25, rise=0.3, droop=0.1, th=0.06, n=3, r0=0.02, roll=D(40))
    for i in range(4):                                                       # Ring1 swirl blades in the XY plane
        a = 2 * math.pi * i / 4 + 0.3; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        x.blade('Ring1', tuple(d * 0.98), tuple(d * 1.25 + tg * 0.55), 0.26, th=0.07, up=(0, 0, 1), mid=0.4)
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
