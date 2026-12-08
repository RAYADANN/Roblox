# COCOA — Hacked components (rank 7, tier 1), Cracked core (Power Cell + knit bonnet topper)
# Read: hot-cocoa mug head with whipped cream + marshmallows, chocolate-bar abs, red/white knit sleeves + mitten fists,
# knit stockings with fluffy cuffs, marshmallow stacks on the pads, thermos on the back, candy-cane wings.
import base
from base import D, A, G, LX
from tlib import *
from w2clib import cyl, ring, gear, grid, stripes, bands, path

THEME = {
    'name': 'cocoa', 'core': 'cell',
    'colors': {'Body': (0.50, 0.29, 0.17), 'Body2': (0.98, 0.94, 0.86), 'Body3': (0.86, 0.14, 0.18),
               'Body4': (1.00, 0.74, 0.82), 'Dark': (0.20, 0.11, 0.07), 'Ring1': (0.98, 0.94, 0.86)},
}
CO, CR, RED, PK = 'Body', 'Body2', 'Body3', 'Body4'


def marsh(g, x, y, z, s=0.20, kind=CR):
    g.b(kind, x - s, x + s, y, y + s * 1.6, z - s, z + s)
    g.b(kind, x - s * 0.8, x + s * 0.8, y + s * 1.6, y + s * 1.7, z - s * 0.8, z + s * 0.8)


def cream(g, c, r, h, n=3):
    """stacked whipped-cream swirl"""
    x, y, z = c
    for i in range(n):
        rr = r * (1 - i / (n + 0.5))
        g.b(CR, x - rr, x + rr, y + i * h, y + (i + 1) * h, z - rr, z + rr)
        g.b(CR, x - rr * 1.08, x + rr * 1.08, y + i * h + h * 0.3, y + i * h + h * 0.7, z - rr * 0.7, z + rr * 0.7)
    g.b(CR, x - 0.05, x + 0.05, y + n * h, y + n * h + h * 0.8, z - 0.05, z + 0.05)


def cane(g, base_pt, top, hook=0.40, r=0.09, side=1):
    """candy cane: straight stick + hook, alternating red/cream cubes"""
    bx_, by, bz = base_pt; tx, ty, tz = top
    pts = [base_pt, top]
    for k in range(1, 5):
        a = math.pi * k / 4
        pts.append((tx + side * hook * (1 - math.cos(a)), ty + hook * math.sin(a), tz))
    g.chain(RED, pts, r, r, step=r * 1.5, kinds=(RED, CR))


def knit(g, x0, x1, y0, y1, z0, z1, n=4, pad=0.02):
    bands(g, (RED, CR), x0, x1, y0, y1, z0, z1, n, pad=pad)


def legs(p, g, R):
    base.legs(g, R, shell=CO, plate=CO, foot='block', skip=('shinplate', 'kneecap'))
    # knit stocking over the shin + fluffy cuff, boot fur trim
    knit(g, LX - 0.64, LX + 0.64, 1.12, 1.84, -0.62, 0.66, n=4)
    for k in range(4):
        x = LX - 0.48 + k * 0.32
        g.b(CR if k % 2 else RED, x - 0.06, x + 0.06, 1.30, 1.44, 0.66, 0.70, flat=True)     # knit dots
    g.b(CR, LX - 0.72, LX + 0.72, 1.84, 2.10, -0.70, 0.74)
    for x in (LX - 0.48, LX, LX + 0.48):
        g.b(CR, x - 0.16, x + 0.16, 1.80, 2.16, 0.70, 0.82)
    g.b(CR, LX - 0.70, LX + 0.70, 0.74, 0.90, -0.92, 1.18)                     # boot fur
    g.neon(R.at(1), 'F', 1.18, LX - 0.40, LX + 0.40, 0.80, 0.84)
    # chocolate square on the thigh
    grid(g, (CO, D), 'F', 0.64, LX - 0.40, LX + 0.40, 2.22, 2.74, 2, 2, t=0.06, stagger=False)


def torso(p, g, R):
    base.torso(g, R, shell=CO, chest=CR, belly=CO, skip=('abs',))
    # chocolate-bar abs (2 x 3 squares, dark grooves)
    g.b(D, -0.84, 0.84, 3.30, 3.96, 0.40, 0.46)
    for j in range(2):
        for i in range(3):
            x = -0.78 + i * 0.53
            y = 3.34 + j * 0.31
            g.b(CO, x, x + 0.48, y, y + 0.27, 0.46, 0.56)
            g.b(CO, x + 0.06, x + 0.42, y + 0.04, y + 0.23, 0.56, 0.60)
    # cream sweater yoke with red knit zig-zag across the chest
    g.b(CR, -1.20, 1.20, 5.30, 5.76, 0.60, 0.80)
    for k in range(8):
        x = -1.05 + k * 0.30
        g.hull(RED, [(x - 0.12, 5.40, 0.80), (x + 0.12, 5.40, 0.80), (x, 5.62, 0.80),
                     (x - 0.12, 5.40, 0.84), (x + 0.12, 5.40, 0.84), (x, 5.62, 0.84)], flat=True)
    # marshmallow buttons + scarf
    for x in (-0.95, 0.95):
        marsh(g, x, 4.30, 0.72, s=0.13)
    g.b(RED, -0.96, 0.96, 5.74, 5.98, -0.66, 0.50)
    g.b(RED, 0.40, 0.70, 4.70, 5.80, 0.78, 0.92)                                   # scarf tail
    bands(g, (CR, RED), 0.40, 0.70, 4.70, 4.90, 0.80, 0.94, 2)


def head(p, g, R):
    base.neck(g, R)
    # mug: cream ceramic, red band, face, handle on the right side
    g.b(CR, -0.72, 0.72, 6.12, 7.24, -0.72, 0.72)
    g.b(CR, -0.78, 0.78, 6.30, 7.06, -0.56, 0.56)
    g.b(CR, -0.56, 0.56, 6.30, 7.06, -0.78, 0.78)
    g.b(RED, -0.80, 0.80, 6.24, 6.38, -0.60, 0.60); g.b(RED, -0.60, 0.60, 6.24, 6.38, -0.80, 0.80)
    g.b(CO, -0.76, 0.76, 7.18, 7.30, -0.76, 0.76)                                  # chocolate drips over the rim
    for (x, h) in ((-0.50, 0.22), (-0.10, 0.34), (0.36, 0.18)):
        g.b(CO, x - 0.09, x + 0.09, 7.18 - h, 7.20, 0.76, 0.82)
    # face
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.18, sx * 0.48))
        g.b(D, x0 - 0.04, x1 + 0.04, 6.62, 6.92, 0.78, 0.82)
        g.b('Eyes', x0, x1, 6.66, 6.88, 0.80, 0.86)
        g.b(PK, x0, x1, 6.48, 6.56, 0.78, 0.82, flat=True)                         # blush
    g.b(D, -0.16, 0.16, 6.46, 6.52, 0.78, 0.82)
    g.b(D, -0.22, -0.16, 6.52, 6.58, 0.78, 0.82); g.b(D, 0.16, 0.22, 6.52, 6.58, 0.78, 0.82)
    # handle (right side, -X)
    g.b(CR, -1.12, -0.78, 6.90, 7.04, -0.14, 0.14)
    g.b(CR, -1.12, -0.78, 6.36, 6.50, -0.14, 0.14)
    g.b(CR, -1.18, -1.02, 6.36, 7.04, -0.14, 0.14)
    # cocoa surface + whipped cream + marshmallows + cinnamon stick
    g.b(CO, -0.66, 0.66, 7.24, 7.32, -0.66, 0.66)
    cream(g, (0.0, 7.32, 0.0), 0.50, 0.18, n=3)
    marsh(g, 0.46, 7.30, 0.36, s=0.14, kind=PK)
    marsh(g, -0.44, 7.30, 0.30, s=0.13)
    marsh(g, 0.30, 7.30, -0.46, s=0.13)
    g.taper(CO, (-0.40, 7.30, -0.40), (-0.70, 8.10, -0.56), 0.14, 0.14, 0.12, 0.12)
    if R.at(1):                                                                    # glowing steam wisps
        for (x, z) in ((0.50, 0.0), (-0.20, 0.50)):
            g.st(G, (x, 7.70, z), (x + 0.10, 7.92, z), 0.05, 0.05)
            g.st(G, (x + 0.10, 7.92, z), (x - 0.04, 8.12, z), 0.05, 0.05)
    g.vent('K', -0.78, -0.36, 0.36, 6.50, 6.94, 3, back=G if R.at(1) else D)


def mitten(g, R):
    # red knit mitten: big rounded hand + thumb + fluffy cream cuff
    g.b(RED, 1.42, 2.74, 1.90, 2.70, -0.56, 0.60)
    g.b(RED, 1.50, 2.66, 1.80, 1.92, -0.44, 0.48)
    g.b(RED, 1.36, 2.80, 2.00, 2.60, -0.46, 0.50)
    g.b(RED, 1.24, 1.44, 2.10, 2.52, 0.08, 0.50)                                   # thumb
    g.b(RED, 1.20, 1.40, 2.20, 2.44, 0.12, 0.44)
    for k in range(3):                                                             # cream knit stripes
        y = 2.06 + k * 0.20
        g.b(CR, 1.40, 2.76, y, y + 0.06, 0.58, 0.64, flat=True)
    g.b(CR, 1.36, 2.82, 2.62, 2.86, -0.66, 0.68)                                   # cuff
    g.neon(R.at(2), 'F', 0.64, 1.60, 2.60, 2.70, 2.76)


def arms(p, g, R):
    base.arms(g, R, shell=CO, gaunt=CO, fist=mitten, skip=('gauntside', 'gauntfront'))
    # knit sweater sleeve over the forearm (red/cream bands) + snowflake knit dots
    knit(g, 1.46, 2.72, 2.88, 3.92, -0.62, 0.62, n=5, pad=0.04)
    for (x, y) in ((1.80, 3.10), (2.36, 3.10), (2.08, 3.50)):
        g.b(CR, x - 0.08, x + 0.08, y - 0.05, y + 0.05, 0.66, 0.70, flat=True)
    # chocolate drop on the elbow
    g.b(CO, 1.70, 2.28, 4.30, 4.62, 0.40, 0.56)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CO, layers=1, skip=('front',))
    # chocolate drip edge + a stack of marshmallows on top
    for (z, h) in ((-0.50, 0.20), (-0.10, 0.34), (0.30, 0.16), (0.60, 0.28)):
        g.b(CO, 2.84, 2.92, 6.40 - h, 6.40, z - 0.10, z + 0.10)
    g.b(CR, 1.22, 2.84, 6.40, 6.50, -0.76, 0.76)
    marsh(g, 1.70, 6.50, 0.20, s=0.26)
    marsh(g, 2.30, 6.50, -0.20, s=0.26, kind=PK)
    marsh(g, 2.00, 6.94, 0.02, s=0.22)
    g.b(RED, 1.56, 2.50, 6.10, 6.22, 0.76, 0.84)
    g.neon(R.at(1), 'F', 0.84, 1.60, 2.46, 6.14, 6.18)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # thermos flask on the back: red body, cream cap + cup, steam
    cyl(g, RED, (0.0, 4.80, -1.42), 0.48, 2.00, 'y', n=8)
    cyl(g, CR, (0.0, 5.86, -1.42), 0.44, 0.24, 'y', n=8)
    cyl(g, D, (0.0, 6.04, -1.42), 0.26, 0.14, 'y', n=8)
    cyl(g, CR, (0.0, 4.10, -1.42), 0.50, 0.14, 'y', n=8)
    cyl(g, CR, (0.0, 5.30, -1.42), 0.50, 0.14, 'y', n=8)
    g.f(CR, 'K', -1.90, -0.24, 0.24, 4.50, 4.94, 0, 0.04)                           # snowflake label
    g.f(RED, 'K', -1.94, -0.05, 0.05, 4.54, 4.90, 0, 0.03, flat=True)
    g.f(RED, 'K', -1.94, -0.18, 0.18, 4.67, 4.77, 0, 0.03, flat=True)
    if R.at(1):
        for x in (-0.12, 0.14):
            g.st(G, (x, 6.12, -1.42), (x + 0.12, 6.40, -1.42), 0.05, 0.05)
            g.st(G, (x + 0.12, 6.40, -1.42), (x - 0.02, 6.70, -1.42), 0.05, 0.05)


def wings(p, g, R):
    base.wing_root(g, R)
    # big chocolate bar wing (bitten corner) + crossed candy canes
    g.hull(CO, [(1.10, 5.30, -1.62), (1.10, 6.30, -1.62), (2.90, 6.90, -1.62), (2.90, 5.70, -1.62),
                (1.10, 5.30, -1.80), (1.10, 6.30, -1.80), (2.90, 6.90, -1.80), (2.90, 5.70, -1.80)])
    for i in range(3):
        for j in range(2):
            x0 = 1.24 + i * 0.56; y0 = 5.40 + i * 0.13 + j * 0.52
            if i == 2 and j == 1: continue                                          # bite
            g.b(CO, x0, x0 + 0.48, y0, y0 + 0.44, -1.92, -1.80)
    g.b(D, 2.40, 2.90, 6.40, 6.94, -1.84, -1.58)
    g.b(RED, 1.10, 1.90, 5.24, 6.40, -1.56, -1.50)                                  # wrapper
    g.b(CR, 1.10, 1.90, 5.70, 5.80, -1.50, -1.46, flat=True)
    cane(g, (1.20, 4.90, -1.88), (2.50, 7.20, -1.88), hook=0.40, r=0.11, side=1)
    cane(g, (1.20, 5.00, -1.40), (2.80, 5.30, -1.40), hook=0.28, r=0.10, side=1)
    g.b(RED, 1.00, 1.40, 5.40, 5.80, -1.84, -1.56)                                   # bow
    g.b(RED, 1.36, 1.70, 5.36, 5.60, -1.80, -1.62); g.b(RED, 1.36, 1.70, 5.62, 5.86, -1.80, -1.62)
    marsh(g, 2.10, 4.70, -1.70, s=0.16)
    if R.at(1):
        g.st(G, (1.60, 6.20, -1.62), (2.00, 6.70, -1.62), 0.06, 0.06)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                # mini cocoa mug in the window
        g.f(CR, 'F', 0.56, -0.30, 0.30, -0.62, 0.12, 0, 0.10)
        g.f(CO, 'F', 0.56, -0.30, 0.30, 0.04, 0.14, 0, 0.12)
        g.f(RED, 'F', 0.56, -0.30, 0.30, -0.34, -0.24, 0, 0.12)
        g.f(CR, 'F', 0.56, 0.30, 0.44, -0.46, -0.04, 0, 0.08)
        g.f(G, 'F', 0.56, -0.08, 0.08, 0.20, 0.42, 0, 0.06)
    corebase.cell(g, R, body=CO, heart=heart, skip=('handle', 'terminals'))
    # knit bonnet topper (red + cream band + pompom)
    g.b(CR, -0.62, 0.62, 0.95, 1.13, -0.48, 0.48)
    g.b(RED, -0.54, 0.54, 1.13, 1.40, -0.42, 0.42)
    g.b(RED, -0.38, 0.38, 1.40, 1.56, -0.30, 0.30)
    for x in (-0.36, 0.0, 0.36):
        g.b(CR, x - 0.04, x + 0.04, 1.16, 1.36, 0.42, 0.45, flat=True)
    g.b(CR, -0.18, 0.18, 1.56, 1.86, -0.18, 0.18); g.b(CR, -0.22, 0.22, 1.62, 1.80, -0.12, 0.12)
    # orbiting marshmallows (Ring1 = cream)
    for k in range(6):
        a = k * math.pi / 3
        x, y = 1.18 * math.cos(a), 1.18 * math.sin(a)
        g.ob('Ring1', (x, y, 0.0), (0.13, 0.13, 0.13), rot=(0, 0, a))
