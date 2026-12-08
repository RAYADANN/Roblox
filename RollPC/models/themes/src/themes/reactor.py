# REACTOR — Bricked components (rank 21, tier 3), Bricked core (Fusion Reactor with a radiation trefoil heart)
# Read: NUCLEAR REACTOR — hazmat yellow + black hazard stripes, concrete cooling towers, steel pressure vessels,
# radiation trefoils, glowing fuel rods (Cherenkov glow = core energy colour).
# Head = steel containment dome with a trefoil and a wide visor; pads = concrete cooling towers (hyperboloid) venting
# glow; legs = hazard-striped steel with coolant pipes + heavy toe-capped boots; forearms = fuel-rod bundles;
# chest = trefoil pecs + hazard pelvis; back = pressure vessel with control rods; wings = fanned fuel rods with radiator
# fins. Tier 3.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4llib import cyl, ringc, ball, rbox, trefoil

THEME = {
    'name': 'reactor', 'core': 'reactor',
    'colors': {'Body': (0.97, 0.78, 0.10), 'Body2': (0.70, 0.71, 0.68), 'Body3': (0.40, 0.45, 0.52),
               'Body4': (0.92, 0.93, 0.91), 'Dark': (0.12, 0.12, 0.13), 'Ring1': (0.97, 0.78, 0.10), 'Ring2': (0.40, 0.45, 0.52)},
}
YEL, CON, STL, WHT = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def tower(g, cx, cz, r, y0, y1, n=5, kind=CON, waist=0.72, rz=None):
    """hyperboloid cooling tower made of stacked octagonal frusta"""
    rz = r if rz is None else rz
    def rad(t): return r * (waist + (1 - waist) * ((2 * t - 1.25) ** 2) / 1.5625) if t < 0.62 else r * (waist + (1 - waist) * 0.55 * ((t - 0.62) / 0.38) ** 2)
    prev = None
    for i in range(n + 1):
        t = i / n; y = y0 + (y1 - y0) * t; rr = rad(t)
        if prev:
            pts = []
            for (yy, r2) in (prev, (y, rr)):
                for k in range(8):
                    a = PI / 8 + 2 * PI * k / 8
                    pts.append((cx + r2 * math.cos(a), yy, cz + r2 / r * rz * math.sin(a)))
            g.hull(kind, pts)
        prev = (y, rr)
    return rad


def rod(g, a, b, r=0.09, glow=True):
    """fuel rod: steel sleeve, glowing core window, white cap"""
    a, b = Vector(a), Vector(b); d = b - a
    g.taper(STL, tuple(a), tuple(b - d * 0.08), r * 2, r * 2, r * 2, r * 2)
    if glow:
        g.taper(G, tuple(a + d * 0.18), tuple(a + d * 0.80), r * 2.12, r * 0.8, r * 2.12, r * 0.8)
    g.taper(WHT, tuple(b - d * 0.10), tuple(b), r * 2.2, r * 2.2, r * 1.6, r * 1.6)


def hz(g, face, pl, u0, u1, v0, v1, n, sym=False):
    g.hazard(face, pl, u0, u1, v0, v1, n, k1=YEL, k2=D, sym=sym)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, STL, LX, 0.0, 0.58, 1.10, 1.86)
        hz(g, 'F', 0.58, LX - 0.44, LX + 0.44, 1.56, 1.80, 4)
        for z in (-0.30, 0.18):                                                       # coolant pipes on the outer side
            cyl(g, WHT, (LX + 0.66, 1.48, z), 0.08, 0.80, axis='y', n=6)
        g.b(D, LX + 0.58, LX + 0.78, 1.30, 1.40, -0.40, 0.28)
        g.neon(True, 'F', 0.58, LX - 0.06, LX + 0.06, 1.16, 1.50, t=0.04)

    def foot(g, R):                                                                   # heavy boot with yellow toe cap
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.90, 1.16)
        g.b(STL, LX - 0.60, LX + 0.60, 0.16, 0.78, -0.82, 0.40)
        rbox(g, YEL, LX - 0.62, LX + 0.62, 0.16, 0.66, 0.30, 1.14, c=0.14)
        hz(g, 'F', 1.14, LX - 0.50, LX + 0.50, 0.24, 0.40, 3)
        g.b(D, LX - 0.64, LX + 0.64, 0.66, 0.72, -0.84, 0.42)
        g.neon(True, 'S', LX + 0.60, -0.60, 0.20, 0.44, 0.48, t=0.03)

    def knee(g, R):
        trefoil(g, 'F', 0.46, LX, 2.00, 0.24, k1=YEL, k2=D)
        g.spike(STL, (LX + 0.40, 2.00, 0.20), (LX + 0.80, 2.10, 0.0), 0.20, 0.16, up=(0, 1, 0)) if R.at(3) else None

    def thigh(g, R):
        hz(g, 'S', LX + 0.58, -0.46, 0.46, 2.20, 2.40, 4)
    leg(g, R, thigh=STL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=YEL, chest=STL, belly=STL, skip=('pecs',))
    for sx in (-1, 1):
        g.b(STL, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.66, 0.62, 0.72)
        trefoil(g, 'F', 0.72, sx * 1.08, 5.16, 0.30, k1=YEL, k2=D)
        cyl(g, WHT, (sx * 1.56, 4.60, 0.30), 0.08, 1.30, axis='y', n=6)                  # side coolant pipes
    hz(g, 'F', 0.66, -1.00, 1.00, 2.84, 3.04, 10)
    g.b(G, -0.80, 0.80, 3.98, 4.02, 0.46, 0.50)
    g.neon(True, 'F', 0.72, 0.80, 1.40, 4.72, 4.75, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    octcol(g, STL, 0.0, -0.02, 0.70, 6.10, 6.96, rz=0.66)                              # vessel base
    octcol(g, D, 0.0, -0.02, 0.74, 6.86, 6.98, rz=0.70)
    ball(g, WHT, (0.0, 6.98, -0.02), (0.70, 0.84, 0.66), n=10)                          # containment dome
    ringc(g, YEL, (0.0, 7.30, -0.02), 0.58, 0.64, 0.10, axis='y', n=10)
    trefoil(g, 'F', 0.64, 0.0, 7.30, 0.24, k1=YEL, k2=D)
    g.b(D, -0.60, 0.60, 6.40, 6.74, 0.62, 0.72)                                       # wide visor
    g.b('Eyes', -0.52, 0.52, 6.48, 6.66, 0.70, 0.76)
    hz(g, 'F', 0.66, -0.56, 0.56, 6.16, 6.30, 5)
    for sx in (-1, 1):                                                                # side vents
        cyl(g, STL, (sx * 0.78, 6.50, 0.0), 0.16, 0.20, axis='x', n=8)
        g.b(G, *sorted((sx * 0.86, sx * 0.90)), 6.42, 6.58, -0.06, 0.06)
    cyl(g, STL, (0.0, 7.86, -0.02), 0.10, 0.12, axis='y', n=6)
    ball(g, G, (0.0, 7.98, -0.02), 0.09, n=6)
    g.neon(True, 'F', 0.72, -0.40, 0.40, 6.36, 6.38, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                                  # fuel-rod bundle bracer
        g.b(STL, 1.46, 2.72, 2.84, 3.06, -0.60, 0.60)
        g.b(STL, 1.46, 2.72, 3.76, 3.96, -0.60, 0.60)
        g.b(D, 1.62, 2.56, 3.06, 3.76, -0.42, 0.42)
        for (x, z) in ((1.66, 0.50), (2.09, 0.52), (2.52, 0.50), (2.64, 0.14), (2.64, -0.24), (1.66, -0.50), (2.09, -0.52), (2.52, -0.50)):
            rod(g, (x, 2.92, z), (x, 3.90, z), r=0.11)
        hz(g, 'S', 2.72, -0.56, 0.56, 3.78, 3.94, 4)
        g.b(YEL, 2.72, 2.80, 2.86, 3.04, -0.60, 0.60)

    def upper(g, R):
        trefoil(g, 'S', 2.36, 0.0, 4.70, 0.24, k1=YEL, k2=D)

    def fist(g, R):
        block_fist(g, R, shell=STL, knuckle=YEL, palm=D)
    arm(g, R, upper=YEL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=YEL, layers=1, skip=('front', 'side', 'crest', 'back'))
    hz(g, 'S', 2.84, -0.72, 0.72, 5.66, 5.86, 6)
    tower(g, 2.06, 0.0, 0.70, 6.36, 7.42, n=6)                                          # concrete cooling tower
    ringc(g, D, (2.06, 6.44, 0.0), 0.62, 0.72, 0.08, axis='y', n=8)
    ringc(g, YEL, (2.06, 7.30, 0.0), 0.50, 0.56, 0.08, axis='y', n=8)
    for k in range(3):                                                                # glow venting from the top
        a = k * 2 * PI / 3 + 0.4
        ball(g, G, (2.06 + 0.16 * math.cos(a), 7.40 + 0.06 * k, 0.16 * math.sin(a)), 0.16 - 0.03 * k, n=6)
    g.neon(True, 'F', 0.76, 1.40, 2.66, 5.68, 5.72, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=YEL)
    # pressure vessel with a glowing core window and control rods sticking up
    octcol(g, STL, 0.0, -1.50, 0.80, 3.60, 5.70, rz=0.46)
    for y in (3.80, 5.40):
        octcol(g, D, 0.0, -1.50, 0.84, y, y + 0.12, rz=0.50)
    g.b(D, -0.40, 0.40, 3.98, 5.30, -1.98, -1.90)
    for i in range(3):
        g.b(G, -0.30 + i * 0.22, -0.18 + i * 0.22, 4.06, 5.22, -2.00, -1.96)
    hz(g, 'K', -1.92, -0.76, 0.76, 3.64, 3.78, 7)
    for (x, h) in ((-0.48, 6.60), (-0.16, 6.78), (0.16, 6.70), (0.48, 6.52)):
        rod(g, (x, 5.60, -1.50), (x, h, -1.50), r=0.08)
    trefoil(g, 'K', -1.96, 0.62, 4.70, 0.18, k1=YEL, k2=D) if False else None
    for sx in (-1, 1):                                                                # coolant loop pipes
        g.chain(WHT, [(sx * 0.80, 5.10, -1.50), (sx * 1.10, 5.10, -1.30), (sx * 1.10, 3.90, -1.30), (sx * 0.80, 3.90, -1.50)], 0.08, 0.08,
                kinds=(WHT, WHT, YEL))
    g.neon(True, 'K', -1.40, -0.30, 0.30, 3.70, 3.73, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.74
    root = Vector((1.10, 5.70, z))
    tips = [(1.96, 7.70), (2.76, 7.36), (3.22, 6.56), (3.20, 5.46)]
    for (tx, ty) in tips:                                                             # fanned fuel rods
        rod(g, tuple(root + (Vector((tx, ty, z)) - root) * 0.18), (tx, ty, z), r=0.11)
    for i in range(4):                                                                # radiator fins between the rods
        f = 0.45 + i * 0.13
        p0 = root + (Vector((tips[0][0], tips[0][1], z)) - root) * f
        p1 = root + (Vector((tips[3][0], tips[3][1], z)) - root) * f
        g.st(WHT if i % 2 else CON, tuple(p0 + Vector((0, 0, -0.06))), tuple(p1 + Vector((0, 0, -0.06))), 0.10, 0.04)
    rbox(g, YEL, 0.90, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)
    trefoil(g, 'K', -1.86, 1.15, 5.85, 0.20, k1=YEL, k2=D)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                  # glowing rod bundle behind a trefoil
        g.hull(G, [(0.38 * math.cos(a), y, 0.38 * math.sin(a)) for a in [PI / 8 + k * PI / 4 for k in range(8)] for y in (-0.78, 0.78)])
        for y in (-0.48, 0.48):
            ringc(g, STL, (0.0, y, 0.0), 0.38, 0.46, 0.10, axis='y', n=8)
        trefoil(g, 'F', 0.40, 0.0, 0.0, 0.32, k1=YEL, k2=D)
    corebase.reactor(g, R, body=YEL, heart=heart)
    corebase.reactor_ring(g, R)
