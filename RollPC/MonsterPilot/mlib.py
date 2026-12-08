
# mlib.py - Make a Monster pilot: shared helpers, the 5 JAR centre items, materials, build/realize.
# Monsters are theme modules in mthemes/ on top of the ROBOT chassis base.py (same joints as robots -> mix with anything).
import sys, os, math, importlib, bpy
SRCDIR = 'C:/Projects/Roblox/RollPC/models/themes/src'
HERE = 'C:/Projects/Roblox/RollPC/MonsterPilot'
for d in (SRCDIR, HERE, HERE + '/mthemes'):
    if d not in sys.path: sys.path.insert(0, d)
from tlib import make, xform, Rar
from lib6 import realize
from w3elib import ball, shard, cyl, ringc
from mathutils import Vector, Euler

def M(p): return (-p[0], p[1], p[2])

def upv(a, b):
    d = (Vector(b) - Vector(a)).normalized()
    ax = Vector((0, 0, 1)) if abs(d.z) < 0.8 else Vector((1, 0, 0))
    return tuple(d.cross(ax).cross(d).normalized())

def tp(g, k, a, b, w0, w1, t0=None, t1=None, sym=False):
    t0 = w0 if t0 is None else t0; t1 = w1 if t1 is None else t1
    g.taper(k, a, b, w0, t0, w1, t1, up=upv(a, b), sym=sym)

def spk(g, k, a, b, w, sym=False):
    g.taper(k, a, b, w, w, w * 0.12, w * 0.12, up=upv(a, b), sym=sym)

def crv(pts, n):
    P = [Vector(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []; segs = len(P) - 3
    for i in range(n + 1):
        t = i / n * segs; j = min(int(t), segs - 1); u = t - j
        p0, p1, p2, p3 = P[j], P[j + 1], P[j + 2], P[j + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    return out

def btent(g, k, pts, r0, r1, suck=None, sdir=(0, -1, 0), every=2, ring=None, ringevery=4, sym=False):
    # blocky brick tentacle / horn / tail (axis-aligned cubes along a smooth path, radius r0 -> r1)
    L = sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:]))
    n = max(4, int(L / max(0.07, min(r0, r1) * 1.4)))
    c = crv(pts, n); sv = Vector(sdir).normalized()
    for i, q in enumerate(c):
        r = r0 + (r1 - r0) * i / n
        kk = ring if (ring and i % ringevery == ringevery - 1) else k
        rr = r * 1.12 if kk == ring else r
        g.b(kk, q.x - rr, q.x + rr, q.y - rr, q.y + rr, q.z - rr, q.z + rr, sym=sym)
        if suck and i % every == 0 and r > 0.05:
            s = r * 0.55; p = q + sv * (r + 0.01)
            h = Vector((s if abs(sv.x) < 0.7 else 0.03, s if abs(sv.y) < 0.7 else 0.03, s if abs(sv.z) < 0.7 else 0.03))
            g.b(suck, p.x - h.x, p.x + h.x, p.y - h.y, p.y + h.y, p.z - h.z, p.z + h.z, flat=True, sym=sym)

def drip(g, k, x, y, z, L, w, d=None, sym=False):
    # stepped goo drip hanging down from (x, y, z) - front-facing column
    d = w if d is None else d
    for i in range(3):
        f = 1 - 0.28 * i
        y1 = y - L * i / 3 + 0.02; y0 = y - L * (i + 1) / 3
        g.b(k, x - w * f / 2, x + w * f / 2, y0, y1, z - d * f / 2, z + d * f / 2, sym=sym)

def tuft(g, k, a, dv, L, w, n=3, sym=False):
    # stepped fur / straw tuft: n shrinking cubes from a along dv
    a = Vector(a); dv = Vector(dv).normalized()
    for i in range(n):
        c = a + dv * (L * (i + 0.5) / n); r = w * (1 - 0.25 * i) / 2
        g.b(k, c.x - r, c.x + r, c.y - r, c.y + r, c.z - r, c.z + r, sym=sym)

def zig(g, k, a, b, n=4, amp=0.15, w=0.06, seed=1, sym=False):
    a, b = Vector(a), Vector(b); d = b - a
    s = d.cross(Vector((0, 0, 1)))
    if s.length < 0.01: s = d.cross(Vector((1, 0, 0)))
    s.normalize(); pts = [a]
    for i in range(1, n):
        pts.append(a + d * (i / n) + s * amp * (1 if (i + seed) % 2 else -1))
    pts.append(b)
    for p, q in zip(pts[:-1], pts[1:]):
        g.st(k, tuple(p), tuple(q), w, w, up=upv(tuple(p), tuple(q)), sym=sym)

def stitch(g, x0, x1, y, z, n, k='Dark', h=0.22, sym=False):
    g.b(k, x0, x1, y - 0.025, y + 0.025, z - 0.03, z + 0.03, sym=sym)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        g.b(k, x - 0.025, x + 0.025, y - h / 2, y + h / 2, z - 0.02, z + 0.045, sym=sym)

def stitchv(g, x, y0, y1, z, n, k='Dark', h=0.22, sym=False):
    g.b(k, x - 0.025, x + 0.025, y0, y1, z - 0.03, z + 0.03, sym=sym)
    for i in range(n):
        y = y0 + (y1 - y0) * (i + 0.5) / n
        g.b(k, x - h / 2, x + h / 2, y - 0.025, y + 0.025, z - 0.02, z + 0.045, sym=sym)

def face_eye(g, x0, x1, y0, y1, z, pupil=True, slit=False, sym=False):
    # robot-style glowing eye on a dark backing, with a readable pupil
    g.b('Dark', x0 - 0.06, x1 + 0.06, y0 - 0.06, y1 + 0.06, z - 0.04, z + 0.04, sym=sym)
    g.b('Eyes', x0, x1, y0, y1, z - 0.02, z + 0.08, sym=sym)
    w, h = x1 - x0, y1 - y0; cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    if slit: g.b('Dark', cx - w * 0.09, cx + w * 0.09, y0 + h * 0.1, y1 - h * 0.1, z + 0.04, z + 0.11, flat=True, sym=sym)
    elif pupil: g.b('Dark', cx - w * 0.2, cx + w * 0.2, cy - h * 0.25, cy + h * 0.2, z + 0.04, z + 0.11, flat=True, sym=sym)

# ======================================================== JAR CONTENTS
def brain(g, c, s, k='G_PINK', k2='BRAINL'):
    x, y, z = c
    for sx in (-1, 1):
        ball(g, k, (x + sx * 0.27 * s, y, z), (0.5 * s, 0.55 * s, 0.75 * s))
    for (u, v, w) in ((0.3, 0.42, 0.3), (0.3, 0.45, -0.25), (0.48, 0.15, 0.45), (0.5, 0.2, -0.4), (0.42, 0.35, 0.0), (0.2, 0.5, 0.0)):
        for sx in (-1, 1):
            ball(g, k2, (x + sx * u * s, y + v * s, z + w * s), 0.2 * s)
    tp(g, k, (x, y - 0.3 * s, z - 0.1 * s), (x, y - 0.85 * s, z - 0.25 * s), 0.3 * s, 0.16 * s)

def heart(g, c, s, k='G_RED', k2='HEARTD'):
    x, y, z = c
    for sx in (-1, 1):
        ball(g, k, (x + sx * 0.28 * s, y + 0.2 * s, z), (0.45 * s, 0.42 * s, 0.4 * s))
    g.taper(k, (x, y + 0.15 * s, z), (x, y - 0.85 * s, z), 1.25 * s, 0.75 * s, 0.12 * s, 0.1 * s, up=(0, 0, 1))
    tp(g, k2, (x + 0.12 * s, y + 0.45 * s, z - 0.05 * s), (x + 0.2 * s, y + 0.95 * s, z - 0.05 * s), 0.22 * s, 0.18 * s)
    tp(g, k2, (x - 0.15 * s, y + 0.45 * s, z - 0.1 * s), (x - 0.35 * s, y + 0.85 * s, z - 0.1 * s), 0.18 * s, 0.14 * s)

def ring3(g, k, c, R, w, rx=0.0, rz=0.0, n=16):
    E = Euler((rx, 0, rz), 'XYZ').to_matrix()
    pts = [Vector(c) + E @ Vector((R * math.cos(2 * math.pi * i / n), 0, R * math.sin(2 * math.pi * i / n))) for i in range(n)]
    nrm = tuple(E @ Vector((0, 1, 0)))
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]; e = (b - a) * 0.06
        g.st(k, tuple(a - e), tuple(b + e), w, w * 0.6, up=nrm)

# ======================================================== JARS (display size, base at y=0)
def jar0(g):   # T0 brain jar
    cyl(g, 'IRON', (0, 0.12, 0), 0.82, 0.24, n=12)
    cyl(g, 'GLASS', (0, 1.1, 0), 0.72, 1.74, n=12)
    brain(g, (0, 1.0, 0), 0.75)
    cyl(g, 'IRON', (0, 2.06, 0), 0.8, 0.2, n=12)
    cyl(g, 'COAL', (0, 2.23, 0), 0.5, 0.16, n=12)
    ball(g, 'IRON', (0, 2.38, 0), 0.16)
    g.b('PAPER', -0.32, 0.32, 0.4, 0.68, 0.66, 0.73)
    g.b('COAL', -0.22, 0.22, 0.5, 0.56, 0.7, 0.75)
    for i in range(6):
        a = math.pi / 6 + 2 * math.pi * i / 6
        g.b('COAL', 0.82 * math.cos(a) - 0.05, 0.82 * math.cos(a) + 0.05, 0.1, 0.2, 0.82 * math.sin(a) - 0.05, 0.82 * math.sin(a) + 0.05)

def jar1(g):   # T1 heart jar
    cyl(g, 'IRON', (0, 0.1, 0), 0.9, 0.2, n=12)
    cyl(g, 'COPPER', (0, 0.28, 0), 0.8, 0.18, n=12)
    cyl(g, 'GLASS', (0, 1.3, 0), 0.7, 1.86, n=12)
    heart(g, (0, 1.25, 0), 0.65)
    for y in (0.75, 1.85):
        ringc(g, 'COPPER', (0, y, 0), 0.73, 0.82, 0.12, axis='y', n=12)
    cyl(g, 'IRON', (0, 2.32, 0), 0.82, 0.2, n=12)
    cyl(g, 'COPPER', (0, 2.48, 0), 0.6, 0.14, n=12)
    for sx in (-1, 1):
        cyl(g, 'COAL', (sx * 0.35, 2.68, 0), 0.1, 0.28, n=6)
        ball(g, 'COPPER', (sx * 0.35, 2.86, 0), 0.13)
    tp(g, 'COPPER', (0.12, 1.75, -0.03), (0.0, 2.24, 0.0), 0.12, 0.12)
    g.b('PAPER', -0.3, 0.3, 0.45, 0.7, 0.66, 0.72)
    g.b('RED', -0.08, 0.08, 0.5, 0.65, 0.7, 0.74)

def jar2(g):   # T2 bubbling potion flask with brain
    ringc(g, 'IRON', (0, 0.55, 0), 0.7, 0.86, 0.1, axis='y', n=12)
    for i in range(3):
        a = math.pi / 2 + 2 * math.pi * i / 3
        g.st('IRON', (0.8 * math.cos(a), 0.55, 0.8 * math.sin(a)), (1.05 * math.cos(a), 0.0, 1.05 * math.sin(a)), 0.1, 0.1, up=(0, 1, 0))
    cyl(g, 'COAL', (0, 0.06, 0), 0.32, 0.12, n=8)
    g.vcone('G_FIRE', (0, 0, 0), 0.22, 0.04, 0.12, 0.48, n=3)
    ball(g, 'GLASSG', (0, 1.38, 0), 0.92)
    cyl(g, 'GLASSG', (0, 2.55, 0), 0.3, 0.75, n=10)
    ringc(g, 'GLASSG', (0, 2.92, 0), 0.3, 0.42, 0.08, axis='y', n=10)
    ball(g, 'G_GREEN', (0, 1.2, 0), (0.8, 0.62, 0.8))
    brain(g, (0, 1.62, 0.05), 0.5)
    cyl(g, 'WOOD', (0, 3.04, 0), 0.32, 0.26, n=8, r2=0.38)
    for (x, y, z, r) in ((0.15, 3.35, 0.05, 0.13), (-0.12, 3.62, 0.0, 0.1), (0.05, 3.9, -0.05, 0.08), (-0.35, 2.0, 0.55, 0.09), (0.4, 1.75, 0.6, 0.07), (0.1, 2.3, 0.1, 0.07)):
        ball(g, 'G_GREEN', (x, y, z), r)
    g.b('PAPER', -0.35, 0.35, 1.0, 1.35, 0.82, 0.9)
    g.plate('COAL', 'XY', [(-0.12, 1.08), (0.12, 1.08), (0.0, 1.28)], 0.88, 0.92)

def jar3(g):   # T3 lightning capsule: Tesla coils + glowing heart
    rs = lambda k, x0, x1, y0, y1, z0, z1: g.b(k, x0, x1, y0, y1, z0, z1)
    rs('IRON', -1.45, 1.45, 0.0, 0.34, -0.7, 0.7)
    rs('COAL', -1.3, 1.3, 0.3, 0.5, -0.6, 0.6)
    g.b('G_CYAN', -0.9, -0.45, 0.12, 0.22, 0.68, 0.74); g.b('G_CYAN', 0.45, 0.9, 0.12, 0.22, 0.68, 0.74)
    cyl(g, 'IRON', (0, 0.62, 0), 0.72, 0.26, n=12)
    cyl(g, 'GLASSB', (0, 1.55, 0), 0.6, 1.6, n=12)
    ball(g, 'GLASSB', (0, 2.33, 0), (0.6, 0.38, 0.6))
    heart(g, (0, 1.6, 0), 0.6, k='G_RED')
    for y in (1.0, 2.1):
        zig(g, 'G_CYAN', (-0.35, y, 0.1), (0.35, y + 0.15, 0.1), n=4, amp=0.08, w=0.04)
    ringc(g, 'IRON', (0, 1.55, 0), 0.62, 0.72, 0.12, axis='y', n=12)
    cyl(g, 'IRON', (0, 2.72, 0), 0.38, 0.2, n=8)
    g.st('COAL', (0, 2.8, 0), (0, 3.3, 0), 0.08, 0.08, up=(0, 0, 1))
    ball(g, 'G_CYAN', (0, 3.36, 0), 0.12)
    for sx in (-1, 1):
        x = sx * 1.08
        cyl(g, 'COAL', (x, 0.62, 0), 0.24, 0.24, n=8)
        for i in range(6):
            cyl(g, 'COPPER' if i % 2 == 0 else 'COPPERD', (x, 0.82 + i * 0.2, 0), 0.2 - i * 0.012, 0.2, n=8)
        ringc(g, 'IRON', (x, 2.1, 0), 0.08, 0.34, 0.14, axis='y', n=8)
        ball(g, 'G_CYAN', (x, 2.3, 0), 0.16)
        zig(g, 'G_CYAN', (x - sx * 0.08, 2.32, 0.05), (sx * 0.55, 1.7, 0.2), n=4, amp=0.12, w=0.05, seed=0)
        zig(g, 'G_CYAN', (x, 2.42, 0.0), (x + sx * 0.2, 2.95, 0.1), n=3, amp=0.08, w=0.04)

def jar4(g):   # T4 void crystal reliquary: cosmic brain + floating rings
    g.b('VOIDD', -1.1, 1.1, 0.0, 0.3, -1.1, 1.1)
    g.b('GOLDC', -0.95, 0.95, 0.28, 0.42, -0.95, 0.95)
    g.b('VOIDD', -0.7, 0.7, 0.4, 0.8, -0.7, 0.7)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        spk(g, 'VOID', (0.85 * math.cos(a), 0.36, 0.85 * math.sin(a)), (1.25 * math.cos(a), 1.2, 1.25 * math.sin(a)), 0.22)
    g.b('G_VIOLET', -0.5, 0.5, 0.5, 0.6, 0.68, 0.74)
    pts = []
    for (y, r) in ((0.75, 0.0), (1.25, 0.82), (2.55, 0.82), (3.35, 0.0)):
        if r == 0: pts.append((0, y, 0)); continue
        for i in range(8):
            a = math.pi / 8 + 2 * math.pi * i / 8
            pts.append((r * math.cos(a), y, r * math.sin(a)))
    g.hull('GLASSV', pts)
    brain(g, (0, 1.9, 0), 0.62, k='G_VIOLET', k2='G_PINK')
    for (x, y, z, s) in ((0.45, 2.4, 0.35, 0.06), (-0.4, 1.5, 0.4, 0.05), (0.1, 2.75, -0.2, 0.05), (-0.25, 2.5, 0.45, 0.04)):
        g.b('G_WHITE', x - s, x + s, y - s, y + s, z - s, z + s)
    ring3(g, 'G_CYAN', (0, 1.9, 0), 1.35, 0.09, rx=0.45, rz=0.2, n=18)
    ring3(g, 'GOLDC', (0, 2.0, 0), 1.6, 0.11, rx=-0.35, rz=-0.3, n=20)
    for (a, b, r) in (((1.45, 3.1, 0.2), (1.6, 3.6, 0.3), 0.14), ((-1.5, 2.8, 0.3), (-1.75, 3.25, 0.2), 0.12), ((-1.3, 0.9, 0.6), (-1.45, 1.3, 0.8), 0.1)):
        shard(g, 'VOID', a, b, r)
    ball(g, 'G_VIOLET', (0, 3.6, 0), 0.12)

JARS = [(jar0, 1.1), (jar1, 1.3), (jar2, 1.4), (jar3, 1.6), (jar4, 1.9)]   # (builder, content-centre height)
CORE_SOCKET = (0.0, 4.64, 0.56)

def chest_jar(tier, name):
    # jar replaces the robot core: shrunk into the chest core bay (robot CORE_FIT 0.5 ~ here 0.42..0.48 so it fits the bay)
    p, g = make(name); f, h = JARS[tier]; f(g)
    s = (0.5, 0.48, 0.42, 0.4, 0.36)[tier]
    xform(p, scale=s, offset=(0, CORE_SOCKET[1] - s * h, CORE_SOCKET[2]))
    return p

# ======================================================== MATERIALS
JARCOL = {
 'COAL': (0.02, 0.02, 0.025), 'IRON': (0.22, 0.23, 0.26), 'PAPER': (0.95, 0.9, 0.72), 'WOOD': (0.4, 0.22, 0.08), 'RED': (0.8, 0.05, 0.05),
 'COPPER': (0.85, 0.38, 0.1), 'COPPERD': (0.45, 0.18, 0.05), 'BRAINL': (1.0, 0.6, 0.72), 'HEARTD': (0.5, 0.03, 0.06),
 'VOID': (0.35, 0.1, 0.6), 'VOIDD': (0.12, 0.04, 0.22), 'GOLDC': (1.0, 0.72, 0.1)}
GLOW = {'G_PINK': ((1.0, 0.3, 0.55), 1.2), 'G_RED': ((1.0, 0.03, 0.06), 1.6), 'G_GREEN': ((0.3, 1.0, 0.05), 1.4), 'G_FIRE': ((1.0, 0.4, 0.02), 3.0),
        'G_CYAN': ((0.1, 0.8, 1.0), 3.0), 'G_VIOLET': ((0.65, 0.15, 1.0), 2.2), 'G_WHITE': ((1, 1, 1), 4.0)}
GLASS = {'GLASS': (0.85, 0.95, 1.0), 'GLASSG': (0.8, 1.0, 0.85), 'GLASSB': (0.8, 0.92, 1.0), 'GLASSV': (0.85, 0.7, 1.0)}
ACCENT = {0: (0.78, 0.8, 0.84), 1: (0.3, 0.85, 0.35), 2: (0.25, 0.55, 1.0), 3: (1.0, 0.72, 0.1)}

def stud_mat(name, c):
    m = bpy.data.materials.get(name) or bpy.data.materials['x_RED'].copy(); m.name = name
    m.node_tree.nodes['Mix'].inputs[6].default_value = (c[0], c[1], c[2], 1); return m

def glow_mat(name, c, s=4.0):
    m = bpy.data.materials.get(name) or bpy.data.materials['x_GOLDGLOW'].copy(); m.name = name
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (c[0], c[1], c[2], 1)
    b.inputs['Emission Color'].default_value = (c[0], c[1], c[2], 1); b.inputs['Emission Strength'].default_value = s; return m

def glass_mat(name, c):
    m = bpy.data.materials.get(name) or bpy.data.materials['x_GLASS'].copy(); m.name = name
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (c[0], c[1], c[2], 1); b.inputs['IOR'].default_value = 1.25; b.inputs['Roughness'].default_value = 0.03
    return m

def jar_mat(kind):
    if kind in JARCOL: return stud_mat('j_' + kind, JARCOL[kind])
    if kind in GLOW: return glow_mat('j_' + kind, *GLOW[kind])
    if kind in GLASS: return glass_mat('j_' + kind, GLASS[kind])
    raise KeyError(kind)

def theme_mat(T, kind, tier):
    n = 'mon_%s_%s' % (T['name'], kind)
    if kind in ('Glow', 'Eyes'): return glow_mat(n, T['glow'], 4.5)
    if kind == 'Accent': return stud_mat(n, T.get('accent', ACCENT[tier]))
    if kind in T['colors']: return stud_mat(n, T['colors'][kind])
    return jar_mat(kind)

# ======================================================== BUILD
SIDE = {'legs': 'Leg', 'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}

def clear(tag):
    for o in list(bpy.data.objects):
        if o.get('mset') == tag: bpy.data.objects.remove(o, do_unlink=True)

def mod(name):
    m = importlib.import_module('m_' + name.lower()); importlib.reload(m); return m

def part(name, slot):
    m = mod(name); T = m.THEME; R = Rar(T['rank'])
    if slot == 'jar':
        return chest_jar(T['jar'], '%s_jar' % T['name']), T, R
    p, g = make('%s_%s' % (T['name'], slot), paired=slot in SIDE, sidename=SIDE.get(slot, ''))
    getattr(m, slot)(p, g, R)
    return p, T, R

def place(p, T, R, slot, tag, x, y, color_from=None):
    out = []
    CT = color_from or T
    for o in realize(p):
        o['part'] = T['name']; o['slot'] = slot; o['mset'] = tag; o['theme'] = 'monster_' + T['name']
        o.data.materials.clear()
        o.data.materials.append(jar_mat(o['kind']) if slot == 'jar' and o['kind'] not in ('Glow', 'Eyes') else theme_mat(CT, o['kind'], R.t))
        o.location = (x, y, 0); out.append(o)
    return out

def build(name, x=0.0, y=0.0, tag=None):
    tag = tag or name; clear(tag); m = mod(name); out = []
    for slot in m.SLOTS + ['jar']:
        p, T, R = part(name, slot); out += place(p, T, R, slot, tag, x, y)
    return out

def build_mix(spec, x=0.0, y=0.0, tag='mix'):
    # spec: {slot: monster}; slots left out are skipped
    clear(tag); out = []
    for slot, name in spec.items():
        p, T, R = part(name, slot); out += place(p, T, R, slot, tag, x, y)
    return out

def build_jar(tier, x=0.0, y=0.0, tag=None):
    tag = tag or ('jar%d' % tier); clear(tag)
    p, g = make('Jar_T%d' % tier); JARS[tier][0](g); out = []
    for o in realize(p):
        o['part'] = 'Jar_T%d' % tier; o['slot'] = 'jar'; o['mset'] = tag
        o.data.materials.clear(); o.data.materials.append(jar_mat(o['kind'])); o.location = (x, y, 0); out.append(o)
    return out


def render(path, loc, target, lens=50, res=(1800, 900), samples=20):
    from mathutils import Vector
    sc = bpy.context.scene
    cam = bpy.data.objects.get('cam')
    if cam is None:
        cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam)
    sc.camera = cam; cam.data.lens = lens; cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.cycles.samples = samples; sc.cycles.use_denoising = True
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)

def show(path):
    img = bpy.data.images.load(path, check_existing=True); img.reload()
    for a in bpy.context.window.screen.areas:
        if a.type == 'IMAGE_EDITOR':
            a.spaces.active.image = img
            with bpy.context.temp_override(area=a, region=[r for r in a.regions if r.type == 'WINDOW'][0]):
                bpy.ops.image.view_all(fit_view=True)
