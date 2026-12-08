# ZAPPER - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: TESLA-COIL BULB PLANT (plant first, no machine: a giant onion/allium bulb flower; copper tendrils coil around it
# like a tesla coil winding, a fleshy donut crown of petals = the top load, and a plasma pom on a spike throws zigzag
# sparks). Pot = bulging indigo pot with copper root tendrils and cyan nodes; stem = indigo stalk with a copper double
# helix tendril; bloom = big lavender lobed bulb with glowing slits, copper coil, indigo petal-donut crown, plasma pom
# spike, sparks out to an orbit (T3); leaves = indigo strap leaf ending in a copper spiral curl; fruits = hanging
# bulbils with spark tips; frond = fan of allium scapes with plasma poms; vines = copper helix tendrils with spark balls.
# Seed = lavender onion bulb with a copper coil + spinning spark ring.
# Differs from volt (yellow lightning plant) / storm (cloud): indigo-copper-lavender, onion bulb + coil + donut crown.
import math
from mathutils import Vector, Matrix
from pbase import *

INDIGO, COPPER, LAVENDER, CYAN = (0.24, 0.16, 0.58), (0.92, 0.47, 0.18), (0.76, 0.66, 1.0), (0.30, 0.88, 1.0)
THEME = {
    'name': 'zapper',
    'colors': {'Body': INDIGO, 'Body2': COPPER, 'Body3': LAVENDER, 'Body4': CYAN, 'Dark': (0.06, 0.04, 0.12),
               'Ring1': CYAN, 'Ring2': COPPER},
    'slot_colors': {
        'core': {'Body': LAVENDER, 'Body2': COPPER, 'Body3': INDIGO, 'Body4': CYAN},
    },
}
FACE = Rx(D(90))
BULB = [(0.0, 0.22), (0.2, 0.66), (0.55, 0.88), (0.95, 0.78), (1.25, 0.44), (1.45, 0.14)]


def zig(x, k, a, b, n=4, amp=0.12, up=(0, 0, 1), w=0.05):
    """zigzag spark from a to b"""
    a = Vector(a); b = Vector(b); d = b - a; s = d.cross(Vector(up)).normalized(); pts = [a]
    for i in range(1, n): pts.append(a + d * (i / n) + s * amp * (1 if i % 2 else -1))
    pts.append(b)
    for p, q in zip(pts[:-1], pts[1:]): x.st(k, tuple(p), tuple(q), w, w, up=up)


def coil(x, k, c, prof, turns, off=0.05, r=0.045, phase=0.0, y0=0.1, y1=0.9, N=None):
    """copper winding around a lathe profile (prof in (y, r) from base c), between fractions y0..y1 of its height"""
    H = prof[-1][0]; N = N or int(turns * 10); q = []
    def rad(y):
        for (ya, ra), (yb, rb) in zip(prof[:-1], prof[1:]):
            if ya <= y <= yb: return ra + (rb - ra) * (y - ya) / max(yb - ya, 1e-6)
        return prof[-1][1]
    for i in range(N + 1):
        t = i / N; y = H * (y0 + (y1 - y0) * t); a = phase + t * turns * 2 * math.pi; rr = rad(y) + off
        q.append((c[0] + rr * math.cos(a), c[1] + y, c[2] + rr * math.sin(a)))
    x.chain(k, q, r, r, step=r * 1.6)
    return q


def helix(x, k, pts, R0, turns, r=0.04, N=40):
    """tendril coiling around a curve"""
    c = crv(pts, N); out = []
    for i, p in enumerate(c):
        d = (c[min(i + 1, N)] - c[max(i - 1, 0)]).normalized(); u = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
        s1 = d.cross(u).normalized(); s2 = d.cross(s1).normalized(); a = i / N * turns * 2 * math.pi
        out.append(tuple(p + (s1 * math.cos(a) + s2 * math.sin(a)) * R0 * (1 - 0.4 * i / N)))
    x.chain(k, out, r, r * 0.8, step=r * 1.5)
    return c


def plasma(x, R, c, r):
    puff(x, B3, c, r, n=8)
    for i in range(6):
        a = 2 * math.pi * i / 6; d = Vector((math.cos(a) * 0.8, 0.6 * (1 if i % 2 else -1), math.sin(a) * 0.8)).normalized()
        x.shard(GL if R.at(2) else B4, tuple(Vector(c) + d * r * 0.7), tuple(Vector(c) + d * r * 1.55), r * 0.16, n=4, tip=0.5)


def legs(x, R):                                   # POT: bulging indigo pot + copper root tendrils + cyan nodes
    prof = [(0.0, 0.9, B), (0.4, 1.18, B), (1.2, 1.3, B), (2.0, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=1.2, clumps=B3)
    for i, f in enumerate(x.around(4, -80, 80)):                             # copper root tendrils (zig)
        pts = [(1.22, 2.45, -0.1), (1.32, 2.0, 0.12), (1.33, 1.55, -0.08), (1.3, 1.05, 0.1), (1.2, 0.55, -0.05)]
        for p, q in zip(pts[:-1], pts[1:]): f.st(B2, p, q, 0.07, 0.07)
        puff(f, B4 if not R.at(2) else GL, (1.33, 1.55, -0.08), 0.08, n=6)
    for y in (0.5, 2.25): x.hring(B3, y - 0.04, y + 0.04, 1.1 if y < 1 else 1.18, 1.27, 12)


def torso(x, R):                                  # STEM: indigo stalk + copper double helix tendril
    pts = [(0, 2.5, 0), (0.0, 3.6, 0.0), (0.0, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B2, veins=False)
    for ph in (0.0, math.pi):
        q = []
        for i in range(31):
            t = i / 30; y = 2.75 + 3.0 * t; a = ph + t * 2 * math.pi * 2.0; r = 0.4 - 0.05 * t
            q.append((r * math.cos(a), y, r * math.sin(a)))
        x.chain(B2, q, 0.05, 0.05, step=0.08)
    for y in (3.4, 4.6): x.ring(B4 if not R.at(1) else GL, (0, y, 0), 0.3, 0.38, 0.06, n=8)
    for (sd, y) in ((1, 3.95), (-1, 5.15)):                                  # small bulbil buds on the stalk
        x.st(B, (0.28 * sd, y - 0.2, 0.08), (0.5 * sd, y, 0.2), 0.07, 0.07)
        lathe(x, B3, (0.5 * sd, y - 0.05, 0.2), [(0.0, 0.05), (0.1, 0.13), (0.25, 0.1), (0.36, 0.0)], n=6, lobes=3, dent=0.03)


def head(x, R):                                   # BLOOM: lobed bulb + copper coil + petal-donut crown + plasma pom
    neck(x, R, B)
    c = (0, 6.15, 0.0)
    lathe(x, B3, c, BULB, n=12, lobes=8, dent=0.12)
    if R.at(1):                                                              # glowing slits between the lobes
        for i in range(8):
            a = 2 * math.pi * (i + 0.5) / 8 + math.pi / 12
            if math.sin(a) < -0.3: continue
            x.st(GL, (0.78 * math.cos(a), 6.55, 0.78 * math.sin(a)), (0.74 * math.cos(a), 7.15, 0.74 * math.sin(a)), 0.06, 0.06)
    coil(x, B2, c, BULB, 1.5, off=0.03, r=0.045, y0=0.1, y1=0.62)
    torus(x, B, (0, 7.65, 0), 0.62, 0.16, n=14, m=6)                         # top load donut
    petal_ring(x, (0, 7.6, 0), None, 10, 0.55, 0.75, 0.34, kinds=(B, B2), th=0.08, cup=0.42, rot=0.15, seg=2, tipk=B3)
    x.shard(B2, (0, 7.6, 0), (0, 8.0, 0), 0.08, n=6, tip=0.4)
    plasma(x, R, (0, 7.92, 0), 0.19)
    for i in range(4):                                                       # sparks to the orbit
        a = D(25 + 130 * (i % 2)) if i < 2 else D(-30 + 240 * (i % 2)); d = Vector((math.cos(a), 0, math.sin(a)))
        zig(x, GL if R.at(2) else B4, tuple(Vector((0, 7.75, 0)) + d * 1.05), tuple(Vector((0, 7.95, 0)) + d * 1.75), n=4, amp=0.09, up=(0, 1, 0), w=0.045)
    if R.at(3):
        orbit(x, (0, 7.45, -0.2), 1.78, 9, M=Rx(D(12)), kinds=(GL, B2, AC), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: indigo strap leaf with a copper spiral curl
    petiole(x, R, B, to=(0.7, 5.55, 0.1))
    vleaf(x, B, D(-10), (0.7, 5.55, 0.1), 1.8, 0.7, rise=0.4, droop=1.0, th=0.1, n=7, r0=0.0, rib=B2, roll=D(60))
    q = []
    tip = Vector((0.7 + 1.8 * math.cos(D(-10)), 5.55 - 0.6, 0.1 + 1.8 * math.sin(D(10)) * 0.0))
    for i in range(16):
        t = i / 15; a = t * 2 * math.pi * 1.4; r = 0.4 * (1 - 0.7 * t)
        q.append(tuple(tip + Vector((0.1 + r * math.sin(a), -r * (1 - math.cos(a)) * 0.9, 0.1))))
    x.chain(B2, q, 0.06, 0.04, step=0.07)
    if R.at(2): x.tube(GL, [(0.8, 5.7, 0.18), (1.5, 5.7, 0.25), (2.1, 5.25, 0.3)], 0.035, 0.03)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging bulbils with spark tips
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    for (p, h, r) in (((1.3, 6.55, 0.0), 0.85, 0.34), ((2.4, 6.55, 0.05), 0.7, 0.28)):
        b = hang(x, B, p, 0.1, 0.05)
        lathe(x, B3, (b[0], b[1] - h, b[2]), [(0.0, 0.06), (0.25 * h, r), (0.6 * h, r * 0.85), (0.9 * h, r * 0.3), (h, 0.06)], n=10, lobes=5, dent=0.06)
        x.cyl(B2, (b[0], b[1] - 0.06, b[2]), r * 0.4, 0.1, n=6)
        zig(x, GL if R.at(2) else B4, (b[0], b[1] - h, b[2]), (b[0] + 0.05, b[1] - h - 0.38, b[2] + 0.05), n=3, amp=0.06, w=0.04)
    x.shard(B2, (1.9, 6.75, 0.05), (1.9, 6.98, 0.05), 0.06, n=4, tip=0.4)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: fan of allium scapes with plasma poms
    frond_mount(x, R, B)
    for i, (a, L) in enumerate(((90, 1.82), (68, 1.6), (112, 1.6), (50, 1.25), (130, 1.25))):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 4.85, -1.3 - 0.08 * (i % 3)))
        x.tube(B, [tuple(p0), tuple(p0 + d * L * 0.5 + Vector((0, 0, -0.05))), tuple(p0 + d * L)], 0.07, 0.05)
        plasma(x, R, tuple(p0 + d * (L + 0.12)), 0.18 if i == 0 else 0.15)
    lathe(x, B3, (0, 4.6, -1.25), [(0.0, 0.1), (0.15, 0.3), (0.4, 0.28), (0.6, 0.0)], n=8, lobes=4, dent=0.04)
    if R.at(3): orbit(x, (0, 5.8, -1.5), 0.85, 6, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: copper helix tendrils with spark balls
    s = vine_root(x, R, B)
    for pts in ([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.05, 7.2, -1.5)], [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.1, -1.6)]):
        c = crv(pts, 12)
        x.chain(B, [tuple(p) for p in c], 0.07, 0.05, step=0.1)
        helix(x, B2, pts, 0.16, 5, r=0.04, N=48)
        plasma(x, R, tuple(c[-1] + Vector((0.12, 0.05, 0))), 0.15)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: lavender onion bulb + copper coil + spark ring
    seed_base(x, R, DK)
    prof = [(0.0, 0.3), (0.3, 0.72), (0.8, 0.84), (1.3, 0.62), (1.7, 0.3), (2.0, 0.08)]
    lathe(x, B, (0, -1.0, 0), prof, n=12, lobes=6, dent=0.1)
    coil(x, B2, (0, -1.0, 0), prof, 2.0, off=0.03, r=0.05, y0=0.15, y1=0.75)
    x.shard(B2, (0, 0.95, 0), (0, 1.3, 0), 0.07, n=6, tip=0.4)
    puff(x, GL if R.at(1) else B4, (0, 1.32, 0), 0.12, n=6)
    for i in range(6):                                                       # Ring1: spark bolts in the XY plane
        a = 2 * math.pi * i / 6 + 0.25; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0))
        zig(x, 'Ring1', tuple(d * 1.02 - tg * 0.28), tuple(d * 1.08 + tg * 0.28), n=3, amp=0.1, up=(0, 0, 1), w=0.06)
    torus(x, 'Ring2', (0, 0, 0), 0.98, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
