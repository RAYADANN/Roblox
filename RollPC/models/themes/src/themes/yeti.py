# YETI — Core Dump components (rank 24, tier 3), Core Dump core (Fusion reactor = cryo reactor with a frozen heart)
# Read: abominable snow-robot — shaggy white fur in stepped tufts hanging off every edge, icy-blue face/hands/feet,
# navy frost armour, curling ice horns, angry glowing eyes + ice tusks, huge gorilla fists with ice claws,
# snow-capped pads with ice-crystal clusters, cryo-tank + ice-axe backpack, ice-shard wings with fur at the root.
# Different from frosty (snowman, round snowballs) and glacier (ice blocks, mountain peaks): here it's a CREATURE —
# fur fringe + horns + fists are the identity.
import base
from base import D, A, G, LX
from tlib import *
from cores7 import octprism

THEME = {
    'name': 'yeti', 'core': 'reactor',
    'colors': {'Body': (0.94, 0.97, 1.00), 'Body2': (0.36, 0.66, 0.96), 'Body3': (0.14, 0.24, 0.54),
               'Body4': (0.68, 0.93, 1.00), 'Dark': (0.08, 0.10, 0.16), 'Ring1': (0.68, 0.93, 1.00),
               'Ring2': (0.94, 0.97, 1.00)},
}
FUR, SKIN, ARM, ICE = 'Body', 'Body2', 'Body3', 'Body4'
PAT = (1.0, 0.62, 0.88, 0.52, 0.96, 0.70, 0.80)


def fringe(g, face, pl, u0, u1, v, n, L, t=0.10, kind=FUR, ph=0, sym=False):
    """shaggy fur: row of stepped tufts hanging DOWN from height v on a face (brick style, jagged bottom)"""
    w = (u1 - u0) / n
    for i in range(n):
        a = u0 + i * w; Li = L * PAT[(i + ph) % len(PAT)]
        tt = t * (1.35 if (i + ph) % 2 else 1.0)
        g.f(kind, face, pl, a + w * 0.04, a + w * 0.96, v - Li * 0.55, v, 0, tt, sym=sym)
        g.f(kind, face, pl, a + w * 0.26, a + w * 0.74, v - Li, v - Li * 0.55 + 0.01, 0, tt * 0.8, sym=sym)


def crystal(g, a, b, w, t=None, kind=ICE, up=(0, 0, 1), sym=False):
    """stepped ice crystal: flaring prism then point; a second rotated prism gives a hex-ish read"""
    t = w if t is None else t
    a, b = Vector(a), Vector(b); m = a.lerp(b, 0.68)
    g.taper(kind, tuple(a), tuple(m), w * 0.78, t * 0.78, w, t, up, sym=sym)
    g.taper(kind, tuple(m), tuple(b), w, t, w * 0.10, t * 0.10, up, sym=sym)
    d = (b - a).normalized(); u2 = d.cross(Vector(up))
    if u2.length > 1e-3:
        g.taper(kind, tuple(a), tuple(a.lerp(b, 0.82)), w * 0.55, t * 1.12, w * 0.40, t * 0.90, tuple(u2), sym=sym)


def snowflake(g, face, pl, cu, cv, r, kind=ICE, t=0.05, sym=False):
    """flat 3-bar snowflake badge (+ and x) on a face"""
    g.f(kind, face, pl, cu - r, cu + r, cv - 0.04, cv + 0.04, 0, t, sym=sym, flat=True)
    g.f(kind, face, pl, cu - 0.04, cu + 0.04, cv - r, cv + r, 0, t, sym=sym, flat=True)
    for s_ in (-1, 1):
        q = [fp(face, pl, cu + s_ * r * 0.72 + du, cv + r * 0.72 + dv, tt) for (du, dv) in ((-0.04, 0), (0.04, 0))
             for tt in (0, t)] + [fp(face, pl, cu - s_ * r * 0.72 + du, cv - r * 0.72 + dv, tt) for (du, dv) in
                                  ((-0.04, 0), (0.04, 0)) for tt in (0, t)]
        g.hull(kind, q, sym=sym, flat=True)
    g.f(G, face, pl, cu - 0.07, cu + 0.07, cv - 0.07, cv + 0.07, t, t + 0.03, sym=sym)


def octy(g, kind, cx, cz, y0, y1, r0, r1=None):
    r1 = r0 if r1 is None else r1
    g.hull(kind, [(x + cx, y, z + cz) for (x, y, z) in octprism(y0, y1, r0, r1)])


# ======================================================================== LEGS (furry boots + big clawed feet)
def legs(p, g, R):
    def foot(g, R):
        g.b(SKIN, LX - 0.70, LX + 0.70, 0.20, 0.66, -0.90, 1.08)
        g.b(ARM, LX - 0.72, LX + 0.72, 0.20, 0.32, -0.94, 1.12)                     # frost sole band
        for k in (-1, 0, 1):                                                          # 3 fat toes + ice claws
            x0 = LX + k * 0.46 - 0.20; x1 = x0 + 0.40
            g.b(SKIN, x0, x1, 0.20, 0.54, 1.08, 1.46)
            g.b(SKIN, x0 + 0.04, x1 - 0.04, 0.54, 0.62, 1.08, 1.36)
            g.spike(ICE, ((x0 + x1) / 2, 0.36, 1.44), ((x0 + x1) / 2, 0.16, 1.80), 0.22, 0.18, up=(1, 0, 0))
        if R.at(3):                                                                   # crampon spikes
            for z in (-0.6, 0.0, 0.6):
                g.spike(D, (LX + 0.72, 0.26, z), (LX + 0.98, 0.10, z), 0.14, 0.12, up=(0, 1, 0))
    base.legs(g, R, shell=FUR, plate=ARM, foot=foot, skip=('shinplate',))
    # fur over the foot top
    g.b(FUR, LX - 0.66, LX + 0.66, 0.66, 0.92, -0.84, 0.84)
    fringe(g, 'F', 0.84, LX - 0.66, LX + 0.66, 0.92, 5, 0.34, t=0.10)
    fringe(g, 'S', LX + 0.66, -0.84, 0.84, 0.92, 5, 0.30, t=0.08, ph=2)
    # shaggy leg-warmer around the shin (signature): thick fur ring with a jagged hem
    g.b(FUR, LX - 0.72, LX + 0.72, 1.52, 1.90, -0.70, 0.74)
    fringe(g, 'F', 0.74, LX - 0.72, LX + 0.72, 1.56, 5, 0.42, t=0.10, ph=1)
    fringe(g, 'S', LX + 0.72, -0.70, 0.74, 1.56, 5, 0.40, t=0.09, ph=3)
    fringe(g, 'N', LX - 0.72, -0.70, 0.74, 1.56, 5, 0.36, t=0.08, ph=4)
    fringe(g, 'K', -0.70, LX - 0.72, LX + 0.72, 1.56, 5, 0.40, t=0.09, ph=5)
    g.b(ARM, LX - 0.76, LX + 0.76, 1.80, 1.90, -0.74, 0.78)                           # frost cuff band
    g.neon(R.at(1), 'F', 0.78, LX - 0.56, LX + 0.56, 1.83, 1.87)
    # thigh frost plate with snowflake
    g.f(ARM, 'F', 0.64, LX - 0.46, LX + 0.46, 2.22, 2.74, 0, 0.08)
    snowflake(g, 'F', 0.72, LX, 2.48, 0.18)
    if R.at(2):                                                                       # ice shards on the hip
        crystal(g, (LX + 0.66, 2.62, 0.0), (LX + 1.02, 2.98, -0.06), 0.18, up=(0, 0, 1))


# ======================================================================== TORSO (fur mane + frost armour)
def torso(p, g, R):
    base.torso(g, R, shell=FUR, chest=ARM, belly=SKIN)
    # fur mane across the shoulders/chest top, hanging over the pecs
    g.b(FUR, -1.42, 1.42, 5.46, 5.78, -0.94, 0.86)
    fringe(g, 'F', 0.86, 0.72, 1.48, 5.46, 3, 0.48, t=0.10, sym=True)
    fringe(g, 'F', 0.86, -0.72, 0.72, 5.46, 5, 0.14, t=0.08, ph=3)                    # short over the core bay
    fringe(g, 'S', 1.42, -0.94, 0.86, 5.46, 5, 0.40, t=0.08, ph=2, sym=True)
    fringe(g, 'K', -0.94, -1.42, 1.42, 5.46, 7, 0.36, t=0.08, ph=1)
    # belt with a big ice buckle
    g.b(ARM, -1.08, 1.08, 3.04, 3.28, -0.68, 0.72)
    g.b(D, -0.30, 0.30, 2.98, 3.34, 0.72, 0.80)
    g.b(ICE, -0.20, 0.20, 3.06, 3.26, 0.80, 0.86)
    g.neon(R.at(1), 'F', 0.86, -0.12, 0.12, 3.12, 3.20)
    g.rivets(ICE, 'F', 0.72, -1.0, -0.40, 3.16, 3, sz=0.08)
    g.rivets(ICE, 'F', 0.72, 0.40, 1.0, 3.16, 3, sz=0.08)
    # fur loincloth hanging from the belt (front + sides)
    fringe(g, 'F', 0.80, -1.00, -0.32, 3.04, 3, 0.50, t=0.10)
    fringe(g, 'F', 0.80, 0.32, 1.00, 3.04, 3, 0.50, t=0.10, ph=3)
    fringe(g, 'S', 1.08, -0.66, 0.70, 3.04, 4, 0.42, t=0.08, sym=True)
    # snowflakes on the frost pecs
    snowflake(g, 'F', 0.98, 1.06, 5.10, 0.16, sym=True)
    if R.at(3):                                                                       # ice shards on the ribs
        for y in (4.30, 4.70):
            crystal(g, (1.46, y, 0.20), (1.78, y + 0.26, 0.26), 0.16, sym=True)


# ======================================================================== HEAD (horned beast face)
def head(p, g, R):
    base.neck(g, R)
    # skull fur mass (stepped)
    g.b(FUR, -0.80, 0.80, 6.10, 7.36, -0.72, 0.56)
    g.b(FUR, -0.70, 0.70, 7.36, 7.60, -0.62, 0.48)
    g.b(FUR, -0.48, 0.48, 7.60, 7.78, -0.46, 0.30)
    # icy-blue face + muzzle
    g.b(SKIN, -0.60, 0.60, 6.14, 7.04, 0.56, 0.72)
    g.b(SKIN, -0.42, 0.42, 6.14, 6.58, 0.72, 0.92)
    g.b(D, -0.14, 0.14, 6.48, 6.62, 0.92, 0.98)                                        # nose
    g.b(D, -0.34, 0.34, 6.22, 6.38, 0.92, 0.96)                                        # mouth slot
    g.teeth(ICE, 'F', 0.96, -0.30, 0.30, 6.38, 5, h=0.10, t=0.05)
    for sx in (-1, 1):                                                                  # ice tusks
        g.spike(ICE, (sx * 0.30, 6.24, 0.94), (sx * 0.44, 6.64, 1.02), 0.14, 0.12, up=(1, 0, 0))
    # big angry eyes on a dark visor, under a heavy fur brow
    g.b(D, -0.58, 0.58, 6.62, 7.00, 0.72, 0.78)
    for sx in (-1, 1):
        g.st('Eyes', (sx * 0.10, 6.74, 0.80), (sx * 0.48, 6.86, 0.80), 0.20, 0.08)
    g.b(FUR, -0.78, 0.78, 7.00, 7.24, 0.46, 0.90)
    fringe(g, 'F', 0.90, -0.78, 0.78, 7.02, 7, 0.10, t=0.06, ph=2)
    g.f(ARM, 'F', 0.90, -0.70, 0.70, 7.24, 7.32, 0, 0.04, flat=True)                   # frost band on the brow
    # cheek fur + beard tufts
    g.b(FUR, 0.60, 0.86, 6.18, 6.94, 0.10, 0.74, sym=True)
    fringe(g, 'F', 0.74, 0.60, 0.86, 6.18, 1, 0.24, t=0.08, sym=True)
    fringe(g, 'S', 0.86, -0.70, 0.74, 6.20, 4, 0.20, t=0.06, sym=True)
    fringe(g, 'F', 0.92, -0.42, 0.42, 6.14, 4, 0.16, t=0.06, ph=1)
    # curling ice horns (signature) on frost mounts
    g.b(ARM, 0.74, 0.96, 6.92, 7.40, -0.24, 0.20, sym=True)
    g.neon(R.at(1), 'S', 0.96, -0.12, 0.08, 7.04, 7.28, sym=True)
    g.chain(ICE, [(0.92, 7.12, -0.04), (1.20, 7.22, 0.0), (1.40, 7.50, 0.08), (1.42, 7.84, 0.20),
                  (1.22, 8.10, 0.36)], 0.25, 0.07, kinds=[ICE, ICE, ICE, D], sym=True)
    # fur crest on top + ice crown at T3
    for k, (x, h) in enumerate(((-0.30, 7.98), (0.0, 8.12), (0.30, 7.98))):
        g.b(FUR, x - 0.14, x + 0.14, 7.78, h - 0.14, -0.30 + 0.05 * k, 0.12)
        g.b(FUR, x - 0.07, x + 0.07, h - 0.14, h, -0.24 + 0.05 * k, 0.04)
    if R.at(3):
        for sx in (-1, 1):
            crystal(g, (sx * 0.56, 7.56, 0.20), (sx * 0.72, 8.06, 0.26), 0.16)
    # back of the head
    g.vent('K', -0.72, -0.40, 0.40, 6.40, 7.00, 3, back=G if R.at(1) else D)
    fringe(g, 'K', -0.72, -0.80, 0.80, 7.30, 6, 0.30, t=0.07)


# ======================================================================== ARMS (fur sleeves + giant clawed fists)
def arms(p, g, R):
    def fist(g, R):
        g.b(D, 1.36, 2.82, 2.30, 2.74, -0.64, 0.64)
        g.b(SKIN, 1.36, 2.82, 1.82, 2.40, -0.64, -0.06)
        for i in range(4):
            x0 = 1.38 + i * 0.36
            g.b(SKIN, x0, x0 + 0.33, 1.82, 2.46, -0.08, 0.70)
            g.b(ARM, x0 + 0.02, x0 + 0.31, 2.20, 2.46, 0.70, 0.78)
            if R.at(2):
                g.spike(ICE, (x0 + 0.165, 2.10, 0.70), (x0 + 0.165, 2.02, 1.06), 0.20, 0.16, up=(1, 0, 0))
            g.neon(R.at(3), 'F', 0.78, x0 + 0.06, x0 + 0.27, 2.30, 2.34, t=0.02)
        g.b(SKIN, 1.20, 1.38, 1.98, 2.54, -0.02, 0.50)                                 # thumb
        g.b(ICE, 1.18, 1.38, 1.90, 2.02, 0.04, 0.44)
    base.arms(g, R, shell=FUR, gaunt=ARM, fist=fist, skip=('flare',))
    # shaggy sleeve flaring over the forearm (signature)
    g.b(FUR, 1.34, 2.88, 3.56, 4.12, -0.72, 0.72)
    fringe(g, 'S', 2.88, -0.72, 0.72, 3.56, 5, 0.46, t=0.10)
    fringe(g, 'F', 0.72, 1.34, 2.88, 3.56, 5, 0.40, t=0.10, ph=2)
    fringe(g, 'K', -0.72, 1.34, 2.88, 3.56, 5, 0.40, t=0.10, ph=4)
    fringe(g, 'N', 1.34, -0.72, 0.72, 3.56, 4, 0.30, t=0.08, ph=1)
    # fur on the upper arm
    fringe(g, 'S', 2.36, -0.42, 0.42, 5.06, 3, 0.36, t=0.08, ph=3)
    snowflake(g, 'S', 2.90, 0.0, 3.26, 0.16)
    if R.at(3):                                                                         # ice shards off the forearm
        crystal(g, (2.86, 3.70, -0.20), (3.30, 4.30, -0.40), 0.22, up=(0, 0, 1))
        crystal(g, (2.86, 3.40, 0.30), (3.18, 3.80, 0.46), 0.16, up=(0, 0, 1))


# ======================================================================== SHOULDERS (snow-capped pads + crystal clusters)
def shoulders(p, g, R):
    base.shoulders(g, R, shell=ARM, layers=2, skip=('crest',))
    # snow/fur cap draped over the pad
    g.b(FUR, 1.16, 2.92, 6.36, 6.78, -0.84, 0.84)
    fringe(g, 'F', 0.84, 1.16, 2.92, 6.38, 5, 0.40, t=0.10)
    fringe(g, 'S', 2.92, -0.84, 0.84, 6.38, 5, 0.46, t=0.10, ph=2)
    fringe(g, 'K', -0.84, 1.16, 2.92, 6.38, 5, 0.36, t=0.08, ph=4)
    # ice-crystal cluster growing from the cap (signature), dark collar + glow at the base
    g.b(D, 1.60, 2.50, 6.78, 6.86, -0.40, 0.36)
    g.neon(R.at(1), 'T', 6.86, 1.72, 2.38, -0.30, 0.26)
    crystal(g, (2.02, 6.80, -0.02), (2.12, 7.58, -0.10), 0.34)
    crystal(g, (2.42, 6.80, 0.20), (2.80, 7.30, 0.34), 0.24)
    if R.at(2):
        crystal(g, (1.62, 6.80, -0.26), (1.46, 7.24, -0.48), 0.22)
    if R.at(3):
        crystal(g, (2.50, 6.80, -0.36), (2.92, 7.12, -0.62), 0.18)
    # icicles under the pad rim
    for z in (-0.5, -0.1, 0.3, 0.66):
        g.spike(ICE, (3.04, 5.74, z), (3.04, 5.32 + 0.1 * (z > 0), z), 0.12, 0.12, up=(1, 0, 0))
    for x in (1.40, 1.90, 2.40):
        g.spike(ICE, (x, 5.74, 0.86), (x, 5.38, 0.86), 0.12, 0.12, up=(1, 0, 0))


# ======================================================================== REACTOR (cryo tank + ice axe + bedroll)
def reactor(p, g, R):
    base.reactor(g, R, shell=ARM)
    cx, cz = 0.10, -1.50
    octy(g, D, cx, cz, 3.74, 3.96, 0.34)
    octy(g, D, cx, cz, 5.14, 5.36, 0.34)
    octy(g, ARM, cx, cz, 5.36, 5.48, 0.24)
    octy(g, G if R.at(1) else ICE, cx, cz, 3.96, 5.14, 0.24)                             # cryo core
    for k in range(4):                                                                   # cage bars
        a = math.pi / 4 + k * math.pi / 2
        x, z = cx + 0.27 * math.cos(a), cz + 0.27 * math.sin(a)
        g.b(ARM, x - 0.05, x + 0.05, 3.96, 5.14, z - 0.05, z + 0.05)
    for y in (4.30, 4.80):                                                               # frost crust chunks
        g.b(ICE, cx - 0.30, cx + 0.10, y, y + 0.16, cz - 0.30, cz - 0.10)
    g.b(FUR, cx - 0.36, cx + 0.36, 5.48, 5.62, cz - 0.30, cz + 0.30)                      # snow on top
    # ice axe strapped on the left
    g.st(D, (-0.70, 3.60, -1.56), (-0.70, 5.90, -1.56), 0.12, 0.12)
    for y in (3.80, 4.00):
        g.b(ARM, -0.78, -0.62, y, y + 0.10, -1.64, -1.48)
    g.hull(ICE, [(-0.70, 5.70, -1.62), (-0.70, 5.70, -1.50), (-0.70, 5.96, -1.62), (-0.70, 5.96, -1.50),
                 (-1.16, 5.66, -1.58), (-1.16, 5.62, -1.54)])                             # pick
    g.b(ICE, -0.58, -0.38, 5.74, 5.92, -1.62, -1.50)                                      # adze
    g.b(D, -0.78, -0.62, 5.70, 5.96, -1.66, -1.46)
    # fur bedroll along the bottom + straps
    g.b(FUR, -0.94, 0.94, 3.50, 3.76, -1.76, -1.40)
    for x in (-0.50, 0.50):
        g.b(D, x - 0.06, x + 0.06, 3.46, 3.80, -1.80, -1.38)
    snowflake(g, 'K', -1.40, 0.62, 4.90, 0.18)
    g.neon(R.at(2), 'K', -1.40, 0.44, 0.80, 4.30, 4.34)


# ======================================================================== WINGS (ice-shard fan with fur root)
def wings(p, g, R):
    base.wing_root(g, R)
    hub = Vector((1.10, 5.66, -1.78))
    big = [(0.10, 2.38, 0.30), (0.58, 2.30, 0.28), (1.02, 1.90, 0.26), (1.40, 1.50, 0.22), (-0.48, 1.50, 0.22)]
    n = R.pick(2, 3, 4, 5)
    for (ang, L, w) in big[:n]:
        d = Vector((math.cos(ang), math.sin(ang), 0))
        a = hub + d * 0.30; b = hub + d * L
        crystal(g, tuple(a), tuple(b), w, 0.22)
        if R.at(2):                                                                      # glow vein on the back face
            g.st(G, tuple(a + d * 0.30 + Vector((0, 0, -0.13))), tuple(a + d * (L - 0.80) + Vector((0, 0, -0.13))),
                 w * 0.28, 0.03)
        g.b(ARM, *(sorted((a.x - 0.14, a.x + 0.14))), a.y - 0.14, a.y + 0.14, -1.92, -1.64)
    if R.at(3):                                                                          # small shards between
        for ang, L in ((0.34, 1.30), (0.80, 1.20), (1.22, 1.00)):
            d = Vector((math.cos(ang), math.sin(ang), 0))
            crystal(g, tuple(hub + d * 0.40 + Vector((0, 0, 0.06))), tuple(hub + d * L + Vector((0, 0, 0.06))), 0.16, 0.14)
    # fur tuft hub
    g.b(FUR, 0.86, 1.42, 5.30, 6.10, -1.98, -1.56)
    fringe(g, 'K', -1.98, 0.86, 1.42, 5.30, 3, 0.30, t=0.02)
    fringe(g, 'S', 1.42, -1.98, -1.56, 5.30, 2, 0.26, t=0.06)


# ======================================================================== CORE (cryo reactor, frozen heart, horn topper)
def core(p, g, R):
    import corebase
    def heart(g, R):
        g.hull(G, octprism(-0.72, 0.72, 0.30, 0.30))
        for k in range(6):                                                               # ice shards locking the heart
            a = k * math.pi / 3
            c = Vector((0.36 * math.cos(a), -0.40 + 0.16 * k, 0.36 * math.sin(a)))
            g.b(ICE, c.x - 0.10, c.x + 0.10, c.y - 0.14, c.y + 0.14, c.z - 0.10, c.z + 0.10)
        for y in (-0.50, 0.50):
            g.hull(D, octprism(y - 0.05, y + 0.05, 0.40, 0.40))
    corebase.reactor(g, R, body=ARM, heart=heart)
    # yeti horns + fur tuft on top
    g.b(FUR, -0.44, 0.44, 1.20, 1.36, -0.44, 0.44)
    g.chain(ICE, [(0.40, 1.30, 0.0), (0.66, 1.46, 0.0), (0.78, 1.76, 0.06), (0.62, 2.00, 0.12)], 0.14, 0.05,
            kinds=[ICE, ICE, ARM], sym=True)
    corebase.reactor_ring(g, R)
