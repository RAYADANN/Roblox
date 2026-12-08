# NEBULA — Root components (rank 10, tier 1), Root core (Fusion reactor holding a ringed planet)
# Read: deep-space nebula — dark violet body with swirling magenta/cyan gas clouds, pale-gold stars, planets, comets.
# Head = dark cosmic dome with a nebula swirl face, star-shaped eyes and a small moon orbiting on a tilted ring;
# pads = ringed planets; forearms = comets streaking back; legs = moon boots with craters + nebula shins;
# back = spiral-galaxy disc; wings = big nebula clouds full of stars. Tier 1: soft cloud silhouette, a little neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4jlib import cyl, ringc, ball, horn, bezier, curl, leaf3, star, sparkle, orbit

THEME = {
    'name': 'nebula', 'core': 'reactor',
    'colors': {'Body': (0.32, 0.16, 0.58), 'Body2': (0.96, 0.32, 0.76), 'Body3': (0.26, 0.84, 1.00),
               'Body4': (1.00, 0.93, 0.62), 'Dark': (0.06, 0.04, 0.14), 'Ring1': (0.26, 0.84, 1.00), 'Ring2': (0.96, 0.32, 0.76)},
}
VIO, MAG, CYA, STAR = 'Body', 'Body2', 'Body3', 'Body4'


def puff(g, c, s, axis_flat='z', kinds=(VIO, MAG, CYA), seed=0, n=5, flat=0.45):
    """nebula gas cluster: overlapping flattened blobs of mixed colours"""
    import random
    rnd = random.Random(seed)
    x, y, z = c
    for i in range(n):
        dx, dy = rnd.uniform(-1, 1) * s * 0.7, rnd.uniform(-1, 1) * s * 0.5
        r = s * rnd.uniform(0.35, 0.6)
        rr = (r, r * 0.85, r * flat) if axis_flat == 'z' else (r * flat, r * 0.85, r)
        cc = (x + dx, y + dy, z + (0.02 * i if axis_flat == 'z' else 0)) if axis_flat == 'z' else (x + 0.02 * i, y + dy, z + dx)
        ball(g, kinds[i % len(kinds)], cc, rr, n=8)


def planet(g, c, r, tilt=0.45, ring=True, body=MAG, band=CYA, ringk=STAR):
    ball(g, body, c, r, n=10)
    x, y, z = c
    g.b(band, x - r * 0.98, x + r * 0.98, y + r * 0.12, y + r * 0.30, z - r * 0.98, z + r * 0.98)
    g.b(band, x - r * 0.90, x + r * 0.90, y - r * 0.40, y - r * 0.28, z - r * 0.90, z + r * 0.90)
    if ring:
        orbit(g, ringk, c, r * 1.75, r * 1.75, math.pi / 2 - tilt, w=r * 0.22, n=14, axis_rot=0.0)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, VIO, LX, 0.0, 0.58, 1.10, 1.86)
        puff(g, (LX, 1.50, 0.58), 0.40, seed=3, n=4)
        for (dx, dy, s) in ((-0.26, 1.72, 0.10), (0.30, 1.30, 0.08), (0.10, 1.66, 0.06)):
            sparkle(g, STAR, (LX + dx, dy, 0.80), s)
        g.neon(R.at(1), 'S', LX + 0.58, -0.30, 0.30, 1.47, 1.50, t=0.03)

    def foot(g, R):                                                                # chunky moon boot with craters + thruster
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.92, 1.04)
        ball(g, VIO, (LX, 0.46, 0.16), (0.66, 0.42, 0.92), n=10)
        g.b(VIO, LX - 0.56, LX + 0.56, 0.40, 0.78, -0.74, 0.50)
        for (dx, dz, r) in ((-0.24, 0.80, 0.12), (0.22, 0.62, 0.09), (0.0, 0.94, 0.07)):
            disc(g, D, (LX + dx, 0.52, dz + 0.06), r, 0.06, axis='z')
        octcol(g, D, LX, -0.88, 0.26, 0.24, 0.56, rz=0.10)
        disc(g, G if R.at(1) else CYA, (LX, 0.40, -0.98), 0.18, 0.04, axis='z')
        g.b(MAG, LX - 0.68, LX + 0.68, 0.16, 0.24, -0.90, 1.02)

    def knee(g, R):
        star(g, STAR, (LX, 2.00, 0.52), 0.30, t=0.08)

    def thigh(g, R):
        g.b(MAG, LX - 0.62, LX + 0.62, 2.30, 2.40, -0.56, 0.62)
        g.b(CYA, LX - 0.62, LX + 0.62, 2.48, 2.56, -0.56, 0.62)
    leg(g, R, thigh=VIO, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=VIO, chest=VIO, belly=MAG, skip=('abs',))
    # nebula gas wrapped around the belly
    puff(g, (0.0, 3.62, 0.48), 0.70, seed=7, n=6, flat=0.30)
    # constellation on the pecs: stars linked by thin lines
    for sx in (-1, 1):
        pts = [(sx * 0.86, 5.52, 0.99), (sx * 1.12, 5.20, 0.99), (sx * 0.96, 4.90, 0.99)]
        for a, b in zip(pts[:-1], pts[1:]):
            g.st(STAR, a, b, 0.03, 0.02)
        for i, q in enumerate(pts):
            star(g, STAR, q, 0.12 if i != 1 else 0.16, t=0.05)
    sparkle(g, STAR, (0.0, 5.50, 0.74), 0.16)


def head(p, g, R):
    base.neck(g, R)
    ball(g, VIO, (0.0, 6.78, 0.0), (0.70, 0.66, 0.64), n=10)                        # cosmic dome
    g.b(VIO, -0.56, 0.56, 6.10, 6.40, -0.50, 0.50)
    g.b(D, -0.52, 0.52, 6.36, 7.06, 0.40, 0.64)                                   # dark face window
    puff(g, (0.0, 6.70, 0.62), 0.42, seed=11, n=5, flat=0.20, kinds=(MAG, CYA, VIO))
    for sx in (-1, 1):
        star(g, 'Eyes', (sx * 0.26, 6.82, 0.78), 0.16, t=0.05)                    # star-shaped eyes
    g.b(STAR, -0.12, 0.12, 6.46, 6.50, 0.70, 0.74, flat=True)
    # tilted orbit ring with a small cratered moon + star on top
    orbit(g, CYA, (0.0, 7.10, 0.0), 0.92, 0.92, math.pi / 2 - 0.30, w=0.06, n=16)
    ball(g, STAR, (0.86, 7.30, -0.30), 0.16, n=8)
    disc(g, D, (0.90, 7.36, -0.16), 0.05, 0.03, axis='z')
    star(g, STAR, (0.0, 7.72, 0.0), 0.26, t=0.10)
    g.st(VIO, (0.0, 7.36, 0.0), (0.0, 7.56, 0.0), 0.08, 0.08)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, VIO, 2.09, 0.0, 0.60, 2.84, 3.96)
        # comet on the outer side: bright head, magenta/cyan tail streaking back
        ball(g, STAR, (2.84, 3.36, 0.50), 0.30, n=8)
        for (dy, k, L, r) in ((0.10, CYA, 1.20, 0.13), (-0.08, MAG, 1.00, 0.11), (0.00, VIO, 0.80, 0.10)):
            horn(g, k, [(2.84, 3.36 + dy, 0.44), (2.88, 3.50 + dy, 0.0), (2.84, 3.70 + dy * 1.6, 0.30 - L * 1.3)], r * 1.4, 0.03)
        puff(g, (2.09, 3.10, 0.62), 0.34, seed=5, n=3, flat=0.30)
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 3.70, 3.73, t=0.03)

    def upper(g, R):
        g.b(CYA, 1.58, 2.38, 4.80, 4.88, -0.44, 0.44)
        sparkle(g, STAR, (2.42, 4.50, 0.0), 0.10, axis='x')

    def fist(g, R):
        block_fist(g, R, shell=VIO, knuckle=STAR, palm=D)
    arm(g, R, upper=VIO, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=VIO, layers=1, skip=('front',))
    g.b(D, 1.86, 2.22, 6.46, 6.66, -0.18, 0.18)
    planet(g, (2.04, 6.98, 0.0), 0.36, tilt=0.42)                                   # ringed planet on each pad
    ball(g, CYA, (1.50, 7.10, 0.50), 0.10, n=6)                                     # tiny moon
    g.vent('F', 0.76, 1.40, 2.66, 5.92, 6.32, 3, back=D)
    sparkle(g, STAR, (2.60, 6.80, 0.50), 0.10)


def reactor(p, g, R):
    base.reactor(g, R, shell=VIO)
    cz = -1.50; c = (0.0, 4.60, cz)
    disc(g, D, c, 0.98, 0.08, axis='z', n=12)                                     # spiral-galaxy disc facing back
    for k, kind in enumerate((MAG, CYA)):
        pts = []
        for i in range(12):
            t = i / 11; a = k * math.pi + t * 1.6 * math.pi; r = 0.18 + 0.74 * t
            pts.append((r * math.cos(a), 4.60 + r * math.sin(a), cz - 0.08))
        g.chain(kind, pts, 0.12, 0.05)
    ball(g, STAR, (0.0, 4.60, cz - 0.08), 0.20, n=8)
    ringc(g, G if R.at(1) else VIO, c, 0.98, 1.06, 0.12, axis='z', n=12)
    for (x, y) in ((0.62, 5.32), (-0.70, 4.02), (0.82, 4.10)):
        sparkle(g, STAR, (x, y, cz - 0.12), 0.10)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(VIO, 0.90, 1.24, 5.30, 6.10, -1.80, -1.58)
    z = -1.78
    # layered nebula-gas blades fanning out (soft rounded ends), small gas puffs on top, stars scattered
    for i, (b, w, k) in enumerate((((2.70, 7.80), 0.62, VIO), ((3.50, 6.80), 0.56, MAG), ((3.40, 5.40), 0.50, CYA), ((2.50, 4.50), 0.42, VIO))):
        leaf3(g, k, (1.10, 5.80, z - 0.03 * i), (b[0], b[1], z - 0.03 * i), w, t=0.06, nrm=(0, 0, 1), pw=0.45)
    for (x, y, s, sd) in ((2.30, 7.10, 0.42, 2), (3.00, 6.40, 0.40, 3), (2.60, 5.40, 0.36, 4)):
        puff(g, (x, y, z + 0.06), s, seed=sd, n=3, flat=0.25)
    for (x, y, s) in ((2.10, 7.50, 0.16), (3.30, 6.90, 0.12), (2.90, 5.10, 0.14), (1.80, 6.40, 0.10), (2.80, 6.00, 0.12), (3.30, 5.60, 0.10)):
        star(g, STAR, (x, y, z + 0.24), s, t=0.06)
    if R.at(1):
        star(g, G, (2.40, 6.50, z + 0.32), 0.18, t=0.06)


def core(p, g, R):
    import corebase
    def heart(g, R):
        planet(g, (0.0, 0.0, 0.10), 0.36, tilt=0.5, ringk=G)
    corebase.reactor(g, R, body=VIO, heart=heart)
    corebase.reactor_ring(g, R, kind='Ring1', R0=1.00)
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.5
        ball(g, 'Ring2', (1.00 * math.cos(a), 1.00 * math.sin(a), 0.10), 0.14, n=6)
