# CHOPPER — Hacked components (rank 7, tier 1), Cracked core (Power Cell with a spinning nose propeller)
# Read: rescue-yellow helicopter. Rotor mast + blades on the head, cockpit glass, landing-skid feet, rocket-pod
# forearms, mini twin rotors on the pads, stub wings with rocket pods, engine + tail rotor on the back.
import base
from base import D, A, G, LX
from tlib import *
from w2clib import cyl, ring, gear, grid, stripes, bands, path

THEME = {
    'name': 'chopper', 'core': 'cell',
    'colors': {'Body': (1.00, 0.76, 0.08), 'Body2': (0.86, 0.16, 0.14), 'Body3': (0.42, 0.74, 0.95),
               'Body4': (0.94, 0.94, 0.92), 'Dark': (0.10, 0.11, 0.13), 'Ring1': (0.22, 0.23, 0.26)},
}
Y, RED, GLS, WH = 'Body', 'Body2', 'Body3', 'Body4'


def rotor(g, c, L, w=0.20, t=0.06, ang=0.5, n=2, kind=D, tip=RED, mast=0.0):
    """n-blade rotor on a hub at c (blades in the XZ plane), ang = first blade yaw"""
    x, y, z = c
    if mast:
        cyl(g, D, (x, y - mast / 2, z), 0.09, mast, 'y', n=6)
    cyl(g, D, (x, y, z), 0.22, 0.18, 'y', n=8)
    cyl(g, A, (x, y + 0.09, z), 0.09, 0.06, 'y', n=6)
    for i in range(n):
        a = ang + 2 * math.pi * i / n
        d = Vector((math.cos(a), 0, math.sin(a)))
        p0 = Vector(c) + d * 0.12; p1 = Vector(c) + d * L
        g.taper(kind, tuple(p0), tuple(p1), w, t, w * 0.85, t * 0.8, up=(0, 1, 0))
        g.taper(tip, tuple(p1 - d * 0.30), tuple(p1 + d * 0.02), w * 0.9, t + 0.02, w * 0.85, t + 0.02, up=(0, 1, 0))


def skid(g, R):
    # landing skid foot: tube along Z with an upturned toe, two struts, yellow boot block on top
    g.b(Y, LX - 0.50, LX + 0.50, 0.30, 0.78, -0.80, 0.90)
    g.b(RED, LX - 0.52, LX + 0.52, 0.56, 0.66, -0.82, 0.92)
    for sx in (-1, 1):
        x = LX + sx * 0.40
        cyl(g, D, (x, 0.12, 0.10), 0.12, 2.20, 'z', n=6)
        g.taper(D, (x, 0.12, 1.18), (x, 0.40, 1.52), 0.22, 0.22, 0.20, 0.20, up=(1, 0, 0))
        g.b(A, x - 0.13, x + 0.13, 0.04, 0.22, -1.04, -0.92)
        for z in (-0.50, 0.60):
            g.b(D, x - 0.06, x + 0.06, 0.18, 0.36, z - 0.06, z + 0.06)
    g.neon(R.at(1), 'F', 0.90, LX - 0.30, LX + 0.30, 0.42, 0.48)


def legs(p, g, R):
    base.legs(g, R, shell=Y, plate=Y, foot=skid, skip=('shinplate',))
    # shin = fuselage panel: red band + side window + rivet seams
    g.b(RED, LX - 0.66, LX + 0.66, 1.40, 1.58, -0.64, 0.64)
    g.f(D, 'F', 0.60, LX - 0.46, LX + 0.46, 1.16, 1.36, 0, 0.06)
    g.f(GLS, 'F', 0.66, LX - 0.36, LX + 0.36, 1.19, 1.33, 0, 0.04, flat=True)
    g.f(D, 'F', 0.60, LX - 0.46, LX + 0.46, 1.62, 1.84, 0, 0.06)
    g.f(GLS, 'F', 0.66, LX - 0.36, LX + 0.36, 1.65, 1.81, 0, 0.04, flat=True)
    g.rivets(D, 'S', LX + 0.62, -0.50, 0.50, 1.49, 5, sz=0.07)
    # thigh exhaust stack
    cyl(g, D, (LX + 0.70, 2.50, -0.30), 0.13, 0.50, 'y', n=6)
    cyl(g, A, (LX + 0.70, 2.78, -0.30), 0.15, 0.08, 'y', n=6)


def torso(p, g, R):
    base.torso(g, R, shell=Y, chest=Y, belly=Y, skip=('pecs',))
    # cockpit glass panels on the upper chest (two bubble windows), red stripe band, door seams
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.72, sx * 1.42))
        g.b(D, x0, x1, 4.64, 5.66, 0.70, 0.80)
        g.b(GLS, x0 + 0.06, x1 - 0.06, 4.72, 5.58, 0.78, 0.90)
        g.b(WH, x0 + 0.14, x0 + 0.24, 5.10, 5.46, 0.90, 0.93, flat=True)      # glint
    g.b(RED, -1.20, 1.20, 4.10, 4.30, 0.60, 0.74)
    g.b(RED, -1.06, 1.06, 3.06, 3.24, 0.60, 0.68)
    g.hazard('F', 0.66, -0.60, 0.60, 2.70, 2.98, 6)
    # nose searchlight under the bay
    cyl(g, D, (0.0, 3.62, 0.52), 0.22, 0.20, 'z', n=8)
    cyl(g, G if R.at(1) else WH, (0.0, 3.62, 0.64), 0.15, 0.06, 'z', n=8)
    g.rivets(D, 'F', 0.74, -1.10, 1.10, 4.20, 8, sz=0.06)


def head(p, g, R):
    base.neck(g, R)
    # cockpit bubble: yellow shell + big wrap-around glass canopy
    g.b(Y, -0.74, 0.74, 6.12, 7.20, -0.74, 0.30)
    g.b(Y, -0.62, 0.62, 7.20, 7.34, -0.62, 0.10)
    g.hull(GLS, [(x, y, z) for x in (-0.70, 0.70) for (y, z) in ((6.30, 0.30), (7.16, 0.30), (6.38, 0.86), (7.00, 0.74))])
    g.hull(GLS, [(x, y, z) for x in (-0.56, 0.56) for (y, z) in ((6.44, 0.80), (6.94, 0.74), (6.50, 0.96), (6.86, 0.90))])
    g.b(D, -0.05, 0.05, 6.30, 7.16, 0.30, 0.92)                                    # canopy frame
    g.b(D, -0.76, 0.76, 6.22, 6.32, 0.20, 0.86)
    # eyes behind the glass
    g.b('Eyes', 0.14, 0.50, 6.70, 6.86, 0.82, 0.92)
    g.b('Eyes', -0.50, -0.14, 6.70, 6.86, 0.82, 0.92)
    g.b(WH, 0.22, 0.34, 6.98, 7.06, 0.76, 0.80, flat=True)
    # red nose stripe + chin
    g.b(RED, -0.78, 0.78, 6.12, 6.24, -0.78, 0.40)
    g.b(D, -0.40, 0.40, 6.08, 6.20, 0.40, 0.70)
    # side door windows + intake
    for sx in (-1, 1):
        x = sx * 0.74
        g.f(GLS, 'S' if sx > 0 else 'N', x, -0.50, -0.10, 6.62, 6.98, 0, 0.04)
        g.f(D, 'S' if sx > 0 else 'N', x, -0.66, -0.56, 6.40, 7.06, 0, 0.04, flat=True)
    # rotor mast + 2 blades (yawed so it reads in 3/4 view)
    g.b(D, -0.30, 0.30, 7.34, 7.46, -0.50, 0.00)
    rotor(g, (0.0, 7.86, -0.24), 1.60, w=0.34, t=0.10, mast=0.42, ang=0.45)
    if R.at(1):
        g.b(G, -0.05, 0.05, 7.20, 7.36, -0.66, 0.06)
    # tail beacon
    g.b(RED, -0.10, 0.10, 7.04, 7.22, -0.84, -0.74)
    g.vent('K', -0.74, -0.40, 0.40, 6.40, 7.00, 3, back=G if R.at(1) else D)


def pod(g, R, c, L, r=0.30):
    """rocket pod along Z: tube + dark front face with 7 rocket holes and red tips"""
    x, y, z = c
    cyl(g, Y, (x, y, z), r, L, 'z', n=8)
    cyl(g, D, (x, y, z + L / 2 + 0.03), r + 0.03, 0.08, 'z', n=8)
    cyl(g, D, (x, y, z - L / 2 + 0.10), r + 0.04, 0.10, 'z', n=8)
    cyl(g, RED, (x, y, z), r + 0.02, 0.12, 'z', n=8)
    for (u, v) in [(0, 0)] + [(r * 0.58 * math.cos(a), r * 0.58 * math.sin(a)) for a in [k * math.pi / 3 for k in range(6)]]:
        g.b(RED, x + u - 0.05, x + u + 0.05, y + v - 0.05, y + v + 0.05, z + L / 2 + 0.06, z + L / 2 + 0.12)


def arms(p, g, R):
    base.arms(g, R, shell=Y, gaunt=Y, skip=('gauntfront',))
    # forearm: red stripe band + rocket pod clamped on the outside
    g.b(RED, 1.42, 2.76, 3.30, 3.48, -0.64, 0.64)
    g.f(GLS, 'F', 0.62, 1.70, 2.48, 3.56, 3.84, 0, 0.05)
    g.f(D, 'F', 0.62, 1.70, 2.48, 3.00, 3.20, 0, 0.05)
    g.b(D, 2.80, 3.00, 3.14, 3.66, -0.30, 0.30)
    pod(g, R, (3.18, 3.40, 0.14), 1.20, r=0.30)
    g.neon(R.at(1), 'S', 3.48, -0.30, 0.30, 3.38, 3.42)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=Y, skip=('side',))
    g.hazard('S', 2.84, -0.66, 0.66, 5.66, 5.96, 6)
    g.b(RED, 1.20, 2.86, 6.06, 6.20, -0.78, 0.78)
    # mini twin rotor on top of each pad
    g.b(D, 1.80, 2.26, 6.70, 6.86, -0.24, 0.22)
    rotor(g, (2.04, 7.30, 0.0), 1.05, w=0.26, t=0.08, mast=0.40, ang=0.9)


def reactor(p, g, R):
    base.reactor(g, R, shell=Y)
    # turbine engine cowling + intake + exhausts
    g.b(Y, -0.60, 0.60, 5.40, 6.00, -1.50, -0.96)
    g.b(RED, -0.62, 0.62, 5.56, 5.66, -1.52, -0.94)
    g.vent('K', -1.50, -0.44, 0.44, 5.70, 5.94, 2, back=G if R.at(1) else D)
    for sx in (-1, 1):
        cyl(g, D, (sx * 0.72, 4.40, -1.30), 0.16, 0.60, 'z', n=6)
        cyl(g, G if R.at(1) else A, (sx * 0.72, 4.40, -1.62), 0.10, 0.04, 'z', n=6)
    # tail fin + tail rotor
    g.plate(Y, 'ZY', [(-1.00, 6.00), (-1.50, 6.00), (-1.80, 6.76), (-1.56, 6.76)], -0.08, 0.08)
    g.taper(RED, (0.0, 6.04, -1.30), (0.0, 6.70, -1.66), 0.20, 0.18, 0.20, 0.16, up=(1, 0, 0))
    c = (0.20, 6.40, -1.56)
    cyl(g, D, c, 0.10, 0.16, 'x', n=6)
    for k in range(3):
        a = 0.3 + k * 2 * math.pi / 3
        d = Vector((0, math.sin(a), math.cos(a)))
        g.taper(D, tuple(Vector(c) + Vector((0.06, 0, 0)) + d * 0.08), tuple(Vector(c) + Vector((0.06, 0, 0)) + d * 0.40),
                0.10, 0.04, 0.08, 0.04, up=(1, 0, 0))
    g.rivets(D, 'K', -1.40, -0.70, 0.70, 3.80, 5, sz=0.07)


def wings(p, g, R):
    base.wing_root(g, R)
    # stub wing (slight anhedral) with a rocket pod + missile rail
    g.hull(Y, [(1.10, 5.70, -1.66), (1.10, 5.90, -1.66), (1.10, 5.70, -1.10), (1.10, 5.90, -1.10),
               (2.90, 5.38, -1.70), (2.90, 5.52, -1.70), (2.90, 5.38, -1.36), (2.90, 5.52, -1.36)])
    g.b(RED, 2.70, 2.96, 5.34, 5.58, -1.74, -1.30)
    g.b(D, 1.40, 2.60, 5.70, 5.78, -1.62, -1.56)
    pod(g, R, (2.10, 5.20, -1.44), 0.96, r=0.24)
    g.b(D, 2.02, 2.18, 5.40, 5.62, -1.66, -1.46)
    # missile on the tip rail
    cyl(g, WH, (2.94, 5.20, -1.50), 0.09, 0.90, 'z', n=6)
    cyl(g, RED, (2.94, 5.20, -1.02), 0.09, 0.12, 'z', n=6, r2=0.02)
    g.b(D, 2.86, 3.02, 5.20, 5.36, -1.80, -1.70)
    g.neon(R.at(1), 'T', 5.52, 2.70, 2.96, -1.64, -1.40)
    if R.at(1):
        g.b(G, 2.08, 2.12, 5.44, 5.70, -1.40, -1.30)


def core(p, g, R):
    import corebase
    corebase.cell(g, R, body=Y, skip=('handle', 'terminals'))
    # red stripe + mini rotor on top (topper: helice)
    g.b(RED, -0.80, 0.80, -0.30, -0.16, -0.58, 0.58)
    cyl(g, D, (0.0, 1.20, 0.0), 0.08, 0.50, 'y', n=6)
    rotor(g, (0.0, 1.46, 0.0), 1.05, w=0.20, t=0.06, ang=0.4)
    # spinning nose propeller in front of the charge window (Ring1 spins around Z)
    cyl(g, 'Ring1', (0.0, 0.0, 0.86), 0.16, 0.14, 'z', n=8)
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        d = Vector((math.cos(a), math.sin(a), 0))
        g.taper('Ring1', tuple(Vector((0, 0.0, 0.86)) + d * 0.12), tuple(Vector((0, 0.0, 0.86)) + d * 0.96),
                0.20, 0.06, 0.16, 0.05, up=(0, 0, 1))
