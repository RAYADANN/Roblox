# GEODE — Bricked components (rank 21, tier 3), Bricked core (Crystal pedestal with an amethyst cluster)
# Read: a rock golem cracked open — grey-brown boulder shell, cream agate banding at every break,
# glowing amethyst crystal clusters bursting out (crown cavity on the head, big outward clusters on the pads,
# open half-geode forearms, giant cracked geode egg on the back, crystal-shard wings). Tier 3 = lots of crystals + neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone
from w3flib import shard, rock

THEME = {
    'name': 'geode', 'core': 'crystal',
    'colors': {'Body': (0.47, 0.41, 0.39), 'Body2': (0.56, 0.24, 0.86), 'Body3': (0.86, 0.74, 1.00),
               'Body4': (0.93, 0.84, 0.66), 'Dark': (0.13, 0.11, 0.15), 'Ring1': (0.56, 0.24, 0.86), 'Ring2': (0.86, 0.74, 1.00)},
}
RK, AM, LI, AG = 'Body', 'Body2', 'Body3', 'Body4'


def cluster(g, c, d, s=1.0, n=5, seed=0, glow=False, tipk=LI):
    """amethyst cluster growing from c along d"""
    import random
    rnd = random.Random(seed)
    d = Vector(d).normalized(); _, s1, s2 = (None,) + tuple(_fr(d))
    for i in range(n):
        if i == 0: off, dd, L, r = Vector((0, 0, 0)), d, 0.95 * s, 0.17 * s
        else:
            a = 2 * math.pi * i / (n - 1) + rnd.uniform(-0.3, 0.3)
            off = (s1 * math.cos(a) + s2 * math.sin(a)) * 0.15 * s
            dd = (d + (s1 * math.cos(a) + s2 * math.sin(a)) * rnd.uniform(0.35, 0.65)).normalized()
            L, r = rnd.uniform(0.45, 0.70) * s, rnd.uniform(0.09, 0.13) * s
        k = G if (glow and i == 0) else (AM if i % 2 == 0 else tipk)
        shard(g, k, tuple(Vector(c) + off), tuple(dd), L, r, rot=rnd.uniform(0, 1))


def _fr(d):
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    return s1, s2


def crack(g, face, pl, pts, w=0.07, t=0.03, kind=AG):
    """zig-zag agate seam on a face"""
    for (u0, v0), (u1, v1) in zip(pts[:-1], pts[1:]):
        a = fp(face, pl, u0, v0, t * 0.5); b = fp(face, pl, u1, v1, t * 0.5)
        g.st(kind, a, b, w, t, up=fp(face, 0, 0, 0, 1))


def geocut(g, c, r, axis_z=1.0, n=10, glow=False, seed=0, depth=0.18):
    """open half-geode facing +Z (axis_z=1) or -Z: agate rim ring + inward crystal teeth"""
    cx, cy, cz = c
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        q = [(cx + rr * math.cos(a), cy + rr * math.sin(a)) for a in (a0, a1) for rr in (r * 0.78, r)]
        g.hull(AG, [(u, v, cz + axis_z * z) for (u, v) in q for z in (0, 0.06)])
        # inward crystal teeth
        am = (a0 + a1) / 2
        base_ = (cx + r * 0.80 * math.cos(am), cy + r * 0.80 * math.sin(am), cz + axis_z * 0.02)
        tipv = (-math.cos(am), -math.sin(am), axis_z * 0.9)
        shard(g, AM if i % 2 else LI, base_, tipv, r * 0.46, r * 0.13, rot=i)
    g.hull(G if glow else D, [(cx + r * 0.45 * math.cos(2 * math.pi * k / 8), cy + r * 0.45 * math.sin(2 * math.pi * k / 8), cz + axis_z * z)
                              for k in range(8) for z in (-depth, -depth + 0.04)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        rock(g, RK, (LX, 1.48, 0.0), (0.72, 0.50, 0.70), seed=11, n=20, jit=0.10)
        g.b(AG, LX - 0.62, LX + 0.62, 1.50, 1.58, -0.60, 0.60)                         # agate band
        cluster(g, (LX + 0.48, 1.50, 0.10), (1.0, 0.35, 0.25), s=0.70, n=4, seed=3, glow=R.at(2))
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 1.52, 1.56, t=0.03)

    def foot(g, R):                                                                # boulder foot + crystal toes
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.18, -0.96, 1.16)
        rock(g, RK, (LX, 0.48, 0.10), (0.70, 0.36, 1.02), seed=5, n=20, jit=0.10)
        g.b(AG, LX - 0.66, LX + 0.66, 0.18, 0.26, -0.94, 1.10)
        for k, dx in enumerate((-0.36, 0.0, 0.36)):
            shard(g, AM if k != 1 else LI, (LX + dx, 0.30, 0.86), (dx * 0.4, 0.25, 1.0), 0.48, 0.12, rot=k)
        g.neon(R.at(1), 'S', LX + 0.66, -0.70, 0.80, 0.22, 0.25, t=0.03)

    def knee(g, R):
        rock(g, RK, (LX, 2.00, 0.56), (0.42, 0.26, 0.24), seed=9)
        cluster(g, (LX, 2.04, 0.70), (0.0, 0.45, 1.0), s=0.55, n=4, seed=7, glow=R.at(2))

    def thigh(g, R):
        crack(g, 'S', LX + 0.58, [(-0.50, 2.70), (-0.10, 2.46), (0.12, 2.56), (0.50, 2.24)])
        crack(g, 'F', 0.52, [(LX - 0.50, 2.30), (LX - 0.10, 2.52), (LX + 0.20, 2.38), (LX + 0.52, 2.66)])
        if R.at(3):
            cluster(g, (LX + 0.60, 2.50, -0.20), (1.0, 0.5, -0.3), s=0.55, n=3, seed=21)
    leg(g, R, thigh=RK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RK, chest=RK, belly=RK, skip=('pecs',))
    # the whole chest is the cut geode: agate rim + crystal teeth around the core bay
    for i in range(14):
        a = 2 * math.pi * i / 14
        x, y = 1.04 * math.cos(a), 4.64 + 0.86 * math.sin(a)
        shard(g, AM if i % 2 else LI, (x, y, 0.70), (-math.cos(a) * 0.9, -math.sin(a) * 0.9, 0.55), 0.34, 0.09, rot=i)
    for i in range(14):
        a0, a1 = 2 * math.pi * i / 14, 2 * math.pi * (i + 1) / 14
        q = [(rx * math.cos(a), 4.64 + ry * math.sin(a)) for a in (a0, a1) for (rx, ry) in ((1.02, 0.84), (1.24, 1.04))]
        g.hull(AG, [(u, v, z) for (u, v) in q for z in (0.66, 0.78)])
    # rough boulder pecs (outer) + shoulder crystal sprouts
    for sx in (-1, 1):
        rock(g, RK, (sx * 1.22, 5.40, 0.30), (0.40, 0.36, 0.50), seed=30 + sx)
        cluster(g, (sx * 1.30, 5.66, -0.30), (sx * 0.5, 1.0, -0.3), s=0.60, n=4, seed=40 + sx, glow=R.at(2))
    rock(g, RK, (0.0, 3.30, 0.56), (0.70, 0.30, 0.26), seed=33)
    crack(g, 'F', 0.48, [(-0.80, 3.40), (-0.30, 3.70), (0.20, 3.50), (0.78, 3.86)])
    g.neon(R.at(3), 'F', 0.80, -0.40, 0.40, 3.10, 3.14, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # boulder skull, top sliced off -> open crown cavity full of crystals
    rock(g, RK, (0.0, 6.66, 0.02), (0.88, 0.62, 0.76), seed=50, n=26, jit=0.06)
    g.b(RK, -0.66, 0.66, 6.86, 7.18, -0.58, 0.54)
    g.b(AG, -0.74, 0.74, 7.16, 7.26, -0.64, 0.58)                                   # agate rim of the cut
    g.b(D, -0.60, 0.60, 7.20, 7.28, -0.50, 0.44)
    spec = ((0.0, -0.05, 0.96, 0.0, 0.22), (-0.40, 0.12, 0.70, -0.45, 0.16), (0.42, 0.10, 0.74, 0.45, 0.16),
            (-0.22, -0.34, 0.62, -0.25, 0.15), (0.24, -0.32, 0.60, 0.30, 0.15), (0.0, 0.32, 0.52, 0.0, 0.14),
            (-0.52, -0.30, 0.46, -0.7, 0.12), (0.54, -0.28, 0.44, 0.7, 0.12))
    for k, (x, z, h, dx, r) in enumerate(spec):
        kind = G if (k == 0 and R.at(2)) else (AM if k % 2 == 0 else LI)
        shard(g, kind, (x, 7.20, z), (dx, 1.0, z * 0.5), h, r, rot=k)
    for sx in (-1, 1):                                                              # crystals breaking out of the temples
        shard(g, LI, (sx * 0.74, 6.80, -0.10), (sx * 1.0, 0.5, -0.2), 0.46, 0.11, rot=sx)
    # cracked visor: dark slit + crystal eyes
    g.b(D, -0.66, 0.66, 6.62, 6.92, 0.52, 0.66)
    for sx in (-1, 1):
        g.hull('Eyes', [(sx * 0.34 + u, 6.77 + v, 0.66 + t) for (u, v) in ((-0.18, 0), (0, 0.10), (0.18, 0), (0, -0.10)) for t in (0, 0.06)])
    crack(g, 'F', 0.62, [(-0.40, 6.30), (-0.10, 6.48), (0.18, 6.34), (0.46, 6.56)])
    for sx in (-1, 1):                                                              # stone cheek plates
        g.b(RK, sx * 0.78 - 0.10, sx * 0.78 + 0.10, 6.30, 6.94, -0.40, 0.40)
        g.b(AG, sx * 0.88 - 0.03, sx * 0.88 + 0.03, 6.46, 6.78, -0.20, 0.20)


def arms(p, g, R):
    def fore(g, R):
        rock(g, RK, (2.09, 3.40, 0.0), (0.68, 0.60, 0.64), seed=61, n=18, jit=0.10)
        # outer side broken open: half geode facing +X
        cx = 2.74
        for i in range(10):
            a0, a1 = 2 * math.pi * i / 10, 2 * math.pi * (i + 1) / 10
            g.hull(AG, [(cx + t, 3.40 + rr * math.sin(a), rr * math.cos(a)) for a in (a0, a1) for rr in (0.36, 0.48) for t in (0, 0.06)])
            am = (a0 + a1) / 2
            shard(g, AM if i % 2 else LI, (cx + 0.02, 3.40 + 0.38 * math.sin(am), 0.38 * math.cos(am)),
                  (0.9, -math.sin(am), -math.cos(am)), 0.30, 0.07, rot=i)
        g.b(G if R.at(2) else D, cx - 0.02, cx + 0.02, 3.26, 3.54, -0.14, 0.14)
        cluster(g, (2.09, 3.70, 0.50), (0.2, 0.5, 1.0), s=0.50, n=3, seed=63)
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 2.96, 3.00, t=0.03)

    def fist(g, R):
        g.b(D, 1.42, 2.74, 2.36, 2.72, -0.60, 0.60)
        rock(g, RK, (2.08, 2.20, 0.10), (0.70, 0.40, 0.60), seed=70, n=16, jit=0.10)
        for i, x in enumerate((1.58, 1.92, 2.26, 2.58)):                           # crystal knuckle spikes
            shard(g, AM if i % 2 else LI, (x, 2.34, 0.56), (0, 0.15, 1.0), 0.34 if R.at(3) else 0.24, 0.08, rot=i)

    def upper(g, R):
        rock(g, RK, (1.98, 4.70, 0.0), (0.46, 0.40, 0.48), seed=72)
        g.b(AG, 1.56, 2.40, 4.84, 4.90, -0.44, 0.44)
    arm(g, R, upper=RK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RK, layers=1, skip=('front', 'crest', 'side'))
    rock(g, RK, (2.04, 6.10, 0.0), (0.90, 0.46, 0.80), seed=80, n=20, jit=0.10)
    g.b(AG, 1.24, 2.84, 6.30, 6.38, -0.70, 0.70)
    # big outward-leaning amethyst cluster (head has an upright crown — this one fans OUT)
    big = R.pick(0.9, 1.0, 1.1, 1.25)
    cluster(g, (2.24, 6.42, 0.0), (0.75, 1.0, 0.0), s=big, n=6, seed=81, glow=R.at(2))
    cluster(g, (1.70, 6.40, -0.36), (0.3, 1.0, -0.5), s=0.6, n=3, seed=82)
    if R.at(3):
        cluster(g, (2.70, 6.00, 0.40), (1.0, 0.3, 0.6), s=0.55, n=3, seed=83, glow=True)
    crack(g, 'F', 0.76, [(1.30, 5.80), (1.70, 6.08), (2.10, 5.90), (2.70, 6.20)])


def reactor(p, g, R):
    base.reactor(g, R, shell=RK)
    # giant cracked geode egg on the back, opening faces backwards
    rock(g, RK, (0.0, 4.70, -1.32), (0.96, 1.16, 0.44), seed=90, n=24, jit=0.08)
    geocut(g, (0.0, 4.70, -1.62), 0.76, axis_z=-1.0, n=12, glow=R.at(1), seed=91)
    for (x, y, sx) in ((0.80, 5.70, 1), (-0.84, 3.80, -1)):
        cluster(g, (x, y, -1.30), (sx * 0.8, 0.6, -0.15), s=0.55, n=3, seed=int(y * 10))


def wings(p, g, R):
    base.wing_root(g, R)
    rock(g, RK, (1.10, 5.70, -1.62), (0.34, 0.50, 0.26), seed=100)
    # fan of long amethyst shards
    specs = [((1.20, 6.10), (1.0, 0.78), 2.70, 0.22, AM), ((1.24, 5.70), (1.0, 0.20), 2.40, 0.20, LI),
             ((1.20, 5.40), (1.0, -0.30), 1.90, 0.17, AM)]
    if R.at(3):
        specs += [((1.10, 6.20), (0.45, 1.0), 1.70, 0.16, LI)]
    for i, ((x, y), (dx, dy), L, r, k) in enumerate(specs):
        d = Vector((dx, dy, -0.12)).normalized()
        shard(g, k, (x, y, -1.66), tuple(d), L, r, rot=i * 0.4)
        if R.at(2):
            a = Vector((x, y, -1.66)) + d * L * 0.15
            shard(g, G, tuple(a + Vector((0, 0, 0.0))), tuple(d), L * 0.72, r * 0.45, rot=i)
        g.b(AG, x - 0.12, x + 0.12, y - 0.12, y + 0.12, -1.80, -1.52)


def core(p, g, R):
    import corebase
    def heart(g, R):
        rock(g, RK, (0.0, -0.50, 0.0), (0.56, 0.26, 0.56), seed=110)
        g.b(AG, -0.50, 0.50, -0.30, -0.24, -0.50, 0.50)
        shard(g, G, (0.0, -0.30, 0.0), (0, 1, 0), 1.30, 0.26, rot=0.3)
        for k in range(5):
            a = 2 * math.pi * k / 5
            shard(g, AM if k % 2 else LI, (0.26 * math.cos(a), -0.30, 0.26 * math.sin(a)),
                  (math.cos(a) * 0.5, 1.0, math.sin(a) * 0.5), 0.70, 0.12, rot=k)
    corebase.crystal(g, R, body=RK, heart=heart, claws=False)
    g.ring('Ring1', 1.12, 0.07, 0.07, n=12)
    for k in range(6):
        a = k * math.pi / 3
        shard(g, 'Ring2', (1.12 * math.cos(a), 1.12 * math.sin(a), 0.0), (math.cos(a), math.sin(a), 0), 0.30, 0.08, rot=k)
