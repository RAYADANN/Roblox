# KUNAI — Blackout components (rank 25, tier 3), Blackout core (Cube vault with a spinning shuriken heart)
# Read: shadow ninja — midnight-indigo gi, crimson sash/headband, steel kunai + shuriken, cream hand wraps.
# Head = ninja hood + face mask with an eye slit, crimson headband with a steel plate and long flowing tails;
# pads = giant 4-point shuriken mounted on the outer side + crimson cord knot; legs = wrapped shins with a kunai
# holster + split-toe tabi; forearms = bracer with 3 kunai fanned forward; back = sheathed katana across a scroll;
# wings = fan of giant kunai with crimson ribbons. Tier 3: big silhouette, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ringc, ball, horn, bezier, star, kunai, shuriken

THEME = {
    'name': 'kunai', 'core': 'cube',
    'colors': {'Body': (0.17, 0.16, 0.28), 'Body2': (0.82, 0.08, 0.14), 'Body3': (0.74, 0.78, 0.84),
               'Body4': (0.88, 0.82, 0.68), 'Dark': (0.05, 0.05, 0.07), 'Ring1': (0.74, 0.78, 0.84), 'Ring2': (0.82, 0.08, 0.14)},
}
GI, RED, STL, WRAP = 'Body', 'Body2', 'Body3', 'Body4'


def wraps(g, cx, cz, r, y0, y1, n, kind=WRAP, tilt=0.06):
    """bandage wraps: thin slanted bands around a column"""
    h = (y1 - y0) / n
    for i in range(n):
        y = y0 + h * (i + 0.5)
        g.hull(kind, [(cx - r, y - h * 0.32 - tilt, cz - r), (cx + r, y - h * 0.32 + tilt, cz - r), (cx - r, y - h * 0.32 - tilt, cz + r), (cx + r, y - h * 0.32 + tilt, cz + r),
                      (cx - r, y + h * 0.32 - tilt, cz - r), (cx + r, y + h * 0.32 + tilt, cz - r), (cx - r, y + h * 0.32 - tilt, cz + r), (cx + r, y + h * 0.32 + tilt, cz + r)])


def ribbon(g, pts, w=0.16, kind=RED):
    for a, b in zip(pts[:-1], pts[1:]):
        g.st(kind, a, b, w, 0.04, up=(0, 0, 1))


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, GI, LX, 0.0, 0.56, 1.10, 1.86)
        wraps(g, LX, 0.0, 0.60, 1.12, 1.84, 4)
        # kunai holster on the outer shin, kunai pointing down
        g.b(D, LX + 0.58, LX + 0.70, 1.20, 1.80, -0.24, 0.24)
        g.b(RED, LX + 0.60, LX + 0.72, 1.62, 1.72, -0.28, 0.28)
        kunai(g, (LX + 0.76, 2.10, 0.0), (0, -1, 0), 1.00, 0.16, up=(1, 0, 0))
        g.neon(R.at(1), 'F', 0.62, LX - 0.30, LX + 0.30, 1.48, 1.51, t=0.03)

    def foot(g, R):                                                                # split-toe tabi
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.12, -0.82, 1.02)
        g.b(GI, LX - 0.56, LX + 0.56, 0.12, 0.76, -0.76, 0.56)
        g.b(GI, LX - 0.14, LX + 0.56, 0.12, 0.50, 0.56, 1.00)                       # four toes block
        g.b(GI, LX - 0.56, LX - 0.24, 0.12, 0.56, 0.56, 1.02)                       # big toe
        g.b(D, LX - 0.24, LX - 0.14, 0.12, 0.46, 0.56, 1.02)
        g.b(WRAP, LX - 0.58, LX + 0.58, 0.56, 0.68, -0.78, 0.58)
        for z in (-0.40, 0.0, 0.40):
            g.b(STL, LX + 0.56, LX + 0.60, 0.36, 0.42, z - 0.04, z + 0.04)
        g.neon(R.at(1), 'S', LX + 0.56, -0.60, 0.40, 0.26, 0.29, t=0.03)

    def knee(g, R):
        g.b(STL, LX - 0.34, LX + 0.34, 1.82, 2.22, 0.46, 0.56)
        g.b(D, LX - 0.30, LX + 0.30, 1.98, 2.06, 0.56, 0.58)
        if R.at(2):
            shuriken(g, STL, (LX, 2.02, 0.62), 0.26, 0.04, axis='z', rot=math.pi / 4, hole='Glow')

    def thigh(g, R):
        g.b(RED, LX - 0.62, LX + 0.62, 2.62, 2.78, -0.58, 0.58)
        g.b(D, LX - 0.50, LX + 0.50, 2.20, 2.56, 0.56, 0.62)
    leg(g, R, thigh=GI, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=GI, chest=GI, belly=GI, skip=('abs', 'pecs'))
    # crimson obi with a knot + hanging tails, shuriken holder
    g.b(RED, -0.88, 0.88, 3.30, 3.70, -0.60, 0.54)
    g.b(RED, 0.30, 0.66, 3.32, 3.70, 0.54, 0.66)
    ribbon(g, [(0.46, 3.40, 0.66), (0.56, 3.00, 0.70), (0.64, 2.70, 0.66)], w=0.18)
    ribbon(g, [(0.40, 3.40, 0.66), (0.30, 3.00, 0.72), (0.34, 2.66, 0.70)], w=0.16)
    shuriken(g, STL, (-0.46, 3.50, 0.62), 0.24, 0.04, axis='z', hole='Glow' if R.at(2) else None)
    # gi lapels crossing to the bay + mesh armour on the chest
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(GI, x0, x1, 4.66, 5.66, 0.70, 0.80)
        for k in range(4):
            g.b(D, x0 + 0.06, x1 - 0.06, 4.78 + k * 0.22, 4.80 + k * 0.22, 0.80, 0.82, flat=True)
        for k in range(3):
            xx = x0 + 0.18 + k * 0.17
            g.b(D, xx, xx + 0.02, 4.74, 5.56, 0.80, 0.82, flat=True)
        g.hull(WRAP, [(sx * 0.72, 5.76, 0.72), (sx * 0.96, 5.76, 0.72), (sx * 0.72, 5.30, 0.74), (sx * 0.72, 5.76, 0.80), (sx * 0.96, 5.76, 0.80), (sx * 0.72, 5.30, 0.82)])
        g.neon(R.at(2), 'F', 0.82, x0 + 0.10, x1 - 0.10, 5.58, 5.61, t=0.02)
    g.neon(R.at(1), 'F', 0.55, -0.80, 0.80, 3.48, 3.51, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # hood
    g.b(GI, -0.64, 0.64, 6.10, 7.24, -0.62, 0.56)
    g.b(GI, -0.54, 0.54, 7.24, 7.42, -0.52, 0.44)
    g.b(GI, -0.70, 0.70, 6.20, 7.10, -0.50, 0.40)
    # mask over the lower face, eye slit
    g.b(D, -0.58, 0.58, 6.14, 6.70, 0.56, 0.64)
    for k in range(3):
        g.b(GI, -0.54, 0.54, 6.22 + k * 0.14, 6.26 + k * 0.14, 0.64, 0.66, flat=True)
    g.b(D, -0.60, 0.60, 6.74, 6.98, 0.52, 0.60)
    for sx in (-1, 1):                                                             # sharp angled eyes
        g.hull('Eyes', [(sx * 0.12, 6.80, 0.60), (sx * 0.46, 6.90, 0.60), (sx * 0.12, 6.88, 0.60), (sx * 0.48, 6.94, 0.60),
                        (sx * 0.12, 6.80, 0.64), (sx * 0.46, 6.90, 0.64), (sx * 0.12, 6.88, 0.64), (sx * 0.48, 6.94, 0.64)])
    # crimson headband + steel plate + long tails flowing back
    g.b(RED, -0.70, 0.70, 7.02, 7.20, -0.66, 0.62)
    g.b(STL, -0.34, 0.34, 6.98, 7.24, 0.62, 0.68)
    for x in (-0.22, 0.0, 0.22):
        g.b(D, x - 0.03, x + 0.03, 7.04, 7.18, 0.68, 0.70, flat=True)
    if R.at(2):
        g.b(G, -0.08, 0.08, 7.08, 7.14, 0.70, 0.71)
    ribbon(g, bezier((0.10, 7.10, -0.70), (0.60, 7.30, -1.20), (1.10, 7.90, -1.50), n=5), w=0.24)
    ribbon(g, bezier((-0.10, 7.08, -0.70), (-0.50, 7.00, -1.20), (-0.90, 7.50, -1.70), n=5), w=0.22)
    g.b(RED, -0.16, 0.16, 6.98, 7.24, -0.76, -0.62)
    g.neon(R.at(1), 'F', 0.56, -0.40, 0.40, 6.16, 6.19, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, GI, 2.09, 0.0, 0.62, 2.84, 3.96)
        g.b(STL, 1.46, 2.72, 3.10, 3.80, 0.50, 0.66)                                 # steel bracer plate
        kunai(g, (2.09, 3.80, 0.70), (0, -0.15, 1.0), 1.10, 0.20, up=(1, 0, 0))      # kunai strapped on top, pointing forward
        g.b(RED, 1.90, 2.28, 3.60, 3.74, 0.64, 0.74)
        for y in (3.24, 3.44, 3.64):
            g.b(D, 1.50, 2.68, y, y + 0.03, 0.66, 0.68, flat=True)
        wraps(g, 2.09, 0.0, 0.64, 2.86, 3.08, 1)
        for k, dz in enumerate((-0.30, 0.0, 0.30)):                                  # three kunai fanned forward on the outer side
            kunai(g, (2.78, 3.30 + (0.10 if k == 1 else 0.0), -0.50 + dz * 0.4), (0.08, dz * 0.8, 1.0), 1.40 if k == 1 else 1.15, 0.15, up=(1, 0, 0))
        g.b(RED, 2.70, 2.84, 3.10, 3.70, -0.60, -0.30)
        g.neon(R.at(1), 'S', 2.72, -0.20, 0.20, 3.82, 3.85, t=0.03)

    def upper(g, R):
        g.b(RED, 1.58, 2.38, 4.70, 4.86, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=WRAP, knuckle=STL, palm=D)
    arm(g, R, upper=GI, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=GI, layers=2, skip=('front', 'side', 'crest'))
    # layered dark plates + crimson cord knot on top
    g.b(D, 1.30, 2.80, 6.20, 6.30, -0.72, 0.72)
    g.b(RED, 1.84, 2.24, 6.82, 7.02, -0.20, 0.20)
    ribbon(g, [(2.04, 6.90, 0.20), (2.10, 6.60, 0.60), (2.20, 6.20, 0.78)], w=0.12)
    # giant shuriken on the outer side, facing outward
    shuriken(g, STL, (3.02, 6.30, 0.0), 0.86, 0.07, axis='x', rot=math.pi / 4, hole='Glow' if R.at(1) else None)
    cyl(g, D, (2.94, 6.30, 0.0), 0.16, 0.20, axis='x', n=8)
    if R.at(3):
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            g.st(G, (3.07, 6.30 + 0.30 * math.sin(a), 0.30 * math.cos(a)), (3.07, 6.30 + 0.74 * math.sin(a), 0.74 * math.cos(a)), 0.04, 0.02, up=(1, 0, 0))


def reactor(p, g, R):
    base.reactor(g, R, shell=GI)
    # scroll across the back
    cyl(g, WRAP, (0.0, 3.86, -1.56), 0.22, 1.70, axis='x', n=8)
    for x in (-0.90, 0.90):
        cyl(g, RED, (x, 3.86, -1.56), 0.26, 0.12, axis='x', n=8)
    g.b(RED, -0.08, 0.08, 3.60, 4.10, -1.82, -1.30)
    # sheathed katana diagonally (saya + tsuba + wrapped grip)
    a = Vector((-0.80, 3.60, -1.64)); d = Vector((0.55, 1.0, 0)).normalized()
    g.taper(D, tuple(a), tuple(a + d * 2.30), 0.18, 0.16, 0.16, 0.14, up=(0, 0, 1))      # saya
    g.taper(RED, tuple(a + d * 0.60), tuple(a + d * 0.72), 0.20, 0.18, 0.20, 0.18, up=(0, 0, 1))
    tc = a + d * 2.32
    cyl(g, STL, tuple(tc), 0.20, 0.05, axis='y', n=8)
    g.taper(WRAP, tuple(tc + d * 0.04), tuple(tc + d * 0.80), 0.13, 0.13, 0.12, 0.12, up=(0, 0, 1))
    for k in range(4):
        p0 = tc + d * (0.12 + k * 0.18)
        g.taper(D, tuple(p0), tuple(p0 + d * 0.05), 0.15, 0.15, 0.15, 0.15, up=(0, 0, 1))
    g.b(STL, *sorted(((tc + d * 0.84).x - 0.07, (tc + d * 0.84).x + 0.07)), (tc + d * 0.84).y - 0.07, (tc + d * 0.84).y + 0.07, -1.72, -1.56)
    if R.at(2):
        g.taper(G, tuple(a + d * 0.10), tuple(a + d * 2.20), 0.04, 0.18, 0.04, 0.16, up=(1, 0, 0))
    g.neon(R.at(1), 'K', -1.46, -0.70, 0.70, 5.10, 5.13, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(GI, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    cyl(g, D, (1.12, 5.75, -1.76), 0.26, 0.26, axis='z', n=8)
    angs = (68, 40, 12, -16, -44) if R.at(3) else (60, 25, -10, -40)
    for i, ang in enumerate(angs):
        a = math.radians(ang); d = Vector((math.cos(a), math.sin(a), 0))
        lim = [(3.55 - 1.20) / max(1e-3, math.cos(a))]
        if math.sin(a) > 0: lim.append((7.85 - 5.75) / math.sin(a))
        L = min(2.55, min(lim) - 0.22)
        s = Vector((1.20, 5.75, -1.76 - 0.03 * (i % 2)))
        kunai(g, tuple(s + d * 0.20), tuple(d), L, 0.30, up=(0, 0, 1), t=0.07)
        if i % 2 == 0:                                                            # crimson ribbon from the ring pommel
            ribbon(g, [tuple(s + d * 0.10), tuple(s + d * 0.05 + Vector((0.15, -0.50, -0.04))), tuple(s + Vector((0.30, -1.00, -0.06)))], w=0.12)
        if R.at(3):
            g.st(G, tuple(s + d * (L * 0.50) + Vector((0, 0, 0.06))), tuple(s + d * (L * 0.92) + Vector((0, 0, 0.06))), 0.05, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):
        shuriken(g, STL, (0.0, 0.02, 0.10), 0.64, 0.06, axis='z', rot=math.pi / 4, hole='Glow')
        kunai(g, (-0.50, -0.50, -0.10), (1, 1, 0), 1.30, 0.14, up=(0, 0, 1), t=0.05)
        kunai(g, (0.50, -0.50, -0.14), (-1, 1, 0), 1.30, 0.14, up=(0, 0, 1), t=0.05)
    corebase.cube(g, R, body=GI, heart=heart, skip=('crown',))
    # crown: headband knot with two flowing tails (meches)
    g.b(RED, -0.40, 0.40, 0.94, 1.08, -0.40, 0.40)
    ribbon(g, bezier((0.10, 1.06, -0.20), (0.40, 1.40, -0.40), (0.70, 1.50, -0.20), n=3), w=0.14)
    ribbon(g, bezier((-0.10, 1.06, -0.20), (-0.40, 1.30, -0.40), (-0.66, 1.56, -0.30), n=3), w=0.12)
    g.ring('Ring1', 1.14, 0.06, 0.06, n=12)
    for k in range(4):
        a = k * math.pi / 2
        g.ob('Ring2', (1.14 * math.cos(a), 1.14 * math.sin(a), 0.0), (0.10, 0.10, 0.08), rot=(0, 0, a + math.pi / 4))
