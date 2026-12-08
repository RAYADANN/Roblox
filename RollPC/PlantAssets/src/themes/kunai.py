# KUNAI - Blackout components (rank 25, T3 = top "wow"), seed Blackout (T3).
# Idea: blade-leaf ninja iris. Pot = black lacquer octagon pot with red hilt-wrap and kunai stuck in the soil,
# stem = wrapped kunai-grip iris stalk sheathed in sword leaves, bloom = iris whose standards are kunai blades and whose
# falls carry white neon veins, leaves = sword leaves with steel edges, fruits = hanging kunai buds on red cords,
# frond = folding war-fan (tessen) of blades, vines = streaming red headband ribbons with blades. Seed = kunai seed with
# a spinning shuriken ring (Ring1) and a ring pommel (Ring2).
import math
from mathutils import Vector
from pbase import *

INDIGO, STEEL, LEAF, RED, INK = (0.30, 0.12, 0.62), (0.68, 0.72, 0.82), (0.10, 0.40, 0.27), (0.82, 0.08, 0.14), (0.07, 0.07, 0.10)
LILAC = (0.66, 0.48, 0.98)
THEME = {
    'name': 'kunai',
    'colors': {'Body': INDIGO, 'Body2': STEEL, 'Body3': LILAC, 'Body4': RED, 'Dark': INK,
               'Ring1': STEEL, 'Ring2': RED},
    'slot_colors': {
        'legs': {'Body': (0.17, 0.12, 0.24), 'Body2': RED, 'Body3': STEEL, 'Body4': INDIGO},
        'torso': {'Body': LEAF, 'Body2': RED, 'Body3': STEEL, 'Body4': INDIGO},
        'arms': {'Body': LEAF, 'Body2': STEEL, 'Body3': (0.18, 0.56, 0.36), 'Body4': RED},
        'reactor': {'Body': LEAF, 'Body2': STEEL, 'Body3': INDIGO, 'Body4': RED},
        'wings': {'Body': RED, 'Body2': STEEL, 'Body3': (0.55, 0.04, 0.08), 'Body4': INDIGO},
    },
}


def kunai(x, R, base, tip, w, blade=B2, grip=DK, wrap=B4, ring=B2, up=(0, 0, 1), fuller=True):
    """kunai from the ring pommel at 'base' to the blade point at 'tip' (w = blade width, face normal = up)"""
    a = Vector(base); b = Vector(tip); L = (b - a).length; d = (b - a).normalized()
    n = Vector(up).normalized(); side = d.cross(n).normalized(); n = side.cross(d).normalized()
    rr = 0.09 * L; c = a + d * rr                                              # ring pommel
    for i in range(8):
        t0 = 2 * math.pi * i / 8; t1 = 2 * math.pi * (i + 1) / 8
        p0 = c + (d * math.cos(t0) + side * math.sin(t0)) * rr; p1 = c + (d * math.cos(t1) + side * math.sin(t1)) * rr
        x.st(ring, tuple(p0), tuple(p1), 0.045 * L, 0.05 * L, up=tuple(n))
    g0 = a + d * 2 * rr; g1 = a + d * 0.42 * L
    x.st(grip, tuple(g0), tuple(g1), w * 0.34, w * 0.3, up=tuple(n))
    for i in range(4):                                                         # hilt wrap
        p = g0.lerp(g1, (i + 0.5) / 4)
        x.st(wrap, tuple(p - d * 0.03 * L), tuple(p + d * 0.03 * L), w * 0.42, w * 0.38, up=tuple(n + side * (0.6 if i % 2 else -0.6)))
    x.st(blade, tuple(g1), tuple(g1 + d * 0.04 * L), w * 0.56, w * 0.36, up=tuple(n))
    x.blade(blade, tuple(g1 + d * 0.03 * L), tuple(b), w, th=w * 0.2, up=tuple(n), mid=0.3, base=0.5)
    if fuller and R.at(1):
        x.blade(GL, tuple(g1 + d * 0.1 * L), tuple(g1 + d * 0.42 * L), w * 0.22, th=w * 0.26, up=tuple(n), mid=0.5, base=0.6)


def swordleaf(x, R, a, b, w, k=B, edge=B2, up=(0, 0, 1), vein=True):
    """iris sword leaf (flat blade) with a steel edge strip and (T2+) neon midrib"""
    x.blade(k, a, b, w, th=0.1, up=up, mid=0.4, base=0.6)
    A = Vector(a); Bv = Vector(b); d = (Bv - A).normalized(); n = Vector(up).normalized(); side = d.cross(n).normalized()
    e0 = A + side * w * 0.42 + d * 0.15; e1 = A.lerp(Bv, 0.72) + side * w * 0.36
    x.st(edge, tuple(e0), tuple(e1), 0.07, 0.12, up=up)
    if vein and R.at(2): x.st(GL, tuple(A.lerp(Bv, 0.08)), tuple(A.lerp(Bv, 0.75)), 0.045, 0.13, up=up)


def legs(x, R):                                   # POT: black lacquer octagon, hilt wrap, kunai in the soil
    prof = [(0.0, 1.0, B), (0.22, 1.08, B), (0.4, 1.0, B), (1.8, 1.22, B), (2.5, 1.34, B)]
    x.hcyl(B4, 0.22, 0.4, 1.06, 1.06, 8)                                           # red foot band
    pot(x, R, prof, rim=B3, soil=DK, n=8, rim_h=0.22, rim_out=0.12, band=0.72, clumps=B4)
    for i, f in enumerate(x.around(4, -90 + 22.5, 90 - 22.5)):                      # criss-cross wrap per facet
        for j in range(3):
            y = 1.05 + 0.42 * j
            f.st(B2, (1.13 + 0.06 * j, y - 0.18, -0.36), (1.15 + 0.06 * j, y + 0.18, 0.36), 0.12, 0.08, up=(1, 0, 0))
            f.st(B2, (1.13 + 0.06 * j, y - 0.18, 0.36), (1.15 + 0.06 * j, y + 0.18, -0.36), 0.12, 0.08, up=(1, 0, 0))
        if i in (1, 2):
            f.sub(Ry(D(90))).shuriken(B3, (0, 2.3, 1.3), 0.2, th=0.06, M=None)
    for (px, pz, yaw, tilt) in ((0.6, 0.55, 20, -18), (0.95, -0.2, -40, -12), (0.35, -0.75, 60, -22)):   # kunai stuck in soil
        top = Vector((px + math.sin(D(tilt)) * 0.9 * math.cos(D(yaw)), SOIL_Y + 0.95, pz + math.sin(D(tilt)) * 0.9 * math.sin(D(yaw))))
        kunai(x, R, tuple(top), (px, SOIL_Y - 0.3, pz), 0.26, up=(math.cos(D(yaw)), 0, math.sin(D(yaw))))


def torso(x, R):                                  # STEM: iris stalk with grip wraps, sheathed by sword leaves
    pts = [(0, 2.5, 0), (0.02, 3.6, 0), (-0.02, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B), n=8, collar=B3, veins=True)
    for (y0, y1) in ((4.75, 5.55),):                                                # red diamond grip wrap
        for i in range(4):
            y = y0 + (y1 - y0) * (i + 0.5) / 4
            x.sub(Ry(D(45 if i % 2 else 0))).b(B2, -0.39, 0.39, y - 0.05, y + 0.05, -0.39, 0.39)
        x.cyl(B3, (0, y0 - 0.06, 0), 0.46, 0.1, n=8); x.cyl(B3, (0, y1 + 0.06, 0), 0.46, 0.1, n=8)
    for i in range(5):                                                             # sword-leaf sheath
        a = D(90 + 72 * i + 18); dx, dz = math.cos(a), math.sin(a)
        swordleaf(x, R, (dx * 0.25, 2.62, dz * 0.25), (dx * 0.85, 4.2 + 0.25 * (i % 2), dz * 0.85), 0.42,
                  up=(dz, 0, -dx), vein=False)
    x.cyl(DK, (0, 3.45, 0), 0.4, 0.12, n=8)


def head(x, R):                                   # BLOOM: kunai-blade iris
    neck(x, R, B4)
    x.cyl(DK, (0, 6.36, 0), 0.38, 0.24, n=8)
    x.cyl(B4, (0, 6.52, 0), 0.34, 0.1, n=8)
    for i in range(3):                                                             # standards = kunai-tipped petals
        a = D(90 + 120 * i); dx, dz = math.cos(a), math.sin(a); up = (dx, 0.35, dz)
        base = Vector((dx * 0.1, 6.5, dz * 0.1)); tip = Vector((dx * 1.2, 8.18, dz * 1.2))
        x.blade(B, tuple(base), tuple(base.lerp(tip, 0.78)), 1.2, th=0.16, up=up, mid=0.55, base=0.35)
        x.blade(B2, tuple(base.lerp(tip, 0.6)), tuple(tip), 0.62, th=0.12, up=up, mid=0.15, base=0.9)
        x.st(GL, tuple(base.lerp(tip, 0.15)), tuple(base.lerp(tip, 0.6)), 0.07, 0.2, up=up)
        x.blade(B3, tuple(base + Vector((0, 0.1, 0))), tuple(base.lerp(tip, 0.45)), 0.42, th=0.22, up=up, mid=0.5)
    for i in range(3):                                                             # falls with neon veins + beard
        a = 30 + 120 * i
        f = vleaf(x, B, D(a), (0, 6.62, 0), 1.25, 1.05, rise=0.35, droop=0.95, th=0.14, n=7, r0=0.1, rib=GL,
                  tipk=B3, pitch=D(8), ribw=0.055)
        f.b(B3, 0.15, 0.75, 0.1, 0.24, -0.1, 0.1)
        f.b(B2, 1.05, 1.4, -0.75, -0.55, -0.1, 0.1)
    x.ball(GL, (0, 6.85, 0), 0.22, n=6)                                            # glowing heart
    if R.at(3):                                                                    # orbiting mini blades + motes
        for i in range(6):
            a = D(60 * i + 15); r = 1.7; y = 7.55 + 0.2 * (i % 2)
            p = Vector((r * math.cos(a), y, r * math.sin(a))); tt = Vector((-math.sin(a), 0.25, math.cos(a))) * 0.4
            x.blade(AC if i % 2 else GL, tuple(p - tt), tuple(p + tt), 0.16, th=0.05, up=(math.cos(a), 0.2, math.sin(a)), mid=0.35)
        motes(x, (0, 7.5, 0), 1.35, 8, (GL, AC), seed=5, size=0.05, yr=0.5)


def arms(x, R):                                   # LEAVES: sword leaves with steel edges
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    x.cyl(B4, (0.95, 5.55, 0.05), 0.16, 0.24, n=6)                                  # red cord tie
    swordleaf(x, R, (0.95, 5.55, 0.05), (3.05, 5.75, 0.4), 0.62, up=(-0.1, 0.6, 0.8))
    swordleaf(x, R, (0.95, 5.5, 0.05), (2.75, 3.9, 0.45), 0.66, k=B3, up=(0.4, 0.55, 0.75))
    swordleaf(x, R, (0.9, 5.45, 0.0), (2.2, 2.4, 0.1), 0.56, up=(0.75, 0.25, 0.6))
    x.st(B4, (0.95, 5.45, 0.12), (1.05, 4.9, 0.22), 0.06, 0.06)                     # tassel
    x.cyl(B4, (1.05, 4.75, 0.22), 0.09, 0.3, n=6, r2=0.14)
    if R.at(3): x.shard(GL, (2.95, 6.4, 0.38), (3.0, 6.6, 0.4), 0.05, n=4, tip=0.5, btip=0.5)


def shoulders(x, R):                              # FRUITS: hanging kunai buds on red cords
    to = twig(x, R, DK, to=(1.45, 6.6, 0.05), r0=0.08, r1=0.06)
    x.tube(DK, [to, (1.95, 6.72, 0.1), (2.45, 6.6, 0.15)], 0.06, 0.05)
    for (top, L, w, s) in (((1.45, 6.6, 0.05), 1.75, 0.5, 0.0), ((2.45, 6.6, 0.15), 1.3, 0.38, 0.3)):
        b = hang(x, B4, top, 0.12, w=0.05)
        kunai(x, R, b, (b[0] + s * 0.2, b[1] - L, b[2]), w, blade=B, grip=DK, wrap=B4, ring=B2, up=(0.3, 0, 1))
        x.blade(B2, (b[0] + s * 0.2, b[1] - L * 0.55, b[2] + 0.02), (b[0] + s * 0.2, b[1] - L, b[2] + 0.02), w * 0.5,
                th=w * 0.26, up=(0.3, 0, 1), mid=0.2)                                  # steel tip
    x.bc(B4, (1.95, 6.82, 0.1), (0.1, 0.1, 0.1))
    if R.at(3): motes(x, (1.9, 5.6, 0.1), 0.7, 5, (GL, AC), seed=8, size=0.045, yr=0.6)


def reactor(x, R):                                # FROND: tessen war-fan of blades
    b = frond_mount(x, R, B3)
    base = (0.0, 4.35, -1.12)
    x.b(B4, -0.22, 0.22, 4.15, 4.55, -1.3, -0.95)
    for i, a in enumerate((64, 77, 90, 103, 116)):
        L = 2.55 if i == 2 else (2.35 if i in (1, 3) else 2.05)
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); z = -1.12 - 0.07 * (i % 2)
        p0 = Vector((0, 4.35, z)); p1 = p0 + d * L
        x.blade(B if i % 2 == 0 else B3, tuple(p0 + d * 0.15), tuple(p1), 0.46, th=0.1, up=(0, 0, -1), mid=0.55, base=0.4)
        x.blade(B2, tuple(p0 + d * (L * 0.62)), tuple(p1 + d * 0.06), 0.34, th=0.14, up=(0, 0, -1), mid=0.2, base=0.9)
        if R.at(2): x.st(GL, tuple(p0 + d * 0.35), tuple(p0 + d * L * 0.6), 0.05, 0.14, up=(0, 0, -1))
    for t in (0.35, 0.55):                                                         # red cords across the fan
        pts = [tuple(Vector((0, 4.35, -1.22)) + Vector((math.cos(D(a)), math.sin(D(a)), 0)) * (2.1 * t)) for a in (64, 90, 116)]
        x.tube(B4, [(pts[0][0], pts[0][1], -1.24), (pts[1][0], pts[1][1], -1.26), (pts[2][0], pts[2][1], -1.24)], 0.04, 0.04)
    x.shuriken(B2, (0, 4.35, -1.32), 0.3, th=0.08, hole=GL if R.at(1) else DK)


def wings(x, R):                                  # VINES: streaming red headband ribbons ending in blades
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.3, 6.05, -1.35), (1.95, 6.45, -1.7), (2.5, 6.3, -1.95), (2.95, 6.75, -2.05)],
                             [s, (1.25, 5.4, -1.45), (1.85, 5.0, -1.8), (2.4, 5.15, -2.0), (2.85, 4.65, -2.1)])):
        c = crv(pts, 14)
        for i in range(14):
            a, b = c[i], c[i + 1]; tw = math.sin(i * 0.5 + j) * 0.5
            x.st(B if i % 3 else B3, tuple(a), tuple(b + (b - a) * 0.15), 0.44 - 0.014 * i, 0.07, up=(0, math.cos(tw), math.sin(tw)))
            if R.at(1) and i % 2 == 0 and i < 12: x.st(GL, tuple(a.lerp(b, 0.3)), tuple(a.lerp(b, 0.8)), 0.06, 0.1, up=(0, math.cos(tw), math.sin(tw)))
        e = c[-1]; d = (c[-1] - c[-3]).normalized()
        x.blade(B2, tuple(e - d * 0.05), tuple(e + d * 0.6), 0.4, th=0.08, up=(0, 1, 0), mid=0.3)
    if R.at(3):
        x.shuriken(AC, (2.55, 6.1, -1.85), 0.3, th=0.07, M=Ry(D(10)), hole=GL)
        x.shuriken(GL, (3.05, 5.6, -1.95), 0.18, th=0.06, M=Ry(D(-15)))


def core(x, R):                                   # SEED: kunai seed + spinning shuriken ring + ring pommel
    x.cyl(DK, (0, -0.32, 0), 0.26, 1.15, n=8)                                       # grip husk
    x.ball(B, (0, -0.32, 0), (0.24, 0.5, 0.3), n=8)
    for i in range(5):                                                             # diamond hilt wrap
        y = -0.78 + 0.22 * i
        x.sub(Ry(D(45 if i % 2 else 0))).b(B4, -0.24, 0.24, y - 0.06, y + 0.06, -0.24, 0.24)
    x.cyl(B2, (0, 0.38, 0), 0.5, 0.1, n=8)                                          # guard
    x.blade(B2, (0, 0.4, 0), (0, 1.62, 0), 0.82, th=0.22, up=(0, 0, 1), mid=0.3, base=0.55)
    x.blade(B, (0, 0.45, 0), (0, 1.3, 0), 0.5, th=0.28, up=(0, 0, 1), mid=0.3, base=0.6)
    x.blade(GL, (0, 0.5, 0), (0, 1.15, 0), 0.18, th=0.34, up=(0, 0, 1), mid=0.4, base=0.7)
    for i in range(8):                                                             # ring pommel (Ring2, XY plane)
        t0 = 2 * math.pi * i / 8; t1 = 2 * math.pi * (i + 1) / 8
        x.st('Ring2', (0.28 * math.cos(t0), -1.12 + 0.28 * math.sin(t0), 0), (0.28 * math.cos(t1), -1.12 + 0.28 * math.sin(t1), 0), 0.09, 0.1, up=(0, 0, 1))
    for i in range(24):                                                            # orbit ring (Ring1, XY plane)
        t0 = 2 * math.pi * i / 24; t1 = 2 * math.pi * (i + 1) / 24; r = 1.22
        x.st('Ring1', (r * math.cos(t0), r * math.sin(t0), 0), (r * math.cos(t1), r * math.sin(t1), 0), 0.06, 0.06, up=(0, 0, 1))
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.5
        x.shuriken('Ring1', (1.22 * math.cos(a), 1.22 * math.sin(a), 0), 0.26, th=0.06)
    if R.at(3): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=2, size=0.05, yr=1.0)
