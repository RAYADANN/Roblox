# TRIAD — Encrypted components (rank 8, tier 1), Hacked core (Gyro with a spinning 3-blade propeller in a triangle)
# Read: TRI-ROTOR DRONE / "rule of three" tech — everything is triangles and 3-blade propellers.
# Teal shell, white triangle armour plates, magenta tri-markings.
# Head = triangular pyramid helmet with one big triangle eye and a 3-blade rotor on top; pads = triangular prism
# pads with a small ducted rotor; legs = triangular shins on tripod feet (3 toes at 120 deg); forearms = 3-sided
# bracers with a triangle shield; fists = 3-prong grabbers; back = three ducted fans in a triangle;
# wings = drone arms ending in ducted 3-blade rotors.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5qlib import cyl, ringc, ball, horn, bezier, rbox

THEME = {
    'name': 'triad', 'core': 'gyro',
    'colors': {'Body': (0.08, 0.60, 0.64), 'Body2': (0.93, 0.95, 0.97), 'Body3': (0.90, 0.20, 0.58),
               'Body4': (0.30, 0.34, 0.40), 'Dark': (0.10, 0.11, 0.14), 'Ring1': (0.93, 0.95, 0.97), 'Ring2': (0.90, 0.20, 0.58)},
}
TEAL, WHITE, MAG, GUN = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def tri(g, kind, c, r, t, axis='z', rot=PI / 2, r2=None):
    """triangular prism (point up by default)"""
    cyl(g, kind, c, r, t, axis=axis, n=3, rot=rot, r2=r2)


def tritag(g, kind, c, r, t=0.04, axis='z', rot=PI / 2):
    """outlined triangle mark: three thin bars"""
    m = {'z': lambda u, v: (c[0] + u, c[1] + v, c[2]), 'x': lambda u, v: (c[0], c[1] + v, c[2] + u),
         'y': lambda u, v: (c[0] + u, c[1], c[2] + v)}[axis]
    P = [(r * math.cos(rot + 2 * PI * i / 3), r * math.sin(rot + 2 * PI * i / 3)) for i in range(3)]
    nrm = {'z': (0, 0, 1), 'x': (1, 0, 0), 'y': (0, 1, 0)}[axis]
    for i in range(3):
        g.st(kind, m(*P[i]), m(*P[(i + 1) % 3]), 0.06, t, up=nrm)


def prop(g, c, r, axis='y', hub=GUN, blade=WHITE, tip=MAG, phase=0.0):
    """3-blade propeller in the plane normal to axis"""
    cyl(g, hub, c, r * 0.20, r * 0.30, axis=axis, n=8)
    for k in range(3):
        a = phase + 2 * PI * k / 3
        u, v = math.cos(a), math.sin(a)
        def M(du, dv, w=0.0):
            x, y, z = c
            if axis == 'y': return (x + du, y + w, z + dv)
            if axis == 'z': return (x + du, y + dv, z + w)
            return (x + w, y + dv, z + du)
        nrm = {'y': (0, 1, 0), 'z': (0, 0, 1), 'x': (1, 0, 0)}[axis]
        a0 = (u * r * 0.16, v * r * 0.16); a1 = (u * r * 0.78, v * r * 0.78); a2 = (u * r, v * r)
        g.taper(blade, M(*a0), M(*a1), r * 0.34, 0.07, r * 0.26, 0.05, up=nrm)
        g.taper(tip, M(*a1), M(*a2), r * 0.26, 0.07, r * 0.12, 0.05, up=nrm)


def duct(g, c, r, axis='y', kind=TEAL, h=0.16):
    ringc(g, kind, c, r, r + 0.10, h, axis=axis, n=12)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        tri(g, WHITE, (LX + 0.62, 2.44, 0.0), 0.30, 0.08, axis='x', rot=PI / 2)
        g.neon(R.at(1), 'S', LX + 0.68, -0.04, 0.04, 2.36, 2.52, t=0.02)

    def shin(g, R):                                                               # triangular shin (point forward)
        tri(g, TEAL, (LX, 1.48, -0.02), 0.66, 0.76, axis='y', rot=PI / 2)
        tri(g, WHITE, (LX, 1.48, 0.14), 0.46, 0.80, axis='y', rot=PI / 2)
        tritag(g, MAG, (LX, 1.48, 0.62), 0.20, axis='z')
        g.neon(R.at(2), 'F', 0.66, LX - 0.03, LX + 0.03, 1.20, 1.76, t=0.03)

    def foot(g, R):                                                               # tripod foot: 3 toes at 120 deg
        cyl(g, GUN, (LX, 0.54, 0.0), 0.36, 0.48, axis='y', n=6)
        for k, a in enumerate((PI / 2, PI / 2 + 2 * PI / 3, PI / 2 - 2 * PI / 3)):
            u, v = math.cos(a), math.sin(a)
            L = 1.05 if k == 0 else 0.80
            g.taper(TEAL, (LX + v * 0.10, 0.40, u * 0.10), (LX + v * L, 0.16, u * L), 0.40, 0.40, 0.26, 0.18, up=(0, 1, 0))
            tri(g, WHITE, (LX + v * L, 0.12, u * L), 0.22, 0.24, axis='y', rot=a)
            g.b(D, LX + v * L - 0.14, LX + v * L + 0.14, 0.0, 0.06, u * L - 0.14, u * L + 0.14)
        g.neon(R.at(1), 'T', 0.78, LX - 0.06, LX + 0.06, -0.06, 0.06, t=0.03)
    leg(g, R, thigh=TEAL, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=TEAL, chest=WHITE, belly=GUN, skip=('pecs',))
    for sx in (-1, 1):                                                            # triangle pec plates (point down)
        tri(g, WHITE, (sx * 1.08, 5.20, 0.76), 0.52, 0.14, axis='z', rot=-PI / 2)
        tri(g, MAG, (sx * 1.08, 5.24, 0.84), 0.24, 0.06, axis='z', rot=-PI / 2)
    tri(g, WHITE, (0.0, 3.60, 0.50), 0.42, 0.12, axis='z', rot=-PI / 2)           # belly triangle
    tritag(g, MAG, (0.0, 3.62, 0.57), 0.26, axis='z', rot=-PI / 2)
    for sx in (-1, 1):                                                            # side tri-fins
        g.hull(MAG, [(sx * 1.48, 5.60, -0.20), (sx * 1.48, 4.70, -0.20), (sx * 1.80, 5.40, -0.50),
                     (sx * 1.48, 5.60, -0.28), (sx * 1.48, 4.70, -0.28), (sx * 1.80, 5.40, -0.56)])
    if R.at(1):
        g.b(G, -0.04, 0.04, 3.40, 3.62, 0.58, 0.61)


def head(p, g, R):
    base.neck(g, R)
    # pyramid helmet: square base -> apex
    g.hull(TEAL, [(-0.70, 6.12, -0.64), (0.70, 6.12, -0.64), (-0.70, 6.12, 0.60), (0.70, 6.12, 0.60),
                  (-0.66, 6.70, -0.60), (0.66, 6.70, -0.60), (-0.66, 6.70, 0.56), (0.66, 6.70, 0.56),
                  (0.0, 7.60, -0.04)])
    # big single triangle eye on the front face
    g.hull(D, [(-0.52, 6.28, 0.62), (0.52, 6.28, 0.62), (0.0, 7.06, 0.40), (-0.52, 6.28, 0.70), (0.52, 6.28, 0.70), (0.0, 7.06, 0.48)])
    g.hull('Eyes', [(-0.34, 6.38, 0.70), (0.34, 6.38, 0.70), (0.0, 6.88, 0.56), (-0.34, 6.38, 0.74), (0.34, 6.38, 0.74), (0.0, 6.88, 0.60)])
    g.b(WHITE, -0.74, 0.74, 6.10, 6.24, -0.68, 0.66)                              # white base band
    for sx in (-1, 1):                                                            # side triangle ear plates
        tri(g, MAG, (sx * 0.74, 6.50, 0.0), 0.30, 0.08, axis='x', rot=PI / 2)
    # rotor mast + 3-blade propeller on top
    cyl(g, GUN, (0.0, 7.70, -0.04), 0.08, 0.26, axis='y', n=6)
    duct(g, (0.0, 7.86, -0.04), 0.74, axis='y', kind=MAG, h=0.12)
    prop(g, (0.0, 7.88, -0.04), 0.72, axis='y')
    g.neon(R.at(1), 'F', 0.66, -0.60, 0.60, 6.17, 6.20, t=0.02)


def arms(p, g, R):
    def upper(g, R):
        tri(g, WHITE, (2.38, 4.70, 0.0), 0.28, 0.06, axis='x', rot=PI / 2)

    def fore(g, R):                                                               # 3-sided bracer + triangle shield
        tri(g, TEAL, (2.09, 3.40, 0.0), 0.78, 1.12, axis='y', rot=PI / 2)
        g.hull(WHITE, [(2.66, 3.96, -0.50), (2.66, 3.96, 0.50), (2.66, 2.90, 0.0),
                       (2.84, 3.90, -0.42), (2.84, 3.90, 0.42), (2.84, 3.00, 0.0)])
        tritag(g, MAG, (2.86, 3.62, 0.0), 0.18, axis='x', rot=-PI / 2)
        g.neon(R.at(1), 'S', 2.86, -0.03, 0.03, 3.10, 3.50, t=0.02)

    def fist(g, R):                                                               # 3-prong grabber
        cyl(g, GUN, (2.09, 2.56, 0.0), 0.40, 0.30, axis='y', n=6)
        for k in range(3):
            a = PI / 2 + 2 * PI * k / 3
            u, v = math.cos(a), math.sin(a)
            p0 = (2.09 + v * 0.26, 2.44, u * 0.26)
            p1 = (2.09 + v * 0.40, 2.16, u * 0.40)
            p2 = (2.09 + v * 0.20, 1.88, u * 0.20)
            octax(g, TEAL, p0, p1, 0.10, 0.09)
            octax(g, MAG, p1, p2, 0.09, 0.03)
    arm(g, R, upper=TEAL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=TEAL, layers=1, skip=('front', 'side', 'crest'))
    # big front-facing triangle prism pad (point up) with white inset faces + magenta mark
    tri(g, TEAL, (2.06, 6.50, 0.0), 0.98, 1.60, axis='z', rot=PI / 2)
    for zz in (0.82, -0.82):
        tri(g, WHITE, (2.06, 6.48, zz), 0.70, 0.06, axis='z', rot=PI / 2)
    tri(g, MAG, (2.06, 6.40, 0.86), 0.30, 0.04, axis='z', rot=PI / 2)
    # small horizontal rotor on a stub off the outer edge
    g.st(GUN, (2.60, 6.40, 0.0), (3.00, 6.70, 0.0), 0.10, 0.10)
    cyl(g, GUN, (3.00, 6.76, 0.0), 0.08, 0.16, axis='y', n=6)
    prop(g, (3.00, 6.86, 0.0), 0.40, axis='y', phase=0.3)
    g.neon(R.at(1), 'F', 0.86, 1.70, 2.42, 6.08, 6.11, t=0.02)


def reactor(p, g, R):
    base.reactor(g, R, shell=TEAL)
    z = -1.56
    tri(g, WHITE, (0.0, 4.64, z), 1.10, 0.20, axis='z', rot=PI / 2)               # triangle frame plate
    tri(g, TEAL, (0.0, 4.64, z - 0.10), 0.80, 0.10, axis='z', rot=PI / 2)
    for k in range(3):                                                            # 3 ducted fans on the corners
        a = PI / 2 + 2 * PI * k / 3
        c = (0.86 * math.cos(a) * 0.95, 4.64 + 0.86 * math.sin(a) * 0.95, z - 0.14)
        duct(g, c, 0.34, axis='z', kind=MAG if k == 0 else TEAL, h=0.22)
        prop(g, c, 0.32, axis='z', phase=k * 0.5)
    if R.at(1):
        ball(g, G, (0.0, 4.64, z - 0.18), 0.12, n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.60
    # drone arm out + up to a ducted rotor
    octax(g, TEAL, (1.10, 5.70, z), (2.52, 6.80, z), 0.20, 0.14)
    g.hull(WHITE, [(1.30, 5.62, z - 0.12), (2.40, 6.40, z - 0.12), (1.30, 5.20, z - 0.12),
                   (1.30, 5.62, z + 0.04), (2.40, 6.40, z + 0.04), (1.30, 5.20, z + 0.04)])   # triangle web
    cyl(g, GUN, (2.62, 6.86, z), 0.16, 0.24, axis='y', n=8)
    duct(g, (2.62, 7.02, z), 0.66, axis='y')
    for k in range(3):                                                            # duct struts
        a = 2 * PI * k / 3
        g.st(GUN, (2.62, 7.02, z), (2.62 + 0.66 * math.cos(a), 7.02, z + 0.66 * math.sin(a)), 0.05, 0.05, up=(0, 1, 0))
    prop(g, (2.62, 7.10, z), 0.62, axis='y', phase=0.2)
    tri(g, MAG, (1.90, 5.70, z - 0.14), 0.18, 0.04, axis='z', rot=PI / 2)
    if R.at(1):
        ringc(g, G, (2.62, 6.94, z), 0.70, 0.74, 0.04, axis='y', n=12)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # glowing triangle + propeller
        tri(g, D, (0.0, 0.0, 0.0), 0.56, 0.16, axis='z', rot=PI / 2)
        tri(g, 'Glow', (0.0, 0.0, 0.06), 0.40, 0.10, axis='z', rot=PI / 2)
        prop(g, (0.0, 0.0, 0.18), 0.48, axis='z', blade=WHITE, tip=MAG)
    corebase.gyro(g, R, body=TEAL, heart=heart)
