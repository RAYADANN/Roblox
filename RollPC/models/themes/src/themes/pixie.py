# PIXIE — Legendary components (rank 4, tier 0), Uncommon core (Crystal pedestal holding a blossom gem)
# Read: woodland flower fairy — lilac body, pink tulip petals, leaf-green wraps, pale glassy fairy wings, sparkles.
# Head = round fairy face under an upside-down tulip cap with a curly stem + long pointy (cat-like) ears;
# pads = open five-petal blossoms; forearms = leaf-wrapped bracers with a star wand; legs = leaf-wrapped shins +
# curled-toe pixie slippers with a pompom; back = closed rosebud satchel; wings = two pairs of veined fairy wings.
# Tier 0: compact, soft round shapes, no neon (base adds none at T0).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4jlib import cyl, ringc, ball, horn, bezier, curl, leaf3, star, sparkle

THEME = {
    'name': 'pixie', 'core': 'crystal',
    'colors': {'Body': (0.74, 0.58, 0.95), 'Body2': (1.00, 0.56, 0.78), 'Body3': (0.42, 0.78, 0.32),
               'Body4': (0.80, 0.93, 1.00), 'Dark': (0.22, 0.12, 0.30), 'Ring1': (1.00, 0.56, 0.78), 'Ring2': (0.42, 0.78, 0.32)},
}
LIL, PET, LEAF, GLASS = 'Body', 'Body2', 'Body3', 'Body4'


def blossom(g, c, r, nrm=(0, 1, 0), n=5, kind=PET, centre=A, rot=0.0, cup=0.10):
    """open flower: n petals radiating in the plane normal to nrm + a round centre"""
    c = Vector(c); nv = Vector(nrm).normalized()
    s1 = nv.cross(Vector((0, 0, 1)) if abs(nv.z) < 0.9 else Vector((1, 0, 0))).normalized(); s2 = nv.cross(s1).normalized()
    for k in range(n):
        a = rot + 2 * math.pi * k / n
        d = s1 * math.cos(a) + s2 * math.sin(a)
        leaf3(g, kind, tuple(c + d * r * 0.15), tuple(c + d * r + nv * r * 0.18), r * 0.42, t=0.05, nrm=tuple(nv), pw=0.6, cup=cup)
    ball(g, centre, tuple(c + nv * 0.05), (r * 0.30, r * 0.30, r * 0.30), n=8)


def leafwrap(g, cx, cz, r, y0, y1, n=4, kind=LEAF):
    """leaf sleeve: big overlapping leaves on the front, outer side and back of a column (axis Y), tips pointing down"""
    dirs = [(0, 1), (1, 0), (0.72, 0.72), (0, -1), (0.72, -0.72)][:n + 1]
    for k, (dx, dz) in enumerate(dirs):
        L = math.hypot(dx, dz); dx, dz = dx / L, dz / L
        rr = r + 0.06 + 0.03 * (k % 2)
        top = (cx + dx * rr, y1 + 0.06, cz + dz * rr); bot = (cx + dx * (rr + 0.10), y0 + 0.02, cz + dz * (rr + 0.10))
        leaf3(g, kind, top, bot, 0.30, t=0.06, nrm=(dx, 0, dz), vein=D, pw=0.7)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, LIL, LX, 0.0, 0.56, 1.10, 1.86)
        leafwrap(g, LX, 0.0, 0.58, 1.10, 1.86, n=3)
        g.b(PET, LX - 0.58, LX + 0.58, 1.74, 1.86, -0.58, 0.58)

    def foot(g, R):                                                                # curled-toe pixie slipper
        g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.14, -0.86, 0.96)
        g.b(PET, LX - 0.54, LX + 0.54, 0.14, 0.70, -0.80, 0.70)
        g.b(LIL, LX - 0.56, LX + 0.56, 0.56, 0.78, -0.82, 0.60)
        horn(g, PET, [(LX, 0.36, 0.60), (LX, 0.40, 1.10), (LX, 0.62, 1.42), (LX, 0.86, 1.36)], 0.34, 0.08, n=8)
        ball(g, A, (LX, 0.92, 1.30), 0.16, n=8)                                    # pompom on the curled toe
        for k in (-1, 1):
            leaf3(g, LEAF, (LX + k * 0.30, 0.62, -0.70), (LX + k * 0.50, 0.90, -1.12), 0.14, nrm=(k, 0.3, 0), vein=D)

    def knee(g, R):
        blossom(g, (LX, 2.00, 0.50), 0.36, nrm=(0, 0, 1), n=5, rot=math.pi / 2)

    def thigh(g, R):
        for (y, a) in ((2.30, 0.3), (2.58, 1.6)):
            leaf3(g, LEAF, (LX - 0.50, y, 0.58), (LX + 0.50, y + 0.10, 0.58), 0.12, nrm=(0, 0, 1), vein=D)
    leg(g, R, thigh=LIL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=LIL, chest=PET, belly=LIL, skip=('abs',))
    # petal skirt around the waist (tulip petals pointing down)
    for k in range(10):
        a = math.pi * 2 * k / 10
        x, z = 1.06 * math.sin(a), 0.70 * math.cos(a)
        if z < -0.40: continue
        leaf3(g, PET if k % 2 else LIL, (x * 0.9, 3.56, z * 0.9 + 0.02), (x * 1.18, 2.70, z * 1.18 + 0.06), 0.24, t=0.05,
              nrm=(math.sin(a), 0, math.cos(a)), pw=0.7)
    # leaf collar
    for k in range(7):
        x = -0.84 + k * 0.28
        leaf3(g, LEAF, (x, 5.86, 0.40), (x * 1.20, 5.50, 0.74), 0.13, nrm=(0, 0.5, 1), vein=D)
    for sx in (-1, 1):
        sparkle(g, A, (sx * 1.06, 4.30, 0.66), 0.14)


def head(p, g, R):
    base.neck(g, R)
    ball(g, LIL, (0.0, 6.70, 0.02), (0.66, 0.58, 0.60), n=10)                      # round face
    g.b(LIL, -0.50, 0.50, 6.12, 6.40, -0.44, 0.44)
    for sx in (-1, 1):                                                             # big fairy eyes + blush
        g.b(D, sx * 0.30 - 0.15, sx * 0.30 + 0.15, 6.58, 6.90, 0.50, 0.60)
        g.b('Eyes', sx * 0.30 - 0.08, sx * 0.30 + 0.04 if sx > 0 else sx * 0.30 + 0.08, 6.72, 6.84, 0.60, 0.63, flat=True)
        g.b(PET, sx * 0.44 - 0.08, sx * 0.44 + 0.08, 6.44, 6.50, 0.50, 0.56, flat=True)
        # long pointy ears (cat-like, sweeping up and out)
        g.hull(LIL, [(sx * 0.56, 6.56, -0.12), (sx * 0.56, 6.94, -0.12), (sx * 0.56, 6.56, 0.12), (sx * 0.56, 6.94, 0.12),
                     (sx * 1.18, 7.50, -0.06), (sx * 1.18, 7.50, 0.0)])
        g.hull(PET, [(sx * 0.62, 6.66, 0.10), (sx * 0.62, 6.88, 0.10), (sx * 1.06, 7.36, 0.04), (sx * 0.62, 6.66, 0.14),
                     (sx * 0.62, 6.88, 0.14)])
    g.b(D, -0.10, 0.10, 6.40, 6.44, 0.56, 0.60, flat=True)                         # tiny smile
    # upside-down tulip cap: petals hanging over the crown
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.25
        d = Vector((math.sin(a), 0, math.cos(a)))
        leaf3(g, PET if k % 2 else LIL, tuple(Vector((0, 7.66, 0.0)) + d * 0.10), tuple(Vector((0, 6.96, 0.0)) + d * 0.66), 0.30,
              t=0.06, nrm=tuple(d + Vector((0, 0.4, 0))), pw=0.6)
    ball(g, PET, (0.0, 7.34, 0.0), (0.46, 0.36, 0.46), n=8)
    horn(g, LEAF, [(0.0, 7.62, 0.0), (0.04, 7.86, -0.04), (0.18, 8.00, -0.10)], 0.07, 0.04)    # curly stem
    curl(g, LEAF, (0.30, 8.00, -0.10), 0.12, turns=1.0, axis='z', n=8, sz=0.035, phase=math.pi)
    leaf3(g, LEAF, (0.04, 7.80, -0.02), (-0.36, 7.98, 0.06), 0.11, nrm=(0, 1, 0.2), vein=D)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, LIL, 2.09, 0.0, 0.60, 2.84, 3.96)
        leafwrap(g, 2.09, 0.0, 0.62, 2.84, 3.96, n=4)
        # star wand strapped on the outer side
        g.st(A, (2.86, 2.96, -0.40), (2.86, 3.80, 0.66), 0.09, 0.09)
        star(g, A, (2.88, 3.92, 0.80), 0.34, t=0.09, axis='x')
        sparkle(g, GLASS, (2.90, 3.30, 0.80), 0.10, axis='x')

    def upper(g, R):
        g.b(PET, 1.58, 2.38, 4.62, 4.72, -0.44, 0.44)
        leaf3(g, LEAF, (2.38, 5.02, -0.20), (2.48, 4.40, 0.20), 0.14, nrm=(1, 0, 0), vein=D)

    def fist(g, R):
        block_fist(g, R, shell=LIL, knuckle=PET, palm=D)
    arm(g, R, upper=LIL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=LIL, layers=1, skip=('front',))
    blossom(g, (2.04, 6.52, 0.0), 0.78, nrm=(0.15, 1, 0.25), n=5, cup=0.16)          # big open blossom on the pad
    for (x, z) in ((1.40, 0.56), (2.70, -0.50)):
        leaf3(g, LEAF, (2.04, 6.46, 0.0), (x, 6.30, z), 0.18, nrm=(0, 1, 0), vein=D)
    for (dx, dz) in ((0.0, 0.0), (0.10, -0.10), (-0.10, 0.06)):                     # stamens
        g.st(LEAF, (2.04 + dx, 6.60, dz), (2.04 + dx * 2.2, 6.92, dz * 2.2), 0.04, 0.04)
        ball(g, A, (2.04 + dx * 2.3, 6.96, dz * 2.3), 0.06, n=6)
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=D)


def reactor(p, g, R):
    base.reactor(g, R, shell=LIL)
    cz = -1.50
    # closed rosebud satchel: layered petals around a bud + green sepals + strap
    ball(g, PET, (0.0, 4.60, cz), (0.62, 0.78, 0.48), n=10)
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        d = Vector((math.sin(a) * 0.62, 0, math.cos(a) * 0.48))
        leaf3(g, LIL if k % 2 else PET, tuple(Vector((0, 3.94, cz)) + d * 0.6), tuple(Vector((0, 5.30, cz)) + d * 1.05), 0.30,
              t=0.06, nrm=tuple(d), pw=0.7)
    for k in range(4):                                                             # sepals
        a = 2 * math.pi * k / 4 + 0.78
        d = Vector((math.sin(a) * 0.55, 0, math.cos(a) * 0.42))
        leaf3(g, LEAF, tuple(Vector((0, 3.80, cz)) + d * 0.4), tuple(Vector((0, 4.40, cz)) + d * 1.25), 0.16, nrm=tuple(d), vein=D)
    horn(g, LEAF, [(0.0, 3.80, cz), (0.10, 3.60, cz - 0.10), (0.30, 3.50, cz - 0.20)], 0.08, 0.05)
    ball(g, PET, (0.0, 5.50, cz), (0.22, 0.30, 0.18), n=6)
    sparkle(g, A, (0.50, 5.70, cz - 0.30), 0.14)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(LIL, 0.90, 1.24, 5.30, 6.10, -1.80, -1.58)
    # fore wing: tall round fairy wing; hind wing: smaller teardrop
    for (a, b, w, z) in (((1.10, 6.00), (3.00, 7.80), 0.70, -1.74), ((1.10, 5.40), (2.70, 4.30), 0.46, -1.84)):
        leaf3(g, GLASS, (a[0], a[1], z), (b[0], b[1], z), w, t=0.05, nrm=(0, 0, 1), pw=0.55)
        A3, B3 = Vector((a[0], a[1], z + 0.03)), Vector((b[0], b[1], z + 0.03))
        g.st(D, tuple(A3), tuple(A3.lerp(B3, 0.92)), 0.04, 0.02)
        dd = (B3 - A3).normalized(); nn = Vector((-dd.y, dd.x, 0))
        for f, sg in ((0.40, 1), (0.55, -1), (0.70, 1)):
            p0 = A3.lerp(B3, f); g.st(D, tuple(p0), tuple(p0 + dd * 0.25 + nn * w * 0.62 * sg), 0.03, 0.02)
        for f in (0.30, 0.62, 0.86):                                               # sparkle dots on the membrane
            sparkle(g, A if f > 0.8 else PET, tuple(A3.lerp(B3, f) + nn * w * 0.30 + Vector((0, 0, 0.02))), 0.09)


def core(p, g, R):
    import corebase
    def heart(g, R):
        blossom(g, (0.0, -0.10, 0.10), 0.62, nrm=(0, 0.35, 1), n=5)
        ball(g, G, (0.0, -0.04, 0.30), 0.18, n=8)
        for k in range(3):
            leaf3(g, LEAF, (0.0, -0.40, 0.0), (0.50 * math.cos(k * 1.2 + 3.6), -0.70, 0.50 * math.sin(k * 1.2 + 3.6)), 0.14, nrm=(0, 1, 0))
    corebase.crystal(g, R, body=LIL, heart=heart)
    g.ring('Ring1', 1.02, 0.10, 0.08, n=10)
    for k in range(5):
        a = k * 2 * math.pi / 5
        star(g, 'Ring2', (1.02 * math.cos(a), 1.02 * math.sin(a), 0.06), 0.16, t=0.06)
