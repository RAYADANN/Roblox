# BERRY — Corrupted components (rank 22, tier 3), Corrupted core (Crystal = strawberry held by a leafy calyx "calice")
# Read: strawberry-red armour dotted with yellow seeds, green star-shaped leaf calyxes + stems on every top,
# pale flesh cut faces, white blossoms, big serrated strawberry-leaf wings. Tier 3: leaf crown crest, full
# leaf wing span, layered calyx armour, lots of neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'berry', 'core': 'crystal',
    'colors': {'Body': (0.90, 0.10, 0.18), 'Body2': (0.30, 0.74, 0.22), 'Body3': (1.00, 0.86, 0.30),
               'Body4': (1.00, 0.82, 0.84), 'Dark': (0.16, 0.06, 0.08), 'Ring1': (0.30, 0.74, 0.22),
               'Ring2': (1.00, 0.82, 0.84)},
}
RED, LEAF, SEED, FLESH = 'Body', 'Body2', 'Body3', 'Body4'


def seeds(g, face, pl, u0, u1, v0, v1, nu, nv, sym=False):
    """staggered yellow seed grid on a face"""
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for j in range(nv):
        for i in range(nu):
            u = u0 + du * (i + 0.5 + (0.5 if j % 2 else 0.0))
            if u > u1 - du * 0.3: continue
            v = v0 + dv * (j + 0.5)
            g.f(SEED, face, pl, u - 0.035, u + 0.035, v - 0.05, v + 0.05, 0, 0.03, sym=sym, flat=True)


def calyx(g, c, r, n=5, droop=0.18, t=0.07, stem=0.22, rot=0.0):
    """green star calyx lying on a top surface at c (x, y, z): n pointed leaves + stem"""
    x, y, z = c
    for k in range(n):
        a = rot + 2 * math.pi * k / n
        tip = (x + r * math.cos(a), y - droop, z + r * math.sin(a))
        s = 0.36 * r
        b1 = (x + s * math.cos(a + 0.7), y, z + s * math.sin(a + 0.7))
        b2 = (x + s * math.cos(a - 0.7), y, z + s * math.sin(a - 0.7))
        g.hull(LEAF, [(px, py + dy, pz) for (px, py, pz) in (tip, b1, b2, (x, y, z)) for dy in (0, t)], flat=True)
    if stem:
        g.b(LEAF, x - 0.06, x + 0.06, y, y + stem, z - 0.06, z + 0.06)


def leaf(g, a, b, w, z, serr=4, kind=LEAF, vein=True, glow=False):
    """serrated strawberry leaf on the XY plane from base a to tip b, width w, at depth z"""
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; dn = d.normalized()
    side = Vector((-dn.y, dn.x, 0))
    prof = [0.0] + [math.sin(math.pi * (i + 0.5) / serr) for i in range(serr)] + [0.0]
    pts = [a + d * (i / (len(prof) - 1)) for i in range(len(prof))]
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        w0, w1 = prof[i] * w / 2, prof[i + 1] * w / 2
        tooth = p1 - d * 0.04 + side * 0.0
        quad = [p0 - side * w0, p0 + side * w0, p1 + side * w1 * 0.86, p1 - side * w1 * 0.86,
                (p0 + p1) / 2 + side * (max(w0, w1) * 1.10), (p0 + p1) / 2 - side * (max(w0, w1) * 1.10)]
        g.hull(kind, [(q.x, q.y, z + dz) for q in quad for dz in (-0.04, 0.04)], flat=True)
    if vein:
        g.taper(G if glow else D, tuple(a + Vector((0, 0, 0.05))), tuple(b - d * 0.12 + Vector((0, 0, 0.05))), 0.05, 0.03, 0.03, 0.03)


def blossom(g, c, r, face_z):
    x, y, z = c
    for (dx, dy) in ((0, 1), (0.95, 0.31), (0.59, -0.81), (-0.59, -0.81), (-0.95, 0.31)):
        px, py = x + dx * r * 0.62, y + dy * r * 0.62
        g.b(FLESH, px - r * 0.40, px + r * 0.40, py - r * 0.40, py + r * 0.40, z, z + 0.05)
    g.b(SEED, x - r * 0.30, x + r * 0.30, y - r * 0.30, y + r * 0.30, z + 0.04, z + 0.09)


def legs(p, g, R):
    def foot(g, R):
        # leaf sole + strawberry toe cap
        g.b(LEAF, LX - 0.72, LX + 0.72, 0.18, 0.30, -0.90, 1.30)
        g.b(RED, LX - 0.62, LX + 0.62, 0.30, 0.78, -0.86, 1.06)
        g.vcone(RED, (LX, 0, 1.06), 0.44, 0.20, 0.30, 0.72, n=3, zs=0.6)
        seeds(g, 'F', 1.06, LX - 0.56, LX + 0.56, 0.36, 0.72, 4, 2)
        for k in (-1, 1):
            g.spike(LEAF, (LX + k * 0.50, 0.26, 1.10), (LX + k * 0.80, 0.22, 1.50), 0.26, 0.06, up=(0, 1, 0))
    base.legs(g, R, shell=RED, plate=RED, foot=foot, skip=('shinplate', 'kneecap'))
    # shin = strawberry greave dotted with seeds, calyx cuff at the knee
    g.b(RED, LX - 0.62, LX + 0.62, 1.12, 1.86, 0.56, 0.74)
    seeds(g, 'F', 0.74, LX - 0.54, LX + 0.54, 1.16, 1.82, 4, 4)
    seeds(g, 'S', LX + 0.62, -0.50, 0.50, 1.14, 1.82, 3, 3)
    calyx(g, (LX, 1.94, 0.30), 0.80, n=6, droop=0.30, stem=0)
    g.b(FLESH, LX - 0.36, LX + 0.36, 1.92, 2.24, 0.60, 0.84)                           # sliced knee cap
    g.b(RED, LX - 0.42, LX + 0.42, 1.88, 1.94, 0.58, 0.86)
    g.neon(R.at(2), 'F', 0.84, LX - 0.04, LX + 0.04, 1.96, 2.20)
    seeds(g, 'F', 0.64, LX - 0.40, LX + 0.40, 2.30, 2.70, 3, 2)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=FLESH, belly=RED)
    seeds(g, 'F', 0.98, -1.40, -0.70, 4.70, 5.60, 3, 4)
    seeds(g, 'F', 0.98, 0.70, 1.40, 4.70, 5.60, 3, 4)
    # big calyx collar over the chest top (leaf ruff)
    calyx(g, (0.0, 6.00, 0.0), 1.30, n=7, droop=0.36, stem=0, rot=math.pi / 2)
    # vine belt with blossoms
    g.b(LEAF, -1.06, 1.06, 3.00, 3.12, -0.66, 0.70)
    for x in (-0.66, 0.0, 0.66):
        blossom(g, (x, 3.06, 0.70), 0.22, 0.70)


def head(p, g, R):
    base.neck(g, R)
    # strawberry head: wide at the top, tapering down to the chin, seeds all over
    g.vcone(RED, (0, 0, -0.04), 0.52, 0.84, 6.12, 7.24, n=4, zs=0.80)
    seeds(g, 'S', 0.84, -0.56, 0.50, 6.70, 7.20, 3, 2, sym=True)
    for (x, y) in ((-0.62, 7.12), (-0.30, 7.16), (0.30, 7.16), (0.62, 7.12), (-0.48, 6.34), (0.48, 6.34), (0.0, 6.24)):
        g.b(SEED, x - 0.04, x + 0.04, y - 0.05, y + 0.05, 0.62, 0.70, flat=True)
    # face: big glossy eyes + smile
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.12, sx * 0.50))
        g.b(D, x0 - 0.05, x1 + 0.05, 6.56, 7.00, 0.58, 0.64)
        g.b('Eyes', x0, x1, 6.60, 6.96, 0.60, 0.68)
        g.b(FLESH, x0 + 0.04, x0 + 0.13, 6.84, 6.92, 0.68, 0.70)
    g.b(D, -0.16, 0.16, 6.40, 6.46, 0.56, 0.64)
    # leaf crown (calyx) + curled stem; tier 3 adds a second leaf layer and a blossom
    calyx(g, (0.0, 7.26, -0.04), 1.00, n=7, droop=0.30, stem=0.0, t=0.08)
    if R.at(3):
        calyx(g, (0.0, 7.36, -0.04), 0.70, n=5, droop=0.08, stem=0.0, t=0.08, rot=0.4)
    g.b(LEAF, -0.10, 0.10, 7.30, 7.86, -0.14, 0.06)
    g.st(LEAF, (0.0, 7.84, -0.04), (0.40, 8.10, -0.04), 0.18, 0.18)
    leaf(g, (0.40, 8.00, -0.04), (0.86, 8.16, -0.04), 0.34, -0.04, serr=3, vein=False)
    g.neon(R.at(3), 'F', 0.66, -0.50, 0.50, 7.20, 7.24)
    g.vent('K', -0.66, -0.40, 0.40, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    def fist(g, R):
        # round strawberry fist with seeds
        g.b(RED, 1.42, 2.76, 1.90, 2.72, -0.60, 0.60)
        g.b(RED, 1.52, 2.66, 1.80, 1.90, -0.48, 0.48)
        seeds(g, 'F', 0.60, 1.46, 2.72, 1.94, 2.66, 5, 3)
        seeds(g, 'S', 2.76, -0.56, 0.56, 1.94, 2.66, 4, 3)
        g.b(D, 1.42, 2.76, 2.30, 2.34, 0.60, 0.64, flat=True)                         # finger split
    base.arms(g, R, shell=RED, gaunt=RED, fist=fist, skip=('gauntside', 'gauntfront'))
    # forearm = half strawberry: seeded skin on the outside, sliced flesh face on the front, calyx frill at the cuff
    seeds(g, 'S', 2.74, -0.56, 0.56, 2.96, 3.84, 4, 4)
    g.b(FLESH, 1.56, 2.62, 2.94, 3.86, 0.62, 0.70)
    g.b(RED, 1.50, 2.68, 2.90, 2.98, 0.62, 0.72)
    g.b(SEED, 2.04, 2.14, 3.00, 3.78, 0.70, 0.73, flat=True)
    g.hull(FLESH, [(x, y, 0.73) for (x, y) in ((1.80, 3.20), (2.38, 3.20), (2.09, 3.70))] + [(x, y, 0.76) for (x, y) in ((1.80, 3.20), (2.38, 3.20), (2.09, 3.70))], flat=True)
    calyx(g, (2.09, 3.96, 0.0), 0.92, n=6, droop=0.24, stem=0)
    g.neon(R.at(2), 'S', 2.80, -0.04, 0.04, 3.00, 3.80)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=3, skip=('crest', 'front'))
    seeds(g, 'F', 0.76, 1.30, 2.80, 5.70, 6.36, 5, 2)
    # a whole strawberry sitting on each pad with a big calyx
    g.vcone(RED, (2.04, 0, 0.0), 0.56, 0.30, 6.80, 7.30, n=3)
    g.b(RED, 1.44, 2.64, 6.70, 6.84, -0.60, 0.60)
    for (x, z) in ((1.60, 0.62), (2.04, 0.62), (2.48, 0.62), (1.82, 0.40), (2.26, 0.40)):
        g.b(SEED, x - 0.04, x + 0.04, 6.86, 6.96, z - 0.02, z + 0.02)
    calyx(g, (2.04, 7.30, 0.0), 0.74, n=6, droop=0.20, stem=0.16)
    g.neon(R.at(3), 'S', 3.02, -0.40, 0.40, 6.26, 6.30)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # jam jar backpack: glass jar of glowing jam, gingham lid, three berries on top
    g.b(FLESH, -0.62, 0.62, 3.80, 5.20, -1.62, -1.10)
    g.b(RED, -0.56, 0.56, 3.86, 4.80, -1.66, -1.06)
    g.b(G if R.at(2) else RED, -0.40, 0.40, 4.00, 4.60, -1.70, -1.66)
    g.b(FLESH, -0.66, 0.66, 5.20, 5.40, -1.66, -1.06)
    for i, x in enumerate((-0.50, -0.25, 0.0, 0.25, 0.50)):
        g.b(RED if i % 2 == 0 else FLESH, x - 0.125, x + 0.125, 5.40, 5.48, -1.70, -1.02)
    for (x, z) in ((-0.34, -1.30), (0.30, -1.40), (0.0, -1.20)):
        g.vcone(RED, (x, 0, z), 0.10, 0.22, 5.48, 5.84, n=3)
        calyx(g, (x, 5.84, z), 0.30, n=5, droop=0.08, stem=0.10)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    # trifoliate strawberry leaf wing (three big serrated leaves) + hanging berry
    g.b(LEAF, 0.96, 1.30, 5.40, 6.20, -1.86, -1.62)
    leaf(g, (1.10, 5.90, z), (2.50, 7.80, z), 1.10, z, serr=5, glow=R.at(2))
    leaf(g, (1.10, 5.80, z - 0.06), (3.56, 6.40, z - 0.06), 1.10, z - 0.06, serr=5, glow=R.at(2))
    leaf(g, (1.10, 5.60, z - 0.12), (3.10, 4.40, z - 0.12), 0.96, z - 0.12, serr=4, glow=R.at(3))
    g.taper(LEAF, (1.20, 5.40, z + 0.06), (1.60, 4.50, z + 0.06), 0.06, 0.06, 0.05, 0.05)
    g.vcone(RED, (1.60, 0, z + 0.06), 0.10, 0.28, 3.90, 4.50, n=3)
    calyx(g, (1.60, 4.50, z + 0.06), 0.34, n=5, droop=-0.06, stem=0)


def core(p, g, R):
    import corebase
    def berry(g, R):
        # strawberry heart: stepped cone tip-down, seeds, glowing core flesh window
        g.vcone(RED, (0, 0, 0), 0.16, 0.50, -0.70, 0.40, n=4)
        for (x, y) in ((-0.30, 0.20), (0.0, 0.26), (0.30, 0.20), (-0.18, -0.06), (0.18, -0.06), (0.0, -0.34)):
            g.b(SEED, x - 0.04, x + 0.04, y - 0.05, y + 0.05, 0.40, 0.46, flat=True)
        g.b(G, -0.14, 0.14, -0.30, 0.10, 0.40, 0.44)
        calyx(g, (0, 0.40, 0), 0.70, n=6, droop=0.14, stem=0.24)
    corebase.crystal(g, R, body=RED, heart=berry, claws=False)
    for k in range(4):                                                                 # leaf claws instead of metal ones
        a = math.pi / 4 + k * math.pi / 2
        d = Vector((math.cos(a), 0, math.sin(a)))
        b0 = Vector((0, -0.80, 0)) + d * 0.66
        g.spike(LEAF, tuple(b0), tuple(b0 + d * 0.20 + Vector((0, 0.80, 0))), 0.28, 0.08, up=tuple(d))
    g.ring('Ring1', 1.20, 0.08, 0.10, n=16)
