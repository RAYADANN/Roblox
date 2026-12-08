# ARCADE — Blackhat components (rank 14, tier 2), Kernel core (Cube Vault = mini arcade cabinet with a joystick)
# Read: purple arcade-cabinet housings, glowing marquee tops, CRT screens with pixel faces, red ball-top
# joysticks, round yellow/cyan/pink buttons, coin slots, pixel-art "space invader" wings. Tier 2: layered + neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'arcade', 'core': 'cube',
    'colors': {'Body': (0.38, 0.17, 0.70), 'Body2': (1.00, 0.24, 0.60), 'Body3': (0.16, 0.86, 0.96),
               'Body4': (1.00, 0.84, 0.12), 'Dark': (0.07, 0.06, 0.12), 'Ring1': (1.00, 0.24, 0.60),
               'Ring2': (0.16, 0.86, 0.96)},
}
CAB, PNK, CY, YL = 'Body', 'Body2', 'Body3', 'Body4'
BTN = (YL, CY, PNK)


def button(g, face, pl, u, v, r, kind, sym=False):
    """round-ish arcade button: dark bezel + coloured stepped dome"""
    g.f(D, face, pl, u - r, u + r, v - r, v + r, 0, 0.04, sym=sym)
    g.f(kind, face, pl, u - r * 0.80, u + r * 0.80, v - r * 0.55, v + r * 0.55, 0.04, 0.10, sym=sym)
    g.f(kind, face, pl, u - r * 0.55, u + r * 0.55, v - r * 0.80, v + r * 0.80, 0.04, 0.10, sym=sym)


def joystick(g, x, y, z, h=0.40, r=0.12, top=True):
    """joystick on a top surface at (x, y, z): dark plate, shaft, red ball top"""
    g.b(D, x - r * 1.6, x + r * 1.6, y, y + 0.05, z - r * 1.6, z + r * 1.6)
    g.b(D, x - 0.035, x + 0.035, y, y + h, z - 0.035, z + 0.035)
    g.vsphere(PNK, (x, y + h + r * 0.6, z), r, n=2)


def screen(g, face, pl, u0, u1, v0, v1, sym=False):
    """CRT screen: dark bezel, cyan glass, pixel scanlines"""
    g.f(D, face, pl, u0, u1, v0, v1, 0, 0.05, sym=sym)
    g.f(CY, face, pl, u0 + 0.06, u1 - 0.06, v0 + 0.06, v1 - 0.06, 0.05, 0.07, sym=sym)
    n = max(2, int((v1 - v0) / 0.12))
    for i in range(1, n):
        v = v0 + 0.06 + (v1 - v0 - 0.12) * i / n
        g.f(D, face, pl, u0 + 0.08, u1 - 0.08, v - 0.012, v + 0.012, 0.07, 0.08, sym=sym, flat=True)


def invader(g, cx, cy, z, px, kind, t=0.12):
    """8x6 pixel 'space invader' sprite on the XY plane, pixel size px"""
    rows = ["..X..X..",
            "...XX...",
            "..XXXX..",
            ".XX..XX.",
            "XXXXXXXX",
            "X.X..X.X"]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == 'X':
                x = cx + (i - 3.5) * px; y = cy + (2.5 - j) * px
                g.b(kind, x - px / 2, x + px / 2, y - px / 2, y + px / 2, z - t / 2, z + t / 2)


def legs(p, g, R):
    def kick(g, R):
        # cabinet kick-plate foot with coin door
        g.b(CAB, LX - 0.66, LX + 0.66, 0.20, 0.78, -0.86, 1.14)
        g.b(D, LX - 0.70, LX + 0.70, 0.74, 0.82, -0.90, 1.18)
        g.f(D, 'F', 1.14, LX - 0.40, LX + 0.40, 0.28, 0.66, 0, 0.04)
        for x in (-0.18, 0.18):
            g.f(YL, 'F', 1.18, LX + x - 0.08, LX + x + 0.08, 0.36, 0.58, 0, 0.04)          # coin slots
            g.f(D, 'F', 1.22, LX + x - 0.02, LX + x + 0.02, 0.42, 0.54, 0, 0.02, flat=True)
        g.neon(R.at(1), 'F', 1.14, LX - 0.60, LX + 0.60, 0.70, 0.74)
    base.legs(g, R, shell=CAB, plate=CY, foot=kick, skip=('shinplate',))
    # shin = cabinet side with marquee stripe + screen
    screen(g, 'F', 0.60, LX - 0.50, LX + 0.50, 1.18, 1.80)
    g.f(PNK, 'S', LX + 0.62, -0.56, 0.56, 1.56, 1.66, 0, 0.05)
    g.f(YL, 'S', LX + 0.62, -0.56, 0.56, 1.40, 1.48, 0, 0.05)
    g.f(CY, 'S', LX + 0.62, -0.56, 0.56, 1.24, 1.32, 0, 0.05)
    # thigh buttons
    for i, x in enumerate((-0.30, 0.0, 0.30)):
        button(g, 'F', 0.64, LX + x, 2.24, 0.11, BTN[i])


def torso(p, g, R):
    base.torso(g, R, shell=CAB, chest=PNK, belly=CAB, skip=('abs',))
    # control panel shelf at the belly: joysticks + 6 buttons
    g.hull(D, [(x, y, z) for x in (-0.92, 0.92) for (y, z) in ((3.36, 0.40), (3.36, 0.96), (3.70, 0.40), (3.56, 0.96))])
    g.hull(CAB, [(x, y, z) for x in (-0.88, 0.88) for (y, z) in ((3.70, 0.40), (3.56, 0.96), (3.76, 0.40), (3.62, 0.96))])
    joystick(g, -0.56, 3.66, 0.70, h=0.30, r=0.12)
    for i, (x, z) in enumerate(((0.06, 0.62), (0.34, 0.60), (0.62, 0.58), (0.10, 0.84), (0.38, 0.82), (0.66, 0.80))):
        g.b(BTN[i % 3], x - 0.08, x + 0.08, 3.62 - (z - 0.4) * 0.25, 3.72 - (z - 0.4) * 0.25, z - 0.08, z + 0.08)
    g.neon(R.at(1), 'F', 0.96, -0.88, 0.88, 3.40, 3.44)
    # marquee band over the chest
    g.b(D, -1.20, 1.20, 5.60, 5.80, 0.66, 0.90)
    g.b(PNK, -1.12, 1.12, 5.64, 5.76, 0.90, 0.94)
    for x in (-0.84, -0.42, 0.0, 0.42, 0.84):
        g.b(YL, x - 0.06, x + 0.06, 5.66, 5.74, 0.94, 0.96, flat=True)


def head(p, g, R):
    base.neck(g, R)
    # head = arcade cabinet top: slanted marquee, CRT face with pixel eyes
    g.b(CAB, -0.80, 0.80, 6.12, 7.30, -0.66, 0.40)
    g.hull(CAB, [(x, y, z) for x in (-0.80, 0.80) for (y, z) in ((6.12, 0.40), (6.12, 0.62), (7.10, 0.40), (6.98, 0.62))])
    g.b(D, -0.84, 0.84, 6.06, 6.16, -0.70, 0.66)
    # screen
    g.hull(D, [(x, y, z) for x in (-0.66, 0.66) for (y, z) in ((6.30, 0.62), (6.30, 0.66), (6.92, 0.62), (6.90, 0.66))])
    g.hull(CY, [(x, y, z) for x in (-0.58, 0.58) for (y, z) in ((6.36, 0.66), (6.36, 0.68), (6.86, 0.66), (6.86, 0.68))])
    for x in (-0.36, -0.24, 0.24, 0.36):                                               # pixel eyes (2x2 blocks)
        for y in (6.64, 6.76):
            g.b('Eyes', x - 0.055, x + 0.055, y - 0.055, y + 0.055, 0.68, 0.74)
    for x in (-0.18, -0.06, 0.06, 0.18):                                               # pixel grin
        g.b(D, x - 0.05, x + 0.05, 6.44 if abs(x) > 0.1 else 6.40, 6.50 if abs(x) > 0.1 else 6.46, 0.68, 0.72)
    # marquee (lit sign) on top, overhanging forward
    g.b(D, -0.90, 0.90, 7.30, 7.70, -0.70, 0.74)
    g.b(PNK if not R.at(2) else G, -0.82, 0.82, 7.36, 7.64, 0.74, 0.78)
    for x in (-0.60, -0.30, 0.0, 0.30, 0.60):
        g.b(YL, x - 0.08, x + 0.08, 7.44, 7.56, 0.78, 0.80, flat=True)
    g.b(CAB, -0.70, 0.70, 7.70, 7.86, -0.56, 0.56)
    # side art stripes
    for k, kind in enumerate(BTN):
        g.f(kind, 'S', 0.80, -0.56, 0.36, 6.40 + k * 0.16, 6.48 + k * 0.16, 0, 0.04, sym=True)
    # antenna joystick crest (tier 2)
    if R.at(2):
        joystick(g, 0.40, 7.86, -0.10, h=0.20, r=0.12)
    g.vent('K', -0.66, -0.40, 0.40, 6.40, 7.00, 3, back=G)


def arms(p, g, R):
    base.arms(g, R, shell=CAB, gaunt=CAB, skip=('gauntside', 'gauntfront'))
    # forearm = control-panel gauntlet: joystick on the outer face + three buttons, screen on the front
    g.b(D, 2.74, 2.86, 2.92, 3.88, -0.56, 0.56)
    g.b(CAB, 2.86, 2.92, 2.98, 3.82, -0.50, 0.50)
    for i, z in enumerate((-0.30, 0.0, 0.30)):
        button(g, 'S', 2.92, z, 3.12, 0.11, BTN[i])
    g.b(D, 2.92, 2.98, 3.46, 3.74, -0.16, 0.16)
    g.st(D, (2.96, 3.60, 0.0), (3.28, 3.66, 0.0), 0.06, 0.06)
    g.vsphere(PNK, (3.36, 3.68, 0.0), 0.13, n=2)
    screen(g, 'F', 0.62, 1.58, 2.60, 3.00, 3.80)
    g.neon(R.at(2), 'F', 0.70, 1.62, 2.56, 2.90, 2.94)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=CAB, layers=2, skip=('side', 'crest'))
    # giant arcade button on the pad + pixel heart side badge
    g.b(D, 1.56, 2.52, 6.82, 6.92, -0.48, 0.48)
    g.b(YL, 1.64, 2.44, 6.92, 7.10, -0.40, 0.40)
    g.b(YL, 1.76, 2.32, 7.10, 7.20, -0.28, 0.28)
    g.b(D, 2.84, 2.92, 5.72, 6.40, -0.64, 0.64)
    heart = [".X.X.", "XXXXX", "XXXXX", ".XXX.", "..X.."]
    px = 0.12
    for j, row in enumerate(heart):
        for i, ch in enumerate(row):
            if ch == 'X':
                z = (i - 2) * px; y = 6.32 - j * px
                g.b(PNK if not R.at(2) or j != 1 else G, 2.92, 2.98, y - px / 2, y + px / 2, z - px / 2, z + px / 2)
    # small CRT on the front
    screen(g, 'F', 0.76, 1.40, 2.66, 5.90, 6.34)


def reactor(p, g, R):
    base.reactor(g, R, shell=CAB)
    # coin-op box: coin door with two lit slots, return button, joystick antenna
    g.b(D, -0.66, 0.66, 3.90, 5.20, -1.52, -1.40)
    g.b(CAB, -0.58, 0.58, 3.98, 5.12, -1.56, -1.52)
    for x in (-0.24, 0.24):
        g.b(YL, x - 0.12, x + 0.12, 4.60, 4.96, -1.62, -1.56)
        g.b(G if R.at(1) else D, x - 0.03, x + 0.03, 4.66, 4.90, -1.64, -1.62)
    g.b(PNK, -0.40, 0.40, 4.10, 4.30, -1.62, -1.56)
    joystick(g, 0.0, 5.42, -1.18, h=0.50, r=0.16)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    # pixel-art wing made of a big 'space invader' sprite + lit pixel trail
    g.b(CAB, 1.00, 1.60, 5.00, 6.30, -1.84, -1.56)
    invader(g, 2.62, 7.10, z, 0.24, CAB, t=0.20)
    g.b(CAB, 1.40, 1.80, 6.00, 6.50, z - 0.10, z + 0.10)
    for k, (x, y) in enumerate(((1.80, 5.10), (2.20, 4.86), (2.60, 4.62), (3.00, 4.38), (3.30, 4.14))):
        g.b(BTN[k % 3] if not (R.at(2) and k % 2) else G, x - 0.12, x + 0.12, y - 0.12, y + 0.12, z - 0.10, z + 0.10)
    g.neon(R.at(2), 'K', z - 0.10, 1.60, 3.40, 6.06, 6.10)


def core(p, g, R):
    import corebase
    def cab(g, R):
        # mini CRT screen with an invader inside the vault
        g.b(D, -0.46, 0.46, -0.40, 0.44, -0.40, 0.40)
        g.b(CY, -0.38, 0.38, -0.32, 0.36, 0.40, 0.44)
        invader(g, 0.0, 0.02, 0.46, 0.08, G, t=0.04)
    corebase.cube(g, R, body=CAB, heart=cab, skip=('crown',))
    joystick(g, -0.30, 0.94, 0.20, h=0.36, r=0.16)
    for i, x in enumerate((0.16, 0.42)):
        g.b(BTN[i], x - 0.10, x + 0.10, 0.94, 1.06, 0.10, 0.30)
    g.ring('Ring1', 1.26, 0.08, 0.10, n=16)
