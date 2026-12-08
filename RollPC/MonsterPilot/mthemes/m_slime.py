import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# SLIME "Gloop" - common (T0). Purple goo: melting dome head, huge eyes, drips and bubbles on every part, puddle feet.
THEME = {'name': 'slime', 'rank': 4, 'jar': 1, 'glow': (1.0, 0.35, 0.6),
         'colors': {'Body': (0.5, 0.13, 0.86), 'Body2': (0.78, 0.5, 1.0), 'Body3': (0.26, 0.05, 0.46), 'Body4': (1.0, 0.45, 0.6),
                    'Dark': (0.1, 0.04, 0.16)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders']

def legs(p, g, R):
    base.legs(g, R, shell=S, plate=B2)
    g.b(B3, LX - 0.98, LX + 0.98, 0.01, 0.1, -1.25, 1.55)               # puddle
    g.b(B3, LX - 0.7, LX + 1.2, 0.02, 0.12, 1.0, 1.85)
    drip(g, S, LX + 0.62, 2.7, 0.3, 0.6, 0.18)
    drip(g, S, LX - 0.3, 2.12, 0.72, 0.5, 0.16)
    drip(g, S, LX + 0.25, 1.1, 0.68, 0.45, 0.14)
    for (x, y, z) in ((LX + 0.66, 1.4, -0.3), (LX - 0.2, 2.5, 0.7), (LX + 0.3, 0.5, 1.15)):
        g.b(B2, x - 0.07, x + 0.07, y - 0.07, y + 0.07, z - 0.07, z + 0.07)

def torso(p, g, R):
    base.torso(g, R, shell=S, chest=S, belly=B2)
    for (x, L) in ((-1.2, 0.7), (-0.85, 0.45), (0.9, 0.6), (1.25, 0.4)):
        drip(g, S, x, 4.72, 0.82, L, 0.2)
    for (x, L) in ((-0.5, 0.35), (0.45, 0.5)):
        drip(g, S, x, 3.3, 0.62, L, 0.16)
    g.vsphere(S, (0.0, 5.98, -0.1), (0.95, 0.22, 0.6), n=2)              # goo collar
    for (x, y, z, r) in ((-1.25, 5.3, 0.76, 0.09), (1.05, 4.4, 0.7, 0.07), (-0.9, 4.25, 0.68, 0.06), (0.3, 3.75, 0.6, 0.07), (1.3, 5.62, 0.75, 0.06)):
        g.b(B2, x - r, x + r, y - r, y + r, z - r, z + r)

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.76, 0.76, 6.12, 7.1, -0.66, 0.62)
    g.vsphere(S, (0.0, 7.08, -0.02), (0.78, 0.5, 0.68), n=3)
    g.vsphere(S, (0.25, 7.62, -0.05), (0.32, 0.2, 0.3), n=2)
    g.b(B2, -0.1, 0.1, 7.84, 8.04, -0.12, 0.08)
    face_eye(g, 0.1, 0.62, 6.6, 7.18, 0.62, sym=True)
    for sx in (-1, 1):
        g.b(B2, sx * 0.4 - 0.06, sx * 0.4 + 0.06, 6.98, 7.1, 0.69, 0.74)     # eye shine
    g.b(D, -0.42, 0.42, 6.22, 6.46, 0.56, 0.66)
    g.b(B4, -0.2, 0.2, 6.24, 6.34, 0.6, 0.68)
    for (x, L) in ((-0.62, 0.5), (0.52, 0.38), (0.0, 0.22)):
        drip(g, S, x, 6.16, 0.56, L, 0.18)
    for (x, y, z) in ((-0.55, 7.35, 0.4), (0.62, 6.45, 0.6), (0.7, 7.25, -0.3)):
        g.b(B2, x - 0.08, x + 0.08, y - 0.08, y + 0.08, z - 0.08, z + 0.08)

def arms(p, g, R):
    base.arms(g, R)
    g.vsphere(S, (2.0, 4.15, -0.42), (0.42, 0.3, 0.28), n=2)                 # goo blob on elbow
    for (z, L) in ((-0.4, 0.55), (0.2, 0.4)):
        drip(g, S, 2.8, 3.0, z, L, 0.14)
    drip(g, S, 2.0, 2.84, 0.68, 0.4, 0.16)
    g.b(B2, 2.74, 2.86, 3.5, 3.62, 0.2, 0.32)

def shoulders(p, g, R):
    base.shoulders(g, R, shell=S, layers=1)
    g.vsphere(S, (2.03, 6.55, 0.0), (0.72, 0.3, 0.62), n=2)
    g.vsphere(S, (2.2, 6.85, -0.1), (0.3, 0.16, 0.26), n=2)
    for (x, L) in ((1.45, 0.5), (2.55, 0.35), (2.05, 0.25)):
        drip(g, S, x, 5.66, 0.8, L, 0.16)
    drip(g, S, 2.88, 6.1, 0.3, 0.45, 0.14)
    g.b(B2, 1.7, 1.84, 6.84, 6.98, 0.3, 0.44)
