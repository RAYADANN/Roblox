# RUBY — Supercharged components (rank 5, tier 0), Rare core (Crystal pedestal holding a brilliant-cut ruby)
# Read: jewel — deep ruby red faceted gems, bright facet highlights, polished gold settings. Slim theme.
# Head = big upside-down brilliant-cut ruby held by 4 gold prongs, visor slit across the pavilion; pads = raw ruby
# crystal clusters on gold plates; legs = hexagonal gem-prism shins in gold bands, faceted gem boots; forearms = faceted
# gauntlets with a cabochon; back = crystal cluster; wings = long flat crystal shards fanning out.
# Tier 0: no neon, power shown by simple clean gems only.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5mlib import cyl, ringc, ball, horn, bezier, shard, brilliant

THEME = {
    'name': 'ruby', 'core': 'crystal',
    'colors': {'Body': (0.80, 0.07, 0.18), 'Body2': (1.00, 0.40, 0.50), 'Body3': (1.00, 0.78, 0.26),
               'Body4': (0.46, 0.02, 0.10), 'Dark': (0.18, 0.10, 0.14), 'Ring1': (1.00, 0.78, 0.26), 'Ring2': (1.00, 0.40, 0.50)},
}
RUB, HI, GOLD, DEEP = 'Body', 'Body2', 'Body3', 'Body4'


def hexcol(g, kind, cx, cz, r, y0, y1, r1=None):
    r1 = r if r1 is None else r1
    from w5mlib import cyl as _c
    _c(g, kind, (cx, (y0 + y1) / 2, cz), r, y1 - y0, axis='y', n=6, rot=0.0, r2=r1)


def setting(g, c, r, axis='z', prongs=4, depth=0.10):
    """gold bezel ring with prongs around a gem centred c"""
    ringc(g, GOLD, c, r * 0.92, r * 1.10, depth, axis=axis, n=10)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):
        g.b(GOLD, LX - 0.60, LX + 0.60, 2.56, 2.66, -0.54, 0.54)
        brilliant(g, HI, RUB, (LX, 2.40, 0.60), 0.18, axis='z', h_c=0.4, h_p=0.5)

    def knee(g, R):
        brilliant(g, HI, DEEP, (LX, 2.00, 0.52), 0.22, axis='z', h_c=0.45, h_p=0.5)
        setting(g, (LX, 2.00, 0.50), 0.22)

    def shin(g, R):                                                               # hexagonal gem prism in gold bands
        hexcol(g, RUB, LX, 0.0, 0.60, 1.12, 1.84, 0.66)
        for y in (1.12, 1.74):
            hexcol(g, GOLD, LX, 0.0, 0.68, y, y + 0.10)
        g.hull(HI, [(LX - 0.18, 1.24, 0.56), (LX + 0.18, 1.24, 0.56), (LX - 0.24, 1.70, 0.60), (LX + 0.24, 1.70, 0.60),
                    (LX, 1.30, 0.66), (LX, 1.64, 0.68)])

    def foot(g, R):                                                               # faceted gem boot + gold toe cap
        g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.12, -0.80, 0.90)
        g.hull(RUB, [(LX + sx * 0.58, y, z) for sx in (-1, 1) for (y, z) in ((0.12, -0.76), (0.12, 0.70), (0.78, -0.66), (0.78, 0.20))] +
               [(LX + sx * 0.36, 0.40, 1.00) for sx in (-1, 1)] + [(LX + sx * 0.30, 0.12, 1.02) for sx in (-1, 1)])
        g.hull(HI, [(LX + sx * 0.30, y, z) for sx in (-1, 1) for (y, z) in ((0.50, 0.40), (0.76, 0.16))] + [(LX, 0.66, 0.60)])
        g.b(GOLD, LX - 0.62, LX + 0.62, 0.12, 0.22, -0.82, 0.92)
        g.b(GOLD, LX - 0.62, LX + 0.62, 0.64, 0.74, -0.70, 0.18)
    leg(g, R, thigh=RUB, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RUB, chest=RUB, belly=DEEP, skip=('pecs',))
    for sx in (-1, 1):                                                            # gold-set gem pecs
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(GOLD, x0, x1, 4.66, 5.64, 0.70, 0.80)
        brilliant(g, HI, RUB, (sx * 1.09, 5.16, 0.80), 0.34, axis='z', h_c=0.40, h_p=0.30, rot=math.pi / 8)
    # gold necklace with a hanging teardrop gem
    g.b(GOLD, -0.94, 0.94, 5.68, 5.80, -0.64, 0.46)
    for sx in (-1, 1):
        g.st(GOLD, (sx * 0.90, 5.74, 0.48), (sx * 0.30, 5.44, 0.72), 0.06, 0.05)
    g.hull(HI, [(0.0, 5.56, 0.74), (-0.14, 5.40, 0.74), (0.14, 5.40, 0.74), (0.0, 5.30, 0.74),
                (0.0, 5.44, 0.84)])
    g.b(GOLD, -1.18, 1.18, 3.94, 4.06, -0.84, 0.66)


def head(p, g, R):
    base.neck(g, R)
    # upside-down brilliant: table on top (y 7.70), girdle at 7.24, pavilion point down into the neck
    brilliant(g, HI, RUB, (0.0, 7.24, 0.0), 0.88, axis='y', h_c=0.50, h_p=1.22, n=8, rot=math.pi / 8, table=0.56)
    ringc(g, GOLD, (0.0, 7.24, 0.0), 0.82, 0.94, 0.14, axis='y', n=8, rot=math.pi / 8)
    for k in range(4):                                                            # gold prongs
        a = math.pi / 4 + k * math.pi / 2
        x, z = math.cos(a) * 0.86, math.sin(a) * 0.86
        g.st(GOLD, (x * 0.50, 6.30, z * 0.50), (x * 1.02, 7.40, z * 1.02), 0.10, 0.10)
        ball(g, GOLD, (x * 0.98, 7.46, z * 0.98), 0.09, n=6)
    # visor slit across the front facet
    g.b(D, -0.46, 0.46, 6.86, 7.02, 0.34, 0.60)
    g.b('Eyes', -0.38, -0.08, 6.90, 6.98, 0.40, 0.63)
    g.b('Eyes', 0.08, 0.38, 6.90, 6.98, 0.40, 0.63)


def arms(p, g, R):
    def upper(g, R):
        g.b(GOLD, 1.58, 2.38, 4.80, 4.90, -0.44, 0.44)

    def fore(g, R):                                                               # faceted gem gauntlet
        hexcol(g, RUB, 2.09, 0.0, 0.66, 2.84, 3.96, 0.70)
        hexcol(g, GOLD, 2.09, 0.0, 0.74, 3.84, 3.96)
        ball(g, HI, (2.09, 3.36, 0.66), (0.22, 0.30, 0.12), n=8)                     # cabochon
        setting(g, (2.09, 3.36, 0.64), 0.28)
        shard(g, HI, (2.70, 3.40, 0.0), (1, 0.4, 0), 0.50, 0.14, n=6)

    def fist(g, R):
        block_fist(g, R, shell=RUB, knuckle=GOLD, palm=DEEP)
    arm(g, R, upper=RUB, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=GOLD, layers=1, skip=('front', 'side', 'crest'))
    g.b(RUB, 1.30, 2.80, 6.40, 6.56, -0.66, 0.66)
    # raw ruby crystal cluster growing up and out
    for (ox, oz, dx, dy, dz, L, r, k) in ((2.00, 0.0, 0.15, 1.0, 0.0, 1.00, 0.26, RUB), (2.40, 0.24, 0.6, 0.8, 0.2, 0.74, 0.20, HI),
                                          (1.66, -0.24, -0.1, 0.9, -0.3, 0.64, 0.18, DEEP), (2.50, -0.30, 0.6, 0.7, -0.4, 0.56, 0.16, RUB),
                                          (1.80, 0.32, -0.1, 0.9, 0.5, 0.52, 0.16, HI)):
        shard(g, k, (ox, 6.50, oz), (dx, dy, dz), L, r, n=6)


def reactor(p, g, R):
    base.reactor(g, R, shell=RUB)
    g.b(GOLD, -0.70, 0.70, 4.10, 4.30, -1.56, -1.40)
    for (ox, dx, dy, L, r, k) in ((0.0, 0.0, 1.0, 1.60, 0.30, RUB), (-0.36, -0.4, 1.0, 1.20, 0.24, HI), (0.36, 0.4, 1.0, 1.20, 0.24, DEEP),
                                  (-0.62, -0.8, 0.8, 0.80, 0.18, RUB), (0.62, 0.8, 0.8, 0.80, 0.18, HI)):
        shard(g, k, (ox, 4.24, -1.52), (dx, dy, -0.04), L, r, n=6)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.78
    g.b(GOLD, 0.96, 1.36, 5.40, 5.90, z - 0.10, z + 0.10)
    for i, (ang, L, w, k) in enumerate(((0.35, 2.10, 0.28, RUB), (0.85, 2.30, 0.34, HI), (1.35, 2.20, 0.30, RUB), (1.95, 1.60, 0.24, DEEP))):
        d = Vector((math.sin(ang), math.cos(ang), 0))
        a = Vector((1.20, 5.66, z))
        tip = a + d * L
        if tip.x > 3.40: L *= (3.40 - a.x) / (tip.x - a.x); tip = a + d * L
        nrm = Vector((-d.y, d.x, 0))
        mid = a + d * L * 0.70
        g.hull(k, [tuple(p + Vector((0, 0, s))) for p in (a + nrm * w * 0.4, a - nrm * w * 0.4, mid + nrm * w, mid - nrm * w, tip)
                   for s in (-0.07, 0.07)])
        g.hull(HI if k != HI else RUB, [tuple(p + Vector((0, 0, 0.08))) for p in (a + d * L * 0.3, mid + nrm * w * 0.5, mid, tip)] +
               [tuple(a + d * L * 0.3 + Vector((0, 0, 0.11)))])


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # big brilliant-cut ruby, table facing out
        brilliant(g, HI, RUB, (0.0, -0.10, 0.10), 0.54, axis='z', h_c=0.42, h_p=0.70, n=8, rot=math.pi / 8)
        ringc(g, GOLD, (0.0, -0.10, 0.08), 0.50, 0.60, 0.10, axis='z', n=8, rot=math.pi / 8)
    corebase.crystal(g, R, body=GOLD, heart=heart)
