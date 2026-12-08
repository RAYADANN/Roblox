# IMP — Encrypted components (rank 8, tier 1), Hacked core (Power cell with a grinning devil-face heart)
# Read: cheeky little devil — red skin, big curved ivory horns, pointy ears, fanged grin, goatee,
# maroon goat-fur legs with cloven hooves, claws, flame tufts on the pads, a pitchfork + arrow-tipped tail on the back,
# small red bat wings. Tier 1: compact silhouette, a little neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone
from w3glib import cyl, ball, horn, bezier

THEME = {
    'name': 'imp', 'core': 'cell',
    'colors': {'Body': (0.86, 0.15, 0.12), 'Body2': (0.40, 0.09, 0.10), 'Body3': (0.94, 0.86, 0.68),
               'Body4': (1.00, 0.58, 0.10), 'Dark': (0.10, 0.05, 0.06), 'Ring1': (1.00, 0.58, 0.10)},
}
RED, FUR, BONE, FLM = 'Body', 'Body2', 'Body3', 'Body4'


def tuft(g, x0, x1, y, z, n=4, h=0.22, kind=FUR, face=1):
    """row of shaggy fur tufts hanging down (front face at z, facing +z when face=1)"""
    w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w; hh = h * (1.0 if i % 2 else 0.75)
        g.hull(kind, [(a, y, z), (a + w, y, z), (a + w / 2, y - hh, z + 0.04 * face), (a, y, z + 0.10 * face), (a + w, y, z + 0.10 * face)])


def flame(g, c, s=1.0, k_out=RED, k_in=FLM):
    """stylised flame: outer red tongue + inner orange tongue (XY plane, faces +z)"""
    x, y, z = c
    for (k, sc, dz) in ((k_out, 1.0, 0.0), (k_in, 0.6, 0.06)):
        q = [(x - 0.22 * s * sc, y), (x + 0.22 * s * sc, y), (x + 0.26 * s * sc, y + 0.24 * s * sc), (x + 0.06 * s * sc, y + 0.62 * s * sc),
             (x - 0.10 * s * sc, y + 0.38 * s * sc), (x - 0.24 * s * sc, y + 0.20 * s * sc)]
        g.hull(k, [(u, v, z + dz + t) for (u, v) in q for t in (0, 0.10)])


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                # goat fur shin, bent back
        g.b(FUR, LX - 0.56, LX + 0.56, 1.10, 1.86, -0.66, 0.52)
        tuft(g, LX - 0.58, LX + 0.58, 1.86, 0.52, n=4, h=0.26)
        tuft(g, LX - 0.58, LX + 0.58, 1.46, 0.52, n=4, h=0.22)
        g.b(FUR, LX - 0.44, LX + 0.44, 1.30, 1.80, -0.86, -0.66)                     # hock bulge at the back
        g.neon(R.at(1), 'S', LX + 0.56, -0.40, 0.30, 1.30, 1.33, t=0.03)

    def foot(g, R):                                                                # cloven hoof
        g.b(FUR, LX - 0.58, LX + 0.58, 0.60, 0.80, -0.70, 0.70)
        tuft(g, LX - 0.58, LX + 0.58, 0.80, 0.70, n=4, h=0.18)
        for sx in (-1, 1):
            x0, x1 = sorted((LX + sx * 0.04, LX + sx * 0.60))
            g.b(D, x0, x1, 0.0, 0.60, -0.70, 0.96)
            g.hull(D, [(x0, 0.0, 0.96), (x1, 0.0, 0.96), (x0, 0.40, 0.96), (x1, 0.40, 0.96), ((x0 + x1) / 2, 0.0, 1.30), ((x0 + x1) / 2, 0.14, 1.26)])
            g.b(BONE, x0 + 0.04, x1 - 0.04, 0.44, 0.52, 0.90, 0.98)
        g.neon(R.at(1), 'F', 0.98, LX - 0.40, LX + 0.40, 0.28, 0.31, t=0.03)

    def knee(g, R):                                                                # little knee horn
        g.b(RED, LX - 0.32, LX + 0.32, 1.86, 2.16, 0.46, 0.62)
        horn(g, BONE, [(LX, 2.04, 0.60), (LX, 2.10, 0.86), (LX, 2.34, 1.00)], 0.12, 0.02)

    def thigh(g, R):
        g.b(D, LX - 0.62, LX + 0.62, 2.18, 2.28, -0.56, 0.62)
        tuft(g, LX - 0.60, LX + 0.60, 2.28, 0.56, n=4, h=0.16)
    leg(g, R, thigh=RED, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=RED, belly=RED, skip=('pecs',))
    for sx in (-1, 1):                                                             # flame emblems on the pecs
        x = sx * 1.06
        g.b(D, x - 0.36, x + 0.36, 4.74, 5.60, 0.70, 0.76)
        flame(g, (x, 4.82, 0.76), s=1.10)
    # spiked collar
    g.b(D, -1.00, 1.00, 5.60, 5.78, -0.66, 0.78)
    for x in (-0.80, -0.40, 0.40, 0.80):
        g.spike(BONE, (x, 5.69, 0.78), (x, 5.69, 1.04), 0.14, 0.14)
    # belt with a fork buckle
    g.b(D, -1.04, 1.04, 3.16, 3.30, -0.64, 0.66)
    g.b(FLM, -0.18, 0.18, 3.10, 3.36, 0.66, 0.72)
    for x in (-0.10, 0.0, 0.10):
        g.b(D, x - 0.025, x + 0.025, 3.18, 3.32, 0.72, 0.74, flat=True)


def head(p, g, R):
    base.neck(g, R)
    g.b(RED, -0.66, 0.66, 6.12, 7.10, -0.60, 0.56)
    g.b(RED, -0.54, 0.54, 7.10, 7.24, -0.50, 0.46)
    # angry brows + glowing eyes
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.10, sx * 0.54))
        g.b(D, x0, x1, 6.60, 6.82, 0.56, 0.62)
        g.b('Eyes', min(x0, x1) + 0.08, max(x0, x1) - 0.06, 6.64, 6.76, 0.60, 0.66)
        g.hull(D, [(sx * 0.08, 6.92, 0.56), (sx * 0.08, 6.92, 0.66), (sx * 0.58, 7.06, 0.56), (sx * 0.58, 7.06, 0.66),
                   (sx * 0.08, 6.84, 0.56), (sx * 0.08, 6.84, 0.66), (sx * 0.58, 6.96, 0.56), (sx * 0.58, 6.96, 0.66)])
    # wide fanged grin + goatee
    g.b(D, -0.42, 0.42, 6.30, 6.46, 0.56, 0.60)
    g.b(D, -0.50, -0.38, 6.40, 6.52, 0.56, 0.60); g.b(D, 0.38, 0.50, 6.40, 6.52, 0.56, 0.60)
    for x in (-0.24, 0.24):
        g.hull(BONE, [(x - 0.07, 6.46, 0.60), (x + 0.07, 6.46, 0.60), (x, 6.30, 0.62), (x - 0.07, 6.46, 0.64), (x + 0.07, 6.46, 0.64)])
    g.hull(D, [(-0.14, 6.14, 0.50), (0.14, 6.14, 0.50), (-0.14, 6.14, 0.60), (0.14, 6.14, 0.60), (0.0, 5.94, 0.66), (0.0, 5.98, 0.56)])
    # pointy ears
    for sx in (-1, 1):
        g.hull(RED, [(sx * 0.66, 6.50, -0.16), (sx * 0.66, 6.50, 0.16), (sx * 0.66, 6.86, -0.16), (sx * 0.66, 6.86, 0.16),
                     (sx * 1.10, 7.00, -0.02), (sx * 1.10, 7.04, 0.02)])
        g.b(FUR, sx * 0.66, sx * 0.80, 6.58, 6.78, -0.08, 0.08)
    # big curved ivory horns (topper)
    for sx in (-1, 1):
        pts = bezier((sx * 0.40, 7.16, 0.0), (sx * 1.00, 7.44, 0.0), (sx * 0.86, 8.14, -0.20), n=6)
        horn(g, BONE, pts, 0.27, 0.03, n=8, kinds=(BONE, BONE, FUR) if R.at(1) else None)
    g.neon(R.at(1), 'F', 0.56, -0.40, 0.40, 6.22, 6.25, t=0.03)


def arms(p, g, R):
    def fore(g, R):
        g.b(RED, 1.50, 2.68, 2.84, 3.96, -0.58, 0.58)
        g.b(D, 1.44, 2.74, 3.10, 3.60, -0.64, 0.64)                                 # spiked bracer
        for z in (-0.30, 0.10, 0.48):
            g.spike(BONE, (2.74, 3.35, z), (3.00, 3.35, z), 0.16, 0.16, up=(0, 1, 0))
        tuft(g, 1.48, 2.70, 3.96, 0.58, n=4, h=0.18)
        g.neon(R.at(1), 'F', 0.64, 1.70, 2.48, 3.33, 3.37, t=0.03)

    def fist(g, R):                                                                # claw hand
        block_fist(g, R, shell=RED, knuckle=D, palm=D)
        for i in range(4):
            x = 1.58 + i * 0.33
            horn(g, BONE, [(x, 2.10, 0.66), (x, 2.00, 0.86), (x, 1.80, 0.92)], 0.08, 0.015)

    def upper(g, R):
        g.b(D, 1.58, 2.38, 4.86, 4.96, -0.44, 0.44)
    arm(g, R, upper=RED, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=RED, layers=1, skip=('crest',))
    # flame tufts on top of the pad
    for (x, z, s) in ((2.03, 0.0, 1.30), (1.62, 0.22, 0.90), (2.44, -0.20, 0.95), (1.70, -0.34, 0.70), (2.40, 0.36, 0.70)):
        flame(g, (x, 6.48, z - 0.05), s=s)
    g.b(D, 1.34, 2.72, 6.44, 6.52, -0.60, 0.60)
    if R.at(1):
        g.b(G, 1.94, 2.12, 6.52, 6.60, -0.06, 0.06)


def reactor(p, g, R):
    base.reactor(g, R, shell=RED)
    # pitchfork strapped diagonally across the back
    a, b = Vector((0.86, 3.56, -1.52)), Vector((-0.64, 6.20, -1.52)); d = (b - a).normalized(); n = Vector((-d.y, d.x, 0))
    g.taper(D, tuple(a), tuple(b), 0.17, 0.17, 0.17, 0.17)
    g.taper(BONE, tuple(b - d * 0.05 + n * 0.34), tuple(b - d * 0.05 - n * 0.34), 0.16, 0.16, 0.16, 0.16)
    for k in (-1, 0, 1):
        s = b + n * 0.26 * k
        L = 0.60 if k == 0 else 0.46
        g.spike(BONE, tuple(s - d * 0.02), tuple(s + d * L), 0.16, 0.14)
    for y in (4.10, 5.10):                                                         # straps
        g.b(D, -0.94, 0.94, y, y + 0.12, -1.44, -1.40)
    # arrow-tipped tail curling out from the bottom
    pts = bezier((0.0, 3.70, -1.40), (0.30, 3.50, -2.00), (-0.80, 4.40, -1.95), n=6)
    horn(g, RED, pts, 0.16, 0.10, n=6)
    e = Vector(pts[-1]); d2 = (e - Vector(pts[-2])).normalized(); n2 = Vector((-d2.y, d2.x, 0))
    g.hull(RED, [tuple(e + n2 * 0.32), tuple(e - n2 * 0.32), tuple(e + d2 * 0.56)] + [tuple(e + n2 * 0.32 + Vector((0, 0, 0.12))), tuple(e - n2 * 0.32 + Vector((0, 0, 0.12))), tuple(e + d2 * 0.56 + Vector((0, 0, 0.12)))])
    g.neon(R.at(1), 'K', -1.40, -0.50, 0.50, 3.76, 3.80, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(RED, 0.90, 1.24, 5.30, 6.10, -1.80, -1.58)
    root = Vector((1.10, 6.00, -1.74))
    tips = [Vector((2.30, 7.30, -1.74)), Vector((2.90, 6.50, -1.74)), Vector((2.80, 5.50, -1.74)), Vector((2.10, 4.90, -1.74))]
    for a, b in zip(tips[:-1], tips[1:]):                                          # membrane panels (scalloped)
        m = (a + b) / 2; m = root + (m - root) * 0.78
        g.hull(FUR, [(p.x, p.y, p.z + s) for p in (root, a, b, m) for s in (-0.04, 0.04)], flat=True)
    g.hull(FUR, [(p.x, p.y, p.z + s) for p in (root, tips[-1], Vector((1.10, 5.10, -1.74))) for s in (-0.04, 0.04)], flat=True)
    for t in tips:                                                                 # bones
        horn(g, D, [tuple(root), tuple(root + (t - root) * 0.5 + Vector((0, 0.08, -0.04))), tuple(t)], 0.08, 0.03)
        g.spike(BONE, tuple(t), tuple(t + (t - root).normalized() * 0.22), 0.08, 0.08)
    g.neon(R.at(1), 'K', -1.80, 0.94, 1.20, 5.50, 5.54, t=0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):
        g.f(RED, 'F', 0.56, -0.46, 0.46, -0.70, 0.40, 0, 0.06)
        for sx in (-1, 1):                                                         # slanted glowing eyes
            g.hull(G, [(sx * 0.10, -0.02, 0.62), (sx * 0.36, 0.10, 0.62), (sx * 0.36, -0.12, 0.62), (sx * 0.10, -0.12, 0.62),
                       (sx * 0.10, -0.02, 0.68), (sx * 0.36, 0.10, 0.68), (sx * 0.36, -0.12, 0.68), (sx * 0.10, -0.12, 0.68)])
        g.b(G, -0.30, 0.30, -0.46, -0.36, 0.62, 0.68)                             # grin
        g.b(G, -0.38, -0.28, -0.40, -0.30, 0.62, 0.68); g.b(G, 0.28, 0.38, -0.40, -0.30, 0.62, 0.68)
        for sx in (-1, 1):                                                         # little horns poking above the window
            horn(g, BONE, [(sx * 0.40, 0.40, 0.62), (sx * 0.52, 0.62, 0.66), (sx * 0.48, 0.84, 0.64)], 0.10, 0.02)
    corebase.cell(g, R, body=RED, heart=heart, skip=('handle',))
    g.ring('Ring1', 1.10, 0.06, 0.06, n=12)
    for k in range(4):
        a = k * math.pi / 2
        g.ob('Ring1', (1.10 * math.cos(a), 1.10 * math.sin(a), 0.0), (0.12, 0.08, 0.08), rot=(0, 0, a))
