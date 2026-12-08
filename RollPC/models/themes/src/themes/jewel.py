# JEWEL — Bluescreen components (rank 20, tier 3), Bluescreen core (Crystal pedestal holding a brilliant-cut diamond)
# Read: crown-jewel robot — polished gold filigree armour studded with brilliant-cut rubies, sapphires and diamonds.
# Head = gold helm with a jewelled tiara + big diamond; pads = giant sapphires in claw (prong) settings;
# arms = stacked gold bangles + a diamond ring on the fist; back = ruby Faberge egg on a gold stand;
# wings = fan of gold-framed gem blades. Tier 3: biggest silhouette, many gems, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w3glib import cyl, ringc, ball, brilliant, horn

THEME = {
    'name': 'jewel', 'core': 'crystal',
    'colors': {'Body': (1.00, 0.76, 0.18), 'Body2': (0.86, 0.07, 0.22), 'Body3': (0.12, 0.34, 0.96),
               'Body4': (0.84, 0.96, 1.00), 'Dark': (0.15, 0.06, 0.20), 'Ring1': (1.00, 0.76, 0.18), 'Ring2': (0.84, 0.96, 1.00)},
}
GOLD, RUBY, SAPH, DIA = 'Body', 'Body2', 'Body3', 'Body4'


def gem(g, kind, c, r, axis='z', bezel=True, h_p=0.55):
    """brilliant gem in a gold bezel (table faces `axis`)"""
    brilliant(g, kind, kind, c, r, h_c=0.38, h_p=h_p, n=8, axis=axis)
    if bezel:
        ax = {'z': 'z', 'y': 'y', 'x': 'x', '-z': 'z'}[axis]
        ringc(g, GOLD, c, r * 0.98, r * 1.18, r * 0.22, axis=ax, n=8)


def prongs(g, c, r, h, n=6, up=(0, 1, 0)):
    """claw setting: n gold prongs rising around a gem centred c"""
    for k in range(n):
        a = 2 * math.pi * k / n + math.pi / n
        x, z = c[0] + r * math.cos(a), c[2] + r * math.sin(a)
        horn(g, GOLD, [(x, c[1] - h * 0.6, z), (x * 1.0, c[1], z), (c[0] + r * 0.86 * math.cos(a), c[1] + h * 0.55, c[2] + r * 0.86 * math.sin(a))], 0.07, 0.04)


def filigree(g, x0, x1, y, z, n=5, kind=GOLD):
    """scalloped gold filigree band (little arches) on a front face at z"""
    w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w
        g.b(kind, a, a + w, y - 0.03, y + 0.03, z, z + 0.05, flat=True)
        g.b(kind, a + w * 0.15, a + w * 0.85, y + 0.03, y + 0.09, z, z + 0.05, flat=True)
        g.b(kind, a + w * 0.35, a + w * 0.65, y + 0.09, y + 0.14, z, z + 0.05, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, GOLD, LX, 0.0, 0.60, 1.10, 1.86)
        for y in (1.12, 1.76):
            octcol(g, D, LX, 0.0, 0.64, y, y + 0.08)
        gem(g, RUBY, (LX, 1.46, 0.66), 0.24)
        for z in (-0.30, 0.20):
            gem(g, SAPH, (LX + 0.64, 1.46, z), 0.11, axis='x', bezel=False)
        g.neon(R.at(1), 'K', -0.60, LX - 0.30, LX + 0.30, 1.44, 1.48, t=0.03)
        if R.at(3):
            for y in (1.24, 1.68):
                gem(g, DIA, (LX - 0.30, y, 0.62), 0.07, bezel=False); gem(g, DIA, (LX + 0.30, y, 0.62), 0.07, bezel=False)

    def foot(g, R):                                                                # pointed gold sabaton, diamond toe
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.92, 1.10)
        g.b(GOLD, LX - 0.58, LX + 0.58, 0.16, 0.74, -0.84, 0.90)
        g.taper(GOLD, (LX, 0.40, 0.88), (LX, 0.26, 1.66), 1.02, 0.52, 0.30, 0.20)
        filigree(g, LX - 0.56, LX + 0.56, 0.60, 0.90, n=4, kind=D)
        gem(g, DIA, (LX, 0.60, 1.20), 0.18, axis='y', h_p=0.35)
        g.neon(R.at(1), 'S', LX + 0.58, -0.70, 0.70, 0.40, 0.44, t=0.03)

    def knee(g, R):                                                                # gold rosette with a ruby
        disc(g, GOLD, (LX, 2.00, 0.56), 0.34, 0.10, axis='z', n=8)
        for k in range(8):
            a = k * math.pi / 4
            g.ob(GOLD, (LX + 0.36 * math.cos(a), 2.00 + 0.36 * math.sin(a), 0.56), (0.07, 0.07, 0.05), rot=(0, 0, a))
        gem(g, RUBY, (LX, 2.00, 0.62), 0.20, bezel=False)

    def thigh(g, R):
        for y in (2.24, 2.64):
            g.b(D, LX - 0.62, LX + 0.62, y, y + 0.06, -0.56, 0.62)
        for x in (-0.32, 0.0, 0.32):
            gem(g, DIA if x else SAPH, (LX + x, 2.44, 0.62), 0.10, bezel=False)
    leg(g, R, thigh=GOLD, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=GOLD, chest=GOLD, belly=GOLD, skip=('pecs',))
    for sx in (-1, 1):                                                             # big ruby pec jewels
        x = sx * 1.06
        g.b(D, x - 0.36, x + 0.36, 4.82, 5.52, 0.70, 0.78)
        gem(g, RUBY, (x, 5.17, 0.82), 0.30)
        g.neon(R.at(2), 'F', 0.78, x - 0.34, x + 0.34, 4.74, 4.78, t=0.03)
    # jewelled bay frame: diamonds at the corners, gold filigree on top
    for (x, y) in ((-0.66, 5.24), (0.66, 5.24), (-0.66, 4.04), (0.66, 4.04)):
        gem(g, DIA, (x, y, 0.78), 0.10, bezel=False)
    filigree(g, -0.62, 0.62, 5.36, 0.70, n=5)
    # necklace of pearls/diamonds across the collar
    for k in range(9):
        t = k / 8; x = -1.0 + 2.0 * t; y = 5.62 - 0.18 * math.sin(math.pi * t)
        ball(g, DIA if k % 2 else GOLD, (x, y, 0.76), 0.08, n=6)
    # belly: gold scale rows
    for y in (3.34, 3.62):
        for x in (-0.6, -0.2, 0.2, 0.6):
            g.b(GOLD, x - 0.16, x + 0.16, y, y + 0.22, 0.45, 0.56)
            g.b(D, x - 0.16, x + 0.16, y, y + 0.04, 0.56, 0.58, flat=True)
    gem(g, SAPH, (0.0, 2.86, 0.86), 0.14)
    g.neon(R.at(3), 'F', 0.56, -0.70, 0.70, 3.92, 3.95, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    octcol(g, GOLD, 0.0, -0.04, 0.70, 6.12, 7.10, rz=0.62)
    octcol(g, D, 0.0, -0.04, 0.74, 6.12, 6.22, rz=0.66)
    # velvet visor with gem eyes
    g.b(D, -0.56, 0.56, 6.48, 6.86, 0.50, 0.64)
    for sx in (-1, 1):
        g.b('Eyes', sx * 0.32 - 0.16, sx * 0.32 + 0.16, 6.56, 6.76, 0.62, 0.68)
    g.b(GOLD, -0.08, 0.08, 6.30, 6.92, 0.58, 0.70)                                 # nose ridge
    # tiara: band + points with gems + big central diamond
    octcol(g, GOLD, 0.0, -0.04, 0.74, 7.10, 7.28, rz=0.66)
    for k in range(5):
        x = -0.56 + k * 0.28; h = (0.30, 0.44, 0.62, 0.44, 0.30)[k]
        g.taper(GOLD, (x, 7.24, 0.56), (x, 7.24 + h, 0.50), 0.18, 0.10, 0.04, 0.04)
        if k != 2:
            gem(g, SAPH if k % 2 else RUBY, (x, 7.34, 0.66), 0.08, bezel=False)
    gem(g, DIA, (0.0, 7.60, 0.66), 0.30)
    for sx in (-1, 1):                                                             # gold cheek guards with sapphires
        g.b(GOLD, sx * 0.66, sx * 0.84, 6.20, 6.90, -0.30, 0.50)
        gem(g, SAPH, (sx * 0.84, 6.62, 0.16), 0.10, axis='x' if sx > 0 else 'x', bezel=False)
    g.neon(R.at(1), 'F', 0.62, -0.60, 0.60, 7.16, 7.20, t=0.03)
    for sx in (-1, 1):                                                             # earrings: gold stud + ruby drop
        g.b(GOLD, sx * 0.68, sx * 0.80, 6.56, 6.80, -0.12, 0.12)
        g.st(GOLD, (sx * 0.80, 6.56, 0.0), (sx * 0.84, 6.24, 0.0), 0.04, 0.04)
        brilliant(g, RUBY, RUBY, (sx * 0.84, 6.16, 0.0), 0.12, h_c=0.4, h_p=0.9, axis='y')
    if R.at(3):
        for sx in (-1, 1):
            gem(g, DIA, (sx * 0.30, 6.30, 0.64), 0.07, bezel=False)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, D, 2.09, 0.0, 0.58, 2.84, 3.96)
        for i, y in enumerate((2.96, 3.30, 3.64)):                                  # stacked bangles
            octcol(g, GOLD, 2.09, 0.0, 0.66 + 0.02 * (i % 2), y, y + 0.26)
            gem(g, (RUBY, SAPH, DIA)[i], (2.09, y + 0.13, 0.70), 0.10, bezel=False)
            gem(g, (SAPH, DIA, RUBY)[i], (2.76, y + 0.13, 0.0), 0.10, axis='x', bezel=False)
        g.neon(R.at(1), 'F', 0.60, 1.70, 2.48, 3.27, 3.29, t=0.03)
        g.neon(R.at(2), 'F', 0.60, 1.70, 2.48, 3.61, 3.63, t=0.03)

    def upper(g, R):
        octcol(g, GOLD, 1.98, 0.0, 0.46, 4.54, 4.78)
        gem(g, SAPH, (1.98, 4.66, 0.48), 0.12, bezel=False)

    def fist(g, R):
        block_fist(g, R, shell=GOLD, knuckle=GOLD, palm=D)
        # signet ring with a big diamond on the knuckles
        g.b(GOLD, 1.74, 2.12, 2.10, 2.42, 0.64, 0.76)
        gem(g, DIA, (1.93, 2.26, 0.84), 0.20, h_p=0.4)
        if R.at(3):
            gem(g, RUBY, (2.42, 2.26, 0.74), 0.09, bezel=False)
    arm(g, R, upper=GOLD, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=GOLD, layers=2, skip=('front', 'crest'))
    filigree(g, 1.28, 2.78, 5.96, 0.76, n=5, kind=D)
    # giant sapphire in a claw setting on the pad
    octcol(g, D, 2.03, 0.0, 0.62, 6.80, 6.90)
    gem(g, SAPH, (2.03, 7.06, 0.0), 0.50, axis='y', bezel=False, h_p=0.5)
    prongs(g, (2.03, 7.04, 0.0), 0.52, 0.30, n=6)
    if R.at(3):                                                                    # halo of diamonds
        for k in range(8):
            a = k * math.pi / 4
            ball(g, DIA, (2.03 + 0.64 * math.cos(a), 6.86, 0.64 * math.sin(a)), 0.07, n=6)
    gem(g, RUBY, (2.90, 6.04, 0.0), 0.14, axis='x', bezel=False)
    for z in (-0.54, -0.18, 0.18, 0.54):                                           # gold tassel fringe on the outer edge
        g.chain(GOLD, [(2.88, 5.80, z), (2.92, 5.50, z)], 0.04, 0.04)
        ball(g, DIA if R.at(3) else GOLD, (2.92, 5.44, z), 0.06, n=6)


def reactor(p, g, R):
    base.reactor(g, R, shell=GOLD)
    cz = -1.46
    # gold stand
    cyl(g, GOLD, (0.0, 3.72, cz), 0.48, 0.18, 'y', r2=0.34)
    cyl(g, D, (0.0, 3.88, cz), 0.20, 0.16, 'y')
    # Faberge egg: ruby enamel with gold lattice and diamonds
    ball(g, RUBY, (0.0, 4.82, cz), (0.62, 0.92, 0.50), n=10)
    for y, r in ((4.30, 0.52), (4.82, 0.64), (5.36, 0.48)):
        ringc(g, GOLD, (0.0, y, cz), r - 0.04, r + 0.04, 0.08, axis='y', n=10)
    for k in range(4):                                                             # meridians
        a = math.pi / 4 + k * math.pi / 2
        pts = []
        for t in range(7):
            th = -1.25 + 2.5 * t / 6
            pts.append((0.64 * math.cos(th) * math.cos(a), 4.82 + 0.94 * math.sin(th), cz + 0.52 * math.cos(th) * math.sin(a)))
        g.chain(GOLD, pts, 0.04, 0.04)
    for (x, y) in ((0.0, 4.30), (0.0, 5.36), (0.46, 4.82), (-0.46, 4.82)):
        ball(g, DIA, (x, y, cz - 0.50 if abs(x) < 0.1 else cz - 0.34), 0.07, n=6)
    gem(g, DIA, (0.0, 4.82, cz - 0.52), 0.14, axis='-z', bezel=False)
    # little crown on top
    cyl(g, GOLD, (0.0, 5.76, cz), 0.18, 0.10, 'y')
    gem(g, SAPH, (0.0, 5.92, cz), 0.12, axis='y', bezel=False)
    g.neon(R.at(1), 'K', -1.40, -0.60, 0.60, 3.80, 3.84, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(GOLD, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    blades = [((1.10, 5.90), (2.10, 7.80), 0.30, RUBY), ((1.10, 5.80), (3.25, 7.25), 0.36, SAPH),
              ((1.10, 5.60), (3.50, 5.95), 0.34, DIA), ((1.10, 5.40), (3.00, 4.30), 0.30, RUBY)]
    if not R.at(3): blades = blades[1:]
    for (a, b, w, kind) in blades:
        a3 = Vector((a[0], a[1], -1.78)); b3 = Vector((b[0], b[1], -1.78))
        d = (b3 - a3); L = d.length; d.normalize(); n = Vector((-d.y, d.x, 0))
        m = a3 + d * L * 0.62
        rim = [a3, m + n * w, b3, m - n * w]
        g.hull(GOLD, [(p.x, p.y, p.z + s) for p in rim for s in (-0.05, 0.05)])
        inner = [a3 + d * 0.16, m + n * (w - 0.08), b3 - d * 0.18, m - n * (w - 0.08)]
        g.hull(kind, [(p.x, p.y, p.z + s) for p in inner for s in (-0.08, 0.08)] + [(m.x, m.y, m.z - 0.16)])
        g.st(G if R.at(2) else GOLD, (a3.x, a3.y, -1.95), (b3.x - d.x * 0.3, b3.y - d.y * 0.3, -1.95), 0.04, 0.02)
        ball(g, DIA, tuple(b3), 0.08, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):
        brilliant(g, DIA, G, (0.0, 0.10, 0.0), 0.56, h_c=0.36, h_p=0.95, axis='y', n=8)
    corebase.crystal(g, R, body=GOLD, heart=heart)
    g.ring('Ring1', 1.16, 0.08, 0.08, n=12)
    for k in range(6):
        a = k * math.pi / 3
        g.ob('Ring2', (1.16 * math.cos(a), 1.16 * math.sin(a), 0.0), (0.12, 0.12, 0.10), rot=(0, 0, a + math.pi / 4))
