# SLAM — Kernel components (rank 12, tier 2), Root core (Fusion reactor holding a mini hoop with a ball)
# Read: BASKETBALL SLAM DUNK — orange ball with black seams, purple + gold team jersey, white high-top sneakers,
# hoop with orange rim and white net (topper = panier), shot clock.
# Head = basketball head with a sweatband and visor; pads = backboard + rim + net (a hoop on each shoulder);
# forearms = compression sleeves with fat sweatbands; legs = baggy team shorts, tall striped socks and high-tops;
# chest = jersey with number; back = shot clock "24" over a ball; wings = speed-streak wings ending in a ball.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, ring, octax
from w5nlib import cyl, ringc, ball, horn, bezier, rbox, meridians, pix

THEME = {
    'name': 'slam', 'core': 'reactor',
    'colors': {'Body': (0.96, 0.46, 0.10), 'Body2': (0.97, 0.97, 0.97), 'Body3': (0.40, 0.20, 0.78),
               'Body4': (1.00, 0.78, 0.15), 'Dark': (0.08, 0.08, 0.10), 'Ring1': (0.96, 0.46, 0.10), 'Ring2': (1.00, 0.78, 0.15)},
}
ORG, WHT, PUR, GOLD = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi
DIG = {'2': ["111", "001", "111", "100", "111"], '4': ["101", "101", "111", "001", "001"],
       '3': ["111", "001", "111", "001", "111"], '1': ["010", "110", "010", "010", "111"]}


def bball(g, c, r, n=10, seam=0.022):
    ball(g, ORG, c, r, n=n)
    meridians(g, D, c, r * 1.02, n=2, w=seam, lat=0.98, k=8, phase=0.0)
    meridians(g, D, c, r * 1.02, n=2, w=seam, lat=0.98, k=8, phase=PI / 2)
    ringc(g, D, c, r * 0.98, r * 1.03, seam * 2, axis='y', n=12)


def number(g, txt, face, pl, u0, v0, s, kind, t=0.04, mirror=False):
    if mirror:                                                                   # back faces: read correctly from behind
        txt = txt[::-1]
    for k, ch in enumerate(txt):
        rows = [r[::-1] for r in DIG[ch]] if mirror else DIG[ch]
        pix(g, rows, face, pl, u0 + k * s * 4, v0, s, t, {'1': kind})


def hoop(g, c, r, out=(1, 0, 0), net=True, s=1.0):
    """orange rim (horizontal ring) with a white net hanging below"""
    ringc(g, ORG, c, r - 0.05 * s, r + 0.02 * s, 0.06 * s, axis='y', n=12)
    if net:
        n = 8
        for i in range(n):
            a = 2 * PI * i / n
            p0 = (c[0] + r * math.cos(a), c[1] - 0.03, c[2] + r * math.sin(a))
            a2 = a + PI / n
            p1 = (c[0] + r * 0.62 * math.cos(a2), c[1] - 0.46 * s, c[2] + r * 0.62 * math.sin(a2))
            horn(g, WHT, [p0, p1], 0.022 * s, 0.022 * s, n=4)
            a3 = a - PI / n
            p2 = (c[0] + r * 0.62 * math.cos(a3), c[1] - 0.46 * s, c[2] + r * 0.62 * math.sin(a3))
            horn(g, WHT, [p0, p2], 0.022 * s, 0.022 * s, n=4)
        ringc(g, WHT, (c[0], c[1] - 0.46 * s, c[2]), r * 0.58, r * 0.66, 0.04 * s, axis='y', n=10)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # tall white socks with purple/gold stripes
        octcol(g, WHT, LX, 0.0, 0.52, 1.10, 1.86)
        octcol(g, PUR, LX, 0.0, 0.55, 1.58, 1.68)
        octcol(g, GOLD, LX, 0.0, 0.55, 1.70, 1.76)
        g.neon(R.at(2), 'F', 0.52, LX - 0.24, LX + 0.24, 1.30, 1.33, t=0.03)

    def foot(g, R):                                                               # high-top sneaker
        g.b(WHT, LX - 0.62, LX + 0.62, 0.0, 0.22, -0.86, 1.16)                    # thick midsole
        g.b(D, LX - 0.64, LX + 0.64, 0.0, 0.06, -0.88, 1.18)
        rbox(g, WHT, LX - 0.56, LX + 0.56, 0.20, 0.80, -0.80, 0.56, c=0.14)       # upper
        rbox(g, WHT, LX - 0.52, LX + 0.52, 0.20, 0.50, 0.40, 1.12, c=0.16)        # toe box
        g.b(PUR, LX - 0.58, LX + 0.58, 0.64, 0.80, -0.82, 0.30)                   # ankle collar
        for k in range(3):                                                        # laces
            z = 0.30 + k * 0.20
            g.b(D, LX - 0.30, LX + 0.30, 0.52 - k * 0.04, 0.58 - k * 0.04, z, z + 0.08)
        g.hull(GOLD, [(LX + 0.58, 0.28, -0.70), (LX + 0.58, 0.44, -0.70), (LX + 0.58, 0.30, 0.80), (LX + 0.58, 0.60, 0.20),
                      (LX + 0.62, 0.28, -0.70), (LX + 0.62, 0.44, -0.70), (LX + 0.62, 0.30, 0.80), (LX + 0.62, 0.60, 0.20)])
        g.b(PUR, LX - 0.40, LX + 0.40, 0.24, 0.40, -0.86, -0.80)
        g.neon(R.at(1), 'S', LX + 0.62, -0.80, 0.90, 0.10, 0.14, t=0.03)

    def knee(g, R):
        rbox(g, D, LX - 0.44, LX + 0.44, 1.80, 2.20, 0.40, 0.64, c=0.08)        # knee pad
        g.b(PUR, LX - 0.30, LX + 0.30, 1.96, 2.04, 0.62, 0.66)

    def thigh(g, R):                                                              # baggy shorts
        rbox(g, PUR, LX - 0.68, LX + 0.68, 2.06, 2.80, -0.62, 0.64, c=0.10)
        g.b(GOLD, LX + 0.66, LX + 0.72, 2.10, 2.78, -0.18, 0.18)
        g.b(WHT, LX + 0.66, LX + 0.72, 2.10, 2.78, 0.20, 0.26)
        g.b(WHT, LX - 0.70, LX + 0.70, 2.06, 2.12, -0.64, 0.66)
        g.neon(R.at(2), 'S', LX + 0.72, -0.02, 0.02, 2.20, 2.70, t=0.02)
    leg(g, R, thigh=PUR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=PUR, chest=PUR, belly=WHT, skip=('pecs', 'abs'))
    # jersey: white trimmed neckline + armholes, gold side panels, number on the belly
    for sx in (-1, 1):
        rbox(g, PUR, *sorted((sx * 0.72, sx * 1.44)), 4.66, 5.66, 0.60, 0.80, c=0.08)
        g.b(WHT, *sorted((sx * 1.36, sx * 1.48)), 4.66, 5.70, 0.60, 0.84)
        g.hull(WHT, [(sx * 0.70, 5.70, 0.82), (sx * 0.80, 5.70, 0.82), (sx * 0.70, 4.70, 0.84), (sx * 0.80, 4.70, 0.84),
                     (sx * 0.70, 5.70, 0.86), (sx * 0.80, 5.70, 0.86), (sx * 0.70, 4.70, 0.88), (sx * 0.80, 4.70, 0.88)])
        g.b(GOLD, *sorted((sx * 1.16, sx * 1.48)), 3.96, 4.60, 0.62, 0.70)
    g.b(PUR, -0.82, 0.82, 3.30, 3.96, 0.42, 0.50)
    number(g, '23', 'F', 0.50, -0.46, 3.92, 0.11, GOLD, t=0.05)
    g.b(WHT, -0.84, 0.84, 3.24, 3.32, 0.40, 0.54)
    g.neon(R.at(1), 'F', 0.86, 0.70, 0.80, 4.80, 5.60, t=0.02, sym=True)


def head(p, g, R):
    base.neck(g, R)
    bball(g, (0.0, 6.78, 0.0), 0.68, n=12)                                        # basketball head
    octcol(g, PUR, 0.0, 0.0, 0.70, 6.94, 7.10)                                    # sweatband
    octcol(g, WHT, 0.0, 0.0, 0.71, 7.00, 7.04)
    g.b(D, -0.46, 0.46, 6.52, 6.82, 0.48, 0.66)                                   # visor
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.08, sx * 0.38)), 6.60, 6.74, 0.62, 0.68)
    g.b(GOLD, -0.10, 0.10, 6.96, 7.08, 0.66, 0.72)
    if R.at(2):
        g.neon(True, 'F', 0.66, -0.40, 0.40, 6.48, 6.51, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                               # compression sleeve + fat sweatband
        octcol(g, PUR, 2.09, 0.0, 0.56, 2.84, 3.96)
        octcol(g, WHT, 2.09, 0.0, 0.68, 2.86, 3.36)
        octcol(g, PUR, 2.09, 0.0, 0.70, 3.06, 3.16)
        octcol(g, GOLD, 2.09, 0.0, 0.60, 3.80, 3.92)
        g.neon(R.at(2), 'F', 0.58, 1.80, 2.38, 3.60, 3.63, t=0.03)

    def upper(g, R):
        g.b(GOLD, 1.58, 2.38, 4.96, 5.04, -0.44, 0.44)
        disc(g, ORG, (2.42, 4.62, 0.0), 0.28, 0.08, axis='x', n=10)               # basketball badge
        g.b(D, 2.46, 2.48, 4.34, 4.90, -0.02, 0.02)
        g.b(D, 2.46, 2.48, 4.60, 4.64, -0.28, 0.28)

    def fist(g, R):
        block_fist(g, R, shell=WHT, knuckle=PUR, palm=D)
    arm(g, R, upper=PUR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=PUR, layers=1, skip=('front', 'side', 'crest'))
    # backboard standing on the pad, facing outward, with rim + net sticking out
    g.b(D, 1.40, 1.66, 6.40, 6.76, -0.20, 0.20)
    g.b(WHT, 1.56, 1.66, 6.72, 7.56, -0.74, 0.74)
    g.b(D, 1.54, 1.68, 6.70, 6.76, -0.76, 0.76)
    for (z0, z1, y0, y1) in ((-0.30, 0.30, 7.00, 7.06), (-0.30, 0.30, 7.36, 7.42), (-0.30, -0.24, 7.00, 7.42), (0.24, 0.30, 7.00, 7.42)):
        g.b(ORG if not R.at(2) else G, 1.66, 1.70, y0, y1, z0, z1)
    g.b(D, 1.66, 1.98, 6.96, 7.02, -0.06, 0.06)
    hoop(g, (2.32, 7.00, 0.0), 0.34)
    g.b(GOLD, 1.20, 2.86, 6.38, 6.46, -0.78, 0.78)
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.72, 5.76, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=PUR)
    cz = -1.58
    # shot clock box on a post over a basketball
    rbox(g, D, -0.66, 0.66, 5.10, 5.90, cz - 0.20, cz + 0.20, c=0.08)
    g.b(GOLD, -0.70, 0.70, 5.86, 5.96, cz - 0.22, cz + 0.22)
    number(g, '24', 'K', cz - 0.20, -0.42, 5.78, 0.11, G if R.at(1) else ORG, t=0.03, mirror=True)
    bball(g, (0.0, 4.40, -1.42), 0.50, n=10)
    g.neon(R.at(1), 'K', -1.46, -0.50, 0.50, 3.80, 3.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.74
    # speed-streak wing: swept blades in team colours, a basketball at the leading tip
    blades = [((1.10, 6.00), (2.80, 7.36), 0.34, PUR), ((1.10, 5.70), (3.10, 6.50), 0.30, GOLD),
              ((1.10, 5.40), (3.02, 5.64), 0.26, WHT), ((1.10, 5.20), (2.60, 4.90), 0.22, PUR)]
    for i, ((ax, ay), (bx_, by), w, k) in enumerate(blades):
        g.taper(k, (ax, ay, z - 0.03 * i), (bx_, by, z - 0.03 * i), w, 0.10, 0.06, 0.06)
        if R.at(2) and i < 3:
            g.taper(G, (ax + (bx_ - ax) * 0.3, ay + (by - ay) * 0.3, z - 0.03 * i + 0.06), (bx_, by, z - 0.03 * i + 0.06), 0.05, 0.02, 0.02, 0.02)
    bball(g, (2.94, 7.40, z + 0.04), 0.36, n=10)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # mini hoop with a ball dropping in
        g.b(WHT, -0.44, 0.44, 0.10, 0.62, -0.44, -0.38)
        g.b(D, -0.20, 0.20, 0.20, 0.44, -0.38, -0.36)
        hoop(g, (0.0, 0.18, -0.08), 0.26, s=0.7)
        bball(g, (0.0, -0.30, 0.10), 0.30, n=10)
        g.b(G, -0.30, 0.30, -0.74, -0.68, -0.30, 0.30)
    corebase.reactor(g, R, body=PUR, heart=heart)
    corebase.reactor_ring(g, R)
