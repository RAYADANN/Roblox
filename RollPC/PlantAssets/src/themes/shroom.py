# SHROOM - Hacked components (rank 7, T1 = mid: neon gills/veins), seed Supercharged (rank 5, T0).
# Idea: giant toadstool cluster. Pot = mossy log stump with roots, stem = fat cream stalk with a cute face and skirt,
# bloom = huge red spotted cap with glowing gills, leaves = side branches of little toadstools, fruits = hanging puffballs,
# frond = bark slab with shelf fungi, vines = mycelium tendrils with tiny caps. Seed = spore egg with a baby cap.
import math
from pbase import *

RED, CREAM, MOSS, BARK, DARKC = (0.86, 0.15, 0.13), (0.97, 0.90, 0.76), (0.38, 0.66, 0.24), (0.52, 0.33, 0.18), (0.22, 0.13, 0.10)
CREAM2 = (0.86, 0.74, 0.56)
THEME = {
    'name': 'shroom',
    'colors': {'Body': RED, 'Body2': CREAM, 'Body3': MOSS, 'Body4': BARK, 'Dark': DARKC},
    'slot_colors': {
        'legs': {'Body': BARK, 'Body2': (0.88, 0.70, 0.44), 'Body3': MOSS, 'Body4': RED},
        'torso': {'Body': CREAM, 'Body2': CREAM2, 'Body3': MOSS, 'Body4': (1.0, 0.55, 0.55)},
        'arms': {'Body': CREAM, 'Body2': RED, 'Body3': MOSS, 'Body4': CREAM2},
        'shoulders': {'Body': CREAM, 'Body2': RED, 'Body3': MOSS, 'Body4': CREAM2},
        'reactor': {'Body': BARK, 'Body2': CREAM, 'Body3': MOSS, 'Body4': RED},
        'wings': {'Body': CREAM, 'Body2': RED, 'Body3': MOSS, 'Body4': CREAM2},
        'core': {'Body': CREAM, 'Body2': RED, 'Body3': MOSS, 'Body4': CREAM2},
    },
}


def cap(x, R, c, r, h, k, spot, n=12, tiers=((1.0, 0.36), (0.8, 0.34), (0.48, 0.30)), glow=True, nspots=6, seed=0):
    """stepped toadstool cap; c = centre of the underside. Gills glow from T1."""
    cx, cy, cz = c; y = cy; rings = []
    for (q, f) in tiers:
        x.cyl(k, (cx, y + h * f / 2, cz), r * q, h * f, n=n); rings.append((y + h * f, r * q)); y += h * f
    x.cyl(GL if (glow and R.at(1)) else DK, (cx, cy - 0.03, cz), r * 0.84, 0.07, n=n)
    x.cyl(spot, (cx, cy - 0.08, cz), r * 0.3, 0.06, n=8)
    for i, (yt, rr) in enumerate(rings[:-1]):                       # spots on the step tops
        rn = rings[i + 1][1]; rm = (rr + rn) / 2; s = max(0.05, (rr - rn) * 0.32)
        for j in range(max(3, nspots - 2 * i)):
            a = 2 * math.pi * j / max(3, nspots - 2 * i) + 0.4 * i + seed
            x.bc(spot, (cx + rm * math.cos(a), yt + 0.015, cz + rm * math.sin(a)), (s, 0.035, s))
    x.bc(spot, (cx, rings[-1][0] + 0.015, cz), (max(0.05, r * 0.14), 0.035, max(0.05, r * 0.14)))
    for j in range(nspots):                                         # spots on the brim side
        a = 2 * math.pi * (j + 0.5) / nspots + seed
        x.sub(Ry(-a), (cx, cy, cz)).b(spot, r - 0.02, r + 0.03, h * 0.08, h * 0.28, -r * 0.12, r * 0.12)


def toad(x, R, base, up, r, k=B2, spot=B, stalk=B):
    """small toadstool: stalk from base going 'up' then a cap of radius r"""
    top = (base[0] + up[0], base[1] + up[1], base[2] + up[2])
    x.taper(stalk, base, top, r * 0.5, r * 0.38)
    cap(x, R, top, r, r * 0.75, k, spot, n=8, tiers=((1.0, 0.45), (0.65, 0.35), (0.3, 0.2)), nspots=4)


def legs(x, R):                                   # POT: mossy log stump
    prof = [(0.0, 1.42, B), (0.3, 1.3, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B2, soil=DK, rim_h=0.2, rim_out=0.06, band=0.55, clumps=B3)
    x.hring(DK, RIM_Y - 0.03, RIM_Y + 0.01, 1.0, 1.06)                               # tree ring line
    for i, f in enumerate(x.around(7, -82, 82)):                                   # bark ridges
        f.b(DK, 1.29, 1.38, 0.35 + 0.1 * (i % 3), 2.45 - 0.12 * (i % 2), -0.06, 0.06)
    for f in x.around(3, -60, 60):                                                 # roots
        f.tube(B, [(1.2, 0.5, 0), (1.5, 0.25, 0), (1.62, 0.06, 0)], 0.16, 0.1)
    for (a, y, w) in ((35, 2.45, 0.35), (-40, 1.9, 0.28), (70, 1.2, 0.25)):         # moss patches
        x.sub(Ry(-D(a))).b(B3, 1.27, 1.36, y - w * 0.4, y + w * 0.4, -w, w)
    f = x.sub(Ry(-D(55)))                                                          # shelf fungus on the side
    for j, (y, d) in enumerate(((1.55, 0.42), (1.85, 0.3))):
        f.b(B4, 1.3, 1.3 + d, y, y + 0.12, -0.3 + 0.06 * j, 0.3 - 0.06 * j)
        f.b(B2, 1.3, 1.26 + d, y - 0.05, y, -0.26 + 0.06 * j, 0.26 - 0.06 * j)
    for (px, pz, s) in ((0.7, 0.55, 0.16), (0.95, 0.15, 0.12), (0.45, -0.7, 0.13)):  # tiny rarity-tinted toadstools
        x.st(B2, (px, SOIL_Y, pz), (px, SOIL_Y + s * 1.5, pz), s * 0.5)
        x.cyl(AC, (px, SOIL_Y + s * 1.6, pz), s, s * 0.6, n=8, r2=s * 0.5)


def torso(x, R):                                  # STEM: fat cream stalk with face + skirt
    pts = [(0, 2.5, 0), (0.05, 3.5, 0), (-0.04, 4.6, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.62, 0.42, kinds=(B, B, B2), n=10, collar=B2, veins=False)
    x.ring(B2, (0, 5.25, 0), 0.36, 0.66, 0.1, n=10)                                 # skirt (annulus)
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        x.sub(Ry(-a)).b(B2, 0.5, 0.64, 4.92, 5.22, -0.1, 0.1)
    for sx in (-1, 1):                                                             # cute face (front)
        x.b(DK, sx * 0.1, sx * 0.3, 3.95, 4.3, 0.5, 0.6) if sx > 0 else x.b(DK, -0.3, -0.1, 3.95, 4.3, 0.5, 0.6)
        x.b(B, 0.13 * sx - 0.03 if sx > 0 else -0.17, 0.13 * sx + 0.03 if sx > 0 else -0.11, 4.17, 4.25, 0.6, 0.63)
        x.b(B4, min(sx * 0.32, sx * 0.48), max(sx * 0.32, sx * 0.48), 3.8, 3.9, 0.48, 0.56)
    x.b(DK, -0.1, 0.1, 3.68, 3.74, 0.52, 0.58)
    for (a, y) in ((0.7, 2.75), (2.2, 2.8), (4.0, 2.72), (5.4, 2.78)):              # moss at the foot
        x.sub(Ry(-a)).b(B3, 0.5, 0.74, y - 0.1, y + 0.12, -0.18, 0.18)
    if R.at(1):                                                                    # glowing spore dots on the back
        for i in range(6):
            a = math.pi * 1.5 + (i % 3 - 1) * 0.5; y = 3.3 + 0.32 * i
            r = 0.6 - 0.18 * (y - 2.5) / 3.4
            x.bc(GL, (r * math.cos(a), y, r * math.sin(a)), 0.05)


def head(x, R):                                   # BLOOM: giant red spotted cap
    neck(x, R, B2)
    x.cyl(B2, (0, 6.55, 0), 0.4, 0.7, n=10, r2=0.36)
    cap(x, R, (0, 7.0, 0), 1.95, 1.12, B, B2, n=14, tiers=((1.0, 0.3), (0.86, 0.27), (0.66, 0.25), (0.4, 0.18)), nspots=8)
    toad(x, R, (-0.3, 6.3, 0.2), (-0.45, 0.25, 0.15), 0.38)                     # baby cap at the neck
    toad(x, R, (0.32, 6.25, -0.15), (0.35, 0.18, -0.1), 0.28)


def arms(x, R):                                   # LEAVES: side branch of little toadstools
    to = petiole(x, R, B, to=(1.0, 5.55, 0.05))
    br = [to, (1.6, 5.15, 0.08), (2.2, 4.45, 0.12), (2.5, 3.65, 0.16)]
    x.tube(B, br, 0.12, 0.08)
    toad(x, R, (1.6, 5.15, 0.08), (0.05, 0.4, 0.0), 0.62)
    toad(x, R, (2.2, 4.45, 0.12), (0.12, 0.38, 0.05), 0.48)
    toad(x, R, (2.5, 3.65, 0.16), (0.18, 0.3, 0.06), 0.36)
    for p in ((1.25, 5.42, 0.1), (1.95, 4.8, 0.12)):
        x.bc(B3, p, (0.14, 0.08, 0.14))
    vleaf(x, B3, D(40), (1.15, 5.45, 0.05), 0.9, 0.5, rise=0.2, droop=0.5, th=0.09, n=5, r0=0.0, roll=D(20))


def shoulders(x, R):                              # FRUITS: hanging puffballs + a standing cap
    to = twig(x, R, B, to=(1.45, 6.45, 0.05))
    x.tube(B, [to, (1.95, 6.55, 0.1), (2.35, 6.45, 0.15)], 0.07, 0.05)
    for (top, L, r) in (((1.45, 6.45, 0.05), 0.2, 0.42), ((2.35, 6.45, 0.15), 0.15, 0.3)):
        b = hang(x, B, top, L)
        c = (b[0], b[1] - r * 0.9, b[2])
        x.ball(B4, c, (r, r * 0.92, r), n=8)
        x.cyl(B, (b[0], b[1] - 0.04, b[2]), r * 0.45, 0.1, n=8)
        for j in range(6):
            a = 2 * math.pi * j / 6; e = 0.35 if j % 2 else -0.2
            k = GL if (R.at(1) and j % 2) else B2
            x.bc(k, (c[0] + r * 0.95 * math.cos(a) * math.cos(e), c[1] + r * 0.9 * math.sin(e), c[2] + r * 0.95 * math.sin(a) * math.cos(e)), 0.055)
    toad(x, R, (1.95, 6.55, 0.1), (0.0, 0.18, 0.0), 0.3)


def reactor(x, R):                                # FROND: bark slab with shelf fungi
    b = frond_mount(x, R, B)
    x.b(B, -0.72, 0.72, 3.55, 6.55, -1.48, -0.98)
    for i in range(5):                                                               # bark ridges (back)
        u = -0.56 + 0.28 * i
        x.b(DK, u - 0.05, u + 0.05, 3.7 + 0.1 * (i % 2), 6.4 - 0.15 * (i % 3), -1.54, -1.48)
    x.b(B3, -0.74, 0.74, 6.55, 6.68, -1.5, -0.96)                                   # moss top
    x.b(B3, -0.5, 0.3, 6.68, 6.76, -1.4, -1.06)
    for (px, py, d, w) in ((0.32, 4.15, 0.55, 0.5), (-0.36, 4.9, 0.5, 0.46), (0.28, 5.7, 0.42, 0.4)):   # shelves
        for j in range(3):
            dd = d * (1 - 0.28 * j); ww = w * (1 - 0.25 * j)
            x.b(B4 if j < 2 else B2, px - ww, px + ww, py + 0.1 * j, py + 0.1 * j + 0.12, -1.48 - dd, -1.48)
        x.b(GL if R.at(1) else B2, px - w * 0.9, px + w * 0.9, py - 0.05, py, -1.48 - d * 0.92, -1.48)
    toad(x, R, (-0.35, 6.68, -1.22), (0.0, 0.18, 0.0), 0.26)
    toad(x, R, (0.42, 6.62, -1.3), (0.05, 0.12, -0.02), 0.2)


def wings(x, R):                                  # VINES: mycelium tendrils with tiny caps
    s = vine_root(x, R, B)
    p1 = [s, (1.4, 6.3, -1.3), (2.2, 6.85, -1.5), (2.9, 7.1, -1.6), (3.25, 6.85, -1.7)]
    p2 = [s, (1.25, 5.4, -1.35), (2.05, 5.0, -1.65), (2.75, 4.55, -1.9)]
    x.tube(B, p1, 0.1, 0.06); x.tube(B4, p2, 0.09, 0.05)
    toad(x, R, (3.25, 6.85, -1.7), (0.05, 0.25, 0.0), 0.32)
    toad(x, R, (2.75, 4.55, -1.9), (0.08, 0.22, 0.0), 0.26)
    toad(x, R, (2.2, 6.85, -1.5), (0.0, 0.16, 0.05), 0.18)
    for i, p in enumerate(((1.8, 6.62, -1.42), (2.6, 7.05, -1.56), (1.65, 5.2, -1.5), (2.4, 4.8, -1.78))):
        x.bc(GL if R.at(1) else B3, p, 0.06)


def core(x, R):                                   # SEED: spore egg with a baby spotted cap
    x.ball(B, (0, -0.25, 0), (0.72, 0.95, 0.72), n=10)
    x.ring(AC, (0, -0.95, 0), 0.4, 0.58, 0.12, n=10)
    cap(x, R, (0, 0.45, 0), 1.05, 0.85, B2, B, n=12, tiers=((1.0, 0.4), (0.72, 0.35), (0.4, 0.25)), glow=False, nspots=6)
    for (a, y) in ((0.6, -0.4), (2.4, -0.1), (4.1, -0.55), (5.3, -0.2)):
        x.bc(B4, (0.7 * math.cos(a), y, 0.7 * math.sin(a)), (0.08, 0.1, 0.08))
    for sx in (-1, 1):                                                              # sleepy face
        x.b(DK, sx * 0.14 - 0.1, sx * 0.14 + 0.1, 0.02, 0.08, 0.66, 0.74)
    x.b(B3, -0.5, -0.2, -1.1, -0.98, 0.25, 0.5)
