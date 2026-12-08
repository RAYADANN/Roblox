# TOON — Core Dump components (rank 24, tier 3), Core Dump core (Cube vault with a falling cartoon anvil)
# Read: CLASSIC CARTOON / rubber-hose toon — bold red, glove white, sunny yellow, ink-black outlines,
# gag props (wind-up key, spring boxing glove, anvil, dizzy stars).
# Head = round toon head: white face mask, huge pie-cut eyes, red ball nose, big grin, spring antenna with a ball;
# pads = coil springs bouncing a red bumper with a POW star; legs = thin rubber-hose shins in giant yellow
# cartoon shoes; forearms = puffy white glove cuffs; fists = big 4-finger white gloves with 3 ink lines;
# back = giant wind-up key; wings = spring-loaded boxing gloves. Tier 3: glowing dizzy stars + spark trims.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5qlib import cyl, ringc, ball, horn, bezier, rbox, star5

THEME = {
    'name': 'toon', 'core': 'cube',
    'colors': {'Body': (0.95, 0.20, 0.18), 'Body2': (0.98, 0.97, 0.93), 'Body3': (1.00, 0.80, 0.12),
               'Body4': (0.18, 0.52, 0.98), 'Dark': (0.08, 0.08, 0.09), 'Ring1': (1.00, 0.80, 0.12), 'Ring2': (0.98, 0.97, 0.93)},
}
RED, WHITE, YEL, BLUE = 'Body', 'Body2', 'Body3', 'Body4'
INK = D
PI = math.pi


def coil(g, kind, a, b, r, turns=4, w=0.07, n=8):
    """coil spring from a to b"""
    a, b = Vector(a), Vector(b); d = (b - a)
    dd = d.normalized(); up = Vector((0, 1, 0)) if abs(dd.y) < 0.9 else Vector((1, 0, 0))
    s1 = dd.cross(up).normalized(); s2 = dd.cross(s1).normalized()
    m = turns * n; pts = []
    for i in range(m + 1):
        t = i / m; ang = 2 * PI * turns * t
        pts.append(tuple(a + d * t + s1 * math.cos(ang) * r + s2 * math.sin(ang) * r))
    for p0, p1 in zip(pts[:-1], pts[1:]):
        g.st(kind, p0, p1, w, w, up=tuple(dd))


def glove(g, c, s=1.0, kind=WHITE, axis='y'):
    """big puffy cartoon glove (fist) with 3 ink lines on the back; knuckles face +Z"""
    x, y, z = c
    rbox(g, kind, x - 0.56 * s, x + 0.56 * s, y - 0.40 * s, y + 0.40 * s, z - 0.50 * s, z + 0.54 * s, c=0.16 * s)
    for k in range(4):                                                            # finger rolls
        xx = x - 0.42 * s + k * 0.28 * s
        cyl(g, kind, (xx, y - 0.10 * s, z + 0.50 * s), 0.14 * s, 0.24 * s, axis='x', n=8)
    for k in range(3):                                                            # ink lines on the back of the hand
        xx = x - 0.20 * s + k * 0.20 * s
        g.b(INK, xx - 0.025 * s, xx + 0.025 * s, y + 0.40 * s, y + 0.43 * s, z - 0.30 * s, z + 0.10 * s)
    rbox(g, kind, x + 0.40 * s, x + 0.70 * s, y - 0.30 * s, y + 0.10 * s, z + 0.0, z + 0.36 * s, c=0.08 * s)   # thumb


def pie_eye(g, cx, cy, z, h=0.36, w=0.17, look=0.0):
    rbox(g, INK, cx - w - 0.04, cx + w + 0.04, cy - h - 0.04, cy + h + 0.04, z - 0.02, z + 0.06, c=0.08)
    rbox(g, WHITE, cx - w, cx + w, cy - h, cy + h, z + 0.02, z + 0.10, c=0.08)
    rbox(g, INK, cx - 0.09 + look, cx + 0.09 + look, cy - 0.22, cy + 0.12, z + 0.08, z + 0.14, c=0.04)
    g.b(WHITE, cx - 0.04 + look, cx + 0.0 + look, cy + 0.02, cy + 0.08, z + 0.14, z + 0.16)       # glint


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # puffy red shorts with buttons
        rbox(g, RED, LX - 0.66, LX + 0.66, 2.14, 2.86, -0.60, 0.62, c=0.14)
        g.b(BLUE, LX - 0.24, LX + 0.18, 2.34, 2.70, 0.62, 0.68)                 # cartoon patch with stitches
        for k in range(3):
            g.b(WHITE, LX - 0.20 + k * 0.14, LX - 0.14 + k * 0.14, 2.30, 2.36, 0.66, 0.70)
        g.neon(R.at(3), 'S', LX + 0.66, -0.40, 0.40, 2.20, 2.24, t=0.03)

    def shin(g, R):                                                               # rubber-hose shin
        octcol(g, INK, LX, 0.0, 0.30, 1.10, 1.86)
        ringc(g, WHITE, (LX, 1.24, 0.0), 0.30, 0.38, 0.12, axis='y', n=8)        # sock cuff
        g.neon(R.at(2), 'F', 0.30, LX - 0.03, LX + 0.03, 1.40, 1.80, t=0.03)

    def foot(g, R):                                                               # giant cartoon shoe
        rbox(g, INK, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.80, 1.40, c=0.06)          # sole
        rbox(g, BLUE, LX - 0.62, LX + 0.62, 0.14, 0.78, -0.70, 0.60, c=0.20)
        ball(g, BLUE, (LX, 0.40, 0.92), (0.66, 0.34, 0.56), n=10)                  # round toe cap
        g.b(WHITE, LX - 0.40, LX + 0.40, 0.70, 0.80, -0.20, 0.40)                  # laces patch
        for z in (-0.04, 0.16):
            g.b(INK, LX - 0.30, LX + 0.30, 0.80, 0.83, z, z + 0.05)
        g.b(YEL, LX - 0.64, LX + 0.64, 0.18, 0.30, -0.72, 0.60)                    # yellow stripe
        if R.at(3):
            star5(g, G, (LX + 0.64, 0.46, -0.20), 0.18, 0.04, axis='x')
    leg(g, R, thigh=RED, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=WHITE, skip=('pecs',))
    for sx in (-1, 1):                                                            # round puffy chest
        ball(g, RED, (sx * 1.04, 5.14, 0.74), (0.44, 0.48, 0.18), n=8)
        ball(g, YEL, (sx * 0.90, 4.50, 0.74), (0.13, 0.13, 0.06), n=8)            # big buttons
        g.b(INK, sx * 0.90 - 0.03, sx * 0.90 + 0.03, 4.47, 4.53, 0.79, 0.81)
    for sx in (-1, 1):                                                            # suspender straps
        g.st(YEL, (sx * 0.70, 5.80, 0.74), (sx * 0.86, 4.10, 0.66), 0.16, 0.06)
    g.b(INK, -1.06, 1.06, 3.08, 3.26, -0.66, 0.66)                                # ink belt + gold buckle
    rbox(g, YEL, -0.20, 0.20, 3.02, 3.32, 0.62, 0.72, c=0.04)
    if R.at(3):
        star5(g, G, (0.0, 3.17, 0.74), 0.10, 0.03, axis='z')


def head(p, g, R):
    base.neck(g, R)
    ball(g, RED, (0.0, 6.84, -0.06), (0.74, 0.74, 0.66), n=12)                    # round head
    ball(g, WHITE, (0.0, 6.66, 0.22), (0.58, 0.52, 0.44), n=10)                    # face mask
    for sx in (-1, 1):
        pie_eye(g, sx * 0.20, 6.96, 0.52, look=0.03 * sx)
    ball(g, RED, (0.0, 6.62, 0.70), 0.13, n=8)                                    # ball nose
    g.b(WHITE, 0.02, 0.06, 6.68, 6.72, 0.80, 0.83)
    # big grin
    for k in range(7):
        a = PI * (1.15 + 0.70 * k / 6)
        x = 0.36 * math.cos(a); y = 6.48 + 0.18 * math.sin(a)
        g.b(INK, x - 0.06, x + 0.06, y - 0.03, y + 0.03, 0.58, 0.64)
    g.b(RED, -0.12, 0.12, 6.28, 6.34, 0.56, 0.62)                                 # tongue
    for sx in (-1, 1):                                                            # cartoon screw-bolt ears
        cyl(g, YEL, (sx * 0.74, 6.86, -0.06), 0.20, 0.16, axis='x', n=8)
        g.b(INK, sx * 0.82 - 0.02, sx * 0.82 + 0.02, 6.72, 7.00, -0.09, -0.03)
    for k, a in enumerate((-0.5, 0.0, 0.5)):                                      # curly hair tuft
        horn(g, INK, [(0.10 * k - 0.10, 7.50, 0.20), (0.30 * math.sin(a), 7.78, 0.30), (0.42 * math.sin(a) + 0.08, 7.82, 0.48)],
             0.07, 0.02, n=6)
    # spring antenna with a bouncing ball
    coil(g, INK, (0.0, 7.52, -0.30), (0.06, 7.86, -0.34), 0.07, turns=3, w=0.05, n=6)
    ball(g, YEL, (0.06, 7.96, -0.34), 0.12, n=8)
    if R.at(3):                                                                   # dizzy stars orbit
        for k in range(4):
            a = 2 * PI * k / 4 + 0.4
            star5(g, G, (0.92 * math.cos(a), 7.62 + 0.08 * math.sin(2 * a), 0.50 * math.sin(a)), 0.12, 0.04, axis='z')
    g.neon(R.at(1), 'F', 0.36, -0.30, 0.30, 6.16, 6.19, t=0.02)


def arms(p, g, R):
    def upper(g, R):                                                              # rubber-hose upper arm sleeve
        ringc(g, WHITE, (1.98, 4.50, 0.0), 0.40, 0.46, 0.12, axis='y', n=8)

    def fore(g, R):                                                               # puffy flared glove cuff
        octcone(g, INK, 2.09, 0.0, 0.34, 0.34, 3.40, 3.96)
        octcone(g, WHITE, 2.09, 0.0, 0.62, 0.42, 2.86, 3.46)
        for y in (3.02, 3.20):
            octcol(g, WHITE, 2.09, 0.0, 0.66, y, y + 0.06)
        g.neon(R.at(2), 'F', 0.64, 2.04, 2.14, 2.90, 3.40, t=0.03)
        if R.at(3):
            star5(g, G, (2.76, 3.66, 0.0), 0.14, 0.04, axis='x')

    def fist(g, R):
        glove(g, (2.09, 2.32, 0.04), s=0.92)
    arm(g, R, upper=RED, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=1, skip=('front', 'side', 'crest'))
    rbox(g, YEL, 1.30, 2.80, 6.36, 6.50, -0.70, 0.70, c=0.05)                     # spring base plate
    coil(g, INK, (2.06, 6.50, 0.0), (2.06, 6.96, 0.0), 0.34, turns=3, w=0.08)
    cyl(g, BLUE, (2.06, 7.10, 0.0), 0.62, 0.26, axis='y', n=12)                   # bouncing bumper
    ringc(g, INK, (2.06, 7.10, 0.0), 0.60, 0.66, 0.28, axis='y', n=12)
    star5(g, YEL, (2.06, 7.24, 0.0), 0.44, 0.06, axis='y')                        # POW star on top
    star5(g, WHITE, (2.86, 6.10, 0.0), 0.26, 0.05, axis='x')                       # side burst
    g.neon(R.at(1), 'F', 0.70, 1.50, 2.60, 6.40, 6.43, t=0.02)
    if R.at(3):
        ball(g, G, (2.06, 7.30, 0.0), 0.08, n=6)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # giant wind-up key: shaft out of the back, two big rounded bows
    cyl(g, YEL, (0.0, 4.60, -1.56), 0.12, 0.40, axis='z', n=8)
    cyl(g, INK, (0.0, 4.60, -1.42), 0.22, 0.08, axis='z', n=10)
    cyl(g, YEL, (0.0, 4.60, -1.80), 0.20, 0.14, axis='z', n=8)
    for sx in (-1, 1):
        c = (sx * 0.56, 4.60, -1.84)
        ringc(g, YEL, c, 0.22, 0.48, 0.14, axis='z', n=12)
        ringc(g, INK, c, 0.48, 0.52, 0.16, axis='z', n=12)
    g.neon(R.at(1), 'K', -1.46, -0.60, 0.60, 3.80, 3.84, t=0.03)
    if R.at(3):
        for sx in (-1, 1):
            cyl(g, G, (sx * 0.56, 4.60, -1.84), 0.18, 0.06, axis='z', n=10)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.62
    rbox(g, RED, 0.96, 1.40, 5.50, 5.94, z - 0.20, z + 0.20, c=0.06)             # spring mount
    coil(g, INK, (1.30, 5.80, z), (2.40, 6.60, z), 0.20, turns=5, w=0.07)
    # red boxing glove at the end, punching out
    c = (2.72, 6.84, z)
    ball(g, RED, c, (0.52, 0.44, 0.44), n=10)
    ball(g, RED, (c[0] - 0.10, c[1] + 0.34, c[2] + 0.06), (0.20, 0.16, 0.20), n=8)   # thumb
    ringc(g, WHITE, (2.32, 6.58, z), 0.20, 0.30, 0.16, axis='x', n=10)          # white cuff
    g.b(WHITE, 2.24, 2.44, 6.44, 6.74, z - 0.28, z + 0.28)
    for k in range(3):                                                            # speed lines
        y = 6.50 + k * 0.20
        g.b(WHITE, 1.40 + k * 0.10, 2.10 + k * 0.10, y + 0.40, y + 0.45, z - 0.04, z + 0.04)
    if R.at(3):
        star5(g, G, (3.08, 7.46, z), 0.18, 0.04, axis='z')


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # cartoon anvil
        g.b(INK, -0.26, 0.26, -0.56, -0.40, -0.22, 0.22)
        g.b(INK, -0.12, 0.12, -0.40, -0.10, -0.14, 0.14)
        g.hull(INK, [(-0.40, -0.10, -0.20), (0.30, -0.10, -0.20), (-0.40, -0.10, 0.20), (0.30, -0.10, 0.20),
                     (-0.44, 0.12, -0.22), (0.30, 0.12, -0.22), (-0.44, 0.12, 0.22), (0.30, 0.12, 0.22)])
        g.hull(INK, [(0.30, -0.02, -0.12), (0.30, 0.12, -0.12), (0.30, -0.02, 0.12), (0.30, 0.12, 0.12), (0.62, 0.12, 0.0)])
        g.b(WHITE, -0.40, 0.28, 0.12, 0.15, -0.18, 0.18)
        for k in range(3):
            a = 2 * PI * k / 3 + 0.3
            star5(g, 'Glow', (0.34 * math.cos(a), 0.40, 0.10 + 0.10 * math.sin(a)), 0.10, 0.03, axis='z')
    corebase.cube(g, R, body=RED, heart=heart)
