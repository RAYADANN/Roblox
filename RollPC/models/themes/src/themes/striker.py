# STRIKER — Overmind components (rank 15, tier 2), Kernel core (Fusion Reactor around a soccer ball; topper "ballon")
# Read: a SOCCER STRIKER — blue jersey with white stripes and the number 9, white shorts, striped socks,
# shin guards, studded cleats, captain armband, black-and-white football, gold trophy, goal posts with a net.
# Head = football (white with black pentagons) with a sweatband and visor eyes; pads = jersey sleeves with a big
# "9" and stripes; legs = striped socks + shin guards + studded cleats; forearms = sweatband bracers + whistle;
# chest = jersey with a gold "9" and V-collar; back = gold trophy cup; wings = goal frames with nets.
# Tier 2: glowing stripes / studs.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc, checker
from w5olib import cyl, ball, horn, bezier, pix, star

THEME = {
    'name': 'striker', 'core': 'reactor',
    'colors': {'Body': (0.12, 0.36, 0.86), 'Body2': (0.96, 0.96, 0.97), 'Body3': (0.98, 0.76, 0.22),
               'Body4': (0.22, 0.66, 0.30), 'Dark': (0.10, 0.10, 0.12)},
}
JER, WHT, GOLD, PITCH = 'Body', 'Body2', 'Body3', 'Body4'
NINE = ["XXX", "X.X", "XXX", "..X", "XXX"]


def football(g, c, r, axis_rot=0.0):
    """white faceted ball with black pentagon patches (front, top, sides)"""
    x, y, z = c
    ball(g, WHT, (x, y, z), r, n=10)
    dirs = [(0, 0, 1), (0, 1, 0), (0.95, 0.30, 0.0), (-0.95, 0.30, 0.0), (0.6, -0.5, 0.62), (-0.6, -0.5, 0.62),
            (0.55, 0.62, 0.55), (-0.55, 0.62, 0.55), (0, 0.2, -1), (0.62, 0.6, -0.5), (-0.62, 0.6, -0.5)]
    for d in dirs:
        d = Vector(d).normalized()
        up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
        s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
        cc = Vector(c) + d * r * 0.93
        pts = []
        for i in range(5):
            a = 2 * math.pi * i / 5 + axis_rot
            for dd in (0.0, r * 0.10):
                pts.append(tuple(cc + (s1 * math.cos(a) + s2 * math.sin(a)) * r * 0.30 + d * dd))
        g.hull(D, pts, flat=True)


def stripes(g, cx, cz, r, y0, y1, n, k1, k2, rz=None):
    h = (y1 - y0) / n
    for i in range(n):
        octcol(g, k1 if i % 2 == 0 else k2, cx, cz, r, y0 + i * h, y0 + (i + 1) * h, rz=rz)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # striped sock + shin guard
        stripes(g, LX, 0.0, 0.52, 1.10, 1.86, 4, JER, WHT)
        g.hull(WHT, [(LX - 0.40, 1.16, 0.54), (LX + 0.40, 1.16, 0.54), (LX - 0.44, 1.84, 0.54), (LX + 0.44, 1.84, 0.54),
                     (LX - 0.32, 1.20, 0.70), (LX + 0.32, 1.20, 0.70), (LX - 0.34, 1.80, 0.72), (LX + 0.34, 1.80, 0.72)])
        g.b(JER, LX - 0.30, LX + 0.30, 1.60, 1.70, 0.70, 0.76)
        g.b(GOLD, LX - 0.10, LX + 0.10, 1.30, 1.50, 0.70, 0.76)
        g.neon(R.at(2), 'S', LX + 0.52, -0.40, 0.40, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                                  # studded cleat with laces + swoosh
        g.b(D, LX - 0.60, LX + 0.60, 0.10, 0.20, -0.86, 1.16)
        g.b(JER, LX - 0.56, LX + 0.56, 0.20, 0.74, -0.80, 0.40)
        g.hull(JER, [(LX - 0.54, 0.20, 0.40), (LX + 0.54, 0.20, 0.40), (LX - 0.50, 0.60, 0.40), (LX + 0.50, 0.60, 0.40),
                     (LX - 0.40, 0.20, 1.16), (LX + 0.40, 0.20, 1.16), (LX - 0.32, 0.36, 1.12), (LX + 0.32, 0.36, 1.12)])
        for k in range(3):                                                           # white laces
            z = 0.36 + k * 0.18
            g.b(WHT, LX - 0.22, LX + 0.22, 0.58 - k * 0.07, 0.63 - k * 0.07, z, z + 0.06)
        g.hull(GOLD, [(LX + 0.56, 0.30, -0.60), (LX + 0.60, 0.30, -0.60), (LX + 0.56, 0.36, 0.70), (LX + 0.60, 0.36, 0.70),
                      (LX + 0.56, 0.52, -0.40), (LX + 0.60, 0.52, -0.40)])                    # side swoosh
        for (dx, dz) in ((-0.36, -0.60), (0.36, -0.60), (-0.36, 0.30), (0.36, 0.30), (-0.30, 0.86), (0.30, 0.86)):
            octcone(g, G if R.at(2) else WHT, LX + dx, dz, 0.09, 0.06, 0.0, 0.10)

    def knee(g, R):
        g.b(WHT, LX - 0.32, LX + 0.32, 1.86, 2.16, 0.46, 0.56)

    def thigh(g, R):                                                                 # white shorts with a blue side stripe
        g.b(WHT, LX - 0.62, LX + 0.62, 2.14, 2.70, -0.56, 0.56)
        g.b(JER, LX + 0.62, LX + 0.66, 2.14, 2.70, -0.10, 0.10)
    leg(g, R, thigh=WHT, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=JER, chest=JER, belly=WHT, skip=('pecs', 'abs'))
    # jersey: white side stripes, V-collar, gold number 9 on the chest, white shorts waistband
    for sx in (-1, 1):
        g.b(WHT, *sorted((sx * 1.22, sx * 1.40)), 4.10, 5.70, 0.62, 0.74)
        pix(g, NINE, 'F', 0.70, sx * 1.00 - 0.21, 5.56, 0.14, 0.06, {'X': GOLD}) if sx > 0 else None
    for sx in (-1, 1):
        g.hull(WHT, [(sx * 0.30, 5.78, 0.70), (sx * 0.40, 5.78, 0.70), (0.0, 5.36, 0.70), (0.0, 5.48, 0.70),
                     (sx * 0.30, 5.78, 0.78), (sx * 0.40, 5.78, 0.78), (0.0, 5.36, 0.78), (0.0, 5.48, 0.78)])
    g.b(WHT, -0.84, 0.84, 3.30, 3.96, -0.56, 0.48)
    g.b(JER, -0.86, 0.86, 3.84, 3.96, -0.58, 0.50)
    star(g, GOLD, (-1.00, 5.30, 0.72), 0.18, t=0.04, axis='z')                           # club crest star
    g.neon(R.at(2), 'F', 0.74, 1.24, 1.38, 4.20, 5.60, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    football(g, (0.0, 6.92, 0.0), 0.80)
    # sweatband + visor eyes over the ball
    octcol(g, JER, 0.0, 0.0, 0.84, 7.16, 7.34, rz=0.82)
    g.b(D, -0.50, 0.50, 6.70, 6.98, 0.66, 0.80)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.08, sx * 0.40)), 6.76, 6.92, 0.78, 0.84)
    g.b(WHT, -0.16, 0.16, 7.20, 7.30, 0.82, 0.88)
    if R.at(2):
        g.b(G, -0.84, 0.84, 7.24, 7.27, 0.70, 0.86)


def arms(p, g, R):
    def fore(g, R):                                                                  # blue sleeve + white sweatband
        octcol(g, JER, 2.09, 0.0, 0.62, 3.30, 3.96)
        stripes(g, 2.09, 0.0, 0.68, 2.84, 3.30, 3, WHT, JER)
        g.b(GOLD, 2.70, 2.78, 3.44, 3.84, -0.20, 0.20)                                # whistle
        cyl(g, GOLD, (2.84, 3.52, 0.0), 0.10, 0.20, axis='x', n=8)
        g.neon(R.at(2), 'S', 2.70, -0.50, 0.50, 3.06, 3.09, t=0.03)

    def upper(g, R):                                                                 # captain armband "C"
        octcol(g, GOLD, 1.98, 0.0, 0.44, 4.50, 4.74)
        g.b(D, 2.40, 2.46, 4.56, 4.68, -0.20, 0.20)

    def fist(g, R):
        block_fist(g, R, shell=WHT, knuckle=JER, palm=D)
    arm(g, R, upper=JER, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=JER, layers=R.pick(1, 1, 2, 2), skip=('front', 'side', 'crest', 'back'))
    # jersey shoulder: white raglan stripes over the top, big white "9" on the outer side, gold trim
    for z in (-0.40, 0.40):
        g.b(WHT, 1.22, 2.90, 6.40, 6.58, z - 0.10, z + 0.10)
        g.b(WHT, 2.84, 2.92, 5.70, 6.58, z - 0.10, z + 0.10)
    star(g, GOLD, (2.96, 6.10, 0.0), 0.32, t=0.06, axis='x')                            # mirror-safe crest star
    octcol(g, WHT, 2.04, 0.0, 0.90, 5.62, 5.74, rz=0.82)
    football(g, (2.04, 7.02, 0.0), 0.30)                                                  # ball balanced on the pad
    if R.at(2):
        g.b(G, 1.40, 2.70, 6.70, 6.73, -0.62, -0.58)
    g.neon(R.at(1), 'F', 0.78, 1.40, 2.66, 5.66, 5.69, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=JER)
    # gold trophy cup: base, stem, bowl, two looping handles, a star
    g.b(D, -0.40, 0.40, 3.60, 3.84, -1.70, -1.30)
    octcone(g, GOLD, 0.0, -1.50, 0.26, 0.10, 3.84, 4.30)
    octcone(g, GOLD, 0.0, -1.50, 0.18, 0.60, 4.30, 5.50)
    octcol(g, GOLD, 0.0, -1.50, 0.64, 5.44, 5.58)
    for sx in (-1, 1):
        horn(g, GOLD, bezier((sx * 0.56, 5.30, -1.50), (sx * 1.10, 5.20, -1.50), (sx * 0.40, 4.56, -1.50), n=4), 0.07, 0.06, n=6)
    star(g, WHT, (0.0, 4.96, -2.04), 0.20, t=0.04, axis='z')
    football(g, (0.0, 5.80, -1.50), 0.28)
    g.neon(R.at(1), 'K', -1.72, -0.30, 0.30, 3.70, 3.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    # goal frame (post + crossbar) with a net grid, tilted outwards
    g.b(JER, 0.90, 1.30, 5.20, 6.20, -1.84, -1.58)
    x0, x1, y0, y1 = 1.30, 3.30, 4.80, 7.40
    g.b(WHT, x0, x1, y1 - 0.14, y1, z - 0.07, z + 0.07)                                 # crossbar
    g.b(WHT, x1 - 0.14, x1, y0, y1, z - 0.07, z + 0.07)                                 # post
    g.b(WHT, x0, x0 + 0.14, 5.20, y1, z - 0.07, z + 0.07)
    for i in range(1, 6):                                                              # net
        x = x0 + (x1 - x0) * i / 6
        g.b(D, x - 0.02, x + 0.02, y0 + 0.10, y1 - 0.14, z - 0.14, z - 0.10, flat=True)
    for j in range(1, 7):
        y = y0 + (y1 - y0) * j / 7
        g.b(D, x0 + 0.14, x1 - 0.14, y - 0.02, y + 0.02, z - 0.14, z - 0.10, flat=True)
    g.b(PITCH, x0, x1, y0 - 0.10, y0 + 0.04, z - 0.30, z + 0.20)                         # turf strip
    football(g, (2.50, 5.20, z - 0.04), 0.28)
    if R.at(2):
        g.b(G, x0, x1, y1 + 0.00, y1 + 0.03, z - 0.04, z + 0.04)


def core(p, g, R):
    import corebase
    def heart(g, R):
        football(g, (0.0, 0.0, 0.0), 0.46)
    corebase.reactor(g, R, body=JER, heart=heart)
    corebase.reactor_ring(g, R)
