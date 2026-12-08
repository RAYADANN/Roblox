# JINGLE — Overflow components (rank 9, tier 1), Encrypted core (Power cell with a jingle-bell heart + santa hat)
# Read: Christmas elf / Santa helper — red coat with white fur trim, green elf parts, gold jingle bells.
# Head = Santa hat flopping back with pompom + bell, fur brim, rosy visor; pads = big gold jingle bells with a
# green bow + holly; legs = red/white striped stockings + green curly elf shoes with a bell on the toe;
# forearms = candy-cane striped with fur cuff, green mittens; back = wrapped gift box with gold bow;
# wings = two big holly leaves with red berries. Tier 1: simple, few neon lines.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ringc, ball, horn, bezier, bell, stripes_col

THEME = {
    'name': 'jingle', 'core': 'cell',
    'colors': {'Body': (0.80, 0.09, 0.12), 'Body2': (0.08, 0.50, 0.24), 'Body3': (1.00, 0.78, 0.18),
               'Body4': (0.97, 0.96, 0.93), 'Dark': (0.12, 0.06, 0.06), 'Ring1': (1.00, 0.78, 0.18), 'Ring2': (0.08, 0.50, 0.24)},
}
RED, GRN, GOLD, FUR = 'Body', 'Body2', 'Body3', 'Body4'


def furband(g, x0, x1, y0, y1, z0, z1, n=5):
    """chunky white fur trim: a band with lumpy tufts"""
    g.b(FUR, x0, x1, y0, y1, z0, z1)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n; dy = 0.03 if i % 2 else -0.02
        g.b(FUR, x - (x1 - x0) / n * 0.42, x + (x1 - x0) / n * 0.42, y0 - 0.03 + dy, y1 + 0.03 + dy, z1 - 0.02, z1 + 0.06)


def holly(g, c, s=1.0, z=None, berries=3, glow=False):
    """flat holly sprig facing +Z: two spiky leaves + berries"""
    x, y, zz = c
    for sg in (-1, 1):
        a = Vector((x, y, zz)); b = Vector((x + sg * 0.42 * s, y + 0.10 * s, zz))
        g.hull(GRN, [(a.x, a.y - 0.08 * s, zz), (a.x, a.y + 0.08 * s, zz), (b.x, b.y, zz),
                     ((a.x + b.x) / 2, (a.y + b.y) / 2 + 0.14 * s, zz), ((a.x + b.x) / 2, (a.y + b.y) / 2 - 0.12 * s, zz),
                     (a.x, a.y, zz + 0.05), (b.x, b.y, zz + 0.05), ((a.x + b.x) / 2, (a.y + b.y) / 2 + 0.14 * s, zz + 0.05),
                     ((a.x + b.x) / 2, (a.y + b.y) / 2 - 0.12 * s, zz + 0.05)])
    for k in range(berries):
        ball(g, G if glow else RED, (x + (k - 1) * 0.09 * s, y + (0.06 if k == 1 else 0.0) * s, zz + 0.07), 0.07 * s, n=6)


def bow(g, c, s=1.0, kind=GOLD, axis='z'):
    x, y, z = c
    for sg in (-1, 1):
        g.hull(kind, [(x, y - 0.08 * s, z - 0.06 * s), (x, y + 0.08 * s, z - 0.06 * s), (x, y - 0.08 * s, z + 0.06 * s), (x, y + 0.08 * s, z + 0.06 * s),
                      (x + sg * 0.34 * s, y + 0.18 * s, z - 0.05 * s), (x + sg * 0.34 * s, y - 0.14 * s, z - 0.05 * s),
                      (x + sg * 0.34 * s, y + 0.18 * s, z + 0.05 * s), (x + sg * 0.34 * s, y - 0.14 * s, z + 0.05 * s)])
        g.taper(kind, (x, y, z), (x + sg * 0.18 * s, y - 0.36 * s, z + 0.02), 0.12 * s, 0.05 * s, 0.10 * s, 0.04 * s)
    g.b(kind, x - 0.09 * s, x + 0.09 * s, y - 0.09 * s, y + 0.09 * s, z - 0.08 * s, z + 0.08 * s)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        stripes_col(g, LX, 0.0, 0.58, 1.10, 1.86, 5, RED, FUR)
        g.neon(R.at(1), 'S', LX + 0.62, -0.30, 0.30, 1.46, 1.49, t=0.03)

    def foot(g, R):                                                                # green elf shoe with curly toe + bell
        g.b(D, LX - 0.64, LX + 0.64, 0.0, 0.14, -0.86, 0.96)
        g.b(GRN, LX - 0.58, LX + 0.58, 0.14, 0.72, -0.80, 0.86)
        furband(g, LX - 0.60, LX + 0.60, 0.62, 0.80, -0.82, 0.80, n=4)
        pts = [(LX, 0.34, 0.80), (LX, 0.34, 1.22), (LX, 0.50, 1.52), (LX, 0.78, 1.58), (LX, 0.92, 1.40)]
        horn(g, GRN, pts, 0.32, 0.07, n=8)
        bell(g, (LX, 0.92, 1.30), 0.15, glow=R.at(1))
        g.b(GOLD, LX - 0.12, LX + 0.12, 0.30, 0.50, 0.84, 0.90)
        g.neon(R.at(1), 'S', LX + 0.58, -0.60, 0.60, 0.40, 0.43, t=0.03)

    def knee(g, R):
        holly(g, (LX, 1.98, 0.48), 0.9, glow=R.at(2))

    def thigh(g, R):
        furband(g, LX - 0.62, LX + 0.62, 2.12, 2.26, -0.56, 0.56, n=5)
    leg(g, R, thigh=RED, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=RED, skip=('abs',))
    g.b(D, -0.86, 0.86, 3.30, 3.62, -0.60, 0.52)                                   # black belt + gold buckle
    g.b(GOLD, -0.26, 0.26, 3.26, 3.66, 0.52, 0.60)
    g.b(D, -0.14, 0.14, 3.36, 3.56, 0.60, 0.63)
    furband(g, -0.84, 0.84, 3.66, 3.84, -0.58, 0.48, n=6)                          # coat hem fur
    furband(g, -1.00, 1.00, 5.66, 5.88, -0.70, 0.66, n=7)                          # fur collar
    for x in (-1.06, 1.06):                                                        # bells hanging from the collar
        bell(g, (x, 5.40, 0.86), 0.16, glow=R.at(1))
    for x in (-0.72, -0.24, 0.24, 0.72):                                           # gold coat buttons (below the belt)
        pass
    holly(g, (-1.06, 4.98, 0.86), 0.8)
    g.neon(R.at(1), 'F', 0.66, -0.84, 0.84, 3.62, 3.65, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(FUR, -0.62, 0.62, 6.10, 6.36, -0.56, 0.52)                                 # white beard-chin
    g.b(RED, -0.68, 0.68, 6.30, 7.08, -0.62, 0.56)
    g.b(D, -0.56, 0.56, 6.54, 6.88, 0.56, 0.62)                                    # visor
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.14, sx * 0.44)), 6.62, 6.80, 0.62, 0.66)
        g.b(FUR, *sorted((sx * 0.38, sx * 0.56)), 6.38, 6.50, 0.56, 0.62)          # rosy cheeks area -> fur moustache
    g.b(FUR, -0.30, 0.30, 6.40, 6.50, 0.56, 0.64)
    furband(g, -0.74, 0.74, 7.02, 7.26, -0.68, 0.62, n=6)                           # hat brim
    # santa hat: cone flopping back and to the side, pompom + bell
    pts = [(0.0, 7.20, -0.04), (0.0, 7.62, -0.10), (0.10, 7.92, -0.30), (0.26, 7.98, -0.62), (0.40, 7.80, -0.86)]
    horn(g, RED, pts, 0.66, 0.16, n=8)
    ball(g, FUR, (0.44, 7.70, -0.94), 0.20, n=8)
    if R.at(1):
        bell(g, (0.10, 7.70, 0.34), 0.13, glow=True)
    for sx in (-1, 1):                                                             # elf ears
        g.hull(FUR if False else RED, [(sx * 0.68, 6.56, -0.10), (sx * 0.68, 6.86, -0.10), (sx * 0.68, 6.56, 0.20),
                                       (sx * 1.02, 7.06, -0.18), (sx * 0.74, 6.86, 0.12)])


def arms(p, g, R):
    def fore(g, R):                                                                # candy-cane gauntlet
        stripes_col(g, 2.09, 0.0, 0.62, 2.84, 3.80, 5, FUR, RED)
        furband(g, 1.42, 2.76, 3.78, 3.96, -0.64, 0.62, n=4)
        bell(g, (2.84, 3.40, 0.0), 0.18, glow=R.at(1))
        g.neon(R.at(1), 'F', 0.66, 1.70, 2.48, 3.30, 3.33, t=0.03)

    def upper(g, R):
        g.b(GRN, 1.58, 2.38, 4.70, 4.90, -0.44, 0.44)

    def fist(g, R):                                                                # green mitten
        block_fist(g, R, shell=GRN, knuckle=GRN, palm=GRN)
        g.b(FUR, 1.40, 2.76, 2.58, 2.72, -0.62, 0.62)
    arm(g, R, upper=RED, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=1, skip=('front',))
    furband(g, 1.18, 2.88, 5.60, 5.78, -0.80, 0.78, n=6)
    bell(g, (2.04, 6.96, 0.0), 0.54, glow=R.at(1))                                 # big gold jingle bell
    bow(g, (2.04, 6.50, 0.56), 0.95, kind=GRN)
    holly(g, (2.04, 6.40, -0.70), 0.7)


def reactor(p, g, R):
    base.reactor(g, R, shell=GRN)
    # wrapped present
    g.b(RED, -0.80, 0.80, 3.70, 5.30, -1.86, -1.30)
    g.b(GOLD, -0.12, 0.12, 3.68, 5.32, -1.92, -1.28)
    g.b(GOLD, -0.82, 0.82, 4.40, 4.60, -1.92, -1.28)
    g.b(GOLD, -0.12, 0.12, 5.30, 5.36, -1.88, -1.30)
    bow(g, (0.0, 5.62, -1.58), 1.1)
    g.neon(R.at(1), 'K', -1.93, -0.06, 0.06, 3.80, 5.20, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(GRN, 0.90, 1.30, 5.30, 6.20, -1.82, -1.58)
    def leaf(a, b, w, z, kind=GRN):
        a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = b3 - a3; L = d.length; d.normalize(); nn = Vector((-d.y, d.x, 0))
        poly = []
        for k in range(9):
            u = k / 8.0; wv = math.sin(math.pi * u) ** 0.7 * w
            poly += [a3 + d * L * u + nn * wv, a3 + d * L * u - nn * wv]
        g.hull(kind, [(p_.x, p_.y, z + s) for p_ in poly for s in (-0.04, 0.04)])
        for k in (2, 4, 6):                                                        # spiky holly points
            u = k / 8.0
            for sg in (-1, 1):
                base_ = a3 + d * L * u + nn * sg * math.sin(math.pi * u) ** 0.7 * w
                g.spike(kind, tuple(base_ - nn * sg * 0.10), tuple(base_ + nn * sg * 0.24 + d * 0.10), 0.22, 0.07, up=(0, 0, 1))
        g.st(D, tuple(a3 + Vector((0, 0, 0.045))), tuple(a3 + d * L * 0.92 + Vector((0, 0, 0.045))), 0.05, 0.02)
    leaf((1.10, 5.90), (3.20, 7.60), 0.46, -1.74)
    leaf((1.10, 5.60), (3.30, 4.80), 0.40, -1.82)
    for (x, y, gl) in ((1.20, 6.10, True), (1.42, 6.00, False), (1.28, 5.82, False)):
        ball(g, G if (gl and R.at(1)) else RED, (x, y, -1.62), 0.14, n=8)


def core(p, g, R):
    import corebase
    def heart(g, R):
        bell(g, (0.0, -0.04, 0.0), 0.56, glow=True)
    corebase.cell(g, R, body=RED, heart=heart, skip=('handle', 'terminals'))
    # santa hat topper
    furband(g, -0.62, 0.62, 0.92, 1.10, -0.52, 0.50, n=5)
    horn(g, RED, [(0.0, 1.06, 0.0), (0.0, 1.36, -0.04), (0.16, 1.58, -0.12), (0.40, 1.60, -0.20)], 0.52, 0.12, n=8)
    ball(g, FUR, (0.48, 1.52, -0.22), 0.16, n=8)
