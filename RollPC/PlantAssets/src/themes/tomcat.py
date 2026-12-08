# TOMCAT - Supercharged components (rank 5, T0), seed Epic (rank 3).
# Idea: cattail reeds (cat-tails). Pot = wooden marsh tub with iron hoops, filled with pond water and a lily pad,
# stem = reed stalk with two little side cattails and sheath blades, bloom = three tabby-striped cattail spikes (the
# tallest bursting into fluff) among arching reed blades, leaves = long arching reed blades, fruits = hanging fluffy
# tabby tails, frond = fan of tall reed blades with two cattails, vines = arching reed with a cattail and a fluffy tail.
# Seed = tabby cattail seed with cat ears, cat eyes and a green spike.
import math
from pbase import *

REED, REED2, BROWN, FLUFF, STRIPE = (0.40, 0.62, 0.24), (0.62, 0.78, 0.32), (0.55, 0.32, 0.16), (0.97, 0.91, 0.78), (0.26, 0.15, 0.08)
WOOD, IRON, WATER, PINK = (0.64, 0.45, 0.27), (0.42, 0.42, 0.46), (0.30, 0.62, 0.86), (1.0, 0.62, 0.66)
THEME = {
    'name': 'tomcat',
    'colors': {'Body': REED, 'Body2': BROWN, 'Body3': FLUFF, 'Body4': REED2, 'Dark': STRIPE},
    'slot_colors': {
        'legs': {'Body': WOOD, 'Body2': IRON, 'Body3': WATER, 'Body4': REED},
        'core': {'Body': BROWN, 'Body2': FLUFF, 'Body3': REED, 'Body4': PINK},
    },
}
reed = lambda t: max(0.1, min(1.0, 2.2 * math.sin(math.pi * (0.03 + 0.9 * t))) * (1.0 - 0.6 * t))


def cattail(x, base, tilt, stalk, head, r, k=B2, stripe=DK, tip=B, fluff=None):
    """reed stalk from base leaning 'tilt' deg toward +X, then a brown spike with tabby stripes and a green tip"""
    f = x.sub(Rz(D(-tilt)), base)
    f.st(tip, (0, 0, 0), (0, stalk, 0), 0.08)
    f.cyl(k, (0, stalk + head / 2, 0), r, head, n=8)
    f.cyl(k, (0, stalk - 0.03, 0), r * 0.7, 0.1, n=8)
    f.cyl(k, (0, stalk + head + 0.03, 0), r * 0.7, 0.1, n=8)
    for j in range(3): f.cyl(stripe, (0, stalk + head * (0.25 + 0.25 * j), 0), r + 0.025, 0.07, n=8)
    f.taper(tip, (0, stalk + head + 0.06, 0), (0, stalk + head + 0.4, 0), 0.06, 0.02)
    if fluff:
        for (u, v, w, s) in ((r * 0.9, 0.62, 0.1, 0.15), (r * 1.0, 0.8, -0.08, 0.13), (r * 0.7, 0.92, 0.18, 0.11)):
            f.ball(fluff, (u, stalk + head * v, w), s, n=6)


def fluffytail(x, top, rel, r0, r1):
    pts = [top] + [(top[0] + p[0], top[1] + p[1], top[2] + p[2]) for p in rel]
    x.tube(B2, pts, r0, r1, kinds=(B2, B2, DK))
    e = pts[-1]
    x.ball(B3, e, (r1 * 1.7, r1 * 1.7, r1 * 1.7), n=6)


def legs(x, R):                                   # POT: wooden marsh tub with pond water
    prof = [(0.0, 1.05, B), (0.5, 1.22, B), (1.4, 1.34, B), (2.3, 1.24, B), (2.56, 1.2, B)]
    pot(x, R, prof, rim=B, soil=B3, rim_h=0.2, rim_out=0.1, band=1.4, clumps=B4)
    r = lambda y: 1.05 + 0.34 * y if y < 0.5 else (1.22 + 0.12 * (y - 0.5) / 0.9 if y < 1.4 else 1.34 - 0.1 * (y - 1.4) / 0.9)
    for f in x.around(8, -84, 84):                                                  # stave seams
        f.st(DK, (r(0.1) + 0.0, 0.1, 0), (r(1.4) + 0.0, 1.4, 0), 0.05, 0.05, up=(1, 0, 0))
        f.st(DK, (r(1.4) + 0.0, 1.4, 0), (r(2.45) + 0.0, 2.45, 0), 0.05, 0.05, up=(1, 0, 0))
    x.hring(B2, 0.45, 0.6, 1.17, 1.27, 12, 1.29, 1.19)
    x.hring(B2, 2.05, 2.2, 1.22, 1.31, 12, 1.29, 1.2)
    x.cyl(B4, (0.62, SOIL_Y + 0.04, -0.45), 0.32, 0.05, n=8)                         # lily pad
    for (px, pz, h) in ((0.85, -0.1, 0.3), (0.75, -0.25, 0.22)):
        x.taper(B4, (px, SOIL_Y, pz), (px + 0.05, SOIL_Y + h, pz), 0.07, 0.02)


def torso(x, R):                                  # STEM: reed stalk with side cattails and sheath blades
    pts = [(0, 2.5, 0), (0.02, 4.2, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.38, 0.32, kinds=(B, B, B4), n=8, collar=B2)
    cattail(x, (0.5, 2.6, 0.12), 4, 1.6, 0.62, 0.13)
    cattail(x, (-0.45, 2.6, -0.25), -5, 1.1, 0.6, 0.13)
    for i in range(3):
        a = D(90 + 120 * i + 20)
        vleaf(x, B4, -a, (0, 2.75, 0), 1.0, 0.26, rise=0.3, droop=0.5, th=0.06, n=6, r0=0.3, shape=reed, pitch=D(62))


def head(x, R):                                   # BLOOM: three tabby cattails among arching reed blades
    neck(x, R, B)
    for (yaw, k) in ((20, B4), (160, B), (250, B4), (300, B)):
        vleaf(x, k, -D(yaw), (0, 6.2, 0), 1.6, 0.26, rise=0.0, droop=0.6, th=0.06, n=7, r0=0.05, shape=reed, pitch=D(65))
    cattail(x, (0, 6.15, 0), 0, 0.55, 0.95, 0.27, fluff=B3)
    cattail(x, (-0.18, 6.2, 0.1), -25, 0.5, 0.75, 0.22)
    cattail(x, (0.18, 6.2, -0.1), 22, 0.45, 0.72, 0.21)
    if R.at(1): x.ball(GL, (0, 7.7, 0.3), 0.06, n=6)


def arms(x, R):                                   # LEAVES: long arching reed blades
    to = petiole(x, R, B, to=(0.9, 5.6, 0.05))
    for (yaw, L, rise, droop, k, pitch) in ((-8, 1.9, 0.9, 2.1, B4, 10), (-28, 1.7, 0.6, 1.9, B, 5), (25, 1.6, 1.2, 1.4, B4, 30)):
        vleaf(x, k, D(yaw), to, L, 0.34, rise=rise, droop=droop, th=0.08, n=8, r0=0.05, shape=reed, pitch=D(pitch), roll=D(25))


def shoulders(x, R):                              # FRUITS: hanging fluffy tabby tails
    to = twig(x, R, B, to=(1.4, 6.6, 0.05))
    x.tube(B, [to, (1.9, 6.72, 0.1), (2.4, 6.6, 0.15)], 0.06, 0.045)
    fluffytail(x, (1.4, 6.55, 0.05), [(0.05, -0.5, 0.05), (-0.05, -1.0, 0.1), (0.12, -1.4, 0.12), (0.32, -1.5, 0.12)], 0.2, 0.15)
    fluffytail(x, (2.4, 6.55, 0.15), [(0.0, -0.45, 0.0), (0.08, -0.85, 0.05), (-0.1, -1.08, 0.05)], 0.16, 0.12)
    vleaf(x, B4, D(30), (1.9, 6.72, 0.1), 0.6, 0.26, rise=0.3, droop=0.2, th=0.06, n=5, r0=0.0, shape=reed)


def reactor(x, R):                                # FROND: fan of tall reed blades with two cattails
    b = frond_mount(x, R, B)
    for i, (a, L) in enumerate(((66, 1.85), (80, 2.05), (100, 2.0), (114, 1.8))):
        vleaf(x, B4 if i % 2 else B, 0, (0, 4.85, -1.12 - 0.05 * i), L, 0.36, rise=0, droop=0, th=0.08, n=8, r0=0.1,
              shape=reed, M=Rz(D(a)) @ Rx(D(90)))
    cattail(x, (0.25, 4.7, -1.38), 8, 0.85, 0.85, 0.2)
    cattail(x, (-0.25, 4.6, -1.42), -10, 0.6, 0.8, 0.18)


def wings(x, R):                                  # VINES: arching reed with a cattail and a fluffy tail
    s = vine_root(x, R, B)
    x.tube(B, [s, (1.4, 6.25, -1.3), (2.3, 6.55, -1.55), (3.05, 6.2, -1.7)], 0.08, 0.06)
    x.tube(B, [s, (1.25, 5.35, -1.4), (1.95, 4.85, -1.75), (2.6, 4.55, -1.95)], 0.07, 0.05)
    cattail(x, (2.3, 6.55, -1.55), 10, 0.22, 0.6, 0.16)
    fluffytail(x, (3.05, 6.2, -1.7), [(0.05, -0.4, 0.0), (0.18, -0.72, 0.0)], 0.14, 0.11)
    for (p, yaw) in (((1.95, 4.85, -1.75), 20), ((1.25, 5.35, -1.4), -40)):
        vleaf(x, B4, D(yaw), p, 0.8, 0.22, rise=0.4, droop=0.5, th=0.06, n=5, r0=0.03, shape=reed)
    x.ball(B3, (2.65, 4.6, -1.95), 0.13, n=6)


def core(x, R):                                   # SEED: tabby cattail seed with cat ears and cat eyes
    x.cyl(B, (0, -0.2, 0), 0.62, 1.5, n=10, rot=0)
    x.cyl(B, (0, -1.0, 0), 0.45, 0.14, n=10, r2=0.62, rot=0)
    x.cyl(B, (0, 0.6, 0), 0.62, 0.14, n=10, r2=0.45, rot=0)
    for y in (-0.75, -0.5): x.ring(DK, (0, y, 0), 0.6, 0.66, 0.08, n=10)
    ap = 0.62 * math.cos(math.pi / 10)
    for sd in (1, -1):
        pointy_ear(x, B, (0.3 * sd, 0.6, 0.0), 0.95, sd, inner=B4)
        x.b(B3, 0.22 * sd - 0.1, 0.22 * sd + 0.1, 0.04, 0.3, ap - 0.03, ap + 0.03)
        x.b(DK, 0.22 * sd - 0.03, 0.22 * sd + 0.03, 0.07, 0.27, ap, ap + 0.05)
        for dy in (0.03, -0.06):
            x.st(B2, (0.2 * sd, -0.1, ap + 0.02), (0.7 * sd, -0.1 + dy * 2, ap - 0.1), 0.03)
    x.bc(B4, (0, -0.06, ap + 0.02), (0.06, 0.04, 0.03))
    for dx in (-0.14, 0.0, 0.14): x.b(DK, dx - 0.035, dx + 0.035, 0.36, 0.5, ap - 0.03, ap + 0.02)
    x.ball(B2, (0.0, 0.74, -0.08), (0.28, 0.16, 0.25), n=8)
    x.taper(B3, (0, 0.72, 0), (0, 1.32, 0), 0.12, 0.03)
