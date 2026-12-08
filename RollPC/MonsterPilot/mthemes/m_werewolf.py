import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# WEREWOLF "Howler" - mid (T2). Shaggy grey-brown fur blocks, wolf muzzle with fangs, tall ears, torn blue shirt with claw slashes, bushy tail.
THEME = {'name': 'werewolf', 'rank': 15, 'jar': 1, 'glow': (1.0, 0.82, 0.08),
         'colors': {'Body': (0.34, 0.28, 0.26), 'Body2': (0.66, 0.58, 0.5), 'Body3': (0.13, 0.3, 0.62), 'Body4': (0.94, 0.9, 0.78),
                    'Dark': (0.07, 0.05, 0.05)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders', 'reactor']

def legs(p, g, R):
    base.legs(g, R, shell=B3, plate=S, foot='claw')
    for (dx, dz) in ((-0.5, 0.3), (-0.2, 0.62), (0.2, 0.62), (0.55, 0.3), (0.6, -0.3), (-0.5, -0.4)):   # fur at the torn cuffs
        tuft(g, S, (LX + dx, 1.92, dz), (dx * 0.5, -1, dz * 0.4), 0.42, 0.18)
    g.st(D, (LX - 0.45, 2.7, 0.66), (LX + 0.1, 2.3, 0.66), 0.06, 0.04, up=(0, 0, 1))
    g.st(D, (LX - 0.3, 2.74, 0.66), (LX + 0.25, 2.34, 0.66), 0.06, 0.04, up=(0, 0, 1))

def torso(p, g, R):
    base.torso(g, R, shell=B3, chest=B2, belly=S)
    for (a, b) in (((-1.4, 5.3, 0.72), (-0.75, 4.3, 0.72)), ((-1.3, 5.5, 0.72), (-0.65, 4.5, 0.72)), ((-1.15, 5.65, 0.72), (-0.55, 4.7, 0.72))):
        g.st(D, a, b, 0.07, 0.05, up=(0, 0, 1))                          # claw slashes
    for (x, dx) in ((-0.8, -0.5), (-0.45, -0.2), (0.0, 0.0), (0.45, 0.2), (0.8, 0.5)):
        tuft(g, B2, (x, 5.92, 0.42), (dx, 0.5, 0.8), 0.46, 0.2)          # chest fur bursting out of the collar
    for (x, dx) in ((-0.9, -0.3), (0.0, 0.0), (0.9, 0.3)):
        tuft(g, S, (x, 3.3, 0.55), (dx, -0.6, 0.6), 0.36, 0.18)
    for y in (4.1, 4.6, 5.1):
        tuft(g, S, (0, y, -1.0), (0, 0.4, -1), 0.4, 0.22)

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.7, 0.7, 6.12, 7.28, -0.66, 0.56)
    g.b(B2, -0.42, 0.42, 6.16, 6.72, 0.56, 1.24)                         # muzzle
    g.b(S, -0.32, 0.32, 6.72, 6.84, 0.56, 1.0)
    g.b(D, -0.2, 0.2, 6.56, 6.78, 1.18, 1.32)                           # nose
    g.b(D, -0.44, 0.44, 6.3, 6.36, 0.7, 1.27, flat=True)                # mouth
    for x in (-0.3, 0.3):
        g.taper(B4, (x, 6.36, 1.18), (x, 6.1, 1.2), 0.12, 0.1, 0.03, 0.03, up=(0, 0, 1))
    face_eye(g, 0.14, 0.5, 6.86, 7.06, 0.56, slit=True, sym=True)
    g.st(D, (0.1, 7.18, 0.62), (0.6, 7.08, 0.62), 0.12, 0.1, up=(0, 1, 0), sym=True)
    for sx in (-1, 1):                                                  # tall ears
        g.b(S, sx * 0.62 - 0.22, sx * 0.62 + 0.22, 7.26, 7.6, -0.3, 0.1)
        g.b(S, sx * 0.64 - 0.15, sx * 0.64 + 0.15, 7.58, 7.88, -0.24, 0.04)
        g.b(S, sx * 0.66 - 0.08, sx * 0.66 + 0.08, 7.86, 8.12, -0.18, -0.02)
        g.b(B4, sx * 0.62 - 0.12, sx * 0.62 + 0.12, 7.3, 7.7, 0.08, 0.14)
        for (y, L) in ((6.5, 0.4), (6.85, 0.36)):                         # cheek fur
            tuft(g, B2, (sx * 0.7, y, 0.2), (sx, -0.3, -0.1), L, 0.2)
    tuft(g, S, (0, 7.28, -0.3), (0, 0.5, -1), 0.5, 0.26)
    g.vent('K', -0.66, -0.4, 0.4, 6.4, 6.9, 3)

def claw(g, R):
    g.b(D, 1.42, 2.74, 2.36, 2.72, -0.6, 0.6)
    g.b(S, 1.44, 2.72, 2.0, 2.4, -0.55, 0.6)
    for x in (1.6, 1.94, 2.28, 2.6):
        g.taper(B4, (x, 2.1, 0.5), (x, 1.84, 1.0), 0.16, 0.16, 0.04, 0.04, up=(1, 0, 0))

def arms(p, g, R):
    base.arms(g, R, shell=S, gaunt=S, fist=claw)
    for (y, L) in ((4.1, 0.46), (3.7, 0.4), (3.3, 0.36)):
        tuft(g, B2, (2.74, y, 0.0), (1, -0.4, -0.3), L, 0.2)
    tuft(g, B2, (2.0, 4.14, -0.74), (0, -0.3, -1), 0.4, 0.2)
    g.b(B3, 1.56, 2.4, 4.7, 5.08, -0.46, 0.46)                           # shirt sleeve rag

def shoulders(p, g, R):
    base.shoulders(g, R, shell=S, layers=2)
    for (x, z, h) in ((1.45, 0.4, 0.5), (1.85, 0.0, 0.7), (2.25, -0.3, 0.6), (2.6, 0.3, 0.45), (2.0, 0.5, 0.4)):   # mane
        tuft(g, B2, (x, 6.7, z), (0.3, 1, -0.4), h, 0.26)
    for (x, dz) in ((1.4, 1), (2.0, 1), (2.6, 1)):
        tuft(g, S, (x, 5.7, 0.74), (0, -0.7, 1), 0.36, 0.2)

def reactor(p, g, R):
    base.reactor(g, R, shell=S)
    pts = crv([(0, 4.0, -1.4), (0.15, 4.6, -1.9), (0.5, 5.6, -1.95), (0.9, 6.5, -1.7)], 8)
    for i, q in enumerate(pts):
        r = 0.32 + 0.08 * math.sin(i * 0.5) - i * 0.015
        g.b(S if i % 3 else B2, q.x - r, q.x + r, q.y - r, q.y + r, q.z - r * 0.8, q.z + r * 0.8)
    g.b(B2, 0.7, 1.12, 6.5, 6.92, -1.9, -1.5)
    g.b(D, -0.3, 0.3, 4.1, 4.5, -1.52, -1.4)
