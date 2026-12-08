# ELK — Kill Switch components (rank 17, tier 2), Exploit core (Crystal with antlers instead of claws)
# Read: forest elk. Long-muzzled elk head with huge branching antlers and side ears, shaggy dark mane collar,
# brown fur with cream rump/chest patches, cloven hooves (feet + hoof knuckles), fur-trimmed pads with a leather
# strap + bronze bell, log bundle + glowing lantern on the back, snowy pine boughs as wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol
from w2clib import cyl, ring
from w3dlib import tine

THEME = {
    'name': 'elk', 'core': 'crystal',
    'colors': {'Body': (0.62, 0.40, 0.22), 'Body2': (0.94, 0.88, 0.74), 'Body3': (0.16, 0.44, 0.28),
               'Body4': (0.80, 0.66, 0.44), 'Dark': (0.28, 0.17, 0.10), 'Ring1': (0.80, 0.66, 0.44), 'Ring2': (0.94, 0.88, 0.74)},
}
FUR, CREAM, PINE, ANT = 'Body', 'Body2', 'Body3', 'Body4'


def fringe(g, kind, face, pl, u0, u1, ytop, n, L0=0.30, L1=0.46, w=None, t=0.10, sym=False):
    """shaggy fur fringe: n hanging tufts of alternating length on a face (F/K: u = x, S/N: u = z)"""
    w = w or (u1 - u0) / n
    for i in range(n):
        u = u0 + (i + 0.5) * (u1 - u0) / n
        L = L1 if i % 2 else L0
        g.f(kind, face, pl, u - w * 0.55, u + w * 0.55, ytop - L, ytop, 0, t, sym=sym)
        g.f(kind, face, pl, u - w * 0.30, u + w * 0.30, ytop - L - 0.08, ytop - L + 0.02, 0, t * 0.8, sym=sym)


def antler(g, sx, s=1.0, base_=(0.40, 7.30, -0.10), ymax=8.17):
    """branching elk antler: main beam sweeping out/back, 4 tines rising up/forward (clamped to ymax). sx = side sign"""
    bx_, by, bz = base_
    beam = [(sx * bx_, by, bz), (sx * (bx_ + 0.45 * s), by + 0.22 * s, bz - 0.05 * s), (sx * (bx_ + 0.90 * s), by + 0.36 * s, bz - 0.20 * s),
            (sx * (bx_ + 1.30 * s), by + 0.44 * s, bz - 0.40 * s), (sx * (bx_ + 1.55 * s), by + 0.50 * s, bz - 0.70 * s)]
    g.b(D, sx * bx_ - 0.14 * s, sx * bx_ + 0.14 * s, by - 0.10 * s, by + 0.08 * s, bz - 0.14 * s, bz + 0.14 * s)     # burr
    tine(g, ANT, beam, 0.13 * s, 0.06 * s, tip=CREAM)
    g.taper(ANT, beam[0], (sx * (bx_ + 0.20 * s), by + 0.06 * s, bz + 0.40 * s), 0.12 * s, 0.12 * s, 0.05 * s, 0.05 * s)   # brow tine
    for i, (up, fw) in enumerate(((0.34, 0.30), (0.36, 0.16), (0.30, 0.04), (0.22, -0.08))):
        a = beam[i + 1]
        ty = min(ymax, a[1] + up * s)
        tip = (a[0] + sx * 0.06 * s, ty, a[2] + fw * s)
        mid = ((a[0] + tip[0]) / 2, (a[1] + ty) / 2, (a[2] + tip[2]) / 2 + 0.02)
        tine(g, ANT, [a, mid, tip], 0.075 * s, 0.03 * s, tip=CREAM)


def hoof(g, cx, y0, y1, z0, z1, w, split=True):
    """cloven hoof block: two toes with a dark gap"""
    if split:
        g.b(D, cx - w, cx - 0.04, y0, y1, z0, z1)
        g.b(D, cx + 0.04, cx + w, y0, y1, z0, z1)
        g.b(D, cx - w, cx + w, y0, y1, z0, z1 - (z1 - z0) * 0.45)
    else:
        g.b(D, cx - w, cx + w, y0, y1, z0, z1)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                        # slim fur shin, cream inner
        octcol(g, FUR, LX, 0.0, 0.52, 1.10, 1.86)
        g.b(CREAM, LX - 0.56, LX - 0.30, 1.14, 1.82, -0.30, 0.30)
        fringe(g, D, 'K', -0.52, LX - 0.40, LX + 0.40, 1.86, 4, L0=0.18, L1=0.30)
        g.neon(R.at(2), 'S', LX + 0.54, -0.20, 0.20, 1.44, 1.48, t=0.03)

    def foot(g, R):                                                                        # cloven hoof + fetlock fur + dewclaws
        hoof(g, LX, 0.0, 0.56, -0.70, 1.16, 0.58)
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.08, -0.76, 1.20)
        g.b(A, LX - 0.50, LX + 0.50, 0.40, 0.50, -0.62, 0.90)
        g.b(CREAM, LX - 0.58, LX + 0.58, 0.54, 0.86, -0.66, 0.66)                           # fetlock fur ring
        for x in (-0.40, 0.0, 0.40):
            g.b(CREAM, LX + x - 0.14, LX + x + 0.14, 0.46, 0.56, 0.56, 0.72)
        for sx in (-1, 1):
            g.b(D, LX + sx * 0.30 - 0.08, LX + sx * 0.30 + 0.08, 0.30, 0.50, -0.84, -0.66)     # dewclaws
        g.neon(R.at(1), 'S', LX + 0.58, -0.60, 1.00, 0.42, 0.46, t=0.03)

    def thigh(g, R):
        g.b(CREAM, LX - 0.62, LX + 0.62, 2.20, 2.76, -0.62, -0.30)                          # cream rump patch
        fringe(g, D, 'S', LX + 0.60, -0.46, 0.46, 2.78, 4, L0=0.20, L1=0.32, t=0.08)

    def knee(g, R):
        g.b(FUR, LX - 0.36, LX + 0.36, 1.84, 2.16, 0.44, 0.60)
        g.b(CREAM, LX - 0.20, LX + 0.20, 1.86, 2.10, 0.60, 0.66)
    leg(g, R, thigh=FUR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=FUR, chest=FUR, belly=CREAM, skip=('pecs',))
    # shaggy dark mane collar hanging over the chest top, cream chest patch, leather harness
    g.b(D, -1.52, 1.52, 5.50, 5.98, -0.96, 0.84)
    fringe(g, D, 'F', 0.84, -1.48, 1.48, 5.60, 9, L0=0.40, L1=0.62, t=0.10)
    fringe(g, D, 'K', -0.96, -1.40, 1.40, 5.60, 7, L0=0.30, L1=0.44, t=0.08)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.46))
        g.b(FUR, x0, x1, 4.62, 5.20, 0.70, 0.80)
        g.b(CREAM, x0 + 0.10, x1 - 0.10, 4.66, 5.10, 0.80, 0.84)
    g.b(D, -1.06, 1.06, 3.30, 3.42, -0.60, 0.60)                                          # leather belt
    g.b(ANT, -0.16, 0.16, 3.26, 3.46, 0.58, 0.66)
    g.neon(R.at(2), 'F', 0.66, -0.06, 0.06, 3.32, 3.40, t=0.02)
    g.neon(R.at(1), 'F', 0.84, -0.66, 0.66, 4.52, 4.55, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # head + long muzzle
    g.b(FUR, -0.56, 0.56, 6.26, 7.30, -0.56, 0.40)
    g.b(FUR, -0.46, 0.46, 6.18, 6.30, -0.46, 0.30)
    g.hull(FUR, [(x, y, z) for x in (-0.42, 0.42) for (y, z) in ((6.30, 0.36), (7.10, 0.36))] +
           [(x, y, z) for x in (-0.34, 0.34) for (y, z) in ((6.28, 1.24), (6.74, 1.18))])
    g.b(D, -0.32, 0.32, 6.42, 6.76, 1.14, 1.28)                                           # nose
    for sx in (-1, 1):
        g.b(FUR, sx * 0.14 - 0.06, sx * 0.14 + 0.06, 6.54, 6.64, 1.28, 1.30)
    g.b(CREAM, -0.34, 0.34, 6.20, 6.36, 0.30, 1.14)                                        # cream chin
    g.b(D, -0.40, 0.40, 6.04, 6.30, -0.40, 0.20)                                           # throat bell (mane)
    fringe(g, D, 'F', 0.20, -0.36, 0.36, 6.20, 3, L0=0.16, L1=0.26, t=0.08)
    # eyes on the sides of the head (+ brow)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.54, sx * 0.59)), 6.86, 7.02, 0.04, 0.30)
        g.b('Eyes', sx * 0.20 - 0.08, sx * 0.20 + 0.08, 6.90, 7.02, 0.40, 0.44)
        g.st(D, (sx * 0.08, 7.10, 0.42), (sx * 0.40, 7.06, 0.42), 0.06, 0.04)
        # ears
        g.hull(FUR, [(sx * 0.50, 7.10, -0.20), (sx * 0.50, 7.30, -0.20), (sx * 0.50, 7.10, 0.0), (sx * 0.50, 7.30, 0.0),
                     (sx * 1.20, 7.24, -0.36), (sx * 1.20, 7.40, -0.30)])
        g.hull(CREAM, [(sx * 0.56, 7.16, 0.02), (sx * 0.56, 7.26, 0.02), (sx * 1.10, 7.30, -0.30), (sx * 0.56, 7.16, 0.04),
                       (sx * 0.56, 7.26, 0.04), (sx * 1.10, 7.30, -0.28)])
        antler(g, sx, s=1.15)
    g.b(D, -0.58, 0.58, 7.30, 7.40, -0.56, 0.40)
    g.neon(R.at(2), 'T', 7.40, -0.20, 0.20, -0.20, 0.10, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, FUR, 2.09, 0.0, 0.60, 2.98, 3.96)
        octcol(g, CREAM, 2.09, 0.0, 0.66, 2.84, 3.10)                                     # cream fur cuff
        fringe(g, CREAM, 'S', 2.74, -0.50, 0.50, 3.10, 4, L0=0.08, L1=0.16, t=0.06)
        g.b(D, 2.66, 2.76, 3.30, 3.80, -0.20, 0.20)                                         # leather bracer
        g.b(ANT, 2.74, 2.80, 3.48, 3.62, -0.08, 0.08)
        g.neon(R.at(2), 'F', 0.62, 1.70, 2.48, 3.70, 3.73, t=0.03)

    def upper(g, R):
        fringe(g, D, 'S', 2.36, -0.40, 0.40, 5.08, 3, L0=0.20, L1=0.30, t=0.06)

    def fist(g, R):                                                                         # hoof-knuckle fist
        g.b(FUR, 1.42, 2.74, 2.36, 2.72, -0.60, 0.60)
        g.b(FUR, 1.42, 2.74, 1.90, 2.40, -0.60, 0.10)
        for i in range(2):
            x0 = 1.44 + i * 0.64
            hoof(g, x0 + 0.30, 1.86, 2.40, 0.10, 0.74, 0.30)
        g.b(FUR, 1.30, 1.44, 2.02, 2.52, -0.02, 0.46)
    arm(g, R, upper=FUR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=FUR, layers=2, skip=('front', 'crest', 'side'))
    # layered shaggy fur cap (dark mane over brown), fringe over the outer edge and the front
    g.b(D, 1.26, 2.86, 6.66, 6.84, -0.74, 0.74)
    for i, z in enumerate((-0.56, -0.28, 0.0, 0.28, 0.56)):
        h = 0.16 + 0.08 * (i % 2)
        g.b(D, 1.40, 2.60, 6.84, 6.84 + h, z - 0.13, z + 0.13)
        g.b(FUR, 1.70, 2.40, 6.84 + h, 6.92 + h, z - 0.10, z + 0.10)
    for i, z in enumerate((-0.56, -0.28, 0.0, 0.28, 0.56)):                          # snow dusting on the mane tufts
        h = 0.16 + 0.08 * (i % 2)
        g.b(CREAM, 1.62 + 0.06 * (i % 2), 2.48, 6.92 + h, 7.00 + h, z - 0.12, z + 0.12)
    g.st(PINE, (1.50, 6.96, -0.52), (1.10, 7.40, -0.70), 0.26, 0.08)               # pine sprig tucked in the strap
    g.st(PINE, (1.56, 6.96, -0.46), (1.40, 7.46, -0.30), 0.22, 0.08)
    fringe(g, D, 'S', 2.84, -0.76, 0.76, 6.70, 6, L0=0.50, L1=0.74, t=0.10)
    fringe(g, D, 'F', 0.76, 1.30, 2.80, 6.70, 4, L0=0.30, L1=0.46, t=0.08)
    g.b(D, 1.20, 2.88, 6.20, 6.30, 0.76, 0.84)
    g.f(D, 'S', 2.94, -0.10, 0.10, 5.70, 6.40, 0, 0.04)
    octcol(g, ANT, 3.08, 0.0, 0.18, 5.40, 5.70, cut=0.35)                                   # bell
    octcol(g, ANT, 3.08, 0.0, 0.22, 5.34, 5.44, cut=0.35)
    g.b(D, 3.04, 3.12, 5.26, 5.36, -0.04, 0.04)
    g.neon(R.at(2), 'S', 3.30, -0.06, 0.06, 5.50, 5.60, t=0.02)


def reactor(p, g, R):
    base.reactor(g, R, shell=D)
    # bundle of logs strapped on the back + glowing lantern hanging below
    for (x, y, r) in ((-0.42, 4.30, 0.26), (0.40, 4.30, 0.26), (0.0, 4.74, 0.28), (-0.44, 5.14, 0.22), (0.42, 5.12, 0.22)):
        cyl(g, FUR, (0.0, y, -1.50), r, 1.70, 'x', n=8)
        cyl(g, ANT, (0.86, y, -1.50), r * 0.82, 0.04, 'x', n=8)
        cyl(g, ANT, (-0.86, y, -1.50), r * 0.82, 0.04, 'x', n=8)
        ring(g, D, (0.86, y, -1.50), r * 0.84, r * 1.02, 0.05, 'x', n=8)
        ring(g, D, (-0.86, y, -1.50), r * 0.84, r * 1.02, 0.05, 'x', n=8)
    for x in (-0.50, 0.50):
        g.b(D, x - 0.08, x + 0.08, 3.96, 5.44, -1.82, -1.18)                              # straps
    g.st(PINE, (0.30, 5.30, -1.70), (0.70, 5.90, -1.76), 0.30, 0.08)                         # pine sprig tucked in
    g.st(PINE, (0.40, 5.40, -1.76), (0.10, 5.92, -1.80), 0.24, 0.08)
    # lantern
    g.b(D, -0.20, 0.20, 3.50, 3.58, -1.90, -1.50)
    g.b(D, -0.16, 0.16, 3.20, 3.50, -1.86, -1.54)
    g.b(G if R.at(1) else CREAM, -0.12, 0.12, 3.24, 3.46, -1.90, -1.50)
    g.b(D, -0.20, 0.20, 3.14, 3.20, -1.90, -1.50)
    for (x, z) in ((-0.16, -1.86), (0.16, -1.86), (-0.16, -1.54), (0.16, -1.54)):
        g.b(D, x - 0.02, x + 0.02, 3.20, 3.50, z - 0.02, z + 0.02)


def bough(g, root, tip, L, layers, snow=True):
    """fir bough: stem from root to tip with layered needle plates getting smaller to the tip"""
    a, b = Vector(root), Vector(tip)
    g.st(D, tuple(a), tuple(b), 0.10, 0.10)
    d = (b - a); n = Vector((-d.y, d.x, 0)).normalized()
    for i in range(layers):
        f = (i + 0.5) / layers
        c = a.lerp(b, f)
        w = L * (1.0 - 0.6 * f)
        g.hull(PINE, [tuple(c + n * w + Vector((0, 0, s))) for s in (-0.06, 0.06)] +
               [tuple(c - n * w + Vector((0, 0, s))) for s in (-0.06, 0.06)] +
               [tuple(c + d.normalized() * 0.32 + Vector((0, 0, s))) for s in (-0.06, 0.06)] +
               [tuple(c - n * w * 0.6 - d.normalized() * 0.16 + Vector((0, 0, s))) for s in (-0.06, 0.06)] +
               [tuple(c + n * w * 0.6 - d.normalized() * 0.16 + Vector((0, 0, s))) for s in (-0.06, 0.06)])
        if snow and i % 2 == 0:
            up = c + n * w * 0.5 * (1 if n.y > 0 else -1) + Vector((0, 0.04, 0))
            g.b(CREAM, up.x - 0.24, up.x + 0.24, up.y - 0.03, up.y + 0.09, c.z - 0.12, c.z + 0.12)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    bough(g, (1.06, 5.80, z), (2.90, 7.62, z), 0.66, 6)
    bough(g, (1.06, 5.50, z - 0.14), (3.20, 5.40, z - 0.14), 0.56, 5)
    if R.rank >= 17:
        bough(g, (1.00, 5.30, z + 0.12), (2.40, 3.70, z + 0.12), 0.46, 4)
    if R.at(2):                                                                             # firefly / aurora glints
        for (x, y) in ((2.70, 7.80), (3.40, 6.30), (2.40, 4.40)):
            g.b(G, x - 0.05, x + 0.05, y - 0.05, y + 0.05, z - 0.05, z + 0.05)
    g.b(FUR, 0.90, 1.30, 5.20, 6.10, z - 0.10, z + 0.20)
    g.b(D, 0.86, 1.34, 5.60, 5.70, z - 0.12, z + 0.22)


def core(p, g, R):
    import corebase
    corebase.crystal(g, R, body=FUR, claws=False)
    for sx in (-1, 1):
        antler(g, sx, s=0.52, base_=(0.62, -0.70, 0.0), ymax=1.40)
    g.b(CREAM, -0.92, 0.92, -1.16, -1.04, -0.92, 0.92)
    g.ring('Ring1', 1.16, 0.08, 0.08, n=8, nodes=0.06)
