# WADDLE — Segfault components (rank 19, tier 3), Segfault core (Crystal claws holding a mini penguin on an ice floe;
# topper "pingouin")
# Read: an EMPEROR PENGUIN on the ice — slate-navy back, snow-white belly and face mask, orange beak, orange
# webbed feet and cheek patches, an orange bow tie (tuxedo), ice-blue floes, icicles, snow caps, a frozen fish.
# Head = round penguin head with a white face mask, big eyes, orange beak and cheek patches; pads = ice floes with
# snow caps and hanging icicles; legs = short feathered legs on big orange webbed feet; forearms = flipper-fin
# bracers + snowball fists; chest = white belly + bow tie; back = iceberg pack with a frozen fish; wings = big
# penguin flippers.  Tier 3: glowing ice shards, frost crown, ice-glow icicles.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring, octax
from w6rlib import squeeze_x, cyl, ringc, ball, horn, bezier, rbox, shard, leaf3, ecyl

THEME = {
    'name': 'waddle', 'core': 'crystal',
    'colors': {'Body': (0.20, 0.25, 0.36), 'Body2': (0.96, 0.97, 0.99), 'Body3': (1.00, 0.56, 0.12),
               'Body4': (0.62, 0.87, 0.98), 'Dark': (0.09, 0.10, 0.13), 'Ring1': (0.62, 0.87, 0.98), 'Ring2': (1.00, 0.56, 0.12)},
}
NAVY, SNOW, ORG, ICE = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def icicles(g, kind, x0, x1, y, z, n, L=0.30, w=0.10):
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        l = L * (0.6 + 0.4 * ((i * 7) % 3) / 2)
        g.spike(kind, (x, y, z), (x, y - l, z), w, w)


def floe(g, c, w, d, h, seed=0, kind=ICE, cap=SNOW):
    """chunky ice floe: faceted slab + snow cap"""
    x, y, z = c
    import random
    rnd = random.Random(seed)
    pts = []
    for k in range(8):
        a = 2 * PI * k / 8 + 0.2
        rr = rnd.uniform(0.85, 1.0)
        for yy in (y, y + h):
            pts.append((x + w * rr * math.cos(a), yy, z + d * rr * math.sin(a)))
    g.hull(kind, pts)
    g.hull(cap, [(x + 0.9 * w * math.cos(2 * PI * k / 8 + 0.3), y + h + (0.0 if k % 2 else 0.04), z + 0.9 * d * math.sin(2 * PI * k / 8 + 0.3)) for k in range(8)]
           + [(x, y + h + 0.16, z)])


def fish(g, kind, c, s=1.0, axis='z'):
    """flat fish silhouette facing +X, plane normal = axis z"""
    x, y, z = c; t = 0.08 * s
    g.hull(kind, [(x + dx * s, y + dy * s, z + w) for (dx, dy) in ((-0.30, 0.0), (0.0, 0.16), (0.30, 0.0), (0.0, -0.16)) for w in (-t / 2, t / 2)])
    g.hull(kind, [(x + dx * s, y + dy * s, z + w) for (dx, dy) in ((-0.28, 0.0), (-0.48, 0.14), (-0.48, -0.14)) for w in (-t / 2, t / 2)])
    g.b(D, x + 0.14 * s, x + 0.20 * s, y + 0.02 * s, y + 0.08 * s, z - t / 2 - 0.01, z + t / 2 + 0.01)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # short feathered leg
        octcol(g, NAVY, LX, 0.0, 0.54, 1.10, 1.86)
        g.b(SNOW, LX - 0.36, LX + 0.36, 1.14, 1.82, 0.40, 0.58)
        for y in (1.30, 1.56):                                                       # feather scallops
            g.b(NAVY, LX - 0.30, LX + 0.30, y, y + 0.06, 0.56, 0.60)
        ringc(g, ICE, (LX, 1.18, 0.0), 0.52, 0.60, 0.12, axis='y', n=8)
        if R.at(3):
            ringc(g, G, (LX, 1.18, 0.0), 0.60, 0.63, 0.04, axis='y', n=8)

    def foot(g, R):                                                                  # big orange webbed foot
        g.b(ORG, LX - 0.40, LX + 0.40, 0.10, 0.78, -0.70, 0.30)
        g.b(D, LX - 0.64, LX + 0.64, 0.0, 0.10, -0.70, 1.20)
        g.hull(ORG, [(LX - 0.44, 0.10, 0.20), (LX + 0.44, 0.10, 0.20), (LX - 0.40, 0.42, 0.20), (LX + 0.40, 0.42, 0.20),
                     (LX - 0.70, 0.10, 1.10), (LX + 0.70, 0.10, 1.10), (LX - 0.64, 0.22, 1.10), (LX + 0.64, 0.22, 1.10)])
        for dx in (-0.48, 0.0, 0.48):                                                # 3 toes + claws
            g.st(ORG, (LX + dx * 0.4, 0.24, 0.30), (LX + dx, 0.18, 1.16), 0.20, 0.14, up=(0, 1, 0))
            g.spike(D, (LX + dx, 0.16, 1.14), (LX + dx * 1.04, 0.10, 1.34), 0.10, 0.08, up=(0, 1, 0))
        g.neon(R.at(1), 'S', LX + 0.40, -0.60, 0.20, 0.50, 0.54, t=0.03)

    def knee(g, R):
        g.b(NAVY, LX - 0.30, LX + 0.30, 1.90, 2.10, 0.46, 0.58)
        g.b(SNOW, LX - 0.18, LX + 0.18, 1.94, 2.06, 0.58, 0.62)

    def thigh(g, R):
        g.b(SNOW, LX - 0.40, LX + 0.40, 2.20, 2.66, 0.52, 0.60)
    leg(g, R, thigh=NAVY, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=NAVY, chest=SNOW, belly=SNOW)
    # white belly plate under the core bay (tuxedo front), orange bow tie at the collar, ice belt
    g.hull(SNOW, [(x, y, z) for (x, y) in ((-0.70, 3.96), (0.70, 3.96), (-0.56, 3.30), (0.56, 3.30), (-0.30, 3.06), (0.30, 3.06))
                  for z in (0.48, 0.66)])
    for sx in (-1, 1):
        g.hull(ORG, [(sx * 0.06, 5.92, 0.66), (sx * 0.06, 6.06, 0.66), (sx * 0.40, 5.80, 0.66), (sx * 0.40, 6.18, 0.66),
                     (sx * 0.06, 5.92, 0.80), (sx * 0.06, 6.06, 0.80), (sx * 0.40, 5.80, 0.76), (sx * 0.40, 6.18, 0.76)])
    g.b(ORG, -0.09, 0.09, 5.90, 6.08, 0.66, 0.84)
    for sx in (-1, 1):
        icicles(g, ICE if not R.at(3) else G, sx * 0.70, sx * 1.40, 4.62, 0.86, 3, L=0.26, w=0.10)
    g.b(ICE, -1.06, 1.06, 3.10, 3.24, 0.62, 0.70)


def head(p, g, R):
    base.neck(g, R)
    ball(g, NAVY, (0.0, 6.86, -0.04), (0.70, 0.76, 0.66), n=10)                      # round head
    # white face mask (two lobes around the eyes)
    for sx in (-1, 1):
        ball(g, SNOW, (sx * 0.26, 6.82, 0.40), (0.30, 0.36, 0.20), n=8)
        ball(g, ORG, (sx * 0.62, 6.66, 0.04), (0.10, 0.26, 0.20), n=6)              # emperor cheek patches
        g.b('Eyes', sx * 0.26 - 0.11, sx * 0.26 + 0.11, 6.86, 7.08, 0.58, 0.62)
        g.b(D, sx * 0.26 - 0.05, sx * 0.26 + 0.05, 6.90, 7.04, 0.62, 0.64)
    g.taper(ORG, (0.0, 6.70, 0.52), (0.0, 6.58, 1.02), 0.30, 0.22, 0.04, 0.04, up=(0, 1, 0))   # beak
    g.b(D, -0.12, 0.12, 6.62, 6.66, 0.52, 0.80)
    if R.at(3):                                                                      # frost crown of ice shards
        for k, (x, z, h) in enumerate(((0.0, -0.06, 0.50), (-0.24, -0.10, 0.34), (0.24, -0.10, 0.34), (-0.12, -0.30, 0.26), (0.12, -0.30, 0.26))):
            shard(g, G if k == 0 else ICE, (x, 7.50, z), (x * 0.6, 1, z * 0.3), h, 0.08, tip=0.45)
    else:
        ball(g, SNOW, (0.0, 7.62, -0.06), (0.16, 0.10, 0.16), n=6)


def arms(p, g, R):
    def fore(g, R):                                                                  # flipper-fin bracer
        octcol(g, NAVY, 2.09, 0.0, 0.60, 2.84, 3.96)
        g.b(SNOW, 1.80, 2.38, 2.92, 3.88, 0.50, 0.64)
        leaf3(g, NAVY, (2.70, 4.00, 0.0), (3.00, 2.30, 0.10), 0.40, t=0.10, nrm=(1, 0, 0), n=8)
        leaf3(g, SNOW, (2.76, 3.80, 0.06), (3.04, 2.40, 0.16), 0.24, t=0.11, nrm=(1, 0, 0), n=6)
        g.neon(R.at(2), 'K', -0.60, 1.80, 2.40, 3.40, 3.44, t=0.03)

    def fist(g, R):                                                                  # mitten holding a snowball
        block_fist(g, R, shell=NAVY, knuckle=SNOW, palm=D)
        ball(g, SNOW, (2.09, 2.14, 0.86), (0.34, 0.32, 0.30), n=8)
        if R.at(3):
            ball(g, G, (2.09, 2.20, 1.10), 0.07, n=6)
    arm(g, R, upper=NAVY, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=NAVY, layers=1, skip=('front', 'side', 'crest', 'back'))
    floe(g, (2.04, 6.30, 0.0), 1.04, 0.94, 0.44, seed=3)
    floe(g, (1.86, 6.90, -0.18), 0.58, 0.50, 0.30, seed=5)
    ball(g, SNOW, (2.50, 6.84, 0.40), (0.24, 0.12, 0.20), n=6)
    icicles(g, ICE if not R.at(3) else G, 1.30, 2.78, 5.66, 0.78, 4, L=0.40, w=0.13)
    for z in (-0.40, 0.20):
        g.spike(ICE, (2.90, 5.70, z), (2.94, 5.30, z), 0.14, 0.12)
    if R.at(3):
        shard(g, G, (2.34, 6.80, 0.20), (0.3, 1, 0.2), 0.62, 0.11, tip=0.45)
        shard(g, ICE, (2.56, 6.76, -0.10), (0.6, 1, -0.1), 0.42, 0.09, tip=0.45)


def reactor(p, g, R):
    base.reactor(g, R, shell=NAVY)
    # iceberg pack: stacked faceted ice chunks + snow top + a frozen orange fish, icicles
    floe(g, (0.0, 3.70, -1.50), 0.96, 0.46, 1.10, seed=7)
    floe(g, (0.10, 4.86, -1.48), 0.74, 0.40, 0.90, seed=8)
    shard(g, ICE, (-0.30, 5.80, -1.48), (-0.1, 1, 0), 0.80, 0.24, tip=0.5)
    shard(g, ICE, (0.30, 5.80, -1.50), (0.2, 1, 0), 0.60, 0.20, tip=0.5)
    fish(g, ORG, (0.10, 4.40, -1.96), s=1.1)
    icicles(g, ICE, -0.70, 0.70, 3.72, -1.92, 4, L=0.22, w=0.10)
    if R.at(3):
        shard(g, G, (0.0, 5.76, -1.30), (0.0, 1, 0), 0.92, 0.10, tip=0.4)
        g.neon(True, 'K', -1.96, -0.60, 0.60, 5.20, 5.24, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.66
    g.b(NAVY, 0.90, 1.34, 5.20, 6.16, -1.84, -1.50)
    # big penguin flipper: navy blade, white trailing edge showing under it
    leaf3(g, SNOW, (1.10, 5.62, z + 0.06), (3.36, 4.30, z + 0.06), 0.78, t=0.08, nrm=(0, 0, 1), n=10, pw=0.7)
    leaf3(g, NAVY, (1.10, 5.80, z - 0.04), (3.30, 4.56, z - 0.04), 0.74, t=0.12, nrm=(0, 0, 1), n=10, pw=0.7)
    for t in (0.35, 0.60):                                                           # feather ridges
        a = Vector((1.10, 5.80, z - 0.12)).lerp(Vector((3.30, 4.56, z - 0.12)), t)
        g.st(D, tuple(a + Vector((-0.16, 0.30, 0))), tuple(a + Vector((0.12, -0.22, 0))), 0.05, 0.03)
    if R.at(2):
        icicles(g, ICE, 1.60, 2.80, 4.98, z, 3, L=0.24, w=0.10)
    if R.at(3):
        shard(g, G, (1.60, 6.04, z - 0.04), (0.4, 1, 0), 0.70, 0.10, tip=0.45)
        shard(g, ICE, (2.00, 5.80, z - 0.04), (0.7, 1, 0), 0.56, 0.09, tip=0.45)
    squeeze_x(p, 1.2, 3.30)                                                         # wing width budget (<= 4.2 raw)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                 # mini penguin on an ice floe
        floe(g, (0.0, -0.66, 0.0), 0.46, 0.40, 0.14, seed=2, kind=ICE, cap=SNOW)
        ball(g, NAVY, (0.0, -0.10, 0.0), (0.28, 0.40, 0.26), n=8)
        ball(g, SNOW, (0.0, -0.14, 0.14), (0.20, 0.32, 0.16), n=8)
        ball(g, NAVY, (0.0, 0.40, 0.0), (0.22, 0.20, 0.22), n=8)
        ball(g, SNOW, (0.0, 0.40, 0.12), (0.15, 0.13, 0.12), n=6)
        g.taper(ORG, (0.0, 0.38, 0.20), (0.0, 0.34, 0.38), 0.10, 0.08, 0.02, 0.02, up=(0, 1, 0))
        for sx in (-1, 1):
            g.b('Glow', sx * 0.08 - 0.03, sx * 0.08 + 0.03, 0.42, 0.48, 0.21, 0.24)
            g.b(ORG, sx * 0.10 - 0.07, sx * 0.10 + 0.07, -0.52, -0.46, -0.04, 0.14)
            g.taper(NAVY, (sx * 0.26, 0.0, 0.0), (sx * 0.40, -0.30, 0.04), 0.14, 0.06, 0.08, 0.04)
    corebase.crystal(g, R, body=ICE, heart=heart)
