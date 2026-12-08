# BEACON - Supercharged components (rank 5, T0), seed Epic (rank 3).
# Idea: lighthouse lily. Pot = red/white striped lighthouse base on rocks with a door, window and gallery rail,
# stem = striped lighthouse tower with windows, a balcony and a teal leaf sheath, bloom = lily of six recurved white
# petals with red stripes cradling a big yellow lantern bulb under a red dome roof, leaves = long teal strap leaves,
# fruits = hanging closed lily buds that look like little lanterns, frond = sunburst of light-beam petals,
# vines = tendril with a string of little bulb buds. Seed = little striped lighthouse with a lantern top.
import math
from mathutils import Vector
from pbase import *

WHITE, RED, LAMP, TEAL, TEAL2 = (0.96, 0.96, 0.93), (0.88, 0.14, 0.15), (1.0, 0.84, 0.26), (0.18, 0.60, 0.55), (0.42, 0.80, 0.70)
ROCK, NAVY = (0.55, 0.58, 0.64), (0.12, 0.16, 0.28)
THEME = {
    'name': 'beacon',
    'colors': {'Body': WHITE, 'Body2': RED, 'Body3': LAMP, 'Body4': TEAL, 'Dark': NAVY},
    'slot_colors': {
        'legs': {'Body': WHITE, 'Body2': RED, 'Body3': ROCK, 'Body4': TEAL},
        'arms': {'Body': TEAL, 'Body2': TEAL2, 'Body3': LAMP, 'Body4': RED},
        'wings': {'Body': TEAL, 'Body2': TEAL2, 'Body3': LAMP, 'Body4': RED},
    },
}
strap = lambda t: max(0.16, min(1.0, 1.6 * math.sin(math.pi * (0.04 + 0.9 * t))) * (1.0 - 0.45 * t))
lily = lambda t: max(0.1, math.sin(math.pi * (0.1 + 0.85 * t))) * (1.0 - 0.3 * t)


def budlamp(x, c, s, cap=B2, bulb=B3, seam=B):
    """closed lily bud hanging under c, shaped like a little lantern"""
    cx, cy, cz = c
    x.cyl(cap, (cx, cy - 0.08 * s, cz), 0.26 * s, 0.16 * s, n=8, r2=0.12 * s)
    for i in range(4):
        a = D(45 + 90 * i)
        x.taper(cap, (cx, cy - 0.1 * s, cz), (cx + 0.3 * s * math.cos(a), cy - 0.32 * s, cz + 0.3 * s * math.sin(a)), 0.1 * s, 0.03)
    x.ball(bulb, (cx, cy - 0.55 * s, cz), (0.3 * s, 0.45 * s, 0.3 * s), n=8)
    for i in range(4):
        a = D(90 * i)
        x.tube(seam, [(cx + 0.14 * s * math.cos(a), cy - 0.2 * s, cz + 0.14 * s * math.sin(a)),
                      (cx + 0.3 * s * math.cos(a), cy - 0.52 * s, cz + 0.3 * s * math.sin(a)),
                      (cx + 0.13 * s * math.cos(a), cy - 0.92 * s, cz + 0.13 * s * math.sin(a))], 0.03 * s, 0.025 * s)
    x.taper(seam, (cx, cy - 0.95 * s, cz), (cx, cy - 1.15 * s, cz), 0.16 * s, 0.03)


def legs(x, R):                                   # POT: striped lighthouse base on rocks
    prof = [(0.0, 1.3, B), (0.35, 1.27, B2), (0.95, 1.24, B), (1.6, 1.21, B2), (2.2, 1.2, B), (2.56, 1.24, B)]
    pot(x, R, prof, rim=DK, soil=DK, rim_h=0.2, rim_out=0.14, band=1.3, clumps=B4)
    for f in x.around(6, -84, 84): f.st(DK, (1.33, 2.8, 0), (1.33, 2.97, 0), 0.06)          # gallery rail
    x.hring(DK, 2.93, 2.99, 1.3, 1.37)
    for i, f in enumerate(x.around(5, -86, 86)):                                         # rocks
        f.sub(Ry(D(12 * (i - 2)))).bc(B3, (1.28, 0.18 + 0.05 * (i % 2), 0.0), (0.17, 0.2 - 0.03 * (i % 2), 0.2))
    f = x.sub(Ry(-D(68)))                                                                # door
    f.b(DK, 1.2, 1.32, 0.42, 0.88, -0.17, 0.17)
    f.b(DK, 1.2, 1.32, 0.88, 0.96, -0.1, 0.1)
    f.b(B, 1.3, 1.34, 0.4, 0.44, -0.2, 0.2)
    f = x.sub(Ry(-D(20)))                                                                # window
    f.b(DK, 1.17, 1.28, 1.12, 1.42, -0.1, 0.1)
    f.b(B2, 1.25, 1.3, 1.08, 1.12, -0.14, 0.14)


def torso(x, R):                                  # STEM: striped lighthouse tower
    pts = [(0, 2.5, 0), (0, 4.2, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.62, 0.4, kinds=(B, B, B2, B2), n=8, step=0.3, collar=B2, veins=False)
    x.ring(DK, (0, 5.6, 0), 0.38, 0.56, 0.08)
    for i in range(6):
        a = D(30 + 60 * i); x.st(DK, (0.52 * math.cos(a), 5.6, 0.52 * math.sin(a)), (0.52 * math.cos(a), 5.8, 0.52 * math.sin(a)), 0.04)
    for (y, ang) in ((3.42, 75), (4.62, 105)):
        r = 0.62 - 0.22 * (y - 2.66) / 3.3
        x.sub(Ry(-D(ang))).b(DK, r - 0.05, r + 0.04, y - 0.13, y + 0.13, -0.08, 0.08)
    for i in range(3):                                                                   # teal leaf sheath
        a = D(90 + 120 * i + 40)
        vleaf(x, B4, -a, (0, 2.75, 0), 0.8, 0.34, rise=0.9, droop=0.25, th=0.08, n=5, r0=0.35, shape=strap, pitch=D(45))
    if R.at(1): x.ring(GL, (0, 5.66, 0), 0.4, 0.5, 0.04)


def head(x, R):                                   # BLOOM: lily cradling a lantern bulb under a red dome
    neck(x, R, B4)
    x.cyl(B4, (0, 6.34, 0), 0.3, 0.2, n=8, r2=0.42)
    for i in range(6):
        a = D(90 + 60 * i + 30)
        vleaf(x, B, -a, (0, 6.42, 0), 1.08, 0.62, rise=0.9, droop=1.3, th=0.11, n=7, r0=0.2, rib=B2, ribw=0.07,
              pitch=D(42), shape=lily)
    x.cyl(DK, (0, 6.55, 0), 0.36, 0.16, n=8)
    x.ball(B3, (0, 7.05, 0), (0.55, 0.6, 0.55), n=10)
    for y in (6.82, 7.28): x.ring(B, (0, y, 0), 0.44, 0.55, 0.06, n=10)
    x.cyl(DK, (0, 7.6, 0), 0.4, 0.1, n=8)
    x.cyl(B2, (0, 7.74, 0), 0.52, 0.2, n=8, r2=0.36)
    x.cyl(B2, (0, 7.9, 0), 0.36, 0.14, n=8, r2=0.14)
    x.ball(B2, (0, 8.04, 0), 0.08, n=6)
    if R.at(1): x.ring(GL, (0, 7.05, 0), 0.5, 0.6, 0.07, n=10)


def arms(x, R):                                   # LEAVES: long teal strap leaves
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    vleaf(x, B, D(-8), to, 2.05, 0.62, rise=0.55, droop=1.7, th=0.11, n=9, r0=0.05, rib=B2, ribw=0.05, shape=strap, roll=D(30))
    vleaf(x, B2, D(-30), (0.85, 5.45, 0.05), 1.6, 0.5, rise=0.4, droop=1.5, th=0.1, n=8, r0=0.05, rib=B, shape=strap, roll=D(25))
    vleaf(x, B, D(28), (0.9, 5.6, 0.0), 1.3, 0.45, rise=0.8, droop=0.6, th=0.1, n=6, r0=0.05, rib=B2, shape=strap, pitch=D(15))


def shoulders(x, R):                              # FRUITS: hanging lantern lily buds
    to = twig(x, R, B4, to=(1.4, 6.6, 0.05))
    x.tube(B4, [to, (1.9, 6.72, 0.1), (2.4, 6.6, 0.15)], 0.06, 0.045)
    budlamp(x, hang(x, B4, (1.4, 6.6, 0.05), 0.15), 1.0)
    budlamp(x, hang(x, B4, (2.4, 6.6, 0.15), 0.12), 0.78)
    vleaf(x, B4, D(30), (1.9, 6.72, 0.1), 0.6, 0.3, rise=0.3, droop=0.15, th=0.07, n=4, r0=0.0, shape=strap)


def reactor(x, R):                                # FROND: sunburst of light-beam petals
    b = frond_mount(x, R, B2)
    rays = [(64, 1.65), (77, 1.9), (90, 2.02), (103, 1.9), (116, 1.65), (240, 1.25), (270, 1.4), (300, 1.25)]
    for i, (a, L) in enumerate(rays):
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); p0 = Vector((0, 4.95, -1.12 - 0.05 * (i % 3)))
        x.taper(B3 if i % 2 == 0 else B, tuple(p0 + d * 0.2), tuple(p0 + d * L), 0.16, 0.5, up=(0, 0, 1), t0=0.09, t1=0.09)
    x.ball(B3, (0, 4.95, -1.3), (0.34, 0.34, 0.12), n=8)
    x.ring(B2, (0, 4.95, -1.3), 0.3, 0.4, 0.1, n=10)


def wings(x, R):                                  # VINES: tendril with a string of bulb buds
    s = vine_root(x, R, B)
    p1 = [s, (1.3, 6.3, -1.3), (2.1, 6.7, -1.5), (2.85, 6.5, -1.65), (3.25, 6.0, -1.75)]
    p2 = [s, (1.2, 5.35, -1.4), (1.9, 4.9, -1.7), (2.6, 4.65, -1.9)]
    x.tube(B, p1, 0.09, 0.06); x.tube(B, p2, 0.08, 0.05)
    for p in ((1.7, 6.55, -1.4), (2.5, 6.68, -1.58), (3.2, 6.05, -1.75), (1.55, 5.1, -1.55), (2.25, 4.75, -1.8)):
        x.st(B, p, (p[0], p[1] - 0.15, p[2]), 0.04)
        x.cyl(B4, (p[0], p[1] - 0.18, p[2]), 0.1, 0.07, n=6)
        x.ball(B3, (p[0], p[1] - 0.33, p[2]), (0.12, 0.16, 0.12), n=6)
    for (p, yaw) in (((1.3, 6.3, -1.3), 35), ((1.9, 4.9, -1.7), -40)):
        vleaf(x, B2, D(yaw), p, 0.7, 0.3, rise=0.3, droop=0.3, th=0.07, n=5, r0=0.03, shape=strap)


def core(x, R):                                   # SEED: little striped lighthouse with a lantern top
    for i, (y0, y1, r0, r1) in enumerate(((-1.05, -0.65, 0.78, 0.7), (-0.65, -0.25, 0.7, 0.62), (-0.25, 0.15, 0.62, 0.54), (0.15, 0.5, 0.54, 0.48))):
        x.cyl(B if i % 2 == 0 else B2, (0, (y0 + y1) / 2, 0), r0, y1 - y0, n=10, r2=r1, rot=0)
    x.cyl(DK, (0, 0.55, 0), 0.62, 0.1, n=10, rot=0)
    x.ball(B3, (0, 0.85, 0), (0.36, 0.34, 0.36), n=8)
    x.ring(B, (0, 0.85, 0), 0.3, 0.38, 0.05, n=10)
    x.cyl(B2, (0, 1.22, 0), 0.44, 0.16, n=8, r2=0.24)
    x.cyl(B2, (0, 1.36, 0), 0.24, 0.14, n=8, r2=0.06)
    ap = math.cos(math.pi / 10)
    x.b(DK, -0.14, 0.14, -0.98, -0.62, 0.7 * ap - 0.04, 0.74 * ap + 0.04)
    x.b(DK, -0.09, 0.09, -0.12, 0.1, 0.58 * ap - 0.04, 0.6 * ap + 0.04)
    for yaw in (D(-60), D(-120), D(90)):
        vleaf(x, B4, yaw, (0, -0.95, 0), 0.55, 0.3, rise=0.35, droop=0.1, th=0.07, n=4, r0=0.6, shape=strap, pitch=D(30))
