# INVADER — Kill Switch components (rank 17, tier 2), Exploit core (Cube vault holding a pixel invader)
# Read: retro arcade space-invader — chunky voxel/pixel shapes, lime-green aliens, magenta squids, white laser-cannon,
# deep-space purple. Head = 3D crab-invader sprite; pads = magenta squid-invader sprites; forearms = the arcade
# laser cannon; belly = green shield bunker; back = pixel mystery-ship UFO; wings = stepped pixel wings.
# Tier 2: big pixel silhouette, neon pixels.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w3glib import pix, vox, cyl

THEME = {
    'name': 'invader', 'core': 'cube',
    'colors': {'Body': (0.40, 0.95, 0.30), 'Body2': (0.95, 0.22, 0.70), 'Body3': (0.24, 0.13, 0.46),
               'Body4': (0.95, 0.96, 1.00), 'Dark': (0.05, 0.04, 0.11), 'Ring1': (0.40, 0.95, 0.30), 'Ring2': (0.95, 0.22, 0.70)},
}
LIM, MAG, SPC, WHT = 'Body', 'Body2', 'Body3', 'Body4'

CRAB = ["..X.....X..",
        "...X...X...",
        "..XXXXXXX..",
        ".XXEXXXEXX.",
        "XXXXXXXXXXX",
        "X.XXXXXXX.X",
        "X.X.....X.X",
        "...XX.XX..."]
SQUID = ["...XX...",
         "..XXXX..",
         ".XXXXXX.",
         "XXEXXEXX",
         "XXXXXXXX",
         "..X..X..",
         ".X.XX.X.",
         "X.X..X.X"]
OCTO = ["....XXXX....",
        ".XXXXXXXXXX.",
        "XXXXXXXXXXXX",
        "XXX.XXXX.XXX",
        "XXXXXXXXXXXX",
        "...XX..XX...",
        "..XX.XX.XX..",
        "XX........XX"]
UFO = [".....XXXXXX.....",
       "...XXXXXXXXXX...",
       "..XXXXXXXXXXXX..",
       ".XXOXXOXXOXXOXX.",
       "XXXXXXXXXXXXXXXX",
       "..XXX..XX..XXX..",
       "...X........X..."]
CANNON = ["...X...",
          "..XXX..",
          ".XXXXX.",
          "XXXXXXX"]


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # stepped pixel shin
        for i, (w, y) in enumerate(((0.62, 1.10), (0.56, 1.30), (0.62, 1.50), (0.56, 1.70))):
            g.b(LIM if i % 2 == 0 else SPC, LX - w, LX + w, y, y + 0.20, -w, w)
        pix(g, ["X.X", ".X.", "X.X"], 'F', 0.62, LX - 0.27, 1.76, 0.18, 0.06, {'X': MAG if not R.at(2) else G})
        g.neon(R.at(1), 'S', LX + 0.62, -0.40, 0.40, 1.58, 1.62, t=0.03)

    def foot(g, R):                                                                # octopus-invader boot (tentacle toes)
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.14, -0.90, 1.00)
        g.b(LIM, LX - 0.58, LX + 0.58, 0.14, 0.78, -0.82, 0.70)
        s = 0.11
        vox(g, ["XX.XX.XX.XX", "X..X...X..X"], LX - 5.5 * s, 0.36, 0.70, 1.30, s, {'X': LIM})
        vox(g, ["XXXXXXXXXXX"], LX - 5.5 * s, 0.47, 0.70, 1.10, s, {'X': SPC})
        pix(g, ["X...X"], 'F', 0.70, LX - 2.5 * s, 0.70, s, 0.05, {'X': G if R.at(1) else D})
        g.neon(R.at(1), 'S', LX + 0.58, -0.70, 0.60, 0.44, 0.48, t=0.03)

    def knee(g, R):
        vox(g, ["XXX", "X.X", "XXX"], LX - 0.27, 2.20, 0.46, 0.70, 0.18, {'X': MAG})
        g.b(G if R.at(2) else WHT, LX - 0.09, LX + 0.09, 1.93, 2.11, 0.50, 0.68)

    def thigh(g, R):
        pix(g, ["X.X.X.X", ".X.X.X."], 'F', 0.60, LX - 0.56, 2.66, 0.16, 0.05, {'X': SPC})
    leg(g, R, thigh=LIM, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=LIM, chest=LIM, belly=SPC, skip=('pecs', 'abs'))
    # green shield bunker over the belly (classic arch with a notch)
    vox(g, [".XXXXXXXXX.", "XXXXXXXXXXX", "XXXX...XXXX", "XXX.....XXX"], -0.88, 3.94, 0.40, 0.62, 0.16, {'X': LIM})
    pix(g, ["X.X.X"], 'F', 0.62, -0.40, 3.78, 0.16, 0.04, {'X': G if R.at(1) else SPC})
    # small squid sprites on the pecs (pixel art plates)
    for sx in (-1, 1):
        x0 = sx * 1.08 - 4 * 0.085
        g.b(SPC, x0 - 0.06, x0 + 8 * 0.085 + 0.06, 4.70, 5.50 + 0.04, 0.70, 0.76)
        pix(g, SQUID, 'F', 0.76, x0, 5.48, 0.085, 0.06, {'X': MAG, 'E': G if R.at(2) else SPC})
    # score-row pixels across the collar
    pix(g, ["X.XX.X.XX.X"], 'F', 0.70, -0.88, 5.62, 0.16, 0.04, {'X': WHT})


def head(p, g, R):
    base.neck(g, R)
    s = 0.16; x0 = -5.5 * s
    g.b(SPC, -0.62, 0.62, 6.30, 7.06, -0.40, 0.24)                                  # solid core behind the sprite
    vox(g, CRAB, x0, 7.50, -0.44, 0.44, s, {'X': LIM, 'E': 'Eyes'})
    # recessed eye glows
    for c in (3, 7):
        g.b('Eyes', x0 + c * s, x0 + (c + 1) * s, 7.50 - 4 * s, 7.50 - 3 * s, 0.30, 0.40)
    g.b(SPC, -0.60, 0.60, 6.14, 6.26, -0.40, 0.40)
    if R.at(1):
        for c in (2, 8):
            g.b(G, x0 + c * s + 0.03, x0 + (c + 1) * s - 0.03, 7.50 - 1 * s + 0.02, 7.50 - 0.02, 0.44, 0.47)


def arms(p, g, R):
    def fore(g, R):                                                                # arcade laser-cannon gauntlet
        g.b(WHT, 1.48, 2.70, 2.84, 3.96, -0.60, 0.60)
        g.b(SPC, 1.44, 2.74, 3.30, 3.50, -0.64, 0.64)
        s = 0.12
        for j, row in enumerate(CANNON):                                           # cannon sprite extruded sideways (+x)
            for i, ch in enumerate(row):
                if ch != 'X': continue
                y = 3.86 - (j + 1) * s * 1.6; z = -3.5 * s + i * s
                g.b(LIM, 2.74, 2.74 + 0.14 + 0.06 * (3 - j), y, y + s * 1.6, z, z + s)
        g.b(WHT, 2.74, 3.00, 3.74, 3.86, -0.05, 0.05)
        g.b(WHT, 2.78, 3.02, 3.24, 3.48, 0.30, 1.10)                                 # forward cannon barrel
        g.b(LIM, 2.76, 3.04, 3.20, 3.52, 1.00, 1.14)
        g.b(G if R.at(1) else MAG, 2.84, 2.96, 3.30, 3.42, 1.14, 1.18)
        g.st(G if R.at(2) else MAG, (2.88, 3.95, 0.0), (2.88, 4.35, 0.0), 0.08, 0.08)  # laser shot
        pix(g, ["X.X.X"], 'F', 0.60, 1.68, 3.20, 0.16, 0.04, {'X': G if R.at(1) else D})

    def upper(g, R):
        pix(g, ["X.X.", ".X.X"], 'S', 2.36, -0.30, 4.96, 0.15, 0.04, {'X': MAG})

    def fist(g, R):
        block_fist(g, R, shell=LIM, knuckle=MAG, palm=D)
    arm(g, R, upper=LIM, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SPC, layers=1, skip=('crest', 'side'))
    s = 0.15; x0 = 2.03 - 4 * s
    vox(g, SQUID, x0, 6.50 + 8 * s, -0.16, 0.16, s, {'X': MAG, 'E': G if R.at(2) else 'Eyes'})
    g.b(D, 1.60, 2.46, 6.50, 6.62, -0.12, 0.12)
    g.f(LIM, 'S', 2.84, -0.60, 0.60, 5.76, 6.32, 0, 0.06)
    pix(g, ["X.X.X", ".X.X."], 'S', 2.90, -0.45, 6.22, 0.18, 0.04, {'X': MAG if not R.at(2) else G})


def reactor(p, g, R):
    base.reactor(g, R, shell=SPC)
    # pixel mystery-ship (UFO) mounted on the back
    s = 0.12; x0 = -8 * s
    vox(g, UFO, x0, 5.60, -1.66, -1.40, s, {'X': MAG, 'O': G if R.at(1) else WHT})
    g.b(D, -0.40, 0.40, 4.70, 4.90, -1.46, -1.40)
    # tractor beam (stepped, pointing down) + abducted pixel
    for k, w in enumerate((0.30, 0.42, 0.54)):
        y = 4.66 - k * 0.24
        g.b(G if R.at(2) else WHT, -w, w, y - 0.20, y, -1.56, -1.52)
    vox(g, ["X.X", "XXX"], -0.18, 4.12, -1.62, -1.50, 0.12, {'X': LIM})
    g.neon(R.at(1), 'K', -1.40, -0.70, 0.70, 3.76, 3.80, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(LIM, 0.90, 1.28, 5.30, 6.20, -1.84, -1.58)
    s = 0.20
    rows = ["......X..",
            ".....XXX.",
            "....XXXXX",
            "...XXXXX.",
            "..XXXXXX.",
            ".XXXXXX..",
            "XXXXXXX..",
            "XXXXXX...",
            "XXXX.....",
            "XX......."]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != 'X': continue
            x = 1.16 + i * s; y = 7.80 - (j + 1) * s
            edge = (i + 1 >= len(row) or row[i + 1] != 'X') or (j == 0 or rows[j - 1][i] != 'X')
            k = MAG if edge else (LIM if (i + j) % 2 else SPC)
            g.b(k, x, x + s, y, y + s, -1.86, -1.70)
            if edge and R.at(2) and (i + j) % 2 == 0:
                g.b(G, x + 0.05, x + s - 0.05, y + 0.05, y + s - 0.05, -1.92, -1.86)


def core(p, g, R):
    import corebase
    def heart(g, R):
        s = 0.085; x0 = -5.5 * s
        vox(g, CRAB, x0, 0.36, -0.10, 0.10, s, {'X': G, 'E': D})
    corebase.cube(g, R, body=LIM, heart=heart)
    g.ring('Ring1', 1.16, 0.10, 0.10, n=12)
    for k in range(8):                                                             # pixel blocks riding the ring
        a = k * math.pi / 4
        g.ob('Ring2' if k % 2 else 'Ring1', (1.16 * math.cos(a), 1.16 * math.sin(a), 0.0), (0.10, 0.10, 0.10), rot=(0, 0, a))
