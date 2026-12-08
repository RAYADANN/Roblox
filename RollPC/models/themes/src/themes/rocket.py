# ROCKET — Kernel components (rank 12, tier 2), Overflow core (Fusion Reactor with a tiny retro rocket inside)
# Read: retro space rocket — gloss white hull, fire-red nose cones & fins, navy stripes, round portholes, orange flame.
# Head = nose-cone helmet with a big porthole visor; pads = horizontal booster rockets (nose forward); legs = thruster
# boots with heel nozzles and red fins; forearms = booster tubes with fins; back = twin-engine jetpack with flames;
# wings = swept delta fins with wingtip nozzles.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring
from w5mlib import cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'rocket', 'core': 'reactor',
    'colors': {'Body': (0.95, 0.95, 0.97), 'Body2': (0.90, 0.16, 0.14), 'Body3': (0.14, 0.24, 0.58),
               'Body4': (1.00, 0.58, 0.12), 'Dark': (0.15, 0.16, 0.20), 'Ring1': (0.90, 0.16, 0.14), 'Ring2': (0.14, 0.24, 0.58)},
}
HULL, RED, NAVY, FIRE = 'Body', 'Body2', 'Body3', 'Body4'


def porthole(g, c, r, axis='z', glass='Eyes', depth=0.06):
    ringc(g, NAVY, c, r * 0.72, r, depth, axis=axis, n=10)
    o = {'z': (0, 0, -depth * 0.2), 'x': (-depth * 0.2, 0, 0), 'y': (0, -depth * 0.2, 0)}[axis]
    disc(g, glass, (c[0] + o[0], c[1] + o[1], c[2] + o[2]), r * 0.74, depth * 0.8, axis=axis, n=10)


def booster(g, a, d, L, r, fins=3, nose=RED, flame=False, finr=0.32, fin_rot=0.0, flen=0.30):
    """rocket along direction d from tail a: nozzle, hull, red bands, nose cone, fins (+ flame)"""
    a = Vector(a); d = Vector(d).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    from kitb import octax
    octax(g, D, tuple(a - d * 0.16), tuple(a + d * 0.06), r * 0.86, r * 0.60)        # nozzle bell
    octax(g, HULL, tuple(a + d * 0.04), tuple(a + d * L * 0.70), r, r)
    octax(g, RED, tuple(a + d * L * 0.16), tuple(a + d * L * 0.24), r * 1.04, r * 1.04)
    octax(g, NAVY, tuple(a + d * L * 0.56), tuple(a + d * L * 0.62), r * 1.04, r * 1.04)
    octax(g, nose, tuple(a + d * L * 0.70), tuple(a + d * L), r, r * 0.10)
    for k in range(fins):
        ang = fin_rot + 2 * math.pi * k / fins
        n = s1 * math.cos(ang) + s2 * math.sin(ang)
        q0 = a + d * 0.02 + n * r * 0.8; q1 = a + d * L * 0.30 + n * r * 0.8
        q2 = a - d * 0.10 + n * (r + finr); q3 = a + d * 0.10 + n * (r + finr)
        t = d.cross(n).normalized() * 0.04
        g.hull(RED, [tuple(p + t * s) for p in (q0, q1, q2, q3) for s in (-1, 1)])
    if flame:
        octax(g, FIRE, tuple(a - d * 0.14), tuple(a - d * (0.14 + L * flen)), r * 0.56, 0.02)
        octax(g, G, tuple(a - d * 0.14), tuple(a - d * (0.14 + L * flen * 0.55)), r * 0.34, 0.02)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        g.b(RED, LX - 0.60, LX + 0.60, 2.56, 2.66, -0.54, 0.54)
        g.b(NAVY, LX - 0.60, LX + 0.60, 2.30, 2.36, -0.54, 0.54)

    def knee(g, R):
        porthole(g, (LX, 2.00, 0.50), 0.18)

    def shin(g, R):                                                               # fuel-tank shin with stripes
        octcol(g, HULL, LX, 0.0, 0.58, 1.10, 1.86)
        octcol(g, RED, LX, 0.0, 0.61, 1.70, 1.80)
        octcol(g, NAVY, LX, 0.0, 0.61, 1.22, 1.28)
        g.neon(R.at(1), 'F', 0.58, LX - 0.20, LX + 0.20, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                               # thruster boot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.14, -0.80, 0.96)
        g.b(HULL, LX - 0.58, LX + 0.58, 0.14, 0.78, -0.70, 0.40)
        g.taper(HULL, (LX, 0.40, 0.36), (LX, 0.30, 1.00), 1.10, 0.50, 0.90, 0.36, up=(0, 1, 0))
        g.b(RED, LX - 0.60, LX + 0.60, 0.58, 0.66, -0.72, 0.44)
        octax_ = __import__('kitb').octax
        octax_(g, D, (LX, 0.44, -0.70), (LX, 0.40, -1.00), 0.24, 0.32)              # heel nozzle
        if R.at(2):
            octax_(g, FIRE, (LX, 0.40, -1.00), (LX, 0.34, -1.40), 0.22, 0.02)
        g.hull(RED, [(LX + 0.58 + dx, y, z) for dx in (0.0, 0.05) for (y, z) in ((0.14, -0.70), (0.78, -0.40), (0.78, 0.20), (0.14, 0.40), (0.40, -0.90))])
        porthole(g, (LX + 0.64, 0.46, -0.10), 0.12, axis='x')
    leg(g, R, thigh=HULL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=HULL, chest=HULL, belly=HULL, skip=('pecs',))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(HULL, x0, x1, 4.66, 5.64, 0.70, 0.84)
        porthole(g, (sx * 1.09, 5.20, 0.86), 0.24)
        g.b(RED, x0, x1, 4.66, 4.78, 0.70, 0.88)
        g.neon(R.at(2), 'F', 0.88, x0 + 0.10, x1 - 0.10, 5.56, 5.59, t=0.02)
    g.b(NAVY, -1.18, 1.18, 3.94, 4.06, -0.84, 0.66)
    g.b(RED, -0.86, 0.86, 3.30, 3.40, -0.58, 0.48)
    for sx in (-1, 1):                                                            # side fins on the ribs
        g.hull(RED, [(sx * (1.48 + dx), y, z) for dx in (0.0, 0.05 * sx) for (y, z) in ((4.10, 0.10), (5.30, 0.10), (4.10, -0.70), (4.60, -0.80))])


def head(p, g, R):
    base.neck(g, R)
    octcol(g, HULL, 0.0, 0.0, 0.70, 6.12, 7.04, rz=0.68)                         # hull band
    octcone(g, HULL, 0.0, 0.0, 0.70, 0.46, 7.04, 7.54)                           # ogive
    octcone(g, RED, 0.0, 0.0, 0.47, 0.08, 7.54, 8.10)                             # red nose cone
    octcol(g, NAVY, 0.0, 0.0, 0.73, 6.12, 6.22, rz=0.71)
    octcol(g, RED, 0.0, 0.0, 0.72, 6.98, 7.06, rz=0.70)
    porthole(g, (0.0, 6.62, 0.70), 0.34)                                           # big porthole visor
    for sx in (-1, 1):                                                            # rivets + little side fins
        g.hull(RED, [(sx * (0.68 + dx), y, z) for dx in (0.0, 0.05 * sx) for (y, z) in ((6.20, 0.20), (6.90, 0.0), (6.20, -0.40), (6.00, -0.20))])
        g.b(NAVY, sx * 0.40 - 0.05, sx * 0.40 + 0.05, 7.10, 7.40, 0.48, 0.58)
    if R.at(2):
        g.b(G, -0.04, 0.04, 7.60, 7.90, 0.24, 0.30)


def arms(p, g, R):
    def upper(g, R):
        g.b(RED, 1.58, 2.38, 4.80, 4.90, -0.44, 0.44)

    def fore(g, R):                                                               # booster tube along the forearm
        octcol(g, HULL, 2.09, 0.0, 0.62, 2.84, 3.96)
        octcol(g, RED, 2.09, 0.0, 0.65, 3.80, 3.90)
        octcol(g, NAVY, 2.09, 0.0, 0.65, 3.00, 3.06)
        g.hull(RED, [(x, y, z) for (x, y) in ((2.70, 3.90), (2.70, 3.06), (3.06, 3.66), (3.06, 2.96)) for z in (-0.04, 0.04)])
        g.hull(RED, [(x, y, z) for (z, y) in ((-0.62, 3.90), (-0.62, 3.06), (-0.98, 3.66), (-0.98, 2.96)) for x in (2.05, 2.13)])
        porthole(g, (2.09, 3.40, 0.62), 0.16)
        g.neon(R.at(2), 'S', 2.71, -0.20, 0.20, 3.38, 3.42, t=0.03)

    def fist(g, R):
        block_fist(g, R, shell=HULL, knuckle=RED, palm=D)
    arm(g, R, upper=HULL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=HULL, layers=1, skip=('front', 'side', 'crest'))
    booster(g, (2.06, 6.86, -0.98), (0, 0, 1), 2.16, 0.38, fins=3, flame=R.at(2), finr=0.26, fin_rot=math.pi / 2)
    g.b(D, 1.82, 2.30, 6.40, 6.56, -0.50, 0.50)                                   # mount saddle
    g.neon(R.at(1), 'F', 0.78, 1.50, 2.62, 6.04, 6.08, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=HULL)
    for sx in (-1, 1):                                                            # twin engines, nose up
        booster(g, (sx * 0.52, 4.02, -1.56), (0, 1, 0), 2.46, 0.30, fins=2, flame=True, finr=0.22,
                fin_rot=math.pi / 2, flen=0.14)
    g.b(NAVY, -0.90, 0.90, 4.60, 4.72, -1.70, -1.40)
    g.b(D, -0.20, 0.20, 4.00, 5.20, -1.50, -1.40)
    g.neon(R.at(2), 'K', -1.50, -0.04, 0.04, 4.10, 5.10, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    poly = [(1.10, 5.20), (1.10, 6.20), (3.30, 5.10), (3.30, 4.70), (2.20, 4.80)]
    g.hull(HULL, [(x, y, z + s) for (x, y) in poly for s in (-0.06, 0.06)])
    g.hull(RED, [(x, y, z + s) for (x, y) in ((2.70, 5.48), (3.30, 5.10), (3.30, 4.70), (2.70, 4.76)) for s in (-0.08, 0.08)])
    g.st(NAVY, (1.20, 5.78, z + 0.07), (2.60, 5.20, z + 0.07), 0.12, 0.03)
    # vertical tail fin rising from the wing
    g.hull(RED, [(1.90 + dx, y, z + s) for (dx, y) in ((0.0, 5.60), (0.70, 5.20), (0.70, 6.90), (0.30, 7.10)) for s in (-0.05, 0.05)])
    g.b(HULL, 2.30, 2.62, 6.40, 6.90, z - 0.06, z + 0.06)
    octax_ = __import__('kitb').octax
    octax_(g, D, (3.10, 4.86, z), (3.10, 4.52, z), 0.16, 0.22)                    # wingtip nozzle (down)
    if R.at(2):
        octax_(g, FIRE, (3.10, 4.52, z), (3.10, 4.06, z), 0.18, 0.02)
    g.neon(R.at(1), 'F', z + 0.06, 1.60, 2.20, 5.40, 5.44, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny rocket inside the reactor drum
        booster(g, (0.0, -0.60, 0.0), (0, 1, 0), 1.30, 0.24, fins=3, flame=False, finr=0.16)
        octcone(g, 'Glow', 0.0, 0.0, 0.16, 0.02, -0.96, -0.74)
    corebase.reactor(g, R, body=HULL, heart=heart)
    corebase.reactor_ring(g, R)
