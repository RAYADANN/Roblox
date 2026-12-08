# RACKMOUNT — Supercharged components (rank 5, tier 0), Epic core (Cube vault holding a tiny server stack)
# Read: data-centre server rack — steel cabinet, black rack rails with square holes, stacked 1U/2U servers with drive
# bays + green status LEDs, yellow pull handles, blue/yellow patch cables, Wi-Fi router antennas (topper "antennes").
# Head = 3U server box with antennas; pads = network switch with RJ45 ports + hanging patch cables; legs = rack posts
# on caster wheels; forearms = rack rails with ears + server face; back = mini rack cabinet with perforated door;
# wings = router antenna fans. Tier 0: simple, no extra neon (green LEDs are paint).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc
from w4hlib import cyl, ball
from w4klib import server_face

THEME = {
    'name': 'rackmount', 'core': 'cube',
    'colors': {'Body': (0.70, 0.73, 0.78), 'Body2': (0.16, 0.46, 0.92), 'Body3': (0.32, 0.95, 0.42),
               'Body4': (1.00, 0.72, 0.12), 'Dark': (0.11, 0.12, 0.15), 'Ring1': (0.32, 0.95, 0.42)},
}
STL, BLU, LED, YEL = 'Body', 'Body2', 'Body3', 'Body4'


def rail(g, x0, x1, y0, y1, z0, z1, face='F', n=5):
    """black rack rail with a column of square holes"""
    g.b(D, x0, x1, y0, y1, z0, z1)
    h = (y1 - y0) / n; xc = (x0 + x1) / 2
    for i in range(n):
        y = y0 + h * (i + 0.5)
        if face == 'F': g.b(STL, xc - 0.04, xc + 0.04, y - 0.04, y + 0.04, z1, z1 + 0.02, flat=True)
        else: g.b(STL, x1, x1 + 0.02, y - 0.04, y + 0.04, (z0 + z1) / 2 - 0.04, (z0 + z1) / 2 + 0.04, flat=True)


def antenna(g, a, b, w=0.16, k=D, band=STL):
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); L = (b - a).length
    g.b(STL, a.x - 0.10, a.x + 0.10, a.y - 0.10, a.y + 0.10, a.z - 0.10, a.z + 0.10)        # hinge knuckle
    g.taper(k, tuple(a), tuple(b - d * 0.05), w, w, w * 0.78, w * 0.78)
    g.taper(k, tuple(b - d * 0.05), tuple(b), w * 0.78, w * 0.78, w * 0.4, w * 0.4)
    for f in (0.55, 0.80):
        p = a + d * L * f
        g.taper(band, tuple(p), tuple(p + d * 0.08), w * 1.12, w * 1.12, w * 1.12, w * 1.12)


def cable_loop(g, kind, a, b, sag, w=0.07, n=5):
    a, b = Vector(a), Vector(b); m = (a + b) / 2 + Vector(sag)
    from w4hlib import bezier
    g.chain(kind, bezier(tuple(a), tuple(m), tuple(b), n=n), w, w)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # two rack posts + steel side plate
        g.b(STL, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.50, 0.50)
        rail(g, LX - 0.60, LX - 0.40, 1.10, 1.86, 0.36, 0.58, n=4)
        rail(g, LX + 0.40, LX + 0.60, 1.10, 1.86, 0.36, 0.58, n=4)
        server_face(g, LX - 0.40, LX + 0.40, 1.34, 1.66, 0.48, bays=2)
        g.vent('S', LX + 0.56, -0.40, 0.30, 1.20, 1.76, 3)

    def foot(g, R):                                                               # rack base on caster wheels
        g.b(D, LX - 0.66, LX + 0.66, 0.34, 0.78, -0.86, 1.04)
        g.b(STL, LX - 0.62, LX + 0.62, 0.44, 0.72, 1.04, 1.12)
        for i in range(3):
            g.b(D, LX - 0.50 + i * 0.36, LX - 0.30 + i * 0.36, 0.52, 0.64, 1.12, 1.14, flat=True)
        for z in (-0.56, 0.70):
            g.b(YEL, LX - 0.26, LX + 0.26, 0.26, 0.34, z - 0.22, z + 0.22)          # fork plate
            g.b(YEL, LX - 0.24, LX - 0.16, 0.10, 0.30, z - 0.10, z + 0.10)
            g.b(YEL, LX + 0.16, LX + 0.24, 0.10, 0.30, z - 0.10, z + 0.10)
            disc(g, D, (LX, 0.15, z), 0.15, 0.30, axis='x', n=8)                     # caster wheel
            disc(g, STL, (LX, 0.15, z), 0.07, 0.32, axis='x', n=6)

    def knee(g, R):                                                               # rack ear with screws
        g.b(STL, LX - 0.40, LX + 0.40, 1.84, 2.18, 0.46, 0.58)
        for x in (-0.24, 0.24):
            g.b(D, LX + x - 0.06, LX + x + 0.06, 1.95, 2.07, 0.58, 0.62)

    def thigh(g, R):
        server_face(g, LX - 0.48, LX + 0.48, 2.24, 2.62, 0.52, bays=3)
    leg(g, R, thigh=STL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=STL, chest=STL, belly=STL, skip=('abs',))
    # rack rails framing the core bay + server unit over the belly
    for sx in (-1, 1):
        rail(g, *sorted((sx * 0.74, sx * 0.92)), 3.96, 5.60, 0.62, 0.82, n=6)
    server_face(g, -0.84, 0.84, 3.18, 3.56, 0.50, bays=4)
    server_face(g, -0.84, 0.84, 3.58, 3.94, 0.50, bays=4)
    # patch cables from the collar down the pecs
    cable_loop(g, BLU, (1.05, 5.70, 0.80), (1.30, 4.20, 0.80), (0.20, 0.0, 0.18), w=0.07)
    cable_loop(g, YEL, (-1.05, 5.70, 0.80), (-1.30, 4.20, 0.80), (-0.20, 0.0, 0.18), w=0.07)
    g.b(LED, -0.30, 0.30, 5.66, 5.72, 0.84, 0.88, flat=True)


def head(p, g, R):
    base.neck(g, R)
    g.b(STL, -0.72, 0.72, 6.12, 7.36, -0.64, 0.50)                                # 3U server box
    g.b(D, -0.74, 0.74, 7.30, 7.40, -0.66, 0.52)
    g.b(D, -0.74, 0.74, 6.10, 6.18, -0.66, 0.52)
    server_face(g, -0.66, 0.66, 6.96, 7.28, 0.50, bays=4)
    # visor blade with eyes
    g.b(D, -0.66, 0.66, 6.56, 6.92, 0.50, 0.58)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.14, sx * 0.48)), 6.66, 6.80, 0.58, 0.61)
    server_face(g, -0.66, 0.66, 6.20, 6.52, 0.50, bays=3)
    for sx in (-1, 1):                                                             # rack ears + yellow handles
        x0, x1 = sorted((sx * 0.72, sx * 0.86))
        g.b(STL, x0, x1, 6.20, 7.26, 0.36, 0.54)
        g.b(YEL, *sorted((sx * 0.86, sx * 0.94)), 6.40, 7.06, 0.40, 0.50)
        g.vent('S' if sx > 0 else 'N', sx * 0.72, -0.50, 0.20, 6.40, 7.10, 3)
    antenna(g, (-0.46, 7.40, -0.30), (-0.72, 8.16, -0.40), w=0.14)                 # router antennas (topper)
    antenna(g, (0.46, 7.40, -0.30), (0.72, 8.16, -0.40), w=0.14)
    g.b(LED, -0.10, 0.10, 7.40, 7.46, 0.10, 0.30, flat=True)


def arms(p, g, R):
    def fore(g, R):                                                               # rack rail vambrace + 2U server face
        g.b(STL, 1.46, 2.72, 2.86, 3.94, -0.54, 0.50)
        server_face(g, 1.52, 2.66, 3.40, 3.86, 0.50, bays=2)
        server_face(g, 1.52, 2.66, 2.94, 3.36, 0.50, bays=2)
        rail(g, 2.72, 2.86, 2.86, 3.94, -0.30, 0.30, face='S', n=4)
        g.b(YEL, 2.86, 2.96, 3.06, 3.74, -0.10, 0.10)
        g.b(D, 1.46, 2.72, 3.90, 3.96, -0.56, 0.52)

    def upper(g, R):
        cable_loop(g, BLU, (2.36, 5.00, 0.30), (2.36, 4.36, 0.30), (0.16, 0.0, 0.10), w=0.06, n=4)

    def fist(g, R):
        block_fist(g, R, shell=STL, knuckle=YEL, palm=D)
    arm(g, R, upper=STL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=STL, layers=1, skip=('front', 'crest'))
    # network switch on top: flat wide box, RJ45 port row, LEDs, cables hanging over the front
    g.b(D, 1.16, 2.98, 6.62, 6.98, -0.78, 0.66)
    g.b(STL, 1.20, 2.94, 6.66, 6.94, -0.74, 0.70)
    for i in range(6):
        x = 1.32 + i * 0.26
        g.b(D, x, x + 0.18, 6.70, 6.84, 0.70, 0.74, flat=True)
        g.b(LED if i % 2 == 0 else YEL, x + 0.02, x + 0.06, 6.86, 6.90, 0.70, 0.74, flat=True)
    for (x, k, s) in ((1.42, BLU, 0.36), (1.94, YEL, 0.50), (2.46, BLU, 0.30)):
        g.chain(k, [(x, 6.78, 0.76), (x + 0.04, 6.50, 0.92), (x + 0.10, 6.80 - s - 0.30, 0.94), (x + 0.20, 6.10 - s, 0.80)], 0.055, 0.055)
    g.b(D, 1.30, 2.84, 6.98, 7.06, -0.40, 0.20)
    disc(g, D, (2.02, 6.76, -0.78), 0.20, 0.06, axis='z')                           # rear fan
    disc(g, STL, (2.02, 6.76, -0.80), 0.08, 0.06, axis='z', n=6)


def reactor(p, g, R):
    base.reactor(g, R, shell=STL)
    # mini rack cabinet: black frame, perforated steel door, servers peeking above
    g.b(D, -0.82, 0.82, 3.56, 6.30, -1.80, -1.38)
    g.b(STL, -0.70, 0.70, 3.70, 5.50, -1.84, -1.80)
    for i in range(5):
        for j in range(6):
            x = -0.56 + i * 0.28; y = 3.86 + j * 0.27
            g.b(D, x - 0.06, x + 0.06, y - 0.06, y + 0.06, -1.86, -1.84, flat=True)
    g.b(YEL, 0.56, 0.64, 4.30, 4.90, -1.90, -1.84)                                  # door handle
    for k, y in enumerate((5.62, 5.94)):
        g.b(STL, -0.70, 0.70, y, y + 0.28, -1.84, -1.80)
        for i in range(3):
            g.b(D, -0.56 + i * 0.40, -0.26 + i * 0.40, y + 0.06, y + 0.22, -1.86, -1.84, flat=True)
        g.b(LED, 0.56, 0.62, y + 0.10, y + 0.18, -1.86, -1.84, flat=True)
    # cable bundle out of the top
    g.chain(BLU, [(-0.40, 6.30, -1.58), (-0.50, 6.62, -1.50), (-0.80, 6.70, -1.30)], 0.07, 0.07)
    g.chain(YEL, [(0.40, 6.30, -1.58), (0.50, 6.62, -1.50), (0.80, 6.70, -1.30)], 0.07, 0.07)


def wings(p, g, R):
    base.wing_root(g, R)
    # router box with LED row + fan of 3 antennas
    g.b(STL, 0.90, 1.50, 5.10, 6.30, -1.86, -1.50)
    g.b(D, 0.88, 1.52, 5.60, 5.70, -1.88, -1.48)
    for i in range(4):
        g.b(LED, 1.00 + i * 0.12, 1.06 + i * 0.12, 5.92, 6.00, -1.90, -1.86, flat=True)
    for (b, w) in (((3.30, 7.60, -1.68), 0.30), ((3.50, 5.95, -1.68), 0.30), ((3.10, 4.30, -1.68), 0.28)):
        a = Vector((1.46, 5.70, -1.68)); bb = Vector(b)
        antenna(g, tuple(a + (bb - a).normalized() * 0.08), b, w=w)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny server stack
        for i, y in enumerate((-0.48, -0.16, 0.16)):
            g.b(STL, -0.46, 0.46, y, y + 0.28, -0.40, 0.40)
            g.b(D, -0.40, 0.40, y + 0.05, y + 0.23, 0.40, 0.44)
            for j in range(3):
                g.b('Glow', -0.30 + j * 0.14, -0.22 + j * 0.14, y + 0.10, y + 0.18, 0.44, 0.47)
        for sx in (-1, 1):
            g.b(D, sx * 0.14 - 0.03, sx * 0.14 + 0.03, 0.44, 0.80, -0.03, 0.03)
            g.b('Glow', sx * 0.14 - 0.05, sx * 0.14 + 0.05, 0.80, 0.88, -0.05, 0.05)
    corebase.cube(g, R, body=STL, heart=heart)
    g.ring('Ring1', 1.12, 0.07, 0.07, n=8)
