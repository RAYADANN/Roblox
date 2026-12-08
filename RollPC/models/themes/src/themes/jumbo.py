# JUMBO — Bluescreen components (rank 20, tier 3), Bluescreen core (Gyro gate around a royal elephant head)
# Read: royal circus / parade elephant — blue-grey wrinkled hide, ivory tusks + toenails, raspberry caparison
# with gold fringe and jewels. Head = elephant face with raised trumpeting trunk, tusks, gold headdress;
# pads = gold-domed howdah pavilions (chhatri) with tassels; legs = thick pillar legs with round ivory-nailed feet and
# gold anklets; forearms = wrinkled hide with gold bangles + forward ivory tusk blade; back = circus drum with a star
# + little tufted tail; wings = huge flying "Dumbo" ears. Tier 3: big silhouette, lots of gold, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ringc, ball, horn, bezier, star

THEME = {
    'name': 'jumbo', 'core': 'gyro',
    'colors': {'Body': (0.50, 0.55, 0.66), 'Body2': (0.80, 0.20, 0.40), 'Body3': (1.00, 0.78, 0.22),
               'Body4': (0.97, 0.93, 0.80), 'Dark': (0.12, 0.12, 0.17), 'Ring1': (1.00, 0.78, 0.22), 'Ring2': (0.80, 0.20, 0.40)},
}
HIDE, CAP, GOLD, IVO = 'Body', 'Body2', 'Body3', 'Body4'


def wrinkles(g, face, pl, u0, u1, v0, v1, n, t=0.03):
    for i in range(n):
        v = v0 + (v1 - v0) * (i + 0.5) / n
        g.f(D, face, pl, u0 + 0.04 * (i % 2), u1 - 0.04 * ((i + 1) % 2), v - 0.015, v + 0.015, 0, t, flat=True)


def fringe(g, x0, x1, y, z, n, L=0.16, kind=GOLD):
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        g.b(kind, x - 0.035, x + 0.035, y - L, y, z, z + 0.05, flat=True)
        g.b(kind, x - 0.055, x + 0.055, y - L - 0.06, y - L + 0.02, z - 0.01, z + 0.06)


def tassel(g, x, y, z, L=0.30, kind=GOLD, glow=False):
    g.b(D, x - 0.02, x + 0.02, y - L * 0.4, y, z - 0.02, z + 0.02)
    g.hull(kind, [(x - 0.04, y - L * 0.4, z - 0.04), (x + 0.04, y - L * 0.4, z + 0.04), (x - 0.04, y - L * 0.4, z + 0.04), (x + 0.04, y - L * 0.4, z - 0.04),
                  (x - 0.09, y - L, z - 0.09), (x + 0.09, y - L, z + 0.09), (x - 0.09, y - L, z + 0.09), (x + 0.09, y - L, z - 0.09)])
    if glow:
        ball(g, G, (x, y - L * 0.4, z), 0.05, n=6)


def jewel(g, c, r, axis='z', kind=A):
    cyl(g, GOLD, c, r * 1.35, 0.05, axis=axis, n=8)
    o = Vector(c) + Vector({'z': (0, 0, 0.04), 'x': (0.04, 0, 0), '-x': (-0.04, 0, 0), 'y': (0, 0.04, 0)}[axis])
    cyl(g, kind, tuple(o), r, 0.06, axis='x' if axis == '-x' else axis, n=8, r2=r * 0.6)


def tusk(g, a, b, c, r0=0.12, n=6):
    horn(g, IVO, bezier(a, b, c, n=n), r0, 0.02, n=8)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, HIDE, LX, 0.0, 0.68, 1.10, 1.86)
        wrinkles(g, 'F', 0.68, LX - 0.40, LX + 0.40, 1.16, 1.80, 4)
        ringc(g, GOLD, (LX, 1.22, 0.0), 0.60, 0.76, 0.14, axis='y', n=8)            # anklet with bells
        for a in (-0.6, 0.0, 0.6):
            ball(g, GOLD, (LX + 0.78 * math.sin(a), 1.10, 0.78 * math.cos(a)), 0.08, n=6)
        g.neon(R.at(2), 'S', LX + 0.70, -0.40, 0.40, 1.56, 1.60, t=0.03)
        g.neon(R.at(1), 'F', 0.70, LX - 0.30, LX + 0.30, 1.62, 1.66, t=0.03)

    def foot(g, R):                                                                # round pillar foot + ivory toenails
        octcol(g, D, LX, 0.12, 0.84, 0.0, 0.14)
        octcol(g, HIDE, LX, 0.12, 0.80, 0.14, 0.80)
        for a in (-0.75, -0.25, 0.25, 0.75):
            x = LX + 0.72 * math.sin(a); z = 0.12 + 0.72 * math.cos(a)
            g.ob(IVO, (x, 0.30, z + 0.04), (0.14, 0.15, 0.08), rot=(0, a, 0))
        g.neon(R.at(1), 'S', LX + 0.82, -0.40, 0.60, 0.50, 0.54, t=0.03)
        if R.at(3):
            ringc(g, GOLD, (LX, 0.70, 0.12), 0.74, 0.86, 0.10, axis='y', n=8)

    def knee(g, R):                                                                # jewelled gold knee medallion
        g.b(GOLD, LX - 0.34, LX + 0.34, 1.82, 2.20, 0.46, 0.60)
        jewel(g, (LX, 2.01, 0.62), 0.12)
        if R.at(2):
            g.spike(GOLD, (LX, 2.10, 0.62), (LX, 2.50, 0.84), 0.20, 0.12, up=(1, 0, 0))

    def thigh(g, R):                                                               # caparison drape with fringe
        g.b(CAP, LX - 0.64, LX + 0.64, 2.36, 2.80, -0.58, 0.62)
        g.b(GOLD, LX - 0.66, LX + 0.66, 2.36, 2.44, -0.60, 0.64)
        fringe(g, LX - 0.60, LX + 0.60, 2.36, 0.62, 6)
        wrinkles(g, 'S', LX + 0.60, -0.40, 0.40, 2.16, 2.34, 2)
    leg(g, R, thigh=HIDE, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=HIDE, chest=HIDE, belly=HIDE, skip=('abs', 'pecs'))
    # caparison blanket over the belly with gold border, fringe and jewels
    g.b(CAP, -0.96, 0.96, 3.24, 3.96, -0.62, 0.56)
    g.b(GOLD, -0.98, 0.98, 3.86, 3.98, -0.64, 0.58)
    fringe(g, -0.90, 0.90, 3.26, 0.56, 9)
    for x in (-0.52, 0.0, 0.52):
        jewel(g, (x, 3.58, 0.56), 0.10)
    # gold chest chains + wrinkled pecs
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.76, sx * 1.40))
        g.b(HIDE, x0, x1, 4.70, 5.62, 0.70, 0.80)
        wrinkles(g, 'F', 0.80, x0 + 0.06, x1 - 0.06, 4.76, 5.56, 4)
        g.chain(GOLD, [(sx * 0.74, 5.70, 0.84), (sx * 1.10, 5.20, 0.86), (sx * 1.40, 4.70, 0.82)], 0.05, 0.05)
    tassel(g, -1.40, 4.70, 0.86, glow=R.at(3)); tassel(g, 1.40, 4.70, 0.86, glow=R.at(3))
    g.neon(R.at(1), 'F', 0.57, -0.90, 0.90, 3.80, 3.83, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # big domed elephant skull
    g.b(HIDE, -0.70, 0.70, 6.10, 7.10, -0.60, 0.56)
    g.b(HIDE, -0.60, 0.60, 7.10, 7.38, -0.50, 0.44)
    g.b(HIDE, -0.44, 0.44, 7.38, 7.50, -0.40, 0.30)
    g.b(HIDE, -0.52, 0.52, 6.30, 7.00, 0.56, 0.70)                                  # forehead/face plate
    for sx in (-1, 1):                                                             # eyes + small side ears
        g.b(D, *sorted((sx * 0.24, sx * 0.52)), 6.66, 6.86, 0.70, 0.73)
        g.b('Eyes', *sorted((sx * 0.30, sx * 0.46)), 6.70, 6.82, 0.72, 0.76)
        g.hull(HIDE, [(sx * 0.70, 6.30, -0.20), (sx * 0.70, 7.10, -0.20), (sx * 0.70, 6.30, 0.20), (sx * 0.70, 7.10, 0.20),
                      (sx * 1.00, 6.24, -0.10), (sx * 1.04, 7.18, -0.10), (sx * 1.00, 6.24, 0.06), (sx * 1.04, 7.18, 0.06)])
        g.hull(CAP, [(sx * 0.76, 6.40, 0.21), (sx * 0.76, 7.00, 0.21), (sx * 0.98, 6.36, 0.07), (sx * 0.98, 7.06, 0.07),
                     (sx * 0.76, 6.40, 0.24), (sx * 0.76, 7.00, 0.24)])
        # tusks curving forward/up
        tusk(g, (sx * 0.34, 6.36, 0.62), (sx * 0.46, 6.10, 1.10), (sx * 0.50, 6.52, 1.34), r0=0.11)
    # raised trumpeting trunk (rings of wrinkles)
    pts = bezier((0.0, 6.60, 0.66), (0.0, 5.90, 1.46), (0.0, 7.56, 1.66), n=8)
    horn(g, HIDE, pts, 0.30, 0.15, n=8, kinds=(HIDE, HIDE, D))
    cyl(g, D, (0.0, 7.60, 1.66), 0.15, 0.08, axis='y', n=8)
    cyl(g, CAP, (0.0, 7.64, 1.66), 0.09, 0.04, axis='y', n=8)
    # gold headdress: forehead plate, jewel, tassels, crown
    g.hull(GOLD, [(-0.46, 7.00, 0.71), (0.46, 7.00, 0.71), (0.0, 6.40, 0.71), (-0.46, 7.00, 0.76), (0.46, 7.00, 0.76), (0.0, 6.40, 0.76),
                  (-0.30, 7.24, 0.70), (0.30, 7.24, 0.70)])
    jewel(g, (0.0, 6.86, 0.78), 0.12)
    for x in (-0.36, 0.36):
        tassel(g, x, 6.96, 0.78, L=0.26)
    g.b(GOLD, -0.56, 0.56, 7.34, 7.44, -0.46, 0.40)
    for k, x in enumerate((-0.40, -0.20, 0.0, 0.20, 0.40)):
        h = 0.30 if k == 2 else 0.18
        g.spike(GOLD, (x, 7.42, 0.0), (x, 7.42 + h + (0.12 if R.at(3) and k == 2 else 0), 0.0), 0.14, 0.14)
    if R.at(3):
        ball(g, G, (0.0, 7.90, 0.0), 0.08, n=6)
    g.neon(R.at(1), 'F', 0.70, -0.40, 0.40, 6.22, 6.26, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, HIDE, 2.09, 0.0, 0.66, 2.84, 3.96)
        wrinkles(g, 'F', 0.66, 1.70, 2.48, 3.30, 3.90, 3)
        for y in (2.92, 3.14):                                                     # gold bangles
            ringc(g, GOLD, (2.09, y, 0.0), 0.62, 0.74, 0.12, axis='y', n=8)
        jewel(g, (2.09, 3.03, 0.76), 0.08)
        # ivory tusk blade along the outer side, pointing forward
        tusk(g, (2.78, 3.60, -0.40), (2.96, 3.40, 0.40), (2.90, 3.70, 1.20), r0=0.14)
        g.b(GOLD, 2.70, 2.90, 3.44, 3.76, -0.50, -0.28)
        g.neon(R.at(1), 'F', 0.68, 1.70, 2.48, 3.22, 3.25, t=0.03)
        g.neon(R.at(3), 'S', 2.76, -0.20, 0.20, 3.60, 3.64, t=0.03)

    def upper(g, R):
        g.b(CAP, 1.56, 2.40, 4.70, 5.00, -0.44, 0.44)
        fringe(g, 1.60, 2.36, 4.70, 0.44, 4, L=0.12)

    def fist(g, R):
        block_fist(g, R, shell=HIDE, knuckle=IVO, palm=D)
    arm(g, R, upper=HIDE, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=HIDE, layers=1, skip=('front', 'crest'))
    g.b(CAP, 1.18, 2.88, 5.96, 6.42, -0.80, 0.80)
    g.b(GOLD, 1.18, 2.88, 5.62, 5.72, -0.80, 0.80)
    fringe(g, 1.24, 2.84, 5.62, 0.78, 8, L=0.14)
    # howdah pavilion: gold deck, 4 posts, raspberry onion dome, gold finial
    c = (2.04, 0.0)
    g.b(GOLD, 1.30, 2.78, 6.40, 6.50, -0.70, 0.70)
    for (dx, dz) in ((-0.60, -0.56), (0.60, -0.56), (-0.60, 0.56), (0.60, 0.56)):
        octcol(g, GOLD, c[0] + dx, dz, 0.06, 6.50, 6.90)
    g.b(GOLD, 1.36, 2.72, 6.90, 6.98, -0.66, 0.66)
    octcone(g, CAP, c[0], 0.0, 0.60, 0.62, 6.98, 7.06)
    octcone(g, CAP, c[0], 0.0, 0.62, 0.36, 7.06, 7.20)
    octcone(g, CAP, c[0], 0.0, 0.36, 0.05, 7.20, 7.32)
    g.spike(GOLD, (c[0], 7.28, 0.0), (c[0], 7.52, 0.0), 0.10, 0.10)
    for (dx, dz) in ((-0.66, 0.62), (0.66, 0.62), (-0.66, -0.62), (0.66, -0.62)):
        tassel(g, c[0] + dx, 6.98, dz, L=0.26, glow=R.at(3))
    g.b(D, 1.80, 2.28, 6.52, 6.84, -0.10, 0.10)                                     # little seat/lantern inside
    g.b(G if R.at(2) else GOLD, 1.90, 2.18, 6.58, 6.78, -0.06, 0.06)
    g.neon(R.at(2), 'F', 0.71, 1.34, 2.74, 6.44, 6.48, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=HIDE)
    # circus drum (axis along Z, facing back) with zig-zag gold rope + ivory drumhead with a star
    cz = -1.56
    cyl(g, CAP, (0.0, 4.70, cz), 0.98, 0.52, axis='z', n=12)
    for z in (cz - 0.27, cz + 0.27):
        ringc(g, GOLD, (0.0, 4.70, z), 0.92, 1.04, 0.08, axis='z', n=12)
    for k in range(12):                                                            # zig-zag rope
        a0 = 2 * math.pi * k / 12; a1 = a0 + math.pi / 6
        p0 = (1.00 * math.cos(a0), 4.70 + 1.00 * math.sin(a0), cz - 0.22)
        p1 = (1.00 * math.cos(a1), 4.70 + 1.00 * math.sin(a1), cz + 0.22)
        g.st(GOLD, p0, p1, 0.06, 0.06)
    cyl(g, IVO, (0.0, 4.70, cz - 0.27), 0.86, 0.04, axis='z', n=12)
    star(g, GOLD if not R.at(2) else G, (0.0, 4.70, cz - 0.31), 0.20, 0.56, 5, 0.04, axis='z', rot=math.pi / 2)
    # little tail with a tuft
    horn(g, HIDE, [(0.0, 3.64, -1.20), (0.10, 3.30, -1.40), (0.16, 3.00, -1.44)], 0.07, 0.04)
    ball(g, D, (0.17, 2.90, -1.44), 0.10, n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(HIDE, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    # giant flying elephant ear (outer hide, raspberry inner, gold rim, glowing veins at T3)
    z = -1.76
    outline = [(1.10, 7.00), (1.70, 7.80), (2.60, 7.85), (3.30, 7.30), (3.55, 6.30), (3.40, 5.20), (2.90, 4.50), (2.20, 4.40), (1.50, 4.90), (1.10, 5.60)]
    g.hull(HIDE, [(x, y, z + s) for (x, y) in outline for s in (-0.05, 0.05)])
    cx, cy = 2.30, 6.10
    inner = [(cx + (x - cx) * 0.78, cy + (y - cy) * 0.78) for (x, y) in outline]
    g.hull(CAP, [(x, y, z - 0.05 - s) for (x, y) in inner for s in (0.0, 0.03)])  # inner side faces the back
    g.hull(CAP, [(x, y, z + 0.05 + s) for (x, y) in inner for s in (0.0, 0.03)])
    for (a, b) in zip(outline, outline[1:]):                                       # gold rim
        g.st(GOLD, (a[0], a[1], z), (b[0], b[1], z), 0.08, 0.13)
    for (x, y) in ((2.40, 7.70), (3.30, 6.60), (2.90, 4.70)):                       # veins
        g.st(G if R.at(3) else D, (1.30, 6.00, z + 0.09), (cx + (x - cx) * 0.75, cy + (y - cy) * 0.75, z + 0.09), 0.05, 0.02)
    for (x, y) in ((1.90, 7.75), (3.45, 5.80), (2.20, 4.42)):
        jewel(g, (x, y, z + 0.08), 0.08)
    if R.at(3):
        tassel(g, 2.55, 4.45, z, L=0.34, glow=True)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                # mini royal elephant head
        ball(g, HIDE, (0.0, 0.12, 0.0), (0.42, 0.40, 0.36), n=10)
        for sx in (-1, 1):
            g.hull(HIDE, [(sx * 0.30, -0.10, -0.06), (sx * 0.30, 0.40, -0.06), (sx * 0.62, -0.16, -0.02), (sx * 0.66, 0.46, -0.02),
                          (sx * 0.30, -0.10, 0.02), (sx * 0.30, 0.40, 0.02), (sx * 0.62, -0.16, 0.04), (sx * 0.66, 0.46, 0.04)])
            g.b('Eyes', *sorted((sx * 0.12, sx * 0.24)), 0.18, 0.26, 0.34, 0.38)
            tusk(g, (sx * 0.16, -0.06, 0.30), (sx * 0.22, -0.30, 0.52), (sx * 0.24, -0.10, 0.66), r0=0.05, n=4)
        horn(g, HIDE, bezier((0.0, 0.02, 0.32), (0.0, -0.50, 0.50), (0.0, -0.30, 0.74), n=5), 0.10, 0.06)
        g.hull(GOLD, [(-0.20, 0.42, 0.30), (0.20, 0.42, 0.30), (0.0, 0.14, 0.38), (-0.20, 0.42, 0.34), (0.20, 0.42, 0.34), (0.0, 0.14, 0.42)])
        ball(g, G, (0.0, 0.34, 0.40), 0.06, n=6)
    corebase.gyro(g, R, body=CAP, heart=heart)
    g.ring('Ring1', 0.92, 0.14, 0.14, n=12)
    for k in range(8):
        a = k * math.pi / 4
        g.ob('Ring2', (1.02 * math.cos(a), 1.02 * math.sin(a), 0.0), (0.07, 0.07, 0.10), rot=(0, 0, a))
    g.ring('Ring2', 0.68, 0.05, 0.06, n=12)
