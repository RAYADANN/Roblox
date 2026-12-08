# PIXEL - Blackhat components (rank 14, T2 + extra glow: near the top), seed Kernel (rank 12, T2).
# Idea: 8-bit voxel flower. Plant first: a daisy-like flower drawn as pixel art and extruded in layers (dark outline
# layer, shaded petals, raised centre with a cute pixel face), square stepped stem, pixel leaves, round voxel berries,
# pixel-leaf fan with floating sparkle pixels, stair-step vine with floating hearts. Everything is axis-aligned voxels
# (merged per row run to keep tris low); glow = neon pixels. Pot = square stepped retro pot with a pixel heart.
import math
from mathutils import Vector
from pbase import *

MAG, PINK, YEL, ORNG, GRN, GRN2, BLUE, CYAN, WHITE, INK = (0.95, 0.22, 0.65), (1.0, 0.58, 0.84), (1.0, 0.88, 0.22), (1.0, 0.56, 0.16), \
    (0.26, 0.84, 0.32), (0.10, 0.50, 0.24), (0.26, 0.42, 0.96), (0.30, 0.86, 0.96), (0.97, 0.97, 1.0), (0.10, 0.08, 0.20)
THEME = {
    'name': 'pixel', 'tierup': (10, 2),
    'colors': {'Body': GRN, 'Body2': GRN2, 'Body3': MAG, 'Body4': YEL, 'Dark': INK, 'Ring1': MAG, 'Ring2': CYAN},
    'slot_colors': {
        'legs': {'Body': BLUE, 'Body2': CYAN, 'Body3': MAG, 'Body4': WHITE},
        'head': {'Body': MAG, 'Body2': PINK, 'Body3': YEL, 'Body4': ORNG},
        'shoulders': {'Body': GRN, 'Body2': MAG, 'Body3': WHITE, 'Body4': PINK},
        'reactor': {'Body': GRN, 'Body2': GRN2, 'Body3': YEL, 'Body4': CYAN},
        'wings': {'Body': GRN, 'Body2': GRN2, 'Body3': MAG, 'Body4': YEL},
        'core': {'Body': MAG, 'Body2': PINK, 'Body3': WHITE, 'Body4': YEL},
    },
}


def vox(f, cells, v, z0, z1, cmap, ox=0.0, oy=0.0):
    # cells = {(i, j): char} (i right, j up); one box per same-char run along each row; cmap char -> kind (None = skip)
    rows = {}
    for (i, j), ch in cells.items(): rows.setdefault(j, {})[i] = ch
    for j, row in rows.items():
        xs = sorted(row); run = None
        for i in xs + [None]:
            ch = row.get(i) if i is not None else None
            if run and (i is None or i != run[1] + 1 or ch != run[2]):
                k = cmap.get(run[2])
                if k: f.b(k, ox + run[0] * v, ox + (run[1] + 1) * v, oy + j * v, oy + (j + 1) * v, z0, z1)
                run = None
            if i is None: break
            if run is None: run = [i, i, ch]
            else: run[1] = i


def grid(rows):
    # top-first strings -> cells (j = 0 at the bottom row)
    out = {}
    for j, r in enumerate(reversed(rows)):
        for i, ch in enumerate(r):
            if ch != '.': out[(i, j)] = ch
    return out


def outline(cells, ch='D'):
    o = {}
    for (i, j) in cells:
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                q = (i + di, j + dj)
                if q not in cells: o[q] = ch
    return o


def vsph(x, k, c, r, v, hi=None):
    # voxel ball: z slices of pixel discs (round stepped silhouette), white highlight pixel
    f = x.sub(None, c); n = int(r / v + 0.5)
    for kz in range(-n, n):
        zc = (kz + 0.5) * v; rr = math.sqrt(max(0.0, r * r - zc * zc))
        cells = {}
        for i in range(-n, n):
            for j in range(-n, n):
                if ((i + 0.5) * v) ** 2 + ((j + 0.5) * v) ** 2 <= rr * rr + 1e-6: cells[(i, j)] = 'k'
        vox(f, cells, v, kz * v, (kz + 1) * v, {'k': k})
    if hi: f.b(hi, -0.5 * v, 0.5 * v, 0.5 * v, 1.5 * v, n * v - 0.5 * v, n * v + 0.03)


HEART = ['.XX.XX.', 'XXXXXXX', 'XXXXXXX', '.XXXXX.', '..XXX..', '...X...']
LEAF = ['....XXX.', '..XXXXXX', '.XXXVXXX', 'XXVVXXX.', 'VVXXXX..', '.XXX....']
STAR = ['.X.', 'XXX', '.X.']


def pix_leaf(x, k, k2, c, v, M=None, rows=LEAF):
    f = x.sub(M, c); cells = grid(rows)
    vox(f, cells, v, -0.07, 0.07, {'X': k, 'V': k2})
    vox(f, outline(cells), v, -0.04, 0.04, {'D': k2})


def heart(x, k, c, v, M=None, hi=B3, out=DK, depth=0.18):
    f = x.sub(M, c); cells = grid(HEART); w = 7 * v; h = 6 * v
    vox(f, cells, v, -depth / 2, depth / 2, {'X': k}, ox=-w / 2, oy=-h / 2)
    vox(f, outline(cells), v, -depth / 2 + 0.03, depth / 2 - 0.03, {'D': out}, ox=-w / 2, oy=-h / 2)
    if hi: f.b(hi, -w / 2 + v, -w / 2 + 2 * v, h / 2 - 2 * v, h / 2 - v, depth / 2, depth / 2 + 0.04)


def legs(x, R):                                   # POT: square stepped retro pot, checker band, pixel hearts
    for (y0, y1, r, k) in ((0.0, 0.3, 0.95, B), (0.3, 0.95, 1.06, B), (0.95, 1.85, 1.16, B), (1.85, 2.55, 1.26, B)):
        x.hb(k, r, y0, y1, -r, r)
    x.hb(B2, 1.4, 2.55, 2.8, -1.4, 1.4)
    x.hb(DK, 1.2, 2.5, SOIL_Y, -1.2, 1.2)
    for i in range(6):                                                                    # checker band
        for j in range(2):
            if (i + j) % 2 == 0:
                z0 = -1.16 + i * 0.39; x.b(B2, 1.16, 1.21, 1.2 + j * 0.25, 1.45 + j * 0.25, z0, z0 + 0.39)
                x.b(B2, 0.0, min(1.16, 0.2 + i * 0.2), 1.2 + j * 0.25, 1.45 + j * 0.25, 1.16, 1.21) if i < 1 else None
    heart(x, B3, (1.2, 2.1, 0.45), 0.09, M=Ry(D(90)), hi=B4, depth=0.1)
    heart(x, B3, (0.55, 0.62, 1.07), 0.08, hi=B4, depth=0.06)
    for (px, pz) in ((0.5, 0.4), (0.8, -0.5)): x.b(B, px - 0.1, px + 0.1, SOIL_Y, SOIL_Y + 0.2, pz - 0.1, pz + 0.1)
    if R.at(1): x.b(GL, 1.26, 1.3, 0.6, 0.7, -1.06, 1.06)
    if R.at(2):
        for z in (-0.9, -0.3, 0.3, 0.9): x.b(GL, 1.4, 1.45, 2.62, 2.73, z - 0.08, z + 0.08)


def torso(x, R):                                  # STEM: square stepped stem with pixel leaves
    stem(x, R, [(0, 2.5, 0), (0, 5.95, 0)], 0.001, 0.001, kinds=(B,), n=4, collar=B2, veins=False)
    for (y0, y1, dx) in ((2.5, 3.3, 0.0), (3.3, 4.1, 0.1), (4.1, 4.9, 0.0), (4.9, 5.9, -0.1)):
        x.b(B, dx - 0.3, dx + 0.3, y0, y1 + 0.001, -0.3, 0.3)
        x.b(B2, dx - 0.3, dx - 0.18, y0 + 0.1, y1 - 0.1, 0.3, 0.33)
    pix_leaf(x, B, B2, (0.3, 3.55, 0.0), 0.07)
    pix_leaf(x, B, B2, (-0.3, 4.4, 0.0), 0.07, M=Ry(D(180)))
    pix_leaf(x, B, B2, (0.28, 5.15, 0.0), 0.07, M=Ry(D(-90)) @ Ry(D(180)))
    if R.at(1):
        for y in (2.9, 3.7, 4.5, 5.3): x.b(GL, 0.31, 0.35, y, y + 0.14, -0.07, 0.07)


def head(x, R):                                   # BLOOM: big pixel daisy, extruded in layers, pixel face
    neck(x, R, 'Body4')
    v = 0.14; sx = 1.32; cells = {}
    for i in range(-13, 14):
        for j in range(-8, 9):
            px = i / sx; py = j
            d = math.hypot(px, py)
            if d <= 2.7: cells[(i, j)] = 'C'; continue
            for k in range(8):
                a = k * math.pi / 4; cx, cy = 4.6 * math.cos(a), 4.6 * math.sin(a)
                e = math.hypot(px - cx, py - cy)
                if e <= 2.25: cells[(i, j)] = 'p' if e <= 1.1 else ('P' if k % 2 == 0 else 'Q'); break
    o = outline(cells)
    f = x.sub(Rx(D(-12)), (0, 7.08, 0.25))
    vox(f, {**cells, **o}, v, -0.18, -0.04, {'C': B4, 'P': B, 'Q': B, 'p': B2, 'D': DK}, ox=-v / 2, oy=-v / 2)
    vox(f, cells, v, -0.04, 0.1, {'C': B3, 'P': B, 'Q': B, 'p': B2}, ox=-v / 2, oy=-v / 2)
    face = {}
    for (i, j), ch in cells.items():
        if ch == 'C' and math.hypot(i / sx, j) <= 2.1: face[(i, j)] = 'C'
    for (i, j) in ((-1, 0), (-1, 1), (1, 0), (1, 1)): face[(i, j)] = 'E'
    for (i, j) in ((-1, -1), (0, -1), (1, -1)): face[(i, j)] = 'M'
    face[(-3, -1)] = 'K'; face[(3, -1)] = 'K'
    vox(f, face, v, 0.1, 0.2, {'C': B3, 'E': DK, 'M': DK, 'K': B2}, ox=-v / 2, oy=-v / 2)
    if R.at(2):
        for k in range(8):                                                                # glow pixel in every petal
            a = k * math.pi / 4; i = round(4.6 * math.cos(a) * sx); j = round(4.6 * math.sin(a))
            f.b(GL, (i - 0.5) * v, (i + 0.5) * v, (j - 0.5) * v, (j + 0.5) * v, 0.1, 0.16)
        for (px, py, s) in ((-1.55, 0.6, 1), (1.6, 0.45, 1), (-1.2, -0.45, 0), (1.25, -0.35, 0), (-0.75, 0.85, 1), (0.8, 0.85, 0)):
            g = f.sub(None, (px, py, 0.05)); vox(g, grid(STAR), 0.07, -0.035, 0.035, {'X': GL if s else B4}, ox=-0.105, oy=-0.105)


def arms(x, R):                                   # LEAVES: two big pixel leaves + a pixel bud
    to = petiole(x, R, B, to=(0.7, 5.6, 0.05))
    pix_leaf(x, B, B2, (0.68, 5.2, 0.1), 0.17)
    pix_leaf(x, B, B2, (0.62, 4.4, 0.35), 0.14, M=Rz(D(-20)))
    x.b(B, 0.62, 0.74, 4.55, 5.55, 0.05, 0.17)
    x.b(B, 0.9, 1.02, 5.9, 6.22, 0.05, 0.17)
    vox(x.sub(None, (0.81, 6.2, 0.11)), grid(['.X.', 'XXX', 'XXX']), 0.12, -0.08, 0.08, {'X': 'Body3' if False else B4})
    if R.at(2):
        for (px, py) in ((1.4, 5.85), (2.2, 6.15), (1.85, 4.7)): x.b(GL, px - 0.07, px + 0.07, py - 0.07, py + 0.07, 0.18, 0.24)
        motes(x, (2.1, 5.6, 0.3), 0.7, 7, (GL, B4), seed=6, size=0.06, yr=0.6)


def shoulders(x, R):                              # FRUITS: round voxel berries with highlight pixels
    to = twig(x, R, B, to=(1.4, 6.3, 0.05))
    x.b(B, 1.4, 2.45, 6.24, 6.36, -0.01, 0.11)
    for (px, L, r) in ((1.5, 0.35, 0.34), (2.35, 0.25, 0.28)):
        x.b(B, px - 0.04, px + 0.04, 6.3 - L, 6.3, 0.01, 0.09)
        vsph(x, B2, (px, 6.3 - L - r, 0.05), r, 0.1, hi=B3)
        x.b(B, px - 0.04, px + 0.16, 6.3 - L - 0.02, 6.3 - L + 0.06, 0.01, 0.09)
    vox(x.sub(None, (1.8, 6.36, 0.05)), grid(['..XX', '.XXX', 'XXX.']), 0.1, -0.05, 0.05, {'X': B})
    if R.at(2): motes(x, (1.9, 5.7, 0.05), 0.65, 7, (GL, B4), seed=8, size=0.06, yr=0.45)


def reactor(x, R):                                # FROND: fan of pixel leaves + floating sparkle pixels
    frond_mount(x, R, B2)
    for i, a in enumerate((64, 78, 92, 106, 116)):
        aa = D(a); s = 0.16 if i in (1, 2, 3) else 0.12
        pix_leaf(x, B if i % 2 == 0 else B2, B2 if i % 2 == 0 else B, (0.0, 5.0, -1.15 - 0.06 * (i % 2)), s, M=Rz(aa - D(18)))
    for (px, py, pz, k) in ((-0.75, 6.6, -1.45, B3), (0.7, 6.5, -1.5, B4), (0.0, 6.7, -1.6, B3), (-0.9, 5.5, -1.5, B4), (0.85, 5.7, -1.5, B3)):
        vox(x.sub(None, (px, py, pz)), grid(STAR), 0.1, -0.05, 0.05, {'X': GL if R.at(2) and k == B3 else k}, ox=-0.15, oy=-0.15)
    if R.at(2): motes(x, (0, 6.0, -1.3), 0.75, 8, (GL, B3), seed=10, size=0.06, yr=0.8)


def wings(x, R):                                  # VINES: stair-step pixel vine with floating hearts + buds
    s = vine_root(x, R, B)
    p = Vector(s); w = 0.16
    for i, (dx, dy) in enumerate(((0.45, 0), (0, 0.35), (0.5, 0), (0, 0.3), (0.45, 0), (0, -0.3), (0.4, 0))):
        q = p + Vector((dx, dy, -0.08))
        x.b(B if i % 2 == 0 else B2, min(p.x, q.x) - w / 2, max(p.x, q.x) + w / 2, min(p.y, q.y) - w / 2, max(p.y, q.y) + w / 2, q.z - w / 2, q.z + w / 2)
        p = q
    p2 = Vector(s)
    for i, (dx, dy) in enumerate(((0.4, 0), (0, -0.4), (0.45, 0), (0, -0.35), (0.5, 0))):
        q = p2 + Vector((dx, dy, -0.1))
        x.b(B2 if i % 2 == 0 else B, min(p2.x, q.x) - w / 2, max(p2.x, q.x) + w / 2, min(p2.y, q.y) - w / 2, max(p2.y, q.y) + w / 2, q.z - w / 2, q.z + w / 2)
        p2 = q
    pix_leaf(x, B, B2, (1.2, 6.15, -1.15), 0.11)
    pix_leaf(x, B, B2, (1.55, 5.0, -1.3), 0.1, M=Rz(D(-30)))
    vox(x.sub(None, tuple(p + Vector((0.05, 0.1, 0)))), grid(['.X.', 'XYX', '.X.']), 0.13, -0.07, 0.07, {'X': B3, 'Y': B4})
    vox(x.sub(None, tuple(p2 + Vector((0.05, 0.1, 0)))), grid(['.X.', 'XYX', '.X.']), 0.11, -0.06, 0.06, {'X': B3, 'Y': B4})
    for (c, v) in (((2.55, 7.35, -1.5), 0.07), ((3.1, 6.55, -1.55), 0.06), ((2.0, 4.2, -1.45), 0.06)):
        heart(x, GL if R.at(2) else B3, c, v, hi=None, out=B3, depth=0.08)
    if R.at(2): motes(x, (2.2, 6.0, -1.25), 0.8, 7, (GL, B4), seed=22, size=0.06, yr=0.9)


def core(x, R):                                   # SEED: chunky pixel heart + pixel square ring
    seed_base(x, R, DK)
    heart(x, B, (0, 0.1, 0), 0.24, hi=B3, out=B2, depth=0.42)
    heart(x, B2, (0, 0.1, 0.25), 0.12, hi=None, out=B, depth=0.08)
    if R.at(2): motes(x, (0, 0.2, 0), 1.05, 8, (GL, B4), seed=4, size=0.05, yr=0.7)
    for i in range(20):
        a = 2 * math.pi * i / 20; r = 1.26
        x.bc('Ring1' if i % 2 else 'Ring2', (r * math.cos(a), r * math.sin(a), 0), 0.085)
