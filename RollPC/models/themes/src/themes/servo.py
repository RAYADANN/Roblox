# SERVO — Blackhat components (rank 14, tier 2), Kernel core (Cube vault gripping a glowing gear with a claw)
# Read: INDUSTRIAL ROBOT ARM / factory servo bot — safety-yellow housings, steel joints, orange hoses,
# black-yellow hazard stripes, hydraulic pistons, 3-finger grippers (pince), tank treads.
# Head = camera turret with a big lens, side servo motors and a warning beacon; pads = big servo motor drums with
# gear rims; forearms = hydraulic piston bracers ending in 3-finger grippers; legs = piston shins on tank-tread feet;
# back = twin hydraulic tanks with a pressure gauge; wings = two articulated robot arms with claws.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5nlib import cyl, ringc, ball, horn, bezier, rbox

THEME = {
    'name': 'servo', 'core': 'cube',
    'colors': {'Body': (1.00, 0.74, 0.08), 'Body2': (0.68, 0.71, 0.76), 'Body3': (0.96, 0.42, 0.10),
               'Body4': (0.30, 0.33, 0.38), 'Dark': (0.12, 0.12, 0.14), 'Ring1': (1.00, 0.74, 0.08), 'Ring2': (0.68, 0.71, 0.76)},
}
YEL, STEEL, ORG, GUN = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def gear(g, kind, c, r, t, axis='z', n=10, tooth=0.10, hub=True):
    cyl(g, kind, c, r, t, axis=axis, n=n * 2 if n < 8 else 16)
    for i in range(n):
        a = 2 * PI * i / n
        u, v = math.cos(a), math.sin(a)
        def M(du, dv, w):
            x, y, z = c
            if axis == 'z': return (x + du, y + dv, z + w)
            if axis == 'x': return (x + w, y + dv, z + du)
            return (x + du, y + w, z + dv)
        pts = []
        for (rr, hw) in ((r - 0.02, 0.09 * r * 1.6), (r + tooth, 0.06 * r * 1.6)):
            for s in (-1, 1):
                pts += [M(u * rr - v * hw * s, v * rr + u * hw * s, w) for w in (-t / 2, t / 2)]
        g.hull(kind, pts)
    if hub:
        cyl(g, D, c, r * 0.36, t + 0.06, axis=axis, n=8)


def stripes(g, face, pl, u0, u1, v0, v1, n, t=0.04):
    g.hazard(face, pl, u0, u1, v0, v1, n, t=t, k1=YEL, k2=D)


def gripper(g, R, c, down=True, s=1.0, kind=STEEL, tip=ORG):
    """3-finger industrial claw: palm disc at c, fingers spread and curl in (opening -Y when down)"""
    x, y, z = c; sg = -1 if down else 1
    cyl(g, GUN, (x, y, z), 0.34 * s, 0.20 * s, axis='y', n=8)
    cyl(g, D, (x, y + sg * 0.14 * s, z), 0.24 * s, 0.12 * s, axis='y', n=8)
    for k in range(3):
        a = PI / 2 + 2 * PI * k / 3
        ux, uz = math.cos(a), math.sin(a)
        p0 = Vector((x + ux * 0.20 * s, y + sg * 0.16 * s, z + uz * 0.20 * s))
        p1 = Vector((x + ux * 0.40 * s, y + sg * 0.50 * s, z + uz * 0.40 * s))
        p2 = Vector((x + ux * 0.16 * s, y + sg * 0.80 * s, z + uz * 0.16 * s))
        octax(g, kind, p0, p1, 0.08 * s, 0.07 * s)
        octax(g, tip, p1, p2, 0.07 * s, 0.03 * s)
        ball(g, D, tuple(p1), 0.085 * s, n=6)
    if R.at(2):
        ball(g, G, (x, y + sg * 0.30 * s, z), 0.09 * s, n=6)


def joint(g, c, r, t, axis='x', kind=STEEL):
    cyl(g, kind, c, r, t, axis=axis, n=10)
    cyl(g, ORG, c, r * 0.5, t + 0.08, axis=axis, n=8)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # steel shin + exposed hydraulic ram
        g.b(STEEL, LX - 0.50, LX + 0.50, 1.10, 1.86, -0.50, 0.46)
        rbox(g, YEL, LX - 0.58, LX + 0.58, 1.40, 1.86, -0.56, 0.56, c=0.08)
        stripes(g, 'F', 0.56, LX - 0.50, LX + 0.50, 1.44, 1.62, 5)
        g.piston((LX, 1.84, 0.62), (LX, 1.08, 0.66), 0.20, sk=GUN, rk=STEEL, ck=ORG)
        g.neon(R.at(2), 'S', LX + 0.58, -0.30, 0.30, 1.70, 1.74, t=0.03)

    def foot(g, R):                                                               # tank tread
        rbox(g, D, LX - 0.52, LX + 0.52, 0.0, 0.66, -1.00, 1.16, c=0.24)
        for i in range(8):
            z = -0.86 + i * 0.27
            g.b(GUN, LX - 0.54, LX + 0.54, 0.0, 0.06, z - 0.07, z + 0.07)
        for z in (-0.58, 0.0, 0.58):
            for sx in (-1, 1):
                disc(g, STEEL, (LX + sx * 0.54, 0.33, z), 0.24, 0.06, axis='x', n=8)
                disc(g, ORG, (LX + sx * 0.58, 0.33, z), 0.09, 0.04, axis='x', n=6)
        rbox(g, YEL, LX - 0.56, LX + 0.56, 0.58, 0.80, -0.80, 1.00, c=0.08)
        stripes(g, 'F', 1.00, LX - 0.48, LX + 0.48, 0.60, 0.78, 5)
        g.neon(R.at(1), 'S', LX + 0.56, -0.60, 0.60, 0.70, 0.73, t=0.03)

    def knee(g, R):
        joint(g, (LX, 2.00, 0.0), 0.36, 1.14, axis='x', kind=STEEL)
        if R.at(2):
            ball(g, G, (LX + 0.62, 2.00, 0.0), 0.08, n=6)

    def thigh(g, R):
        g.piston((LX + 0.70, 2.80, -0.20), (LX + 0.70, 1.98, -0.28), 0.14, sk=GUN, rk=STEEL, ck=ORG)
        stripes(g, 'F', 0.60, LX - 0.46, LX + 0.46, 2.56, 2.70, 4)
    leg(g, R, thigh=YEL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=YEL, chest=STEEL, belly=GUN)
    stripes(g, 'F', 0.80, -0.36, 0.36, 2.66, 2.80, 5)
    # chest gear + orange hose bundles from collar to pelvis
    gear(g, STEEL, (-1.06, 5.56, 1.00), 0.30, 0.10, axis='z', n=8, tooth=0.08)
    for sx in (-1, 1):
        g.cable([(sx * 1.36, 5.70, 0.72), (sx * 1.56, 5.00, 0.80), (sx * 1.46, 4.10, 0.78), (sx * 1.06, 3.40, 0.66)],
                sz=0.10, kinds=(ORG, ORG, D))
    if R.at(2):
        ball(g, G, (-1.06, 5.56, 1.08), 0.07, n=6)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, YEL, -0.56, 0.56, 6.10, 7.02, -0.60, 0.56, c=0.12)                  # turret housing
    stripes(g, 'T', 7.02, -0.48, 0.48, -0.50, -0.20, 4)
    # big camera lens
    cyl(g, GUN, (0.0, 6.56, 0.66), 0.42, 0.22, axis='z', n=12)
    gear(g, STEEL, (0.0, 6.56, 0.74), 0.42, 0.10, axis='z', n=10, tooth=0.09, hub=False)
    ringc(g, YEL, (0.0, 6.56, 0.80), 0.30, 0.40, 0.10, axis='z', n=12)
    cyl(g, D, (0.0, 6.56, 0.78), 0.30, 0.06, axis='z', n=12)
    cyl(g, 'Eyes', (0.0, 6.56, 0.82), 0.16, 0.06, axis='z', n=10)
    g.b('Eyes', 0.34, 0.46, 6.86, 6.94, 0.56, 0.60)                              # status LED
    # side servo motors
    for sx in (-1, 1):
        joint(g, (sx * 0.66, 6.56, -0.04), 0.30, 0.22, axis='x', kind=STEEL)
    # warning beacon
    cyl(g, D, (0.24, 7.10, -0.30), 0.16, 0.16, axis='y', n=8)
    ball(g, G if R.at(2) else ORG, (0.24, 7.26, -0.30), (0.14, 0.16, 0.14), n=8)
    g.st(GUN, (-0.30, 7.02, -0.40), (-0.42, 7.80, -0.46), 0.05, 0.05)            # antenna
    ball(g, ORG, (-0.42, 7.84, -0.46), 0.07, n=6)
    g.neon(R.at(1), 'F', 0.56, -0.44, -0.30, 6.20, 6.90, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                               # piston bracer
        octcol(g, STEEL, 2.09, 0.0, 0.56, 2.84, 3.96)
        rbox(g, YEL, 1.52, 2.66, 3.24, 3.90, -0.62, 0.62, c=0.10)
        stripes(g, 'F', 0.62, 1.60, 2.58, 3.30, 3.50, 5)
        for z in (-0.30, 0.30):
            g.piston((2.80, 3.92, z), (2.80, 2.86, z), 0.14, sk=GUN, rk=STEEL, ck=ORG)
        g.cable([(1.46, 3.90, -0.40), (1.32, 3.40, -0.62), (1.46, 2.90, -0.40)], sz=0.08, kinds=(ORG,))
        g.neon(R.at(2), 'F', 0.62, 1.62, 2.56, 3.70, 3.73, t=0.03)

    def upper(g, R):
        stripes(g, 'S', 2.36, -0.38, 0.38, 4.74, 4.94, 4)

    def elbow(g, R):
        joint(g, (2.0, 4.13, 0.0), 0.30, 0.96, axis='x')

    def fist(g, R):                                                               # 3-finger gripper (pince)
        gripper(g, R, (2.09, 2.62, 0.0), down=True, s=1.0)
    arm(g, R, upper=YEL, fore=fore, fist=fist, upper_deco=upper, elbow=elbow)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=YEL, layers=1, skip=('front', 'side', 'crest'))
    # big servo motor drum (axis X) with gear rim
    cyl(g, YEL, (2.00, 6.36, 0.0), 0.64, 1.30, axis='x', n=12)
    for x in (1.46, 2.54):
        ringc(g, D, (x, 6.36, 0.0), 0.58, 0.68, 0.08, axis='x', n=12)
    gear(g, STEEL, (2.74, 6.36, 0.0), 0.56, 0.16, axis='x', n=10, tooth=0.12)
    cyl(g, ORG, (2.86, 6.36, 0.0), 0.16, 0.10, axis='x', n=8)
    stripes(g, 'F', 0.64, 1.44, 2.50, 6.10, 6.30, 6)
    for k in range(6):                                                           # bolt ring on the drum's inner cap
        a = 2 * PI * k / 6
        ball(g, STEEL, (1.40, 6.36 + 0.46 * math.sin(a), 0.46 * math.cos(a)), 0.06, n=6)
    g.b(GUN, 1.60, 2.30, 6.92, 7.06, -0.24, 0.24)                                # terminal block
    g.cable([(1.70, 7.04, -0.10), (1.40, 7.10, -0.40), (1.30, 6.60, -0.70)], sz=0.08, kinds=(ORG,))
    if R.at(2):
        g.f(G, 'S', 2.94, -0.06, 0.06, 6.22, 6.50, 0, 0.03)
        g.neon(True, 'F', 0.66, 1.50, 2.46, 6.60, 6.63, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=YEL)
    cz = -1.56
    for sx in (-1, 1):                                                            # twin hydraulic tanks
        x = sx * 0.46
        octcol(g, STEEL, x, cz, 0.34, 3.70, 5.60)
        ball(g, STEEL, (x, 5.60, cz), (0.34, 0.20, 0.34), n=8)
        ball(g, STEEL, (x, 3.70, cz), (0.34, 0.16, 0.34), n=8)
        for y in (4.10, 5.10):
            octcol(g, YEL, x, cz, 0.37, y, y + 0.12)
        g.cable([(x, 5.80, cz), (x * 0.6, 6.10, cz + 0.30), (x * 0.4, 5.80, -1.00)], sz=0.08, kinds=(ORG, ORG, D))
    # pressure gauge between the tanks
    cyl(g, D, (0.0, 4.66, cz - 0.30), 0.24, 0.10, axis='z', n=10)
    cyl(g, 'Body2', (0.0, 4.66, cz - 0.36), 0.19, 0.04, axis='z', n=10)
    g.ob(ORG, (0.05, 4.70, cz - 0.39), (0.12, 0.02, 0.01), rot=(0, 0, 0.7))
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.80, 3.84, t=0.03)
    if R.at(2):
        for sx in (-1, 1):
            g.b(G, sx * 0.46 - 0.04, sx * 0.46 + 0.04, 4.30, 5.00, cz - 0.38, cz - 0.34)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    sh = Vector((1.12, 5.70, z)); el = Vector((2.10, 7.30, z)); wr = Vector((3.02, 6.70, z))
    joint(g, tuple(sh), 0.30, 0.40, axis='z')
    octax(g, YEL, sh, el, 0.26, 0.22)                                            # upper arm segment
    g.piston(tuple(sh + Vector((0.20, -0.10, -0.24))), tuple(sh.lerp(el, 0.80) + Vector((0.16, 0, -0.24))), 0.12,
             sk=GUN, rk=STEEL, ck=ORG)
    joint(g, tuple(el), 0.28, 0.44, axis='z')
    octax(g, YEL, el, wr, 0.22, 0.18)                                            # forearm segment
    joint(g, tuple(wr), 0.22, 0.38, axis='z')
    gripper(g, R, (3.02, 6.44, z), down=True, s=0.80)
    g.cable([tuple(sh + Vector((0, 0, 0.26))), tuple(sh.lerp(el, 0.5) + Vector((-0.22, 0, 0.26))), tuple(el + Vector((0, 0, 0.26)))],
            sz=0.07, kinds=(ORG,))
    if R.at(2):
        g.neon(True, 'F', z + 0.24, 1.40, 1.80, 6.12, 6.16, t=0.03)
        ball(g, G, tuple(el + Vector((0, 0, 0.24))), 0.08, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # glowing gear gripped by a claw
        gear(g, G, (0.0, 0.06, 0.0), 0.40, 0.16, axis='z', n=8, tooth=0.10, hub=False)
        cyl(g, D, (0.0, 0.06, 0.0), 0.14, 0.24, axis='z', n=8)
        gripper(g, R, (0.0, 0.70, 0.0), down=True, s=0.55)
    corebase.cube(g, R, body=YEL, heart=heart)
