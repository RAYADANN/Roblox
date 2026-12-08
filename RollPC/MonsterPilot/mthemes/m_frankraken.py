import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# FRANKEN-KRAKEN "Dr. Tentacoil" - wow (T3). Frankenstein flat-top head with neck bolts and stitches, kraken tentacles
# (beard, wings, coils), copper Tesla coils on the pauldrons, lightning everywhere. Chest jar = lightning capsule (T3).
# NOTE: different from the robot theme 'kraken' (purple octopus mantle head) - here the base is a green Frankenstein.
THEME = {'name': 'frankraken', 'rank': 25, 'jar': 3, 'glow': (0.2, 0.85, 1.0),
         'colors': {'Body': (0.45, 0.7, 0.5), 'Body2': (0.46, 0.13, 0.62), 'Body3': (1.0, 0.58, 0.74), 'Body4': (0.86, 0.42, 0.12),
                    'Dark': (0.07, 0.07, 0.09)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders', 'reactor', 'wings']

def legs(p, g, R):
    base.legs(g, R, shell=B2, plate=B4)
    btent(g, B2, [(LX + 0.7, 1.1, 0.3), (LX + 0.4, 1.3, 0.75), (LX - 0.3, 1.5, 0.75), (LX - 0.7, 1.7, 0.2)], 0.14, 0.11, suck=B3, sdir=(0, 0, 1))
    stitch(g, LX - 0.4, LX + 0.4, 2.48, 0.68, 4)
    zig(g, G, (LX + 0.66, 2.7, 0.3), (LX + 0.7, 2.0, 0.5), n=3, amp=0.06, w=0.05)

def torso(p, g, R):
    base.torso(g, R, shell=S, chest=B4, belly=S)
    stitch(g, -1.0, 1.0, 3.6, 0.6, 7)
    stitchv(g, -1.3, 4.1, 5.6, 0.76, 5)
    for sx in (-1, 1):                                                   # copper cables jar -> collar
        btent(g, B4, [(sx * 0.6, 4.8, 0.72), (sx * 0.95, 5.3, 1.05), (sx * 0.8, 5.85, 0.7), (sx * 0.4, 6.0, 0.45)], 0.08, 0.07)
        zig(g, G, (sx * 0.72, 4.7, 0.76), (sx * 1.35, 4.0, 0.7), n=4, amp=0.08, w=0.05)
    btent(g, B2, [(-1.12, 3.3, 0.5), (-0.6, 3.1, 0.8), (0.2, 3.2, 0.82), (0.8, 3.4, 0.72), (1.12, 3.7, 0.4)], 0.13, 0.11, suck=B3, sdir=(0, 0, 1))

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.74, 0.74, 6.12, 7.4, -0.62, 0.6)
    g.b(D, -0.78, 0.78, 7.34, 7.68, -0.68, 0.48)                         # flat-top hair
    for x in (-0.6, -0.3, 0.0, 0.3, 0.6):
        g.b(D, x - 0.13, x + 0.13, 7.18, 7.36, 0.44, 0.66)
    g.b(S, -0.7, 0.7, 6.98, 7.12, 0.58, 0.72)                            # brow
    stitch(g, -0.55, 0.55, 7.25, 0.68, 5, h=0.14) if False else None
    stitch(g, -0.5, 0.5, 7.06, 0.73, 5, h=0.12)
    face_eye(g, 0.14, 0.52, 6.66, 6.94, 0.62, sym=True)
    g.b(D, -0.46, 0.46, 6.34, 6.42, 0.58, 0.66)
    for x in (-0.3, -0.1, 0.1, 0.3):
        g.b(D, x - 0.02, x + 0.02, 6.28, 6.48, 0.6, 0.68)
    g.b(S, -0.07, 0.09, 6.5, 6.64, 0.6, 0.72)
    for sx in (-1, 1):                                                   # neck bolts
        g.b(B4, sx * 0.86 - 0.12, sx * 0.86 + 0.12, 6.2, 6.44, -0.12, 0.12)
        g.b(B4, sx * 1.02 - 0.06, sx * 1.02 + 0.06, 6.14, 6.5, -0.18, 0.18)
        g.b(G, sx * 1.1 - 0.03, sx * 1.1 + 0.03, 6.24, 6.4, -0.08, 0.08)
        zig(g, G, (sx * 1.12, 6.4, 0.0), (sx * 1.4, 7.0, 0.1), n=3, amp=0.07, w=0.045)
    for (x, L) in ((-0.42, 0.9), (-0.14, 1.0), (0.14, 1.0), (0.42, 0.9)):   # tentacle beard
        btent(g, B2, [(x, 6.22, 0.56), (x * 1.1, 5.95, 0.74), (x * 1.2, 5.84 + 0.1 * (1 - L), 0.9), (x * 1.3, 6.0, 1.04)], 0.1, 0.05, suck=B3, sdir=(0, 0, -1))
    g.vent('K', -0.62, -0.4, 0.4, 6.4, 6.9, 3, back=G)

def arms(p, g, R):
    base.arms(g, R, shell=S, gaunt=B4)
    btent(g, B2, [(2.8, 3.9, -0.4), (2.86, 3.6, 0.3), (2.2, 3.3, 0.72), (1.4, 3.06, 0.4)], 0.12, 0.1, suck=B3, sdir=(1, 0, 0))
    stitch(g, 1.62, 2.34, 4.5, 0.44, 4)
    zig(g, G, (2.4, 4.9, 0.3), (2.45, 4.35, 0.32), n=3, amp=0.05, w=0.045)

def shoulders(p, g, R):
    base.shoulders(g, R, shell=B4, layers=3)
    for i in range(5):                                                   # Tesla coil on the pad
        r = 0.26 - i * 0.025
        g.b(B4 if i % 2 == 0 else D, 2.0 - r, 2.0 + r, 6.9 + i * 0.12, 7.0 + i * 0.12, -r, r)
    g.b(D, 1.86, 2.14, 7.48, 7.52, -0.14, 0.14)
    g.b(G, 1.9, 2.1, 7.5, 7.6, -0.1, 0.1)
    zig(g, G, (2.0, 7.55, 0.0), (2.7, 7.3, 0.2), n=3, amp=0.07, w=0.05)
    zig(g, G, (2.0, 7.55, 0.0), (1.45, 7.35, -0.2), n=3, amp=0.07, w=0.045)
    btent(g, B2, [(2.6, 6.6, 0.4), (3.0, 6.9, 0.5), (3.3, 6.6, 0.4), (3.2, 6.2, 0.3)], 0.14, 0.06, suck=B3, sdir=(0, -1, 0))

def reactor(p, g, R):
    base.reactor(g, R, shell=B4)
    g.b(D, -0.5, 0.5, 3.9, 5.2, -1.48, -1.38)
    g.b(G, -0.4, 0.4, 4.0, 5.1, -1.5, -1.46)
    for y in (4.3, 4.62, 4.94):
        g.b(B4, -0.44, 0.44, y, y + 0.05, -1.54, -1.48, flat=True)
    for sx in (-1, 1):
        for i in range(4):
            g.b(B4 if i % 2 == 0 else D, sx * 0.62 - 0.14, sx * 0.62 + 0.14, 5.42 + i * 0.12, 5.52 + i * 0.12, -1.34, -1.06)
        g.b(G, sx * 0.62 - 0.07, sx * 0.62 + 0.07, 5.9, 6.02, -1.27, -1.13)

def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.8
    btent(g, B2, [(1.1, 6.0, -1.6), (1.9, 6.9, z), (2.7, 7.5, z), (3.3, 7.46, z), (3.44, 7.1, z), (3.2, 6.94, z)], 0.26, 0.07, suck=B3, sdir=(0, -1, 0))
    btent(g, B2, [(1.14, 5.64, -1.62), (2.2, 5.8, z), (3.1, 5.5, z), (3.44, 5.06, z), (3.2, 4.86, z)], 0.24, 0.07, suck=B3, sdir=(0, -1, 0))
    btent(g, B2, [(1.1, 5.3, -1.6), (1.7, 4.6, z), (2.4, 4.0, z), (2.92, 4.06, z), (2.94, 4.36, z)], 0.22, 0.06, suck=B3, sdir=(0, 1, 0))
    for (x, y) in ((3.2, 6.94), (3.2, 4.86), (2.94, 4.36)):
        g.b(G, x - 0.07, x + 0.07, y - 0.07, y + 0.07, z - 0.07, z + 0.07)
    zig(g, G, (3.25, 6.9, z + 0.05), (3.3, 5.0, z + 0.05), n=5, amp=0.12, w=0.05)
