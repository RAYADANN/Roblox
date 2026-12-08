import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# LIZARD "Gex-Mutant" - mid (T2). Teal scales, yellow belly plates, orange head frills, spine crest, snout with teeth, claws, tail.
THEME = {'name': 'lizard', 'rank': 14, 'jar': 2, 'glow': (0.4, 1.0, 0.12),
         'colors': {'Body': (0.07, 0.5, 0.37), 'Body2': (0.96, 0.8, 0.28), 'Body3': (1.0, 0.42, 0.05), 'Body4': (0.93, 0.89, 0.74),
                    'Dark': (0.03, 0.13, 0.1)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders', 'reactor']

def scales(g, face, pl, u0, u1, v0, v1, k=D, n=3, m=2):
    for j in range(m):
        for i in range(n):
            off = 0.5 * (j % 2)
            u = u0 + (u1 - u0) * (i + 0.25 + off * 0.5) / n
            v = v0 + (v1 - v0) * (j + 0.5) / m
            g.f(k, face, pl, u, u + (u1 - u0) / n * 0.5, v - 0.06, v + 0.06, 0, 0.04, flat=True)

def legs(p, g, R):
    base.legs(g, R, shell=S, plate=B2, foot='claw')
    for y in (2.3, 2.6):
        spk(g, B3, (LX + 0.6, y, -0.2), (LX + 0.98, y + 0.18, -0.35), 0.18)
    scales(g, 'S', LX + 0.62, -0.5, 0.4, 1.2, 1.8, n=3, m=2) if False else None

def torso(p, g, R):
    base.torso(g, R, shell=S, chest=S, belly=B2)
    for i, y in enumerate((5.82, 5.42, 5.02, 4.62, 4.22, 3.82)):        # back spines
        h = (0.5, 0.62, 0.66, 0.6, 0.5, 0.4)[i]
        g.taper(B3, (0, y, -0.98), (0, y + 0.22, -1.0 - h), 0.14, 0.36, 0.04, 0.1, up=(1, 0, 0))
    for (x, y) in ((-1.28, 4.4), (-1.0, 4.25), (1.0, 4.25), (1.28, 4.4)):
        g.b(B2, x - 0.1, x + 0.1, y - 0.1, y + 0.1, 0.62, 0.7)
    for y in (3.45, 3.78):
        g.b(B2, -0.8, 0.8, y - 0.04, y + 0.04, 0.5, 0.6)

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.68, 0.68, 6.12, 7.22, -0.66, 0.5)                         # skull
    g.b(S, -0.52, 0.52, 6.18, 6.74, 0.5, 1.36)                          # snout
    g.b(B2, -0.48, 0.48, 6.06, 6.22, 0.36, 1.3)                         # jaw
    g.b(S, -0.42, 0.42, 6.74, 6.84, 0.5, 1.2)
    g.b(D, -0.5, 0.5, 6.2, 6.26, 0.6, 1.38, flat=True)                  # mouth line
    for x in (-0.38, -0.18, 0.18, 0.38):
        g.b(B4, x - 0.05, x + 0.05, 6.12, 6.22, 1.24, 1.32)
    for x in (-0.38, 0.38):
        g.b(B4, x - 0.05, x + 0.05, 6.12, 6.28, 0.6, 0.68) if False else None
    g.b(D, 0.12, 0.26, 6.62, 6.72, 1.3, 1.4, sym=True)                  # nostrils
    face_eye(g, 0.14, 0.52, 6.84, 7.12, 0.5, slit=True, sym=True)       # eyes on the forehead front
    g.b(S, 0.08, 0.62, 7.12, 7.24, 0.4, 0.66, sym=True)                 # brow ridge
    for i in range(5):                                                  # crest
        z = 0.32 - i * 0.24; h = (0.42, 0.62, 0.72, 0.6, 0.4)[i]
        g.b(B3, -0.06, 0.06, 7.2, 7.22 + h, z - 0.1, z + 0.1)
        g.b(B3, -0.04, 0.04, 7.2 + h, 7.32 + h, z - 0.05, z + 0.05)
        if R.at(2): g.b(G, -0.075, 0.075, 7.3, 7.36, z - 0.05, z + 0.05)
    for sx in (-1, 1):                                                  # side frills
        g.plate(B3, 'ZY', [(0.3, 6.3), (-0.5, 6.25), (-0.55, 7.5), (0.1, 7.2)], sx * 0.7, sx * 0.78) if sx > 0 else g.plate(B3, 'ZY', [(0.3, 6.3), (-0.5, 6.25), (-0.55, 7.5), (0.1, 7.2)], -0.78, -0.7)
        for (z, y) in ((0.05, 7.2), (-0.25, 7.36), (-0.5, 7.45)):
            g.st(D, (sx * 0.8, 6.4, 0.0), (sx * 0.8, y, z), 0.06, 0.06, up=(1, 0, 0))
    g.vent('K', -0.66, -0.4, 0.4, 6.4, 6.9, 3, back=G)

def claw(g, R):
    g.b(D, 1.42, 2.74, 2.36, 2.72, -0.6, 0.6)
    g.b(S, 1.48, 2.68, 2.2, 2.4, -0.5, 0.56)
    for x in (1.66, 2.08, 2.5):
        g.taper(B4, (x, 2.3, 0.4), (x, 1.84, 0.92), 0.2, 0.18, 0.04, 0.04, up=(1, 0, 0))
    g.taper(B4, (1.44, 2.3, 0.2), (1.2, 1.9, 0.6), 0.16, 0.16, 0.04, 0.04, up=(0, 1, 0))

def arms(p, g, R):
    base.arms(g, R, shell=S, gaunt=S, fist=claw)
    for y in (3.1, 3.5):
        g.taper(B3, (2.84, y, 0.0), (3.2, y + 0.24, -0.08), 0.16, 0.26, 0.04, 0.06, up=(0, 0, 1))
    for (u, v) in ((-0.3, 4.5), (0.0, 4.8), (0.3, 4.5)):
        g.f(B2, 'F', 0.42, 1.7 + (u + 0.3) * 0.9, 1.9 + (u + 0.3) * 0.9, v - 0.08, v + 0.08, 0, 0.05)

def shoulders(p, g, R):
    base.shoulders(g, R, shell=S, layers=2)
    for (x, h) in ((1.5, 0.4), (1.85, 0.6), (2.2, 0.7), (2.55, 0.5)):
        g.taper(B3, (x, 6.78, 0.0), (x + 0.1, 6.8 + h, -0.12), 0.1, 0.36, 0.03, 0.1, up=(1, 0, 0))
    for (x, z) in ((1.5, 0.5), (1.9, 0.5), (2.3, 0.5)):
        g.b(B2, x - 0.12, x + 0.12, 6.1, 6.34, 0.74, 0.8)

def reactor(p, g, R):
    base.reactor(g, R, shell=S)
    g.b(B2, -0.6, 0.6, 3.9, 5.1, -1.48, -1.4)
    for y in (4.2, 4.5, 4.8):
        g.b(D, -0.62, 0.62, y - 0.03, y + 0.03, -1.52, -1.46, flat=True)
    btent(g, S, [(0.0, 3.8, -1.3), (0.1, 2.6, -1.75), (0.5, 1.2, -1.95), (1.3, 0.5, -1.9), (2.1, 0.7, -1.5), (2.4, 1.3, -1.1)], 0.34, 0.1)
    for (x, y, z) in ((0.1, 3.0, -1.7), (0.3, 1.9, -1.9), (0.85, 0.9, -1.98), (1.6, 0.75, -1.8)):
        g.taper(B3, (x, y + 0.2, z), (x, y + 0.55, z - 0.05), 0.08, 0.26, 0.03, 0.08, up=(1, 0, 0))
