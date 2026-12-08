# xmas_builder.py - builder agent: new Christmas toys + lucky sack case (brick stud style)
# GAME studs, +Y up, +Z face, origin between feet. Shared skeleton (see task brief).
import sys, math, bpy
SRCDIR = 'C:/Projects/Roblox/RollPC/models/themes/src'
if SRCDIR not in sys.path: sys.path.insert(0, SRCDIR)
from tlib import make
from lib6 import realize
from lib2 import ob as obpts
from w3elib import ball, shard, cyl
from mathutils import Vector

def M(p): return (-p[0], p[1], p[2])

def rs(g, k, x0, x1, y0, y1, z0, z1, c=0.15, bev=0.08, sym=False):
    """rounded slab: octagonal prism with bevelled top/bottom (single convex hull)"""
    c = min(c, (x1 - x0) / 2.2, (z1 - z0) / 2.2); bev = min(bev, (y1 - y0) / 2.5)
    pts = []
    for y, i in ((y0, bev), (y0 + bev, 0), (y1 - bev, 0), (y1, bev)):
        a, b, cc, d = x0 + i, x1 - i, z0 + i, z1 - i
        for (x, z) in ((a + c, cc), (b - c, cc), (b, cc + c), (b, d - c), (b - c, d), (a + c, d), (a, d - c), (a, cc + c)):
            pts.append((x, y, z))
    g.hull(k, pts, sym=sym)

def shs(g, k, a, b, r, sym=False, n=6, tip=0.3):
    shard(g, k, a, b, r, n=n, tip=tip)
    if sym: shard(g, k, M(a), M(b), r, n=n, tip=tip)

def balls(g, k, c, r, sym=False):
    ball(g, k, c, r)
    if sym: ball(g, k, M(c), r)

def eye(g, x0, x1, y0, y1, z, hl='FUR', k='COAL'):
    g.b(k, x0, x1, y0, y1, z, z + 0.06, sym=True)
    w = (x1 - x0); h = (y1 - y0)
    g.b(hl, x0 + w * 0.5, x0 + w * 0.82, y1 - h * 0.36, y1 - h * 0.1, z + 0.06, z + 0.09, sym=True)

def star(g, k, cx, cy, z0, z1, R, r, rot=math.pi / 2):
    out = [(cx + R * math.cos(rot + i * 2 * math.pi / 5), cy + R * math.sin(rot + i * 2 * math.pi / 5)) for i in range(5)]
    inn = [(cx + r * math.cos(rot + math.pi / 5 + i * 2 * math.pi / 5), cy + r * math.sin(rot + math.pi / 5 + i * 2 * math.pi / 5)) for i in range(5)]
    g.plate(k, 'XY', inn, z0, z1)
    for i in range(5):
        g.plate(k, 'XY', [inn[i - 1], out[i], inn[i]], z0, z1)

def tri3(g, k, pts, th=0.04, dz=0.0, sym=False):
    q = []
    for p in pts:
        q.append((p[0], p[1], p[2] + dz - th)); q.append((p[0], p[1], p[2] + dz + th))
    g.hull(k, q, sym=sym)

def sparkle(g, k, c, s):
    x, y, z = c
    g.hull(k, [(x, y + s, z), (x, y - s, z), (x + s * 0.35, y, z), (x - s * 0.35, y, z), (x, y, z + 0.05), (x, y, z - 0.05)])
    g.hull(k, [(x + s * 0.8, y, z), (x - s * 0.8, y, z), (x, y + s * 0.3, z), (x, y - s * 0.3, z), (x, y, z + 0.06), (x, y, z - 0.06)])

# =============================================================== PENGUIN (common)
def penguin():
    P = {}
    p, g = make('Penguin_head'); P['head'] = p
    rs(g, 'INK', -0.88, 0.88, 5.08, 6.62, -0.76, 0.72, c=0.3, bev=0.12)
    mask = [(-0.5, 5.2), (0.5, 5.2), (0.72, 5.42), (0.72, 6.12), (0.55, 6.34), (-0.55, 6.34), (-0.72, 6.12), (-0.72, 5.42)]
    g.plate('FUR', 'XY', mask, 0.62, 0.79)
    g.plate('INK', 'XY', [(-0.26, 6.345), (0.26, 6.345), (0.0, 6.02)], 0.79, 0.82)
    eye(g, 0.2, 0.46, 5.74, 6.1, 0.79)
    g.b('PINK', 0.5, 0.67, 5.44, 5.57, 0.79, 0.82, sym=True)
    g.taper('CARROT', (0, 5.64, 0.76), (0, 5.56, 1.32), 0.5, 0.24, 0.14, 0.1, up=(0, 1, 0))
    g.taper('CARROTD', (0, 5.45, 0.76), (0, 5.45, 1.12), 0.36, 0.12, 0.12, 0.06, up=(0, 1, 0))
    # bobble hat
    rs(g, 'FUR', -0.93, 0.93, 6.48, 6.86, -0.82, 0.8, c=0.32, bev=0.06)
    rs(g, 'RED', -0.8, 0.8, 6.84, 7.32, -0.7, 0.68, c=0.28, bev=0.08)
    rs(g, 'ELFG', -0.825, 0.825, 7.0, 7.12, -0.72, 0.70, c=0.29, bev=0.02)
    rs(g, 'RED', -0.56, 0.56, 7.3, 7.6, -0.5, 0.48, c=0.2, bev=0.07)
    ball(g, 'FUR', (0.0, 7.82, 0.0), 0.3)

    p, g = make('Penguin_torso'); P['torso'] = p
    rs(g, 'INK', -1.12, 1.12, 2.3, 4.98, -0.72, 0.64, c=0.36, bev=0.15)
    belly = [(-0.5, 2.42), (0.5, 2.42), (0.84, 2.78), (0.84, 3.98), (0.55, 4.42), (-0.55, 4.42), (-0.84, 3.98), (-0.84, 2.78)]
    g.plate('FUR', 'XY', belly, 0.5, 0.73)
    rs(g, 'RED', -1.16, 1.16, 4.55, 4.98, -0.78, 0.76, c=0.37, bev=0.06)
    g.b('RED', 0.35, 0.72, 3.45, 4.6, 0.72, 0.86)
    for y in (3.62, 3.92):
        g.b('FUR', 0.34, 0.73, y, y + 0.12, 0.715, 0.865)
    for x in (0.39, 0.51, 0.63):
        g.b('FUR', x, x + 0.07, 3.28, 3.45, 0.75, 0.83)
    g.b('FUR', -0.6, -0.42, 4.6, 4.95, 0.75, 0.8)
    g.b('FUR', -0.1, 0.08, 4.6, 4.95, 0.75, 0.8)

    p, g = make('Penguin_arms'); P['arms'] = p
    rs(g, 'INK', 1.08, 1.5, 4.3, 4.96, -0.42, 0.42, c=0.15, bev=0.08, sym=True)
    g.taper('INK', (1.33, 4.5, 0.0), (1.74, 2.62, 0.14), 0.86, 0.34, 0.48, 0.22, up=(1, 0, 0), sym=True)
    g.taper('FUR', (1.5, 3.6, 0.43), (1.75, 2.7, 0.38), 0.12, 0.2, 0.1, 0.16, up=(1, 0, 0), sym=True)

    p, g = make('Penguin_legs'); P['legs'] = p
    rs(g, 'INK', 0.18, 0.98, 0.32, 2.32, -0.52, 0.46, c=0.2, bev=0.08, sym=True)
    g.b('FUR', 0.24, 0.92, 1.0, 2.3, 0.4, 0.52, sym=True)
    rs(g, 'CARROT', 0.12, 1.04, 0.0, 0.36, -0.42, 0.8, c=0.12, bev=0.05, sym=True)
    for (a, b) in ((0.15, 0.41), (0.45, 0.71), (0.75, 1.01)):
        rs(g, 'CARROTD', a, b, 0.0, 0.26, 0.74, 1.1, c=0.08, bev=0.05, sym=True)
    g.taper('INK', (0, 0.9, -0.6), (0, 0.45, -1.0), 0.6, 0.2, 0.3, 0.1, up=(1, 0, 0))
    return P

# =============================================================== POLAR BEAR (common)
def polarbear():
    P = {}
    p, g = make('PolarBear_head'); P['head'] = p
    rs(g, 'FUR', -0.9, 0.9, 5.06, 6.62, -0.7, 0.7, c=0.3, bev=0.14)
    rs(g, 'FUR', -0.74, 0.74, 6.5, 6.84, -0.56, 0.5, c=0.22, bev=0.07)
    rs(g, 'FUR', 0.46, 0.98, 6.42, 7.06, -0.24, 0.16, c=0.15, bev=0.1, sym=True)
    g.b('CREAM', 0.58, 0.86, 6.58, 6.92, 0.1, 0.2, sym=True)
    rs(g, 'CREAM', -0.46, 0.46, 5.18, 5.86, 0.56, 1.12, c=0.16, bev=0.08)
    rs(g, 'COAL', -0.21, 0.21, 5.6, 5.86, 1.06, 1.22, c=0.07, bev=0.04)
    g.b('COAL', -0.03, 0.03, 5.36, 5.62, 1.09, 1.14)
    g.b('COAL', -0.17, 0.17, 5.31, 5.37, 1.09, 1.14)
    eye(g, 0.28, 0.52, 5.94, 6.26, 0.68)
    g.b('COAL', 0.26, 0.54, 6.36, 6.42, 0.66, 0.73, sym=True)
    g.b('PINK', 0.56, 0.76, 5.48, 5.6, 0.64, 0.72, sym=True)

    p, g = make('PolarBear_torso'); P['torso'] = p
    rs(g, 'FUR', -1.15, 1.15, 2.3, 4.98, -0.72, 0.7, c=0.3, bev=0.15)
    belly = [(-0.55, 2.45), (0.55, 2.45), (0.86, 2.8), (0.86, 3.9), (0.6, 4.35), (-0.6, 4.35), (-0.86, 3.9), (-0.86, 2.8)]
    g.plate('SNOW', 'XY', belly, 0.55, 0.76)
    rs(g, 'ELFG', -1.19, 1.19, 4.52, 4.98, -0.78, 0.78, c=0.33, bev=0.06)
    for x in (-0.95, -0.35, 0.25, 0.85):
        g.b('FUR', x, x + 0.14, 4.54, 4.96, 0.77, 0.81)
    g.b('ELFG', -0.76, -0.38, 3.35, 4.56, 0.74, 0.88)
    for y in (3.55, 3.95):
        g.b('FUR', -0.77, -0.37, y, y + 0.13, 0.735, 0.885)
    for x in (-0.72, -0.6, -0.48):
        g.b('ELFG', x, x + 0.07, 3.18, 3.35, 0.77, 0.85)

    p, g = make('PolarBear_arms'); P['arms'] = p
    rs(g, 'FUR', 1.1, 1.84, 2.95, 4.96, -0.5, 0.5, c=0.2, bev=0.12, sym=True)
    rs(g, 'FUR', 1.12, 1.92, 2.42, 3.06, -0.56, 0.6, c=0.2, bev=0.1, sym=True)
    g.b('CREAM', 1.3, 1.74, 2.52, 2.88, 0.55, 0.64, sym=True)
    for x in (1.3, 1.5, 1.7):
        g.b('COAL', x - 0.05, x + 0.05, 2.42, 2.56, 0.58, 0.7, sym=True)

    p, g = make('PolarBear_legs'); P['legs'] = p
    rs(g, 'FUR', 0.14, 1.0, 0.4, 2.32, -0.55, 0.52, c=0.2, bev=0.1, sym=True)
    rs(g, 'FUR', 0.12, 1.04, 0.0, 0.52, -0.56, 0.86, c=0.18, bev=0.08, sym=True)
    g.b('CREAM', 0.3, 0.86, 0.14, 0.4, 0.8, 0.9, sym=True)
    for x in (0.34, 0.57, 0.8):
        g.b('COAL', x - 0.05, x + 0.05, 0.0, 0.12, 0.84, 0.98, sym=True)
    ball(g, 'FUR', (0, 1.85, -0.66), 0.26)
    return P

# =============================================================== TOY SOLDIER DRUMMER (mid)
def drummer():
    P = {}
    p, g = make('Drummer_head'); P['head'] = p
    rs(g, 'SKIN', -0.8, 0.8, 5.06, 6.2, -0.66, 0.68, c=0.26, bev=0.1)
    g.b('BROWNH', 0.7, 0.84, 5.6, 6.12, -0.6, 0.2, sym=True)
    rs(g, 'BROWNH', -0.82, 0.82, 5.45, 6.12, -0.72, -0.4, c=0.2, bev=0.05)
    eye(g, 0.2, 0.46, 5.7, 6.02, 0.66)
    g.b('PINK', 0.46, 0.7, 5.36, 5.56, 0.62, 0.72, sym=True)
    g.b('SKINP', -0.09, 0.09, 5.46, 5.68, 0.68, 0.8)
    g.b('BROWNH', 0.02, 0.3, 5.32, 5.44, 0.68, 0.79, sym=True)
    g.b('BROWNH', 0.26, 0.44, 5.36, 5.52, 0.67, 0.775, sym=True)
    g.b('COAL', -0.12, 0.12, 5.2, 5.26, 0.68, 0.71)
    g.st('GOLD', (0.83, 6.0, 0.12), (0.52, 5.12, 0.64), 0.1, 0.06, up=(1, 0, 0), sym=True)
    # bearskin hat
    rs(g, 'COAL', -0.86, 0.86, 6.05, 7.45, -0.74, 0.74, c=0.32, bev=0.12)
    rs(g, 'COAL', -0.74, 0.74, 7.3, 7.85, -0.62, 0.62, c=0.28, bev=0.12)
    rs(g, 'COAL', -0.5, 0.5, 7.75, 8.08, -0.42, 0.42, c=0.18, bev=0.08)
    for (x, y, z) in ((0.55, 7.6, 0.5), (-0.45, 7.2, 0.62), (0.7, 6.9, -0.4), (-0.62, 7.7, -0.3), (0.2, 7.95, 0.3), (-0.75, 6.6, 0.3)):
        g.b('IRON', x - 0.12, x + 0.12, y - 0.12, y + 0.12, z - 0.12, z + 0.12)
    rs(g, 'GOLD', -0.9, 0.9, 6.02, 6.2, -0.78, 0.78, c=0.33, bev=0.03)
    rs(g, 'COAL', -0.62, 0.62, 6.0, 6.1, 0.55, 1.02, c=0.2, bev=0.02)
    star(g, 'GOLD', 0, 6.85, 0.7, 0.82, 0.38, 0.17)
    g.b('RUBY', -0.08, 0.08, 6.78, 6.94, 0.82, 0.87)
    g.chain('GOLD', [(0.86, 6.35, 0.45), (0.89, 6.75, 0.0), (0.86, 7.15, -0.45)], 0.06, 0.06, sym=True)
    rs(g, 'GOLD', 0.74, 1.0, 6.5, 6.82, -0.08, 0.22, c=0.08, bev=0.04)
    g.chain('RED', [(0.9, 6.82, 0.08), (0.95, 7.5, 0.04), (0.86, 7.95, -0.06)], 0.19, 0.11, kinds=('RED', 'RED', 'FUR'))

    p, g = make('Drummer_torso'); P['torso'] = p
    rs(g, 'RED', -1.15, 1.15, 2.3, 5.0, -0.72, 0.72, c=0.28, bev=0.12)
    rs(g, 'GOLD', -0.62, 0.62, 4.72, 5.02, -0.5, 0.78, c=0.15, bev=0.04)
    g.b('FUR', -0.22, 0.22, 2.6, 4.7, 0.68, 0.76)
    for y in (3.25, 3.6, 3.95, 4.3):
        g.b('GOLD', 0.24, 0.82, y - 0.05, y + 0.05, 0.69, 0.78, sym=True)
        g.b('GOLD', 0.8, 0.93, y - 0.09, y + 0.09, 0.69, 0.82, sym=True)
        g.b('GOLD', -0.07, 0.07, y - 0.07, y + 0.07, 0.76, 0.82)
    rs(g, 'FUR', -1.18, 1.18, 2.3, 2.62, -0.76, 0.76, c=0.3, bev=0.03)
    g.b('GOLD', -0.2, 0.2, 2.33, 2.6, 0.75, 0.83)
    g.st('FUR', (-0.98, 4.85, 0.84), (0.9, 2.55, 0.84), 0.26, 0.07)
    g.b('RED', 0.08, 1.05, 1.62, 2.36, -0.74, -0.56, sym=True)
    for y in (1.9, 2.15):
        g.b('GOLD', 0.4, 0.55, y - 0.07, y + 0.07, -0.79, -0.73, sym=True)
    # side drum
    D = (0.22, 2.2, 1.3)
    cyl(g, 'BLUE', D, 0.76, 0.72, axis='y', n=12)
    cyl(g, 'RED', (D[0], 2.63, D[2]), 0.83, 0.16, axis='y', n=12)
    cyl(g, 'RED', (D[0], 1.77, D[2]), 0.83, 0.16, axis='y', n=12)
    cyl(g, 'FUR', (D[0], 2.72, D[2]), 0.72, 0.04, axis='y', n=12)
    for i in range(12):
        a0 = math.pi / 12 + 2 * math.pi * i / 12
        a1 = a0 + math.pi / 12 * (1 if i % 2 == 0 else -1)
        pa = (D[0] + 0.8 * math.cos(a0), 2.52, D[2] + 0.8 * math.sin(a0))
        pb = (D[0] + 0.8 * math.cos(a1), 1.88, D[2] + 0.8 * math.sin(a1))
        g.st('GOLD', pa, pb, 0.08, 0.05, up=(math.cos(a0), 0, math.sin(a0)))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3
        c = (D[0] + 0.84 * math.cos(a), 2.63, D[2] + 0.84 * math.sin(a))
        g.b('GOLD', c[0] - 0.07, c[0] + 0.07, c[1] - 0.1, c[1] + 0.1, c[2] - 0.07, c[2] + 0.07)

    p, g = make('Drummer_arms'); P['arms'] = p
    rs(g, 'RED', 1.12, 1.82, 3.05, 4.9, -0.45, 0.45, c=0.16, bev=0.1, sym=True)
    rs(g, 'GOLD', 1.05, 1.92, 4.72, 5.06, -0.5, 0.5, c=0.18, bev=0.06, sym=True)
    for z in (-0.36, -0.18, 0.0, 0.18, 0.36):
        g.b('GOLD', 1.82, 1.94, 4.36, 4.74, z - 0.06, z + 0.06, sym=True)
    for x in (1.22, 1.44, 1.66):
        g.b('GOLD', x - 0.06, x + 0.06, 4.36, 4.74, 0.4, 0.52, sym=True)
        g.b('GOLD', x - 0.06, x + 0.06, 4.36, 4.74, -0.52, -0.4, sym=True)
    rs(g, 'GOLD', 1.1, 1.84, 3.0, 3.24, -0.47, 0.47, c=0.16, bev=0.03, sym=True)
    g.st('GOLD', (1.84, 4.25, 0.3), (1.84, 3.95, 0.0), 0.08, 0.05, up=(1, 0, 0), sym=True)
    g.st('GOLD', (1.84, 3.95, 0.0), (1.84, 4.25, -0.3), 0.08, 0.05, up=(1, 0, 0), sym=True)
    rs(g, 'FUR', 1.16, 1.8, 2.45, 3.02, -0.38, 0.42, c=0.14, bev=0.08, sym=True)
    g.st('WOOD', (1.48, 2.6, 0.2), (1.02, 3.5, 1.5), 0.1, 0.1, sym=True)
    g.b('FUR', 0.93, 1.11, 3.41, 3.59, 1.41, 1.59, sym=True)

    p, g = make('Drummer_legs'); P['legs'] = p
    rs(g, 'NAVY', 0.14, 1.0, 0.85, 2.32, -0.5, 0.5, c=0.14, bev=0.06, sym=True)
    g.b('RED', 0.98, 1.04, 0.95, 2.28, -0.09, 0.09, sym=True)
    rs(g, 'COAL', 0.12, 1.02, 0.0, 1.0, -0.52, 0.56, c=0.16, bev=0.06, sym=True)
    rs(g, 'COAL', 0.1, 1.04, 0.82, 1.02, -0.55, 0.59, c=0.17, bev=0.03, sym=True)
    rs(g, 'COAL', 0.16, 0.98, 0.0, 0.36, 0.5, 0.82, c=0.14, bev=0.08, sym=True)
    g.b('GOLD', 0.45, 0.67, 0.42, 0.6, 0.54, 0.6, sym=True)
    return P

# =============================================================== FROST DRAGON KNIGHT (top wow)
def dragonknight():
    P = {}
    p, g = make('FrostDragon_head'); P['head'] = p
    rs(g, 'IRON', -0.8, 0.8, 5.06, 6.3, -0.7, 0.62, c=0.26, bev=0.08)
    g.b('COAL', -0.6, 0.6, 5.26, 5.8, 0.56, 0.7)
    g.b('ICED', -0.5, 0.5, 5.3, 5.36, 0.7, 0.72)
    rs(g, 'PEARL', -0.92, 0.92, 5.78, 6.8, -0.8, 0.78, c=0.3, bev=0.12)
    rs(g, 'PEARL', -0.6, 0.6, 6.6, 7.05, -0.86, 0.4, c=0.2, bev=0.1)
    # eye sockets + glowing eyes (main face)
    g.plate('COAL', 'XY', [(0.1, 6.06), (0.66, 6.12), (0.7, 6.5), (0.12, 6.4)], 0.76, 0.84, sym=True)
    g.plate('ICEGLOW', 'XY', [(0.16, 6.14), (0.6, 6.2), (0.62, 6.42), (0.18, 6.34)], 0.84, 0.88, sym=True)
    g.b('FUR', 0.44, 0.54, 6.3, 6.38, 0.88, 0.9, sym=True)
    # brow ridges
    g.hull('PEARL', [(0.04, 6.4, 0.76), (0.8, 6.5, 0.76), (0.04, 6.66, 0.76), (0.8, 6.72, 0.76),
                     (0.08, 6.42, 1.02), (0.72, 6.52, 0.96), (0.08, 6.6, 1.02), (0.72, 6.66, 0.96)], sym=True)
    # snout below the eyes
    g.hull('PEARL', [(x, y, 0.76) for x in (-0.44, 0.44) for y in (5.76, 6.04)] +
                    [(x, y, 1.36) for x in (-0.3, 0.3) for y in (5.78, 5.98)])
    g.b('ICEGLOW', 0.1, 0.2, 5.86, 5.93, 1.3, 1.4, sym=True)
    shs(g, 'ICEF', (0, 6.0, 1.0), (0, 6.22, 1.12), 0.07)
    g.spike('PEARL', (0.24, 5.8, 1.26), (0.26, 5.46, 1.3), 0.12, sym=True)
    g.spike('PEARL', (0.48, 5.8, 0.84), (0.5, 5.36, 0.88), 0.14, sym=True)
    g.hull('PEARL', [(x, y, 0.6) for x in (-0.72, 0.72) for y in (5.06, 5.28)] +
                    [(x, y, 1.1) for x in (-0.44, 0.44) for y in (5.06, 5.22)])
    g.spike('PEARL', (0.4, 5.2, 1.0), (0.43, 5.56, 1.04), 0.12, sym=True)
    g.spike('PEARL', (0.13, 5.2, 1.04), (0.14, 5.46, 1.07), 0.1, sym=True)
    g.b('SILVER', 0.8, 0.98, 5.36, 5.92, -0.2, 0.3, sym=True)
    g.b('ICEGLOW', 0.915, 0.95, 6.0, 6.08, -0.55, 0.42, sym=True)
    g.plate('ICEGLOW', 'XY', [(0, 6.62), (0.09, 6.72), (0, 6.82), (-0.09, 6.72)], 1.0, 1.04)
    g.chain('PEARL', [(0.8, 6.55, -0.1), (1.25, 6.85, -0.3), (1.58, 7.28, -0.55), (1.7, 7.75, -0.85), (1.6, 8.05, -1.1)],
            0.27, 0.07, kinds=('PEARL', 'PEARL', 'PEARL', 'ICE'), sym=True)
    g.chain('SILVER', [(0.78, 6.25, -0.5), (1.15, 6.2, -0.95), (1.4, 6.4, -1.4), (1.5, 6.7, -1.75)],
            0.16, 0.05, kinds=('SILVER', 'ICE'), sym=True)
    shs(g, 'ICEF', (0, 6.95, 0.2), (0, 7.65, 0.38), 0.16)
    shs(g, 'ICE', (0, 7.0, -0.2), (0, 7.9, -0.32), 0.19)
    shs(g, 'ICEF', (0, 6.95, -0.62), (0, 7.55, -0.95), 0.14)
    shs(g, 'ICEGLOW', (0.0, 6.98, 0.0), (0.0, 7.45, 0.02), 0.07)

    p, g = make('FrostDragon_torso'); P['torso'] = p
    rs(g, 'IRON', -1.15, 1.15, 2.3, 5.0, -0.72, 0.72, c=0.28, bev=0.1)
    g.plate('CAPE', 'XY', [(-1.05, 4.92), (1.05, 4.92), (0.7, 3.3), (-0.7, 3.3)], 0.66, 0.88)
    g.st('SILVER', (1.06, 4.9, 0.89), (0.71, 3.3, 0.89), 0.1, 0.07, sym=True)
    g.ring_xy('SILVER', 0, 4.12, 0.3, 0.42, 0.86, 0.98, n=8)
    g.plate('ICEGLOW', 'XY', [(0, 3.86), (0.22, 4.12), (0, 4.38), (-0.22, 4.12)], 0.86, 0.97)
    g.st('ICEGLOW', (0.4, 4.32, 0.9), (0.95, 4.84, 0.9), 0.07, 0.05, sym=True)
    g.st('ICEGLOW', (0.27, 3.86, 0.9), (0.55, 3.42, 0.9), 0.07, 0.05, sym=True)
    for i, y in enumerate((2.65, 2.95, 3.25)):
        rs(g, 'CAPE' if i % 2 else 'IRON', -0.85 + i * 0.04, 0.85 - i * 0.04, y - 0.14, y + 0.14, 0.6, 0.84, c=0.1, bev=0.04)
    rs(g, 'SILVER', -1.18, 1.18, 2.3, 2.5, -0.76, 0.76, c=0.3, bev=0.03)
    g.b('PEARL', -0.22, 0.22, 2.27, 2.57, 0.75, 0.86)
    g.b('ICEGLOW', 0.06, 0.15, 2.43, 2.5, 0.86, 0.885, sym=True)
    rs(g, 'SILVER', -0.75, 0.75, 4.8, 5.06, -0.55, 0.68, c=0.2, bev=0.04)
    for y in (4.55, 3.95, 3.35, 2.75):
        shs(g, 'ICEF', (0, y, -0.66), (0, y + 0.38, -1.26), 0.14)
    # wings (mirrored)
    root, E, T = (0.45, 4.35, -0.8), (2.0, 6.3, -1.25), (3.3, 7.62, -1.55)
    F1, F2, F3, R2 = (3.52, 4.6, -1.5), (3.0, 3.25, -1.45), (2.0, 2.65, -1.35), (0.55, 3.4, -0.82)
    g.st('SILVER', root, E, 0.27, 0.22, sym=True)
    g.taper('SILVER', E, T, 0.22, 0.2, 0.08, 0.08, sym=True)
    for Fi in (F1, F2, F3):
        g.taper('IRON', E, Fi, 0.14, 0.13, 0.05, 0.05, sym=True)
        shs(g, 'ICE', Fi, (Fi[0] + (Fi[0] - E[0]) * 0.12, Fi[1] + (Fi[1] - E[1]) * 0.12, Fi[2]), 0.06, sym=True)
    tri3(g, 'CAPE', [E, T, F1], dz=-0.07, sym=True)
    tri3(g, 'ICED', [E, F1, F2], dz=-0.09, sym=True)
    tri3(g, 'CAPE', [E, F2, F3], dz=-0.07, sym=True)
    g.hull('ICED', [(p_[0], p_[1], p_[2] - 0.09 + d) for p_ in (root, E, F3, R2) for d in (-0.04, 0.04)], sym=True)
    g.taper('ICEGLOW', (E[0], E[1] + 0.12, E[2] + 0.06), (T[0], T[1] + 0.06, T[2] + 0.06), 0.06, 0.06, 0.03, 0.03, sym=True)
    for Fi in (F1, F2):
        g.taper('ICEGLOW', (E[0] + 0.05, E[1] - 0.1, E[2] + 0.05), (Fi[0] - 0.12, Fi[1] + 0.2, Fi[2] + 0.05), 0.05, 0.05, 0.03, 0.03, sym=True)
    shs(g, 'ICEF', E, (E[0] + 0.25, E[1] + 0.65, E[2] - 0.05), 0.13, sym=True)
    shs(g, 'ICE', T, (T[0] + 0.25, T[1] + 0.25, T[2]), 0.07, sym=True)
    ball(g, 'SILVER', E, 0.2); ball(g, 'SILVER', M(E), 0.2)

    p, g = make('FrostDragon_arms'); P['arms'] = p
    rs(g, 'IRON', 1.12, 1.78, 3.1, 4.6, -0.42, 0.42, c=0.14, bev=0.06, sym=True)
    rs(g, 'SILVER', 1.1, 1.8, 3.24, 3.48, -0.46, 0.46, c=0.15, bev=0.04, sym=True)
    rs(g, 'CAPE', 1.08, 1.86, 2.45, 3.25, -0.5, 0.5, c=0.16, bev=0.06, sym=True)
    g.b('ICEGLOW', 1.15, 1.8, 3.1, 3.16, 0.49, 0.53, sym=True)
    g.b('ICEGLOW', 1.855, 1.885, 2.6, 3.1, -0.06, 0.06, sym=True)
    shs(g, 'ICE', (1.82, 2.95, 0.0), (2.3, 3.45, 0.0), 0.1, sym=True)
    shs(g, 'ICE', (1.82, 2.75, 0.25), (2.2, 3.1, 0.45), 0.08, sym=True)
    for x in (1.25, 1.47, 1.69):
        g.spike('ICE', (x, 2.52, 0.42), (x, 2.26, 0.78), 0.1, sym=True)
    rs(g, 'CAPE', 1.0, 2.2, 4.45, 5.3, -0.66, 0.66, c=0.25, bev=0.15, sym=True)
    rs(g, 'IRON', 1.25, 2.3, 4.05, 4.6, -0.6, 0.6, c=0.22, bev=0.08, sym=True)
    rs(g, 'SILVER', 1.2, 2.33, 4.01, 4.13, -0.63, 0.63, c=0.22, bev=0.02, sym=True)
    g.b('ICEGLOW', 1.2, 2.08, 4.75, 4.83, 0.62, 0.68, sym=True)
    shs(g, 'ICEF', (1.55, 5.2, 0.0), (1.85, 6.75, -0.05), 0.22, sym=True)
    shs(g, 'ICE', (1.9, 5.15, 0.3), (2.55, 6.15, 0.45), 0.15, sym=True)
    shs(g, 'ICE', (1.9, 5.15, -0.3), (2.5, 6.05, -0.55), 0.15, sym=True)
    shs(g, 'ICEGLOW', (1.3, 5.2, 0.22), (1.45, 6.0, 0.36), 0.1, sym=True)
    shs(g, 'ICEF', (2.1, 5.0, 0.0), (2.85, 5.55, 0.0), 0.13, sym=True)
    # frost sword (+X hand only)
    g.b('IRON', 1.41, 1.53, 2.5, 3.25, 0.52, 0.66)
    ball(g, 'ICEGLOW', (1.47, 3.38, 0.59), 0.13)
    g.hull('SILVER', [(x, y, z) for x in (1.05, 1.89) for y in (2.3, 2.46) for z in (0.5, 0.68)] +
                     [(x, 2.38, 0.59) for x in (0.92, 2.02)])
    shs(g, 'ICE', (1.0, 2.4, 0.59), (0.8, 2.75, 0.59), 0.07)
    shs(g, 'ICE', (1.94, 2.4, 0.59), (2.14, 2.75, 0.59), 0.07)
    g.hull('ICEF', [(x, 2.3, z) for x in (1.26, 1.68) for z in (0.53, 0.65)] + [(x, 0.75, z) for x in (1.29, 1.65) for z in (0.54, 0.64)])
    g.hull('ICEF', [(x, 0.75, z) for x in (1.29, 1.65) for z in (0.54, 0.64)] + [(1.47, 0.1, 0.59)])
    g.b('ICEGLOW', 1.44, 1.5, 0.6, 2.25, 0.64, 0.675)

    p, g = make('FrostDragon_legs'); P['legs'] = p
    rs(g, 'IRON', 0.14, 1.0, 1.2, 2.32, -0.5, 0.5, c=0.14, bev=0.06, sym=True)
    rs(g, 'CAPE', 0.12, 1.02, 0.35, 1.3, -0.54, 0.56, c=0.16, bev=0.06, sym=True)
    rs(g, 'SILVER', 0.22, 0.92, 1.1, 1.55, 0.45, 0.72, c=0.12, bev=0.08, sym=True)
    shs(g, 'ICE', (0.57, 1.35, 0.68), (0.57, 1.78, 1.12), 0.1, sym=True)
    g.b('ICEGLOW', 0.52, 0.62, 0.45, 1.05, 0.555, 0.59, sym=True)
    rs(g, 'SILVER', 0.1, 1.04, 0.0, 0.42, -0.6, 0.7, c=0.14, bev=0.06, sym=True)
    for x in (0.28, 0.57, 0.86):
        g.spike('ICE', (x, 0.15, 0.62), (x, 0.04, 1.08), 0.15, sym=True)
    g.spike('ICE', (0.57, 0.22, -0.58), (0.57, 0.1, -0.95), 0.14, sym=True)
    rs(g, 'IRON', 0.12, 0.98, 1.55, 2.3, 0.5, 0.66, c=0.1, bev=0.04, sym=True)
    g.b('SILVER', 0.14, 0.96, 1.5, 1.6, 0.52, 0.68, sym=True)
    g.b('ICEGLOW', 0.5, 0.58, 1.7, 2.2, 0.655, 0.69, sym=True)
    rs(g, 'CAPE', 0.98, 1.14, 1.4, 2.3, -0.4, 0.4, c=0.05, bev=0.04, sym=True)
    tail = [(0, 1.9, -0.52), (0, 1.3, -1.2), (0.25, 0.62, -1.7), (0.8, 0.3, -2.1), (1.45, 0.25, -2.25)]
    g.chain('IRON', tail, 0.32, 0.08, kinds=('IRON', 'IRON', 'CAPE'))
    for (a, b) in ((tail[0], tail[1]), (tail[1], tail[2]), (tail[2], tail[3])):
        m = Vector(a).lerp(Vector(b), 0.5)
        shs(g, 'ICEF', tuple(m), (m.x, m.y + 0.42, m.z - 0.12), 0.09)
    shs(g, 'ICE', tail[-1], (1.95, 0.3, -2.3), 0.12)
    return P

# =============================================================== CASE: Santa's Lucky Sack (mid)
def lucky_sack():
    p, g = make('C2_LuckySack_case')
    rs(g, 'RED', -0.9, 0.9, 0.0, 0.25, -0.75, 0.75, c=0.3, bev=0.08)
    ball(g, 'RED', (0.0, 1.45, 0.0), (1.62, 1.45, 1.32))
    ball(g, 'RED', (0.72, 1.95, 0.55), (0.78, 0.8, 0.72))
    ball(g, 'RED', (-0.75, 1.85, -0.45), (0.82, 0.85, 0.78))
    ball(g, 'RED', (-0.55, 1.05, 0.75), (0.9, 0.85, 0.7))
    ball(g, 'RED', (0.8, 0.95, -0.6), (0.85, 0.8, 0.75))
    ball(g, 'RED', (0.0, 2.55, 0.0), (0.95, 0.6, 0.85))
    for (x, z) in ((0.62, 0.7), (-0.75, 0.55), (0.95, -0.5), (-0.5, -0.9), (-0.15, 0.95)):
        g.taper('DRED', (x * 0.45, 2.95, z * 0.45), (x * 1.15, 1.9, z * 1.12), 0.12, 0.1, 0.08, 0.06, up=(0, 1, 0))
    rs(g, 'DRED', -0.6, 0.6, 2.85, 3.25, -0.52, 0.52, c=0.2, bev=0.05)
    cyl(g, 'RED', (0, 3.38, 0), 0.5, 0.42, axis='y', n=8, r2=0.95)
    for i in range(8):
        an = 2 * math.pi * i / 8
        g.taper('RED', (0.55 * math.cos(an), 3.2, 0.5 * math.sin(an)), (1.08 * math.cos(an), 4.0, 0.98 * math.sin(an)), 0.46, 0.14, 0.34, 0.1, up=(0, 1, 0))
    rs(g, 'FUR', -0.98, 0.98, 3.4, 3.66, -0.86, 0.86, c=0.32, bev=0.06)
    rs(g, 'DRED', -0.78, 0.78, 3.62, 3.72, -0.66, 0.66, c=0.25, bev=0.02)
    rs(g, 'GOLD', -0.66, 0.66, 2.98, 3.12, -0.58, 0.58, c=0.22, bev=0.03)
    rs(g, 'GOLD', -0.17, 0.17, 2.88, 3.22, 0.5, 0.74, c=0.06, bev=0.04)
    for sx in (-1, 1):
        g.chain('GOLD', [(sx * 0.1, 2.95, 0.72), (sx * 0.3, 2.55, 0.95), (sx * 0.38, 2.1, 1.1)], 0.06, 0.06)
        ball(g, 'GOLD', (sx * 0.38, 1.98, 1.12), 0.13)
    # patch with star
    rs(g, 'FUR', -0.72, 0.72, 0.62, 1.9, 1.0, 1.42, c=0.12, bev=0.04)
    for i in range(6):
        x = -0.6 + i * 0.24
        g.b('DRED', x - 0.05, x + 0.05, 1.8, 1.84, 1.42, 1.45)
        g.b('DRED', x - 0.05, x + 0.05, 0.68, 0.72, 1.42, 1.45)
    for i in range(5):
        y = 0.8 + i * 0.24
        g.b('DRED', 0.62, 0.66, y - 0.05, y + 0.05, 1.42, 1.45, sym=True)
    star(g, 'GOLD', 0, 1.24, 1.42, 1.52, 0.5, 0.22)
    star(g, 'GOLDGLOW', 0, 1.24, 1.52, 1.56, 0.26, 0.11)
    # side patch (character)
    rs(g, 'ELFG', 1.3, 1.64, 0.85, 1.45, -0.55, 0.05, c=0.06, bev=0.04)
    g.b('FUR', 1.64, 1.67, 1.0, 1.3, -0.45, -0.05)
    for y in (0.78, 1.0, 1.22):
        g.b('FUR', 1.66, 1.69, y - 0.03, y + 0.03, -0.42, 0.02) if False else None
    # gifts poking out
    g.ob('GREEN', (-0.38, 4.18, 0.08), (0.38, 0.38, 0.38), rot=(0.15, 0.3, 0.22))
    g.ob('GOLD', (-0.38, 4.18, 0.08), (0.4, 0.39, 0.1), rot=(0.15, 0.3, 0.22))
    g.ob('GOLD', (-0.38, 4.18, 0.08), (0.1, 0.395, 0.405), rot=(0.15, 0.3, 0.22))
    g.ob('BLUE', (0.48, 4.02, -0.22), (0.32, 0.46, 0.32), rot=(-0.12, -0.4, -0.2))
    g.ob('FUR', (0.48, 4.02, -0.22), (0.335, 0.47, 0.08), rot=(-0.12, -0.4, -0.2))
    g.chain('RED', [(0.12, 3.7, 0.45), (0.18, 4.6, 0.5), (0.3, 4.92, 0.5), (0.56, 4.95, 0.5), (0.68, 4.72, 0.5)], 0.1, 0.1, kinds=('RED', 'FUR'))
    star(g, 'GOLD', -0.5, 5.02, 0.02, 0.16, 0.34, 0.15)
    g.b('GOLD', -0.47, -0.39, 4.5, 4.75, 0.05, 0.13)
    for c, s in (((1.95, 3.3, 0.6), 0.22), ((-1.9, 2.3, 0.8), 0.18), ((1.5, 4.55, 0.1), 0.15), ((-1.3, 4.3, 0.4), 0.2), ((2.05, 1.2, 0.8), 0.14)):
        sparkle(g, 'GOLDGLOW', c, s)
    return {'case': p}

TOYS = {'Penguin': penguin, 'PolarBear': polarbear, 'Drummer': drummer, 'FrostDragon': dragonknight, 'C2_LuckySack': lucky_sack}

NEWMATS = {'INK': (0.022, 0.028, 0.058)}

def ensure_mats():
    for k, col in NEWMATS.items():
        if 'x_' + k not in bpy.data.materials:
            m = bpy.data.materials['x_RED'].copy(); m.name = 'x_' + k
            m.node_tree.nodes['Mix'].inputs[6].default_value = (col[0], col[1], col[2], 1)

def build(name, x=0.0, y=0.0, slots=None, tag=None):
    ensure_mats()
    tag = tag or name
    for o in list(bpy.data.objects):
        if o.get('newset') == tag:
            bpy.data.objects.remove(o, do_unlink=True)
    parts = TOYS[name]()
    out = []
    for slot, p in parts.items():
        if slots and slot not in slots: continue
        for o in realize(p):
            o['part'] = name; o['slot'] = slot; o['newset'] = tag
            o.data.materials.append(bpy.data.materials['x_' + o['kind']])
            o.location = (x, y, 0)
            out.append(o)
    return out
