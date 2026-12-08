# WASD - Bluescreen components (rank 20, T3 top tier), seed Bluescreen (T3).
# Idea: FOUR-LEAF CLOVER WITH KEY-SHAPED LEAVES (plant first: a giant lucky clover whose four heart leaflets each carry
# a white keycap - W up, A left, S down, D right = the WASD cross). Pot = charcoal pot with a row of white keycap stones,
# gold rim and a magenta RGB glow band; stem = clover stalk with gold bands and little trefoils; bloom = big 4-leaf
# clover (lime leaflets, magenta under-layer of 4 diagonal leaflets = layered crown, keycaps with glowing letters,
# gold lucky knob, orbiting gold/magenta shards (T3)); leaves = trefoil sprig with pale chevrons; fruits = upright
# magenta/white clover pom flowers; frond = sunburst fan of clover leaflets with a gold lucky ring; vines = clover
# runners with trefoils and a mini 4-leaf clover tip. Seed = lime clover seed with a keycap face + spinning leaflet ring.
import math
from mathutils import Vector, Matrix
from pbase import *

LIME, MAGENTA, GOLD, WHITE, CHAR = (0.30, 0.82, 0.30), (0.88, 0.22, 0.80), (1.0, 0.78, 0.20), (0.96, 0.96, 0.98), (0.20, 0.20, 0.25)
THEME = {
    'name': 'wasd',
    'colors': {'Body': LIME, 'Body2': MAGENTA, 'Body3': GOLD, 'Body4': WHITE, 'Dark': (0.08, 0.08, 0.11),
               'Ring1': LIME, 'Ring2': GOLD},
    'slot_colors': {
        'legs': {'Body': CHAR, 'Body2': MAGENTA, 'Body3': GOLD, 'Body4': WHITE},
        'torso': {'Body': CHAR, 'Body2': LIME, 'Body3': GOLD, 'Body4': WHITE},
        'wings': {'Body': CHAR, 'Body2': LIME, 'Body3': GOLD, 'Body4': WHITE},
        'shoulders': {'Body': CHAR, 'Body2': MAGENTA, 'Body3': GOLD, 'Body4': WHITE},
    },
}
FACE = Rx(D(90))
GLYPH = {
    'W': ('1...1', '1...1', '1.1.1', '11.11', '1...1'),
    'A': ('.111.', '1...1', '11111', '1...1', '1...1'),
    'S': ('.1111', '1....', '.111.', '....1', '1111.'),
    'D': ('1111.', '1...1', '1...1', '1...1', '1111.'),
}


def glyph(f, k, ch, px, z0, z1):
    """5x5 pixel letter on the local XY plane centred at 0 (row runs merged into bricks)"""
    rows = GLYPH[ch]
    for r, row in enumerate(rows):
        y = (2 - r) * px; c = 0
        while c < 5:
            if row[c] == '1':
                e = c
                while e + 1 < 5 and row[e + 1] == '1': e += 1
                f.b(k, (c - 2.5) * px, (e - 1.5) * px, y - px / 2, y + px / 2, z0, z1)
                c = e + 1
            else: c += 1


def keycap(x, R, c, s, ch, k=B4, tilt=0.0):
    f = x.sub(Rx(D(tilt)), c)
    f.b(k, -s, s, -s, s, 0.0, 0.12)
    f.b(k, -s * 0.8, s * 0.8, -s * 0.75, s * 0.85, 0.12, 0.2)
    glyph(f, GL if R.at(1) else DK, ch, s * 0.26, 0.19, 0.24)
    return f


def leaflet(x, k, c, a, L, W, th=0.1, droop=0.15, z=0.0, chev=None):
    """clover leaflet: heart with the notch OUT at angle a (deg) from centre c, point at the centre; face +Z"""
    d = Vector((math.cos(D(a)), math.sin(D(a)), 0)); base = Vector(c) + d * L + Vector((0, 0, z))
    f = heart(x, k, tuple(base), L, W, Rz(D(a + 180)) @ FACE, rise=0.0, droop=droop, th=th, n=6)
    if chev:
        s = Vector((-d.y, d.x, 0)); m = Vector(c) + d * L * 0.45 + Vector((0, 0, z + th * 0.6 + 0.02))
        for sg in (-1, 1): x.st(chev, tuple(m), tuple(m + d * L * 0.28 + s * sg * W * 0.25), 0.07, 0.04, up=(0, 0, 1))
    return f


def trefoil(x, R, c, L, k=B, chev=B4, z=0.0):
    for a in (90, 210, 330): leaflet(x, k, c, a, L, L * 1.05, th=0.08, z=z, chev=chev)
    puff(x, B3, (c[0], c[1], c[2] + z + 0.06), L * 0.16, ry=0.05, n=6, M=FACE)


def legs(x, R):                                   # POT: charcoal pot + white keycap stones + RGB band
    prof = [(0.0, 1.0, B), (0.3, 1.12, B), (1.4, 1.2, B), (2.56, 1.3, B)]
    pot(x, R, prof, rim=B3, soil=DK, n=12, rim_h=0.24, rim_out=0.1, band=0.6, clumps=B2)
    for row, y in enumerate((1.25, 1.85)):
        for i, f in enumerate(x.around(5 - row, -78, 78)):
            r = 1.2 + 0.05 * row
            f.b(B4, r - 0.04, r + 0.12, y - 0.24, y + 0.24, -0.22, 0.22)
            f.b(B4, r + 0.12, r + 0.18, y - 0.18, y + 0.2, -0.17, 0.17)
            if R.at(2) and (i + row) % 2 == 0: f.b(GL, r + 0.18, r + 0.2, y - 0.04, y + 0.08, -0.08, 0.08)
    for (px, pz) in ((0.5, 0.45), (0.8, -0.3)):                              # keycap stones on the soil
        x.b(B4, px - 0.15, px + 0.15, SOIL_Y - 0.02, SOIL_Y + 0.14, pz - 0.15, pz + 0.15)


def torso(x, R):                                  # STEM: clover stalk, gold bands, little trefoils
    pts = [(0, 2.5, 0), (0.03, 3.6, 0.02), (-0.03, 4.8, 0), (0, 5.95, 0)]
    stem(x, R, pts, 0.36, 0.31, kinds=(B, B), n=8, collar=B3)
    for y in (3.3, 4.6): x.ring(B3, (0, y, 0), 0.28, 0.42, 0.12, n=8)
    for (sd, y) in ((1, 3.85), (-1, 5.1)):
        x.st(B, (0.25 * sd, y - 0.25, 0.1), (0.5 * sd, y, 0.3), 0.07, 0.07)
        trefoil(x, R, (0.5 * sd, y + 0.05, 0.32), 0.34, k=B2)


def head(x, R):                                   # BLOOM: giant 4-leaf clover with WASD keycaps
    neck(x, R, B)
    c = (0, 7.1, 0.12)
    x.st(B, (0, 6.15, 0.0), (0, 6.95, 0.1), 0.2, 0.2)
    for a in (45, 135, 225, 315):                                            # magenta under-layer (layered crown)
        leaflet(x, B2, c, a, 0.8, 0.78, th=0.08, z=-0.12)
    for (a, ch) in ((90, 'W'), (180, 'A'), (270, 'S'), (0, 'D')):
        leaflet(x, B, c, a, 0.86, 1.0, th=0.1, chev=None)
        d = Vector((math.cos(D(a)), math.sin(D(a)), 0))
        keycap(x, R, tuple(Vector(c) + d * 0.52 + Vector((0, 0, 0.1))), 0.23, ch)
        if R.at(2):
            p = Vector(c) + d * 0.8 + Vector((0, 0, 0.08)); s = Vector((-d.y, d.x, 0))
            for sg in (-1, 1): puff(x, GL, tuple(p + s * sg * 0.28), 0.05, ry=0.03, n=6, M=FACE)
    puff(x, B3, (c[0], c[1], c[2] + 0.12), 0.2, ry=0.1, n=8, M=FACE)                    # gold lucky knob
    x.star(B3, (c[0], c[1], c[2] + 0.22), 0.14, th=0.05, n=4, M=FACE)
    if R.at(3):
        orbit(x, (0, 7.35, -0.25), 1.75, 8, M=Rx(D(12)), kinds=(GL, B3, AC, B2), size=0.08, shard=True)


def arms(x, R):                                   # LEAVES: big trefoil sprig with chevrons
    petiole(x, R, B, to=(1.05, 5.5, 0.15))
    x.tube(B, [(1.05, 5.5, 0.15), (1.55, 5.35, 0.25), (1.9, 5.2, 0.3)], 0.08, 0.06)
    for a in (100, 220, 340): leaflet(x, B, (1.9, 5.2, 0.32), a - 10, 0.75, 0.82, th=0.09, chev=B4)
    puff(x, B3, (1.9, 5.2, 0.42), 0.12, ry=0.05, n=6, M=FACE)
    if R.at(2): puff(x, GL, (1.9, 5.2, 0.47), 0.06, ry=0.03, n=6, M=FACE)
    if R.at(3): motes(x, (2.2, 5.0, 0.3), 0.6, 6, (GL, AC), seed=5, size=0.05, yr=0.5, shard=True)


def pom(x, R, c, r):
    puff(x, B2, c, r * 0.8, n=8)
    for j, (pitch, kk) in enumerate(((-35, B2), (5, B2), (40, B4), (75, B4))):
        n = 9 if j < 3 else 5
        for i in range(n):
            a = 2 * math.pi * i / n + 0.3 * j; p = D(pitch)
            d = Vector((math.cos(a) * math.cos(p), math.sin(p), math.sin(a) * math.cos(p)))
            x.shard(kk, tuple(Vector(c) + d * r * 0.55), tuple(Vector(c) + d * r * 1.12), r * 0.14, n=4, tip=0.5)


def shoulders(x, R):                              # FRUITS: upright clover pom flowers
    to = twig(x, R, B, to=(1.3, 6.2, 0.0))
    x.tube(B, [to, (1.9, 6.3, 0.05), (2.4, 6.15, 0.05)], 0.07, 0.05)
    for (p, r, h) in (((1.3, 6.2, 0.0), 0.32, 0.22), ((2.4, 6.15, 0.05), 0.27, 0.18)):
        x.st(B, p, (p[0], p[1] + h, p[2]), 0.06, 0.06)
        pom(x, R, (p[0], p[1] + h + r * 0.7, p[2]), r)
        if R.at(2): puff(x, GL, (p[0], p[1] + h + r * 0.75, p[2] + r * 0.62), r * 0.18, ry=r * 0.08, n=6, M=FACE)
    trefoil(x, R, (1.9, 6.0, 0.12), 0.2, k=B4, chev=B2)
    if R.at(3): motes(x, (1.85, 5.6, 0.05), 0.55, 6, (GL, AC), seed=8, size=0.045, yr=0.4, shard=True)


def reactor(x, R):                                # FROND: sunburst of clover leaflets + gold lucky ring
    frond_mount(x, R, B)
    c = (0, 5.35, -1.35)
    for i, a in enumerate((90, 50, 130, 70, 110)):
        L = 1.55 if i == 0 else (1.05 if i < 3 else 1.35)
        leaflet(x, B if i % 2 == 0 else B2, (0, 4.85, -1.3 - 0.07 * (i % 3)), a, L, 0.62 if i else 0.9, th=0.08, chev=B4 if i % 2 == 0 else None)
    torus(x, B3, (0, 4.85, -1.15), 0.34, 0.07, M=FACE, n=12, m=4)
    if R.at(2): puff(x, GL, (0, 4.85, -1.12), 0.15, ry=0.05, n=8, M=FACE)
    if R.at(3): orbit(x, (0, 5.75, -1.5), 0.95, 6, M=FACE, kinds=(GL, AC), size=0.06, shard=True)


def wings(x, R):                                  # VINES: clover runners with trefoils + mini 4-leaf clover tip
    s = vine_root(x, R, B)
    for j, pts in enumerate(([s, (1.4, 6.4, -1.1), (2.3, 7.0, -1.35), (3.05, 7.05, -1.5)],
                             [s, (1.3, 5.1, -1.3), (2.2, 4.5, -1.5), (3.0, 4.15, -1.6)])):
        c = crv(pts, 12)
        x.chain(B, [tuple(p) for p in c], 0.08, 0.05, step=0.1)
        trefoil(x, R, tuple(c[5] + Vector((0, 0.22, 0.05))), 0.26, k=B2)
        x.st(B, tuple(c[5]), tuple(c[5] + Vector((0, 0.2, 0.05))), 0.05, 0.05)
        e = c[12]
        for a in (45, 135, 225, 315): leaflet(x, B2, tuple(e), a, 0.4, 0.42, th=0.07)
        puff(x, GL if R.at(2) else B3, (e[0], e[1], e[2] + 0.07), 0.09, ry=0.05, n=6, M=FACE)
    if R.at(3): motes(x, (2.3, 5.6, -1.3), 0.8, 9, (GL, AC), seed=22, size=0.05, yr=1.0, shard=True)


def core(x, R):                                   # SEED: lime clover seed + keycap face + leaflet ring
    seed_base(x, R, DK)
    lathe(x, B, (0, -1.0, 0), [(0.0, 0.0), (0.2, 0.62), (0.7, 0.8), (1.3, 0.74), (1.8, 0.45), (2.05, 0.0)], n=12, lobes=4, dent=0.08)
    keycap(x, R, (0, 0.1, 0.72), 0.34, 'W')
    for a in (45, 135, 225, 315): leaflet(x, B2, (0, 1.15, 0), a, 0.32, 0.34, th=0.07)    # sprout on top
    x.st(B, (0, 0.95, 0), (0, 1.12, 0), 0.06, 0.06)
    if R.at(1):
        for a in (0.9, 2.2): puff(x, GL, (0.7 * math.cos(a + 3.14), -0.3, 0.7 * math.sin(a + 3.14)), 0.08, n=6)
    for i in range(4):                                                       # Ring1 clover leaflets in the XY plane
        a = 90 * i + 45
        leaflet(x, 'Ring1', (0.95 * math.cos(D(a)), 0.95 * math.sin(D(a)), 0), a, 0.45, 0.5, th=0.07, droop=0.0)
    torus(x, 'Ring2', (0, 0, 0), 0.98, 0.05, M=Rx(D(90)), n=18, m=5)
    if R.at(2): motes(x, (0, 0.2, 0), 1.0, 8, (GL, AC), seed=4, size=0.045, yr=0.8, shard=True)
