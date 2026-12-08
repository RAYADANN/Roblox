# CARROT — Corrupted components (rank 22, tier 3), Corrupted core (Power Cell with a carrot battery heart)
# Read: bright orange carrot body with darker growth ridges, feathery green carrot-top leaves (head crown, wings),
# carrot drills on the forearms, carrots lying across the shoulders, tapered root shins in soil-clod boots,
# crate of carrots backpack. Tier 3: biggest silhouette (leaf crown + frond wings), layered, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, octax

THEME = {
    'name': 'carrot', 'core': 'cell',
    'colors': {'Body': (1.00, 0.53, 0.10), 'Body2': (0.33, 0.75, 0.20), 'Body3': (0.82, 0.31, 0.05),
               'Body4': (0.47, 0.30, 0.15), 'Dark': (0.14, 0.10, 0.06), 'Ring1': (0.33, 0.75, 0.20)},
}
OR, LF, RG, SOIL = 'Body', 'Body2', 'Body3', 'Body4'


def carrot(g, a, b, r0, ridges=4, glow=False, kind=OR):
    """carrot from its top a (radius r0) to the tip b, with darker growth ridges"""
    a, b = Vector(a), Vector(b)
    octax(g, kind, tuple(a), tuple(b), r0, r0 * 0.12)
    for i in range(ridges):
        t = 0.15 + 0.7 * i / max(1, ridges - 1)
        p = a.lerp(b, t); q = a.lerp(b, t + 0.05)
        r = r0 * (1 - t * 0.88) + 0.02
        octax(g, G if (glow and i % 2 == 0) else RG, tuple(p), tuple(q), r, r * 0.97)


def leaf(g, base_, tip, w=0.16, leaflets=3, glow=False):
    """carrot-top frond: stem + alternating leaflets"""
    a, b = Vector(base_), Vector(tip); d = b - a; L = d.length
    g.taper(LF, tuple(a), tuple(b), w * 0.60, w * 0.55, w * 0.35, w * 0.35)
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 1e-4: side = Vector((1, 0, 0))
    side.normalize()
    for i in range(leaflets):
        t = 0.35 + 0.6 * i / max(1, leaflets - 1)
        p = a + d * t; s = 1 if i % 2 == 0 else -1
        q = p + side * s * w * 3.0 + d.normalized() * w * 1.6
        g.taper(LF, tuple(p), tuple(q), w * 1.6, w * 0.6, w * 0.8, w * 0.4)
    g.taper(LF, tuple(b - d.normalized() * w * 1.4), tuple(b + d.normalized() * w * 0.6), w * 1.7, w * 0.6, w * 0.4, w * 0.3)
    if glow:
        g.taper(G, tuple(a + d * 0.1), tuple(a + d * 0.85), w * 0.18, w * 0.6, w * 0.12, w * 0.6)


def ridges_face(g, face, pl, u0, u1, vs, kind=RG):
    for v in vs:
        g.f(kind, face, pl, u0, u1, v - 0.03, v + 0.03, 0, 0.03, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # tapered carrot-root shin
        octcone(g, OR, LX, 0.0, 0.46, 0.66, 1.10, 1.86)
        for (y, r) in ((1.30, 0.53), (1.52, 0.59), (1.72, 0.64)):
            octcol(g, RG, LX, 0.0, r + 0.02, y, y + 0.05)
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 1.60, 1.63, t=0.03)
        g.neon(R.at(2), 'S', LX + 0.62, -0.30, 0.30, 1.60, 1.63, t=0.03)

    def foot(g, R):                                                                # soil-clod boot with sprouts
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.14, -0.94, 1.20)
        g.b(SOIL, LX - 0.68, LX + 0.68, 0.14, 0.54, -0.90, 1.16)
        g.b(SOIL, LX - 0.56, LX + 0.60, 0.54, 0.78, -0.76, 0.98)
        for (x, y, z, s) in ((LX - 0.50, 0.50, 1.10, 0.14), (LX + 0.40, 0.40, 1.16, 0.12), (LX + 0.66, 0.30, 0.30, 0.12),
                             (LX - 0.20, 0.74, 0.80, 0.12), (LX + 0.50, 0.70, -0.50, 0.12)):
            g.b(SOIL, x - s, x + s, y - s, y + s, z - s, z + s)
        for (x, z) in ((LX - 0.30, 0.80), (LX + 0.30, 0.60)):
            leaf(g, (x, 0.76, z), (x + 0.06, 1.06, z + 0.20), w=0.08, leaflets=2)
        g.b(A, LX - 0.30, LX + 0.30, 0.18, 0.40, 1.16, 1.22)
        g.neon(R.at(1), 'F', 1.22, LX - 0.24, LX + 0.24, 0.27, 0.31, t=0.02)

    def thigh(g, R):
        ridges_face(g, 'F', 0.60, LX - 0.46, LX + 0.46, (2.30, 2.62))
        ridges_face(g, 'S', LX + 0.58, -0.44, 0.44, (2.30, 2.62))

    def knee(g, R):
        carrot(g, (LX, 2.24, 0.50), (LX, 1.62, 0.70), 0.24, ridges=2)
        g.b(LF, LX - 0.20, LX + 0.20, 2.24, 2.34, 0.42, 0.62)
    leg(g, R, thigh=OR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=OR, chest=OR, belly=OR)
    g.b(SOIL, -1.06, 1.06, 2.98, 3.30, -0.66, 0.68)                                # soil belt
    g.b(LF, -0.24, 0.24, 3.02, 3.26, 0.68, 0.76)
    ridges_face(g, 'S', 1.48, -0.80, 0.60, (4.40, 4.80, 5.20))
    ridges_face(g, 'N', -1.48, -0.80, 0.60, (4.40, 4.80, 5.20))
    for x in (0.80, 1.30):
        g.b(RG, x - 0.06, x + 0.06, 4.12, 4.56, 0.62, 0.66, sym=True)
    g.b(LF, -0.96, 0.96, 5.96, 6.06, -0.66, 0.46)                                   # leafy collar
    for k in range(6):
        x = -0.80 + k * 0.32
        g.b(LF, x - 0.12, x + 0.12, 5.90 + (k % 2) * 0.06, 6.12, 0.46, 0.60)
    g.neon(R.at(3), 'F', 0.68, -0.90, 0.90, 3.12, 3.15, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # inverted carrot-top head: wide brow, tapering chin
    g.hull(OR, [(x * sx, y, z) for sx in (-1, 1) for (x, y) in ((0.46, 6.10), (0.80, 7.10), (0.70, 7.36))
                for z in (-0.62, 0.62)])
    for (y, w) in ((6.40, 0.58), (6.78, 0.72), (7.12, 0.80)):
        g.b(RG, -w, w, y - 0.03, y + 0.03, -0.64, 0.64)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.14, sx * 0.50))
        g.b(D, x0, x1, 6.84, 7.08, 0.60, 0.66)
        g.b('Eyes', x0 + 0.04, x1 - 0.04, 6.87, 7.05, 0.63, 0.69)
    g.b(D, -0.18, 0.18, 6.50, 6.56, 0.58, 0.64)
    g.b(D, -0.24, -0.18, 6.56, 6.62, 0.58, 0.64); g.b(D, 0.18, 0.24, 6.56, 6.62, 0.58, 0.64)
    g.b(OR, -0.40, 0.40, 7.36, 7.44, -0.40, 0.40)
    # leafy crown (fanes)
    for (tip, w) in (((0.0, 8.04, 0.0), 0.16), ((-0.66, 7.88, 0.10), 0.14), ((0.66, 7.88, 0.10), 0.14),
                     ((-0.32, 7.96, -0.40), 0.13), ((0.34, 7.94, -0.42), 0.13)):
        leaf(g, (tip[0] * 0.2, 7.42, tip[2] * 0.3), tip, w=w, leaflets=3, glow=R.at(3))
    g.vent('K', -0.62, -0.36, 0.36, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, OR, 2.09, 0.0, 0.64, 2.84, 3.96)
        for y in (3.10, 3.40, 3.70):
            octcol(g, RG, 2.09, 0.0, 0.66, y, y + 0.05)
        # carrot drill along the outer side, pointing forward
        g.b(D, 2.70, 2.86, 3.10, 3.70, -0.50, 0.10)
        carrot(g, (2.96, 3.42, -0.30), (2.96, 3.28, 1.40), 0.34, ridges=4, glow=R.at(2))
        for (dy, dz) in ((0.30, -0.40), (0.10, -0.50), (0.40, -0.30)):
            leaf(g, (2.96, 3.42, -0.40), (2.96 + dz * 0.2, 3.42 + dy + 0.2, -0.80 + dz * 0.4), w=0.10, leaflets=2)
        g.neon(R.at(1), 'F', 0.64, 1.70, 2.48, 3.54, 3.57, t=0.03)

    def upper(g, R):
        ridges_face(g, 'S', 2.36, -0.36, 0.36, (4.50, 4.90))

    def fist(g, R):
        block_fist(g, R, shell=OR, knuckle=RG)
    arm(g, R, upper=OR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=OR, layers=2, skip=('crest', 'front'))
    ridges_face(g, 'F', 0.76, 1.24, 2.82, (5.96, 6.26))
    # big carrot lying across the pad, pointing outwards
    carrot(g, (1.40, 7.02, 0.0), (3.50, 6.80, 0.0), 0.40, ridges=4, glow=R.at(2))
    for (t, w) in (((1.00, 7.58, 0.20), 0.12), ((1.30, 7.58, -0.20), 0.12), ((1.10, 7.56, 0.0), 0.13)):
        leaf(g, (1.34, 7.10, 0.0), t, w=w, leaflets=2, glow=R.at(3))


def reactor(p, g, R):
    base.reactor(g, R, shell=OR)
    cz = -1.36
    g.b(SOIL, -0.92, 0.92, 4.40, 5.50, cz - 0.42, cz + 0.36)                       # crate
    for y in (4.56, 4.96, 5.36):
        g.b(D, -0.94, 0.94, y, y + 0.06, cz - 0.44, cz - 0.40)
    for x in (-0.86, 0.86):
        g.b(D, x - 0.06, x + 0.06, 4.40, 5.50, cz - 0.46, cz - 0.40)
    g.b(D, -0.84, 0.84, 5.46, 5.52, cz - 0.36, cz + 0.30)
    for (x, h) in ((-0.50, 0.0), (0.0, 0.14), (0.50, 0.04)):                       # carrots, tops up
        octcol(g, OR, x, cz, 0.22, 5.50, 5.80 + h)
        octcol(g, RG, x, cz, 0.24, 5.66 + h, 5.70 + h)
        leaf(g, (x, 5.80 + h, cz), (x - 0.20, 6.60 + h * 0.5, cz - 0.20), w=0.10, leaflets=2)
        leaf(g, (x, 5.80 + h, cz), (x + 0.20, 6.70, cz + 0.10), w=0.10, leaflets=2, glow=R.at(3) and x == 0.0)
    g.neon(R.at(2), 'K', cz - 0.42, -0.70, 0.70, 4.80, 4.84)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(OR, 0.90, 1.40, 5.30, 6.10, -1.86, -1.56)
    for k in range(3):
        g.b(RG, 0.88, 1.42, 5.44 + k * 0.22, 5.48 + k * 0.22, -1.88, -1.54)
    z = -1.72
    for (tip, w, n) in (((1.60, 7.70, z - 0.10), 0.22, 5), ((2.70, 7.24, z), 0.22, 5), ((3.30, 6.00, z + 0.06), 0.20, 4),
                        ((3.00, 4.80, z), 0.18, 3)):
        leaf(g, (1.20, 5.80, z), tip, w=w, leaflets=n, glow=R.at(3))


def core(p, g, R):
    import corebase
    def heart(g, R):
        carrot(g, (0.0, 0.40, 0.34), (0.0, -0.82, 0.34), 0.30, ridges=3, glow=True)
        for t in ((-0.26, 0.70, 0.30), (0.0, 0.76, 0.34), (0.26, 0.70, 0.36)):
            leaf(g, (0.0, 0.42, 0.34), t, w=0.08, leaflets=2)
    corebase.cell(g, R, body=OR, heart=heart, skip=('terminals',))
    g.ring('Ring1', 1.16, 0.07, 0.07, n=12, nodes=0.07)
