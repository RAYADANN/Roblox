# JACK — Zero-Day components (rank 11, tier 1), Root core (Power cell with a carved jack-o'-lantern face)
# Read: Halloween jack-o'-lantern scarecrow — ribbed pumpkin-orange shell with carved glowing faces, curly green stems
# and vines, burlap/straw and wooden stakes. Head = carved pumpkin with a twisted stem (topper "stem");
# pads = straw bales with a black crow; back = iron lantern with a candle; wings = crossed witch brooms.
# Tier 1: compact silhouette, a little neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone
from w3glib import cyl, ball, horn, bezier, leafplate, curl, ribbed

THEME = {
    'name': 'jack', 'core': 'cell',
    'colors': {'Body': (1.00, 0.50, 0.08), 'Body2': (0.28, 0.52, 0.14), 'Body3': (0.42, 0.25, 0.11),
               'Body4': (1.00, 0.85, 0.42), 'Dark': (0.10, 0.06, 0.05), 'Ring1': (0.28, 0.52, 0.14)},
}
PMK, VIN, WOOD, STRAW = 'Body', 'Body2', 'Body3', 'Body4'


def bulge(t): return 0.80 + 0.20 * math.sin(math.pi * t)


def tri(g, kind, face, pl, cx, cy, w, h, t=0.06, down=False):
    """carved triangle (eye/nose) on a face 'F'"""
    q = [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx, cy + h / 2)] if not down else \
        [(cx - w / 2, cy + h / 2), (cx + w / 2, cy + h / 2), (cx, cy - h / 2)]
    g.hull(kind, [(u, v, pl + s) for (u, v) in q for s in (0, t)])


def grin(g, kind, pl, cx, cy, w, h, teeth=3, t=0.06):
    """jagged carved grin (front face)"""
    g.b(kind, cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 6, pl, pl + t)
    for i in range(teeth):                                                          # teeth notches (pumpkin colour)
        x = cx - w / 2 + (i + 0.5) * w / teeth
        g.hull(PMK, [(x - 0.06, cy + h / 6, pl + t + 0.01), (x + 0.06, cy + h / 6, pl + t + 0.01), (x, cy - h / 6, pl + t + 0.01),
                     (x - 0.06, cy + h / 6, pl + t + 0.03), (x + 0.06, cy + h / 6, pl + t + 0.03)])
    for sx in (-1, 1):                                                              # upturned corners
        g.hull(kind, [(cx + sx * w / 2, cy - h / 2, pl), (cx + sx * w / 2, cy + h / 6, pl), (cx + sx * (w / 2 + 0.14), cy + h / 2, pl),
                      (cx + sx * w / 2, cy - h / 2, pl + t), (cx + sx * w / 2, cy + h / 6, pl + t), (cx + sx * (w / 2 + 0.14), cy + h / 2, pl + t)])


def crow(g, c, s=1.0, face=1):
    x, y, z = c
    g.b(D, x - 0.12 * s, x + 0.12 * s, y, y + 0.26 * s, z - 0.22 * s, z + 0.16 * s)                  # body
    g.b(D, x - 0.10 * s, x + 0.10 * s, y + 0.22 * s, y + 0.40 * s, z + 0.08 * s, z + 0.28 * s)       # head
    g.spike(STRAW, (x, y + 0.31 * s, z + 0.28 * s), (x, y + 0.29 * s, z + 0.46 * s), 0.08 * s, 0.06 * s)
    g.b('Eyes', x - 0.11 * s, x + 0.11 * s, y + 0.31 * s, y + 0.35 * s, z + 0.18 * s, z + 0.22 * s)
    g.hull(D, [(x, y + 0.12 * s, z - 0.20 * s), (x - 0.04, y + 0.06 * s, z - 0.48 * s), (x + 0.04, y + 0.06 * s, z - 0.48 * s), (x, y + 0.18 * s, z - 0.22 * s)])
    for sx in (-1, 1):
        g.hull(D, [(x + sx * 0.12 * s, y + 0.22 * s, z + 0.10 * s), (x + sx * 0.14 * s, y + 0.04 * s, z - 0.30 * s),
                   (x + sx * 0.16 * s, y + 0.24 * s, z - 0.20 * s), (x + sx * 0.10 * s, y + 0.06 * s, z + 0.06 * s)])
        g.b(STRAW, x + sx * 0.05 * s - 0.02, x + sx * 0.05 * s + 0.02, y - 0.06 * s, y, z - 0.02, z + 0.02)


def broom(g, a, b, w=0.46):
    """witch broom: wooden handle a->b, straw bristle bundle fanning at b"""
    a, b = Vector(a), Vector(b); d = (b - a).normalized()
    g.taper(WOOD, tuple(a), tuple(b), 0.10, 0.10, 0.08, 0.08)
    c = b + d * 0.80
    n = Vector((-d.y, d.x, 0))
    g.hull(STRAW, [tuple(b + n * 0.08 + Vector((0, 0, s))) for s in (-0.09, 0.09)] + [tuple(b - n * 0.08 + Vector((0, 0, s))) for s in (-0.09, 0.09)]
           + [tuple(c + n * w + Vector((0, 0, s))) for s in (-0.13, 0.13)] + [tuple(c - n * w + Vector((0, 0, s))) for s in (-0.13, 0.13)])
    g.taper(D, tuple(b - d * 0.02), tuple(b + d * 0.10), 0.20, 0.20, 0.20, 0.20)
    for k in (-1, 0, 1):
        g.st(WOOD, tuple(b + d * 0.14 + n * 0.10 * k + Vector((0, 0, 0.11))), tuple(c + n * w * 0.8 * k + Vector((0, 0, 0.11))), 0.03, 0.02)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # wooden stake wrapped in vine
        g.b(WOOD, LX - 0.52, LX + 0.52, 1.10, 1.86, -0.52, 0.52)
        for x in (-0.30, 0.0, 0.30):
            g.b(D, LX + x - 0.02, LX + x + 0.02, 1.12, 1.84, 0.52, 0.54, flat=True)
        pts = [(LX - 0.56, 1.16, 0.30), (LX - 0.20, 1.30, 0.58), (LX + 0.30, 1.46, 0.58), (LX + 0.58, 1.60, 0.10), (LX + 0.20, 1.76, -0.56)]
        g.chain(VIN, pts, 0.06, 0.05)
        leafplate(g, VIN, (LX + 0.30, 1.46, 0.60), (LX + 0.70, 1.20, 0.60), 0.16, 0.62, veink=D)
        g.neon(R.at(1), 'S', LX + 0.52, -0.30, 0.30, 1.36, 1.39, t=0.03)

    def foot(g, R):                                                                # boot with a pumpkin toe cap
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.92, 1.10)
        g.b(WOOD, LX - 0.58, LX + 0.58, 0.16, 0.76, -0.84, 0.40)
        ribbed(g, PMK, WOOD, LX, 0.62, 0.62, 0.16, 0.66, ribs=8, n=4, bulge=bulge, rz=0.50)
        cyl(g, VIN, (LX, 0.72, 0.62), 0.06, 0.12, 'y', n=6)
        g.neon(R.at(1), 'S', LX + 0.58, -0.70, 0.30, 0.44, 0.47, t=0.03)

    def knee(g, R):                                                                # patch with cross stitches
        g.b(STRAW, LX - 0.34, LX + 0.34, 1.82, 2.20, 0.46, 0.58)
        for (x, y) in ((-0.24, 2.10), (0.24, 2.10), (-0.24, 1.90), (0.24, 1.90)):
            g.b(D, LX + x - 0.05, LX + x + 0.05, y - 0.05, y + 0.05, 0.58, 0.61, flat=True)

    def thigh(g, R):
        for x in (-0.36, 0.0, 0.36):
            g.b(WOOD, LX + x - 0.07, LX + x + 0.07, 2.16, 2.72, 0.52, 0.56)
        for y in (2.20, 2.40):                                                      # straw poking from the hip
            g.spike(STRAW, (LX + 0.60, y + 0.36, 0.30), (LX + 0.80, y + 0.30, 0.50), 0.08, 0.06)
    leg(g, R, thigh=PMK, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=PMK, chest=PMK, belly=PMK, skip=('abs', 'pecs'))
    # ribbed pumpkin belly with a carved grin
    ribbed(g, PMK, WOOD, 0.0, 0.08, 0.86, 2.74, 3.96, ribs=8, bulge=bulge, rz=0.58)
    grin(g, G if R.at(1) else D, 0.62, 0.0, 3.36, 0.70, 0.26)
    # vertical rib grooves on the chest + vine across
    for sx in (-1, 1):
        for x in (0.88, 1.24):
            g.b(WOOD, sx * x - 0.05, sx * x + 0.05, 4.62, 5.70, 0.70, 0.74)
        tri(g, D, 'F', 0.70, sx * 1.06, 5.20, 0.40, 0.34)
        tri(g, G if R.at(1) else STRAW, 'F', 0.72, sx * 1.06, 5.20, 0.26, 0.22)
    g.chain(VIN, [(-1.40, 5.70, 0.72), (-0.70, 5.46, 0.80), (0.0, 5.56, 0.80), (0.70, 5.46, 0.80), (1.40, 5.70, 0.72)], 0.06, 0.05)
    curl(g, VIN, (1.00, 5.30, 0.84), 0.16, turns=1.2, axis='z', n=8, sz=0.04)


def head(p, g, R):
    base.neck(g, R)
    ribbed(g, PMK, WOOD, 0.0, 0.0, 0.84, 6.10, 7.40, ribs=8, n=6, bulge=lambda t: 0.72 + 0.28 * math.sin(math.pi * t), rz=0.72)
    # carved face
    for sx in (-1, 1):
        tri(g, D, 'F', 0.66, sx * 0.32, 6.92, 0.34, 0.28, t=0.08)
        tri(g, 'Eyes', 'F', 0.68, sx * 0.32, 6.90, 0.22, 0.18, t=0.08)
    tri(g, D, 'F', 0.68, 0.0, 6.68, 0.16, 0.14, t=0.06)
    grin(g, 'Eyes', 0.66, 0.0, 6.42, 0.86, 0.26, teeth=3, t=0.08)
    # twisted stem + leaf + curl (topper "stem")
    pts = bezier((0.0, 7.30, 0.0), (0.06, 7.70, 0.0), (0.26, 7.86, -0.10), n=4)
    horn(g, VIN, pts, 0.16, 0.09, n=6, kinds=(VIN, WOOD))
    leafplate(g, VIN, (-0.06, 7.40, 0.0), (-0.66, 7.70, 0.0), 0.22, 0.0, veink=D)
    curl(g, VIN, (0.36, 7.58, 0.24), 0.16, turns=1.3, axis='z', n=9, sz=0.04)
    g.neon(R.at(1), 'K', -0.60, -0.40, 0.40, 6.60, 6.64, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        g.b(STRAW, 1.48, 2.70, 2.84, 3.96, -0.60, 0.60)                             # burlap sleeve
        for y in (3.06, 3.74):
            g.b(WOOD, 1.44, 2.74, y, y + 0.10, -0.64, 0.64)                         # twine
        for (y, z) in ((2.90, 0.30), (2.92, -0.20), (2.90, 0.0)):                   # straw tufts at the cuff
            g.spike(STRAW, (2.70, y + 0.10, z), (2.98, y - 0.10, z + 0.10), 0.10, 0.08)
        g.chain(VIN, [(1.50, 3.90, 0.64), (2.10, 3.50, 0.66), (2.72, 3.20, 0.40), (2.74, 3.00, -0.30)], 0.05, 0.05)
        leafplate(g, VIN, (2.20, 3.46, 0.68), (2.60, 3.70, 0.68), 0.14, 0.68, veink=D)
        g.neon(R.at(1), 'F', 0.64, 1.70, 2.48, 3.39, 3.42, t=0.03)

    def fist(g, R):
        block_fist(g, R, shell=WOOD, knuckle=PMK, palm=D)

    def upper(g, R):
        g.b(STRAW, 1.98, 2.30, 4.40, 4.72, 0.42, 0.46)
        for (x, y) in ((2.04, 4.46), (2.24, 4.66)):
            g.b(D, x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.46, 0.48, flat=True)
    arm(g, R, upper=PMK, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WOOD, layers=1, skip=('crest',))
    # straw bale on the pad with twine
    g.b(STRAW, 1.30, 2.76, 6.50, 6.98, -0.66, 0.66)
    for z in (-0.36, 0.36):
        g.b(WOOD, 1.28, 2.78, 6.48, 7.00, z - 0.04, z + 0.04)
    for (x, z) in ((1.40, 0.70), (1.80, 0.70), (2.30, 0.70), (2.70, 0.70)):
        g.spike(STRAW, (x, 6.70, z - 0.04), (x + 0.06, 6.62, z + 0.14), 0.08, 0.06)
    crow(g, (2.06, 6.98, 0.0), s=1.7)
    if R.at(1):
        g.b(G, 1.32, 2.74, 6.46, 6.50, 0.64, 0.68)


def reactor(p, g, R):
    base.reactor(g, R, shell=WOOD)
    cz = -1.50
    # wooden yoke + iron lantern with a candle
    g.b(WOOD, -0.90, 0.90, 5.70, 5.86, -1.56, -1.40)
    g.b(D, -0.10, 0.10, 5.40, 5.70, -1.54, -1.46)
    g.b(D, -0.46, 0.46, 5.30, 5.42, cz - 0.42, cz + 0.36)                          # lantern roof
    octcone(g, D, 0.0, cz - 0.03, 0.40, 0.12, 5.42, 5.66)
    g.b(D, -0.46, 0.46, 3.86, 3.98, cz - 0.42, cz + 0.36)                          # base
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.b(D, sx * 0.40 - 0.05, sx * 0.40 + 0.05, 3.98, 5.30, cz - 0.03 + sz * 0.33 - 0.05, cz - 0.03 + sz * 0.33 + 0.05)
    g.b(STRAW, -0.36, 0.36, 3.98, 5.30, cz - 0.36, cz + 0.30, flat=True)            # warm glass
    cyl(g, STRAW, (0.0, 4.30, cz - 0.03), 0.12, 0.60, 'y', n=8)                    # candle
    g.b(G if R.at(1) else PMK, -0.06, 0.06, 4.62, 4.80, cz - 0.40, cz - 0.36)
    # small carved pumpkin tied below the yoke
    ribbed(g, PMK, WOOD, -0.66, -1.62, 0.26, 3.60, 4.06, ribs=4, n=3, bulge=bulge, rz=0.24)
    g.neon(R.at(1), 'K', -1.40, -0.60, 0.60, 3.70, 3.74, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(PMK, 0.90, 1.26, 5.30, 6.20, -1.82, -1.58)
    ribbed(g, PMK, WOOD, 1.08, -1.70, 0.22, 6.20, 6.56, ribs=4, n=3, bulge=bulge, rz=0.20)
    broom(g, (0.98, 5.40, -1.72), (2.30, 6.70, -1.72), w=0.40)
    broom(g, (0.98, 5.90, -1.86), (2.40, 5.30, -1.86), w=0.36)
    if R.at(1):
        g.b(G, 0.94, 1.22, 5.60, 5.64, -1.86, -1.82)


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.f(PMK, 'F', 0.56, -0.46, 0.46, -0.72, 0.40, 0, 0.06)
        for sx in (-1, 1):
            tri(g, G, 'F', 0.62, sx * 0.20, 0.06, 0.26, 0.22, t=0.05)
        grin(g, G, 0.62, 0.0, -0.36, 0.56, 0.22, teeth=2, t=0.05)
        cyl(g, VIN, (0.0, 0.56, 0.58), 0.06, 0.14, 'y', n=6)
    corebase.cell(g, R, body=PMK, heart=heart)
    g.ring('Ring1', 1.08, 0.06, 0.06, n=12)
    for k in range(3):                                                             # leaves riding the vine ring
        a = k * 2 * math.pi / 3
        g.ob('Ring1', (1.08 * math.cos(a), 1.08 * math.sin(a), 0.0), (0.18, 0.08, 0.04), rot=(0, 0, a + 0.8))
