# TELLY - Cracked components (rank 6, T1), seed Supercharged (rank 5, T0).
# Idea: antenna grass. A grass tuft whose two tallest stalks form a rabbit-ear "V" with round broadcast-pod buds.
# Pot = retro wooden TV set (cream bezel, teal screen, knobs, splayed legs), stem = grass stalk bundle,
# bloom = grass tuft + V rabbit-ear stalks with pods, leaves = arching grass blades with a pod, fruits = broadcast pods
# (round buds with a ring and grille), frond = fan of tall grass blades with pods, vines = wavy signal tendril with
# broadcast arcs. Seed = little TV seed with a sleepy screen face and antenna sprouts.
import math
from pbase import *

GRASS, LIME, WOOD, CREAM, SCREEN, SOILC = (0.36, 0.68, 0.24), (0.68, 0.88, 0.30), (0.70, 0.40, 0.18), (0.96, 0.90, 0.72), (0.36, 0.80, 0.84), (0.16, 0.14, 0.14)
THEME = {
    'name': 'telly',
    'colors': {'Body': GRASS, 'Body2': LIME, 'Body3': CREAM, 'Body4': SCREEN, 'Dark': SOILC},
    'slot_colors': {
        'legs': {'Body': WOOD, 'Body2': CREAM, 'Body3': (0.48, 0.26, 0.12), 'Body4': SCREEN},
        'core': {'Body': WOOD, 'Body2': CREAM, 'Body3': GRASS, 'Body4': SCREEN},
    },
}


def blade(x, k, a, b, w, bend=(0, 0, 0), seg=4):
    """flat tapered grass blade from a to b (face ~ +Z), bent by 'bend' at the middle"""
    a = Vector(a); b = Vector(b); m = (a + b) / 2 + Vector(bend)
    pts = crv([tuple(a), tuple(m), tuple(b)], seg)
    for i in range(seg):
        w0 = w * (1 - i / seg) + 0.02; w1 = w * (1 - (i + 1) / seg) + 0.02
        x.taper(k, tuple(pts[i]), tuple(pts[i + 1] + (pts[i + 1] - pts[i]) * 0.1), w0, w1, up=(0, 0, 1), t0=0.07, t1=0.07)


def bpod(x, R, c, r, k=B3, ring=B4, face=True):
    """broadcast pod: round bud + equator ring + grille slits on the front"""
    x.ball(k, c, (r, r, r), n=8)
    x.ring(ring, c, r * 0.8, r * 1.12, r * 0.25, n=8)
    if face:
        for dy in (-0.3, 0.0, 0.3):
            x.b(DK, c[0] - r * 0.35, c[0] + r * 0.35, c[1] + dy * r - 0.025, c[1] + dy * r + 0.025, c[2] + r * 0.8, c[2] + r * 0.98)
    x.bc(GL if R.at(1) else ring, (c[0], c[1] + r * 1.02, c[2]), (r * 0.18, r * 0.14, r * 0.18))


def legs(x, R):                                   # POT: retro wooden TV set
    x.hb(B, 1.36, 0.32, 2.62, -1.3, 1.3)                                           # cabinet
    x.hb(B3, 1.4, 0.32, 0.42, -1.34, 1.34)                                         # base trim
    x.b(B2, 1.24, 1.4, RIM_Y - 0.2, RIM_Y, -1.4, 1.4); x.hb(B2, 1.4, RIM_Y - 0.2, RIM_Y, 1.24, 1.4)   # cream rim frame
    x.hb(B2, 1.4, RIM_Y - 0.2, RIM_Y, -1.4, -1.24)
    x.hb(DK, 1.24, RIM_Y - 0.5, SOIL_Y, -1.24, 1.24)                               # soil
    for (px, pz, sz) in ((0.55, -0.35, 0.09), (0.85, 0.4, 0.08)): x.bc(B3, (px, SOIL_Y + 0.04, pz), (sz, 0.06, sz))
    x.hb(B2, 0.88, 0.72, 2.28, 1.28, 1.36)                                         # bezel
    x.hb(B4, 0.74, 0.86, 2.14, 1.33, 1.4)                                          # screen
    x.hb(B2, 0.64, 1.9, 1.98, 1.37, 1.42)                                          # screen glare line
    if R.at(1): x.hb(GL, 0.5, 1.12, 1.2, 1.37, 1.42)                               # T1 scan line
    for y in (1.85, 1.35):                                                         # knobs
        x.sub(Rx(D(90)), (1.12, y, 1.3)).cyl(B3, (0, 0.06, 0), 0.13, 0.14, n=8)
        x.b(B2, 1.1, 1.14, y - 0.1, y + 0.1, 1.38, 1.41)
    for y in (0.75, 0.9, 1.05): x.b(B3, 0.98, 1.26, y - 0.025, y + 0.025, 1.29, 1.33)   # speaker slits
    for f in x.around(2, -60, 60): f.b(B3, 1.36, 1.4, 0.6, 2.4, -0.3, 0.3)           # side panels
    for z in (-0.95, 0.95):                                                        # splayed legs
        x.taper(B3, (0.95, 0.36, z), (1.18, 0.0, z * 1.25), 0.16, 0.1)


def torso(x, R):                                  # STEM: grass stalk bundle
    pts = [(0, 2.5, 0), (0.05, 3.5, 0.02), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.3, kinds=(B, B, B2), n=8, collar=B3)
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3; ca, sa = math.cos(a), math.sin(a)
        h = 4.3 + 0.35 * (i % 3)
        x.sub(Ry(-a)).taper(B2 if i % 2 else B, (0.25, 2.6, 0), (0.62 + 0.1 * (i % 2), h, 0), 0.24, 0.04, up=(1, 0, 0), t0=0.06, t1=0.04)
    for y in (3.4, 4.6): x.cyl(B3, (0, y, 0), 0.38, 0.1, n=8)


def head(x, R):                                   # BLOOM: grass tuft + rabbit-ear antenna stalks with pods
    neck(x, R, B)
    for i in range(8):                                                             # tuft
        a = 2 * math.pi * i / 8 + 0.2
        f = x.sub(Ry(-a), (0, 6.2, 0))
        f.taper(B2 if i % 2 else B, (0.1, 0, 0), (0.75, 0.6 + 0.12 * (i % 3), 0), 0.3, 0.06, up=(0, 0, 1), t0=0.08, t1=0.05)
        f.taper(B2 if i % 2 else B, (0.75, 0.6 + 0.12 * (i % 3), 0), (1.15, 0.45 + 0.1 * (i % 3), 0), 0.12, 0.03, up=(0, 0, 1), t0=0.05, t1=0.04)
    for s in (1, -1):                                                              # rabbit-ear V
        x.tube(B, [(0.08 * s, 6.25, 0), (0.45 * s, 7.0, 0.05), (1.05 * s, 7.75, 0.1)], 0.07, 0.05)
        bpod(x, R, (1.12 * s, 7.88, 0.1), 0.24)
    x.tube(B2, [(0, 6.25, 0), (0.02, 6.7, 0.05), (0, 7.0, 0.1)], 0.08, 0.07)
    bpod(x, R, (0, 7.22, 0.12), 0.34)


def arms(x, R):                                   # LEAVES: arching grass blades with a pod
    to = petiole(x, R, B, to=(0.9, 5.55, 0.05))
    f = x.sub(Ry(D(-12)))
    blade(f, B, to, (2.85, 4.2, 0.1), 0.42, bend=(0.1, 0.55, 0))
    blade(f, B2, (0.7, 5.5, 0.08), (2.0, 3.3, 0.2), 0.32, bend=(0.15, 0.4, 0))
    blade(f, B, (1.0, 5.55, 0.0), (2.35, 6.4, -0.1), 0.26, bend=(0.0, 0.2, 0))
    x.tube(B2, [(1.2, 5.6, 0.05), (1.7, 6.05, 0.1), (2.0, 6.15, 0.15)], 0.05, 0.04)
    bpod(x, R, (2.1, 6.25, 0.15), 0.2)


def shoulders(x, R):                              # FRUITS: broadcast pods
    to = twig(x, R, B, to=(1.4, 6.55, 0.05))
    x.tube(B, [to, (1.9, 6.62, 0.1), (2.35, 6.5, 0.12)], 0.06, 0.045)
    for (top, L, r) in (((1.4, 6.55, 0.05), 0.2, 0.36), ((2.35, 6.5, 0.12), 0.14, 0.28)):
        b = hang(x, B, top, L)
        bpod(x, R, (b[0], b[1] - r, b[2]), r)
    blade(x, B2, (1.9, 6.62, 0.1), (2.1, 6.95, 0.12), 0.14)


def reactor(x, R):                                # FROND: fan of tall grass blades with pods
    b = frond_mount(x, R, B)
    for i, a in enumerate((62, 76, 90, 104, 118)):
        L = 1.65 if i % 2 else 1.95; ca, sa = math.cos(D(a)), math.sin(D(a))
        blade(x, B if i % 2 else B2, (0, b[1] - 0.2, -1.12 - 0.04 * (i % 2)), (L * ca, b[1] - 0.2 + L * sa, -1.2), 0.32,
              bend=(0.1 * ca, 0.0, -0.1))
    bpod(x, R, (0.0, 6.75, -1.25), 0.22, face=False)


def wings(x, R):                                  # VINES: wavy signal tendril with broadcast arcs
    s = vine_root(x, R, B)
    w = [s] + [(0.66 + 0.4 * i, 5.85 + 0.17 * i + (0.2 if i % 2 else -0.2), -1.0 - 0.15 * i) for i in range(1, 7)]
    x.tube(B, w, 0.08, 0.05)
    end = w[-1]
    bpod(x, R, (end[0] + 0.15, end[1] + 0.2, end[2]), 0.22, face=False)
    for j, rr in enumerate((0.4, 0.58)):                                           # broadcast arcs
        q = [(end[0] + 0.15 + rr * math.cos(D(t)), end[1] + 0.2 + rr * math.sin(D(t)), end[2]) for t in (-40, -10, 20, 50)]
        x.chain(GL if R.at(1) else B2, [(min(p[0], 3.55), p[1], p[2]) for p in q], 0.04, 0.04)
    x.tube(B2, [s, (1.3, 5.3, -1.35), (2.0, 4.6, -1.65), (2.5, 4.3, -1.85)], 0.07, 0.05)
    blade(x, B2, (1.3, 5.3, -1.35), (1.7, 5.9, -1.3), 0.18)
    blade(x, B, (2.0, 4.6, -1.65), (2.5, 5.2, -1.7), 0.16)


def core(x, R):                                   # SEED: little TV seed with antenna sprouts
    x.b(B, -0.95, 0.95, -0.85, 0.65, -0.75, 0.75)
    x.b(B, -0.85, 0.85, -0.95, 0.75, -0.65, 0.65)
    x.b(B2, -0.75, 0.75, -0.65, 0.45, 0.7, 0.8)
    x.b(B4, -0.6, 0.6, -0.52, 0.32, 0.76, 0.86)
    for sx in (-1, 1): x.b(DK, sx * 0.25 - 0.1, sx * 0.25 + 0.1, -0.12, -0.04, 0.84, 0.9)   # sleepy eyes
    x.b(DK, -0.08, 0.08, -0.32, -0.26, 0.84, 0.9)
    for sx in (-1, 1):
        x.taper(B3, (sx * 0.5, -0.85, 0.5), (sx * 0.65, -1.2, 0.62), 0.14, 0.08)
        x.tube(B3, [(sx * 0.15, 0.7, 0), (sx * 0.45, 1.1, 0.0), (sx * 0.72, 1.4, 0.0)], 0.06, 0.04)
        x.ball(B2, (sx * 0.76, 1.46, 0.0), 0.14, n=6)
