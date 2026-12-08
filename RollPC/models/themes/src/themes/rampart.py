# RAMPART — Overmind components (rank 15, tier 2), Exploit core (Crystal pedestal holding a tiny turret)
# Read: CASTLE WALLS — sand-grey stone courses, battlements, arrow slits, red cone roofs and banners, oak + iron.
# Head = round turret (tourelle) with corbel ring, arrow-slit eyes and a red cone roof; pads = square bastions with
# battlements; legs = buttressed stone columns on stepped plinths; forearms = oak drawbridges on iron chains;
# chest = gatehouse with a portcullis; back = curtain wall between two towers with a red banner; wings = banner poles
# with long swallow-tail banners. Tier 2.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4llib import cyl, ball, rbox, merlons, bricks

THEME = {
    'name': 'rampart', 'core': 'crystal',
    'colors': {'Body': (0.82, 0.74, 0.60), 'Body2': (0.60, 0.54, 0.46), 'Body3': (0.52, 0.33, 0.17),
               'Body4': (0.76, 0.14, 0.14), 'Dark': (0.17, 0.16, 0.16), 'Ring1': (0.76, 0.14, 0.14), 'Ring2': (0.76, 0.72, 0.63)},
}
ST, ST2, OAK, RED = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def courses(g, cx, cz, r, y0, y1, n, rz=None):
    """round tower stone courses: alternating slightly proud bands"""
    h = (y1 - y0) / n
    for i in range(n):
        octcol(g, ST if i % 2 else ST2, cx, cz, r + (0.03 if i % 2 else 0.0), y0 + i * h, y0 + (i + 1) * h - 0.02, rz=None if rz is None else rz + (0.03 if i % 2 else 0.0))


def cone_roof(g, cx, cz, r, y0, y1, kind=RED, finial=True):
    pts = []
    for i in range(8):
        a = PI / 8 + 2 * PI * i / 8
        pts.append((cx + r * math.cos(a), y0, cz + r * math.sin(a)))
    pts.append((cx, y1, cz))
    g.hull(kind, pts)
    octcol(g, D, cx, cz, r * 1.02, y0 - 0.06, y0 + 0.02)
    if finial:
        ball(g, OAK, (cx, y1 + 0.02, cz), 0.05, n=6)


def slit(g, face, pl, u, v, h=0.40, w=0.08, kind=D, cross=True):
    g.f(kind, face, pl, u - w / 2, u + w / 2, v - h / 2, v + h / 2, 0, 0.03, flat=True)
    if cross:
        g.f(kind, face, pl, u - w * 1.8, u + w * 1.8, v + h * 0.08 - w / 2, v + h * 0.08 + w / 2, 0, 0.03, flat=True)


def banner(g, x0, x1, ytop, h, z, t=0.04, kind=RED, emblem=None, tails=True):
    xm = (x0 + x1) / 2
    poly = [(x0, ytop), (x1, ytop), (x1, ytop - h), (xm, ytop - h * (0.80 if tails else 1.0)), (x0, ytop - h)]
    g.hull(kind, [(u, v, z + s) for (u, v) in poly for s in (-t / 2, t / 2)])
    g.b(D, x0 - 0.06, x1 + 0.06, ytop - 0.02, ytop + 0.06, z - 0.05, z + 0.05)
    if emblem:
        g.b(emblem, xm - 0.06, xm + 0.06, ytop - h * 0.62, ytop - h * 0.18, z + t / 2, z + t / 2 + 0.03, flat=True)
        g.b(emblem, xm - (x1 - x0) * 0.28, xm + (x1 - x0) * 0.28, ytop - h * 0.34, ytop - h * 0.26, z + t / 2, z + t / 2 + 0.03, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                   # stone column with a buttress
        g.b(ST2, LX - 0.58, LX + 0.58, 1.10, 1.86, -0.54, 0.54)
        bricks(g, 'S', LX + 0.58, -0.50, 0.50, 1.12, 1.84, 3, 2, k1=ST, k2=ST2)
        bricks(g, 'N', LX - 0.58, -0.50, 0.50, 1.12, 1.84, 3, 2, k1=ST, k2=ST2)
        g.hull(ST, [(LX + sx * 0.36, 1.10, 0.54) for sx in (-1, 1)] + [(LX + sx * 0.36, 1.86, 0.54) for sx in (-1, 1)]
               + [(LX + sx * 0.30, 1.10, 0.90) for sx in (-1, 1)] + [(LX + sx * 0.26, 1.86, 0.62) for sx in (-1, 1)])
        slit(g, 'F', 0.72, LX, 1.40, h=0.26, w=0.07, kind=G if R.at(2) else D, cross=False)

    def foot(g, R):                                                                   # stepped plinth
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.12, -0.86, 1.12)
        g.b(ST2, LX - 0.62, LX + 0.62, 0.12, 0.36, -0.82, 1.08)
        g.b(ST, LX - 0.54, LX + 0.54, 0.36, 0.58, -0.74, 0.92)
        g.b(ST2, LX - 0.48, LX + 0.48, 0.58, 0.78, -0.62, 0.66)
        for x in (-0.40, 0.0, 0.40):
            g.b(D, LX + x - 0.10, LX + x + 0.10, 0.14, 0.34, 1.08, 1.12)
        g.neon(R.at(1), 'S', LX + 0.62, -0.60, 0.80, 0.22, 0.25, t=0.03)

    def knee(g, R):                                                                   # keystone arch block
        g.hull(ST, [(LX - 0.30, 2.18, 0.46), (LX + 0.30, 2.18, 0.46), (LX - 0.18, 1.80, 0.46), (LX + 0.18, 1.80, 0.46),
                    (LX - 0.30, 2.18, 0.70), (LX + 0.30, 2.18, 0.70), (LX - 0.18, 1.80, 0.66), (LX + 0.18, 1.80, 0.66)])
        g.b(RED, LX - 0.08, LX + 0.08, 1.92, 2.08, 0.66, 0.72)

    def thigh(g, R):
        bricks(g, 'F', 0.52, LX - 0.56, LX + 0.56, 2.16, 2.70, 2, 3, k1=ST, k2=ST2)
    leg(g, R, thigh=ST2, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=ST, chest=ST, belly=OAK, skip=('pecs', 'abs'))
    for sx in (-1, 1):
        g.b(ST2, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.66, 0.62, 0.70)
        bricks(g, 'F', 0.70, *sorted((sx * 0.74, sx * 1.44)), 4.68, 5.64, 4, 2, k1=ST, k2=ST2)
        for x in (0.86, 1.30):                                                        # battlements on the shoulders line
            g.b(ST, *sorted((sx * (x - 0.12), sx * (x + 0.12))), 5.76, 5.96, 0.46, 0.70)
    # gatehouse: oak gate with an iron portcullis under a stone arch
    g.b(OAK, -0.70, 0.70, 3.30, 3.94, 0.44, 0.52)
    for x in (-0.54, -0.18, 0.18, 0.54):
        g.b(D, x - 0.04, x + 0.04, 3.30, 3.94, 0.52, 0.58)
    for y in (3.46, 3.74):
        g.b(D, -0.70, 0.70, y - 0.03, y + 0.03, 0.52, 0.58)
    for x in (-0.54, -0.18, 0.18, 0.54):
        g.spike(D, (x, 3.36, 0.55), (x, 3.22, 0.55), 0.07, 0.05)
    g.b(ST, -0.84, -0.70, 3.30, 3.96, 0.40, 0.62)
    g.b(ST, 0.70, 0.84, 3.30, 3.96, 0.40, 0.62)
    g.b(ST2, -0.20, 0.20, 3.86, 3.98, 0.40, 0.66)
    if R.at(2):
        g.b(G, -0.66, 0.66, 3.32, 3.36, 0.47, 0.49)
    g.neon(R.at(1), 'F', 0.70, 0.80, 1.40, 4.72, 4.75, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    courses(g, 0.0, -0.02, 0.62, 6.10, 7.16, 4)                                        # round turret
    octcol(g, ST2, 0.0, -0.02, 0.76, 7.16, 7.32)                                       # corbel ring
    for i in range(8):
        a = 2 * PI * i / 8
        g.b(ST, 0.64 * math.cos(a) - 0.06, 0.64 * math.cos(a) + 0.06, 7.04, 7.18, 0.64 * math.sin(a) - 0.08, 0.64 * math.sin(a) + 0.06)
    octcol(g, ST, 0.0, -0.02, 0.72, 7.32, 7.46)
    cone_roof(g, 0.0, -0.02, 0.92, 7.40, 8.16)
    # arrow-slit eyes + a gate mouth
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.14, sx * 0.40)), 6.66, 6.92, 0.58, 0.66)
        g.b('Eyes', *sorted((sx * 0.20, sx * 0.34)), 6.70, 6.88, 0.62, 0.68)
        g.b('Eyes', *sorted((sx * 0.12, sx * 0.42)), 6.76, 6.82, 0.62, 0.68)
    g.b(D, -0.18, 0.18, 6.18, 6.46, 0.58, 0.66)
    g.b(OAK, -0.14, 0.14, 6.18, 6.40, 0.62, 0.67)
    if R.at(2):
        g.b(G, -0.86, 0.86, 7.44, 7.47, -0.10, 0.10)
    g.neon(R.at(1), 'F', 0.66, -0.40, 0.40, 6.58, 6.61, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                                  # oak drawbridge on chains
        g.b(ST2, 1.46, 2.72, 2.84, 3.96, -0.58, 0.58)
        g.b(OAK, 2.72, 2.84, 2.80, 4.02, -0.66, 0.66)
        for z in (-0.44, -0.22, 0.0, 0.22, 0.44):
            g.b(OAK, 2.84, 2.88, 2.82, 4.00, z - 0.09, z + 0.09)
        for y in (3.06, 3.74):
            g.b(D, 2.86, 2.92, y - 0.05, y + 0.05, -0.66, 0.66)
            for z in (-0.50, 0.0, 0.50):
                g.b(D, 2.90, 2.96, y - 0.03, y + 0.03, z - 0.03, z + 0.03)
        for z in (-0.56, 0.56):                                                       # chains up to the elbow
            g.chain(D, [(2.92, 3.96, z), (2.70, 4.40, z * 0.7)], 0.05, 0.05, kinds=(D, ST2))
        g.neon(R.at(2), 'F', 0.58, 1.70, 2.48, 3.40, 3.43, t=0.03)

    def upper(g, R):
        bricks(g, 'S', 2.36, -0.40, 0.40, 4.32, 5.06, 3, 2, k1=ST, k2=ST2)

    def fist(g, R):
        block_fist(g, R, shell=ST, knuckle=ST2, palm=D)
    arm(g, R, upper=ST2, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ST2, layers=1, skip=('front', 'side', 'crest', 'back'))
    # square bastion with battlements, arrow slits and a pennant
    g.b(ST, 1.26, 2.86, 6.40, 6.86, -0.78, 0.78)
    bricks(g, 'S', 2.86, -0.74, 0.74, 5.64, 6.84, 4, 3, k1=ST, k2=ST2)
    bricks(g, 'F', 0.78, 1.30, 2.84, 5.92, 6.84, 3, 3, k1=ST, k2=ST2)
    g.b(ST2, 1.20, 2.92, 6.82, 6.92, -0.84, 0.84)
    for (x, z) in ((1.32, -0.72), (1.32, 0.72), (2.80, -0.72), (2.80, 0.72), (2.80, 0.0), (2.06, 0.72), (2.06, -0.72), (1.32, 0.0)):
        g.b(ST, x - 0.14, x + 0.14, 6.92, 7.20, z - 0.14, z + 0.14)
    slit(g, 'S', 2.92, 0.0, 6.30, h=0.34, w=0.08, kind=G if R.at(2) else D)
    slit(g, 'F', 0.84, 2.06, 6.30, h=0.34, w=0.08, kind=G if R.at(2) else D)
    g.b(D, 2.02, 2.08, 6.92, 7.58, -0.03, 0.03)                                       # pennant
    g.hull(RED, [(2.08, 7.56, -0.02), (2.08, 7.56, 0.02), (2.08, 7.30, -0.02), (2.08, 7.30, 0.02), (2.56, 7.44, 0.0)])
    g.neon(R.at(1), 'F', 0.86, 1.40, 2.66, 5.68, 5.72, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=ST2)
    # curtain wall between two round towers, red banner on the wall
    g.b(ST, -0.70, 0.70, 3.70, 5.30, -1.62, -1.38)
    bricks(g, 'K', -1.62, -0.70, 0.70, 3.72, 5.28, 5, 3, k1=ST, k2=ST2)
    for x in (-0.56, -0.18, 0.18, 0.56):
        g.b(ST, x - 0.10, x + 0.10, 5.30, 5.52, -1.62, -1.38)
    for sx in (-1, 1):
        courses(g, sx * 0.92, -1.50, 0.38, 3.56, 5.80, 5)
        octcol(g, ST2, sx * 0.92, -1.50, 0.46, 5.80, 5.92)
        cone_roof(g, sx * 0.92, -1.50, 0.50, 5.92, 6.66)
        slit(g, 'K', -1.90, sx * 0.92, 4.80, h=0.30, w=0.07, kind=G if R.at(2) else D)
    banner(g, -0.36, 0.36, 5.20, 1.20, -1.70, emblem=G if R.at(2) else 'Body')
    g.neon(R.at(1), 'K', -1.62, -0.60, 0.60, 3.80, 3.83, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.74
    for (a, b, w, h) in (((1.10, 5.90), (2.10, 7.72), 0.56, 1.70), ((1.10, 5.50), (3.20, 7.10), 0.50, 1.40)):
        a3 = Vector((a[0], a[1], z)); b3 = Vector((b[0], b[1], z))
        g.taper(D, tuple(a3), tuple(b3), 0.10, 0.10, 0.08, 0.08)
        ball(g, OAK, (b[0], b[1] + 0.04, z), 0.08, n=6)
        top = b3 - (b3 - a3).normalized() * 0.20
        g.b(D, top.x - w / 2 - 0.04, top.x + w / 2 + 0.04, top.y - 0.04, top.y + 0.04, z - 0.04, z + 0.04)
        banner(g, top.x - w / 2, top.x + w / 2, top.y - 0.04, h, z - 0.06, emblem=G if R.at(2) else 'Body')
    rbox(g, ST, 0.90, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                  # tiny turret
        courses(g, 0.0, 0.0, 0.34, -0.70, 0.10, 3)
        octcol(g, ST2, 0.0, 0.0, 0.42, 0.10, 0.20)
        cone_roof(g, 0.0, 0.0, 0.46, 0.20, 0.74)
        g.b('Glow', -0.05, 0.05, -0.40, -0.14, 0.33, 0.37)
        g.b('Glow', -0.14, 0.14, -0.30, -0.24, 0.33, 0.37)
    corebase.crystal(g, R, body=ST2, heart=heart)
