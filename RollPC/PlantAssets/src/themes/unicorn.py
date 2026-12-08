# UNICORN - Firmware components (rank 18, pushed to T3 via tierup), seed Blackhat (rank 14, T2).
# Idea: SPIRAL UNICORN-HORN FLOWER, pastel. Pot = pearl pot on four gold hooves with a lavender swirl band and stars;
# stem = pearl stalk wound by a pink ribbon; bloom = big pastel lily (pearl outer petals, pink inner petals with
# glowing veins) whose pistil is a huge twisted gold/pearl unicorn horn, a flowing pink/lavender mane curling behind,
# orbiting star sparkles (T3); leaves = twisted ribbon leaves (lavender, pink edge); fruits = pink cotton-candy berries
# with a spiral horn tip; frond = mane fan of curling ribbons; vines = spiral curls with star blossoms.
# Seed = pearl seed with a spiral horn + spinning star ring.
# Differs from rainbow (prism, full spectrum) and pegasus (white lily + feathers): pastel pearl/pink/lavender + horn.
import math
from mathutils import Vector
from pbase import *

PEARL, PINK, LAV, GOLD, PLUM, AQUA = (0.97, 0.95, 1.0), (1.0, 0.60, 0.84), (0.70, 0.58, 1.0), (1.0, 0.82, 0.36), \
    (0.32, 0.22, 0.48), (0.55, 0.92, 0.98)
THEME = {
    'name': 'unicorn', 'tierup': (18, 3),
    'colors': {'Body': PEARL, 'Body2': PINK, 'Body3': LAV, 'Body4': GOLD, 'Dark': PLUM, 'Ring1': AQUA, 'Ring2': PINK},
    'slot_colors': {
        'arms': {'Body': LAV, 'Body2': PINK, 'Body3': PEARL, 'Body4': GOLD},
        'shoulders': {'Body': PINK, 'Body2': PEARL, 'Body3': LAV, 'Body4': GOLD},
        'wings': {'Body': PINK, 'Body2': LAV, 'Body3': PEARL, 'Body4': GOLD},
    },
}


def ribbon(x, pts, w0, w1, k=B2, n=10, twist=1.0, kinds=None, th=0.06):
    """flat ribbon along a curve, twisting 'twist' half-turns (mane lock / twisted leaf)"""
    c = crv(pts, n)
    for i in range(n):
        a, b = c[i], c[i + 1]; t = i / n; q = math.pi * twist * t
        d = (b - a).normalized(); s1 = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized()
        s2 = d.cross(s1); up = s1 * math.cos(q) + s2 * math.sin(q)
        x.st(kinds[i % len(kinds)] if kinds else k, tuple(a), tuple(b + (b - a) * 0.12), w0 + (w1 - w0) * t, th, up=tuple(up))
    return c


def uhorn(x, base, tip, r, k=B4, k2=B):
    """twisted unicorn horn: two spiral strands (k, k2) + core"""
    A = Vector(base); T = Vector(tip); L = (T - A).length
    horn(x, k, [tuple(A), tuple(A.lerp(T, 0.5)), tuple(T)], r, 0.02, n=5, seg=8, twist=1.5, bands=2, bk=k2)


def legs(x, R):                                   # POT: pearl pot on gold hooves, lavender swirl band, stars
    prof = [(0.25, 0.95, B), (0.5, 1.1, B), (1.5, 1.24, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.75, clumps=B3)
    for f in x.around(2, -45, 45):                                           # gold hooves
        lathe(f, B4, (0.78, 0.0, 0), [(0.0, 0.3), (0.2, 0.28), (0.32, 0.22), (0.36, 0.0)], n=8)
        f.cyl(DK, (0.78, 0.02, 0), 0.31, 0.04, n=8)
    pts = [(1.24 * math.cos(D(a)), 1.5 + 0.5 * math.sin(D(a * 2.2)), 1.24 * math.sin(D(a))) for a in range(-85, 90, 12)]
    x.chain(B3, pts, 0.09, 0.09, step=0.1)
    for f in x.around(3, -60, 60):
        f.sub(Ry(D(90))).star(B2, (0, 2.15, 1.27), 0.17, th=0.06)
    if R.at(2):
        for f in x.around(3, -60, 60): f.sub(Ry(D(90))).star(GL, (0, 1.0, 1.21), 0.1, th=0.05)


def torso(x, R):                                  # STEM: pearl stalk wound by a pink ribbon
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B), n=8, collar=B4)
    q = [(0.4 * math.cos(t * 2 * math.pi * 1.6), 2.8 + 2.9 * t, 0.4 * math.sin(t * 2 * math.pi * 1.6)) for t in [i / 24 for i in range(25)]]
    x.chain(B2, q, 0.1, 0.08, step=0.11)
    for y in (3.4, 4.6):
        x.sub(Ry(D(30))).star(B3, (0, y, 0.42), 0.16, th=0.06)


def head(x, R):                                   # BLOOM: pastel lily + giant twisted horn + mane + star orbit
    neck(x, R, B)
    petal_ring(x, (0, 6.45, 0), None, 6, 0.22, 1.7, 0.95, kinds=(B,), th=0.1, cup=0.7, rot=0.0, seg=3, tipk=B3,
               rib=GL if R.at(2) else B3)
    petal_ring(x, (0, 6.62, 0), None, 5, 0.12, 1.15, 0.65, kinds=(B2,), th=0.1, cup=0.95, rot=0.6, seg=3, tipk=B3,
               rib=GL if R.at(2) else B4)
    x.cyl(B4, (0, 6.72, 0), 0.24, 0.2, n=8)
    for i in range(6):                                                       # gold stamens
        a = 2 * math.pi * i / 6 + 0.25
        x.st(B4, (0.12 * math.cos(a), 6.75, 0.12 * math.sin(a)), (0.38 * math.cos(a), 7.25, 0.38 * math.sin(a)), 0.04, 0.04)
        puff(x, B4, (0.4 * math.cos(a), 7.28, 0.4 * math.sin(a)), 0.06, n=6)
    uhorn(x, (0, 6.75, 0), (0.0, 8.17, 0.12), 0.3)
    for (sd, k, z) in ((1, B2, -0.55), (-1, B3, -0.6), (1, B3, -0.8), (-1, B2, -0.85)):   # mane curls behind
        ribbon(x, [(0.15 * sd, 7.0, z + 0.3), (0.65 * sd, 7.55, z), (1.25 * sd, 7.45, z - 0.25), (1.55 * sd, 6.95, z - 0.2),
                   (1.3 * sd, 6.7, z - 0.05)], 0.3, 0.1, k=k, n=8, twist=0.5)
    if R.at(3):
        torus(x, GL, (0, 7.72, 0.06), 0.42, 0.035, M=Rx(D(-8)), n=16, m=4)
        torus(x, AC, (0, 7.95, 0.08), 0.28, 0.03, M=Rx(D(-8)), n=12, m=4)
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3; y = 7.6 + 0.25 * math.sin(a * 2)
            x.sub(Ry(-a)).star(GL if i % 2 else AC, (1.6, y, 0), 0.14, th=0.05)
        motes(x, (0, 7.5, 0), 1.3, 8, (GL, AC), seed=17, size=0.05, yr=0.5)


def arms(x, R):                                   # LEAVES: twisted ribbon leaves + star bud
    petiole(x, R, B, to=(0.6, 5.45, 0.05))
    ribbon(x, [(0.6, 5.45, 0.05), (1.2, 5.8, 0.25), (1.8, 5.8, 0.4), (2.35, 5.45, 0.45)], 0.55, 0.12, k=B, n=10, twist=1.0)
    ribbon(x, [(0.6, 5.35, 0.0), (1.1, 4.9, 0.25), (1.55, 4.3, 0.35), (1.8, 3.7, 0.3)], 0.45, 0.1, k=B, n=9, twist=1.2)
    ribbon(x, [(0.65, 5.47, 0.11), (1.2, 5.85, 0.32), (1.8, 5.85, 0.47)], 0.14, 0.08, k=B2 if not R.at(2) else GL, n=6, twist=0.7, th=0.08)
    x.sub(Ry(D(-20))).star(B4, (2.4, 5.6, 0.2), 0.2, th=0.07)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5)


def shoulders(x, R):                              # FRUITS: cotton-candy berries with spiral horn tips
    to = twig(x, R, B4, to=(1.3, 6.55, 0.0))
    x.tube(B4, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.06, 0.05)
    for (p, r) in (((1.3, 6.55, 0.0), 0.36), ((2.4, 6.55, 0.05), 0.3)):
        b = hang(x, B4, p, 0.15, 0.05)
        c = (b[0], b[1] - r * 0.95, b[2])
        puff(x, B, c, r, n=10, kinds=(B, B3, B))
        x.cyl(B2, (b[0], b[1] - 0.03, b[2]), r * 0.45, 0.08, n=8)
        uhorn(x, (c[0], c[1] - r * 0.85, c[2]), (c[0], c[1] - r * 0.85 - 0.5, c[2]), 0.09)
        if R.at(2): puff(x, GL, (c[0] - r * 0.3, c[1] + r * 0.2, c[2] + r * 0.88), r * 0.14, n=6)
    x.sub(Ry(D(10))).star(B2, (1.9, 6.78, 0.05), 0.15, th=0.06)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4)


def reactor(x, R):                                # FROND: mane fan of curling ribbons
    frond_mount(x, R, B2)
    for i, (a, L, k) in enumerate(((58, 1.6, B3), (74, 2.0, B2), (90, 2.12, B), (106, 2.0, B2), (122, 1.6, B3))):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 4.75, -1.15 - 0.06 * (i % 2)))
        sd = 1 if a < 90 else -1
        ribbon(x, [tuple(p0), tuple(p0 + d * L * 0.5 + Vector((0, 0, -0.15))), tuple(p0 + d * L + Vector((0, 0, -0.3))),
                   tuple(p0 + d * L * 0.86 + Vector((0.2 * sd, -0.15, -0.35)))], 0.42, 0.12, k=k, n=8, twist=0.4)
        if R.at(2): puff(x, GL, tuple(p0 + d * L * 0.86 + Vector((0.2 * sd, -0.15, -0.42))), 0.07, n=6)
    x.star(B4, (0, 4.75, -1.05), 0.26, th=0.08)
    if R.at(3): orbit(x, (0, 5.9, -1.4), 0.8, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: spiral curls with star blossoms
    s = vine_root(x, R, B)
    for (pts, k, n0) in (([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35)], B, 0), ([s, (1.3, 5.1, -1.3), (2.2, 4.4, -1.5)], B2, 1)):
        c = crv(pts, 6); e = c[-1]
        spiral = [tuple(e + Vector((0.55 * (1 - t) * math.cos(t * 2 * math.pi * 1.2 + n0), 0.55 * (1 - t) * math.sin(t * 2 * math.pi * 1.2 + n0) * 0.9, 0)))
                  for t in [i / 10 for i in range(11)]]
        x.chain(k, [tuple(p) for p in c] + spiral[1:], 0.09, 0.05, step=0.1)
        for t in (0.35, 0.7):
            p = c[int(t * 6)]
            x.sub(Ry(D(20))).star(B3, (p[0], p[1] + 0.2, p[2]), 0.18, th=0.06)
            puff(x, GL if R.at(2) else B4, (p[0], p[1] + 0.2, p[2] + 0.05), 0.06, n=6)
    if R.at(3): motes(x, (2.4, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0)


def core(x, R):                                   # SEED: pearl seed + spiral horn + spinning star ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.15, 0.6), (0.6, 0.78), (1.1, 0.7), (1.45, 0.4), (1.6, 0.0)], n=12, kinds=(B, B2, B))
    uhorn(x, (0, 0.5, 0), (0, 1.6, 0.05), 0.24)
    x.cyl(B4, (0, 0.52, 0), 0.32, 0.1, n=8)
    if R.at(1):
        for a in (0.3, 2.4, 4.4): x.sub(Ry(-a)).star(GL, (0.72, -0.35, 0), 0.14, th=0.05)
    for i in range(5):                                                       # Ring1: stars in the XY plane
        a = 2 * math.pi * i / 5; x.star('Ring1', (1.1 * math.cos(a), 1.1 * math.sin(a), 0), 0.24, th=0.08)
    torus(x, 'Ring2', (0, 0, 0), 1.1, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8)
