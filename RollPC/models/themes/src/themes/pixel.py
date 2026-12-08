# PIXEL — Blackhat components (rank 14, tier 2), Kernel core (Cube vault holding a glowing pixel heart)
# Read: 8-bit retro game hero — everything stepped voxels: red / white / electric-blue / coin-yellow pixels, black outlines.
# Head = voxel cube face with pixel eyes + smile and a giant mouse-cursor arrow on top; pads = 8-bit health hearts;
# forearms = pixel swords; legs = stepped voxel boots with pixel-coin knees; chest = health bar + XP bar;
# back = power-up crate with a pixel star and floating coins; wings = pixel-art bitmap wings.
# Tier 2: crisp voxel silhouette, neon XP bars and glowing pixels.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4jlib import vox, pix, heart_rows

THEME = {
    'name': 'pixel', 'core': 'cube',
    'colors': {'Body': (0.95, 0.18, 0.26), 'Body2': (0.96, 0.96, 0.96), 'Body3': (0.18, 0.52, 1.00),
               'Body4': (1.00, 0.84, 0.12), 'Dark': (0.07, 0.07, 0.12), 'Ring1': (1.00, 0.84, 0.12), 'Ring2': (0.18, 0.52, 1.00)},
}
RED, WHT, BLU, YEL = 'Body', 'Body2', 'Body3', 'Body4'
HEART = {'X': RED, 'w': WHT, 'O': D}
HEART_ROWS = [".OO.OO.", "OXwOXXO", "OwXXXXO", "OXXXXXO", ".OXXXO.", "..OXO..", "...O..."]
COIN_ROWS = [".OOO.", "OYYYO", "OYWYO", "OYYYO", ".OOO."]
CURSOR_ROWS = ["O.....", "OO....", "OWO...", "OWWO..", "OWWWO.", "OWWWWO", "OWWOOO", "OOWO..", "...OO."]


def voxheart(g, cx, ytop, z0, z1, s, glow=False):
    kinds = dict(HEART)
    if glow: kinds['X'] = G
    vox(g, HEART_ROWS, cx - 3.5 * s, ytop, z0, z1, s, kinds)


def coin(g, cx, cy, z0, z1, s, glow=False):
    vox(g, COIN_ROWS, cx - 2.5 * s, cy + 2.5 * s, z0, z1, s, {'O': D, 'Y': YEL, 'W': G if glow else WHT})


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(BLU, LX - 0.58, LX + 0.58, 1.10, 1.86, -0.58, 0.58)
        for j in range(3):                                                          # pixel checker strip on the front
            for i in range(4):
                if (i + j) % 2 == 0:
                    g.b(WHT, LX - 0.48 + i * 0.24, LX - 0.24 + i * 0.24, 1.22 + j * 0.20, 1.42 + j * 0.20, 0.58, 0.64, flat=True)
        g.neon(R.at(1), 'S', LX + 0.58, -0.40, 0.40, 1.47, 1.50, t=0.03)

    def foot(g, R):                                                                # stair-stepped voxel boot
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.14, -0.90, 1.30)
        g.b(WHT, LX - 0.64, LX + 0.64, 0.14, 0.26, -0.88, 1.28)
        g.b(RED, LX - 0.60, LX + 0.60, 0.26, 0.78, -0.84, 0.60)
        g.b(RED, LX - 0.60, LX + 0.60, 0.26, 0.58, 0.60, 0.98)
        g.b(RED, LX - 0.60, LX + 0.60, 0.26, 0.42, 0.98, 1.26)
        g.b(YEL, LX - 0.20, LX + 0.20, 0.42, 0.58, 0.98, 1.06)
        g.b(D, LX - 0.62, LX + 0.62, 0.56, 0.62, 0.60, 0.98, flat=True)
        g.neon(R.at(2), 'S', LX + 0.60, -0.70, 0.50, 0.40, 0.44, t=0.03)

    def knee(g, R):
        coin(g, LX, 2.00, 0.50, 0.62, 0.11, glow=R.at(2))

    def thigh(g, R):
        for i in range(3):
            g.b(WHT if i % 2 == 0 else RED, LX - 0.54 + i * 0.36, LX - 0.18 + i * 0.36, 2.40, 2.58, 0.58, 0.64, flat=True)
    leg(g, R, thigh=BLU, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=BLU, chest=RED, belly=WHT)
    # health bar across the collar: 3 pixel hearts on a dark bar
    g.b(D, -0.96, 0.96, 5.40, 5.78, 0.70, 0.84)
    for k, x in enumerate((-0.60, 0.0, 0.60)):
        voxheart(g, x, 5.74, 0.84, 0.92, 0.045, glow=False)
    # XP bar on the belly (neon fill)
    g.b(D, -0.80, 0.80, 3.40, 3.62, 0.45, 0.58)
    g.b(G if R.at(2) else YEL, -0.74, 0.30, 3.45, 3.57, 0.58, 0.62)
    for x in (-0.40, -0.04, 0.32):
        g.b(D, x, x + 0.04, 3.45, 3.57, 0.58, 0.63, flat=True)


def head(p, g, R):
    base.neck(g, R)
    g.b(BLU, -0.66, 0.66, 6.10, 7.24, -0.60, 0.56)                                # voxel cube head
    g.b(D, -0.70, 0.70, 7.18, 7.28, -0.64, 0.60)
    g.b(BLU, -0.56, 0.56, 7.24, 7.34, -0.50, 0.46)
    g.b(D, -0.56, 0.56, 6.30, 7.06, 0.56, 0.60, flat=True)                         # screen bezel
    g.b(WHT, -0.50, 0.50, 6.36, 7.00, 0.60, 0.62, flat=True)
    for sx in (-1, 1):                                                             # 2x2 pixel eyes
        x0 = 0.14 if sx > 0 else -0.38
        g.b('Eyes', x0, x0 + 0.24, 6.66, 6.90, 0.62, 0.66)
        g.b(RED, (0.32 if sx > 0 else -0.46), (0.46 if sx > 0 else -0.32), 6.48, 6.56, 0.62, 0.65, flat=True)   # cheeks
    for (x0, y0) in ((-0.30, 6.48), (-0.18, 6.42), (-0.06, 6.42), (0.06, 6.42), (0.18, 6.48)):   # pixel smile
        g.b(D, x0, x0 + 0.12, y0, y0 + 0.06, 0.62, 0.65, flat=True)
    for sx in (-1, 1):                                                             # side "ear" speakers
        g.b(D, sx * 0.66 if sx > 0 else -0.80, 0.80 if sx > 0 else -0.66, 6.40, 6.90, -0.24, 0.24)
        g.b(RED, sx * 0.80 if sx > 0 else -0.86, 0.86 if sx > 0 else -0.80, 6.50, 6.80, -0.14, 0.14)
    # giant mouse-cursor arrow on top
    kinds = {'O': D, 'W': WHT}
    vox(g, CURSOR_ROWS, -0.24, 8.18, -0.08, 0.08, 0.095, kinds)
    g.b(D, -0.14, 0.14, 7.34, 7.36, -0.10, 0.10)
    if R.at(2):
        g.b(G, -0.15, 0.15, 7.26, 7.30, 0.46, 0.62)


def arms(p, g, R):
    def fore(g, R):
        g.b(BLU, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        g.b(WHT, 1.44, 2.74, 3.60, 3.72, -0.64, 0.64)
        g.b(RED, 1.44, 2.74, 3.04, 3.16, -0.64, 0.64)
        # pixel sword on the outer side pointing forward
        s = 0.17; x0, x1 = 2.76, 3.00
        g.b(D, x0, x1, 3.24, 3.24 + 3 * s, -0.56, -0.30)                          # pommel + grip
        g.b(YEL, x0 - 0.02, x1 + 0.02, 3.24 - s, 3.24 + 4 * s, -0.34, -0.16)       # guard
        for i in range(9):
            z = -0.16 + i * s
            g.b(WHT, x0, x1, 3.24, 3.24 + 3 * s, z, z + s)
            g.b(BLU if i % 3 else D, x0 - 0.01, x1 + 0.01, 3.24 + s, 3.24 + 2 * s, z, z + s)
        g.b(WHT, x0, x1, 3.24 + s, 3.24 + 2 * s, -0.16 + 9 * s, -0.16 + 10 * s)
        if R.at(2):
            g.b(G, x1 + 0.01, x1 + 0.03, 3.24 + s * 1.2, 3.24 + s * 1.8, 0.0, 1.30)
        g.neon(R.at(1), 'F', 0.62, 1.60, 2.58, 3.36, 3.40, t=0.03)

    def upper(g, R):
        g.b(RED, 1.58, 2.38, 4.80, 4.92, -0.44, 0.44)

    def fist(g, R):
        block_fist(g, R, shell=RED, knuckle=WHT, palm=D)
    arm(g, R, upper=BLU, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=BLU, layers=1, skip=('front',))
    voxheart(g, 2.04, 7.46, -0.14, 0.14, 0.135)                                   # big 8-bit health heart
    g.b(D, 1.80, 2.28, 6.46, 6.56, -0.16, 0.16)
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=G if R.at(2) else D)
    if R.at(2):
        g.b(G, 1.95, 2.13, 6.94, 7.08, 0.14, 0.17)


def reactor(p, g, R):
    base.reactor(g, R, shell=BLU)
    cz = -1.48
    # power-up crate: yellow voxel cube with dark rivets and a pixel star on the back
    g.b(YEL, -0.70, 0.70, 3.80, 5.20, cz - 0.50, cz + 0.06)
    g.b(D, -0.74, 0.74, 3.76, 3.86, cz - 0.54, cz + 0.06)
    g.b(D, -0.74, 0.74, 5.14, 5.24, cz - 0.54, cz + 0.06)
    for sx in (-1, 1):
        g.b(D, sx * 0.64 if sx > 0 else -0.74, 0.74 if sx > 0 else -0.64, 3.76, 5.24, cz - 0.54, cz + 0.06)
    STAR = ["...O...", "..OWO..", "OOOWOOO", "OWWWWWO", ".OWWWO.", "OWWOWWO", "OO...OO"]
    for j, row in enumerate(STAR):
        for i, ch in enumerate(row):
            if ch == '.': continue
            k = D if ch == 'O' else (G if R.at(2) else WHT)
            x = -0.56 + i * 0.16; y = 5.04 - (j + 1) * 0.16
            g.b(k, x, x + 0.16, y, y + 0.16, cz - 0.58, cz - 0.50)
    for (x, y) in ((0.86, 5.70), (-0.80, 5.50), (0.0, 6.00)):                       # floating pixel coins
        coin(g, x, y, cz - 0.10, cz + 0.02, 0.07)


WING = [".........OO.",
        ".......OOWWO",
        ".....OOWWWWO",
        "....OWWWWWWO",
        "...OWWWBWWWO",
        "..OWWWBWWWBO",
        ".OWWWBWWWBO.",
        "OWWWBWWWBO..",
        "OWWBWWWBWO..",
        "OWBWWWBWWO..",
        "OWWWWBWWO...",
        ".OWWWWWO....",
        "..OWWWO.....",
        "...OOO......"]


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(BLU, 0.90, 1.24, 5.30, 6.10, -1.80, -1.58)
    kinds = {'O': D, 'W': WHT, 'B': G if R.at(2) else BLU}
    vox(g, WING, 1.10, 7.84, -1.86, -1.64, 0.20, kinds)
    for (i, j) in ((10, 1), (8, 3), (6, 5)):                                       # red highlight pixels
        x = 1.10 + i * 0.20; y = 7.84 - (j + 1) * 0.20
        g.b(RED, x + 0.04, x + 0.16, y + 0.04, y + 0.16, -1.64, -1.60, flat=True)


def core(p, g, R):
    import corebase
    def heart(g, R):
        vox(g, HEART_ROWS, -0.56, 0.58, -0.16, 0.16, 0.16, {'X': G, 'w': WHT, 'O': D})
    corebase.cube(g, R, body=RED, heart=heart)
    g.ring('Ring1', 1.12, 0.08, 0.08, n=8)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        vox(g, COIN_ROWS, 1.12 * math.cos(a) - 0.15, 1.12 * math.sin(a) + 0.15, -0.06, 0.06, 0.06, {'O': 'Ring2', 'Y': 'Ring1', 'W': 'Ring1'})
