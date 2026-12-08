# DRONE — Bluescreen components (rank 20, tier 3), Bluescreen core (Cube vault with a mini quadcopter on top)
# Read: white consumer/racing quadcopter. Camera-gimbal head (big lens) under a GPS dome with antennas,
# ducted fans on the pads, X-frame carbon arms with open rotors as wings (prop guards at tier 3),
# landing-gear legs with shock struts and pad feet, delivery-gripper hands, battery pack with charge bars on the back,
# orange safety accents + nav LEDs.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol
from w2clib import cyl, ring
from w3dlib import prop

THEME = {
    'name': 'drone', 'core': 'cube',
    'colors': {'Body': (0.93, 0.94, 0.96), 'Body2': (0.22, 0.24, 0.28), 'Body3': (1.00, 0.46, 0.10),
               'Body4': (0.18, 0.52, 0.96), 'Dark': (0.07, 0.08, 0.10), 'Ring1': (0.22, 0.24, 0.28), 'Ring2': (1.00, 0.46, 0.10)},
}
WH, CF, OR, LENS = 'Body', 'Body2', 'Body3', 'Body4'


def motor(g, c, r=0.22, h=0.26):
    cyl(g, CF, (c[0], c[1] - h * 0.25, c[2]), r, h * 0.6, 'y', n=8)
    cyl(g, OR, (c[0], c[1] + h * 0.15, c[2]), r * 0.92, h * 0.3, 'y', n=8)
    cyl(g, D, (c[0], c[1] + h * 0.35, c[2]), r * 0.5, h * 0.2, 'y', n=8)


def leds(g, face, pl, u0, u1, v, n, cnt, sz=0.08, sym=False):
    """charge bar: cnt of n cells glow, rest dark"""
    w = (u1 - u0) / n
    for i in range(n):
        g.f(G if i < cnt else D, face, pl, u0 + i * w + 0.02, u0 + (i + 1) * w - 0.02, v - sz / 2, v + sz / 2, 0, 0.04, sym=sym)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                       # white shell + shock strut
        g.b(WH, LX - 0.54, LX + 0.54, 1.10, 1.86, -0.50, 0.50)
        g.b(CF, LX - 0.58, LX + 0.58, 1.40, 1.56, -0.54, 0.54)
        g.b(OR, LX - 0.40, LX + 0.40, 1.62, 1.80, 0.50, 0.58)
        g.piston((LX + 0.62, 1.84, 0.20), (LX + 0.62, 0.70, 0.40), 0.16)
        g.neon(R.at(1), 'F', 0.54, LX - 0.30, LX + 0.30, 1.46, 1.50, t=0.03)
        g.neon(R.at(3), 'S', LX + 0.58, -0.40, 0.40, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                                       # round landing pad + 3 toes
        cyl(g, CF, (LX, 0.10, 0.10), 0.78, 0.20, 'y', n=10)
        cyl(g, D, (LX, 0.02, 0.10), 0.82, 0.06, 'y', n=10)
        cyl(g, WH, (LX, 0.40, 0.0), 0.50, 0.42, 'y', n=8)
        for a in (math.pi / 2 - 0.6, math.pi / 2, math.pi / 2 + 0.6):
            ex, ez = LX + 0.80 * math.cos(a), 0.10 + 0.86 * math.sin(a)
            g.taper(WH, (LX, 0.40, 0.10), (ex, 0.24, ez), 0.26, 0.22, 0.20, 0.18, up=(0, 1, 0))
            g.b(OR, ex - 0.12, ex + 0.12, 0.10, 0.34, ez - 0.12, ez + 0.12)
        g.neon(R.at(1), 'F', 0.50, LX - 0.20, LX + 0.20, 0.50, 0.54, t=0.03)

    def thigh(g, R):
        g.f(CF, 'S', LX + 0.58, -0.44, 0.44, 2.24, 2.70, 0, 0.04)
        g.f(OR, 'S', LX + 0.62, -0.44, -0.20, 2.24, 2.70, 0, 0.03)

    def knee(g, R):
        cyl(g, CF, (LX, 2.00, 0.0), 0.32, 1.24, 'x', n=8)
        cyl(g, OR, (LX + 0.64, 2.00, 0.0), 0.18, 0.06, 'x', n=8)
    leg(g, R, thigh=WH, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=WH, chest=WH, belly=CF, skip=('pecs',))
    # carbon frame plates + orange safety stripes + charge bar on the belly
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.46))
        g.b(CF, x0, x1, 4.70, 5.66, 0.70, 0.78)
        g.f(OR, 'F', 0.78, x0 + 0.06, x1 - 0.06, 5.44, 5.56, 0, 0.04)
        g.f(D, 'F', 0.78, x0 + 0.10, x1 - 0.10, 4.80, 5.30, 0, 0.03, flat=True)
        g.f(LENS, 'F', 0.80, x0 + 0.16, x1 - 0.16, 4.86, 5.24, 0, 0.03)       # sensor windows
    leds(g, 'F', 0.58, -0.60, 0.60, 3.18, 5, R.pick(2, 3, 4, 5), sz=0.12)
    g.b(D, -0.66, 0.66, 3.08, 3.28, 0.50, 0.58)
    # nav lights on the collar corners + top GPS fin
    for sx in (-1, 1):
        g.b(G if R.at(1) else OR, sx * 1.30 - 0.08, sx * 1.30 + 0.08, 5.70, 5.82, 0.60, 0.74)
    g.b(CF, -0.10, 0.10, 5.76, 6.20, -0.90, -0.60)
    g.neon(R.at(3), 'K', -1.02, -0.90, 0.90, 4.10, 4.14, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # GPS dome housing on top
    g.b(WH, -0.70, 0.70, 7.20, 7.56, -0.66, 0.56)
    g.b(WH, -0.54, 0.54, 7.56, 7.74, -0.50, 0.40)
    g.b(OR, -0.72, 0.72, 7.18, 7.26, -0.68, 0.58)
    g.b(CF, -0.30, 0.30, 7.74, 7.80, -0.30, 0.20)
    for sx in (-1, 1):                                                                     # antennas
        g.st(CF, (sx * 0.52, 7.60, -0.40), (sx * 0.70, 8.16, -0.56), 0.06, 0.06)
        g.b(G if R.at(1) else OR, sx * 0.70 - 0.05, sx * 0.70 + 0.05, 8.10, 8.20, -0.61, -0.51)
    # gimbal yoke + camera ball with a huge lens
    g.b(CF, -0.20, 0.20, 7.02, 7.20, -0.20, 0.20)
    for sx in (-1, 1):
        g.b(CF, sx * 0.72 - 0.08, sx * 0.72 + 0.08, 6.40, 7.10, -0.20, 0.20)
        cyl(g, OR, (sx * 0.80, 6.70, 0.0), 0.14, 0.08, 'x', n=8)
    g.b(CF, -0.80, 0.80, 7.02, 7.12, -0.20, 0.20)
    g.vsphere(WH, (0.0, 6.62, 0.0), (0.62, 0.48, 0.58), n=3)
    ring(g, D, (0.0, 6.62, 0.58), 0.30, 0.46, 0.18, 'z', n=12)
    ring(g, OR, (0.0, 6.62, 0.66), 0.40, 0.46, 0.06, 'z', n=12)
    cyl(g, LENS, (0.0, 6.62, 0.58), 0.32, 0.10, 'z', n=12)
    cyl(g, 'Eyes', (0.0, 6.62, 0.64), 0.14, 0.06, 'z', n=10)
    g.b(D, 0.22, 0.32, 6.86, 6.94, 0.50, 0.58)                                             # rec light
    g.b(G if R.at(2) else OR, 0.24, 0.30, 6.88, 6.92, 0.58, 0.60)


def arms(p, g, R):
    def fore(g, R):
        g.b(WH, 1.46, 2.72, 2.96, 3.96, -0.58, 0.58)
        g.b(CF, 1.44, 2.74, 2.84, 3.00, -0.60, 0.60)
        g.f(CF, 'S', 2.72, -0.44, 0.44, 3.10, 3.80, 0, 0.05)
        leds(g, 'S', 2.77, -0.36, 0.36, 3.30, 4, R.pick(1, 2, 3, 4), sz=0.10)
        g.f(OR, 'S', 2.77, -0.36, 0.36, 3.56, 3.68, 0, 0.03)
        g.f(OR, 'F', 0.58, 1.60, 2.58, 3.80, 3.90, 0, 0.03)
        # mini ducted fan on the outer forearm (tier 3)
        if R.at(3):
            ring(g, WH, (2.92, 3.46, -0.10), 0.26, 0.36, 0.20, 'x', n=10)
            prop(g, (2.92, 3.46, -0.10), 0.24, n=3, w=0.08, t=0.03, kind=CF, tip=OR, hub=D, axis='x')

    def upper(g, R):
        g.f(OR, 'S', 2.36, -0.40, 0.40, 4.62, 4.70, 0, 0.04)

    def fist(g, R):                                                                         # 3-finger delivery gripper
        g.b(CF, 1.50, 2.68, 2.40, 2.72, -0.50, 0.50)
        cyl(g, D, (2.09, 2.36, 0.0), 0.30, 0.12, 'y', n=8)
        for a in (math.pi / 2, math.pi / 2 + 2.1, math.pi / 2 - 2.1):
            bx_, bz = 2.09 + 0.40 * math.cos(a), 0.40 * math.sin(a)
            tx, tz = 2.09 + 0.26 * math.cos(a), 0.26 * math.sin(a)
            g.taper(WH, (bx_, 2.34, bz), (bx_ * 1.0 + (bx_ - 2.09) * 0.25, 2.00, bz * 1.25), 0.22, 0.16, 0.20, 0.14, up=(0, 1, 0))
            g.taper(OR, (bx_ + (bx_ - 2.09) * 0.25, 2.02, bz * 1.25), (tx, 1.86, tz), 0.18, 0.14, 0.12, 0.10, up=(0, 1, 0))
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=1, skip=('front', 'crest'))
    # ducted fan pod lying on the pad: white duct ring, orange lip, carbon stator, spinning-looking prop
    c = (2.04, 6.78, 0.0)
    ring(g, WH, c, 0.62, 0.82, 0.56, 'y', n=12)
    ring(g, OR, (c[0], c[1] + 0.30, c[2]), 0.64, 0.82, 0.06, 'y', n=12)
    ring(g, CF, (c[0], c[1] - 0.24, c[2]), 0.60, 0.76, 0.10, 'y', n=12)
    for a in (0.0, math.pi / 2):
        g.ob(CF, c, (0.64, 0.03, 0.04), rot=(0, a, 0))
    motor(g, (c[0], c[1] - 0.04, c[2]), r=0.16, h=0.20)
    prop(g, (c[0], c[1] + 0.10, c[2]), 0.58, n=3, ang=0.5, w=0.16, t=0.03, kind=CF, tip=OR, hub=D, axis='y')
    if R.at(2):
        ring(g, G, (c[0], c[1] + 0.02, c[2]), 0.60, 0.63, 0.04, 'y', n=12)
    g.b(CF, 2.84, 2.96, 5.70, 6.40, -0.30, 0.30)
    g.b(D, 2.80, 2.94, 5.84, 6.02, -0.66, 0.66)                                    # battery gauge
    for i in range(4):
        z = -0.48 + i * 0.32
        g.b(G if R.t >= i else LENS, 2.94, 2.98, 5.87, 5.99, z - 0.12, z + 0.12)
    g.b(OR, 1.30, 2.80, 6.20, 6.26, 0.74, 0.80)                                    # orange safety stripe
    g.f(G if R.at(1) else OR, 'S', 2.96, -0.10, 0.10, 6.10, 6.24, 0, 0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=CF)
    # smart battery pack: white case, carbon top, charge bar, orange terminals, two antennas
    g.b(WH, -0.80, 0.80, 3.70, 5.40, -1.84, -1.40)
    g.b(CF, -0.84, 0.84, 5.40, 5.56, -1.88, -1.36)
    g.b(OR, -0.84, 0.84, 3.62, 3.74, -1.88, -1.36)
    g.f(D, 'K', -1.84, -0.56, 0.56, 4.40, 4.90, 0, 0.04)
    leds(g, 'K', -1.88, -0.50, 0.50, 4.65, 4, R.pick(1, 2, 3, 4), sz=0.30)
    g.f(CF, 'K', -1.84, -0.56, 0.56, 3.90, 4.20, 0, 0.03)
    for sx in (-1, 1):
        g.b(OR, sx * 0.50 - 0.12, sx * 0.50 + 0.12, 5.56, 5.70, -1.70, -1.50)
        g.st(CF, (sx * 0.70, 5.56, -1.60), (sx * 0.92, 6.70, -1.70), 0.06, 0.06)
        g.b(G if R.at(1) else OR, sx * 0.92 - 0.06, sx * 0.92 + 0.06, 6.62, 6.76, -1.76, -1.64)
    if R.at(3):                                                                            # cooling fan on the side
        ring(g, CF, (0.0, 3.70, -1.62), 0.20, 0.28, 0.10, 'y', n=8)


def wings(p, g, R):
    base.wing_root(g, R)
    # X-frame: two carbon arms (up-out, down-out) each ending in a motor + open 2-blade prop (+ guard at tier 3)
    for (mx, my, ang) in ((2.82, 7.30, 0.3), (2.82, 4.40, 1.2)):
        g.taper(CF, (1.04, 5.66, -1.40), (mx, my, -1.60), 0.26, 0.16, 0.22, 0.14, up=(0, 0, 1))
        g.taper(WH, (1.30, 5.66 + (my - 5.66) * 0.12, -1.44), (mx - 0.30, my - (my - 5.66) * 0.08, -1.58), 0.18, 0.20, 0.14, 0.18, up=(0, 0, 1))
        motor(g, (mx, my, -1.60), r=0.22, h=0.30)
        prop(g, (mx, my + 0.20, -1.60), 0.72, n=2, ang=ang, w=0.20, t=0.04, kind=CF, tip=OR, hub=D, axis='y')
        g.b(G if R.at(1) else OR, mx - 0.06, mx + 0.06, my - 0.24, my - 0.14, -1.40, -1.34)      # arm LED
        if R.at(3):
            ring(g, WH, (mx, my + 0.20, -1.60), 0.66, 0.76, 0.10, 'y', n=12)
            for a in (0.4, 2.2, 4.0):
                g.b(CF, mx + 0.70 * math.cos(a) - 0.04, mx + 0.70 * math.cos(a) + 0.04, my - 0.10, my + 0.20,
                    -1.60 + 0.70 * math.sin(a) - 0.04, -1.60 + 0.70 * math.sin(a) + 0.04)


def core(p, g, R):
    import corebase
    corebase.cube(g, R, body=WH, skip=('crown',))
    # mini quadcopter on the top
    top = 0.94
    g.b(CF, -0.30, 0.30, top, top + 0.14, -0.30, 0.30)
    g.b(OR, -0.18, 0.18, top + 0.14, top + 0.22, -0.18, 0.18)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        mx, mz = 0.72 * math.cos(a), 0.72 * math.sin(a)
        g.taper(CF, (0, top + 0.07, 0), (mx, top + 0.10, mz), 0.10, 0.08, 0.08, 0.08, up=(0, 1, 0))
        cyl(g, OR, (mx, top + 0.16, mz), 0.08, 0.14, 'y', n=8)
        g.ob(CF, (mx, top + 0.25, mz), (0.30, 0.02, 0.05), rot=(0, a + 0.6, 0))
