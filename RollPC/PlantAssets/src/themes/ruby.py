# RUBY - Supercharged components (rank 5, T0), seed Rare (rank 2). Slim-variant theme: kept slender.
# Idea: ruby rose. Pot = brilliant-cut gem pot (octagon pavilion + crown with crimson facet plates, gold girdle),
# stem = slim thorny cane, bloom = big deep-red rose (three rings of cupped faceted petals) with a ruby-gem heart,
# leaves = compound serrated rose leaf, fruits = hanging faceted ruby gems with green sepal caps, frond = arching thorny
# canes with three rosebuds, vines = thorny briar with rosebuds. Seed = brilliant-cut ruby in a gold setting + sprout.
import math
from pbase import *

RED, CRIM, DGREEN, GREEN2 = (0.74, 0.03, 0.12), (1.0, 0.25, 0.36), (0.13, 0.42, 0.20), (0.26, 0.62, 0.30)
GOLD, WINE = (1.0, 0.78, 0.25), (0.32, 0.03, 0.08)
THEME = {
    'name': 'ruby',
    'colors': {'Body': RED, 'Body2': CRIM, 'Body3': DGREEN, 'Body4': GOLD, 'Dark': WINE},
    'slot_colors': {
        'legs': {'Body': RED, 'Body2': CRIM, 'Body3': GOLD, 'Body4': (0.5, 0.02, 0.1)},
        'torso': {'Body': DGREEN, 'Body2': GREEN2, 'Body3': CRIM, 'Body4': GOLD},
        'arms': {'Body': DGREEN, 'Body2': GREEN2, 'Body3': RED, 'Body4': GOLD},
        'reactor': {'Body': DGREEN, 'Body2': GREEN2, 'Body3': RED, 'Body4': CRIM},
        'wings': {'Body': DGREEN, 'Body2': RED, 'Body3': CRIM, 'Body4': GOLD},
    },
}
serr = lambda t: max(0.18, math.sin(math.pi * (0.1 + 0.85 * t))) * (0.86 + 0.14 * (int(t * 8) % 2))


def thorn(x, k, p, d=(0.06, 0.22, 0.02)):
    x.shard(k, p, (p[0] + d[0], p[1] + d[1], p[2] + d[2]), 0.05, n=4, tip=0.7)


def rosebud(x, c, s, k=B3, hi=B4, sep=B):
    """closed rosebud sitting on c"""
    cx, cy, cz = c
    x.cyl(sep, (cx, cy - 0.12 * s, cz), 0.14 * s, 0.2 * s, n=6, r2=0.24 * s)
    for i in range(4):
        a = D(45 + 90 * i)
        f = x.sub(Ry(-a), (cx + 0.08 * s * math.cos(a), cy - 0.04 * s, cz + 0.08 * s * math.sin(a)))
        cup_petal(f, k if i % 2 else hi, 0.55 * s, 0.42 * s, 0.14 * s, n=4, th=0.09 * s)
    x.cyl(k, (cx, cy + 0.2 * s, cz), 0.16 * s, 0.4 * s, n=6, r2=0.08 * s)


def gem(x, c, s, k=B, hi=B2, cap=B3, band=B4):
    """faceted ruby hanging under c: two hex shards rotated 30 deg -> 12 alternating facets"""
    cx, cy, cz = c
    x.cyl(band, (cx, cy - 0.05 * s, cz), 0.16 * s, 0.12 * s, n=6)
    for i in range(6):                                                             # gold prongs
        a = 2 * math.pi * i / 6
        x.st(band, (cx + 0.12 * s * math.cos(a), cy - 0.08 * s, cz + 0.12 * s * math.sin(a)),
             (cx + 0.3 * s * math.cos(a), cy - 0.36 * s, cz + 0.3 * s * math.sin(a)), 0.07 * s)
    x.shard(k, (cx, cy - 0.16 * s, cz), (cx, cy - 1.15 * s, cz), 0.32 * s, n=6, tip=0.66, btip=0.1)
    x.shard(hi, (cx, cy - 0.18 * s, cz), (cx, cy - 1.1 * s, cz), 0.31 * s, n=6, tip=0.68, btip=0.12, rot=math.pi / 6)


def legs(x, R):                                   # POT: brilliant-cut gem pot
    prof = [(0.0, 0.5, B), (1.3, 1.38, B), (1.46, 1.38, B), (2.56, 1.22, B)]
    pot(x, R, prof, rim=B2, soil=DK, n=8, rim_h=0.22, rim_out=0.1, band=2.0, clumps=B4)
    x.hring(B3, 1.26, 1.5, 1.3, 1.43, 8)                                          # gold girdle
    ap = math.cos(math.pi / 8)
    for i, f in enumerate(x.around(4, -90, 90)):                                  # facet plates
        f.taper(B2 if i % 2 else B4, (ap * 0.76 + 0.03, 0.4, 0), (ap * 1.33 + 0.03, 1.22, 0), 0.12, 0.62, up=(1, 0, 0), t0=0.05, t1=0.05)
        f.taper(B4 if i % 2 else B2, (ap * 1.365 + 0.03, 1.56, 0), (ap * 1.24 + 0.03, 2.42, 0), 0.7, 0.14, up=(1, 0, 0), t0=0.05, t1=0.05)
    if R.at(1):
        for f in x.around(4, -90, 90): f.bc(GL, (ap * 1.38 + 0.06, 1.38, 0), 0.05)


def torso(x, R):                                  # STEM: slim thorny cane
    pts = [(0, 2.5, 0), (0.06, 3.5, 0.03), (-0.05, 4.6, -0.02), (0, 5.95, 0)]
    stem(x, R, pts, 0.34, 0.31, kinds=(B, B, B2), collar=B4)
    for (a, y) in ((0.3, 3.0), (2.4, 3.5), (4.4, 3.95), (1.2, 4.45), (3.3, 4.95), (5.4, 5.4)):
        ca, sa = math.cos(a), math.sin(a)
        x.shard(B3, (0.28 * ca, y, 0.28 * sa), (0.62 * ca, y + 0.16, 0.62 * sa), 0.08, n=4, tip=0.7)
    for (a, y) in ((0.8, 3.75), (3.9, 4.7)):
        f = x.sub(Ry(a), (0, y, 0))
        vleaf(f, B2, 0, (0.3, 0, 0), 0.55, 0.36, rise=0.25, droop=0.12, th=0.07, n=4, r0=0.0, pitch=D(20), shape=serr, rib=B)


def head(x, R):                                   # BLOOM: deep-red faceted rose with a ruby heart
    neck(x, R, B3)
    x.cyl(B3, (0, 6.34, 0), 0.3, 0.22, n=8, r2=0.48)
    for i in range(5):                                                             # sepals
        a = D(90 + 72 * i + 36)
        vleaf(x, B3, -a, (0, 6.3, 0), 0.7, 0.32, rise=0.05, droop=0.35, th=0.07, n=4, r0=0.3)
    for (r, y, H, W, lean, off) in ((0.42, 6.36, 1.0, 1.0, 0.68, 0), (0.3, 6.5, 1.12, 0.92, 0.42, 36), (0.16, 6.62, 1.0, 0.7, 0.2, 0)):
        for i in range(5):
            a = D(90 + 72 * i + off)
            f = x.sub(Ry(-a), (r * math.cos(a), y, r * math.sin(a)))
            cup_petal(f, B, H, W, lean, n=6, th=0.14, tipk=B2)
    x.cyl(B, (0, 7.05, 0), 0.32, 0.9, n=6, r2=0.18)                                # rolled centre
    x.shard(B2, (0, 7.35, 0), (0, 7.85, 0), 0.2, n=6, tip=0.45, btip=0.3)          # ruby heart
    if R.at(1): x.shard(GL, (0, 7.5, 0), (0, 7.9, 0), 0.08, n=4, tip=0.5, btip=0.3)


def arms(x, R):                                   # LEAVES: compound serrated rose leaf
    to = petiole(x, R, B, to=(0.95, 5.55, 0.05))
    x.tube(B, [to, (1.6, 5.42, 0.15), (2.25, 4.85, 0.3)], 0.07, 0.05)
    for (p, yaw, L, W) in (((1.4, 5.47, 0.12), -70, 0.75, 0.5), ((1.4, 5.47, 0.12), 55, 0.75, 0.5),
                           ((1.9, 5.22, 0.22), -60, 0.7, 0.46), ((1.9, 5.22, 0.22), 60, 0.7, 0.46)):
        vleaf(x, B2 if yaw > 0 else B, D(yaw), p, L, W, rise=0.2, droop=0.3, th=0.08, n=5, r0=0.02, rib=B, shape=serr, roll=D(30))
    vleaf(x, B, D(-20), (2.25, 4.85, 0.3), 0.75, 0.56, rise=0.05, droop=0.5, th=0.09, n=6, r0=0.0, rib=B2, shape=serr, roll=D(30))
    for p in ((1.2, 5.5, 0.1), (1.72, 5.32, 0.18)): thorn(x, B3, p)


def shoulders(x, R):                              # FRUITS: hanging faceted ruby gems
    to = twig(x, R, B3, to=(1.4, 6.6, 0.05))
    x.tube(B3, [to, (1.9, 6.72, 0.1), (2.4, 6.6, 0.15)], 0.06, 0.045)
    gem(x, hang(x, B4, (1.4, 6.6, 0.05), 0.15), 1.0)
    gem(x, hang(x, B4, (2.4, 6.6, 0.15), 0.12), 0.75)
    vleaf(x, B3, D(30), (1.9, 6.72, 0.1), 0.6, 0.38, rise=0.3, droop=0.1, th=0.08, n=4, r0=0.0, shape=serr)


def reactor(x, R):                                # FROND: arching thorny canes with rosebuds
    b = frond_mount(x, R, B)
    x.tube(B, [(0, 4.95, -1.15), (0.02, 5.8, -1.22), (0, 6.3, -1.25)], 0.1, 0.08)
    for s in (1, -1):
        x.tube(B, [(0.15 * s, 4.95, -1.1), (0.62 * s, 5.35, -1.2), (0.8 * s, 5.95, -1.28), (0.6 * s, 6.4, -1.32)], 0.1, 0.07)
        thorn(x, B3, (0.75 * s, 5.6, -1.25), (0.15 * s, 0.1, 0.0))
        rosebud(x, (0.6 * s, 6.48, -1.32), 0.85)
        for (y, a, z) in ((5.4, 25, -1.16), (5.95, 42, -1.2)):
            vleaf(x, B2, 0, (0.05 * s, y, z - (0.02 if s > 0 else 0.0)), 0.7, 0.45, rise=0, droop=0, th=0.08, n=5, r0=0.1,
                  rib=B, shape=serr, M=Rz(D(a if s > 0 else 180 - a)) @ Rx(D(90)))
    rosebud(x, (0, 6.42, -1.25), 1.1)


def wings(x, R):                                  # VINES: thorny briar with rosebuds
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.3, 6.3, -1.3), (2.1, 6.75, -1.5), (2.85, 6.55, -1.65), (3.2, 6.05, -1.75)], 0.09, 0.06)
    x.tube(B, [s, (1.2, 5.35, -1.4), (1.9, 4.9, -1.7), (2.6, 4.6, -1.9)], 0.08, 0.05)
    for p in ((1.0, 6.05, -1.18), (1.75, 6.6, -1.42), (2.5, 6.72, -1.58), (1.55, 5.1, -1.55), (2.25, 4.75, -1.8)):
        thorn(x, B2, p)
    rosebud(x, (3.2, 6.1, -1.75), 0.8, k=B2, hi=B3, sep=B)
    rosebud(x, (2.62, 4.65, -1.9), 0.7, k=B2, hi=B3, sep=B)
    for (p, yaw) in (((1.3, 6.3, -1.3), 35), ((1.9, 4.9, -1.7), -40)):
        vleaf(x, B, D(yaw), p, 0.6, 0.38, rise=0.3, droop=0.15, th=0.07, n=4, r0=0.03, shape=serr)


def core(x, R):                                   # SEED: brilliant-cut ruby in a gold setting, with a sprout
    x.cyl(B, (0, -0.42, 0), 0.06, 1.2, n=8, r2=0.95)
    x.cyl(B2, (0, -0.44, 0), 0.05, 1.12, n=8, r2=0.94, rot=0)
    x.cyl(B4, (0, 0.24, 0), 1.0, 0.14, n=8)
    x.cyl(B, (0, 0.55, 0), 0.95, 0.5, n=8, r2=0.58)
    x.cyl(B2, (0, 0.54, 0), 0.92, 0.46, n=8, r2=0.55, rot=0)
    x.cyl(B2, (0, 0.82, 0), 0.52, 0.08, n=8)
    for i in range(4):
        a = D(45 + 90 * i); ca, sa = math.cos(a), math.sin(a)
        x.st(B4, (0.98 * ca, 0.18, 0.98 * sa), (0.62 * ca, 0.72, 0.62 * sa), 0.1)
    x.st(B3, (0, 0.84, 0), (0.04, 1.12, 0), 0.08)
    for yaw in (0, math.pi):
        vleaf(x, B3, yaw, (0.03, 1.1, 0.0), 0.42, 0.34, rise=0.08, droop=0.05, th=0.06, n=3, r0=0.02, pitch=D(25), shape=serr)
