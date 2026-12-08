# STD — "Standard Issue" line: the NON-THEMED (generic) components of gpu/motherboard/cpu/ram (legs/torso/head/arms).
# Read: clean factory-issue mech parts — off-white shells, steel sub-frames, graphite joints. No object theme, so they
# mix with every themed set. One design family per PC FORMAT, visual escalation by rarity level (Common..Legendary):
#   L0 Common     plain white/steel, no glow (eyes only)
#   L1 Uncommon   + extra panels, accent (rarity tint) stripes
#   L2 Rare       + accent trims, first neon slits
#   L3 Epic       + bigger silhouette (armour flares, gunmetal plates), more glow
#   L4 Legendary  + crest/fins, glow cores, biggest silhouette
# Formats:  legs  std=Walker  blower=Turbine  dual=Twin-fan heavy  compact=Scout
#           torso std=Frame   compact=Plated  extended=Heavy chest  mini=Light
#           head  std=Sentinel apu=Dome visor  pga=Fin-array  oem=Mono-slit
#           arms  std=Standard low=Bruiser    tall=Heat-spreader fins  sodimm=Lite
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone, disc, ring, octax, block_fist
from w5nlib import cyl, ringc, ball

THEME = {
    'name': 'std', 'core': 'cell',
    'colors': {'Body': (0.90, 0.91, 0.92), 'Body2': (0.58, 0.62, 0.67), 'Body3': (0.32, 0.36, 0.42),
               'Body4': (0.97, 0.60, 0.14), 'Dark': (0.13, 0.14, 0.16), 'Ring1': (0.90, 0.91, 0.92), 'Ring2': (0.58, 0.62, 0.67)},
}
W, ST, GM, ORG = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


class SR:
    """rarity context for the generic line: level 0..4 (Common..Legendary) mapped onto base/kitb tiers"""
    def __init__(self, rank):
        self.rank = rank; self.L = max(0, min(4, rank))
        self.t = (0, 0, 1, 2, 3)[self.L]

    def at(self, t):
        return self.t >= t

    def lv(self, n):
        return self.L >= n

    def pick(self, *vals):
        return vals[min(self.t, len(vals) - 1)]


def hz(g, face, pl, u0, u1, v0, v1, n):                                         # small safety-orange marker stripes
    g.hazard(face, pl, u0, u1, v0, v1, n, t=0.035, k1=ORG, k2=D)


def fan(g, c, r, t, axis='z', R=None, blades=6, rim=ST):
    """round fan: rim ring + dark well + blades (+ glowing hub from L2)"""
    ringc(g, rim, c, r * 0.80, r, t, axis=axis, n=12)
    s = 1 if axis in ('z', 'x') else 1
    off = lambda d: (c[0] + (d if axis == 'x' else 0), c[1] + (d if axis == 'y' else 0), c[2] + (d if axis == 'z' else 0))
    cyl(g, D, off(-t * 0.25), r * 0.82, t * 0.5, axis=axis, n=12)
    for i in range(blades):
        a = 2 * PI * i / blades
        p0 = (math.cos(a) * r * 0.22, math.sin(a) * r * 0.22); p1 = (math.cos(a + 0.5) * r * 0.74, math.sin(a + 0.5) * r * 0.74)
        def M(u, v, w):
            if axis == 'z': return (c[0] + u, c[1] + v, c[2] + w)
            if axis == 'x': return (c[0] + w, c[1] + v, c[2] + u)
            return (c[0] + u, c[1] + w, c[2] + v)
        g.st(ST if rim != ST else W, M(*p0, 0.0), M(*p1, 0.0), r * 0.16, t * 0.35, up=(1, 0, 0) if axis == 'x' else ((0, 1, 0) if axis == 'y' else (0, 0, 1)), flat=True)
    hub = G if (R and R.lv(2)) else A
    cyl(g, hub, off(t * 0.10), r * 0.24, t * 0.5, axis=axis, n=8)


# ==================================================================================================== LEGS (gpu)
def _knee_cap(g, R, k=ST, big=False):
    s = 1.25 if big else 1.0
    g.b(k, LX - 0.40 * s, LX + 0.40 * s, 1.78, 2.24, 0.44, 0.70)
    g.b(A if R.lv(1) else W, LX - 0.28 * s, LX + 0.28 * s, 1.86, 2.16, 0.70, 0.80)
    if R.lv(2):
        g.neon(True, 'F', 0.80, LX - 0.16, LX + 0.16, 1.98, 2.04, t=0.03)


def legs_walker(p, g, R):
    L = R.L
    def thigh(g, R):
        g.b(ST, LX - 0.60, LX + 0.60, 2.58, 2.66, -0.54, 0.54)
        if R.lv(1):
            g.f(A, 'S', LX + 0.58, -0.30, 0.30, 2.30, 2.40, 0, 0.05)
        if R.lv(3):                                                              # hip skirt plate
            g.b(GM, LX - 0.50, LX + 0.50, 2.30, 2.80, 0.60, 0.74)
            g.b(A, LX - 0.40, LX + 0.40, 2.34, 2.42, 0.74, 0.80)

    def knee(g, R):
        _knee_cap(g, R, k=GM if R.lv(3) else ST, big=R.lv(3))
        if R.lv(4):
            g.spike(A, (LX, 2.14, 0.80), (LX, 2.52, 1.04), 0.22, 0.14, up=(1, 0, 0))

    def shin(g, R):
        g.b(W, LX - 0.54, LX + 0.54, 1.10, 1.86, -0.50, 0.50)
        g.panel('F', 0.50, LX - 0.42, LX + 0.42, 1.18, 1.80, fk=D, ik=ST, d=0.06, rk=A if R.lv(1) else None,
                glow=(0.5, 0.10) if R.lv(2) else None)
        g.vent('S', LX + 0.54, -0.36, 0.36, 1.22, 1.74, 3 + (L >= 2), back=G if R.lv(3) else D)
        g.f(D, 'N', LX - 0.54, -0.30, 0.30, 1.20, 1.76, 0, 0.05)
        if R.lv(3):                                                              # epic+: big shin guard flare
            g.hull(GM, [(LX + sx * 0.56, y, z) for sx in (-1, 1) for (y, z) in ((1.14, 0.56), (1.86, 0.60), (1.86, 0.86), (1.30, 0.76))])
            g.b(A, LX - 0.46, LX + 0.46, 1.74, 1.82, 0.62, 0.90)
            g.neon(True, 'F', 0.78, LX - 0.08, LX + 0.08, 1.30, 1.68, t=0.03)
        if R.lv(4):                                                              # legendary: outer fins
            for y in (1.30, 1.56):
                g.b(GM, LX + 0.54, LX + 0.76, y, y + 0.16, -0.40, 0.30)
                g.b(A, LX + 0.76, LX + 0.80, y + 0.02, y + 0.14, -0.30, 0.20)

    def foot(g, R):
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.18, -0.92, 1.18)
        g.b(W, LX - 0.60, LX + 0.60, 0.18, 0.78, -0.82, 0.70)
        g.b(ST, LX - 0.56, LX + 0.56, 0.18, 0.56, 0.70, 1.12)                    # toe cap
        g.b(A if R.lv(1) else D, LX - 0.50, LX + 0.50, 0.56, 0.64, 0.70, 1.08)
        g.b(D, LX - 0.44, LX + 0.44, 0.18, 0.62, -1.02, -0.82)                   # heel
        g.rivets(ST, 'S', LX + 0.60, -0.60, 0.50, 0.48, 3, sz=0.08)
        if R.lv(2):
            g.neon(True, 'S', LX + 0.60, -0.70, 0.60, 0.66, 0.70, t=0.03)
        if R.lv(3):
            g.b(GM, LX - 0.62, LX + 0.62, 0.18, 0.40, 1.12, 1.30)
            g.b(D, LX - 0.30, LX + 0.30, 0.18, 0.46, -1.20, -1.00)
    leg(g, R, thigh=W, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def legs_turbine(p, g, R):                                                       # blower: single big side fan
    def thigh(g, R):
        g.b(ST, LX - 0.60, LX + 0.60, 2.20, 2.28, -0.54, 0.54)
        if R.lv(1):
            g.b(A, LX - 0.40, LX + 0.40, 2.62, 2.68, 0.52, 0.62)

    def knee(g, R):
        cyl(g, ST, (LX, 2.00, 0.0), 0.30, 1.10, axis='x', n=10)
        cyl(g, A if R.lv(1) else D, (LX, 2.00, 0.0), 0.16, 1.18, axis='x', n=8)
        g.b(W, LX - 0.30, LX + 0.30, 1.84, 2.18, 0.34, 0.58)

    def shin(g, R):
        octcol(g, W, LX, 0.0, 0.52, 1.10, 1.86, cut=0.32)
        g.b(ST, LX - 0.30, LX + 0.30, 1.16, 1.80, 0.46, 0.58)
        g.b(D, LX - 0.20, LX + 0.20, 1.24, 1.72, 0.58, 0.62)
        # blower fan on the outer side
        cyl(g, W, (LX + 0.56, 1.48, -0.02), 0.50, 0.22, axis='x', n=12)
        fan(g, (LX + 0.72, 1.48, -0.02), 0.44, 0.12, axis='x', R=R, blades=7, rim=A if R.lv(1) else ST)
        g.b(D, LX - 0.10, LX + 0.40, 1.14, 1.84, -0.62, -0.46)                   # exhaust duct at the back
        g.vent('K', -0.62, LX - 0.06, LX + 0.36, 1.20, 1.78, 3, back=G if R.lv(2) else D)
        if R.lv(2):
            g.neon(True, 'F', 0.62, LX - 0.06, LX + 0.06, 1.28, 1.68, t=0.03)

    def foot(g, R):
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.18, -0.86, 1.08)
        g.taper(W, (LX, 0.46, -0.70), (LX, 0.42, 0.60), 1.14, 0.60, 1.04, 0.48, up=(0, 1, 0))
        g.taper(ST, (LX, 0.34, 0.56), (LX, 0.28, 1.12), 1.04, 0.34, 0.86, 0.22, up=(0, 1, 0))
        g.b(A if R.lv(1) else D, LX - 0.46, LX + 0.46, 0.64, 0.72, -0.40, 0.30)
        if R.lv(2):
            g.neon(True, 'S', LX + 0.57, -0.40, 0.40, 0.40, 0.44, t=0.03)
    leg(g, R, thigh=W, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def legs_twin(p, g, R):                                                          # dual: heavy, two front fans
    L = R.L
    def thigh(g, R):
        g.b(GM if R.lv(3) else ST, LX - 0.66, LX + 0.66, 2.24, 2.70, -0.46, 0.46)
        g.b(A if R.lv(1) else D, LX - 0.66, LX + 0.66, 2.44, 2.50, 0.46, 0.50) if False else None
        g.f(A if R.lv(1) else D, 'S', LX + 0.66, -0.30, 0.30, 2.40, 2.54, 0, 0.05)

    def knee(g, R):
        g.b(W, LX - 0.56, LX + 0.56, 1.80, 2.20, -0.40, 0.56)
        g.b(ST, LX - 0.44, LX + 0.44, 1.84, 2.16, 0.56, 0.72)
        g.b(A if R.lv(1) else D, LX - 0.34, LX + 0.34, 1.94, 2.06, 0.72, 0.78)
        if R.lv(3):
            g.hull(GM, [(LX + sx * 0.40, y, z) for sx in (-1, 1) for (y, z) in ((1.86, 0.72), (2.30, 0.72), (2.44, 0.98), (2.0, 0.92))])

    def shin(g, R):
        g.b(W, LX - 0.66, LX + 0.66, 1.10, 1.86, -0.56, 0.56)
        g.b(D, LX - 0.62, LX + 0.62, 1.12, 1.84, 0.56, 0.60)
        for sx in (-1, 1):                                                       # twin fans, front
            fan(g, (LX + sx * 0.31, 1.48, 0.64), 0.29, 0.10, axis='z', R=R, blades=6, rim=A if R.lv(2) else ST)
        for x in (LX + 0.66, ):
            g.piston((x + 0.06, 1.84, -0.18), (x + 0.06, 1.12, -0.24), 0.14)
            g.piston((x + 0.06, 1.84, 0.26), (x + 0.06, 1.12, 0.20), 0.12)
        g.vent('N', LX - 0.66, -0.40, 0.40, 1.20, 1.76, 3, back=G if R.lv(3) else D)
        g.b(ST, LX - 0.60, LX + 0.60, 1.10, 1.20, -0.66, -0.56)
        if R.lv(3):                                                              # epic: side armour skirts
            g.b(GM, LX + 0.66, LX + 0.80, 1.20, 1.80, -0.50, 0.10)
            g.neon(True, 'S', LX + 0.80, -0.40, 0.0, 1.50, 1.54, t=0.03)

    def foot(g, R):
        g.b(D, LX - 0.74, LX + 0.74, 0.0, 0.20, -0.96, 1.20)
        g.b(W, LX - 0.68, LX + 0.68, 0.20, 0.78, -0.86, 0.50)
        for sx in (-1, 1):                                                       # split double toe
            x0 = LX + sx * 0.36
            g.b(ST, x0 - 0.30, x0 + 0.30, 0.20, 0.58, 0.50, 1.16)
            g.b(A if R.lv(1) else D, x0 - 0.24, x0 + 0.24, 0.58, 0.64, 0.56, 1.08)
        g.b(D, LX - 0.50, LX + 0.50, 0.20, 0.64, -1.06, -0.86)
        g.rivets(ST, 'S', LX + 0.68, -0.60, 0.30, 0.50, 3, sz=0.08)
        if R.lv(2):
            g.neon(True, 'F', 1.16, LX - 0.54, LX - 0.18, 0.40, 0.44, t=0.03)
            g.neon(True, 'F', 1.16, LX + 0.18, LX + 0.54, 0.40, 0.44, t=0.03)
    leg(g, R, thigh=W, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def legs_scout(p, g, R):                                                         # compact: slim, exposed piston
    def thigh(g, R):
        g.b(ST, LX - 0.60, LX + 0.60, 2.14, 2.22, -0.54, 0.54)

    def knee(g, R):
        cyl(g, D, (LX, 2.00, 0.0), 0.26, 0.96, axis='x', n=10)
        g.b(W, LX - 0.28, LX + 0.28, 1.88, 2.18, 0.30, 0.56)
        g.b(A if R.lv(1) else ST, LX - 0.18, LX + 0.18, 1.94, 2.12, 0.56, 0.62)

    def shin(g, R):
        g.b(ST, LX - 0.22, LX + 0.22, 1.10, 1.86, -0.30, 0.10)                   # slim strut
        g.b(W, LX - 0.40, LX + 0.40, 1.30, 1.84, -0.52, -0.10)                   # calf pod
        g.vent('K', -0.52, LX - 0.30, LX + 0.30, 1.36, 1.78, 3, back=G if R.lv(2) else D)
        g.piston((LX, 1.84, 0.30), (LX, 1.10, 0.34), 0.20)                       # exposed piston at the front
        g.b(W, LX - 0.34, LX + 0.34, 1.10, 1.30, -0.40, 0.42)
        g.f(D, 'S', LX + 0.40, -0.44, -0.18, 1.38, 1.76, 0, 0.04)
        g.hull(W, [(LX + sx * 0.30, y, z) for sx in (-1, 1) for (y, z) in ((1.30, 0.52), (1.86, 0.62), (1.86, 0.74), (1.40, 0.66))])
        g.b(A if R.lv(1) else ST, LX - 0.22, LX + 0.22, 1.70, 1.78, 0.66, 0.76)

    def foot(g, R):
        g.b(D, LX - 0.54, LX + 0.54, 0.0, 0.16, -0.70, 0.96)
        g.b(W, LX - 0.48, LX + 0.48, 0.16, 0.70, -0.62, 0.46)
        g.taper(ST, (LX, 0.34, 0.42), (LX, 0.24, 1.00), 0.92, 0.36, 0.76, 0.20, up=(0, 1, 0))
        g.b(A if R.lv(1) else D, LX - 0.40, LX + 0.40, 0.70, 0.76, -0.50, 0.36)
        g.b(D, LX - 0.30, LX + 0.30, 0.16, 0.52, -0.78, -0.62)
    leg(g, R, thigh=W, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


# ==================================================================================================== TORSO (motherboard)
def _belt(g, R):
    g.b(ST, -1.06, 1.06, 3.90, 4.00, -0.86, 0.66)
    if R.lv(1):
        g.b(A, -0.52, 0.52, 3.86, 4.04, 0.62, 0.70)


def torso_frame(p, g, R):                                                        # std
    base.torso(g, R, shell=W, chest=ST, belly=ST)
    _belt(g, R)
    g.rivets(ST, 'F', 0.62, -0.50, 0.50, 5.52, 4, sz=0.07)
    if R.lv(1):                                                                  # collar side plates
        g.b(ST, 0.36, 0.86, 5.74, 5.96, 0.20, 0.50, sym=True)
    if R.lv(2):
        hz(g, 'F', 0.80, -0.30, 0.30, 2.66, 2.76, 4)
    if R.lv(3):                                                                  # epic: armoured pecs flare outward
        for sx in (-1, 1):
            x0, x1 = sorted((sx * 0.70, sx * 1.50))
            g.hull(GM, [(x, y, z) for x in (x0, x1) for (y, z) in ((4.62, 0.86), (5.70, 0.86), (5.70, 1.04), (4.80, 1.00))])
        g.neon(True, 'F', 1.04, 0.86, 1.30, 5.58, 5.62, t=0.03, sym=True)
    if R.lv(4):                                                                  # legendary: collar crest + side glow cells
        g.b(GM, -0.70, 0.70, 5.96, 6.08, -1.00, -0.66)
        for sx in (-1, 1):
            g.b(GM, sx * 0.56 - 0.12, sx * 0.56 + 0.12, 5.96, 6.40, -1.00, -0.76)
            g.b(A, sx * 0.56 - 0.06, sx * 0.56 + 0.06, 6.40, 6.46, -0.96, -0.80)
        g.b(G, -1.00, 1.00, 4.14, 4.20, 0.62, 0.66)


def torso_plated(p, g, R):                                                       # compact: flat armour plates, heatsink belly
    base.torso(g, R, shell=W, chest=W, belly=ST, skip=('pecs', 'abs'))
    g.b(D, -0.82, 0.82, 3.30, 3.96, -0.55, 0.45)
    for i in range(5):                                                           # heatsink fins on the abdomen
        y = 3.36 + i * 0.12
        g.b(ST, -0.74, 0.74, y, y + 0.07, 0.45, 0.62)
    if R.lv(2):
        g.f(G, 'F', 0.45, -0.70, 0.70, 3.42, 3.88, 0, 0.02)
    for sx in (-1, 1):                                                           # flat chest plates with a bevel line
        x0, x1 = sorted((sx * 0.68, sx * 1.46))
        g.b(ST, x0, x1, 4.66, 5.70, 0.70, 0.82)
        g.b(W, x0 + 0.06 if sx > 0 else x0, x1 if sx > 0 else x1 - 0.06, 4.72, 5.64, 0.82, 0.90)
        g.b(A if R.lv(1) else D, (sx * 0.80 if sx > 0 else sx * 1.34), (sx * 1.34 if sx > 0 else sx * 0.80), 4.82, 4.90, 0.90, 0.94)
    g.rivets(D, 'F', 0.90, 0.80, 1.34, 5.52, 3, sz=0.06, sym=True)
    _belt(g, R)
    if R.lv(2):
        g.neon(True, 'F', 0.90, 0.90, 1.24, 5.18, 5.22, t=0.03, sym=True)


def torso_heavy(p, g, R):                                                        # extended: deep chest + hip armour
    L = R.L
    base.torso(g, R, shell=W, chest=ST, belly=ST)
    _belt(g, R)
    dz = 0.10 + 0.06 * min(L, 3)
    for sx in (-1, 1):                                                           # big chest armour block
        x0, x1 = sorted((sx * 0.66, sx * 1.50))
        g.hull(W if L < 3 else GM, [(x, y, z) for x in (x0, x1) for (y, z) in ((4.56, 0.84), (5.74, 0.84), (5.74, 1.0 + dz), (4.70, 0.96 + dz))])
        g.b(A if R.lv(1) else ST, x0 + 0.08, x1 - 0.08, 5.58, 5.66, 1.0, 1.04 + dz)
    g.b(ST, -0.58, 0.58, 5.76, 6.06, 0.30, 0.66)                                 # gorget / neck guard
    g.b(D, -0.48, 0.48, 5.80, 6.02, 0.66, 0.70)
    for sx in (-1, 1):                                                           # hip armour flaps (in front of the thighs)
        x0, x1 = sorted((sx * 0.30, sx * 1.12))
        g.hull(ST, [(x, y, z) for x in (x0, x1) for (y, z) in ((2.50, 0.84), (3.20, 0.70), (3.20, 0.84), (2.56, 0.98))])
        g.b(A if R.lv(1) else D, x0 + 0.10, x1 - 0.10, 2.56, 2.62, 0.92, 1.00)
    g.b(ST, 1.40, 1.56, 4.10, 4.60, -0.70, 0.50, sym=True)                       # lats
    if R.lv(2):
        g.neon(True, 'S', 1.56, -0.50, 0.30, 4.30, 4.34, t=0.03, sym=True)
        hz(g, 'T', 6.06, -0.50, 0.50, 0.34, 0.50, 4)
    if R.lv(3):                                                                  # epic: back exhaust stacks
        for sx in (-1, 1):
            cyl(g, GM, (sx * 0.80, 5.62, -1.06), 0.16, 0.70, axis='y', n=8)
            cyl(g, G, (sx * 0.80, 6.00, -1.06), 0.10, 0.06, axis='y', n=8)


def torso_light(p, g, R):                                                        # mini: open frame, minimal plating
    base.torso(g, R, shell=W, chest=W, belly=ST, skip=('pecs',))
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.38))
        g.b(ST, x0, x1, 5.00, 5.60, 0.70, 0.80)
        g.b(D, x0 + 0.08, x1 - 0.08, 5.10, 5.18, 0.80, 0.83, flat=True)
        g.b(D, x0 + 0.08, x1 - 0.08, 5.26, 5.34, 0.80, 0.83, flat=True)
    g.b(ST, -1.06, 1.06, 3.90, 4.00, -0.86, 0.66)


# ==================================================================================================== HEAD (cpu)
def _ears(g, R, w, y=6.66, k=ST):
    for sx in (-1, 1):
        cyl(g, k, (sx * (w + 0.08), y, -0.02), 0.24, 0.16, axis='x', n=8)
        cyl(g, A if R.lv(1) else D, (sx * (w + 0.16), y, -0.02), 0.12, 0.06, axis='x', n=8)


def head_sentinel(p, g, R):                                                      # std
    L = R.L
    base.neck(g, R)
    g.b(W, -0.64, 0.64, 6.12, 7.20, -0.62, 0.56)
    g.b(ST, -0.68, 0.68, 6.90, 7.30, -0.66, 0.60)                               # brow / helmet cap
    g.b(W, -0.54, 0.54, 7.30, 7.40, -0.54, 0.46)
    g.b(D, -0.56, 0.56, 6.52, 6.84, 0.56, 0.64)                                  # visor band
    g.b('Eyes', -0.46, 0.46, 6.60, 6.74, 0.62, 0.68)
    g.b(ST, -0.40, 0.40, 6.16, 6.40, 0.56, 0.64)                                  # mouth guard
    for x in (-0.24, 0.0, 0.24):
        g.b(D, x - 0.05, x + 0.05, 6.20, 6.36, 0.64, 0.66, flat=True)
    _ears(g, R, 0.64)
    g.vent('K', -0.62, -0.40, 0.40, 6.30, 6.86, 3, back=G if R.lv(2) else D)
    if R.lv(1):
        g.b(A, -0.70, 0.70, 6.88, 6.94, -0.68, 0.62)
    if R.lv(2):                                                                   # antenna
        g.st(D, (0.46, 7.30, -0.30), (0.56, 7.86, -0.40), 0.05, 0.05)
        ball(g, G, (0.56, 7.88, -0.40), 0.07, n=6)
    if R.lv(3):                                                                   # crest fin
        g.hull(GM, [(x, y, z) for x in (-0.07, 0.07) for (y, z) in ((7.40, 0.36), (7.40, -0.50), (7.80, -0.62), (7.62, 0.30))])
        g.b(A, -0.10, 0.10, 7.40, 7.50, -0.54, 0.40)
    if R.lv(4):                                                                   # cheek guards + twin side fins
        for sx in (-1, 1):
            g.hull(GM, [(sx * x, y, z) for x in (0.68, 0.80) for (y, z) in ((6.20, 0.50), (6.86, 0.56), (7.10, -0.30), (6.20, -0.20))])
            g.hull(A, [(sx * x, y, z) for x in (0.62, 0.72) for (y, z) in ((7.20, -0.30), (7.30, 0.20), (7.70, -0.60))])
        g.neon(True, 'F', 0.60, -0.62, 0.62, 6.94, 6.97, t=0.02)


def head_dome(p, g, R):                                                          # apu: rounded dome, wraparound visor
    base.neck(g, R)
    octcol(g, W, 0.0, -0.04, 0.66, 6.12, 6.98, rz=0.62, cut=0.34)
    octcone(g, W, 0.0, -0.04, 0.66, 0.40, 6.98, 7.42, cut=0.34)
    octcol(g, ST, 0.0, -0.04, 0.70, 6.10, 6.22, rz=0.66, cut=0.34)
    # wraparound visor: front + angled cheeks
    g.b(D, -0.50, 0.50, 6.50, 6.88, 0.56, 0.66)
    g.b('Eyes', -0.42, 0.42, 6.58, 6.80, 0.64, 0.70)
    for sx in (-1, 1):
        g.hull(D, [(sx * x, y, z) for (x, z) in ((0.50, 0.66), (0.50, 0.56), (0.70, 0.20), (0.62, 0.20)) for y in (6.50, 6.88)])
        g.hull('Eyes', [(sx * x, y, z) for (x, z) in ((0.48, 0.66), (0.66, 0.24), (0.62, 0.20), (0.46, 0.62)) for y in (6.58, 6.80)])
    g.b(ST, -0.08, 0.08, 7.0, 7.48, -0.10, 0.50)                                 # center ridge
    g.vent('K', -0.66, -0.30, 0.30, 6.30, 6.80, 3, back=G if R.lv(2) else D)
    if R.lv(1):
        g.b(A, -0.10, 0.10, 7.30, 7.50, -0.20, 0.30)
        octcol(g, A, 0.0, -0.04, 0.68, 6.96, 7.02, rz=0.64, cut=0.34)
    if R.lv(2):
        ball(g, G, (0.0, 7.46, -0.10), 0.08, n=6)
    if R.lv(3):                                                                   # halo ring fin behind the dome
        ringc(g, GM, (0.0, 7.00, -0.62), 0.58, 0.72, 0.10, axis='z', n=12)
        g.b(GM, -0.06, 0.06, 6.40, 6.66, -0.66, -0.58)
        g.neon(True, 'K', -0.68, -0.20, 0.20, 7.64, 7.70, t=0.03)
    if R.lv(4):
        for sx in (-1, 1):
            g.hull(GM, [(sx * x, y, z) for x in (0.60, 0.74) for (y, z) in ((6.30, 0.20), (6.90, 0.10), (7.50, -0.50), (6.40, -0.40))])


def head_array(p, g, R):                                                         # pga: box head with fin array crest
    L = R.L
    base.neck(g, R)
    g.b(W, -0.66, 0.66, 6.12, 7.06, -0.62, 0.58)
    g.b(D, -0.70, 0.70, 7.02, 7.10, -0.66, 0.62)
    # twin round optics
    g.b(D, -0.56, 0.56, 6.46, 6.92, 0.58, 0.62)
    for sx in (-1, 1):
        cyl(g, ST, (sx * 0.28, 6.69, 0.64), 0.20, 0.08, axis='z', n=10)
        cyl(g, 'Eyes', (sx * 0.28, 6.69, 0.68), 0.12, 0.06, axis='z', n=8)
    g.b(ST, -0.44, 0.44, 6.18, 6.36, 0.58, 0.66)
    # fin array (CPU pin grid as heat fins)
    n = (4, 5, 5, 6, 7)[L]
    h = 0.30 + 0.06 * L
    for i in range(n):
        x = -0.50 + 1.0 * i / (n - 1)
        g.b(ST if i % 2 == 0 else W, x - 0.05, x + 0.05, 7.10, 7.10 + h - (0.08 if i in (0, n - 1) else 0), -0.50, 0.40)
    g.b(D, -0.58, 0.58, 7.10, 7.16, -0.54, 0.44)
    _ears(g, R, 0.66, y=6.62, k=W)
    g.vent('K', -0.62, -0.40, 0.40, 6.30, 6.86, 3, back=G if R.lv(2) else D)
    if R.lv(1):
        g.b(A, -0.68, 0.68, 6.96, 7.02, 0.56, 0.62)
    if R.lv(2):
        g.f(G, 'T', 7.16, -0.48, 0.48, 0.40, 0.44, 0, 0.03)
    if R.lv(3):
        for sx in (-1, 1):
            g.b(A, sx * 0.64 - 0.04, sx * 0.64 + 0.04, 7.10, 7.10 + h * 0.8, -0.40, 0.30)


def head_mono(p, g, R):                                                          # oem: plain box, mono slit
    base.neck(g, R)
    g.b(W, -0.60, 0.60, 6.12, 7.10, -0.60, 0.56)
    g.b(ST, -0.64, 0.64, 7.04, 7.16, -0.64, 0.60)
    g.b(D, -0.48, 0.48, 6.58, 6.78, 0.56, 0.62)
    g.b('Eyes', -0.36, 0.36, 6.63, 6.73, 0.60, 0.66)
    g.b(ST, -0.30, 0.30, 6.20, 6.34, 0.56, 0.62)
    for sx in (-1, 1):
        g.b(ST, sx * 0.60 - (0.12 if sx < 0 else 0), sx * 0.60 + (0.12 if sx > 0 else 0), 6.44, 6.88, -0.24, 0.24)
    g.vent('K', -0.60, -0.36, 0.36, 6.30, 6.86, 3)


# ==================================================================================================== ARMS (ram)
def arms_standard(p, g, R):                                                      # std
    def upper(g, R):
        g.b(ST, 1.56, 2.40, 4.80, 4.90, -0.44, 0.44)
        if R.lv(3):                                                              # epic: upper-arm guard
            g.b(GM, 2.36, 2.50, 4.36, 5.02, -0.40, 0.40)
            g.b(A, 2.50, 2.54, 4.50, 4.88, -0.20, 0.20)

    def elbow(g, R):
        g.b(ST, 1.80, 2.18, 3.92, 4.34, -0.60, -0.40)
        g.b(A if R.lv(1) else D, 1.86, 2.12, 3.98, 4.28, -0.68, -0.60)

    def fore(g, R):
        g.b(W, 1.44, 2.74, 2.84, 3.96, -0.60, 0.60)
        g.f(ST, 'S', 2.74, -0.50, 0.50, 2.94, 3.86, 0, 0.08)
        g.panel('F', 0.60, 1.56, 2.62, 2.96, 3.84, fk=D, ik=ST, d=0.06, rk=A if R.lv(1) else None,
                glow=(0.5, 0.12) if R.lv(2) else None)
        g.vent('K', -0.60, 1.60, 2.58, 3.00, 3.80, 3, back=G if R.lv(2) else D)
        if R.lv(1):
            g.f(A, 'S', 2.82, -0.34, 0.34, 3.30, 3.40, 0, 0.04)
        if R.lv(2):
            g.neon(True, 'S', 2.82, -0.06, 0.06, 3.02, 3.78, t=0.03)
        if R.lv(3):                                                              # epic: gauntlet flare
            g.hull(GM, [(x, y, z) for z in (-0.64, 0.64) for (x, y) in ((2.74, 3.00), (2.74, 3.96), (3.00, 4.06), (2.96, 3.10))])
            g.b(A, 2.98, 3.06, 3.20, 3.90, -0.30, 0.30)
        if R.lv(4):
            g.spike(A, (2.0, 4.12, -0.70), (2.0, 4.40, -1.10), 0.24, 0.18, up=(1, 0, 0))
    arm(g, R, upper=W, fore=fore, fist=lambda g, R: block_fist(g, R, shell=W, knuckle=A if R.lv(1) else ST),
        elbow=elbow, upper_deco=upper)


def arms_bruiser(p, g, R):                                                       # low: wide low-profile ribbed gauntlet
    def upper(g, R):
        g.b(ST, 1.56, 2.40, 4.60, 4.70, -0.44, 0.44)

    def fore(g, R):
        g.b(W, 1.36, 2.84, 2.90, 3.90, -0.70, 0.70)
        for i in range(4):                                                       # horizontal ribs
            y = 3.00 + i * 0.22
            g.b(ST, 1.32, 2.88, y, y + 0.10, -0.74, 0.74)
        g.b(A if R.lv(1) else D, 1.50, 2.70, 3.86, 3.96, -0.66, 0.66)
        if R.lv(2):
            g.neon(True, 'F', 0.74, 1.60, 2.60, 3.12, 3.16, t=0.03)
            g.neon(True, 'S', 2.88, -0.50, 0.50, 3.56, 3.60, t=0.03)

    def elbow(g, R):
        g.b(W, 1.70, 2.28, 3.90, 4.36, -0.62, -0.38)

    def fist(g, R):                                                              # big wide fist
        g.b(D, 1.34, 2.84, 2.36, 2.74, -0.70, 0.70)
        g.b(D, 1.34, 2.84, 1.84, 2.40, -0.70, -0.10)
        for i in range(4):
            x0 = 1.36 + i * 0.37
            g.b(W, x0, x0 + 0.34, 1.80, 2.42, -0.12, 0.72)
            g.b(A if R.lv(1) else ST, x0 + 0.03, x0 + 0.31, 2.16, 2.42, 0.72, 0.82)
        g.b(W, 1.20, 1.36, 1.98, 2.54, -0.02, 0.50)
    arm(g, R, upper=W, fore=fore, fist=fist, elbow=elbow, upper_deco=upper)


def arms_spreader(p, g, R):                                                      # tall: RAM heat-spreader fins on the forearm
    L = R.L
    def upper(g, R):
        g.b(ST, 1.56, 2.40, 4.80, 4.90, -0.44, 0.44)

    def elbow(g, R):
        g.b(ST, 1.80, 2.18, 3.92, 4.34, -0.62, -0.40)

    def fore(g, R):
        g.b(W, 1.48, 2.62, 2.84, 3.96, -0.56, 0.56)
        g.panel('F', 0.56, 1.58, 2.52, 2.96, 3.84, fk=D, ik=ST, d=0.05)
        # stepped heat-spreader fins along the outer side, rising past the elbow
        top = 4.55 + 0.08 * L
        nf = 3 if L < 3 else 4
        for i in range(nf):
            x = 2.62 + i * 0.13
            k = (ST, W, A if R.lv(1) else ST, W)[i]
            prof = [(-0.56, 2.90), (0.56, 2.90), (0.56, top - 0.30 - i * 0.12), (0.10, top - i * 0.12), (-0.40, top - 0.10 - i * 0.12), (-0.56, top - 0.40 - i * 0.12)]
            g.hull(k, [(xx, y, z) for xx in (x, x + 0.10) for (z, y) in prof])
        if R.lv(2):
            g.f(G, 'S', 2.62 + nf * 0.12 - 0.04, -0.40, 0.40, 3.10, 3.14, 0, 0.03)
            g.neon(True, 'F', 0.56, 2.66, 2.66 + nf * 0.12 - 0.06, 3.0, top - 0.50, t=0.03)
        if R.lv(3):
            g.b(GM, 1.40, 2.62, 3.96, 4.06, -0.60, 0.60)
    arm(g, R, upper=W, fore=fore, fist=lambda g, R: block_fist(g, R, shell=W, knuckle=A if R.lv(1) else ST),
        elbow=elbow, upper_deco=upper)


def arms_lite(p, g, R):                                                          # sodimm: slim forearm, small hand
    def fore(g, R):
        octcol(g, W, 2.09, 0.0, 0.46, 2.84, 3.96)
        g.b(ST, 1.66, 2.52, 3.40, 3.80, 0.40, 0.52)
        g.b(D, 1.72, 2.46, 3.50, 3.70, 0.52, 0.55, flat=True)
        g.piston((2.60, 3.92, 0.0), (2.60, 2.90, 0.0), 0.12)

    def fist(g, R):
        g.b(D, 1.60, 2.58, 2.36, 2.72, -0.44, 0.44)
        for i in range(3):
            x0 = 1.62 + i * 0.32
            g.b(W, x0, x0 + 0.30, 1.92, 2.40, -0.08, 0.46)
        g.b(W, 1.50, 1.62, 2.06, 2.50, 0.0, 0.36)
    arm(g, R, upper=W, fore=fore, fist=fist)


def _scaled(fn, k=1.10, pivot=6.0):
    def w(p, g, R):
        fn(p, g, R)
        xform(p, k, (0.0, pivot * (1 - k), 0.0))
    return w


# ==================================================================================================== dispatch
FORMAT_FN = {
    ('legs', 'std'): legs_walker, ('legs', 'blower'): legs_turbine, ('legs', 'dual'): legs_twin, ('legs', 'compact'): legs_scout,
    ('torso', 'std'): torso_frame, ('torso', 'compact'): torso_plated, ('torso', 'extended'): torso_heavy, ('torso', 'mini'): torso_light,
    ('head', 'std'): _scaled(head_sentinel), ('head', 'apu'): _scaled(head_dome), ('head', 'pga'): _scaled(head_array), ('head', 'oem'): _scaled(head_mono),
    ('arms', 'std'): arms_standard, ('arms', 'low'): arms_bruiser, ('arms', 'tall'): arms_spreader, ('arms', 'sodimm'): arms_lite,
}
