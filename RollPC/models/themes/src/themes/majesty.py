# MAJESTY — Overflow components (rank 9, tier 1), Overflow core (Crystal pedestal holding a crowned ruby)
# Read: robot KING — royal purple velvet, gold trims, white ermine fur with black tail spots, rubies.
# Head = crowned helm (gold points + pearls + cross); pads = ermine-trimmed epaulettes with gold fringe;
# legs = puffed breeches + pointed royal shoes; forearms = gold vambraces with ermine cuffs, white gloves with signet;
# back = long red royal cape with ermine hem and a crest; wings = gold heraldic eagle wings.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring
from w4ilib import cyl, ringc, ball, horn, _frame, rbox, brilliant

THEME = {
    'name': 'majesty', 'core': 'crystal',
    'colors': {'Body': (0.42, 0.16, 0.64), 'Body2': (1.00, 0.76, 0.18), 'Body3': (0.97, 0.96, 0.92),
               'Body4': (0.80, 0.07, 0.18), 'Dark': (0.10, 0.06, 0.12), 'Ring1': (1.00, 0.76, 0.18), 'Ring2': (0.80, 0.07, 0.18)},
}
VEL, GOLD, ERM, RUBY = 'Body', 'Body2', 'Body3', 'Body4'


def ermine_band(g, x0, x1, y0, y1, z0, z1, n=4, sym=False):
    rbox(g, ERM, x0, x1, y0, y1, z0, z1, c=min(0.08, (y1 - y0) / 3), sym=sym)
    for i in range(n):                                                               # black tail spots on the front
        x = x0 + (x1 - x0) * (i + 0.5) / n
        g.b(D, x - 0.04, x + 0.04, (y0 + y1) / 2 - 0.07, (y0 + y1) / 2 + 0.05, z1 - 0.01, z1 + 0.03, sym=sym, flat=True)
        g.b(D, x - 0.015, x + 0.015, (y0 + y1) / 2 - 0.11, (y0 + y1) / 2 - 0.07, z1 - 0.01, z1 + 0.03, sym=sym, flat=True)


def gem(g, c, r, axis='z', kind=RUBY):
    brilliant(g, kind, kind, c, r, h_c=0.30, h_p=0.45, n=6, axis=axis)


def crown(g, R, c, r, h=0.30, pts=5, tip=0.55, cap=True, cross=True):
    """gold crown around Y at base centre c: band, points with pearls, ruby gems, velvet cap, cross"""
    x, y, z = c
    ringc(g, GOLD, (x, y + h / 2, z), r * 0.86, r, h, axis='y', n=10)
    ringc(g, GOLD, (x, y + 0.03, z), r * 0.84, r * 1.06, 0.07, axis='y', n=10)
    for k in range(pts):
        a = math.pi / 2 + 2 * math.pi * k / pts
        px, pz = x + r * 0.93 * math.cos(a), z + r * 0.93 * math.sin(a)
        g.taper(GOLD, (px, y + h - 0.02, pz), (px * 1.0, y + h + tip, pz), 0.24 * r / 0.7, 0.06, 0.04, 0.04, up=(math.cos(a), 0, math.sin(a)))
        ball(g, ERM, (px, y + h + tip + 0.03, pz), 0.055, n=6)                      # pearls
        gem(g, (x + r * 1.0 * math.cos(a + math.pi / pts), y + h * 0.5, z + r * 1.0 * math.sin(a + math.pi / pts)), 0.07,
            axis='x' if False else 'z') if False else None
    for k in range(pts):                                                             # gems on the band
        a = math.pi / 2 + 2 * math.pi * k / pts + math.pi / pts
        cc = (x + r * 1.01 * math.cos(a), y + h * 0.52, z + r * 1.01 * math.sin(a))
        ball(g, RUBY if k % 2 == 0 else G if R.at(1) else RUBY, cc, 0.06, n=6)
    gfront = (x, y + h * 0.52, z + r * 1.02)
    gem(g, gfront, 0.10, axis='z')
    if cap:
        ball(g, VEL, (x, y + h, z), (r * 0.80, tip * 0.75, r * 0.80), n=8)
    if cross:
        yt = y + h + tip * 0.75
        g.b(GOLD, x - 0.04, x + 0.04, yt - 0.02, yt + 0.30, z - 0.04, z + 0.04)
        g.b(GOLD, x - 0.12, x + 0.12, yt + 0.14, yt + 0.21, z - 0.04, z + 0.04)
        ball(g, GOLD, (x, yt, z), 0.08, n=6)


def feather(g, kind, root, tip, w, z, t=0.05):
    a = Vector((root[0], root[1], z)); b = Vector((tip[0], tip[1], z)); d = (b - a); L = d.length; d.normalize()
    nn = Vector((-d.y, d.x, 0))
    poly = [a + nn * w * 0.35, a - nn * w * 0.35, a + d * L * 0.55 + nn * w * 0.5, a + d * L * 0.55 - nn * w * 0.5, b]
    g.hull(kind, [(p.x, p.y, z + s) for p in poly for s in (-t / 2, t / 2)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, VEL, LX, 0.0, 0.58, 1.10, 1.86)
        g.b(GOLD, LX - 0.62, LX + 0.62, 1.74, 1.84, -0.62, 0.62)                    # gold garter
        g.b(GOLD, LX - 0.60, LX + 0.60, 1.14, 1.22, -0.60, 0.60)
        g.b(GOLD, LX - 0.08, LX + 0.08, 1.22, 1.74, 0.56, 0.64)                     # gold seam
        gem(g, (LX, 1.48, 0.64), 0.10, axis='z')
        g.neon(R.at(1), 'S', LX + 0.60, -0.30, 0.30, 1.46, 1.50, t=0.03)

    def foot(g, R):                                                                  # pointed royal shoe (poulaine)
        g.b(D, LX - 0.58, LX + 0.58, 0.0, 0.14, -0.86, 0.90)
        rbox(g, VEL, LX - 0.54, LX + 0.54, 0.14, 0.74, -0.82, 0.86, c=0.12)
        g.taper(VEL, (LX, 0.36, 0.80), (LX, 0.40, 1.42), 0.86, 0.46, 0.28, 0.22, up=(0, 1, 0))
        g.spike(VEL, (LX, 0.40, 1.36), (LX, 0.66, 1.74), 0.26, 0.22, up=(1, 0, 0))   # curled-up toe
        ball(g, GOLD, (LX, 0.67, 1.74), 0.07, n=6)
        g.b(GOLD, LX - 0.30, LX + 0.30, 0.46, 0.66, 0.86, 0.94)                     # buckle
        g.b(D, LX - 0.16, LX + 0.16, 0.52, 0.60, 0.94, 0.96, flat=True)
        ermine_band(g, LX - 0.58, LX + 0.58, 0.66, 0.80, -0.62, 0.62, n=3)          # fur cuff

    def knee(g, R):                                                                  # gold fleur kneecap
        g.b(GOLD, LX - 0.30, LX + 0.30, 1.84, 2.18, 0.46, 0.60)
        g.spike(GOLD, (LX, 2.10, 0.56), (LX, 2.42, 0.62), 0.16, 0.08, up=(1, 0, 0))
        for sx in (-1, 1):
            g.spike(GOLD, (LX + sx * 0.14, 2.06, 0.56), (LX + sx * 0.32, 2.30, 0.60), 0.12, 0.06, up=(0, 0, 1))
        gem(g, (LX, 2.00, 0.60), 0.08, axis='z')

    def thigh(g, R):                                                                 # puffed, slashed breeches
        rbox(g, VEL, LX - 0.66, LX + 0.66, 2.14, 2.76, -0.62, 0.62, c=0.16)
        for k in (-1, 0, 1):
            g.b(GOLD, LX + k * 0.30 - 0.05, LX + k * 0.30 + 0.05, 2.20, 2.70, 0.58, 0.66)
    leg(g, R, thigh=VEL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=VEL, chest=VEL, belly=GOLD, skip=('pecs',))
    for sx in (-1, 1):                                                               # gold brocade chest plates
        g.b(GOLD, *sorted((sx * 0.76, sx * 1.44)), 4.66, 5.62, 0.62, 0.72)
        g.b(VEL, *sorted((sx * 0.86, sx * 1.34)), 4.76, 5.52, 0.72, 0.76)
        gem(g, (sx * 1.10, 5.14, 0.78), 0.13, axis='z')
    # ermine mantle collar over the shoulders
    ermine_band(g, -1.46, 1.46, 5.56, 5.90, -0.90, 0.84, n=8)
    # gold chain + medallion
    for sx in (-1, 1):
        g.cable([(sx * 0.90, 5.56, 0.86), (sx * 0.55, 5.40, 0.82), (sx * 0.16, 5.34, 0.80)], sz=0.08, kinds=(GOLD,))
    disc(g, GOLD, (0.0, 5.40, 0.84), 0.13, 0.06, axis='z', n=8)
    ball(g, RUBY, (0.0, 5.40, 0.88), 0.06, n=6)
    # royal belt with crown buckle
    g.b(GOLD, -1.04, 1.04, 3.04, 3.30, -0.66, 0.66)
    g.b(RUBY, -0.24, 0.24, 3.00, 3.34, 0.66, 0.74)
    for k in (-1, 0, 1):
        g.spike(GOLD, (k * 0.14, 3.30, 0.72), (k * 0.14, 3.48 + (0.06 if k == 0 else 0), 0.72), 0.10, 0.04)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, VEL, -0.64, 0.64, 6.12, 7.16, -0.60, 0.56, c=0.12)
    g.b(GOLD, -0.66, 0.66, 6.12, 6.26, -0.62, 0.60)                                 # gold chin guard
    g.b(D, -0.50, 0.50, 6.60, 6.92, 0.56, 0.62)                                     # visor
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.12, sx * 0.40)), 6.70, 6.84, 0.62, 0.66)
    g.b(GOLD, -0.06, 0.06, 6.30, 7.04, 0.56, 0.66)                                  # nose guard
    for sx in (-1, 1):                                                              # gold moustache
        g.taper(GOLD, (sx * 0.06, 6.48, 0.62), (sx * 0.42, 6.38, 0.62), 0.12, 0.06, 0.04, 0.04, up=(0, 0, 1))
        g.b(GOLD, *sorted((sx * 0.64, sx * 0.72)), 6.40, 6.90, -0.30, 0.30)        # cheek plates
    crown(g, R, (0.0, 7.10, -0.02), 0.70, h=0.30, pts=5, tip=R.pick(0.50, 0.55, 0.60, 0.62))


def arms(p, g, R):
    def fore(g, R):
        octcol(g, GOLD, 2.09, 0.0, 0.64, 2.90, 3.96)                                # gold vambrace
        g.b(VEL, 1.50, 2.68, 3.10, 3.78, 0.56, 0.66)
        gem(g, (2.09, 3.44, 0.68), 0.13, axis='z')
        g.b(VEL, 2.70, 2.78, 3.06, 3.82, -0.40, 0.40)
        ball(g, RUBY, (2.80, 3.44, 0.0), 0.08, n=6)
        g.neon(R.at(1), 'S', 2.78, -0.30, 0.30, 3.10, 3.14, t=0.03)
        ermine_band(g, 1.40, 2.78, 2.78, 2.98, -0.66, 0.66, n=4)                    # fur cuff

    def upper(g, R):                                                                 # puffed slashed sleeve
        rbox(g, VEL, 1.52, 2.44, 4.30, 5.06, -0.50, 0.50, c=0.16)
        for k in (-1, 0, 1):
            g.b(GOLD, 1.98 + k * 0.26 - 0.04, 1.98 + k * 0.26 + 0.04, 4.36, 5.00, 0.46, 0.52)
            g.b(RUBY, 2.42, 2.48, 4.40, 4.96, k * 0.24 - 0.04, k * 0.24 + 0.04)

    def fist(g, R):                                                                  # white glove + signet ring
        block_fist(g, R, shell=ERM, knuckle=GOLD, palm=ERM)
        g.b(GOLD, 1.75, 2.07, 2.02, 2.12, -0.12, 0.66)
        g.b(RUBY, 1.84, 1.98, 2.04, 2.12, 0.66, 0.70)
    arm(g, R, upper=VEL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=VEL, layers=1, skip=('front', 'crest', 'side'))
    rbox(g, VEL, 1.26, 2.86, 6.30, 6.70, -0.72, 0.72, c=0.16)                      # domed epaulette
    ermine_band(g, 1.18, 2.94, 6.20, 6.40, -0.80, 0.80, n=4)
    disc(g, GOLD, (2.04, 6.74, 0.0), 0.44, 0.10, axis='y', n=10)                    # gold boss
    gem(g, (2.04, 6.78, 0.0), 0.16, axis='y')
    g.neon(R.at(1), 'F', 0.80, 1.30, 2.80, 6.44, 6.48, t=0.03)
    # gold bullion fringe hanging on the outer edge + front
    for i in range(7):
        z = -0.66 + i * 0.22
        g.b(GOLD, 2.86, 2.96, 5.30 - (i % 2) * 0.08, 6.22, z - 0.05, z + 0.05)
        ball(g, GOLD, (2.91, 5.28 - (i % 2) * 0.08, z), 0.06, n=6)
    g.b(GOLD, 1.24, 2.84, 6.06, 6.14, 0.76, 0.84)
    for i in range(6):
        x = 1.36 + i * 0.26
        g.b(GOLD, x - 0.04, x + 0.04, 5.80, 6.06, 0.78, 0.84)


def reactor(p, g, R):
    base.reactor(g, R, shell=VEL)
    # royal cape: pleated, hanging from the collar, flaring out at the hem
    folds = 6
    for i in range(folds):
        t0 = i / folds; t1 = (i + 1) / folds
        xa0, xa1 = -0.78 + 1.56 * t0, -0.78 + 1.56 * t1
        xb0, xb1 = -0.98 + 1.96 * t0, -0.98 + 1.96 * t1
        zo = -0.10 if i % 2 else 0.0
        g.hull(RUBY, [(xa0, 6.60, -1.06), (xa1, 6.60, -1.06), (xa0, 6.60, -1.16), (xa1, 6.60, -1.16),
                      (xb0, 3.80, -1.62 + zo), (xb1, 3.80, -1.62 + zo), (xb0, 3.80, -1.74 + zo), (xb1, 3.80, -1.74 + zo)])
    ermine_band(g, -1.00, 1.00, 3.56, 3.84, -1.88, -1.56, n=0)
    for i in range(6):
        x = -0.84 + i * 0.336
        g.b(D, x - 0.04, x + 0.04, 3.62, 3.76, -1.90, -1.86, flat=True)
    # gold clasp bar at the top + crest on the back
    g.b(GOLD, -0.86, 0.86, 6.50, 6.70, -1.22, -1.00)
    for sx in (-1, 1):
        disc(g, GOLD, (sx * 0.70, 6.60, -1.24), 0.14, 0.08, axis='z', n=8)
    # crest: gold shield with a crown
    g.hull(GOLD, [(x, y, z) for (x, y) in ((-0.40, 5.50), (0.40, 5.50), (0.40, 4.90), (0.0, 4.50), (-0.40, 4.90)) for z in (-1.60, -1.70)])
    g.hull(VEL, [(x, y, z) for (x, y) in ((-0.30, 5.42), (0.30, 5.42), (0.30, 4.94), (0.0, 4.62), (-0.30, 4.94)) for z in (-1.70, -1.73)])
    for k in (-1, 0, 1):
        g.spike(GOLD, (k * 0.14, 5.06, -1.73), (k * 0.14, 5.28 + (0.04 if k == 0 else 0), -1.73), 0.10, 0.03)
    g.b(GOLD, -0.20, 0.20, 4.98, 5.08, -1.76, -1.72)
    g.neon(R.at(1), 'K', -1.74, -0.20, 0.20, 4.80, 4.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    root = (1.10, 5.80)
    z = -1.72
    rbox(g, GOLD, 0.92, 1.40, 5.40, 6.30, -1.84, -1.58, c=0.08)
    tips = [(1.80, 7.80), (2.50, 7.65), (3.10, 7.20), (3.50, 6.50), (3.45, 5.70), (3.10, 5.00)]
    if not R.at(1): tips = tips[:5]
    for i, tp in enumerate(tips):                                                   # gold primaries
        feather(g, GOLD, root, tp, 0.80, z - 0.02 * (i % 2))
    for i, tp in enumerate(tips[:-1]):                                              # purple coverts
        m = (root[0] + (tp[0] - root[0]) * 0.55, root[1] + (tp[1] - root[1]) * 0.55)
        feather(g, VEL, root, m, 0.70, z + 0.06)
    ball(g, RUBY, (1.16, 5.86, -1.86), 0.12, n=8)
    if R.at(1):
        for tp in tips[1::2]:
            ball(g, G, (root[0] + (tp[0] - root[0]) * 0.6, root[1] + (tp[1] - root[1]) * 0.6, z + 0.10), 0.05, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):
        brilliant(g, RUBY, RUBY, (0.0, -0.20, 0.0), 0.46, h_c=0.35, h_p=0.70, n=8, axis='y')
        ball(g, G, (0.0, -0.36, 0.0), 0.16, n=6)
        crown(g, R, (0.0, 0.06, 0.0), 0.36, h=0.16, pts=5, tip=0.26, cap=False, cross=False)
    corebase.crystal(g, R, body=VEL, heart=heart)
    g.ring('Ring1', 1.18, 0.08, 0.08, n=12)
    for k in range(6):
        a = k * math.pi / 3
        ball(g, 'Ring2', (1.18 * math.cos(a), 1.18 * math.sin(a), 0.0), 0.08, n=6)
