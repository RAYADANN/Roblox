# TACO - Meltdown components (rank 23, the top T3 tier), seed Meltdown (T3).
# Idea: TACO-SHELL LEAF PLANT WITH SALSA BUDS (plant first: a rosette plant whose folded golden leaves ARE taco shells,
# filled with lettuce frills, tomato dice and cheese shreds; the flowers are glowing salsa (tomato) buds). Pot =
# terracotta pot with a red / green / cheese zigzag fiesta band; stem = green chili-pepper stalk with gold bands and
# little chilies; bloom = five filled taco shells radiating over a ruffled lettuce calyx around a big glowing salsa bud
# (tomato lobes, lettuce star calyx, glow core), floating halo + two orbits + salsa sparks (Meltdown = most glow layers);
# leaves = folded taco-shell leaves with fillings; fruits = salsa tomato buds + hanging red chilies; frond = tortilla
# chip fan; vines = jalapeno vines with chilies and cheese blossoms. Seed = halved avocado with pit + spinning chip ring.
import math
from mathutils import Vector, Matrix
from pbase import *

SHELL, SALSA, LETTUCE, CHEESE = (1.0, 0.74, 0.28), (0.92, 0.16, 0.10), (0.55, 0.88, 0.22), (1.0, 0.55, 0.08)
TERRA, STEMG, AVO, FLESH, PIT = (0.82, 0.38, 0.20), (0.24, 0.56, 0.20), (0.22, 0.42, 0.14), (0.86, 0.93, 0.50), (0.52, 0.29, 0.12)
THEME = {
    'name': 'taco',
    'colors': {'Body': SHELL, 'Body2': SALSA, 'Body3': LETTUCE, 'Body4': CHEESE, 'Dark': (0.14, 0.07, 0.03),
               'Ring1': SHELL, 'Ring2': SALSA},
    'slot_colors': {
        'legs': {'Body': TERRA, 'Body2': SALSA, 'Body3': LETTUCE, 'Body4': CHEESE},
        'torso': {'Body': STEMG, 'Body2': SALSA, 'Body3': LETTUCE, 'Body4': SHELL},
        'shoulders': {'Body': STEMG, 'Body2': SALSA, 'Body3': LETTUCE, 'Body4': CHEESE},
        'wings': {'Body': STEMG, 'Body2': SALSA, 'Body3': LETTUCE, 'Body4': CHEESE},
        'core': {'Body': AVO, 'Body2': FLESH, 'Body3': PIT, 'Body4': SHELL},
    },
}


def shell(f, L, rr, k=B, th=0.07, seg=4, arc=5, fill=True, lettuce=B3, tomato=B2, cheese=B4, R=None, hy=1.0):
    """taco shell in frame f: length along +X (0..L), U-fold opening +Y (bottom at y 0), wall height rr*sin profile;
    hy = vertical stretch (standing tacos)"""
    if hy != 1.0: f = f.sub(Matrix.Diagonal((1.0, hy, 1.0)))
    def R0(t): return rr * (0.45 + 0.55 * math.sin(math.pi * (0.06 + 0.88 * t)))
    angs = [D(180 + 180 * j / arc) for j in range(arc + 1)]
    for i in range(seg):
        ta, tb = i / seg, (i + 1) / seg
        for a0, a1 in zip(angs[:-1], angs[1:]):
            pts = []
            for t in (ta, tb):
                r0 = R0(t); xx = L * t
                for a in (a0, a1):
                    for rr_ in (r0, r0 + th):
                        pts.append((xx, r0 + rr_ * math.sin(a), 0.62 * rr_ * math.cos(a)))
            f.hull(k, pts)
    if not fill: return
    for i in range(seg + 1):                                                 # lettuce frills along the opening
        t = 0.1 + 0.8 * i / seg; r0 = R0(t); xx = L * t
        f.blade(lettuce, (xx, r0 * 0.75, -r0 * 0.4 * (1 if i % 2 else -1)), (xx + 0.06, r0 * 1.22, r0 * 0.1 * (1 if i % 2 else -1)), r0 * 0.6, th=0.05, up=(0, 0.3, 1), mid=0.5)
    for i in range(3):                                                       # tomato dice + cheese shreds
        t = 0.25 + 0.25 * i; r0 = R0(t); xx = L * t
        f.bc(tomato, (xx, r0 * 0.92, 0.05 * (i % 2)), (0.08, 0.07, 0.08))
        f.st(cheese, (xx - 0.12, r0 * 1.05, 0.1), (xx + 0.12, r0 * 1.12, -0.08), 0.035, 0.035)


def tomato(x, c, r, k=B2, cal=B3, glow=None):
    lathe(x, k, (c[0], c[1], c[2]), [(y * r * 0.85, q * r) for (y, q) in SPHERE], n=10, lobes=5, dent=0.08)
    petal_ring(x, (c[0], c[1] + r * 0.82, c[2]), None, 5, 0.03, r * 0.55, r * 0.22, kinds=(cal,), th=0.04, cup=-0.05, rot=0.3, seg=2, tip=0.1)
    x.cyl(cal, (c[0], c[1] + r * 0.95, c[2]), r * 0.08, r * 0.3, n=5)
    if glow: puff(x, glow, (c[0], c[1], c[2] + r * 0.6), r * 0.42, ry=r * 0.38, n=6)


def chili(x, k, top, d, L, r, stemk=B3):
    d = Vector(d).normalized(); p = Vector(top)
    horn(x, k, [tuple(p), tuple(p + d * L * 0.5 + Vector((0.04, 0, 0.02))), tuple(p + d * L + Vector((0.1, 0.06, 0)))], r, 0.02, n=6, seg=5)
    x.cyl(stemk, tuple(p - d * 0.02), r * 0.7, 0.06, n=6)


def legs(x, R):                                   # POT: terracotta + fiesta zigzag band
    prof = [(0.0, 0.98, B), (0.3, 1.12, B), (1.5, 1.22, B), (2.56, 1.32, B)]
    pot(x, R, prof, rim=B4, soil=DK, n=12, rim_h=0.26, rim_out=0.1, band=0.42, clumps=B3)
    for (y, k) in ((1.35, B2), (1.62, B3), (1.89, B4)):
        r = 1.19 + 0.02 * (y - 1.35) / 0.27
        for f in x.around(7, -84, 84):
            f.st(k, (r, y - 0.09, -0.11), (r + 0.01, y + 0.09, 0.0), 0.08, 0.05, up=(1, 0, 0))
            f.st(k, (r + 0.01, y + 0.09, 0.0), (r, y - 0.09, 0.11), 0.08, 0.05, up=(1, 0, 0))
    for f in x.around(3, -55, 55): f.bc(B4, (1.36, 0.7, 0), (0.05, 0.12, 0.12))


def torso(x, R):                                  # STEM: green chili stalk + gold bands + little chilies
    pts = [(0, 2.5, 0), (0.04, 3.6, 0.02), (-0.04, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.3, kinds=(B, B), n=8, collar=B4)
    for y in (3.3, 4.5): x.ring(B4, (0, y, 0), 0.28, 0.42, 0.12, n=8)
    for (sd, y, k) in ((1, 3.85, B2), (-1, 4.95, B3)):
        x.st(B, (0.25 * sd, y, 0.1), (0.5 * sd, y + 0.12, 0.2), 0.06, 0.06)
        chili(x, k, (0.52 * sd, y + 0.1, 0.22), (0.25 * sd, -1, 0.15), 0.55, 0.11, stemk=B)


def head(x, R):                                   # BLOOM: filled taco-shell rosette + glowing salsa bud
    neck(x, R, B3)
    petal_ring(x, (0, 6.62, 0), None, 8, 0.2, 0.85, 0.42, kinds=(B3,), th=0.07, cup=0.28, rot=0.2, seg=3, tipk=B3)   # lettuce calyx
    for i in range(5):                                                       # ring of standing filled tacos
        a = 2 * math.pi * i / 5 + D(90); r = 0.86
        f = x.sub(Ry(-a + D(90)) @ Rx(D(-26)), (r * math.cos(a), 7.0, r * math.sin(a)))
        shell(f.sub(None, (-0.62, 0, 0)), 1.24, 0.5, R=R, hy=1.55)
    x.cyl(B3, (0, 7.2, 0), 0.26, 0.5, n=8)
    tomato(x, (0, 7.72, 0.05), 0.48, glow=GL if R.at(1) else None)
    if R.at(2): torus(x, GL, (0, 7.5, 0.0), 0.5, 0.05, n=14, m=4)        # glowing salsa ring around the bud
    if R.at(2):
        for i in range(5):                                                   # salsa sparks between the shells
            a = 2 * math.pi * i / 5 + D(126); p = Vector((1.15 * math.cos(a), 7.25, 1.15 * math.sin(a)))
            x.shard(GL, tuple(p), tuple(p + Vector((0, 0.35, 0))), 0.06, n=4, tip=0.5, btip=0.3)
    if R.at(3):
        torus(x, GL, (0, 8.06, 0), 0.5, 0.045, n=14, m=4)                    # floating halo crown
        orbit(x, (0, 7.4, 0), 1.92, 12, M=Rx(D(12)), kinds=(GL, B4, AC, B2), size=0.085, shard=True)
        orbit(x, (0, 7.85, 0), 1.2, 7, M=Rx(D(-10)), kinds=(AC, GL), size=0.06, shard=True)


def arms(x, R):                                   # LEAVES: folded taco-shell leaf with fillings
    petiole(x, R, B3, to=(0.65, 5.45, 0.1))
    vleaf(x, B3, D(-10), (0.65, 5.42, 0.1), 1.9, 0.5, rise=0.4, droop=1.2, th=0.07, n=7, r0=0.0, roll=D(50))   # lettuce blade
    f = x.sub(Rz(D(-14)) @ Rx(D(-18)), (0.7, 5.5, 0.12))
    shell(f, 1.3, 0.3, R=R)
    if R.at(2): x.st(GL, (0.8, 5.56, 0.3), (1.9, 5.3, 0.3), 0.04, 0.03)
    if R.at(3): motes(x, (2.0, 5.6, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.4, shard=True)


def shoulders(x, R):                              # FRUITS: salsa tomato buds + hanging red chili
    to = twig(x, R, B, to=(1.3, 6.55, 0.0))
    x.tube(B, [to, (1.9, 6.72, 0.05), (2.4, 6.55, 0.05)], 0.07, 0.05)
    b = hang(x, B, (1.3, 6.55, 0.0), 0.12, 0.04)
    tomato(x, (b[0], b[1] - 0.4, b[2]), 0.38, glow=GL if R.at(2) else None)
    chili(x, B2, (2.4, 6.5, 0.05), (0.1, -1, 0.1), 1.1, 0.16)
    if R.at(2): x.ball(GL, (2.47, 5.95, 0.2), 0.06, n=5)
    chili(x, B3, (1.9, 6.7, 0.1), (0.2, -1, 0.3), 0.6, 0.1)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: tortilla chip fan
    frond_mount(x, R, B3)
    c = Vector((0, 4.75, -1.2))
    x.tube(B3, [(0, 4.85, -0.95), tuple(c)], 0.1, 0.1)
    for i in range(7):
        a = D(38 + 104 * i / 6); L = 1.45 + 0.6 * math.sin(math.pi * i / 6)
        d = Vector((math.cos(a) * 0.5, math.sin(a), 0)).normalized(); s = Vector((-d.y, d.x, 0))
        z = -0.08 * (i % 2); w = 0.36 + 0.06 * (i % 2)
        p0 = c + d * 0.15; p1 = c + d * L
        x.hull(B, [tuple(q + Vector((0, 0, z + dz))) for q in (p0 - s * 0.06, p0 + s * 0.06, p1 - d * 0.35 - s * w, p1 - d * 0.35 + s * w, p1) for dz in (-0.04, 0.04)])
        for t in (0.5, 0.72): x.bc(B4 if t < 0.6 else DK, tuple(c + d * L * t + Vector((0, 0, z + 0.05))), (0.035, 0.035, 0.02))
        if R.at(2) and i % 2 == 0: x.st(GL, tuple(c + d * 0.3 + Vector((0, 0, z + 0.05))), tuple(c + d * L * 0.85 + Vector((0, 0, z + 0.05))), 0.035, 0.02, up=(0, 0, 1))
    tomato(x, tuple(c + Vector((0, 0.05, 0.12))), 0.26)
    if R.at(3): orbit(x, (0, 5.5, -1.55), 0.85, 6, M=Rx(D(90)), kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: jalapeno vines + chilies + cheese blossoms
    s = vine_root(x, R, B)
    for (pts, top) in (([s, (1.4, 6.3, -1.1), (2.3, 6.8, -1.35), (2.9, 7.0, -1.5)], True),
                       ([s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (2.9, 4.3, -1.6)], False)):
        x.tube(B, pts, 0.08, 0.05)
        c = crv(pts, 10); e = c[-1]
        for (i, k) in ((4, B3), (7, B2)): chili(x, k, tuple(c[i] + Vector((0, -0.05, 0))), (0.15, -1, 0.1), 0.55, 0.11, stemk=B)
        vleaf(x, B3, D(-40), tuple(c[5]), 0.55, 0.26, rise=0.2, droop=0.3, th=0.05, n=3, r0=0.0, roll=D(60))
        if top:
            petal_ring(x, tuple(e), Rx(D(60)), 5, 0.05, 0.3, 0.22, kinds=(B4,), th=0.045, cup=0.1, rot=0.3, seg=2)
            x.sub(Rx(D(60)), tuple(e)).ball(GL if R.at(2) else B2, (0, 0.04, 0), 0.08, n=5)
        else: chili(x, B2, tuple(e), (0.2, -1, 0), 0.75, 0.14, stemk=B)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: halved avocado + pit + spinning tortilla-chip ring
    seed_base(x, R, DK)
    puff(x, B, (0, 0.0, -0.08), 0.82, ry=1.05, n=12, M=Matrix.Diagonal((1.0, 1.0, 0.62)))
    puff(x, B2, (0, -0.02, 0.32), 0.7, ry=0.92, n=12, M=Matrix.Diagonal((1.0, 1.0, 0.3)))
    puff(x, B3, (0, -0.22, 0.5), 0.36, ry=0.38, n=10)
    if R.at(1): puff(x, GL, (0.1, -0.08, 0.82), 0.08, n=6)
    for i in range(6):                                                       # Ring1 tortilla chips in the XY plane
        a = 2 * math.pi * i / 6 + 0.25; d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0))
        p0 = d * 0.98; p1 = d * 1.42
        x.hull('Ring1', [tuple(q + Vector((0, 0, dz))) for q in (p0 - s * 0.2, p0 + s * 0.2, p1) for dz in (-0.04, 0.04)])
    torus(x, 'Ring2', (0, 0, 0), 0.95, 0.045, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
