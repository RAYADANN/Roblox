# NUTTY — Segfault components (rank 19, tier 3), Segfault core (Cube vault = the squirrel's stash, golden acorn inside)
# Read: hoarding squirrel — chestnut fur, cream belly/cheeks, dark acorn caps, golden acorns, autumn oak leaves.
# Head = squirrel head with puffed cheeks, buck teeth and tall tufted ears; pads = acorn piles on oak leaves;
# forearms = furry with fur tufts, fists gripping an acorn; legs = big haunches + long squirrel hind feet with claws;
# chest = acorn bandolier; back = huge bushy S-curled tail; wings = autumn oak branches with hanging acorns.
# Tier 3: biggest silhouette (tail + branches), lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4jlib import cyl, ringc, ball, horn, bezier, curl, leaf3, star, sparkle

THEME = {
    'name': 'nutty', 'core': 'cube',
    'colors': {'Body': (0.80, 0.42, 0.16), 'Body2': (0.98, 0.88, 0.70), 'Body3': (0.40, 0.24, 0.11),
               'Body4': (0.92, 0.68, 0.30), 'Dark': (0.10, 0.06, 0.04), 'Ring1': (0.92, 0.68, 0.30), 'Ring2': (0.40, 0.24, 0.11)},
}
FUR, CRM, CAP, NUT = 'Body', 'Body2', 'Body3', 'Body4'


def acorn(g, c, s=1.0, tilt=(0, 1, 0), glow=False):
    """acorn: tan nut + dark scaly cap + stem, axis along tilt (cap end)"""
    c = Vector(c); u = Vector(tilt).normalized()
    ball(g, NUT, tuple(c - u * 0.06 * s), (0.26 * s, 0.30 * s, 0.26 * s) if abs(u.y) > 0.7 else (0.28 * s, 0.28 * s, 0.28 * s), n=8)
    horn(g, NUT, [tuple(c - u * 0.30 * s), tuple(c - u * 0.40 * s)], 0.07 * s, 0.02 * s)
    ball(g, CAP, tuple(c + u * 0.14 * s), (0.30 * s, 0.16 * s, 0.30 * s) if abs(u.y) > 0.7 else (0.24 * s, 0.24 * s, 0.24 * s), n=8)
    if glow:
        ball(g, G, tuple(c + u * 0.05 * s), (0.27 * s, 0.04 * s, 0.27 * s) if abs(u.y) > 0.7 else (0.22 * s, 0.22 * s, 0.22 * s), n=8)
    horn(g, CAP, [tuple(c + u * 0.26 * s), tuple(c + u * 0.40 * s + Vector((0.05, 0, 0)) * s)], 0.045 * s, 0.03 * s)


def oakleaf(g, a, b, w, nrm, kind=FUR, vein=CAP):
    """lobed oak leaf: central blade + 2 pairs of lobes"""
    A3, B3 = Vector(a), Vector(b)
    leaf3(g, kind, a, b, w * 0.62, t=0.05, nrm=nrm, vein=vein, pw=0.8)
    d = (B3 - A3); L = d.length; d.normalize(); n = Vector(nrm).normalized(); sd = d.cross(n).normalized()
    for f in (0.30, 0.58):
        for sg in (-1, 1):
            p0 = A3 + d * L * f - n * 0.02
            leaf3(g, kind, tuple(p0), tuple(p0 + d * L * 0.20 + sd * w * sg), w * 0.26, t=0.03, nrm=nrm, pw=0.8)


def tuft(g, c, d, L=0.30, w=0.16, kind=FUR):
    c = Vector(c); d = Vector(d).normalized()
    g.spike(kind, tuple(c), tuple(c + d * L), w, w)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, FUR, LX, 0.0, 0.58, 1.10, 1.86)
        g.b(CRM, LX - 0.36, LX + 0.36, 1.14, 1.84, 0.56, 0.64)
        for y in (1.20, 1.50):
            tuft(g, (LX, y, -0.50), (0, -0.4, -1), 0.30, 0.20)
        g.neon(R.at(1), 'S', LX + 0.60, -0.40, 0.40, 1.47, 1.50, t=0.03)

    def foot(g, R):                                                                # long squirrel hind foot with claws
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.14, -1.00, 1.30)
        g.b(FUR, LX - 0.56, LX + 0.56, 0.14, 0.78, -0.92, 0.40)
        g.taper(FUR, (LX, 0.40, 0.30), (LX, 0.30, 1.20), 1.10, 0.52, 0.96, 0.36, up=(0, 1, 0))
        for k in (-1, 0, 1):
            x = LX + k * 0.32
            ball(g, CRM, (x, 0.30, 1.16), (0.14, 0.14, 0.18), n=6)
            g.spike(D, (x, 0.28, 1.26), (x, 0.06, 1.56), 0.10, 0.08, up=(1, 0, 0))
        g.neon(R.at(1), 'S', LX + 0.56, -0.70, 0.30, 0.44, 0.48, t=0.03)

    def knee(g, R):
        acorn(g, (LX, 2.00, 0.66), 0.80, tilt=(0, 1, 0.2), glow=R.at(2))

    def thigh(g, R):
        ball(g, FUR, (LX + 0.22, 2.42, -0.06), (0.62, 0.48, 0.66), n=10)           # round haunch
        ball(g, CRM, (LX + 0.10, 2.40, 0.36), (0.40, 0.30, 0.30), n=8)
        if R.at(3):
            g.b(G, LX + 0.80, LX + 0.84, 2.30, 2.54, -0.30, 0.30)
    leg(g, R, thigh=FUR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=FUR, chest=FUR, belly=CRM, skip=('abs',))
    ball(g, CRM, (0.0, 3.60, 0.44), (0.72, 0.42, 0.18), n=8)                       # cream belly patch
    # acorn bandolier from the left shoulder to the right hip
    a, b = Vector((1.20, 5.70, 0.90)), Vector((-1.00, 3.20, 0.70))
    g.st(CAP, tuple(a), tuple(b), 0.18, 0.06)
    for f in (0.12, 0.30, 0.72, 0.90):
        p_ = a.lerp(b, f) + Vector((0, 0, 0.12))
        acorn(g, tuple(p_), 0.56, tilt=(0.3, 1, 0.2), glow=R.at(3))
    for sx in (-1, 1):                                                             # fur tufts at the collar
        for k in range(3):
            tuft(g, (sx * (0.70 + k * 0.22), 5.80, 0.50), (sx * 0.4, 1, 0.5), 0.26, 0.18)


def head(p, g, R):
    base.neck(g, R)
    ball(g, FUR, (0.0, 6.78, -0.02), (0.70, 0.64, 0.62), n=10)
    g.b(FUR, -0.54, 0.54, 6.10, 6.40, -0.48, 0.44)
    for sx in (-1, 1):
        ball(g, CRM, (sx * 0.34, 6.46, 0.42), (0.30, 0.26, 0.24), n=8)             # puffed cheeks
        g.b(D, sx * 0.30 - 0.15, sx * 0.30 + 0.15, 6.76, 7.08, 0.50, 0.60)         # big eyes
        g.b('Eyes', sx * 0.30 - 0.07, sx * 0.30 + 0.07, 6.88, 7.02, 0.60, 0.64, flat=True)
        g.b(CRM, sx * 0.30 - 0.18, sx * 0.30 + 0.18, 7.10, 7.16, 0.46, 0.56, flat=True)   # brow
        # tall tufted ears
        g.hull(FUR, [(sx * 0.26, 7.24, -0.18), (sx * 0.58, 7.24, -0.18), (sx * 0.26, 7.24, 0.12), (sx * 0.58, 7.24, 0.12),
                     (sx * 0.50, 7.76, -0.06)])
        g.hull(CRM, [(sx * 0.32, 7.28, 0.13), (sx * 0.52, 7.28, 0.13), (sx * 0.48, 7.62, 0.0), (sx * 0.32, 7.28, 0.16), (sx * 0.52, 7.28, 0.16)])
        tuft(g, (sx * 0.50, 7.70, -0.06), (sx * 0.3, 1, -0.3), 0.40, 0.18, kind=CAP)
        if R.at(3):
            g.b(G, sx * 0.62 - 0.02, sx * 0.62 + 0.02, 6.40, 6.70, -0.10, 0.20)
    ball(g, D, (0.0, 6.62, 0.66), (0.12, 0.09, 0.08), n=6)                         # nose
    g.b(CRM, -0.15, 0.15, 6.22, 6.46, 0.52, 0.60)                                 # buck teeth
    g.b(D, -0.015, 0.015, 6.22, 6.46, 0.60, 0.61, flat=True)
    tuft(g, (0.0, 7.36, 0.10), (0, 1, 0.6), 0.30, 0.16)                           # forelock tuft


def arms(p, g, R):
    def fore(g, R):
        octcol(g, FUR, 2.09, 0.0, 0.62, 2.84, 3.96)
        g.b(CRM, 1.72, 2.46, 2.90, 3.90, 0.58, 0.66)
        for y in (3.0, 3.36, 3.72):                                                # fur tufts sweeping back on the outer side
            tuft(g, (2.70, y, -0.20), (0.5, -0.3, -1), 0.40, 0.20)
        acorn(g, (2.92, 3.40, 0.30), 0.62, tilt=(0, 1, 0), glow=R.at(2))          # acorn strapped on the outer side
        g.b(CAP, 2.70, 2.82, 3.20, 3.60, -0.30, 0.50)
        g.neon(R.at(1), 'F', 0.66, 1.76, 2.42, 3.39, 3.42, t=0.03)

    def upper(g, R):
        g.b(CAP, 1.58, 2.38, 4.80, 4.92, -0.44, 0.44)
        tuft(g, (2.36, 4.70, 0.0), (1, 0.2, 0), 0.26, 0.18)

    def fist(g, R):
        block_fist(g, R, shell=FUR, knuckle=CRM, palm=D)
        for i in range(4):                                                         # claws
            x = 1.58 + i * 0.33
            g.spike(D, (x, 1.96, 0.62), (x, 1.76, 0.86), 0.10, 0.10, up=(1, 0, 0))
        acorn(g, (2.09, 2.28, 0.98), 0.80, tilt=(0, 1, 0.1), glow=R.at(3))          # gripped acorn
    arm(g, R, upper=FUR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=FUR, layers=2, skip=('front', 'crest'))
    g.vent('F', 0.62, 1.40, 2.66, 6.42, 6.66, 3, back=G)
    for (a, b) in (((2.04, 6.84, 0.0), (1.30, 6.80, 0.60)), ((2.04, 6.84, 0.0), (2.90, 6.80, -0.40))):
        oakleaf(g, a, b, 0.36, (0, 1, 0), kind=NUT)
    acorn(g, (2.04, 7.12, 0.0), 1.05, tilt=(0, 1, 0), glow=R.at(3))                  # acorn pile
    acorn(g, (1.60, 6.98, 0.32), 0.74, tilt=(-0.4, 1, 0.3), glow=R.at(3))
    acorn(g, (2.48, 6.98, -0.30), 0.74, tilt=(0.4, 1, -0.3), glow=R.at(3))


def reactor(p, g, R):
    base.reactor(g, R, shell=FUR)
    # huge bushy tail: a fluffy plume widening upwards behind the back, curling over at the top
    cz = -1.50
    blobs = [((0.0, 3.86, -1.30), (0.40, 0.36, 0.36), FUR), ((0.0, 4.40, cz), (0.62, 0.50, 0.44), FUR),
             ((0.0, 5.10, cz), (0.80, 0.56, 0.46), FUR), ((0.0, 5.80, cz + 0.02), (0.86, 0.52, 0.46), FUR),
             ((0.0, 6.36, cz + 0.20), (0.70, 0.40, 0.42), FUR), ((0.0, 6.52, cz + 0.60), (0.50, 0.28, 0.36), CRM)]
    for (c, r, k) in blobs:
        ball(g, k, c, r, n=10)
    ball(g, CRM, (0.0, 5.30, cz - 0.30), (0.40, 0.90, 0.20), n=8)                   # cream inner stripe
    for (c, r, k) in blobs[1:5]:                                                   # fur tufts all around the plume
        for sx in (-1, 1):
            tuft(g, (sx * r[0] * 0.80, c[1] + 0.10, c[2]), (sx, 0.7, -0.2), 0.40, 0.26, kind=FUR)
            tuft(g, (sx * r[0] * 0.70, c[1] - 0.16, c[2] - 0.10), (sx, -0.1, -0.3), 0.30, 0.22, kind=CAP)
    tuft(g, (0.0, 6.60, cz + 0.80), (0, 0.3, 1), 0.34, 0.26, kind=CRM)
    if R.at(2):
        for (c, r, k) in blobs[1:4]:
            g.b(G, -0.30, 0.30, c[1] - 0.03, c[1] + 0.03, cz - 0.48, cz - 0.44)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    branch = [(1.10, 5.70, z), (1.90, 6.30, z), (2.70, 6.70, z), (3.45, 7.10, z)]
    horn(g, CAP, branch, 0.16, 0.06, n=6)
    horn(g, CAP, [(2.00, 6.32, z), (2.50, 5.50, z), (3.00, 5.20, z)], 0.10, 0.04, n=6)
    leaves = [((1.90, 6.30), (2.10, 7.60), FUR), ((2.70, 6.70), (2.60, 7.80), NUT), ((3.40, 7.10), (3.55, 7.85), FUR),
              ((3.00, 6.90), (3.55, 6.20), NUT), ((2.50, 5.50), (3.30, 4.80), FUR), ((2.30, 5.80), (1.70, 4.80), NUT)]
    for i, (a, b, k) in enumerate(leaves):
        oakleaf(g, (a[0], a[1], z + 0.04 * (i % 2)), (b[0], b[1], z + 0.04 * (i % 2)), 0.40, (0, 0, 1), kind=k,
                vein=G if R.at(3) else CAP)
    for (x, y) in ((2.40, 6.10), (3.10, 6.50), (2.90, 5.00)):                         # hanging acorns
        acorn(g, (x, y, z + 0.14), 0.70, tilt=(0, 1, 0), glow=R.at(3))


def core(p, g, R):
    import corebase
    def heart(g, R):
        acorn(g, (0.0, 0.02, 0.0), 1.50, tilt=(0, 1, 0))
        ball(g, G, (0.0, 0.10, 0.0), (0.40, 0.06, 0.40), n=8)
    corebase.cube(g, R, body=FUR, heart=heart)
    g.ring('Ring1', 1.14, 0.08, 0.08, n=10)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        ball(g, 'Ring2', (1.14 * math.cos(a), 1.14 * math.sin(a), 0.0), (0.14, 0.10, 0.14), n=6)
