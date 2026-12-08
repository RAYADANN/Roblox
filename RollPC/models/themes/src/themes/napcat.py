# NAPCAT — Supercharged components (rank 5, tier 0), Epic core (Power cell with a sleeping-moon heart)
# Read: SLEEPY CAT in pyjamas — blue-grey fur, navy star-print pyjamas, cream muzzle/pillows, moon-yellow stars.
# Head = cat head with closed sleepy eyes and a droopy nightcap with a pom-pom; pads = fluffy pillows;
# legs = striped PJ trousers + fuzzy cat slippers; fists = cat paws with pink toe beans;
# back = crescent moon with a curled striped tail; wings = puffy dream clouds with stars. Tier 0: simple, cosy.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, disc
from w4ilib import cyl, ringc, ball, horn, rbox, sector

THEME = {
    'name': 'napcat', 'core': 'cell',
    'colors': {'Body': (0.56, 0.61, 0.74), 'Body2': (0.17, 0.21, 0.44), 'Body3': (0.98, 0.92, 0.80),
               'Body4': (1.00, 0.84, 0.28), 'Dark': (0.12, 0.12, 0.18), 'Ring1': (1.00, 0.84, 0.28)},
}
FUR, PJ, CRM, STAR = 'Body', 'Body2', 'Body3', 'Body4'


def star(g, c, r, t=0.05, kind=STAR, axis='z'):
    x, y, z = c
    pts_o = []
    for k in range(5):
        a = math.pi / 2 + 2 * math.pi * k / 5
        tip = (x + r * math.cos(a), y + r * math.sin(a))
        a1 = a + math.pi / 5; a2 = a - math.pi / 5
        q = [tip, (x + r * 0.42 * math.cos(a1), y + r * 0.42 * math.sin(a1)), (x + r * 0.42 * math.cos(a2), y + r * 0.42 * math.sin(a2)), (x, y)]
        if axis == 'z':
            g.hull(kind, [(u, v, z + s) for (u, v) in q for s in (0, t)], flat=True)
        else:
            g.hull(kind, [(z + s, v, u) for (u, v) in q for s in (0, t)], flat=True) if False else None


def moon(g, c, r, z0, z1, kind=STAR, n=8):
    """crescent: outer arc minus inner offset arc approximated with convex slabs"""
    x, y = c
    for i in range(n):
        a0 = math.radians(100 + 160 * i / n); a1 = math.radians(100 + 160 * (i + 1) / n)
        pts = []
        for a in (a0, a1):
            pts.append((x + r * math.cos(a), y + r * math.sin(a)))
            th = 0.38 * r * math.sin((a - math.radians(100)) / math.radians(160) * math.pi) + 0.06 * r
            pts.append((x + (r - th) * math.cos(a), y + (r - th) * math.sin(a)))
        g.hull(kind, [(u, v, z) for (u, v) in pts for z in (z0, z1)])


def paw(g, R, cx, y0, cz, w=0.62, front=0.64, beans=True):
    rbox(g, FUR, cx - w, cx + w, y0, y0 + 0.70, cz - 0.60, front, c=0.18)
    for k in range(4):
        x = cx - w * 0.72 + k * w * 0.48
        ball(g, FUR, (x, y0 + 0.24, front - 0.02), (0.14, 0.20, 0.10), n=6)
        if beans: disc(g, CRM if not R.at(1) else 'Body3', (x, y0 + 0.16, front + 0.04), 0.07, 0.04, axis='z', n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # striped PJ trousers
        octcol(g, PJ, LX, 0.0, 0.60, 1.10, 1.86)
        for y in (1.20, 1.46, 1.72):
            g.b(CRM, LX - 0.62, LX + 0.62, y, y + 0.08, -0.62, 0.62)
        star(g, (LX + 0.10, 1.36, 0.60), 0.14)

    def foot(g, R):                                                                  # fuzzy cat slipper
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.10, -0.86, 1.10)
        rbox(g, FUR, LX - 0.60, LX + 0.60, 0.10, 0.72, -0.82, 1.06, c=0.20)
        rbox(g, CRM, LX - 0.56, LX + 0.56, 0.60, 0.86, -0.70, 0.70, c=0.10)        # fluffy cuff
        for sx in (-1, 1):                                                          # slipper cat ears
            x = LX + sx * 0.30
            g.hull(FUR, [(x - 0.14, 0.66, 0.70), (x + 0.14, 0.66, 0.70), (x - 0.14, 0.66, 0.90), (x + 0.14, 0.66, 0.90), (x, 0.92, 0.80)])
        for sx in (-1, 1):                                                          # sleepy slipper eyes
            g.b(D, LX + sx * 0.20 - 0.10, LX + sx * 0.20 + 0.10, 0.44, 0.48, 1.06, 1.08)
        g.b(STAR, LX - 0.04, LX + 0.04, 0.32, 0.38, 1.06, 1.09)

    def knee(g, R):
        disc(g, CRM, (LX, 2.00, 0.48), 0.24, 0.10, axis='z', n=8)                   # PJ button
        g.b(PJ, LX - 0.08, LX + 0.08, 1.96, 2.04, 0.54, 0.56)

    def thigh(g, R):
        for y in (2.24, 2.50):
            g.b(CRM, LX - 0.60, LX + 0.60, y, y + 0.08, -0.56, 0.60)
    leg(g, R, thigh=PJ, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=PJ, chest=PJ, belly=FUR, skip=('pecs',))
    for sx in (-1, 1):                                                               # PJ shirt fronts with piping
        g.b(PJ, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.66, 0.62, 0.72)
        g.b(CRM, *sorted((sx * 0.72, sx * 0.80)), 4.66, 5.66, 0.72, 0.76)
        for y in (4.84, 5.20, 5.52):
            disc(g, CRM, (sx * 0.92, y, 0.76), 0.07, 0.05, axis='z', n=6)
    star(g, (1.18, 5.10, 0.72), 0.18)
    star(g, (-1.24, 4.82, 0.72), 0.12)
    moon(g, (-1.16, 5.40), 0.20, 0.72, 0.78)
    # fluffy cream collar
    for k in range(7):
        x = -0.90 + k * 0.30
        ball(g, CRM, (x, 5.70, 0.62), (0.18, 0.12, 0.14), n=6)
    # tummy fur with pyjama waistband
    g.b(FUR, -0.62, 0.62, 3.36, 3.92, 0.45, 0.56)
    g.b(CRM, -1.04, 1.04, 3.06, 3.24, -0.66, 0.66)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, FUR, -0.74, 0.74, 6.12, 7.16, -0.62, 0.52, c=0.22)                      # cat head
    rbox(g, CRM, -0.40, 0.40, 6.18, 6.62, 0.40, 0.66, c=0.12)                       # muzzle
    g.b(STAR if False else 'Body3', -0.08, 0.08, 6.54, 6.62, 0.66, 0.68)
    g.hull(D, [(-0.08, 6.62, 0.66), (0.08, 6.62, 0.66), (0.0, 6.52, 0.68), (-0.08, 6.62, 0.70), (0.08, 6.62, 0.70)])   # nose
    for sx in (-1, 1):
        # closed sleepy eyes: downward arcs
        g.ob('Eyes', (sx * 0.34, 6.86, 0.53), (0.15, 0.025, 0.02), rot=(0, 0, sx * 0.25))
        g.ob('Eyes', (sx * 0.20, 6.84, 0.53), (0.06, 0.025, 0.02), rot=(0, 0, -sx * 0.5))
        for dy in (-0.05, 0.05):
            g.b(D, *sorted((sx * 0.40, sx * 0.74)), 6.40 + dy, 6.43 + dy, 0.56, 0.60)   # whiskers
        # ears
        x = sx * 0.52
        g.hull(FUR, [(x - 0.22, 7.06, -0.30), (x + 0.22, 7.06, -0.30), (x - 0.22, 7.06, 0.10), (x + 0.22, 7.06, 0.10), (x + sx * 0.08, 7.50, -0.10)])
        g.hull(CRM, [(x - 0.12, 7.10, 0.11), (x + 0.12, 7.10, 0.11), (x + sx * 0.06, 7.38, -0.04), (x - 0.12, 7.10, 0.04), (x + 0.12, 7.10, 0.04)])
    # droopy nightcap with stars + pom-pom
    g.b(CRM, -0.62, 0.62, 7.10, 7.26, -0.56, 0.30)
    g.hull(PJ, [(x, 7.26, z) for x in (-0.56, 0.40) for z in (-0.50, 0.24)] + [(-0.20, 7.70, -0.20), (0.10, 7.70, -0.20), (-0.20, 7.70, 0.0)])
    horn(g, PJ, [(-0.05, 7.66, -0.12), (-0.40, 7.86, -0.20), (-0.80, 7.80, -0.26), (-0.98, 7.56, -0.28)], 0.18, 0.06)
    ball(g, CRM, (-1.00, 7.46, -0.28), 0.14, n=8)
    star(g, (0.0, 7.44, 0.20), 0.10)
    g.neon(R.at(1), 'F', 0.52, -0.40, 0.40, 6.14, 6.18, t=0.03)


def arms(p, g, R):
    def fore(g, R):                                                                  # PJ sleeve with cuff stripes
        octcol(g, PJ, 2.09, 0.0, 0.64, 2.86, 3.96)
        for y in (3.00, 3.80):
            g.b(CRM, 1.42, 2.76, y, y + 0.08, -0.64, 0.64)
        star(g, (2.09, 3.40, 0.62), 0.16)

    def upper(g, R):
        g.b(CRM, 1.58, 2.38, 4.60, 4.68, -0.44, 0.44)

    def fist(g, R):                                                                  # cat paw with toe beans
        paw(g, R, 2.09, 1.96, 0.02, w=0.62, front=0.64)
        disc(g, CRM, (2.09, 2.36, 0.68), 0.16, 0.04, axis='z', n=8)
    arm(g, R, upper=PJ, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=PJ, layers=1, skip=('front',))
    # fluffy pillow resting on the pad (cream, with a navy stripe and a button)
    rbox(g, CRM, 1.14, 2.94, 6.40, 7.02, -0.82, 0.82, c=0.24)
    for (x, z) in ((1.14, -0.82), (2.94, -0.82), (1.14, 0.82), (2.94, 0.82)):     # pillow corners
        ball(g, CRM, (x, 6.71, z), 0.12, n=6)
    g.b(PJ, 1.18, 2.90, 6.66, 6.76, -0.80, 0.80)
    disc(g, STAR, (2.04, 7.02, 0.0), 0.10, 0.05, axis='y', n=6)
    star(g, (1.60, 6.44, 0.82), 0.14)
    star(g, (2.50, 6.86, 0.82), 0.10)
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 2, back=D)


def reactor(p, g, R):
    base.reactor(g, R, shell=PJ)
    moon(g, (0.0, 5.20), 1.00, -1.62, -1.44)                                        # big crescent moon
    for (x, y, r) in ((0.40, 5.90, 0.16), (0.60, 4.70, 0.12), (0.20, 5.30, 0.10)):
        star(g, (x, y, -1.54), r)
    g.ob('Eyes' if R.at(1) else D, (-0.62, 5.30, -1.64), (0.10, 0.02, 0.02), rot=(0, 0, 0.3))    # sleepy moon eye
    # curled striped cat tail below
    pts = []
    for i in range(10):
        t = i / 9; a = math.pi * 1.1 + t * 1.6 * math.pi; r = 0.50 * (1 - 0.4 * t)
        pts.append((0.20 + r * math.cos(a), 3.90 + r * 0.6 * math.sin(a) + 0.2 * t, -1.50 - 0.04 * t))
    horn(g, FUR, pts, 0.13, 0.09, n=6, kinds=(FUR, FUR, PJ))


def wings(p, g, R):
    base.wing_root(g, R)
    rbox(g, FUR, 0.92, 1.36, 5.36, 6.24, -1.84, -1.56, c=0.10)                       # fur-covered mount
    # puffy dream cloud
    for (x, y, r) in ((1.40, 5.90, 0.42), (1.96, 6.30, 0.52), (2.66, 6.40, 0.48), (3.10, 6.00, 0.36), (2.40, 5.80, 0.40), (1.80, 5.60, 0.32)):
        ball(g, CRM, (x, y, -1.70), (r, r * 0.86, 0.22), n=8)
    star(g, (2.30, 7.10, -1.72), 0.18)
    star(g, (3.20, 6.70, -1.72), 0.12)
    for (x, y) in ((2.10, 6.40), (2.70, 6.30)):                                     # little "z"
        g.b(PJ, x - 0.10, x + 0.10, y + 0.08, y + 0.12, -1.96, -1.92)
        g.ob(PJ, (x, y, -1.94), (0.12, 0.02, 0.02), rot=(0, 0, 0.8))
        g.b(PJ, x - 0.10, x + 0.10, y - 0.12, y - 0.08, -1.96, -1.92)


def core(p, g, R):
    import corebase
    def heart(g, R):
        moon(g, (0.05, -0.10), 0.52, 0.30, 0.46, kind=G)
        star(g, (0.18, 0.12, 0.40), 0.14)
        star(g, (0.30, -0.36, 0.40), 0.09)
    corebase.cell(g, R, body=PJ, heart=heart, skip=('handle',))
    for sx in (-1, 1):                                                               # cat ears on the cell
        g.hull(PJ, [(sx * 0.44 - 0.18, 0.95, -0.20), (sx * 0.44 + 0.18, 0.95, -0.20), (sx * 0.44 - 0.18, 0.95, 0.20), (sx * 0.44 + 0.18, 0.95, 0.20), (sx * 0.50, 1.40, 0.0)])
