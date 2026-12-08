# BUZZ - Segfault components (rank 19, T3 top tier), seed Segfault (T3).
# Idea: BEE BALM (plant first: a giant shaggy magenta monarda pompom whose centre is a honey beehive skep).
# Pot = honey pot with black stripe bands and honey drips; stem = square wine-red bee-balm stalk with leaf pairs;
# bloom = two rings of magenta tubular florets with pink lips around a striped honey skep (entrance, drips), wine
# bracts below, glowing honey, orbiting bees (T3); leaves = paired wine lance leaves with honey ribs and a resting bee;
# fruits = hanging honeycomb chunk + honey drop; frond = honeycomb shield fan with bee wings; vines = wine vines with
# mini monarda heads and bees. Seed = striped bee seed with wings + spinning honeycomb ring.
import math
from mathutils import Vector, Matrix
from pbase import *

HONEY, MAG, CREAM, PINK, WINE = (1.0, 0.72, 0.10), (0.86, 0.16, 0.55), (1.0, 0.93, 0.66), (1.0, 0.62, 0.82), (0.55, 0.10, 0.18)
THEME = {
    'name': 'buzz',
    'colors': {'Body': HONEY, 'Body2': MAG, 'Body3': CREAM, 'Body4': PINK, 'Dark': (0.10, 0.07, 0.05),
               'Ring1': HONEY, 'Ring2': CREAM},
    'slot_colors': {
        'torso': {'Body': WINE, 'Body2': MAG, 'Body3': HONEY, 'Body4': PINK},
        'arms': {'Body': WINE, 'Body2': MAG, 'Body3': HONEY, 'Body4': CREAM},
        'wings': {'Body': WINE, 'Body2': MAG, 'Body3': HONEY, 'Body4': PINK},
    },
}
DROP = [(0.0, 0.0), (0.12, 0.6), (0.35, 0.95), (0.6, 0.85), (0.85, 0.42), (1.0, 0.0)]


def bee(x, c, s, M=None, body=B, wing=B3, stripe=DK):
    """little bee: striped lathe body along local +Z, wings up, dark eyes"""
    f = x.sub(M, c, s)
    lathe(f, body, (0, 0, -0.3), [(0.0, 0.0), (0.12, 0.17), (0.3, 0.22), (0.45, 0.2), (0.58, 0.12), (0.62, 0.0)], n=8,
          M=Rx(D(90)), kinds=(stripe, body, stripe, body, body))
    for sd in (1, -1):
        puff(f, wing, (0.17 * sd, 0.24, -0.02), 0.17, ry=0.03, n=6, M=Rz(D(25 * sd)) @ Rx(D(-15)))
        f.bc(stripe, (0.08 * sd, 0.05, 0.3), 0.04)


def floret(x, k, lip, a, b, w=0.1):
    """tubular monarda floret a->b with a hooked lip at the tip"""
    a = Vector(a); b = Vector(b); d = (b - a).normalized()
    x.taper(k, tuple(a), tuple(b), w * 0.7, w)
    x.shard(lip, tuple(b - d * 0.04), tuple(b + d * 0.2 + Vector((0, -0.1, 0))), w * 0.75, n=4, tip=0.5)


def monarda(x, R, c, rr, L, n1, n2, s=1.0, k=B2, lip=B4, glow=True):
    """shaggy bee-balm head: ring of florets n1 (low, outward) + ring n2 (up, 45 deg)"""
    for j, (n, el, rs, ls) in enumerate(((n1, 12, 1.0, 1.0), (n2, 48, 0.6, 0.78))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * j) / n; e = D(el + 6 * (i % 2))
            d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
            p = Vector((c[0] + rr * rs * math.cos(a), c[1] + 0.05 * j, c[2] + rr * rs * math.sin(a)))
            floret(x, k, GL if (glow and R.at(2) and i % 4 == 0) else lip, tuple(p), tuple(p + d * L * ls * s), 0.17 * s)


def legs(x, R):                                   # POT: striped honey pot with drips
    prof = [(0.0, 0.95, B), (0.3, 1.15, B), (1.4, 1.3, B), (2.2, 1.22, B), (2.56, 1.26, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.55, clumps=B)
    for y in (0.9, 1.55): x.hring(DK, y, y + 0.22, 1.12, 1.3 + 0.02, n=12)
    for i, f in enumerate(x.around(5, -80, 80)):                              # honey drips over the rim
        L = 0.35 + 0.25 * (i % 2)
        f.b(B3, 1.28, 1.36, 2.6 - L, 2.62, -0.09, 0.09)
        lathe(f, GL if (R.at(2) and i % 2) else B3, (1.33, 2.6 - L - 0.18, 0), [(0.0, 0.0), (0.06, 0.09), (0.14, 0.11), (0.22, 0.07), (0.27, 0.0)], n=6)
    bee(x, (0.7, SOIL_Y + 0.2, 0.4), 0.55, M=Ry(D(30)))


def torso(x, R):                                  # STEM: square wine stalk with leaf pairs
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.32, kinds=(B, B), n=4, collar=B3)
    for i, y in enumerate((3.4, 4.6)):
        x.ring(B3, (0, y, 0), 0.28, 0.4, 0.1, n=4, rot=D(45))
        for sd in (1, -1):
            a = D(90 * i) if sd > 0 else D(90 * i + 180)
            vleaf(x, B, -a, (0.3 * math.cos(a), y + 0.08, 0.3 * math.sin(a)), 0.45, 0.24, rise=0.12, droop=0.1, th=0.06, n=4, r0=0.0, rib=B3)
    for y in (2.95, 3.95, 5.15): x.bc(B3, (0.26, y, 0.26), 0.05)


def head(x, R):                                   # BLOOM: monarda pompom around a honey skep
    neck(x, R, B)
    x.cyl(B2, (0, 6.55, 0), 0.45, 0.42, n=8, r2=0.6)
    for i in range(8):                                                       # wine bracts
        a = 2 * math.pi * (i + 0.5) / 8
        x.blade(B4 if i % 2 else B2, (0.45 * math.cos(a), 6.62, 0.45 * math.sin(a)), (1.1 * math.cos(a), 6.5, 1.1 * math.sin(a)), 0.4, th=0.06, up=(0, 1, 0))
    monarda(x, R, (0, 6.88, 0), 0.6, 1.22, 16, 11)
    lathe(x, B, (0, 6.95, 0), [(0.0, 0.76), (0.24, 0.8), (0.5, 0.76), (0.74, 0.64), (0.95, 0.44), (1.1, 0.2), (1.18, 0.0)], n=12,
          kinds=(B, B3, B, B3, B, B3))                                       # skep coils
    puff(x, DK, (0, 7.2, 0.72), 0.18, ry=0.1, n=8, M=Rx(D(90)))              # entrance
    x.bc(B3, (0, 7.03, 0.82), (0.22, 0.03, 0.08))
    for (a, L) in ((0.6, 0.35), (2.0, 0.28), (3.6, 0.4), (5.0, 0.3)):       # honey drips on the skep
        c = (0.77 * math.cos(a), 7.4, 0.77 * math.sin(a))
        x.st(GL if R.at(2) else B3, c, (c[0] * 1.05, c[1] - L, c[2] * 1.05), 0.08, 0.08)
    x.cyl(B3, (0, 8.15, 0), 0.08, 0.06, n=6)
    for (p, M) in (((0.7, 7.9, 0.85), Ry(D(40))), ((-0.85, 7.65, 0.7), Ry(D(-50)))):
        bee(x, p, 0.75, M=M)
    if R.at(3):
        for i in range(6):                                                    # orbiting bees
            a = 2 * math.pi * i / 6 + 0.3
            bee(x, (1.6 * math.cos(a), 7.7 + 0.12 * math.sin(2 * a), 1.6 * math.sin(a)), 0.5, M=Ry(-a))
        orbit(x, (0, 7.7, 0), 1.6, 6, kinds=(GL, AC), size=0.06, phase=0.3 + math.pi / 6, shard=True)


def arms(x, R):                                   # LEAVES: paired wine lance leaves + resting bee
    petiole(x, R, B, to=(0.85, 5.6, 0.1))
    vleaf(x, B, D(-8), (0.85, 5.6, 0.12), 1.75, 0.68, rise=0.3, droop=0.6, th=0.1, n=7, r0=0.0, rib=B3, roll=D(18), tipk=B2)
    vleaf(x, B, D(-55), (0.8, 5.55, 0.08), 1.05, 0.46, rise=0.2, droop=0.4, th=0.09, n=5, r0=0.0, rib=B3, roll=D(10))
    for t in (0.5, 0.9, 1.3):                                                 # serration teeth
        for sd in (1, -1): x.shard(B, (0.85 + t, 5.6 + 0.3 * t / 1.75 - 0.6 * (t / 1.75) ** 2, 0.12 + sd * 0.3), (0.95 + t, 5.6 + 0.3 * t / 1.75 - 0.6 * (t / 1.75) ** 2, 0.12 + sd * 0.4), 0.04, n=4, tip=0.6)
    bee(x, (1.7, 5.82, 0.18), 0.55, M=Ry(D(60)))
    if R.at(2): vein(x, R, [(1.0, 5.72, 0.2), (1.6, 5.74, 0.22), (2.3, 5.5, 0.24)], t=2, w=0.035)
    if R.at(3): motes(x, (1.8, 5.65, 0.2), 0.75, 7, (GL, AC, B3), seed=5, size=0.05, yr=0.4, shard=True)


def comb(x, R, c, M, r, cells, glowi=()):
    """honeycomb: hex cells (face along local +Y of M) at axial coords"""
    f = x.sub(M, c)
    for i, (q, s_) in enumerate(cells):
        px = r * 1.75 * (q + s_ / 2.0); pz = r * 1.52 * s_
        f.cyl(B if i % 2 else B3, (px, 0, pz), r, 0.22 + 0.03 * (i % 2), n=6, rot=0)
        f.cyl(GL if (i in glowi and R.at(2)) else DK if i % 3 == 0 else B, (px, 0.06, pz), r * 0.7, 0.24, n=6, rot=0)
    return f


def shoulders(x, R):                              # FRUITS: honeycomb chunk + honey drop
    to = twig(x, R, B, to=(1.35, 6.5, 0.0))
    x.tube(B, [to, (1.9, 6.65, 0.0), (2.4, 6.45, 0.0)], 0.07, 0.05)
    hang(x, B, (1.35, 6.5, 0.0), 0.12)
    comb(x, R, (1.35, 5.95, 0.08), Rx(D(90)), 0.2, [(0, 0), (1, 0), (-1, 0), (0, 1), (-1, 1), (0, -1), (1, -1)], glowi=(0, 4))
    hang(x, B3, (2.4, 6.45, 0.0), 0.15)
    lathe(x, B, (2.4, 6.3, 0.0), [(-y * 0.85, q * 0.32) for (y, q) in DROP][::-1], n=10, kinds=(B, B, DK, B, DK))
    bee(x, (1.9, 6.85, 0.1), 0.45, M=Ry(D(90)))
    if R.at(3): motes(x, (1.9, 5.7, 0.05), 0.6, 6, (GL, AC, B3), seed=8, size=0.045, yr=0.35, shard=True)


def reactor(x, R):                                # FROND: honeycomb shield fan + bee wings
    frond_mount(x, R, B)
    cells = [(q, s_) for s_ in range(0, 5) for q in range(-2, 3) if abs(q + s_ / 2.0 - 1.0) <= 2.2 - 0.25 * s_]
    comb(x, R, (-0.34, 5.15, -1.35), Rx(D(-90)), 0.22, cells[:16], glowi=(2, 7, 11))
    for sd in (1, -1):
        puff(x, B3, (0.6 * sd, 6.55, -1.55), 0.42, ry=0.05, n=8, M=Rz(D(35 * sd)) @ Rx(D(90)))
    if R.at(3): orbit(x, (0, 5.9, -1.3), 0.95, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: wine vines with mini monarda heads and bees
    s = vine_root(x, R, B)
    for (pts, r0) in (([s, (1.3, 6.4, -1.1), (2.1, 7.0, -1.35), (2.7, 7.2, -1.4), (3.0, 7.0, -1.4)], 0.11),
                      ([s, (1.25, 5.1, -1.25), (2.0, 4.5, -1.45), (2.55, 4.2, -1.45), (2.9, 4.2, -1.4)], 0.1)):
        c = crv(pts, 8); x.tube(B, pts, r0, 0.05)
        vleaf(x, B, D(-30), tuple(c[3]), 0.5, 0.25, rise=0.15, droop=0.2, th=0.06, n=4, r0=0.0, rib=B3, roll=D(25))
        e = c[-1]; x.cyl(B, (e[0], e[1] + 0.05, e[2]), 0.12, 0.15, n=6)
        monarda(x, R, (e[0], e[1] + 0.1, e[2]), 0.12, 0.45, 8, 5, s=0.75)
    bee(x, (2.4, 5.8, -1.3), 0.5, M=Ry(D(70)))
    if R.at(3): motes(x, (2.2, 5.6, -1.4), 0.8, 9, (GL, AC, B3), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: bee-striped seed + spinning honeycomb ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -0.95, 0), [(0.0, 0.0), (0.3, 0.6), (0.7, 0.82), (1.1, 0.8), (1.5, 0.62), (1.8, 0.32), (1.92, 0.0)], n=12,
          kinds=(B, DK, B, DK, B, B))
    for sd in (1, -1):
        puff(x, B3, (0.62 * sd, 0.75, -0.25), 0.45, ry=0.05, n=8, M=Rz(D(-35 * sd)) @ Rx(D(-20)))
        puff(x, DK, (0.25 * sd, 0.45, 0.6), 0.12, n=6)
        x.st(DK, (0.12 * sd, 0.85, 0.2), (0.3 * sd, 1.25, 0.35), 0.04, 0.04)
    if R.at(1): x.st(GL, (-0.3, -0.25, 0.79), (0.3, -0.25, 0.79), 0.05, 0.05)
    for i in range(10):
        a = 2 * math.pi * i / 10
        f = x.sub(Rz(a) @ Rx(D(90)), (0, 0, 0)); f.cyl('Ring1' if i % 2 else 'Ring2', (1.2, 0, 0), 0.17, 0.18 + 0.02 * (i % 2), n=6, rot=0)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
