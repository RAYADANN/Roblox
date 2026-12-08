import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# ZOMBIE "Stitchy" - common (T0). Torn purple shirt over green skin, stitches everywhere, mismatched eyes, spiky hair.
THEME = {'name': 'zombie', 'rank': 3, 'jar': 0, 'glow': (0.45, 1.0, 0.15),
         'colors': {'Body': (0.36, 0.62, 0.26), 'Body2': (0.36, 0.14, 0.52), 'Body3': (0.36, 0.22, 0.12), 'Body4': (0.92, 0.85, 0.62),
                    'Dark': (0.09, 0.11, 0.08)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders']

def legs(p, g, R):
    base.legs(g, R, shell=B3, plate=S)
    for x in (LX - 0.42, LX - 0.05, LX + 0.36):                       # torn hem over the green shin
        g.plate(B3, 'XY', [(x - 0.13, 2.14), (x + 0.13, 2.14), (x, 1.9)], 0.58, 0.66)
    g.b(B4, LX - 0.36, LX + 0.2, 2.24, 2.6, 0.6, 0.7)                  # thigh patch
    stitchv(g, LX - 0.36, 2.24, 2.6, 0.7, 3)
    stitchv(g, LX + 0.2, 2.24, 2.6, 0.7, 3)
    stitch(g, LX - 0.5, LX + 0.5, 1.5, 0.8, 4)                         # stitch across shin plate

def torso(p, g, R):
    base.torso(g, R, shell=B2, chest=S, belly=S)
    for sx in (-1, 1):                                                 # stitches over the green pecs
        stitch(g, sx * 0.72 if sx > 0 else -1.4, 1.4 if sx > 0 else -0.72, 5.62 if sx > 0 else 5.0, 0.99, 4)
    for x in (-0.95, -0.55, 0.55, 0.95):                               # torn hem
        g.plate(B2, 'XY', [(x - 0.14, 3.3), (x + 0.14, 3.3), (x, 3.04)], 0.5, 0.58)
    g.b(B4, 0.86, 1.36, 3.98, 4.08, 0.6, 0.66)
    g.b(B4, -1.4, -1.0, 4.62, 5.0, 0.7, 0.78)                           # patch
    stitchv(g, -1.2, 4.62, 5.0, 0.79, 3)
    g.b(S, -0.22, 0.22, 5.74, 6.02, 0.36, 0.5)                          # neck skin

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.74, 0.74, 6.12, 7.32, -0.64, 0.6)
    g.b(D, -0.78, 0.78, 6.08, 6.18, -0.68, 0.64)
    g.b(D, -0.79, 0.79, 7.26, 7.5, -0.7, 0.42)                          # hair cap
    for (x, z, h) in ((-0.52, 0.18, 0.28), (-0.18, -0.2, 0.44), (0.18, 0.1, 0.36), (0.52, -0.3, 0.26), (0.0, 0.28, 0.2)):
        g.b(D, x - 0.16, x + 0.16, 7.46, 7.46 + h, z - 0.16, z + 0.16)
        g.b(D, x - 0.08, x + 0.08, 7.42 + h, 7.6 + h, z - 0.08, z + 0.08)
    for x in (-0.6, -0.3, 0.0, 0.3, 0.6):                               # fringe
        g.b(D, x - 0.12, x + 0.12, 7.14, 7.3, 0.4, 0.66)
    face_eye(g, 0.14, 0.58, 6.66, 7.06, 0.62)                           # big eye
    face_eye(g, -0.52, -0.22, 6.72, 6.98, 0.62)                         # small eye
    g.b(S, -0.08, 0.1, 6.52, 6.66, 0.6, 0.72)                           # nose
    g.b(D, -0.46, 0.42, 6.26, 6.44, 0.56, 0.66)                         # mouth
    for x0 in (-0.3, 0.06, 0.24):
        g.b(B4, x0, x0 + 0.12, 6.34, 6.43, 0.6, 0.68)
    stitchv(g, -0.6, 6.2, 6.62, 0.61, 2)                                # cheek scar
    stitch(g, -0.6, 0.2, 7.12, 0.61, 4, h=0.16)
    g.b(S, 0.74, 0.88, 6.5, 6.9, -0.14, 0.14, sym=True)                 # ears
    g.b(B4, 0.86, 0.92, 6.6, 6.78, -0.06, 0.06)
    g.vent('K', -0.64, -0.4, 0.4, 6.4, 6.9, 3)

def fist(g, R):
    g.b(D, 1.42, 2.74, 2.36, 2.72, -0.6, 0.6)
    for i in range(4):
        x0 = 1.43 + i * 0.33
        g.b(S, x0, x0 + 0.30, 1.86 + (0.06 if i % 2 else 0), 2.40, -0.10, 0.62)
    g.b(S, 1.30, 1.44, 2.02, 2.52, -0.02, 0.46)

def arms(p, g, R):
    base.arms(g, R, shell=B2, gaunt=S, fist=fist)
    for z in (-0.3, 0.1):                                               # torn sleeve hanging over elbow
        g.plate(B2, 'ZY', [(z - 0.14, 4.32), (z + 0.14, 4.32), (z, 4.0)], 2.32, 2.44)
    stitch(g, 1.5, 2.68, 2.92, 0.64, 5)                                 # wrist stitches
    stitchv(g, 2.0, 3.0, 3.8, 0.66, 4) if False else None

def shoulders(p, g, R):
    base.shoulders(g, R, shell=B2, layers=1)
    g.b(B4, 1.5, 2.3, 6.48, 6.6, -0.44, 0.3)                            # patch on top
    stitch(g, 1.5, 2.3, 6.6, 0.0, 4, h=0.06) if False else None
    for x in (1.6, 1.9, 2.2):
        g.b(D, x - 0.025, x + 0.025, 6.58, 6.64, -0.5, 0.36)
    for x in (1.45, 1.85, 2.25, 2.62):                                  # torn front edge
        g.plate(B2, 'XY', [(x - 0.13, 5.64), (x + 0.13, 5.64), (x, 5.4)], 0.7, 0.8)
