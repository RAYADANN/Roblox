# STD2 v2 — "Standard Issue" line, part 2 redesign (2026-11-27): shoulders (storage), reactor (psu), wings (cooling).
# Owner feedback: robots read all-white and identical. Two fixes:
#   1) BODY paint = the item's rarity tint (Rarities.TINTS), secondary Body2 = warm ivory, Body3 = deep shade of the
#      tint, Body4 = safety yellow (tabs). Dark/Accent/Glow keep the old runtime rules.
#   2) Every item its own design, from 8 style families: WORKER, SPORT, MILITARY, RETRO, SCIFI, HEAVY, SCOUT, LAB.
# Accent = rarity tint = Body colour, so Accent is only put on Dark / ivory surfaces (else it vanishes).
# Joints and envelopes unchanged (base.py header). Paired parts: LEFT side at +X, mirrored automatically.
import math
import base
from base import D, A, G
from tlib import *
from kitb import octcol, octcone, octax, disc
from w5nlib import cyl, ringc, ball, rbox, _map
from std2 import fan, pad_mount, psu_shell, RS

B, P, S, Y = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi

TINT = {0: (0.541176, 0.568627, 0.611765), 1: (0.247059, 0.639216, 0.301961), 2: (0.184314, 0.498039, 0.819608),
        3: (0.545098, 0.270588, 0.839216), 4: (0.878431, 0.639216, 0.227451)}
IVORY = (0.93, 0.91, 0.86)
DARK = (0.13, 0.14, 0.16)
YEL = (0.97, 0.78, 0.20)


def palette(rank):
    t = TINT[min(4, rank)]
    return {'Body': t, 'Body2': IVORY, 'Body3': tuple(round(c * 0.60, 4) for c in t), 'Body4': YEL, 'Dark': DARK,
            'Ring1': IVORY, 'Ring2': t}


def hz(g, face, pl, u0, u1, v0, v1, n, t=0.04):
    g.hazard(face, pl, u0, u1, v0, v1, n, t=t, k1=Y, k2=D)


def bolts(g, kind, face, pl, pts, sz=0.10, t=0.04):
    for (u, v) in pts:
        g.f(kind, face, pl, u - sz / 2, u + sz / 2, v - sz / 2, v + sz / 2, 0, t, flat=True)


# ================================================================== SHOULDERS (storage)
# pad x 1.22..2.90 (lip may reach ~3.3), y 5.50..7.6, z within +-0.95. pad_mount = JOINT.

def sh_scout(g, R):
    """SCOUT (card): low light plate + slats + whip antenna"""
    pad_mount(g, R)
    rbox(g, B, 1.28, 2.78, 5.60, 5.92, -0.62, 0.62, c=0.08)
    for i in range(3):                                                           # stepped slats down-out
        x = 2.10 + i * 0.30
        g.hull(P if i == 1 else B, [(x, 5.96 - 0.10 * i, -0.56), (x, 5.96 - 0.10 * i, 0.56), (x + 0.36, 5.86 - 0.16 * i, -0.52),
                                    (x + 0.36, 5.86 - 0.16 * i, 0.52), (x, 5.86 - 0.10 * i, -0.56), (x + 0.36, 5.78 - 0.16 * i, 0.52),
                                    (x + 0.36, 5.78 - 0.16 * i, -0.52), (x, 5.86 - 0.10 * i, 0.56)])
    for i in range(5):                                                           # card contacts (front)
        x = 1.42 + i * 0.16
        g.f(Y, 'F', 0.62, x, x + 0.10, 5.66, 5.86, 0, 0.03, flat=True)
    g.b(D, 1.40, 1.66, 5.92, 6.04, -0.62, -0.36)                                 # antenna base
    g.st(D, (1.53, 6.04, -0.49), (1.62, 7.30, -0.62), 0.05, 0.05)
    ball(g, A if R.at(1) else D, (1.62, 7.34, -0.62), 0.07, n=6)


def sh_retro(g, R):
    """RETRO tin-toy (ext): round stepped dome + rivet belt + porthole"""
    pad_mount(g, R)
    c = (2.06, 5.62, 0.0)
    g.vsphere(B, (c[0], 5.98, 0.0), (0.84, 0.46, 0.80), n=4)
    g.b(P, 1.20, 2.92, 5.60, 5.76, -0.78, 0.78)                                  # belt
    for z in (-0.52, -0.17, 0.17, 0.52):
        g.f(D, 'S', 2.92, z - 0.05, z + 0.05, 5.63, 5.73, 0, 0.03, flat=True)
        g.f(D, 'F', 0.78, 2.06 + z - 0.05, 2.06 + z + 0.05, 5.63, 5.73, 0, 0.03, flat=True)
    cyl(g, D, (2.06, 6.46, 0.0), 0.16, 0.08, axis='y', n=8)                      # top knob
    ball(g, P, (2.06, 6.56, 0.0), 0.10, n=6)
    ringc(g, D, (2.60, 6.02, 0.0), 0.16, 0.24, 0.08, axis='x', n=8)             # porthole
    cyl(g, P, (2.60, 6.02, 0.0), 0.16, 0.05, axis='x', n=8)


def sh_worker(g, R):
    """WORKER (hdd): square crate pad, hazard side, platter on top, lifting eye"""
    pad_mount(g, R)
    g.b(B, 1.20, 2.92, 5.62, 6.30, -0.80, 0.80)
    g.b(D, 1.16, 2.96, 5.62, 5.72, -0.84, 0.84)
    hz(g, 'S', 2.92, -0.70, 0.70, 5.78, 6.12, 6)
    cyl(g, D, (2.06, 6.32, 0.0), 0.58, 0.04, axis='y', n=12)
    cyl(g, P, (2.06, 6.36, 0.0), 0.52, 0.05, axis='y', n=12)                     # platter
    cyl(g, D, (2.06, 6.42, 0.0), 0.12, 0.08, axis='y', n=8)
    for (x, z) in ((1.30, -0.70), (2.82, -0.70), (1.30, 0.70), (2.82, 0.70)):    # corner bolts
        g.b(D, x - 0.07, x + 0.07, 6.30, 6.36, z - 0.07, z + 0.07)
    g.b(D, 1.40, 1.50, 6.30, 6.62, -0.10, 0.10)                                  # lifting eye
    g.b(D, 1.40, 1.50, 6.54, 6.62, -0.24, 0.24)
    g.b(D, 1.40, 1.50, 6.30, 6.62, -0.24, -0.16)
    g.b(D, 1.40, 1.50, 6.30, 6.62, 0.16, 0.24)


def sh_sport(g, R):
    """SPORT (ssd): sleek wedge sloping out, ivory swoosh"""
    pad_mount(g, R)
    g.hull(B, [(1.22, 5.60, -0.74), (1.22, 5.60, 0.74), (1.22, 6.30, -0.60), (1.22, 6.30, 0.66),
               (3.10, 5.56, -0.66), (3.10, 5.56, 0.70), (3.10, 5.78, -0.56), (3.10, 5.78, 0.64)])
    g.hull(P, [(1.30, 6.27, -0.20), (1.30, 6.27, 0.30), (3.06, 5.79, 0.10), (3.06, 5.79, 0.36),
               (1.30, 6.33, -0.20), (1.30, 6.33, 0.30), (3.06, 5.85, 0.10), (3.06, 5.85, 0.36)])
    g.b(D, 1.18, 3.12, 5.50, 5.60, -0.70, 0.70)
    g.hull(B, [(1.22, 6.20, 0.66), (1.22, 6.30, 0.66), (1.22, 5.70, 0.86), (1.80, 5.70, 0.80), (1.80, 6.10, 0.66)])


def sh_heavy(g, R):
    """HEAVY (ext): two stacked thick blocks + rubber corner bumpers + big bolts"""
    pad_mount(g, R)
    g.b(B, 1.12, 3.06, 5.60, 6.20, -0.86, 0.86)
    g.b(S, 1.30, 2.86, 6.20, 6.62, -0.68, 0.68)
    g.b(D, 1.08, 3.10, 5.86, 5.96, -0.90, 0.90)
    for x in (1.06, 2.90):
        for z in (-0.92, 0.72):
            g.b(D, x, x + 0.22, 5.58, 6.26, z, z + 0.22)
    for z in (-0.40, 0.40):
        cyl(g, D, (3.08, 6.08, z), 0.11, 0.08, axis='x', n=6)
    g.b(P, 1.50, 2.66, 6.62, 6.70, -0.40, 0.40)
    g.f(A if R.at(1) else D, 'F', 0.86, 1.30, 2.86, 6.00, 6.10, 0, 0.04)


def sh_military(g, R):
    """MILITARY (hdd): three overlapping armour plates stepping down-out"""
    pad_mount(g, R)
    g.b(D, 1.24, 2.40, 5.60, 6.20, -0.66, 0.66)
    for i, (x0, yt, k) in enumerate(((1.20, 6.66, B), (1.86, 6.36, P), (2.42, 6.02, B))):
        zr = 0.86 - 0.04 * i
        g.hull(k, [(x0, yt, -zr), (x0, yt, zr), (x0 + 0.86, yt - 0.42, -zr), (x0 + 0.86, yt - 0.42, zr),
                   (x0, yt - 0.18, -zr), (x0, yt - 0.18, zr), (x0 + 0.86, yt - 0.60, -zr), (x0 + 0.86, yt - 0.60, zr)])
    g.hull(A, [(2.42 + 0.86, 5.60, -0.78), (2.42 + 0.86, 5.60, 0.78), (2.42 + 0.92, 5.56, -0.78), (2.42 + 0.92, 5.56, 0.78),
               (2.42 + 0.86, 5.42, -0.78), (2.42 + 0.86, 5.42, 0.78)])
    g.b(D, 1.20, 1.36, 6.62, 6.78, -0.50, 0.50)


def sh_scifi(g, R):
    """SCIFI (ssd): smooth base + tall back-swept fin with a glow slit"""
    pad_mount(g, R)
    rbox(g, B, 1.24, 2.86, 5.60, 6.06, -0.70, 0.70, c=0.14)
    g.b(D, 1.20, 2.90, 5.74, 5.80, -0.74, 0.74)
    g.hull(B, [(1.90, 6.04, 0.50), (2.20, 6.04, 0.50), (1.90, 6.04, -0.60), (2.20, 6.04, -0.60),
               (1.98, 7.20, -0.70), (2.10, 7.20, -0.70), (1.98, 6.90, -0.20), (2.10, 6.90, -0.20)])
    g.hull(P, [(1.88, 6.06, 0.46), (2.22, 6.06, 0.46), (1.96, 6.60, 0.10), (2.14, 6.60, 0.10), (1.92, 6.06, 0.20)])
    g.b(G if R.at(1) else D, 2.20, 2.23, 6.20, 6.80, -0.50, -0.30)
    g.b(G if R.at(1) else D, 1.87, 1.90, 6.20, 6.80, -0.50, -0.30)


def sh_lab(g, R):
    """LAB (ext rare): pad carrying a horizontal glass coil tube with exposed windings + cable"""
    pad_mount(g, R)
    g.b(B, 1.26, 2.86, 5.60, 5.96, -0.74, 0.74)
    for z in (-0.62, 0.62):                                                      # cradle
        g.b(D, 1.64, 2.48, 5.96, 6.30, z - 0.08, z + 0.08)
    cyl(g, G, (2.06, 6.40, 0.0), 0.24, 1.10, axis='z', n=8)                      # energy core
    for z in (-0.40, -0.20, 0.0, 0.20, 0.40):
        ringc(g, A if abs(z) < 0.3 else P, (2.06, 6.40, z), 0.25, 0.33, 0.08, axis='z', n=8)
    for z in (-0.66, 0.66):
        cyl(g, B, (2.06, 6.40, z), 0.36, 0.14, axis='z', n=8)
        cyl(g, D, (2.06, 6.40, z * 1.12), 0.16, 0.06, axis='z', n=6)
    g.cable([(2.06, 6.40, -0.78), (2.06, 6.10, -0.92), (1.50, 5.80, -0.86)], sz=0.10, kinds=(D, P))
    g.f(P, 'S', 2.86, -0.50, 0.50, 5.70, 5.86, 0, 0.04)


def sh_retro2(g, R):
    """RETRO (hdd rare): tin drum + gauge dial + antenna ball + rivet rows"""
    pad_mount(g, R)
    octcol(g, B, 2.06, 0.0, 0.82, 5.60, 6.40, cut=0.30)
    octcol(g, P, 2.06, 0.0, 0.86, 5.60, 5.72, cut=0.30)
    octcol(g, P, 2.06, 0.0, 0.86, 6.28, 6.40, cut=0.30)
    octcol(g, S, 2.06, 0.0, 0.62, 6.40, 6.52, cut=0.30)
    for a in range(8):
        aa = PI / 8 + a * PI / 4
        g.b(D, 2.06 + 0.84 * math.cos(aa) - 0.04, 2.06 + 0.84 * math.cos(aa) + 0.04, 5.95, 6.05,
            0.84 * math.sin(aa) - 0.04, 0.84 * math.sin(aa) + 0.04)
    cyl(g, P, (2.06, 6.04, 0.84), 0.26, 0.06, axis='z', n=10)                    # dial
    ringc(g, D, (2.06, 6.04, 0.86), 0.24, 0.29, 0.06, axis='z', n=10)
    g.st(D, (2.06, 6.04, 0.88), (2.20, 6.18, 0.88), 0.04, 0.02)
    g.f(G, 'F', 0.87, 1.92, 2.00, 5.92, 5.96, 0, 0.02)
    g.st(D, (2.30, 6.52, -0.30), (2.50, 7.30, -0.44), 0.05, 0.05)
    ball(g, G, (2.50, 7.36, -0.44), 0.10, n=6)
    ringc(g, A, (2.06, 6.52, 0.0), 0.36, 0.46, 0.06, axis='y', n=8)


def sh_scout2(g, R):
    """SCOUT (ssd rare): stacked louvre blades + sensor eye"""
    pad_mount(g, R)
    g.b(D, 1.30, 2.50, 5.60, 5.80, -0.60, 0.60)
    for i in range(4):
        y = 5.80 + i * 0.22; x0 = 1.24 + i * 0.10; x1 = 2.96 - i * 0.12
        g.hull(B if i % 2 == 0 else P, [(x0, y, -0.74 + i * 0.06), (x0, y, 0.74 - i * 0.06), (x1, y - 0.14, -0.70 + i * 0.06),
                                        (x1, y - 0.14, 0.70 - i * 0.06), (x0, y + 0.12, -0.74 + i * 0.06), (x0, y + 0.12, 0.74 - i * 0.06),
                                        (x1, y - 0.04, -0.70 + i * 0.06), (x1, y - 0.04, 0.70 - i * 0.06)])
    g.b(D, 1.60, 2.10, 6.56, 6.78, 0.10, 0.60)                                   # sensor head
    cyl(g, G, (1.85, 6.67, 0.62), 0.08, 0.04, axis='z', n=8)
    ringc(g, A, (1.85, 6.67, 0.62), 0.09, 0.13, 0.05, axis='z', n=8)
    g.b(D, 1.80, 1.90, 6.42, 6.56, 0.30, 0.40)


def sh_heavy2(g, R):
    """HEAVY (hdd epic): triple armour stack + platter turret + horn spike"""
    pad_mount(g, R)
    g.b(B, 1.10, 3.10, 5.60, 6.16, -0.90, 0.90)
    g.b(D, 1.06, 3.14, 5.84, 5.92, -0.94, 0.94)
    g.b(S, 1.24, 2.92, 6.16, 6.52, -0.74, 0.74)
    g.b(B, 1.40, 2.76, 6.52, 6.74, -0.58, 0.58)
    for x in (1.10, 2.96):
        for z in (-0.92, 0.78):
            g.b(D, x - 0.04, x + 0.18, 5.56, 6.22, z, z + 0.18)
    cyl(g, D, (2.08, 6.78, 0.0), 0.46, 0.08, axis='y', n=12)
    cyl(g, P, (2.08, 6.84, 0.0), 0.40, 0.05, axis='y', n=12)
    ringc(g, G, (2.08, 6.88, 0.0), 0.26, 0.32, 0.03, axis='y', n=12)
    g.st(A, (1.72, 6.90, -0.32), (2.20, 6.90, 0.10), 0.10, 0.05)
    g.spike(A, (2.80, 6.50, -0.30), (3.20, 7.40, -0.60), 0.34, 0.20)
    g.f(G, 'S', 3.10, -0.60, 0.60, 6.00, 6.05, 0, 0.03)
    g.f(G, 'F', 0.90, 1.30, 2.90, 5.70, 5.75, 0, 0.03)


def sh_scifi2(g, R):
    """SCIFI (m2 epic): twin parallel swept blades with glow edges over a hover ring"""
    pad_mount(g, R)
    rbox(g, B, 1.30, 2.80, 5.60, 5.98, -0.64, 0.64, c=0.12)
    ringc(g, G, (2.05, 6.00, 0.0), 0.50, 0.60, 0.04, axis='y', n=12)
    for i, x in enumerate((1.66, 2.38)):
        k = B if i == 0 else P
        g.hull(k, [(x - 0.07, 5.98, 0.60), (x + 0.07, 5.98, 0.60), (x - 0.07, 5.98, -0.50), (x + 0.07, 5.98, -0.50),
                   (x - 0.05, 7.30 - 0.20 * i, -0.86), (x + 0.05, 7.30 - 0.20 * i, -0.86)])
        g.hull(G, [(x - 0.03, 6.10, 0.58), (x + 0.03, 6.10, 0.58), (x - 0.03, 7.20 - 0.20 * i, -0.80), (x + 0.03, 7.20 - 0.20 * i, -0.80),
                   (x - 0.03, 6.20, 0.62), (x + 0.03, 6.20, 0.62)])
    for i in range(3):                                                           # m2 chips on the base
        z = -0.40 + i * 0.40
        g.f(D, 'S', 2.80, z - 0.12, z + 0.12, 5.68, 5.90, 0, 0.04)


def sh_military2(g, R):
    """MILITARY (ssd epic): big angled pauldron with a 4-tube missile pod and spikes"""
    pad_mount(g, R)
    g.hull(B, [(1.16, 5.60, -0.90), (1.16, 5.60, 0.90), (1.16, 6.60, -0.80), (1.16, 6.60, 0.80),
               (3.20, 5.40, -0.84), (3.20, 5.40, 0.84), (3.20, 5.78, -0.80), (3.20, 5.78, 0.80)])
    g.hull(P, [(3.18, 5.40, -0.86), (3.18, 5.40, 0.86), (3.30, 5.46, -0.86), (3.30, 5.46, 0.86),
               (3.18, 5.80, -0.82), (3.18, 5.80, 0.82)])
    g.b(D, 1.40, 2.20, 6.40, 6.56, -0.50, 0.20)                                  # pod (angled launcher)
    g.hull(S, [(1.36, 6.56, -0.60), (2.24, 6.56, -0.60), (1.36, 6.56, 0.30), (2.24, 6.56, 0.30),
               (1.36, 7.02, -0.70), (2.24, 7.02, -0.70), (1.36, 7.10, 0.46), (2.24, 7.10, 0.46)])
    for (x, y) in ((1.58, 6.78), (2.02, 6.78), (1.58, 7.00), (2.02, 7.00)):
        cyl(g, D, (x, y - 0.06, 0.40), 0.09, 0.06, axis='z', n=8)
        cyl(g, A, (x, y - 0.06, 0.43), 0.05, 0.04, axis='z', n=6)
    g.b(P, 1.32, 2.28, 6.86, 6.92, -0.66, 0.40)
    for z in (-0.50, 0.30):
        g.spike(A, (2.70, 5.70, z), (3.10, 6.30, z - 0.10), 0.24, 0.18)
    g.f(G, 'T', 6.60, 1.40, 2.20, -0.60, -0.55, 0, 0.02)


def sh_legend(g, R):
    """LEGENDARY (m2): finned heatsink crown on a gold pad + glow halo + three crystal spikes"""
    pad_mount(g, R)
    rbox(g, B, 1.14, 3.00, 5.60, 6.20, -0.82, 0.82, c=0.14)
    g.b(D, 1.10, 3.04, 5.80, 5.88, -0.86, 0.86)
    g.b(P, 1.30, 2.84, 6.20, 6.32, -0.66, 0.66)
    for i in range(6):                                                           # fin crown, peaked in the middle
        z = -0.55 + i * 0.22
        h = 0.40 + 0.30 * math.sin(PI * (i + 0.5) / 6)
        g.b(B if i % 2 else S, 1.46, 2.68, 6.32, 6.32 + h, z - 0.05, z + 0.05)
    ringc(g, G, (2.07, 6.60, 0.0), 0.86, 0.94, 0.04, axis='y', n=12)
    for (x, z, h) in ((2.07, 0.0, 7.56), (1.70, -0.30, 7.20), (2.44, -0.30, 7.20)):
        g.hull(G, [(x - 0.10, 6.70, z), (x + 0.10, 6.70, z), (x, 6.70, z - 0.10), (x, 6.70, z + 0.10), (x, h, z - 0.04)])
    g.spike(A, (2.90, 5.90, 0.0), (3.32, 6.50, -0.30), 0.30, 0.20)
    g.f(G, 'S', 3.00, -0.60, 0.60, 5.96, 6.02, 0, 0.03)
    g.f(G, 'F', 0.82, 1.30, 2.84, 6.00, 6.06, 0, 0.03)


# ================================================================== REACTOR (psu)
# back plate z -0.98..-0.84 (JOINT, psu_shell), body x +-0.95, y 3.5..6.8, z >= -2.0

def plate(g, y0, y1, w=0.82):
    g.b(D, -w, w, y0, y1, -0.98, -0.84)


def re_worker(g, R):
    """WORKER (std common): box with a big guarded fan, hazard band, grab handles, bumpers"""
    x = 0.92; y0, y1 = 3.62, 5.46; z1 = -1.44
    psu_shell(g, R, x, y0, y1, z1, shell=B)
    fan(g, R, (0.0, 4.60, z1), 0.62, frame=D, glow_at=9)
    hz(g, 'K', z1, -0.86, 0.86, y0 + 0.04, y0 + 0.24, 8)
    for sx in (-1, 1):
        g.b(D, sx * 0.50 - 0.06, sx * 0.50 + 0.06, y1, y1 + 0.24, -1.30, -1.18)
        for (yy, zz) in ((y0 - 0.02, z1 - 0.04), (y1 - 0.22, z1 - 0.04)):
            g.b(D, sx * x - (0.20 if sx > 0 else -0.20), sx * x + 0.04 * sx, yy, yy + 0.24, zz, zz + 0.24)
    g.b(P, -0.62, 0.62, y1 + 0.20, y1 + 0.30, -1.32, -1.16)
    g.b(Y, 0.50, 0.66, y1 - 0.24, y1 - 0.12, z1 - 0.06, z1)


def re_retro(g, R):
    """RETRO tin-toy (modular common): rounded capsule + rivet belts + wind-up key"""
    plate(g, 3.80, 5.40)
    octcol(g, B, 0.0, -1.34, 0.80, 3.70, 5.60, rz=0.48, cut=0.36)
    for y in (3.70, 4.60, 5.50):
        octcol(g, P, 0.0, -1.34, 0.84, y - 0.06 if y > 3.8 else y, y + 0.10, rz=0.52, cut=0.36)
    octcone(g, B, 0.0, -1.34, 0.58, 0.30, 5.60, 5.86)
    ball(g, P, (0.0, 5.92, -1.34), 0.12, n=6)
    for i in range(6):
        x = -0.55 + i * 0.22
        g.f(D, 'K', -1.82, x - 0.04, x + 0.04, 4.86, 4.94, 0, 0.03, flat=True)
        g.f(D, 'K', -1.82, x - 0.04, x + 0.04, 4.22, 4.30, 0, 0.03, flat=True)
    octax(g, D, (0.0, 4.56, -1.82), (0.0, 4.56, -1.98), 0.08, 0.08)              # key
    g.hull(Y, [(-0.44, 4.40, -1.96), (-0.44, 4.72, -1.96), (-0.12, 4.56, -1.96), (-0.44, 4.40, -1.90), (-0.44, 4.72, -1.90), (-0.12, 4.56, -1.90)])
    g.hull(Y, [(0.44, 4.40, -1.96), (0.44, 4.72, -1.96), (0.12, 4.56, -1.96), (0.44, 4.40, -1.90), (0.44, 4.72, -1.90), (0.12, 4.56, -1.90)])
    g.b(D, -0.14, 0.14, 4.48, 4.64, -1.98, -1.88)


def re_scout(g, R):
    """SCOUT (sfx common): small pack + rolled bedroll on top + whip antenna"""
    x = 0.66; y0, y1 = 3.86, 5.00; z1 = -1.46
    psu_shell(g, R, x, y0, y1, z1, shell=B)
    g.vent('K', z1, -0.46, 0.46, y0 + 0.20, y1 - 0.24, 3, sk=P)
    cyl(g, P, (0.0, y1 + 0.24, -1.24), 0.26, 1.60, axis='x', n=8)                # bedroll
    for sx in (-0.50, 0.50):
        ringc(g, D, (sx, y1 + 0.24, -1.24), 0.26, 0.30, 0.10, axis='x', n=8)
    g.st(D, (0.50, y1, -1.00), (0.66, 6.70, -1.20), 0.05, 0.05)
    ball(g, D, (0.66, 6.74, -1.20), 0.06, n=6)
    g.b(D, -0.50, -0.20, y0 - 0.10, y0 + 0.10, -1.40, -1.10)


def re_heavy(g, R):
    """HEAVY (short common): low wide slab + two thick exhaust stacks up the sides"""
    x = 0.86; y0, y1 = 3.70, 4.80; z1 = -1.46
    psu_shell(g, R, x, y0, y1, z1, shell=B)
    g.b(S, -x + 0.06, x - 0.06, y1, y1 + 0.16, -1.40, -1.00)
    for sx in (-1, 1):
        fan(g, R, (sx * 0.42, (y0 + y1) / 2, z1), 0.34, frame=None, nb=6, grille='outer', glow_at=9)
        octcol(g, D, sx * 0.98, -1.20, 0.17, y0 + 0.10, 5.90)
        octcol(g, P, sx * 0.98, -1.20, 0.21, 5.20, 5.36)
        octcol(g, D, sx * 0.98, -1.20, 0.22, 5.90, 6.04)
    g.b(D, -0.86, 0.86, y0 - 0.06, y0 + 0.08, -1.52, -0.96)


def re_sport(g, R):
    """SPORT (std uncommon): tapered teardrop pack, wide at the shoulders, side intakes, ivory stripe"""
    plate(g, 3.80, 5.40)
    g.hull(B, [(-0.92, 5.70, -0.98), (0.92, 5.70, -0.98), (-0.80, 5.70, -1.56), (0.80, 5.70, -1.56),
               (-0.40, 3.60, -0.98), (0.40, 3.60, -0.98), (-0.28, 3.70, -1.30), (0.28, 3.70, -1.30)])
    g.hull(P, [(-0.12, 5.71, -1.56), (0.12, 5.71, -1.56), (-0.08, 3.72, -1.31), (0.08, 3.72, -1.31),
               (-0.12, 5.71, -1.62), (0.12, 5.71, -1.62), (-0.08, 3.80, -1.36), (0.08, 3.80, -1.36)])
    for sx in (-1, 1):
        g.hull(D, [(sx * 0.78, 5.40, -1.10), (sx * 0.78, 5.40, -1.46), (sx * 0.60, 4.60, -1.10), (sx * 0.60, 4.60, -1.36),
                   (sx * 0.90, 5.40, -1.10), (sx * 0.90, 5.40, -1.46)])
        g.b(A, sx * 0.30 - 0.12, sx * 0.30 + 0.12, 5.70, 5.78, -1.40, -1.10)
    g.b(D, -0.70, 0.70, 5.70, 5.80, -1.50, -1.02)


def re_lab(g, R):
    """LAB (modular uncommon): open frame with two capsule tanks, coil and cables"""
    plate(g, 3.70, 5.60, w=0.90)
    for sx in (-1, 1):
        g.b(D, sx * 0.92 - 0.06, sx * 0.92 + 0.06, 3.62, 5.70, -1.70, -0.98)
    g.b(D, -0.98, 0.98, 3.56, 3.70, -1.72, -0.98)
    g.b(D, -0.98, 0.98, 5.62, 5.74, -1.72, -0.98)
    for sx in (-1, 1):
        cx = sx * 0.44
        octcol(g, B, cx, -1.34, 0.32, 3.70, 5.62)
        octcol(g, G if R.at(1) else P, cx, -1.34, 0.34, 4.40, 4.90, cut=0.30)
        octcol(g, P, cx, -1.34, 0.36, 3.80, 3.96)
        octcol(g, P, cx, -1.34, 0.36, 5.36, 5.52)
    for i in range(4):
        ringc(g, A, (0.0, 4.10 + i * 0.16, -1.34), 0.08, 0.14, 0.08, axis='y', n=6)
    g.cable([(-0.44, 5.74, -1.34), (0.0, 6.00, -1.40), (0.44, 5.74, -1.34)], sz=0.10, kinds=(D, D, P))


def re_military(g, R):
    """MILITARY (short uncommon): ammo crate with webbing straps, latches and a side pouch"""
    x = 0.90; y0, y1 = 3.74, 5.06; z1 = -1.56
    psu_shell(g, R, x, y0, y1, z1, shell=B)
    g.b(S, -x - 0.02, x + 0.02, y1 - 0.20, y1 + 0.04, z1 - 0.02, -0.96)          # lid
    for sx in (-0.44, 0.44):                                                    # straps
        g.b(D, sx - 0.10, sx + 0.10, y0 - 0.02, y1 + 0.06, z1 - 0.05, -0.96)
        g.b(P, sx - 0.12, sx + 0.12, y1 - 0.40, y1 - 0.30, z1 - 0.08, z1 - 0.03)
    g.b(D, -0.20, 0.20, y1 - 0.22, y1 - 0.08, z1 - 0.06, z1)
    rbox(g, B, 0.88, 1.12, 3.90, 4.70, -1.44, -1.04, c=0.06)                     # side pouch
    g.b(D, 0.88, 1.14, 4.48, 4.56, -1.46, -1.02)
    g.f(P, 'K', z1, -0.20, 0.20, 4.00, 4.30, 0, 0.03, flat=True)


def re_scifi(g, R):
    """SCIFI (std rare): central spine with three swept fins + glow slits + turbine ring"""
    plate(g, 3.70, 5.50)
    rbox(g, B, -0.66, 0.66, 3.66, 5.56, -1.50, -0.96, c=0.14)
    for (dx, h, k) in ((0.0, 6.70, B), (-0.52, 6.10, P), (0.52, 6.10, P)):
        g.hull(k, [(dx - 0.06, 5.40, -1.10), (dx + 0.06, 5.40, -1.10), (dx - 0.06, 5.40, -1.46), (dx + 0.06, 5.40, -1.46),
                   (dx - 0.04, h, -1.78), (dx + 0.04, h, -1.78), (dx - 0.04, h - 0.30, -1.80), (dx + 0.04, h - 0.30, -1.80)])
    ringc(g, P, (0.0, 4.40, -1.52), 0.40, 0.52, 0.12, axis='z', n=10)
    cyl(g, G, (0.0, 4.40, -1.52), 0.40, 0.06, axis='z', n=10)
    cyl(g, D, (0.0, 4.40, -1.56), 0.14, 0.08, axis='z', n=8)
    for sx in (-1, 1):
        g.b(G, sx * 0.67 - 0.02, sx * 0.67 + 0.02, 3.90, 5.30, -1.30, -1.20)
    g.b(D, -0.70, 0.70, 3.62, 3.74, -1.52, -0.96)


def re_heavy2(g, R):
    """HEAVY (modular rare): twin fat gas cylinders in a frame, valves + hose"""
    plate(g, 3.70, 5.50)
    for sx in (-1, 1):
        cx = sx * 0.46
        octcol(g, B, cx, -1.42, 0.44, 3.70, 5.50)
        octcone(g, B, cx, -1.42, 0.44, 0.22, 5.50, 5.76)
        octcol(g, D, cx, -1.42, 0.12, 5.76, 5.96)
        g.b(A, cx - 0.16, cx + 0.16, 5.90, 5.98, -1.46, -1.38)
        octcol(g, P, cx, -1.42, 0.46, 4.40, 4.56)
        octcone(g, S, cx, -1.42, 0.30, 0.44, 3.56, 3.70)
    g.b(D, -0.98, 0.98, 4.10, 4.22, -1.92, -1.00)                                # strap
    g.b(D, -0.98, 0.98, 5.00, 5.12, -1.92, -1.00)
    g.cable([(-0.46, 5.96, -1.42), (0.0, 6.30, -1.50), (0.46, 5.96, -1.42)], sz=0.10, kinds=(D, A))
    g.f(G, 'K', -1.92, -0.60, 0.60, 4.60, 4.66, 0, 0.03)


def re_retro2(g, R):
    """RETRO (short rare): twin dome-nosed rocket pack with portholes and tail fins"""
    plate(g, 3.80, 5.40)
    g.b(D, -0.40, 0.40, 3.90, 5.30, -1.20, -0.98)
    for sx in (-1, 1):
        cx = sx * 0.50
        octcol(g, B, cx, -1.40, 0.36, 3.90, 5.40)
        octcone(g, P, cx, -1.40, 0.36, 0.06, 5.40, 6.20)                           # nose
        octcone(g, D, cx, -1.40, 0.24, 0.34, 3.60, 3.90)                           # nozzle
        cyl(g, G, (cx, 3.58, -1.40), 0.20, 0.04, axis='y', n=8)
        ringc(g, D, (cx, 4.80, -1.76), 0.10, 0.16, 0.06, axis='z', n=8)              # porthole
        cyl(g, P, (cx, 4.80, -1.76), 0.10, 0.03, axis='z', n=8)
        g.hull(S, [(cx + sx * 0.30, 4.30, -1.40), (cx + sx * 0.30, 3.80, -1.40), (cx + sx * 0.62, 3.70, -1.40),
                   (cx + sx * 0.30, 4.30, -1.36), (cx + sx * 0.30, 3.80, -1.36), (cx + sx * 0.62, 3.70, -1.36)])
        octcol(g, P, cx, -1.40, 0.38, 4.30, 4.40)


def re_military2(g, R):
    """MILITARY (std epic): armoured jetpack, twin thrusters with glowing nozzles, angled plates"""
    plate(g, 3.80, 5.60)
    g.hull(B, [(-0.90, 5.80, -0.98), (0.90, 5.80, -0.98), (-0.70, 5.80, -1.50), (0.70, 5.80, -1.50),
               (-0.90, 4.00, -0.98), (0.90, 4.00, -0.98), (-0.70, 4.00, -1.50), (0.70, 4.00, -1.50)])
    g.hull(P, [(-0.60, 5.82, -1.50), (0.60, 5.82, -1.50), (-0.50, 5.40, -1.62), (0.50, 5.40, -1.62),
               (-0.60, 5.82, -1.44), (0.60, 5.82, -1.44)])
    for sx in (-1, 1):
        cx = sx * 0.62
        octcol(g, S, cx, -1.62, 0.28, 3.80, 5.30)
        octcone(g, D, cx, -1.62, 0.24, 0.34, 3.40, 3.80)
        cyl(g, G, (cx, 3.40, -1.62), 0.26, 0.05, axis='y', n=8)
        g.hull(B, [(cx + sx * 0.20, 5.20, -1.62), (cx + sx * 0.20, 4.20, -1.62), (cx + sx * 0.50, 4.00, -1.62),
                   (cx + sx * 0.20, 5.20, -1.56), (cx + sx * 0.20, 4.20, -1.56), (cx + sx * 0.50, 4.00, -1.56)])
        g.b(A, cx - 0.30, cx + 0.30, 4.90, 4.98, -1.92, -1.40)
    g.f(G, 'K', -1.50, -0.30, 0.30, 4.90, 4.96, 0, 0.03)
    g.spike(A, (0.0, 5.80, -1.24), (0.0, 6.50, -1.50), 0.30, 0.18)


def re_lab2(g, R):
    """LAB (modular epic): tesla array — base box + three coil towers with torus caps and glow"""
    x = 0.92; y0, y1 = 3.62, 4.50; z1 = -1.52
    psu_shell(g, R, x, y0, y1, z1, shell=B)
    g.vent('K', z1, -0.80, 0.80, y0 + 0.10, y1 - 0.10, 3, back=G, sk=P)
    for (cx, h) in ((-0.56, 5.80), (0.0, 6.30), (0.56, 5.80)):
        octcol(g, D, cx, -1.24, 0.16, y1, h)
        for i in range(int((h - y1) / 0.22)):
            octcol(g, A if i % 2 else P, cx, -1.24, 0.20, y1 + 0.10 + i * 0.22, y1 + 0.18 + i * 0.22)
        ringc(g, B, (cx, h + 0.06, -1.24), 0.12, 0.28, 0.12, axis='y', n=8)
        ball(g, G, (cx, h + 0.16, -1.24), 0.10, n=6)
    g.st(G, (-0.56, 5.96, -1.24), (0.0, 6.40, -1.24), 0.03, 0.03)
    g.st(G, (0.56, 5.96, -1.24), (0.0, 6.40, -1.24), 0.03, 0.03)


def re_legend(g, R):
    """LEGENDARY (std): turbine reactor — big vertical ring housing a glowing core, crown fins, gold armour"""
    plate(g, 3.70, 5.60)
    c = (0.0, 4.70, -1.40)
    ringc(g, B, c, 0.74, 0.96, 0.56, axis='z', n=12)
    ringc(g, P, (0, 4.70, -1.70), 0.80, 0.90, 0.08, axis='z', n=12)
    cyl(g, D, (0.0, 4.70, -1.20), 0.74, 0.20, axis='z', n=12)
    ball(g, G, (0.0, 4.70, -1.50), 0.40, n=8)
    for k in range(6):                                                           # stator vanes
        a = k * PI / 3
        g.st(S, (0.40 * math.cos(a), 4.70 + 0.40 * math.sin(a), -1.46), (0.74 * math.cos(a), 4.70 + 0.74 * math.sin(a), -1.46), 0.12, 0.08)
    for (dx, h) in ((0.0, 6.76), (-0.46, 6.36), (0.46, 6.36)):                    # crown fins
        g.hull(B, [(dx - 0.06, 5.50, -1.20), (dx + 0.06, 5.50, -1.20), (dx - 0.06, 5.50, -1.56), (dx + 0.06, 5.50, -1.56),
                   (dx - 0.03, h, -1.60), (dx + 0.03, h, -1.60)])
        g.b(G, dx - 0.07, dx + 0.07, 5.64, h - 0.40, -1.46, -1.42)
    for sx in (-1, 1):
        g.spike(A, (sx * 0.90, 4.70, -1.40), (sx * 1.04, 3.70, -1.50), 0.20, 0.16)


# ================================================================== WINGS (cooling)
# root (base.wing_root) x 0.30..1.16, y 5.10..6.20, z -1.62..-0.95; span x <= 3.6, top <= 7.9, z >= -2.0
WZ = -1.62


def wi_worker(g, R):
    """WORKER (low common): stubby finned block on a bracket + hazard tip"""
    base.wing_root(g, R)
    g.b(D, 1.10, 1.40, 5.30, 5.90, -1.80, -1.40)
    g.b(B, 1.40, 2.80, 5.30, 5.70, -1.86, -1.36)
    for i in range(7):
        x = 1.50 + i * 0.20
        g.b(P if i % 3 == 0 else B, x - 0.04, x + 0.04, 5.70, 6.10, -1.80, -1.42)
    hz(g, 'S', 2.80, -1.80, -1.42, 5.34, 5.66, 3)
    bolts(g, D, 'K', -1.86, [(1.56, 5.40), (2.64, 5.40), (1.56, 5.60), (2.64, 5.60)], sz=0.08)


def wi_retro(g, R):
    """RETRO (passive common): pinwheel propeller on a stalk with a riveted hub"""
    base.wing_root(g, R)
    g.st(D, (1.10, 5.70, -1.60), (2.10, 6.40, -1.60), 0.14, 0.14)
    hub = (2.20, 6.50, -1.64)
    cyl(g, B, hub, 0.24, 0.24, axis='z', n=10)
    ball(g, P, (2.20, 6.50, -1.48), 0.14, n=6)
    for k in range(3):
        a = PI / 2 + k * 2 * PI / 3
        d = (math.cos(a), math.sin(a)); n_ = (-d[1], d[0])
        tip = (hub[0] + d[0] * 1.10, hub[1] + d[1] * 1.10)
        g.hull(P if k == 0 else B, [(hub[0] + d[0] * 0.20 + n_[0] * 0.10, hub[1] + d[1] * 0.20 + n_[1] * 0.10, -1.70),
                                    (hub[0] + d[0] * 0.20 - n_[0] * 0.10, hub[1] + d[1] * 0.20 - n_[1] * 0.10, -1.66),
                                    (tip[0] + n_[0] * 0.28, tip[1] + n_[1] * 0.28, -1.74), (tip[0] - n_[0] * 0.18, tip[1] - n_[1] * 0.18, -1.66),
                                    (tip[0] + n_[0] * 0.28, tip[1] + n_[1] * 0.28, -1.70), (tip[0] - n_[0] * 0.18, tip[1] - n_[1] * 0.18, -1.62)])
    for k in range(6):
        a = k * PI / 3
        g.b(D, 2.20 + 0.20 * math.cos(a) - 0.03, 2.20 + 0.20 * math.cos(a) + 0.03, 6.50 + 0.20 * math.sin(a) - 0.03,
            6.50 + 0.20 * math.sin(a) + 0.03, -1.52, -1.50)


def wi_scout(g, R):
    """SCOUT (stock common): thin mast with a small radar dish and a mini fan"""
    base.wing_root(g, R)
    g.st(D, (1.10, 5.60, -1.40), (2.30, 5.90, -1.40), 0.10, 0.10)
    g.st(D, (1.50, 5.70, -1.40), (1.70, 7.30, -1.50), 0.08, 0.08)
    cyl(g, B, (1.70, 7.30, -1.50), 0.42, 0.06, axis='z', n=10, r2=0.30)        # dish
    cyl(g, P, (1.70, 7.30, -1.46), 0.10, 0.10, axis='z', n=6)
    g.st(D, (1.70, 7.30, -1.44), (1.70, 7.30, -1.20), 0.04, 0.04)
    fan(g, R, (2.50, 5.90, -1.40), 0.30, s=-1, nb=5, frame=B, glow_at=9, ft=0.06)


def wi_heavy(g, R):
    """HEAVY (tower common): tall chunky stack of thick fin slabs with a top cap"""
    base.wing_root(g, R)
    g.b(D, 1.10, 1.40, 5.10, 7.10, -1.84, -1.36)
    for i in range(6):
        y = 5.10 + i * 0.34
        g.b(B, 1.40, 2.70, y, y + 0.20, -1.90, -1.30)
        g.b(D, 1.40, 2.60, y + 0.20, y + 0.34, -1.80, -1.40)
    g.b(S, 1.30, 2.80, 7.14, 7.40, -1.94, -1.26)
    g.b(P, 2.70, 2.80, 5.20, 7.00, -1.70, -1.50)


def wi_sport(g, R):
    """SPORT (low uncommon): swept aerofoil blade with an ivory stripe and winglet"""
    base.wing_root(g, R)
    g.taper(B, (1.10, 5.70, -1.50), (3.40, 6.50, -1.70), 0.80, 0.18, 0.30, 0.08, up=(0, 0, 1))
    g.taper(P, (1.30, 5.78, -1.40), (3.20, 6.44, -1.60), 0.16, 0.06, 0.08, 0.04, up=(0, 0, 1))
    g.taper(B, (3.30, 6.40, -1.70), (3.50, 7.10, -1.80), 0.30, 0.08, 0.12, 0.05, up=(0, 0, 1))
    g.st(A, (1.20, 5.50, -1.60), (2.20, 5.80, -1.66), 0.08, 0.06)


def wi_retro2(g, R):
    """RETRO (stock uncommon): desk-fan cage — round fan in a wire ring with rivets"""
    base.wing_root(g, R)
    g.st(D, (1.10, 5.70, -1.50), (1.80, 6.30, -1.56), 0.14, 0.14)
    c = (2.40, 6.60, -1.60)
    ringc(g, B, c, 0.80, 0.96, 0.24, axis='z', n=12)
    fan(g, R, (c[0], c[1], c[2] + 0.10), 0.74, s=-1, nb=4, glow_at=9, grille=False)
    for k in range(4):
        a = k * PI / 2 + PI / 4
        g.st(P, (c[0], c[1], -1.88), (c[0] + 0.86 * math.cos(a), c[1] + 0.86 * math.sin(a), -1.80), 0.05, 0.04)
    cyl(g, P, (c[0], c[1], -1.88), 0.14, 0.08, axis='z', n=8)
    for k in range(8):
        a = k * PI / 4
        g.b(D, c[0] + 0.88 * math.cos(a) - 0.04, c[0] + 0.88 * math.cos(a) + 0.04, c[1] + 0.88 * math.sin(a) - 0.04,
            c[1] + 0.88 * math.sin(a) + 0.04, -1.74, -1.70)


def wi_worker2(g, R):
    """WORKER (tower uncommon): radiator rack — upright frame with horizontal pipes and fins"""
    base.wing_root(g, R)
    for x in (1.20, 2.70):
        g.b(D, x, x + 0.14, 5.10, 7.20, -1.80, -1.40)
    g.b(B, 1.14, 2.90, 7.20, 7.36, -1.86, -1.34)
    g.b(B, 1.14, 2.90, 5.00, 5.14, -1.86, -1.34)
    for i in range(5):
        y = 5.40 + i * 0.38
        cyl(g, P if i % 2 else B, (2.02, y, -1.60), 0.09, 1.40, axis='x', n=6)
        for j in range(6):
            x = 1.50 + j * 0.21
            g.b(B, x - 0.02, x + 0.02, y - 0.16, y + 0.16, -1.74, -1.46)
    g.cable([(2.84, 7.20, -1.60), (3.10, 6.20, -1.60), (2.84, 5.14, -1.60)], sz=0.10, kinds=(D, A))


def wi_scifi(g, R):
    """SCIFI (aio rare): long angled radiator fin with glowing edge and inset fans"""
    base.wing_root(g, R)
    g.hull(B, [(1.10, 5.30, -1.80), (1.10, 5.30, -1.40), (1.10, 6.00, -1.80), (1.10, 6.00, -1.40),
               (3.50, 7.70, -1.74), (3.50, 7.70, -1.50), (3.30, 7.80, -1.74), (3.30, 7.80, -1.50)])
    g.hull(G, [(1.30, 6.04, -1.66), (1.30, 6.04, -1.56), (3.30, 7.84, -1.66), (3.30, 7.84, -1.56),
               (1.30, 6.10, -1.66), (3.30, 7.90, -1.62)])
    for t in (0.33, 0.64):
        cx, cy = 1.10 + 2.30 * t, 5.70 + 1.90 * t
        fan(g, R, (cx, cy - 0.10, -1.80), 0.30, s=-1, nb=5, frame=None, glow_at=2, grille='outer')
    g.hull(P, [(1.10, 5.30, -1.82), (1.10, 5.30, -1.38), (2.20, 5.80, -1.80), (2.20, 5.80, -1.40),
               (1.10, 5.20, -1.82), (2.20, 5.66, -1.80)])


def wi_military(g, R):
    """MILITARY (low rare): swept delta jet wing with an intake pod and an underslung missile"""
    base.wing_root(g, R)
    g.hull(B, [(1.10, 5.30, -1.40), (1.10, 6.10, -1.40), (1.10, 5.30, -1.78), (1.10, 6.10, -1.78),
               (3.50, 5.10, -1.66), (3.50, 5.10, -1.58), (2.80, 5.60, -1.60)])
    g.hull(P, [(2.70, 5.24, -1.70), (3.50, 5.06, -1.68), (3.50, 5.14, -1.56), (2.70, 5.36, -1.56), (3.10, 5.26, -1.74)])
    octax(g, S, (1.30, 5.70, -1.94), (2.40, 5.60, -1.94), 0.22, 0.18)            # intake pod
    ringc(g, D, (1.30, 5.70, -1.94), 0.10, 0.22, 0.06, axis='x', n=8)
    octax(g, D, (1.60, 5.08, -1.60), (2.70, 5.04, -1.60), 0.10, 0.10)            # missile
    octax(g, A, (2.70, 5.04, -1.60), (2.94, 5.04, -1.60), 0.10, 0.02)
    g.f(G, 'S', 1.16, -1.74, -1.44, 5.80, 5.84, 0, 0.03)


def wi_lab(g, R):
    """LAB (tower rare): exposed heat-pipe arcs, two fans and a coolant flask"""
    base.wing_root(g, R)
    pv = (1.10, 5.40)
    for rr, k in ((1.00, P), (1.50, B), (2.00, B)):
        pts = [(pv[0] + rr * math.cos(math.radians(a)), pv[1] + rr * math.sin(math.radians(a)), -1.60) for a in range(0, 91, 15)]
        for a_, b_ in zip(pts[:-1], pts[1:]):
            g.st(k, a_, b_, 0.18, 0.18)
    fan(g, R, (2.30, 6.40, -1.80), 0.44, s=-1, nb=6, frame=D, glow_at=2, ft=0.06)
    fan(g, R, (1.70, 7.00, -1.80), 0.30, s=-1, nb=4, frame=None, glow_at=2, grille='outer')
    octcol(g, D, 2.90, -1.60, 0.20, 5.20, 5.36)
    octcol(g, G, 2.90, -1.60, 0.18, 5.36, 5.86)
    octcol(g, D, 2.90, -1.60, 0.20, 5.86, 5.96)
    octcone(g, P, 2.90, -1.60, 0.14, 0.06, 5.96, 6.20)


def wi_sport2(g, R):
    """SPORT (aio epic): double swept blades with inset fans and glow trailing edges"""
    base.wing_root(g, R)
    for j, (yb, xt, yt, k) in enumerate(((5.80, 3.50, 7.40, B), (5.30, 3.30, 5.90, P))):
        g.hull(k, [(1.10, yb - 0.30, -1.80), (1.10, yb + 0.30, -1.80), (1.10, yb - 0.30, -1.44), (1.10, yb + 0.30, -1.44),
                   (xt, yt, -1.70), (xt, yt, -1.54), (xt - 0.30, yt + 0.10, -1.70), (xt - 0.30, yt + 0.10, -1.54)])
        g.st(G, (1.20, yb - 0.32, -1.62), (xt, yt - 0.06, -1.62), 0.05, 0.05)
    fan(g, R, (2.20, 6.60, -1.82), 0.34, s=-1, nb=6, frame=None, glow_at=2, grille='outer')
    fan(g, R, (2.20, 5.62, -1.66), 0.24, s=-1, nb=5, frame=None, glow_at=2, grille='outer')
    g.spike(A, (3.40, 7.40, -1.62), (3.56, 7.86, -1.62), 0.20, 0.10)


def wi_military2(g, R):
    """MILITARY/HEAVY (tower epic): armoured missile-rack radiator, 2x3 tubes behind angled plates"""
    base.wing_root(g, R)
    g.b(D, 1.10, 1.30, 5.20, 6.40, -1.84, -1.36)
    g.hull(B, [(1.30, 5.20, -1.96), (1.30, 7.20, -1.96), (1.30, 5.20, -1.24), (1.30, 7.20, -1.24),
               (2.90, 5.40, -1.90), (2.90, 7.00, -1.90), (2.90, 5.40, -1.30), (2.90, 7.00, -1.30)])
    for i in range(2):
        for j in range(3):
            c = (1.70 + i * 0.66, 5.66 + j * 0.52, -1.24)
            cyl(g, D, c, 0.18, 0.06, axis='z', n=8)
            cyl(g, A, (c[0], c[1], -1.20), 0.10, 0.04, axis='z', n=6)
    g.hull(P, [(2.90, 5.40, -1.90), (2.90, 7.00, -1.90), (2.90, 5.40, -1.30), (2.90, 7.00, -1.30),
               (3.20, 5.60, -1.80), (3.20, 6.80, -1.80), (3.20, 5.60, -1.40), (3.20, 6.80, -1.40)])
    for y in (5.70, 6.10, 6.50):
        g.b(G, 3.20, 3.23, y, y + 0.16, -1.70, -1.50)
    g.spike(A, (2.20, 7.10, -1.60), (2.60, 7.80, -1.70), 0.40, 0.22)


def wi_legend(g, R):
    """LEGENDARY (aio): three feathered fins fanning out (gold), glow edges, turbine at the root"""
    base.wing_root(g, R)
    pv = (1.20, 5.70)
    for j, (a, L, k) in enumerate(((62, 2.30, B), (38, 2.50, P), (14, 2.36, B))):
        r = math.radians(a); d = (math.cos(r), math.sin(r)); n_ = (-d[1], d[0])
        e = (pv[0] + d[0] * L, pv[1] + d[1] * L)
        if e[0] > 3.56: e = (3.56, e[1])
        g.hull(k, [(pv[0], pv[1], -1.76), (pv[0], pv[1], -1.48), (pv[0] + n_[0] * 0.40, pv[1] + n_[1] * 0.40, -1.70),
                   (e[0], e[1], -1.66), (e[0], e[1], -1.58), (e[0] - d[0] * 0.70 + n_[0] * 0.36, e[1] - d[1] * 0.70 + n_[1] * 0.36, -1.64)])
        g.st(G, (pv[0] + d[0] * 0.40 + n_[0] * 0.30, pv[1] + d[1] * 0.40 + n_[1] * 0.30, -1.62),
             (e[0] - d[0] * 0.10, e[1] - d[1] * 0.10, -1.62), 0.05, 0.05)
    ringc(g, S, (1.30, 5.70, -1.62), 0.24, 0.40, 0.40, axis='z', n=10)
    cyl(g, G, (1.30, 5.70, -1.62), 0.24, 0.30, axis='z', n=10)
    g.spike(A, (3.00, 7.40, -1.62), (3.20, 7.88, -1.62), 0.22, 0.12)


# ================================================================== dispatch
STYLE = {
    'storage_card_common': sh_scout, 'storage_ext_common': sh_retro, 'storage_hdd_common': sh_worker,
    'storage_ssd_common': sh_sport, 'storage_ext_uncommon': sh_heavy, 'storage_hdd_uncommon': sh_military,
    'storage_ssd_uncommon': sh_scifi, 'storage_ext_rare': sh_lab, 'storage_hdd_rare': sh_retro2,
    'storage_ssd_rare': sh_scout2, 'storage_hdd_epic': sh_heavy2, 'storage_m2_epic': sh_scifi2,
    'storage_ssd_epic': sh_military2, 'storage_m2_legendary': sh_legend,
    'psu_common': re_worker, 'psu_modular_common': re_retro, 'psu_sfx_common': re_scout, 'psu_short_common': re_heavy,
    'psu_uncommon': re_sport, 'psu_modular_uncommon': re_lab, 'psu_short_uncommon': re_military,
    'psu_rare': re_scifi, 'psu_modular_rare': re_heavy2, 'psu_short_rare': re_retro2,
    'psu_epic': re_military2, 'psu_modular_epic': re_lab2, 'psu_legendary': re_legend,
    'cooling_low_common': wi_worker, 'cooling_passive_common': wi_retro, 'cooling_stock_common': wi_scout,
    'cooling_tower_common': wi_heavy, 'cooling_low_uncommon': wi_sport, 'cooling_stock_uncommon': wi_retro2,
    'cooling_tower_uncommon': wi_worker2, 'cooling_aio_rare': wi_scifi, 'cooling_low_rare': wi_military,
    'cooling_tower_rare': wi_lab, 'cooling_aio_epic': wi_sport2, 'cooling_tower_epic': wi_military2,
    'cooling_aio_legendary': wi_legend,
}


def build_item(it, p, g):
    R = RS(it['rarityRank'])
    if it['slot'] == 'core':
        import std2v2_core
        std2v2_core.core_item(it['id'], g, R)
    else:
        STYLE[it['id']](g, R)
