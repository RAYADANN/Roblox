# PINEAPPLE - Meltdown components (rank 23, T3 top tier), seed Meltdown (T3).
# Idea: PINEAPPLE BROMELIAD (plant first: a real bromeliad rosette with strap leaves, pink bracts and a pineapple fruit
# rising from its heart, made giant). Pot = coral-pink glazed pot with a gold pineapple-diamond lattice; stem = teal
# bromeliad trunk wrapped in spiralling leaf sheaths with pink bases; bloom = big golden pineapple (diamond eyes, glowing
# eyes T2) on a pink bract star, layered teal crown, two pink guzmania bract spikes, floating halo + two orbits (T3);
# leaves = long arching teal strap leaves with pink midrib and serrated edges; fruits = hanging baby pineapples; frond =
# spiky crown fan; vines = arching stolons with pineapple pups and bract stars. Seed = mini pineapple + spinning slice ring.
import math
from mathutils import Vector, Matrix
from pbase import *

GOLD, TEAL, PINK, AMBER, CORAL, DTEAL = (1.0, 0.76, 0.14), (0.08, 0.60, 0.60), (0.98, 0.30, 0.58), (0.86, 0.46, 0.08), \
    (1.0, 0.45, 0.45), (0.04, 0.38, 0.42)
THEME = {
    'name': 'pineapple',
    'colors': {'Body': GOLD, 'Body2': TEAL, 'Body3': PINK, 'Body4': AMBER, 'Dark': (0.12, 0.06, 0.03),
               'Ring1': GOLD, 'Ring2': AMBER},
    'slot_colors': {
        'legs': {'Body': CORAL, 'Body2': GOLD, 'Body3': TEAL, 'Body4': AMBER},
        'torso': {'Body': TEAL, 'Body2': DTEAL, 'Body3': PINK, 'Body4': GOLD},
        'arms': {'Body': TEAL, 'Body2': PINK, 'Body3': DTEAL, 'Body4': GOLD},
        'reactor': {'Body': TEAL, 'Body2': DTEAL, 'Body3': PINK, 'Body4': GOLD},
        'wings': {'Body': TEAL, 'Body2': GOLD, 'Body3': PINK, 'Body4': AMBER},
    },
}


def _rad(prof, t):
    for (y0, r0), (y1, r1) in zip(prof[:-1], prof[1:]):
        if y0 <= t <= y1: return r0 + (r1 - r0) * (t - y0) / max(1e-6, y1 - y0)
    return prof[-1][1]


def pine(x, c, r, h, k=B, eye=B4, crown=B2, crown2=None, glow=None, every=6, rows=6, per=9, cl=0.75, cn=7, e=0.07):
    """pineapple: egg lathe (base at c, height h) + diamond rows of eye studs + two-tier spiky crown"""
    prof = [(0.0, 0.0), (0.08 * h, 0.62 * r), (0.3 * h, 0.95 * r), (0.6 * h, r), (0.86 * h, 0.8 * r), (h, 0.42 * r)]
    lathe(x, k, c, prof, n=10)
    j = 0
    for i in range(rows):
        t = 0.1 * h + 0.8 * h * (i + 0.5) / rows; rr = _rad(prof, t) - 0.01
        for q in range(per):
            a = 2 * math.pi * (q + 0.5 * (i % 2)) / per; j += 1
            d = Vector((math.cos(a), 0.15, math.sin(a))).normalized()
            p = Vector((c[0] + rr * math.cos(a), c[1] + t, c[2] + rr * math.sin(a)))
            x.shard(glow if (glow and j % every == 0) else eye, tuple(p - d * 0.03), tuple(p + d * e * 1.4), e, n=4, tip=0.3)
    top = Vector((c[0], c[1] + h - 0.04, c[2]))
    for tier, (n_, L, sp, kk) in enumerate(((cn, cl, 0.55, crown), (cn - 2, cl * 1.25, 0.25, crown2 or crown))):
        for i in range(n_):
            a = 2 * math.pi * (i + 0.5 * tier) / n_
            d = Vector((math.cos(a) * sp, 1.0, math.sin(a) * sp)).normalized()
            x.blade(kk, tuple(top + Vector((math.cos(a), 0, math.sin(a))) * r * 0.2), tuple(top + d * L), r * 0.42, th=0.06,
                    up=(math.cos(a), 0.0, math.sin(a)) if sp > 0.3 else (-math.sin(a), 0.0, math.cos(a)), mid=0.3, base=0.8)


def bract_star(x, c, M, s, k=B3, k2=B4, glow=None):
    """guzmania bract star: pointed pink bracts + gold tips + small centre"""
    petal_ring(x, c, M, 6, 0.04 * s, 0.5 * s, 0.22 * s, kinds=(k,), th=0.05, cup=0.18 * s, rot=0.2, seg=2, tip=0.05, tipk=k2)
    f = x.sub(M, c); f.cyl(glow or k2, (0, 0.06 * s, 0), 0.07 * s, 0.16 * s, n=6)


def legs(x, R):                                   # POT: coral glazed pot + gold pineapple lattice
    prof = [(0.0, 0.95, B), (0.28, 1.1, B), (1.6, 1.24, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.26, rim_out=0.1, band=0.42, clumps=B3)
    for f in x.around(5, -84, 84):
        f.st(B2, (1.15, 0.65, -0.32), (1.27, 2.35, 0.32), 0.07, 0.05, up=(1, 0, 0))
        f.st(B2, (1.15, 0.65, 0.32), (1.275, 2.35, -0.32), 0.07, 0.05, up=(1, 0, 0))
        f.shard(B4, (1.2, 1.5, 0), (1.36, 1.5, 0), 0.07, n=4, tip=0.4)
    for (px, pz, yaw) in ((0.55, 0.5, 20), (0.85, -0.35, -50)):                       # little crown pups in the soil
        for i in range(4):
            a = D(yaw + 90 * i)
            x.blade(B3, (px, SOIL_Y, pz), (px + 0.22 * math.cos(a), SOIL_Y + 0.38, pz + 0.22 * math.sin(a)), 0.12, th=0.04,
                    up=(math.cos(a), 0, math.sin(a)), mid=0.3, base=0.8)


def torso(x, R):                                  # STEM: teal trunk with spiralling pink-based leaf sheaths
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B4)
    for i in range(9):
        a = D(137.5 * i); y = 2.75 + 0.32 * i; dx, dz = math.cos(a), math.sin(a)
        p0 = Vector((dx * 0.3, y, dz * 0.3)); p1 = Vector((dx * 0.78, y + 0.75, dz * 0.78))
        x.blade(B2 if i % 2 else B, tuple(p0), tuple(p1), 0.36, th=0.07, up=(dx, -0.3, dz), mid=0.35, base=0.8)
        x.blade(B3, tuple(p0 + Vector((dx, 0, dz)) * 0.04), tuple(p0.lerp(p1, 0.35) + Vector((dx, 0, dz)) * 0.04), 0.3, th=0.09,
                up=(dx, -0.3, dz), mid=0.5, base=0.9)
    for y in (4.1, 5.35): x.cyl(B4, (0, y, 0), 0.38, 0.08, n=8)


def head(x, R):                                   # BLOOM: giant pineapple on a pink bract star
    neck(x, R, B2)
    petal_ring(x, (0, 6.32, 0), None, 8, 0.25, 0.95, 0.38, kinds=(B2,), th=0.07, cup=0.18, rot=0.0, seg=3, tip=0.05)     # teal rosette
    petal_ring(x, (0, 6.42, 0), None, 8, 0.3, 0.85, 0.4, kinds=(B3,), th=0.07, cup=0.3, rot=D(22.5), seg=3, tip=0.05, tipk=B)  # pink bracts
    pine(x, (0, 6.42, 0), 0.76, 1.22, glow=GL if R.at(2) else None, cl=0.44, cn=8, per=11, e=0.08)
    if R.at(1): x.ring(GL, (0, 6.9, 0), 0.76, 0.82, 0.06, n=10)
    for sd in (1, -1):                                                        # guzmania bract spikes
        x.st(B2, (0.45 * sd, 6.55, -0.15), (1.3 * sd, 7.35, -0.2), 0.08, 0.08)
        bract_star(x, (1.38 * sd, 7.42, -0.2), Rz(D(-35 * sd)), 1.0, glow=GL if R.at(2) else None)
    if R.at(3):
        torus(x, GL, (0, 7.92, 0), 0.55, 0.05, n=14, m=4)                    # floating halo through the crown
        orbit(x, (0, 7.2, 0), 1.9, 12, M=Rx(D(12)), kinds=(GL, B, AC, B3), size=0.085, shard=True)
        orbit(x, (0, 7.7, 0), 1.25, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: arching strap leaves, pink midrib, serrated
    petiole(x, R, B, to=(0.7, 5.45, 0.05))
    for j, (yaw, L, W, k) in enumerate(((-22, 2.3, 0.5, B), (8, 2.4, 0.5, B3), (26, 1.8, 0.44, B))):
        f = vleaf(x, k, D(yaw), (0.7, 5.45 + 0.03 * j, 0.05), L, W, rise=0.55, droop=1.3, th=0.08, n=7, r0=0.0, rib=B2,
                  roll=D(45), ribw=0.04, tipk=B4)
        for i in range(1, 6):                                                 # serration spikes on the edge
            t = i / 7; y = 0.55 * t - 1.3 * t * t
            f.shard(B4, (L * t, y, W * 0.32), (L * t + 0.1, y + 0.03, W * 0.32 + 0.1), 0.03, n=4, tip=0.5)
        if R.at(2): f.b(GL, 0.25, L * 0.55, 0.55 * 0.2 - 1.3 * 0.04 + 0.06, 0.55 * 0.2 - 1.3 * 0.04 + 0.1, -0.02, 0.02)
    if R.at(3): motes(x, (2.0, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def shoulders(x, R):                              # FRUITS: hanging baby pineapples
    to = twig(x, R, B2, to=(1.3, 6.55, 0.0))
    x.tube(B2, [to, (1.9, 6.7, 0.05), (2.45, 6.6, 0.05)], 0.07, 0.05)
    for (p, r, h) in (((1.3, 6.55, 0.0), 0.3, 0.68), ((2.45, 6.6, 0.05), 0.24, 0.55)):
        b = hang(x, B2, p, 0.12, 0.05)
        pine(x, (b[0], b[1] - h - 0.42, b[2]), r, h, glow=GL if R.at(2) else None, every=5, rows=4, per=7, cl=0.35, cn=6, e=0.05)
    bract_star(x, (1.9, 6.62, 0.12), Rx(D(60)), 0.45)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: spiky bromeliad crown fan
    frond_mount(x, R, B)
    p0 = Vector((0, 4.5, -1.15))
    for i, a in enumerate((62, 71, 80, 90, 100, 109, 118)):
        L = 2.35 - abs(i - 3) * 0.2; d = Vector((math.cos(D(a)), math.sin(D(a)), -0.08)).normalized(); z = -0.06 * (i % 2)
        a0 = p0 + Vector((0, 0, z))
        x.blade(B if i % 2 == 0 else B2, tuple(a0), tuple(a0 + d * L), 0.42, th=0.08, up=(0, 0, 1), mid=0.3, base=0.75)
        x.blade(B3, tuple(a0 + Vector((0, 0, 0.03))), tuple(a0 + d * L * 0.35 + Vector((0, 0, 0.03))), 0.34, th=0.1, up=(0, 0, 1), mid=0.5, base=0.9)
        if R.at(2): x.st(GL, tuple(a0 + d * L * 0.38 + Vector((0, 0, 0.04))), tuple(a0 + d * L * 0.75 + Vector((0, 0, 0.04))), 0.04, 0.12, up=(0, 0, 1))
    pine(x, (0, 4.1, -1.25), 0.32, 0.7, rows=4, per=7, cl=0.3, cn=5, e=0.05, crown=B2, eye=B4, k=B4)
    if R.at(3): orbit(x, (0, 5.7, -1.45), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: stolons with pineapple pups + bract stars
    s = vine_root(x, R, B)
    for (pts, top) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.95, 6.9, -1.5)], True),
                       ([s, (1.3, 5.1, -1.3), (2.2, 4.55, -1.5), (2.9, 4.45, -1.6)], False)):
        c = crv(pts, 10); x.tube(B, [tuple(p) for p in c[::2]], 0.08, 0.05)
        e = c[-1]
        if top: pine(x, (e[0], e[1] + 0.02, e[2]), 0.22, 0.5, rows=3, per=7, cl=0.28, cn=5, e=0.045, glow=GL if R.at(2) else None, every=4)
        else: bract_star(x, (e[0], e[1], e[2]), Rx(D(70)), 0.9, glow=GL if R.at(2) else None)
        for t in (3, 6):
            vleaf(x, B, D(-30 if t == 3 else 20), tuple(c[t]), 0.6, 0.2, rise=0.25, droop=0.4, th=0.05, n=4, r0=0.0, roll=D(60), rib=B3, ribw=0.03)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: mini pineapple + spinning pineapple-slice ring
    seed_base(x, R, DK)
    pine(x, (0, -0.98, 0), 0.72, 1.75, glow=GL if R.at(1) else None, every=6, rows=6, per=10, cl=0.6, cn=7, e=0.08)
    for i in range(6):                                                        # Ring1 slices in the XY plane
        a = 2 * math.pi * i / 6 + 0.26; d = Vector((math.cos(a), math.sin(a), 0)); c = d * 1.18
        f = x.sub(Rx(D(90)), tuple(c))
        f.cyl('Ring1', (0, 0, 0), 0.22, 0.1, n=10)
        f.ring('Ring2', (0, 0, 0), 0.22, 0.27, 0.07, n=10)
        f.cyl('Ring2', (0, 0, 0), 0.06, 0.13, n=6)
    torus(x, 'Ring2', (0, 0, 0), 0.92, 0.04, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
