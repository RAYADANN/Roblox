# TWISTER — Bluescreen components (rank 20, tier 3), Bluescreen core (Gyro around a mini tornado; topper "tornade")
# Read: a TORNADO — storm-teal swirling funnels wrapped by white wind spirals, a dark anvil cloud cap, flying
# barn-red planks and torn roof pieces, sandy dust clouds where it touches the ground.
# Head = funnel helmet narrowing to the neck, anvil cloud cap, visor eyes, a plank caught in the wind;
# pads = torn barn-roof gables spun by wind rings; legs = funnels touching down (wide knee, narrow ankle) into
# dust-cloud boots; forearms = vortex bracers + tornado-drill fists; chest = twin swirl emblems; back = big
# tornado funnel carrying debris; wings = swept wind-stream ribbons with curled tips.  Tier 3: glowing eye of
# the storm spirals, more debris.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, disc, ring
from w6rlib import squeeze_x, cyl, ringc, ball, horn, bezier, curl, rbox, cloud, funnel, helix, plank, ecyl

THEME = {
    'name': 'twister', 'core': 'gyro',
    'colors': {'Body': (0.40, 0.54, 0.60), 'Body2': (0.88, 0.92, 0.94), 'Body3': (0.74, 0.24, 0.18),
               'Body4': (0.80, 0.66, 0.44), 'Dark': (0.12, 0.14, 0.17), 'Ring1': (0.40, 0.54, 0.60), 'Ring2': (0.88, 0.92, 0.94)},
}
STORM, WIND, BARN, DUST = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def windring(g, kind, c, r, tilt, w=0.05, k=12, gap=0.0):
    """tilted wind ring (XZ circle tilted about X), open arc when gap>0"""
    pts = []
    for i in range(k + 1):
        a = gap / 2 + (2 * PI - gap) * i / k
        x, z = r * math.cos(a), r * math.sin(a)
        y = z * math.sin(tilt); z = z * math.cos(tilt)
        pts.append((c[0] + x, c[1] + y, c[2] + z))
    horn(g, kind, pts, w, w * 0.5, n=4)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # funnel touching down
        at = funnel(g, (STORM, STORM), (LX, 0, 0.0), 1.10, 1.88, 0.40, 0.62, n=4, wob=0.03, ex=1.4)
        helix(g, WIND, at, 0.02, 0.98, 1.2, 0.07, k=14)
        if R.at(3):
            helix(g, G, at, 0.10, 0.90, 1.2, 0.03, k=12, ph=PI, out=0.03)

    def foot(g, R):                                                                  # dust-cloud boot
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.20, -0.90, 1.10)
        rbox(g, STORM, LX - 0.56, LX + 0.56, 0.18, 0.74, -0.80, 0.70, c=0.12)
        rbox(g, STORM, LX - 0.48, LX + 0.48, 0.18, 0.46, 0.60, 1.14, c=0.10)
        for (x, z, r) in ((LX - 0.40, 0.96, 0.34), (LX + 0.42, 0.98, 0.32), (LX + 0.68, 0.0, 0.34), (LX - 0.66, -0.10, 0.30),
                          (LX, -0.86, 0.34)):
            ball(g, DUST, (x, 0.30, z), (r, r * 0.72, r), n=7)
        windring(g, WIND, (LX, 0.52, 0.10), 0.78, 0.18, w=0.05)
        g.neon(R.at(1), 'S', LX + 0.56, -0.50, 0.40, 0.58, 0.61, t=0.03)

    def knee(g, R):
        ringc(g, WIND, (LX, 2.00, 0.0), 0.50, 0.58, 0.14, axis='y', n=8, rot=0.3)
        g.b(STORM, LX - 0.24, LX + 0.24, 1.90, 2.12, 0.46, 0.60)

    def thigh(g, R):
        at = lambda t: ((LX, 2.18 + 0.52 * t, 0.0), 0.58)
        helix(g, WIND, at, 0.0, 1.0, 0.75, 0.05, k=10, ph=0.4)
    leg(g, R, thigh=STORM, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=STORM, chest=WIND, belly=STORM)
    # swirl emblems on the pecs (spirals), barn plank stuck in the side, dust belt
    for sx in (-1, 1):
        pts = []
        for i in range(16):
            t = i / 15; a = sx * (PI * 3.2 * t) + PI / 2
            r = 0.30 * (1 - 0.8 * t)
            pts.append((sx * 1.06 + r * math.cos(a), 5.18 + r * math.sin(a), 1.00))
        horn(g, STORM if not R.at(3) else G, pts, 0.05, 0.03, n=4)
    plank(g, BARN, (-1.36, 4.20, 0.50), 0.90, rot=(0.0, 0.5, 0.9))
    plank(g, BARN, (1.30, 3.30, 0.62), 0.70, rot=(0.0, -0.3, -0.6))
    for x in (-0.86, -0.30, 0.30, 0.86):
        ball(g, DUST, (x, 2.84, 0.66), (0.24, 0.18, 0.14), n=6)
    windring(g, WIND, (0.0, 3.62, 0.0), 1.02, 0.12, w=0.05, gap=PI * 0.9)


def head(p, g, R):
    base.neck(g, R)
    at = funnel(g, (STORM, STORM, WIND, STORM, STORM, WIND), (0.0, 0, 0.0), 6.08, 7.70, 0.34, 0.94, n=6, wob=0.04, ex=1.4)
    helix(g, WIND, at, 0.05, 0.95, 1.4, 0.06, k=16, ph=1.2)
    # anvil cloud cap
    ecyl(g, D, (0.0, 0, 0.0), 1.04, 1.04, 7.66, 7.78, n=10)
    for (x, z, r) in ((-0.66, 0.34, 0.38), (0.62, 0.36, 0.36), (0.0, 0.60, 0.34), (-0.44, -0.50, 0.36), (0.50, -0.46, 0.34), (0.0, -0.02, 0.46),
                      (-0.86, -0.06, 0.28), (0.88, -0.04, 0.28)):
        ball(g, STORM, (x, 7.90, z), (r, r * 0.60, r), n=8)
    g.b(A, -0.70, 0.70, 7.60, 7.66, 0.80, 0.86)
    # visor + eyes on the funnel front
    g.b(D, -0.50, 0.50, 6.80, 7.10, 0.38, 0.70)
    g.b('Eyes', -0.40, -0.10, 6.88, 7.02, 0.70, 0.75)
    g.b('Eyes', 0.10, 0.40, 6.88, 7.02, 0.70, 0.75)
    g.b(A, -0.54, 0.54, 7.10, 7.16, 0.36, 0.72)
    plank(g, BARN, (0.66, 6.62, 0.30), 0.62, rot=(0.2, 0.4, 1.1))
    if R.at(2):
        plank(g, BARN, (-0.78, 7.30, -0.20), 0.50, rot=(0.6, -0.3, -0.5))
    if R.at(3):
        helix(g, G, at, 0.10, 0.80, 1.4, 0.03, k=14, ph=1.2 + PI, out=0.03)


def arms(p, g, R):
    def fore(g, R):                                                                  # vortex bracer
        at = funnel(g, (STORM, WIND, STORM, STORM), (2.09, 0, 0.0), 2.84, 3.96, 0.50, 0.68, n=4, wob=0.03, ex=1.2)
        helix(g, WIND, at, 0.02, 0.98, 1.1, 0.06, k=12)
        plank(g, BARN, (2.80, 3.50, -0.20), 0.56, rot=(0.0, 0.0, 1.3))
        g.neon(R.at(2), 'F', 0.70, 1.80, 2.40, 3.40, 3.44, t=0.03)

    def fist(g, R):                                                                  # tornado drill fist
        at = funnel(g, (STORM, WIND, STORM, WIND), (2.09, 0, 0.0), 1.80, 2.72, 0.10, 0.62, n=4, wob=0.05, ex=0.9)
        helix(g, WIND, at, 0.15, 0.98, 1.4, 0.05, k=12)
        if R.at(3):
            helix(g, G, at, 0.25, 0.90, 1.4, 0.03, k=10, ph=PI, out=0.03)
            windring(g, WIND, (2.09, 2.30, 0.0), 0.72, 0.25, w=0.04, gap=PI * 0.7)
    arm(g, R, upper=STORM, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=STORM, layers=1, skip=('front', 'crest', 'back'))
    # torn barn-roof gable: two red plank slopes on a white trim ridge, ripped edge, wind rings around it
    for sz in (-1, 1):
        for k in range(4):
            z0 = sz * (0.06 + k * 0.17); z1 = z0 + sz * 0.15
            y0 = 7.08 - abs(z0) * 0.62; y1 = 7.08 - abs(z1) * 0.62
            g.hull(BARN, [(x, y, z) for x in (1.30 + 0.06 * k, 2.74 - 0.10 * (k % 2)) for (y, z) in ((y0, z0), (y1, z1))]
                   + [(x, y - 0.08, z) for x in (1.30 + 0.06 * k, 2.74 - 0.10 * (k % 2)) for (y, z) in ((y0, z0), (y1, z1))])
    g.b(WIND, 1.24, 2.80, 7.02, 7.14, -0.08, 0.08)
    for sz in (-1, 1):
        g.st(WIND, (1.26, 7.06, 0.0), (1.26, 6.40, sz * 0.72), 0.08, 0.06, up=(1, 0, 0))
    g.b(BARN, 1.30, 2.70, 6.40, 6.68, -0.56, 0.56)
    g.b(WIND, 1.86, 2.18, 6.42, 6.66, 0.56, 0.60)                                    # little barn window (cross)
    windring(g, WIND, (2.02, 6.56, 0.0), 0.96, 0.35, w=0.05, gap=PI * 0.6)
    if R.at(3):
        windring(g, G, (2.02, 6.30, 0.0), 0.88, -0.30, w=0.03, gap=PI * 0.9)
        plank(g, BARN, (2.94, 7.12, -0.30), 0.42, rot=(0.4, 0.3, 0.9))


def reactor(p, g, R):
    base.reactor(g, R, shell=STORM)
    at = funnel(g, (STORM, WIND, STORM, STORM, WIND, STORM, STORM), (0.0, 0, -1.56), 3.50, 6.70, 0.14, 0.92, n=7,
                wob=0.08, ex=1.25, zs=0.46)
    helix(g, WIND, at, 0.05, 0.98, 2.2, 0.06, k=24, zs=0.46, ph=0.5)
    ecyl(g, D, (0.0, 0, -1.56), 1.02, 0.46, 6.62, 6.76, n=10)
    plank(g, BARN, (0.90, 5.40, -1.70), 0.60, rot=(0.3, 0.2, 0.9))
    plank(g, BARN, (-0.86, 4.40, -1.66), 0.52, rot=(-0.2, 0.3, -0.7))
    if R.at(3):
        helix(g, G, at, 0.15, 0.90, 2.2, 0.03, k=20, zs=0.46, ph=0.5 + PI, out=0.03)
        plank(g, BARN, (0.40, 6.40, -1.92), 0.44, rot=(0.6, 0.0, 0.3))


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.62
    # three swept wind-stream ribbons from the root, curled tips
    for (y0, y1, x1, kd, w) in ((6.00, 7.50, 3.00, WIND, 0.44), (5.60, 6.60, 3.30, STORM, 0.38), (5.20, 5.50, 2.90, WIND, 0.32)):
        pts = bezier((1.10, y0, z), (2.00, y1 + 0.20, z - 0.10), (x1, y1, z - 0.20), n=8)
        for a, b in zip(pts[:-1], pts[1:]):
            g.taper(kd, a, b, w, 0.10, w * 0.88, 0.10, up=(0, 0, 1))
            w *= 0.88
        curl(g, kd, (x1 - 0.10, y1 - 0.24, z - 0.20), 0.24, turns=1.1, axis='z', n=10, sz=0.08)
    if R.at(2):
        plank(g, BARN, (2.40, 6.10, z - 0.12), 0.52, rot=(0.0, 0.0, 0.6))
    if R.at(3):
        g.neon(True, 'K', z - 0.06, 1.30, 2.40, 6.30, 6.33, t=0.03)
        for x in (1.80, 2.70):
            ball(g, G, (x, 7.24 if x < 2 else 6.30, z - 0.06), 0.06, n=6)
    squeeze_x(p, 1.2, 3.30)                                                         # wing width budget (<= 4.2 raw)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # mini tornado + anvil cloud
        at = funnel(g, (STORM, WIND, STORM, STORM, WIND), (0.0, 0, 0.0), -0.62, 0.42, 0.08, 0.46, n=5, wob=0.05, ex=1.2)
        helix(g, 'Glow', at, 0.05, 0.95, 1.6, 0.035, k=14)
        for (x, r) in ((-0.30, 0.20), (0.0, 0.26), (0.30, 0.20)):
            ball(g, D, (x, 0.52, 0.0), (r, r * 0.6, r), n=8)
        plank(g, BARN, (0.46, -0.10, 0.10), 0.30, w=0.08, t=0.03, rot=(0.0, 0.3, 0.8))
    corebase.gyro(g, R, body=STORM, heart=heart)
    corebase.gyro_rings(g, R)
