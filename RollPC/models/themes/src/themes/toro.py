# TORO — Supercharged components (rank 5, tier 0), Rare core (Power Cell holding a bull head with big horns)
# Read: SPANISH FIGHTING BULL — dark brown hide, ivory horns, gold nose ring, matador red cape with gold trim.
# Head = bull head: wide skull, curved ivory horns, long muzzle with flared nostrils and a gold nose ring;
# pads = humped shoulder muscle with a short horn and gold banderilla band; legs = cloven hooves with gold
# fetlock rings; forearms = shaggy bracers with gold cuffs, hoof knuckles; back = rolled red cape on a gold bar;
# wings = two red matador capes (muleta) on gold rods. T0 = clean shapes, gold accents only.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax
from w5qlib import cyl, ringc, ball, horn, bezier, rbox, fringe

THEME = {
    'name': 'toro', 'core': 'cell',
    'colors': {'Body': (0.34, 0.19, 0.12), 'Body2': (0.82, 0.10, 0.12), 'Body3': (0.95, 0.90, 0.76),
               'Body4': (0.92, 0.70, 0.22), 'Dark': (0.10, 0.08, 0.07), 'Ring1': (0.92, 0.70, 0.22), 'Ring2': (0.82, 0.10, 0.12)},
}
HIDE, RED, IVORY, GOLD = 'Body', 'Body2', 'Body3', 'Body4'


def bullhorn(g, base_p, side, s=1.0, kind=IVORY):
    """curved bull horn: out to the side, then up and forward"""
    x, y, z = base_p
    pts = [(x, y, z), (x + side * 0.42 * s, y + 0.06 * s, z + 0.02 * s), (x + side * 0.74 * s, y + 0.28 * s, z + 0.10 * s),
           (x + side * 0.86 * s, y + 0.62 * s, z + 0.22 * s), (x + side * 0.80 * s, y + 0.86 * s, z + 0.34 * s)]
    horn(g, kind, pts, 0.17 * s, 0.03, n=8)
    ringc(g, D, pts[0], 0.15 * s, 0.20 * s, 0.10 * s, axis='x', n=8)


def hoof(g, cx, z0, z1, y0, y1, w):
    """cloven hoof: two toes split by a dark gap"""
    for sx in (-1, 1):
        xa, xb = sorted((cx + sx * 0.04, cx + sx * w))
        rbox(g, D, xa, xb, y0, y1, z0, z1, c=0.08)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        ball(g, HIDE, (LX + 0.04, 2.44, -0.04), (0.68, 0.40, 0.62), n=8)          # muscular haunch

    def shin(g, R):                                                               # shaggy shin, tuft of fur
        octcone(g, HIDE, LX, 0.0, 0.44, 0.56, 1.10, 1.86)
        for k, z in enumerate((-0.30, 0.0, 0.30)):
            g.spike(HIDE, (LX + 0.10 * (k - 1), 1.26, z + 0.44), (LX + 0.12 * (k - 1), 1.06, z + 0.60), 0.20, 0.10, up=(1, 0, 0))
        g.b(RED, LX - 0.50, LX + 0.50, 1.62, 1.72, -0.52, 0.52)                  # red garter band
        g.b(GOLD, LX - 0.30, LX + 0.30, 1.58, 1.76, 0.52, 0.58)

    def foot(g, R):                                                               # cloven hoof + gold fetlock ring
        cyl(g, HIDE, (LX, 0.66, 0.06), 0.46, 0.26, axis='y', n=10)
        ringc(g, GOLD, (LX, 0.70, 0.06), 0.44, 0.52, 0.12, axis='y', n=10)
        hoof(g, LX, -0.56, 0.92, 0.0, 0.56, 0.56)
        g.b(D, LX - 0.40, LX + 0.40, 0.0, 0.10, -0.80, -0.40)                     # dew claw heel
        g.neon(R.at(1), 'F', 0.92, LX - 0.30, LX + 0.30, 0.20, 0.24, t=0.03)

    def knee(g, R):
        ball(g, HIDE, (LX, 2.00, 0.46), (0.30, 0.22, 0.16), n=6)
    leg(g, R, thigh=HIDE, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=HIDE, chest=HIDE, belly=IVORY, skip=('pecs',))
    for sx in (-1, 1):                                                            # big rounded bull pecs
        ball(g, HIDE, (sx * 1.06, 5.14, 0.74), (0.42, 0.48, 0.18), n=8)
    # matador bolero jacket edge: gold trim lines down the chest + epaulette knots
    for sx in (-1, 1):
        g.st(GOLD, (sx * 0.74, 5.70, 0.80), (sx * 0.96, 4.10, 0.70), 0.08, 0.04)
        for y in (5.40, 4.90, 4.40):
            ball(g, GOLD, (sx * (0.82 + (5.7 - y) * 0.13), y, 0.84), 0.06, n=6)
    g.b(RED, -1.06, 1.06, 3.08, 3.28, -0.66, 0.66)                                # red sash belt
    g.b(GOLD, -0.18, 0.18, 3.02, 3.34, 0.64, 0.72)
    if R.at(1):
        g.neon(True, 'F', 0.72, -0.10, 0.10, 3.12, 3.24, t=0.02)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, HIDE, -0.62, 0.62, 6.30, 7.30, -0.62, 0.36, c=0.14)                  # skull
    g.b(HIDE, -0.50, 0.50, 6.12, 6.40, -0.50, 0.30)
    rbox(g, HIDE, -0.44, 0.44, 6.18, 6.92, 0.30, 1.04, c=0.12)                   # long muzzle
    rbox(g, IVORY, -0.42, 0.42, 6.16, 6.66, 0.84, 1.14, c=0.10)                  # pale nose pad
    for sx in (-1, 1):                                                            # flared nostrils
        g.b(D, sx * 0.20 - 0.08, sx * 0.20 + 0.08, 6.42, 6.56, 1.12, 1.16)
    ringc(g, GOLD, (0.0, 6.28, 1.14), 0.12, 0.20, 0.05, axis='x', n=10)          # gold nose ring
    g.b(HIDE, -0.64, 0.64, 7.10, 7.36, -0.30, 0.20)                              # forehead curl / brow
    for k in range(4):
        x = -0.36 + k * 0.24
        ball(g, HIDE, (x, 7.36, 0.06), 0.11, n=6)
    for sx in (-1, 1):                                                            # angry eyes + brow
        g.b(D, sx * 0.40 - 0.16, sx * 0.40 + 0.16, 6.90, 7.10, 0.30, 0.40)
        g.b('Eyes', sx * 0.40 - 0.10, sx * 0.40 + 0.08, 6.94, 7.04, 0.38, 0.42, flat=True)
        g.ob(HIDE, (sx * 0.40, 7.14, 0.38), (0.20, 0.04, 0.06), rot=(0, 0, -sx * 0.30))
        g.taper(HIDE, (sx * 0.62, 6.98, -0.20), (sx * 0.96, 6.86, -0.30), 0.30, 0.14, 0.16, 0.06, up=(0, 0, 1))  # ears
        g.b(RED, sx * 0.90 - 0.06, sx * 0.90 + 0.06, 6.82, 6.92, -0.34, -0.24)                                  # ear tag
        bullhorn(g, (sx * 0.58, 7.20, -0.04), sx, s=1.0)
    g.neon(R.at(1), 'F', 1.14, -0.22, 0.22, 6.70, 6.73, t=0.02)


def arms(p, g, R):
    def upper(g, R):
        ball(g, HIDE, (2.00, 4.70, 0.0), (0.46, 0.40, 0.46), n=8)                 # bulging bicep

    def fore(g, R):                                                               # shaggy bracer + gold cuff
        octcone(g, HIDE, 2.09, 0.0, 0.56, 0.62, 2.84, 3.96)
        ringc(g, GOLD, (2.09, 3.04, 0.0), 0.58, 0.68, 0.16, axis='y', n=8)
        ringc(g, RED, (2.09, 3.70, 0.0), 0.60, 0.68, 0.12, axis='y', n=8)
        for y in (3.30, 3.52):                                                    # fur tufts on the outer side
            g.spike(HIDE, (2.62, y, 0.0), (2.86, y - 0.16, 0.0), 0.22, 0.30, up=(0, 0, 1))
        g.neon(R.at(2), 'F', 0.66, 2.00, 2.18, 3.20, 3.60, t=0.03)

    def fist(g, R):                                                               # hoof knuckles
        rbox(g, HIDE, 1.52, 2.66, 2.20, 2.72, -0.52, 0.52, c=0.10)
        for z in (-0.26, 0.26):
            rbox(g, D, 1.58, 2.60, 1.86, 2.26, z - 0.22, z + 0.22, c=0.08)
        g.b(GOLD, 1.56, 2.62, 2.20, 2.28, -0.50, 0.50)
    arm(g, R, upper=HIDE, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=HIDE, layers=1, skip=('front', 'side', 'crest'))
    ball(g, HIDE, (2.02, 6.36, -0.06), (0.86, 0.46, 0.80), n=10)                  # humped muscle
    g.b(RED, 1.30, 2.80, 6.06, 6.20, -0.80, 0.80)                                 # red band with gold edge
    g.b(GOLD, 1.28, 2.82, 6.02, 6.06, -0.82, 0.82)
    for z in (-0.40, 0.0, 0.40):                                                  # gold studs on the band
        ball(g, GOLD, (2.86, 6.13, z), 0.06, n=6)
    horn(g, IVORY, [(2.30, 6.70, 0.10), (2.70, 6.84, 0.16), (2.96, 7.12, 0.24)], 0.14, 0.03, n=8)
    ringc(g, D, (2.30, 6.70, 0.10), 0.12, 0.17, 0.08, axis='x', n=8)
    # banderilla: short striped dart sticking out of the hump
    g.st(RED, (1.80, 6.70, -0.30), (1.62, 7.30, -0.52), 0.07, 0.07)
    g.st(GOLD, (1.62, 7.30, -0.52), (1.58, 7.42, -0.56), 0.09, 0.09)
    g.neon(R.at(1), 'S', 2.88, -0.30, 0.30, 6.10, 6.14, t=0.02)


def reactor(p, g, R):
    base.reactor(g, R, shell=HIDE)
    # rolled red cape on a gold bar across the back
    cyl(g, GOLD, (0.0, 5.50, -1.56), 0.08, 2.10, axis='x', n=8)
    for sx in (-1, 1):
        ball(g, GOLD, (sx * 1.08, 5.50, -1.56), 0.12, n=6)
    g.hull(RED, [(-0.92, 5.46, -1.48), (0.92, 5.46, -1.48), (-0.92, 5.46, -1.66), (0.92, 5.46, -1.66),
                 (-1.00, 3.70, -1.56), (1.00, 3.70, -1.56), (-1.00, 3.70, -1.72), (1.00, 3.70, -1.72)])
    for i in range(3):                                                            # cape folds
        x = -0.60 + i * 0.60
        g.hull(RED, [(x - 0.14, 5.30, -1.66), (x + 0.14, 5.30, -1.66), (x - 0.18, 3.74, -1.80), (x + 0.18, 3.74, -1.80),
                     (x, 5.30, -1.72), (x, 3.74, -1.88)])
    g.b(GOLD, -1.00, 1.00, 3.62, 3.72, -1.78, -1.52)                              # gold hem
    fringe(g, GOLD, -0.96, 0.96, 3.64, 0.16, -1.66, 9, w=0.06)
    g.neon(R.at(1), 'K', -1.90, -0.40, 0.40, 4.50, 4.54, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.66
    # gold rod (estoque-style) angled out + red muleta cape hanging from it
    g.st(GOLD, (1.04, 5.86, z), (3.12, 7.20, z), 0.10, 0.10)
    ball(g, GOLD, (3.16, 7.24, z), 0.12, n=6)
    g.st(HIDE, (1.00, 5.80, z), (1.50, 6.12, z), 0.18, 0.18)                       # leather grip
    ringc(g, GOLD, (1.50, 6.12, z), 0.10, 0.18, 0.06, axis='z', n=8)
    top = [(1.20, 5.96), (3.00, 7.12)]
    for i in range(4):                                                            # 4 wavy fold panels
        t0, t1 = i / 4, (i + 1) / 4
        a = (top[0][0] + (top[1][0] - top[0][0]) * t0, top[0][1] + (top[1][1] - top[0][1]) * t0)
        b = (top[0][0] + (top[1][0] - top[0][0]) * t1, top[0][1] + (top[1][1] - top[0][1]) * t1)
        dz = 0.06 if i % 2 else -0.06
        bot = 4.80 + 0.30 * t0, 4.80 + 0.30 * t1
        g.hull(RED, [(a[0], a[1] - 0.04, z + s) for s in (-0.03, 0.03)] + [(b[0], b[1] - 0.04, z + s) for s in (-0.03, 0.03)] +
               [(a[0] + 0.10, bot[0], z + dz + s) for s in (-0.03, 0.03)] + [(b[0] + 0.10, bot[1], z + dz + s) for s in (-0.03, 0.03)])
    g.st(GOLD, (1.30, 4.82, z - 0.06), (3.10, 5.10, z - 0.06), 0.06, 0.04)        # gold hem
    g.neon(R.at(1), 'F', z + 0.08, 1.60, 2.80, 5.60, 5.63, t=0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # bull head with big horns
        rbox(g, HIDE, -0.34, 0.34, -0.40, 0.30, -0.30, 0.24, c=0.08)
        rbox(g, IVORY, -0.26, 0.26, -0.54, -0.16, 0.10, 0.40, c=0.06)
        ringc(g, GOLD, (0.0, -0.58, 0.38), 0.06, 0.11, 0.03, axis='x', n=8)
        for sx in (-1, 1):
            g.b('Glow', sx * 0.16 - 0.06, sx * 0.16 + 0.06, 0.02, 0.10, 0.22, 0.26)
            horn(g, IVORY, [(sx * 0.30, 0.20, 0.0), (sx * 0.58, 0.26, 0.04), (sx * 0.70, 0.50, 0.10), (sx * 0.62, 0.70, 0.16)],
                 0.10, 0.02, n=6)
    corebase.cell(g, R, body=HIDE, heart=heart)
