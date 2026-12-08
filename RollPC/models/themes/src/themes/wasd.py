# WASD — Bluescreen components (rank 20, tier 3), Bluescreen core (Cube vault holding a glowing WASD key cluster;
# topper "touches")
# Read: a GAMING KEYBOARD + MOUSE setup — light-grey keycaps on a gunmetal deck, the four RED WASD keys (inverted-T
# cluster), cyan RGB underglow strips, a mouse cursor arrow, a gaming mouse, a mechanical switch with a cross stem.
# No letters/digits anywhere (paired parts mirror): keys are read by shape, colour and the WASD layout.
# Head = one giant red keycap (the W) with a visor and a mouse-cursor arrow on top; pads = WASD clusters on
# gunmetal key plates with RGB glow; legs = keycap-column shins on gaming-mouse boots (buttons + scroll wheel);
# forearms = keyboard bracers with key grids and a spacebar; chest = function-key row + arrow cluster;
# back = a giant mechanical switch with a red cross stem; wings = split-keyboard halves.  Tier 3: RGB glow.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring
from w6rlib import cyl, ringc, ball, horn, bezier, rbox, ecyl, Rot

THEME = {
    'name': 'wasd', 'core': 'cube',
    'colors': {'Body': (0.86, 0.87, 0.90), 'Body2': (0.24, 0.26, 0.31), 'Body3': (0.94, 0.20, 0.24),
               'Body4': (0.18, 0.86, 0.96), 'Dark': (0.08, 0.08, 0.10), 'Ring1': (0.94, 0.20, 0.24), 'Ring2': (0.18, 0.86, 0.96)},
}
KEY, DECK, RED, RGB = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def keycap(g, kind, c, w, h, up='y', d=None, top=0.74, dish=True):
    """keycap frustum: footprint w x d at c, height h along +up ('y', 'z', '-z', 'x'); concave dish on the top"""
    d = w if d is None else d
    x, y, z = c
    def P(u, v, t):
        if up == 'y': return (x + u, y + t, z + v)
        if up == 'z': return (x + u, y + v, z + t)
        if up == '-z': return (x + u, y + v, z - t)
        return (x + t, y + v, z + u)
    pts = [P(su * w / 2, sv * d / 2, 0) for su in (-1, 1) for sv in (-1, 1)]
    pts += [P(su * w / 2 * top, sv * d / 2 * top, h) for su in (-1, 1) for sv in (-1, 1)]
    g.hull(kind, pts)
    if dish:
        q = [P(su * w / 2 * top * 0.7, sv * d / 2 * top * 0.7, h - 0.005) for su in (-1, 1) for sv in (-1, 1)]
        q += [P(su * w / 2 * top * 0.7, sv * d / 2 * top * 0.7, h + 0.012) for su in (-1, 1) for sv in (-1, 1)]
        g.hull(D if kind != D else KEY, q, flat=True)


def wasd(g, c, k, up='y', kinds=(RED, RED), h=None, glow=False):
    """inverted-T cluster (W above A S D) centred c, key pitch k; plane depends on up"""
    h = k * 0.45 if h is None else h
    x, y, z = c
    for (i, j) in ((0, 1), (-1, 0), (0, 0), (1, 0)):
        if up == 'y': p = (x + i * k, y, z - (j - 0.5) * k)
        elif up == 'z': p = (x + i * k, y + (j - 0.5) * k, z)
        elif up == '-z': p = (x - i * k, y + (j - 0.5) * k, z)
        else: p = (x, y + (j - 0.5) * k, z + i * k)
        keycap(g, kinds[0] if (i, j) == (0, 1) else kinds[1], p, k * 0.88, h, up=up)
        if glow:
            if up == 'y': g.b(G, p[0] - k * 0.44, p[0] + k * 0.44, y - 0.02, y + 0.02, p[2] - k * 0.44, p[2] + k * 0.44)


def cursor(g, kind, c, s, t=0.08, edge=None):
    """mouse-cursor arrow pointing up-left, facing +Z"""
    x, y, z = c
    def Q(pts): return [(x + u * s, y + v * s, z + w) for (u, v) in pts for w in (-t / 2, t / 2)]
    g.hull(kind, Q(((0.0, 0.0), (0.0, -0.80), (0.56, -0.58))))                     # head triangle
    g.hull(kind, Q(((0.14, -0.50), (0.30, -0.56), (0.52, -1.00), (0.36, -1.06))))  # tail
    if edge:
        g.hull(edge, [(x + u * s, y + v * s, z - t / 2 - 0.02) for (u, v) in ((-0.06, 0.08), (-0.06, -0.90), (0.66, -0.62))]
               + [(x + u * s, y + v * s, z - t / 2 - 0.005) for (u, v) in ((-0.06, 0.08), (-0.06, -0.90), (0.66, -0.62))])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # gunmetal deck + keycap column
        g.b(DECK, LX - 0.54, LX + 0.54, 1.10, 1.86, -0.54, 0.54)
        for k, y in enumerate((1.14, 1.40, 1.64)):
            keycap(g, RED if k == 1 else KEY, (LX, y + 0.11, 0.54), 0.46, 0.14, up='z', d=0.22)
        g.b(RGB, LX + 0.54, LX + 0.58, 1.16, 1.80, -0.40, 0.40)
        if R.at(3):
            g.b(G, LX - 0.56, LX + 0.56, 1.10, 1.14, -0.56, 0.56)

    def foot(g, R):                                                                  # gaming-mouse boot
        g.b(D, LX - 0.58, LX + 0.58, 0.0, 0.12, -0.90, 1.12)
        g.b(RGB, LX - 0.60, LX + 0.60, 0.06, 0.12, -0.92, 1.14)
        rbox(g, DECK, LX - 0.54, LX + 0.54, 0.12, 0.66, -0.86, 0.40, c=0.16)
        ball(g, DECK, (LX, 0.42, -0.70), (0.54, 0.30, 0.30), n=8)                     # rounded palm hump
        for sx in (-1, 1):                                                           # two buttons + split line
            x0, x1 = sorted((LX + sx * 0.04, LX + sx * 0.52))
            g.hull(KEY, [(x0, 0.12, 0.30), (x1, 0.12, 0.30), (x0, 0.62, 0.30), (x1, 0.62, 0.30),
                         (x0, 0.12, 1.10), (x1, 0.12, 1.10), (x0, 0.36, 1.10), (x1, 0.36, 1.10)])
        cyl(g, RED, (LX, 0.62, 0.54), 0.12, 0.10, axis='x', n=8)                      # scroll wheel
        g.b(RED, LX - 0.56, LX - 0.52, 0.30, 0.44, -0.30, 0.20)                       # side buttons
        g.neon(R.at(1), 'S', LX + 0.54, -0.70, 0.30, 0.30, 0.33, t=0.03)

    def knee(g, R):
        keycap(g, RED, (LX, 2.00, 0.50), 0.40, 0.14, up='z', d=0.24)

    def thigh(g, R):
        g.b(RGB, LX - 0.58, LX + 0.58, 2.52, 2.56, -0.54, 0.54)
    leg(g, R, thigh=DECK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=DECK, chest=KEY, belly=DECK, skip=('pecs',))
    # pecs: key plates with a 2x2 grid of keycaps each, function-key row above the bay, arrow cluster on the belly
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.72, sx * 1.42))
        g.b(DECK, x0, x1, 4.66, 5.66, 0.70, 0.80)
        g.b(RGB, x0, x1, 4.62, 4.66, 0.70, 0.82)
        for i in range(2):
            for j in range(2):
                keycap(g, KEY if (i + j) % 2 or sx < 0 else RED, (x0 + 0.18 + i * 0.34, 4.92 + j * 0.46, 0.80), 0.30, 0.14, up='z', d=0.40)
    for k in range(5):
        keycap(g, KEY, (-0.56 + k * 0.28, 5.52, 0.70), 0.24, 0.10, up='z', d=0.18)
    wasd(g, (0.0, 3.62, 0.58), 0.26, up='z', kinds=(KEY, KEY), h=0.10)
    if R.at(3):
        g.b(G, -0.42, 0.42, 3.28, 3.32, 0.58, 0.62)


def head(p, g, R):
    base.neck(g, R)
    g.b(D, -0.66, 0.66, 6.08, 6.20, -0.62, 0.62)
    keycap(g, RED, (0.0, 6.20, 0.0), 1.36, 1.06, up='y', d=1.24, top=0.80)            # the W key
    g.b(D, -0.46, 0.46, 6.48, 6.76, 0.56, 0.62)                                      # visor on the sloped front
    g.b('Eyes', -0.38, -0.08, 6.54, 6.70, 0.60, 0.64)
    g.b('Eyes', 0.08, 0.38, 6.54, 6.70, 0.60, 0.64)
    g.b(RGB, -0.70, 0.70, 6.18, 6.24, -0.64, 0.64)
    cursor(g, KEY, (-0.22, 8.14, 0.0), 0.86, t=0.10, edge=D)
    if R.at(3):
        g.b(G, -0.20, 0.20, 7.27, 7.29, -0.20, 0.20)


def arms(p, g, R):
    def fore(g, R):                                                                  # keyboard bracer
        g.b(DECK, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        for i in range(3):
            for j in range(2):
                keycap(g, RED if (i, j) == (1, 1) else KEY, (1.66 + i * 0.43, 3.14 + j * 0.50, 0.62), 0.36, 0.12, up='z', d=0.40)
        keycap(g, KEY, (2.74, 3.40, 0.0), 0.26, 0.12, up='x', d=1.00)                  # spacebar on the outer side
        g.b(RGB, 1.44, 2.74, 2.84, 2.88, -0.64, 0.64)
        g.neon(R.at(2), 'K', -0.62, 1.60, 2.58, 3.40, 3.44, t=0.03)

    def fist(g, R):
        block_fist(g, R, shell=KEY, knuckle=RED, palm=DECK)
    arm(g, R, upper=DECK, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=DECK, layers=1, skip=('front', 'crest', 'back'))
    g.b(DECK, 1.30, 2.76, 6.40, 6.56, -0.66, 0.66)
    t = Rot(g, (2.02, 6.56, 0.0), (0.50, 0, 0))                                      # key plate tilted to face front-up
    t.b(DECK, 1.24, 2.80, 6.50, 6.70, -0.70, 0.70)
    t.b(RGB, 1.22, 2.82, 6.46, 6.52, -0.72, 0.72)
    wasd(t, (2.02, 6.70, 0.14), 0.46, up='y', kinds=(RED, RED), h=0.28, glow=R.at(3))
    for x in (1.56, 2.48):                                                           # Q / E neighbours
        keycap(t, KEY, (x, 6.70, -0.44), 0.40, 0.24, up='y')


def reactor(p, g, R):
    base.reactor(g, R, shell=DECK)
    # giant mechanical switch facing back: gunmetal bottom housing, cyan clear top housing, red cross stem
    g.b(DECK, -0.84, 0.84, 3.70, 5.50, -1.40, -1.60)
    g.hull(RGB, [(x, y, -1.60) for x in (-0.80, 0.80) for y in (3.74, 5.46)] + [(x, y, -1.86) for x in (-0.56, 0.56) for y in (3.98, 5.22)])
    g.b(RED, -0.40, 0.40, 4.50, 4.70, -1.98, -1.80)
    g.b(RED, -0.10, 0.10, 4.20, 5.00, -1.98, -1.80)
    for sx in (-1, 1):
        g.b(D, sx * 0.84 - 0.06, sx * 0.84 + 0.06, 4.30, 4.90, -1.70, -1.40)        # clips
        g.b(KEY, sx * 0.50 - 0.08, sx * 0.50 + 0.08, 3.56, 3.72, -1.56, -1.44)      # pins
    g.cable([(0.70, 3.70, -1.30), (1.00, 3.40, -1.20), (1.10, 3.00, -1.00)], sz=0.10, kinds=(RGB, RGB, D))
    if R.at(3):
        g.b(G, -0.30, 0.30, 4.56, 4.64, -2.00, -1.98)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.66
    t = Rot(g, (1.10, 5.50, z), (0, 0, 0.42))                                         # split-keyboard half
    rbox(t, DECK, 1.00, 3.30, 5.10, 6.30, z - 0.10, z + 0.08, c=0.05)
    t.b(RGB, 1.00, 3.30, 5.04, 5.10, z - 0.10, z + 0.08)
    for i in range(5):
        for j in range(3):
            red = (i, j) in ((1, 2), (0, 1), (1, 1), (2, 1))
            keycap(t, RED if red else KEY, (1.28 + i * 0.44, 5.34 + j * 0.40, z - 0.10), 0.36, 0.12, up='-z', d=0.32)
    if R.at(3):
        t.b(G, 1.00, 3.30, 6.30, 6.34, z - 0.10, z + 0.08)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # glowing WASD cluster
        g.b(KEY, -0.56, 0.56, -0.40, 0.40, -0.10, 0.06)
        wasd(g, (0.0, 0.0, 0.06), 0.34, up='z', kinds=(RED, RED), h=0.18)
        g.b('Glow', -0.58, 0.58, -0.44, -0.40, -0.10, 0.08)
        g.b('Glow', -0.58, 0.58, 0.40, 0.44, -0.10, 0.08)
    corebase.cube(g, R, body=DECK, heart=heart)
