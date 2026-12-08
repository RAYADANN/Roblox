import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# PUMPKIN "Jack Straw" - common (T0). Pumpkin head with carved glowing face under a patched scarecrow hat, straw tufts, green plaid shirt, denim.
THEME = {'name': 'pumpkin', 'rank': 5, 'jar': 0, 'glow': (1.0, 0.5, 0.05),
         'colors': {'Body': (1.0, 0.4, 0.04), 'Body2': (0.2, 0.48, 0.14), 'Body3': (0.95, 0.76, 0.28), 'Body4': (0.12, 0.26, 0.56),
                    'Dark': (0.1, 0.06, 0.03)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders']

def legs(p, g, R):
    base.legs(g, R, shell=B4, plate=B4)
    g.b(S, LX - 0.4, LX + 0.1, 2.24, 2.62, 0.6, 0.7)                    # orange patch
    stitchv(g, LX - 0.4, 2.24, 2.62, 0.7, 3)
    for (dx, dz, L) in ((-0.5, 0.3, 0.35), (-0.15, 0.62, 0.3), (0.25, 0.62, 0.35), (0.6, 0.2, 0.3), (0.6, -0.4, 0.3)):
        tuft(g, B3, (LX + dx, 1.12, dz), (dx * 0.4, -1, dz * 0.5), L, 0.12)
    g.b(B3, LX - 0.64, LX + 0.64, 1.1, 1.18, -0.62, 0.62)

def torso(p, g, R):
    base.torso(g, R, shell=B2, chest=B2, belly=B3)
    for y in (4.36, 4.9, 5.4):                                          # plaid lines
        g.b(D, -1.5, 1.5, y - 0.03, y + 0.03, -0.9, 0.72, flat=True)
    for x in (-1.06, 1.06):
        g.b(D, x - 0.03, x + 0.03, 3.94, 5.76, 0.66, 0.99, flat=True)
    g.b(B3, -1.06, 1.06, 3.18, 3.32, -0.66, 0.66)                       # rope belt
    tuft(g, B3, (0.3, 3.2, 0.66), (0.1, -1, 0.3), 0.4, 0.1)
    for (x, dx) in ((-0.7, -0.4), (-0.35, -0.1), (0.0, 0.0), (0.35, 0.1), (0.7, 0.4)):   # straw at the collar
        tuft(g, B3, (x, 5.9, 0.5), (dx, 0.6, 0.6), 0.42, 0.12)
    for (x, dx) in ((-0.8, -0.3), (-0.3, 0.0), (0.4, 0.1), (0.85, 0.3)):  # straw at the waist
        tuft(g, B3, (x, 3.1, 0.56), (dx, -0.7, 0.5), 0.4, 0.12)
    g.b(S, 1.0, 1.4, 4.2, 4.56, 0.6, 0.68)

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.86, 0.86, 6.2, 7.2, -0.74, 0.66)                          # pumpkin body
    g.b(S, -0.7, 0.7, 6.1, 7.32, -0.6, 0.72)
    for x in (-0.82, 0.82):
        g.b(S, x - 0.1, x + 0.1, 6.3, 7.1, -0.62, 0.56)
    for x in (-0.36, 0.36):                                             # rib grooves
        g.b('Dark', x - 0.03, x + 0.03, 6.14, 7.28, 0.7, 0.74, flat=True)
    for sx in (-1, 1):                                                  # carved triangle eyes
        q = [(sx * 0.12, 6.78), (sx * 0.62, 6.78), (sx * 0.37, 7.14)]
        g.plate(D, 'XY', q, 0.7, 0.76)
        g.plate('Eyes', 'XY', [(sx * 0.2, 6.83), (sx * 0.54, 6.83), (sx * 0.37, 7.06)], 0.72, 0.79)
    g.plate(D, 'XY', [(-0.1, 6.62), (0.1, 6.62), (0.0, 6.74)], 0.7, 0.77)
    g.b(D, -0.58, 0.58, 6.26, 6.52, 0.7, 0.76)                          # grin
    g.b('Eyes', -0.5, 0.5, 6.3, 6.48, 0.72, 0.79)
    for x in (-0.3, 0.1):
        g.b(S, x, x + 0.14, 6.38, 6.5, 0.72, 0.82)
    g.b(S, -0.12, 0.02, 6.28, 6.4, 0.72, 0.82)
    # scarecrow hat
    g.b(D, -1.02, 1.02, 7.3, 7.42, -0.92, 0.9)
    g.b(D, -0.58, 0.58, 7.42, 7.92, -0.56, 0.5)
    g.b(B2, -0.6, 0.6, 7.44, 7.56, -0.58, 0.52)
    g.b(S, 0.12, 0.42, 7.6, 7.84, 0.48, 0.54)                          # patch
    g.b(B2, -0.1, 0.1, 7.9, 8.12, -0.1, 0.1)                            # stem poking through
    g.b(B2, 0.06, 0.36, 7.98, 8.04, -0.06, 0.14)
    for (a, L) in ((0.4, 0.4), (1.2, 0.36), (2.0, 0.4), (2.9, 0.42), (3.7, 0.36), (4.6, 0.4), (5.5, 0.38)):
        tuft(g, B3, (0.9 * math.cos(a), 7.3, 0.82 * math.sin(a)), (math.cos(a), -0.5, math.sin(a)), L, 0.12)

def fist(g, R):
    g.b(B3, 1.48, 2.7, 2.36, 2.72, -0.56, 0.56)
    for (x, z, L) in ((1.6, -0.35, 0.5), (1.9, 0.0, 0.62), (2.25, 0.35, 0.55), (2.55, -0.2, 0.5), (2.1, -0.4, 0.45), (1.7, 0.35, 0.5)):
        tuft(g, B3, (x, 2.36, z), (0, -1, 0.15), L, 0.13)
    g.b(B3, 1.4, 2.78, 2.6, 2.7, -0.62, 0.62)

def arms(p, g, R):
    base.arms(g, R, shell=B2, gaunt=B2, fist=fist)
    for y in (3.3, 3.7):
        g.b(D, 1.4, 2.78, y - 0.03, y + 0.03, -0.66, 0.66, flat=True)
    g.b(S, 2.76, 2.82, 4.4, 4.8, -0.2, 0.2)

def shoulders(p, g, R):
    base.shoulders(g, R, shell=B2, layers=1)
    g.b(S, 1.66, 2.42, 6.48, 6.98, -0.38, 0.34)                         # mini pumpkin
    g.b(S, 1.58, 2.5, 6.56, 6.9, -0.3, 0.26)
    g.b(D, 2.02, 2.06, 6.5, 6.96, 0.32, 0.37, flat=True)
    g.b(B2, 1.98, 2.1, 6.96, 7.14, -0.06, 0.06)
    g.b(B2, 2.06, 2.28, 7.08, 7.12, -0.04, 0.1)
    for (x, z, dx) in ((1.3, 0.6, -0.4), (2.8, 0.6, 0.5), (2.8, -0.5, 0.5)):
        tuft(g, B3, (x, 5.7, z), (dx, -0.6, 0.3), 0.36, 0.11)
