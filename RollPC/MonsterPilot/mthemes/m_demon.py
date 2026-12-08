import base
from base import D, A, G, LX
from tlib import *
from mlib import *
S, B2, B3, B4 = 'Body', 'Body2', 'Body3', 'Body4'

# DEMON CHIMERA "Infernax" - wow (T3). Crimson + obsidian, curled ram horns, fangs, spiked horned pauldrons, bat wings,
# goat hooves, snake-headed chimera tail, glowing veins. Chest jar = void reliquary (T4).
THEME = {'name': 'demon', 'rank': 24, 'jar': 4, 'glow': (1.0, 0.36, 0.03),
         'colors': {'Body': (0.62, 0.05, 0.07), 'Body2': (0.1, 0.06, 0.13), 'Body3': (0.93, 0.85, 0.63), 'Body4': (0.4, 0.06, 0.3),
                    'Dark': (0.05, 0.02, 0.04)}}
SLOTS = ['legs', 'torso', 'head', 'arms', 'shoulders', 'reactor', 'wings']

def hoof(g, R):
    g.b(B2, LX - 0.64, LX + 0.64, 0.2, 0.8, -0.86, 1.0)
    for x0, x1 in ((LX - 0.62, LX - 0.04), (LX + 0.04, LX + 0.62)):
        g.b(B2, x0, x1, 0.06, 0.5, 0.9, 1.4)
        g.b(B3, x0 + 0.04, x1 - 0.04, 0.06, 0.2, 1.36, 1.5)
    g.b(G, LX - 0.5, LX + 0.5, 0.56, 0.62, 0.98, 1.04)

def legs(p, g, R):
    base.legs(g, R, shell=S, plate=B2, foot=hoof)
    for (dx, dz) in ((-0.5, 0.4), (-0.15, 0.66), (0.2, 0.66), (0.55, 0.4), (0.62, -0.2)):   # goat fur at the knee
        tuft(g, B2, (LX + dx, 1.9, dz), (dx * 0.4, -1, dz * 0.4), 0.4, 0.2)
    g.taper(B3, (LX + 0.62, 2.5, 0.0), (LX + 1.05, 2.9, -0.1), 0.24, 0.24, 0.04, 0.04, up=(0, 0, 1))
    zig(g, G, (LX - 0.5, 2.76, 0.66), (LX + 0.4, 2.2, 0.66), n=4, amp=0.06, w=0.05)

def torso(p, g, R):
    base.torso(g, R, shell=S, chest=B2, belly=B2)
    for x in (-0.95, -0.5, 0.0, 0.5, 0.95):                              # spiked collar
        g.taper(B3, (x, 5.9, 0.2), (x * 1.15, 6.25, 0.62), 0.16, 0.16, 0.03, 0.03, up=(1, 0, 0))
    for sx in (-1, 1):
        zig(g, G, (sx * 1.3, 4.55, 0.72), (sx * 0.85, 3.3, 0.58), n=5, amp=0.08, w=0.06)
        g.taper(B3, (sx * 1.3, 5.6, 0.9), (sx * 1.55, 6.1, 1.2), 0.2, 0.2, 0.04, 0.04, up=(0, 0, 1))   # chest horns
    for y in (3.4, 3.75):
        g.b(B2, -0.86, 0.86, y - 0.05, y + 0.05, 0.42, 0.62)
    g.b(B3, -0.7, 0.7, 5.32, 5.42, 0.7, 0.82)

def head(p, g, R):
    base.neck(g, R)
    g.b(S, -0.72, 0.72, 6.12, 7.22, -0.66, 0.58)
    g.b(B2, -0.76, 0.76, 6.92, 7.2, 0.44, 0.7)                          # heavy brow
    g.ob(B2, (0.36, 7.0, 0.72), (0.3, 0.07, 0.05), rot=(0, 0, -0.35), sym=True)
    face_eye(g, 0.14, 0.52, 6.66, 6.9, 0.6, slit=True, sym=True)
    g.b(D, -0.5, 0.5, 6.22, 6.48, 0.54, 0.64)                           # maw
    g.b(G, -0.38, 0.38, 6.27, 6.33, 0.58, 0.66)
    for x in (-0.38, 0.38):
        g.taper(B3, (x, 6.5, 0.62), (x, 6.14, 0.64), 0.14, 0.1, 0.03, 0.03, up=(0, 0, 1))
    for x in (-0.14, 0.14):
        g.taper(B3, (x, 6.22, 0.62), (x, 6.42, 0.64), 0.1, 0.08, 0.02, 0.02, up=(0, 0, 1))
    for sx in (-1, 1):                                                  # curled ram horns
        btent(g, B3, [(sx * 0.66, 7.0, -0.1), (sx * 1.1, 7.42, -0.2), (sx * 1.55, 7.78, -0.12), (sx * 1.86, 7.6, 0.18), (sx * 1.8, 7.12, 0.34), (sx * 1.55, 6.96, 0.2)],
              0.24, 0.07, ring=B2, ringevery=3)
        g.taper(B2, (sx * 0.34, 7.2, 0.1), (sx * 0.46, 8.18, -0.12), 0.24, 0.24, 0.04, 0.04, up=(0, 0, 1))
    g.taper(B2, (0, 7.2, -0.2), (0, 7.8, -0.4), 0.2, 0.2, 0.04, 0.04, up=(1, 0, 0))
    zig(g, G, (-0.62, 6.86, 0.6), (-0.55, 6.25, 0.6), n=3, amp=0.05, w=0.05)
    zig(g, G, (0.62, 6.86, 0.6), (0.55, 6.25, 0.6), n=3, amp=0.05, w=0.05)
    g.vent('K', -0.66, -0.4, 0.4, 6.4, 6.9, 3, back=G)

def claw(g, R):
    g.b(D, 1.42, 2.74, 2.36, 2.72, -0.6, 0.6)
    g.b(S, 1.44, 2.72, 2.0, 2.4, -0.55, 0.6)
    for x in (1.6, 1.94, 2.28, 2.6):
        g.taper(B3, (x, 2.1, 0.5), (x, 1.84, 1.05), 0.18, 0.18, 0.04, 0.04, up=(1, 0, 0))
    g.b(G, 1.46, 2.7, 2.42, 2.48, 0.6, 0.64)

def arms(p, g, R):
    base.arms(g, R, shell=S, gaunt=B2)
    for y in (3.05, 3.45, 3.85):
        g.taper(B3, (2.84, y, -0.2), (3.3, y + 0.15, -0.35), 0.2, 0.24, 0.04, 0.05, up=(0, 0, 1))
    g.b(G, 1.6, 2.6, 3.36, 3.42, 0.62, 0.68)
    g.b(G, 2.05, 2.15, 2.96, 3.82, 0.62, 0.68)

def shoulders(p, g, R):
    base.shoulders(g, R, shell=B2, layers=3)
    btent(g, B3, [(2.0, 6.9, 0.0), (2.2, 7.25, -0.1), (2.65, 7.5, -0.15), (3.1, 7.48, -0.1), (3.3, 7.2, 0.05)], 0.2, 0.06, ring=B2, ringevery=3)
    g.taper(B3, (1.5, 6.9, 0.3), (1.4, 7.55, 0.2), 0.22, 0.22, 0.04, 0.04, up=(1, 0, 0))
    for z in (-0.5, 0.0, 0.5):
        g.taper(B3, (3.0, 6.1, z), (3.45, 6.3, z), 0.18, 0.18, 0.04, 0.04, up=(0, 1, 0))
    g.b(S, 1.3, 2.76, 6.0, 6.3, 0.74, 0.82)
    g.b(G, 1.5, 2.56, 6.12, 6.18, 0.8, 0.86)

def reactor(p, g, R):
    base.reactor(g, R, shell=S)
    g.b(B2, -0.6, 0.6, 3.9, 5.1, -1.5, -1.4)
    g.b(G, -0.4, 0.4, 4.1, 4.9, -1.54, -1.48)
    for y in (4.3, 4.6):
        g.b(B2, -0.42, 0.42, y - 0.03, y + 0.03, -1.58, -1.52, flat=True)
    # chimera snake tail rising behind the hip
    btent(g, B4, [(0.0, 3.7, -1.4), (0.3, 2.9, -1.85), (1.1, 2.6, -1.95), (1.7, 3.4, -1.9), (1.75, 4.6, -1.8), (1.45, 5.4, -1.6)], 0.26, 0.17, suck=B3, sdir=(0, 0, 1), every=2)
    g.b(B4, 1.2, 1.72, 5.4, 5.84, -1.75, -1.15)                          # snake head
    g.b(B4, 1.28, 1.64, 5.3, 5.46, -1.7, -0.95)
    g.b(D, 1.22, 1.7, 5.44, 5.5, -1.45, -1.0)
    for x in (1.28, 1.64):
        g.b(G, x - 0.06, x + 0.06, 5.66, 5.78, -1.2, -1.12)
        g.taper(B3, (x, 5.44, -1.0), (x, 5.22, -0.98), 0.06, 0.06, 0.015, 0.015, up=(0, 0, 1))

def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.82
    root = (1.1, 5.9, -1.66); elbow = (2.1, 7.0, z)
    tips = [(2.9, 7.85, z), (3.55, 7.2, z), (3.6, 5.9, z), (3.2, 4.6, z), (2.4, 4.1, z)]
    for (a, b, w) in ((root, elbow, 0.26),):
        g.st(B2, a, b, w, w, up=(0, 0, 1))
    g.b(B2, elbow[0] - 0.2, elbow[0] + 0.2, elbow[1] - 0.2, elbow[1] + 0.2, z - 0.16, z + 0.16)
    for t in tips:
        g.taper(B2, elbow, t, 0.16, 0.16, 0.05, 0.05, up=(0, 0, 1))
    for (a, b) in zip(tips[:-1], tips[1:]):
        m = ((a[0] + b[0]) / 2 * 0.85 + elbow[0] * 0.15, (a[1] + b[1]) / 2 * 0.85 + elbow[1] * 0.15, z)
        for q in ((elbow, a, m), (elbow, m, b)):
            g.hull(B4, [(p0[0], p0[1], p0[2] + dz) for p0 in q for dz in (-0.04, 0.04)])
    g.hull(B4, [(p0[0], p0[1], z + dz) for p0 in (root, elbow, tips[-1], (1.1, 4.6, z)) for dz in (-0.04, 0.04)])
    g.taper(B3, tips[0], (3.05, 8.2 - 0.3, z), 0.14, 0.14, 0.03, 0.03, up=(0, 0, 1)) if False else None
    g.taper(B3, (2.1, 7.1, z), (2.0, 7.7, z), 0.18, 0.18, 0.04, 0.04, up=(0, 0, 1))
    zig(g, G, (1.5, 5.6, z - 0.05), (3.2, 5.9, z - 0.05), n=4, amp=0.12, w=0.05)
    zig(g, G, (2.4, 6.6, z - 0.05), (3.1, 7.4, z - 0.05), n=3, amp=0.08, w=0.05)
