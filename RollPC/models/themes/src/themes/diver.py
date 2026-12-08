# DIVER — Segfault components (rank 19, tier 3), Segfault core (Fusion reactor with a mini diving helmet inside)
# Read: old brass deep-sea diver (Mark V). Round brass helmet with a caged front porthole + side ports + gooseneck
# valve, brass corselet with wing-nut bolts, canvas suit, lead chest weights, heavy lead boots with brass toes,
# depth-gauge forearms, red handwheel valves on the pads, twin air tanks with hoses on the back,
# ducted underwater-scooter thrusters as wings (tier 3: big silhouette, bubbles, neon).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w2clib import cyl, ring
from w3dlib import porthole, prop

THEME = {
    'name': 'diver', 'core': 'reactor',
    'colors': {'Body': (0.88, 0.62, 0.20), 'Body2': (0.70, 0.64, 0.50), 'Body3': (0.78, 0.20, 0.16),
               'Body4': (0.40, 0.84, 0.92), 'Dark': (0.10, 0.11, 0.13), 'Ring1': (0.88, 0.62, 0.20)},
}
BRASS, CANVAS, RED, GLASS = 'Body', 'Body2', 'Body3', 'Body4'


def wingnut(g, c, axis='z', s=1.0):
    x, y, z = c
    cyl(g, BRASS, c, 0.07 * s, 0.10 * s, axis, n=6)
    if axis == 'z':
        g.b(BRASS, x - 0.16 * s, x + 0.16 * s, y - 0.04 * s, y + 0.04 * s, z, z + 0.08 * s)
    elif axis == 'x':
        g.b(BRASS, x, x + 0.08 * s, y - 0.04 * s, y + 0.04 * s, z - 0.16 * s, z + 0.16 * s)
    else:
        g.b(BRASS, x - 0.16 * s, x + 0.16 * s, y, y + 0.08 * s, z - 0.04 * s, z + 0.04 * s)


def handwheel(g, c, r, axis='y', kind=RED):
    ring(g, kind, c, r * 0.78, r, 0.08, axis, n=10)
    for k in range(3):
        a = k * math.pi / 3
        if axis == 'y':
            g.ob(kind, c, (r * 0.85, 0.03, 0.04), rot=(0, a, 0))
        else:
            g.ob(kind, c, (0.04, r * 0.85, 0.03), rot=(0, 0, a) if axis == 'z' else (a, 0, 0))
    cyl(g, BRASS, c, r * 0.22, 0.14, axis, n=6)


def bubbles(g, pts):
    for (x, y, z, s) in pts:
        g.vsphere(GLASS, (x, y, z), (s, s, s), n=2)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, CANVAS, LX, 0.0, 0.62, 1.10, 1.86)
        for y in (1.20, 1.66):                                                         # lacing bands
            ring(g, D, (LX, y, 0.0), 0.58, 0.68, 0.08, 'y', n=8)
        for y in (1.30, 1.42, 1.54):                                                   # rope lacing on the front
            g.st(D, (LX - 0.20, y, 0.64), (LX + 0.20, y + 0.10, 0.64), 0.05, 0.04)
        g.neon(R.at(3), 'S', LX + 0.64, -0.40, 0.40, 1.42, 1.46, t=0.03)

    def foot(g, R):                                                                    # lead boot, brass toe, straps
        g.b(D, LX - 0.70, LX + 0.70, 0.0, 0.30, -0.98, 1.32)
        g.b(RED, LX - 0.60, LX + 0.60, 0.30, 0.86, -0.88, 0.64)                        # leather upper (red-brown)
        g.b(BRASS, LX - 0.62, LX + 0.62, 0.30, 0.68, 0.62, 1.28)
        g.b(BRASS, LX - 0.50, LX + 0.50, 0.68, 0.78, 0.62, 1.10)
        for z in (-0.40, 0.20):
            g.b(D, LX - 0.64, LX + 0.64, 0.44, 0.56, z - 0.08, z + 0.08)
            g.b(BRASS, LX + 0.62, LX + 0.68, 0.42, 0.58, z - 0.06, z + 0.06)
        g.rivets(D, 'F', 1.28, LX - 0.46, LX + 0.46, 0.50, 4, sz=0.07)
        g.neon(R.at(1), 'F', 1.32, LX - 0.50, LX + 0.50, 0.12, 0.17, t=0.03)
        g.neon(R.at(3), 'S', LX + 0.70, -0.90, 1.20, 0.18, 0.22, t=0.03)

    def thigh(g, R):
        if R.at(2):                                                                    # dive knife on the outer thigh
            g.b(D, LX + 0.62, LX + 0.76, 2.10, 2.72, -0.16, 0.16)
            g.b(BRASS, LX + 0.62, LX + 0.78, 2.66, 2.82, -0.20, 0.20)
            g.b(D, LX + 0.64, LX + 0.74, 2.82, 3.02, -0.08, 0.08)
            g.b(BRASS, LX + 0.62, LX + 0.78, 2.22, 2.30, -0.18, 0.18)

    def knee(g, R):
        cyl(g, BRASS, (LX, 2.00, 0.52), 0.30, 0.14, 'z', n=8)
        cyl(g, D, (LX, 2.00, 0.60), 0.16, 0.06, 'z', n=8)
        g.b(G if R.at(2) else A, LX - 0.06, LX + 0.06, 1.94, 2.06, 0.62, 0.66)
    leg(g, R, thigh=CANVAS, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=CANVAS, chest=BRASS, belly=CANVAS, skip=('pecs', 'abs'))
    # brass corselet (breastplate) over the upper chest, bolt ring with wing nuts
    g.b(BRASS, -1.50, 1.50, 5.24, 5.96, -0.94, 0.84)
    g.b(BRASS, -1.20, 1.20, 5.96, 6.06, -0.70, 0.60)
    g.b(D, -1.54, 1.54, 5.20, 5.28, -0.98, 0.88)
    for x in (-1.28, -0.86, -0.40, 0.40, 0.86, 1.28):
        wingnut(g, (x, 5.56, 0.84), 'z', 0.9)
    g.b(BRASS, 0.74, 1.46, 4.40, 5.24, 0.70, 0.80, sym=True)                         # brass breast plates
    g.rivets(D, 'F', 0.80, 0.84, 1.38, 4.52, 3, sz=0.07, sym=True)
    # lead chest weight (front, below the bay) on brass hooks
    g.b(D, -0.86, 0.86, 3.30, 3.96, 0.45, 0.66)
    g.b(D, -0.62, 0.62, 3.40, 3.86, 0.66, 0.74)
    for sx in (-1, 1):
        g.b(BRASS, sx * 0.70 - 0.06, sx * 0.70 + 0.06, 3.86, 4.06, 0.62, 0.72)
    g.f(BRASS, 'F', 0.74, -0.40, 0.40, 3.56, 3.70, 0, 0.04)
    g.neon(R.at(1), 'F', 0.74, -0.56, 0.56, 3.46, 3.49, t=0.03)
    g.neon(R.at(3), 'F', 0.74, -0.56, 0.56, 3.77, 3.80, t=0.03)
    # air hose port (left chest) with red valve
    cyl(g, BRASS, (1.12, 4.20, 0.74), 0.16, 0.22, 'z', n=8)
    handwheel(g, (1.12, 4.20, 0.90), 0.18, 'z')


def head(p, g, R):
    base.neck(g, R)
    # breastplate collar with bolts
    octcol(g, BRASS, 0.0, 0.0, 0.70, 6.06, 6.24, rz=0.66)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        g.b(D, 0.70 * math.cos(a) - 0.05, 0.70 * math.cos(a) + 0.05, 6.20, 6.30, 0.66 * math.sin(a) - 0.05, 0.66 * math.sin(a) + 0.05)
    # helmet bonnet: stacked octagonal bands (reads round)
    for (y0, y1, r) in ((6.24, 6.42, 0.80), (6.42, 7.40, 0.94), (7.40, 7.66, 0.82), (7.66, 7.84, 0.60), (7.84, 7.94, 0.34)):
        octcol(g, BRASS, 0.0, 0.0, r, y0, y1)
    ring(g, D, (0.0, 6.90, 0.0), 0.92, 0.98, 0.06, 'y', n=8)
    # big caged front porthole
    porthole(g, BRASS, GLASS, (0.0, 6.92, 0.96), 0.50, 'z', depth=0.16, bolts=8, glow='Eyes' if R.at(1) else None)
    for x in (-0.20, 0.0, 0.20):
        g.b(BRASS, x - 0.025, x + 0.025, 6.50, 7.34, 1.02, 1.06)
    g.b(BRASS, -0.40, 0.40, 6.90, 6.94, 1.02, 1.06)
    # side portholes + top port
    porthole(g, BRASS, GLASS, (0.94, 6.92, 0.0), 0.28, 'x', depth=0.12, bolts=6, out=1)
    porthole(g, BRASS, GLASS, (-0.94, 6.92, 0.0), 0.28, 'x', depth=0.12, bolts=6, out=-1)
    porthole(g, BRASS, GLASS, (0.0, 7.66, 0.62), 0.18, 'z', depth=0.08, bolts=4)
    # gooseneck air valve on the back + exhaust valve on the side
    g.chain(BRASS, [(0.0, 7.30, -0.94), (0.0, 7.70, -0.98), (0.0, 8.00, -0.74)], 0.10, 0.09)
    handwheel(g, (0.0, 8.08, -0.66), 0.16, 'y')
    cyl(g, BRASS, (0.90, 6.40, 0.40), 0.10, 0.20, 'x', n=6)
    g.neon(R.at(2), 'T', 7.94, -0.12, 0.12, -0.12, 0.12, t=0.04)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, CANVAS, 2.09, 0.0, 0.62, 2.96, 3.96)
        octcol(g, D, 2.09, 0.0, 0.58, 2.84, 3.00)                                      # rubber cuff
        ring(g, BRASS, (2.09, 3.04, 0.0), 0.60, 0.68, 0.10, 'y', n=8)
        # depth gauge on the outer forearm
        cyl(g, BRASS, (2.76, 3.46, 0.0), 0.36, 0.14, 'x', n=10)
        cyl(g, CANVAS if not R.at(2) else GLASS, (2.84, 3.46, 0.0), 0.28, 0.06, 'x', n=10)
        g.ob(RED, (2.88, 3.52, 0.06), (0.02, 0.14, 0.025), rot=(-0.7, 0, 0))
        g.b(D, 2.86, 2.90, 3.42, 3.50, -0.04, 0.04)
        g.neon(R.at(3), 'F', 0.64, 1.70, 2.48, 3.70, 3.73, t=0.03)

    def upper(g, R):
        ring(g, BRASS, (1.98, 4.66, 0.0), 0.44, 0.50, 0.10, 'y', n=8)

    def fist(g, R):
        block_fist(g, R, shell=CANVAS, knuckle=RED, palm=D)
    arm(g, R, upper=CANVAS, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=BRASS, layers=2, skip=('front', 'crest'))
    # corselet shoulder flange: bolted brass plate + lead weight on the outer side + red handwheel valve on top
    g.b(BRASS, 1.24, 2.86, 6.10, 6.24, -0.80, 0.80)
    for z in (-0.60, -0.20, 0.20, 0.60):
        wingnut(g, (2.04, 6.82, z * 0.7), 'y', 0.8)
    g.b(CANVAS, 1.30, 2.90, 5.70, 6.10, -0.76, 0.76)                                # canvas suit gusset
    for z in (-0.50, 0.0, 0.50):
        g.b(D, 2.88, 2.94, 5.74, 6.06, z - 0.02, z + 0.02, flat=True)                # seams
    g.b(D, 2.88, 3.12, 5.60, 6.30, -0.56, 0.56)
    porthole(g, BRASS, GLASS, (3.14, 6.62, 0.0), 0.24, 'x', depth=0.10, bolts=6, out=1,
             glow='Eyes' if R.at(3) else None)
    for y in (5.80, 6.10):
        g.b(BRASS, 2.86, 3.16, y - 0.05, y + 0.05, -0.58, 0.58)
    cyl(g, BRASS, (2.04, 6.92, 0.0), 0.10, 0.30, 'y', n=6)
    handwheel(g, (2.04, 7.12, 0.0), 0.36, 'y')
    g.chain(D, [(1.40, 6.70, -0.70), (1.10, 6.90, -0.80), (0.70, 6.80, -0.70)], 0.08, 0.08)       # air hose to helmet
    g.neon(R.at(3), 'S', 3.12, -0.40, 0.40, 5.94, 5.97, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=CANVAS)
    # twin air tanks with brass caps, valves and hoses up to the helmet
    for sx in (-1, 1):
        x = sx * 0.46
        octcol(g, BRASS, x, -1.46, 0.40, 3.66, 5.70, cut=0.32)
        octcol(g, RED, x, -1.46, 0.42, 4.30, 4.50, cut=0.32)
        octcol(g, BRASS, x, -1.46, 0.30, 5.70, 5.90, cut=0.32)
        octcol(g, D, x, -1.46, 0.36, 3.58, 3.70, cut=0.32)
        cyl(g, D, (x, 6.00, -1.46), 0.08, 0.20, 'y', n=6)
        handwheel(g, (x, 6.12, -1.46), 0.16, 'y')
        g.chain(D, [(x, 6.10, -1.30), (x * 0.7, 6.40, -1.10), (x * 0.4, 6.70, -0.95)], 0.07, 0.07)
        g.neon(R.at(2), 'K', -1.86, x - 0.12, x + 0.12, 4.70, 5.40, t=0.03)
    g.b(D, -0.86, 0.86, 4.90, 5.06, -1.90, -1.02)                                     # strap
    g.b(BRASS, -0.12, 0.12, 4.86, 5.10, -1.94, -1.88)
    if R.at(3):
        bubbles(g, [(0.70, 6.40, -1.50, 0.08), (0.84, 6.62, -1.56, 0.06), (0.60, 6.78, -1.48, 0.05)])


def wings(p, g, R):
    base.wing_root(g, R)
    # strut out to a ducted thruster (underwater scooter) facing back, brass shroud, red prop
    g.taper(BRASS, (1.06, 5.70, -1.36), (2.40, 6.20, -1.56), 0.30, 0.22, 0.24, 0.18)
    c = (2.66, 6.30, -1.60)
    ring(g, BRASS, c, 0.62, 0.84, 0.62, 'z', n=12)
    ring(g, D, (c[0], c[1], c[2] + 0.33), 0.60, 0.70, 0.06, 'z', n=12)
    ring(g, D, (c[0], c[1], c[2] - 0.33), 0.60, 0.70, 0.06, 'z', n=12)
    cyl(g, BRASS, (c[0], c[1], c[2] + 0.30), 0.22, 0.50, 'z', n=8, r2=0.12)
    prop(g, (c[0], c[1], c[2] - 0.10), 0.56, n=3, ang=0.3, w=0.22, kind=RED, tip=BRASS, hub=D, axis='z')
    g.neon(True, 'K', c[2] - 0.31, c[0] - 0.08, c[0] + 0.08, c[1] - 0.08, c[1] + 0.08, t=0.03)
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        g.ob(D, (c[0] + 0.42 * math.cos(a), c[1] + 0.42 * math.sin(a), c[2] - 0.10), (0.03, 0.20, 0.03), rot=(0, 0, a))
    # rear stabiliser fin under the thruster
    g.hull(BRASS, [(2.66, 5.46, -1.30), (2.66, 5.46, -1.90), (2.66, 4.70, -1.96), (2.60, 5.46, -1.30), (2.72, 5.46, -1.30),
                   (2.60, 5.46, -1.90), (2.72, 5.46, -1.90), (2.60, 4.70, -1.96), (2.72, 4.70, -1.96)])
    if R.at(3):
        g.f(G, 'S', 2.72, -1.86, -1.40, 5.10, 5.14, 0, 0.02)
        bubbles(g, [(3.20, 7.10, -1.70, 0.09), (3.36, 7.40, -1.80, 0.07), (3.24, 7.64, -1.72, 0.05)])


def core(p, g, R):
    import corebase
    def helmet(g, R):
        for (y0, y1, r) in ((-0.62, -0.46, 0.46), (-0.46, 0.30, 0.52), (0.30, 0.50, 0.42), (0.50, 0.62, 0.26)):
            octcol(g, BRASS, 0.0, 0.0, r, y0, y1)
        porthole(g, BRASS, GLASS, (0.0, -0.06, 0.54), 0.30, 'z', depth=0.10, bolts=6, glow='Glow')
        porthole(g, BRASS, GLASS, (0.54, -0.04, 0.0), 0.16, 'x', depth=0.08, bolts=0)
        porthole(g, BRASS, GLASS, (-0.54, -0.04, 0.0), 0.16, 'x', depth=0.08, bolts=0, out=-1)
    corebase.reactor(g, R, body=CANVAS, heart=helmet)
    corebase.reactor_ring(g, R, kind='Ring1', R0=1.06)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        g.vsphere('Ring1', (1.06 * math.cos(a), 1.06 * math.sin(a), 0.0), (0.10, 0.10, 0.10), n=2)
