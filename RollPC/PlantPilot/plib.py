
# plib.py - Make a Plant pilot: brick-style plant parts (pot / stem / leaves / bloom / seed), seeds, materials, render.
# Coordinates: game studs, +Y up, +Z = front. Shared anchors: pot y0..1.6 |x|,|z|<=1.3, soil top y1.5, stem (0,1.5,0)->(0,5.0,0),
# leaves y2.3..4.8 r<=2.6, bloom centre (0,5.0..7.8,0) r<=2.0. Seed glows in the soil at SP.
import sys, math, random, bpy
SRC = 'C:/Projects/Roblox/RollPC/models/themes/src'
MP = 'C:/Projects/Roblox/RollPC/MonsterPilot'
for d in (SRC, MP):
    if d not in sys.path: sys.path.insert(0, d)
from tlib import make
from lib6 import realize
from mlib import crv
from w3elib import flame
from mathutils import Vector, Matrix

D = math.radians
def Ry(a): return Matrix.Rotation(a, 3, 'Y')
def Rx(a): return Matrix.Rotation(a, 3, 'X')
def Rz(a): return Matrix.Rotation(a, 3, 'Z')
FLIP = Matrix(((1, 0, 0), (0, -1, 0), (0, 0, 1)))
SP = (0.45, 1.5, 0.52)   # seed spot in the soil

class X:
    def __init__(s, g, M=None, t=(0, 0, 0)):
        s.g = g; s.M = Matrix.Identity(3) if M is None else Matrix(M); s.t = Vector(t)
    def P(s, p): return tuple(s.M @ Vector(p) + s.t)
    def sub(s, M=None, t=(0, 0, 0), sc=1.0):
        M = Matrix.Identity(3) if M is None else Matrix(M)
        return X(s.g, s.M @ (M * sc), s.M @ Vector(t) + s.t)
    def about(s, p, sc):
        p = Vector(p); return s.sub(None, p - p * sc, sc)
    def hull(s, k, pts, flat=False): s.g.hull(k, [s.P(p) for p in pts], flat=flat)
    def b(s, k, x0, x1, y0, y1, z0, z1, flat=False):
        s.hull(k, [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)], flat)
    def bc(s, k, c, h, flat=False):
        h = (h, h, h) if not isinstance(h, (tuple, list)) else h
        s.b(k, c[0] - h[0], c[0] + h[0], c[1] - h[1], c[1] + h[1], c[2] - h[2], c[2] + h[2], flat)
    def cyl(s, k, c, r, h, n=8, r2=None, rot=None):
        rot = math.pi / n if rot is None else rot; r2 = r if r2 is None else r2; pts = []
        for i in range(n):
            a = rot + 2 * math.pi * i / n
            for w, rr in ((-h / 2, r), (h / 2, r2)): pts.append((c[0] + rr * math.cos(a), c[1] + w, c[2] + rr * math.sin(a)))
        s.hull(k, pts)
    def ring(s, k, c, r0, r1, h, n=8, rot=None):
        rot = math.pi / n if rot is None else rot
        for i in range(n):
            u = rot + 2 * math.pi * i / n; v = rot + 2 * math.pi * (i + 1) / n
            s.hull(k, [(c[0] + r * math.cos(a), c[1] + w, c[2] + r * math.sin(a)) for a in (u, v) for r in (r0, r1) for w in (-h / 2, h / 2)])
    def ball(s, k, c, r, n=8):
        rr = (r, r, r) if not isinstance(r, (tuple, list)) else r; x, y, z = c; pts = []
        for fy, fr in ((-1.0, 0.0), (-0.72, 0.70), (-0.30, 0.96), (0.30, 0.96), (0.72, 0.70), (1.0, 0.0)):
            if fr == 0: pts.append((x, y + fy * rr[1], z)); continue
            for i in range(n):
                a = math.pi / n + 2 * math.pi * i / n
                pts.append((x + rr[0] * fr * math.cos(a), y + fy * rr[1], z + rr[2] * fr * math.sin(a)))
        s.hull(k, pts)
    def _fr(s, a, b, up):
        a = Vector(a); b = Vector(b); d = (b - a).normalized(); u = Vector(up)
        if abs(d.dot(u.normalized())) > 0.95: u = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 0, 1))
        s1 = d.cross(u).normalized(); s2 = s1.cross(d).normalized(); return a, b, s1, s2
    def st(s, k, a, b, w, t=None, up=(0, 1, 0)):
        t = w if t is None else t; a, b, s1, s2 = s._fr(a, b, up)
        s.hull(k, [tuple(p + s1 * i * w / 2 + s2 * j * t / 2) for p in (a, b) for i in (-1, 1) for j in (-1, 1)])
    def taper(s, k, a, b, w0, w1, up=(0, 1, 0)):
        a, b, s1, s2 = s._fr(a, b, up); pts = []
        for p, w in ((a, w0), (b, w1)):
            w = max(w, 0.006)
            pts += [tuple(p + s1 * i * w / 2 + s2 * j * w / 2) for i in (-1, 1) for j in (-1, 1)]
        s.hull(k, pts)
    def shard(s, k, a, b, r, n=6, tip=0.35, rot=0.0, btip=0.0):
        a = Vector(a); b = Vector(b); dv = b - a; L = dv.length; d = dv.normalized()
        up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
        s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
        m0 = a + d * L * btip; m1 = a + d * L * (1 - tip); pts = []
        for p in (m0, m1):
            for i in range(n):
                t = rot + 2 * math.pi * i / n; pts.append(tuple(p + s1 * math.cos(t) * r + s2 * math.sin(t) * r))
        pts.append(tuple(b))
        if btip > 0: pts.append(tuple(a))
        s.hull(k, pts)
    def chainc(s, k, pts, r0, r1, step=None, kinds=None):
        L = sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:]))
        step = step or max(0.05, min(r0, r1) * 1.2); n = max(3, int(L / step)); c = crv(pts, n)
        for i, q in enumerate(c):
            r = (r0 + (r1 - r0) * i / n) * (1 + 0.04 * (i % 2)); kk = kinds[i % len(kinds)] if kinds else k
            s.bc(kk, tuple(q), r)
    def trunk(s, k, pts, r0, r1, n=8, step=0.3, kinds=None):
        L = sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:]))
        m = max(3, int(L / step)); c = crv(pts, m)
        for i, q in enumerate(c):
            r = (r0 + (r1 - r0) * i / m) * (1 + 0.05 * (i % 2)); kk = kinds[i % len(kinds)] if kinds else k
            s.cyl(kk, tuple(q), r, step * 1.3, n=n)
    def star(s, k, c, r, th=0.12, n=5, M=None):
        f = s.sub(M, c)
        f.cyl(k, (0, 0, 0), r * 0.38, th * 1.3, n=n * 2) if False else f.bc(k, (0, 0, 0), (r * 0.3, r * 0.3, th))
        for i in range(n):
            a = math.pi / 2 + 2 * math.pi * i / n
            f.taper(k, (0, 0, 0), (r * math.cos(a), r * math.sin(a), 0), r * 0.42, 0.02, up=(0, 0, 1))

# ------------------------------------------------------------------ leaves / petals
def vleaf(x, k, yaw, base, L, W, rise=0.3, droop=0.4, th=0.12, n=6, r0=0.15, rib=None, pitch=0.0, shape=None, tipk=None, flip=False):
    M = Ry(yaw) @ Rz(pitch)
    if flip: M = M @ FLIP
    f = x.sub(M, base)
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; tc = (t0 + t1) / 2
        w = W / 2 * (shape(tc) if shape else max(0.18, math.sin(math.pi * (0.12 + 0.85 * tc))))
        y = rise * tc - droop * tc * tc
        u0 = r0 + L * t0 - 0.02; u1 = r0 + L * t1 + 0.02
        f.b(tipk if (tipk and i == n - 1) else k, u0, u1, y - th / 2, y + th / 2, -w, w)
        if rib and i < n - 1: f.b(rib, u0 + 0.02, u1 + 0.02, y, y + th / 2 + 0.035, -0.045, 0.045)
    return f

def tip_of(L, rise, droop, r0=0.15): return (r0 + L, rise - droop, 0)

def leaf2(x, k1, k2, yaw, base, L, W, rise, droop, pitch=0.0, rib=None, tipk=None, n=7, th=0.12, s2=0.72, w2=0.55):
    # two-layer leaf (inner leaf follows the same curve, on top)
    vleaf(x, k1, yaw, base, L, W, rise, droop, th=th, n=n, pitch=pitch)
    L2 = L * s2
    vleaf(x, k2, yaw, base, L2, W * w2, rise * s2, droop * s2 * s2 * 0 + droop * s2 * s2, th=th * 0.8, n=max(3, n - 2), pitch=pitch, rib=rib, tipk=tipk)

def flower(f, kp, kc, n=8, L=0.8, W=0.42, cup=0.35, kp2=None, kc2='YELLOW'):
    for i in range(n): vleaf(f, kp, 2 * math.pi * i / n, (0, 0, 0), L, W, rise=cup, droop=0.0, th=0.09, n=4, r0=0.15)
    if kp2:
        for i in range(n): vleaf(f, kp2, 2 * math.pi * (i + 0.5) / n, (0, 0.06, 0), L * 0.7, W * 0.8, rise=cup * 1.3, droop=0.0, th=0.08, n=3, r0=0.12)
    f.cyl(kc, (0, 0.08, 0), 0.26, 0.16); f.cyl(kc2, (0, 0.2, 0), 0.15, 0.12)

def cup_petal(f, k, H, W, lean, n=6, th=0.12, stripe=None, tipk=None):
    for i in range(n):
        t = (i + 0.5) / n; y0 = H * i / n - 0.02; y1 = H * (i + 1) / n + 0.02
        w = W / 2 * (0.55 + 0.45 * math.sin(math.pi * min(1.0, t * 1.15)))
        if i == n - 1: w *= 0.6
        xo = lean * math.sin(math.pi * t * 0.9)
        f.b(tipk if (tipk and i == n - 1) else k, xo - th / 2, xo + th / 2, y0, y1, -w, w)
        if stripe and i < n - 1: f.b(stripe, xo, xo + th / 2 + 0.035, y0 + 0.02, y1 + 0.02, -0.07, 0.07)

def mini_trap(x, c, s=1.0, seam='RED', tilt=-25):
    f = x.sub(Rx(D(tilt)), c, s)
    f.ball('GREEN2', (0, -0.13, 0), (0.32, 0.16, 0.42)); f.ball('GREEN2', (0, 0.13, 0), (0.32, 0.16, 0.42))
    f.ball(seam, (0, 0, 0), (0.3, 0.06, 0.4))
    for i in range(-3, 4):
        z = i * 0.1
        for sx in (-1, 1):
            f.taper('WHITE', (sx * 0.27, -0.12 if i % 2 else 0.12, z), (sx * 0.36, 0.18 if i % 2 else -0.18, z), 0.06, 0.012)

def vcrown(x, c, R, step, kinds, seed, glow=(), gp=0.0, sy=1.0, fill='GREEND', holes=0.1):
    rnd = random.Random(seed); n = int(R / step) + 1
    x.ball(fill, c, (R - step * 1.1, (R - step * 1.1) * sy, R - step * 1.1))
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            for k in range(-n, n + 1):
                p = Vector((i * step, j * step, k * step)); q = Vector((p.x, p.y / sy, p.z))
                d = q.length
                if d > R or d < R - step * 1.25: continue
                if d > R - step * 0.6 and rnd.random() < holes: continue
                kk = rnd.choice(glow) if (glow and rnd.random() < gp) else rnd.choice(kinds)
                x.bc(kk, (c[0] + p.x, c[1] + p.y, c[2] + p.z), step / 2)

def soil(x, r, k='SOIL', n=8, k2='SOIL2'):
    x.cyl(k, (0, 1.44, 0), r, 0.12, n=n)
    for (px, pz, sz) in ((0.55, -0.35, 0.09), (-0.6, 0.2, 0.07), (-0.25, -0.62, 0.08), (-0.2, 0.68, 0.06)):
        if (px * px + pz * pz) ** 0.5 < r - 0.15: x.bc(k2, (px, 1.51, pz), (sz, sz * 0.7, sz))

# ------------------------------------------------------------------ POTS
def pot_clay(x):
    x.cyl('CLAYD', (0, 0.08, 0), 0.82, 0.16)
    x.cyl('CLAY', (0, 0.7, 0), 0.86, 1.12, r2=1.04)
    x.ring('CLAYL', (0, 1.42, 0), 0.98, 1.24, 0.36)
    x.ring('CLAYD', (0, 1.2, 0), 0.98, 1.12, 0.08)
    x.ring('CLAYD', (0, 0.62, 0), 0.9, 1.0, 0.12)
    for a in range(4):
        f = x.sub(Ry(a * math.pi / 2))
        f.b('CLAYD', 0.78, 0.9, 0.24, 0.42, -0.2, 0.2)
        f.b('CLAYL', 1.15, 1.27, 1.3, 1.52, -0.08, 0.08)
    soil(x, 1.0)

def pot_tin(x):
    x.cyl('TIND', (0, 0.06, 0), 0.92, 0.12)
    x.cyl('TIN', (0, 0.78, 0), 0.95, 1.4, r2=1.1)
    x.ring('TIND', (0, 1.52, 0), 1.0, 1.22, 0.16)
    x.ring('TINL', (0, 0.45, 0), 0.95, 1.06, 0.1)
    x.ring('TINL', (0, 1.05, 0), 1.0, 1.12, 0.1)
    for sx in (-1, 1):
        x.b('TIND', sx * 1.06, sx * 1.2, 1.12, 1.38, -0.15, 0.15)
        x.bc('NAIL', (sx * 1.21, 1.25, 0), (0.03, 0.06, 0.06))
    pts = [(1.2 * math.cos(math.pi * i / 10), 1.3 - 0.45 * math.sin(math.pi * i / 10), -1.0 * math.sin(math.pi * i / 10) - 0.1 * math.sin(math.pi * i / 10)) for i in range(11)]
    for a, b in zip(pts[:-1], pts[1:]): x.st('TIND', a, b, 0.08, 0.08)
    # painted flower decal on the front
    x.b('YELLOW', -0.1, 0.1, 0.65, 0.85, 0.94, 1.02)
    for (dx, dy) in ((0.2, 0), (-0.2, 0), (0, 0.2), (0, -0.2)):
        x.b('WHITE', dx - 0.09, dx + 0.09, 0.75 + dy - 0.09, 0.75 + dy + 0.09, 0.93, 0.99)
    soil(x, 1.02)

def pot_crate(x):
    x.b('WOODD', -1.02, 1.02, 0.0, 1.4, -1.02, 1.02)
    for a in range(4):
        f = x.sub(Ry(a * math.pi / 2))
        for i, u in enumerate((-0.66, 0.0, 0.66)):
            f.b('WOOD' if (i + a) % 2 else 'WOOD2', u - 0.3, u + 0.3, 0.05, 1.34, 1.0, 1.12)
        f.b('WOODD', -1.0, 1.0, 0.28, 0.42, 1.1, 1.17)
        f.b('WOODD', -1.0, 1.0, 0.95, 1.09, 1.1, 1.17)
        for u in (-0.66, 0.0, 0.66):
            for y in (0.35, 1.02): f.bc('NAIL', (u, y, 1.18), (0.035, 0.035, 0.03))
        f.b('WOOD', -0.96, 0.96, 1.34, 1.6, 0.96, 1.25)
        f.b('WOODD', 1.03, 1.25, 0.0, 1.46, 1.03, 1.25)
    soil(x, 1.05, n=4) if False else x.b('SOIL', -0.98, 0.98, 1.36, 1.5, -0.98, 0.98)
    for (px, pz, sz) in ((0.55, -0.35, 0.09), (-0.6, 0.2, 0.07), (-0.25, -0.62, 0.08)):
        x.bc('SOIL2', (px, 1.51, pz), (sz, sz * 0.7, sz))

def pot_ceramic(x, body='CERW', paint='CERB', acc='CERB2'):
    n = 12
    x.cyl(acc, (0, 0.1, 0), 0.75, 0.2, n=n)
    x.cyl(body, (0, 0.45, 0), 0.8, 0.5, r2=1.15, n=n)
    x.cyl(body, (0, 0.93, 0), 1.15, 0.46, r2=1.05, n=n)
    x.cyl(body, (0, 1.25, 0), 1.05, 0.2, r2=0.96, n=n)
    x.ring(acc, (0, 1.45, 0), 0.92, 1.2, 0.3, n=n)
    x.ring(paint, (0, 0.71, 0), 1.08, 1.2, 0.14, n=n)
    for i in range(n):
        a = 2 * math.pi * i / n; f = x.sub(Ry(-a))
        k1 = paint if i % 2 else acc
        f.hull(k1, [(rr, y, z) for (rr, y, z) in ((0.86, 0.43, 0.0), (0.98, 0.43, 0.0), (0.88, 0.3, 0.0), (0.99, 0.3, 0.0), (0.88, 0.56, 0.0), (0.98, 0.56, 0.0))] + [(0.9, 0.43, 0.12), (0.97, 0.43, 0.12), (0.9, 0.43, -0.12), (0.97, 0.43, -0.12)])
        f.b(paint, 1.06, 1.14, 0.95 + (0.07 if i % 2 else -0.07), 1.05 + (0.07 if i % 2 else -0.07), -0.08, 0.08)
    soil(x, 0.98, n=n)

def pot_urn(x):
    x.cyl('STONED', (0, 0.1, 0), 1.05, 0.2)
    x.cyl('STONE', (0, 0.3, 0), 0.62, 0.22)
    x.cyl('STONE', (0, 0.55, 0), 0.72, 0.3, r2=1.05)
    x.cyl('STONE', (0, 1.02, 0), 1.06, 0.66, r2=1.16)
    x.ring('STONED', (0, 1.47, 0), 1.0, 1.27, 0.26)
    x.ring('STONEL', (0, 1.32, 0), 1.08, 1.2, 0.06)
    for a in range(4):
        f = x.sub(Ry(a * math.pi / 2 + math.pi / 2))
        f.b('STONED', 0.96, 1.12, 0.78, 1.26, -0.5, 0.5)
        pts = [(1.13, 0.86, -0.42), (1.13, 1.1, -0.22), (1.13, 0.9, -0.02), (1.13, 1.16, 0.18), (1.13, 0.92, 0.4)]
        for p, q in zip(pts[:-1], pts[1:]): f.st('G_FIRE', p, q, 0.07, 0.05, up=(1, 0, 0))
        for zz in (-0.42, 0.42):
            f.bc('STONEL', (1.12, 1.18, zz), (0.05, 0.05, 0.05))
    for sx in (-1, 1):
        x.st('STONED', (sx * 1.1, 1.28, 0), (sx * 1.29, 1.28, 0), 0.14, 0.18)
        x.st('STONED', (sx * 1.27, 1.32, 0), (sx * 1.27, 0.78, 0), 0.14, 0.18)
        x.st('STONED', (sx * 1.29, 0.8, 0), (sx * 1.02, 0.72, 0), 0.14, 0.18)
    for a in range(8):
        f = x.sub(Ry(a * math.pi / 4 + math.pi / 8)); f.bc('G_FIRE', (0.98, 1.6, 0), (0.05, 0.03, 0.12))
    soil(x, 1.0, k='SOILR')

def pot_float(x):
    x.cyl('STONED', (0, 0.08, 0), 1.15, 0.16)
    x.cyl('NAVY', (0, 0.22, 0), 0.9, 0.14)
    x.ring('G_CYAN', (0, 0.31, 0), 0.52, 0.66, 0.05)
    for a in range(8):
        f = x.sub(Ry(a * math.pi / 4))
        f.b('G_CYAN', 1.04, 1.1, 0.05, 0.11, -0.16, 0.16)
        g2 = x.sub(Ry(a * math.pi / 4 + math.pi / 8))
        g2.b('G_CYAN', 0.9, 1.03, 0.75 + 0.08 * (a % 2), 0.8 + 0.08 * (a % 2), -0.12, 0.12)
        g2.b('G_CYAN', 0.92, 1.03, 0.82 + 0.08 * (a % 2), 1.0, -0.03, 0.03)
    x.cyl('NAVY', (0, 0.62, 0), 0.35, 0.14, r2=0.6)
    x.cyl('VIOLET', (0, 0.95, 0), 0.6, 0.52, r2=1.05)
    x.cyl('NAVY', (0, 1.3, 0), 1.05, 0.2, r2=1.12)
    x.ring('GOLDC', (0, 1.5, 0), 0.95, 1.22, 0.2)
    x.ring('GOLDC', (0, 0.69, 0), 0.55, 0.66, 0.06)
    for i, (y, s) in enumerate(((0.4, 0.06), (0.48, 0.04))): x.bc('G_CYAN', (0, y, 0), s)
    for a in range(4):
        f = x.sub(Ry(a * math.pi / 2 + 0.4)); f.ball('STONEL', (1.15, 0.75 + 0.12 * (a % 2), 0), 0.12, n=6)
    soil(x, 0.98, k='SOILV', k2='G_VIOLET')

# ------------------------------------------------------------------ STEMS
def sprigs(x):
    for (a, h) in ((0.6, 0.35), (2.4, 0.28), (4.2, 0.32)):
        f = x.sub(Ry(a)); f.taper('GREEN2', (0.3, 1.5, 0), (0.42, 1.5 + h, 0), 0.1, 0.02)

def stem_daisy(x):
    x.chainc('GREEN', [(0, 1.42, 0), (0.06, 2.6, 0.02), (-0.06, 3.8, 0.0), (0, 5.08, 0)], 0.12, 0.1)
    for y in (2.55, 3.75): x.b('GREEND', -0.16, 0.16, y - 0.05, y + 0.05, -0.16, 0.16)
    sprigs(x)

def stem_tulip(x):
    x.chainc('GREEN2', [(0, 1.42, 0), (-0.05, 2.8, 0), (0.05, 4.0, 0), (0, 5.08, 0)], 0.14, 0.12)
    x.b('GREEN', -0.19, 0.19, 2.3, 2.5, -0.19, 0.19)
    sprigs(x)

def stem_trunk(x):
    x.trunk('BARK', [(0, 1.4, 0), (0.08, 2.6, 0), (-0.06, 3.8, 0), (0, 5.05, 0)], 0.42, 0.27, n=8, step=0.28, kinds=('BARK', 'BARK', 'BARK2'))
    for a in range(4):
        f = x.sub(Ry(a * math.pi / 2 + 0.3))
        f.chainc('BARK', [(0.3, 1.62, 0), (0.55, 1.52, 0), (0.78, 1.5, 0)], 0.12, 0.08)
        f.b('BARKD', 0.36, 0.43, 2.0 + 0.3 * a, 2.6 + 0.3 * a, -0.05, 0.05)
    x.b('BARKD', -0.12, 0.12, 3.15, 3.4, 0.33, 0.42)
    x.b('DARK', -0.07, 0.07, 3.2, 3.35, 0.4, 0.43)

def stem_cactus(x):
    x.cyl('CACT', (0, 3.2, 0), 0.6, 3.4, r2=0.52)
    x.cyl('CACT', (0, 5.0, 0), 0.52, 0.2, r2=0.34)
    for a in range(8):
        f = x.sub(Ry(a * math.pi / 4))
        f.st('CACTD', (0.53, 1.55, 0), (0.46, 4.9, 0), 0.16, 0.18, up=(1, 0, 0))
        for j, y in enumerate([1.9 + 0.55 * i for i in range(6)]):
            rr = 0.62 - 0.07 * (y - 1.5) / 3.4
            yy = y + (0.27 if a % 2 else 0)
            f.taper('WHITE', (rr - 0.05, yy, 0), (rr + 0.2, yy + 0.07, 0), 0.05, 0.01)
            f.taper('WHITE', (rr - 0.05, yy, 0), (rr + 0.14, yy - 0.04, 0.12), 0.04, 0.01)
    x.cyl('CACTD', (0, 1.55, 0), 0.66, 0.12)

def stem_mush(x):
    x.cyl('STALK', (0, 1.75, 0), 0.5, 0.5, r2=0.55)
    x.cyl('STALK', (0, 3.0, 0), 0.47, 2.0, r2=0.38)
    x.cyl('STALK', (0, 4.55, 0), 0.38, 1.1, r2=0.32)
    for a in range(8):
        if a == 2: continue
        f = x.sub(Ry(a * math.pi / 4 + math.pi / 8))
        f.st('CREAM', (0.42, 2.1, 0), (0.34, 3.9, 0), 0.07, 0.07)
    x.ring('CREAM', (0, 4.3, 0), 0.3, 0.64, 0.1)
    x.ring('CREAM', (0, 4.18, 0), 0.55, 0.7, 0.14)
    # cute face (front)
    for sx in (-1, 1):
        x.b('DARK', sx * 0.06, sx * 0.21, 2.92, 3.2, 0.37, 0.44)
        x.b('WHITE', sx * 0.09 if sx > 0 else -0.14, sx * 0.14 if sx > 0 else -0.09, 3.1, 3.16, 0.43, 0.46)
        x.b('PINK', sx * 0.22, sx * 0.34, 2.8, 2.88, 0.35, 0.41)
    x.b('DARK', -0.08, 0.08, 2.72, 2.77, 0.37, 0.43)

def stem_flytrap(x):
    x.chainc('GREEN', [(0, 1.42, 0), (0.08, 2.6, 0), (-0.08, 3.8, 0), (0, 5.08, 0)], 0.17, 0.14)
    for y in (2.2, 3.2, 4.3):
        x.b('REDD', -0.21, 0.21, y - 0.05, y + 0.05, -0.21, 0.21)
    sprigs(x)

def stem_galaxy(x):
    x.cyl('VIOLETD', (0, 3.25, 0), 0.2, 3.6)
    N = 34
    for i in range(N + 1):
        t = i / N; y = 1.45 + 3.55 * t; ang = t * 2 * math.pi * 1.25
        for j, ph in enumerate((0, math.pi)):
            p = (0.24 * math.cos(ang + ph), y, 0.24 * math.sin(ang + ph))
            x.bc('NAVY' if j else 'VIOLET', p, 0.17 - 0.03 * t)
            if i % 4 == 2: x.bc('G_CYAN', (0.4 * math.cos(ang + ph), y, 0.4 * math.sin(ang + ph)), 0.05)
    x.cyl('NAVY', (0, 5.0, 0), 0.36, 0.2)
    for a in range(3):
        f = x.sub(Ry(a * 2 * math.pi / 3 + 1.2))
        f.chainc('VIOLET', [(0.3, 1.6, 0), (0.55, 1.52, 0), (0.8, 1.5, 0)], 0.1, 0.07)
        f.bc('G_CYAN', (0.82, 1.56, 0), 0.05)

def stem_fire(x):
    x.chainc('REDD', [(0, 1.42, 0), (0.06, 2.6, 0), (-0.06, 3.8, 0), (0, 5.08, 0)], 0.19, 0.15)
    for y in (2.0, 2.8, 3.6, 4.4):
        x.cyl('GOLDC', (0, y, 0), 0.24, 0.08)
    for i in range(14):
        t = i / 14; y = 1.7 + 3.2 * t; a = t * 2 * math.pi * 1.5
        x.bc('G_FIRE', (0.18 * math.cos(a), y, 0.18 * math.sin(a)), 0.045)
    for (a, y) in ((0.5, 2.4), (2.6, 3.2), (4.4, 4.0)):
        f = x.sub(Ry(a)); f.taper('ORANGE', (0.12, y, 0), (0.42, y + 0.2, 0), 0.1, 0.01)

# ------------------------------------------------------------------ LEAVES
def leaves_daisy(x):
    for (yaw, y, L) in ((-30, 2.45, 1.6), (150, 2.75, 1.5), (60, 3.3, 1.3), (-125, 3.7, 1.2)):
        vleaf(x, 'GREEN2', D(yaw), (0, y, 0), L, 0.6, rise=0.55, droop=0.7, rib='GREEN')

def leaves_tulip(x):
    sh = lambda t: 0.75 if t < 0.7 else max(0.2, 0.75 * (1 - t) / 0.3)
    for (yaw, y, L, p) in ((-15, 2.35, 2.3, 62), (165, 2.45, 2.2, 58), (80, 2.9, 1.6, 50)):
        vleaf(x, 'GREEN', D(yaw), (0, y, 0), L, 0.75, rise=0.0, droop=0.9, n=8, pitch=D(p), rib='GREEN2', shape=sh)

def leaves_apple(x):
    for i, (yaw, y, L) in enumerate(((20, 2.7, 1.35), (200, 3.15, 1.45), (-80, 3.65, 1.15), (110, 4.15, 1.25))):
        f = x.sub(Ry(D(yaw)), (0, y, 0))
        f.chainc('BARK', [(0.15, 0, 0), (L * 0.5, 0.3, 0), (L, 0.5, 0)], 0.09, 0.07)
        c = (L, 0.72, 0)
        f.bc('GREEN', c, 0.3)
        for j, (dx, dy, dz) in enumerate(((0.36, -0.05, 0), (-0.3, 0.0, 0.1), (0, -0.04, 0.36), (0.05, 0.0, -0.34), (0.04, 0.32, 0.02))):
            f.bc(('GREEN2', 'GREEND', 'GREEN2', 'GREEN', 'GREEN2')[(j + i) % 5], (c[0] + dx, c[1] + dy, c[2] + dz), 0.22)
        if i % 2 == 0:
            f.bc('PINKL', (c[0] + 0.1, c[1] + 0.32, c[2] + 0.3), (0.12, 0.05, 0.12)); f.bc('YELLOW', (c[0] + 0.1, c[1] + 0.37, c[2] + 0.3), 0.05)

def cactus_col(x, k, c, r, h, spines=True):
    x.cyl(k, (c[0], c[1] + h / 2, c[2]), r, h)
    x.cyl(k, (c[0], c[1] + h + 0.08, c[2]), r, 0.16, r2=r * 0.6)
    for a in range(8):
        f = x.sub(Ry(a * math.pi / 4), c)
        f.st('CACTD', (r * 0.92, 0.05, 0), (r * 0.92, h, 0), 0.1, 0.12, up=(1, 0, 0))
        if spines and a % 2 == 0:
            for y in [0.25 + 0.45 * i for i in range(int(h / 0.45))]:
                f.taper('WHITE', (r * 0.9, y, 0), (r + 0.18, y + 0.06, 0), 0.045, 0.01)

def leaves_cactus(x):
    for sx, y, h, reach in ((1, 2.5, 1.7, 1.35), (-1, 3.15, 1.25, 1.15)):
        x.b('CACT', min(sx * 0.3, sx * reach), max(sx * 0.3, sx * reach), y - 0.3, y + 0.3, -0.3, 0.3)
        x.b('CACTD', min(sx * 0.4, sx * (reach - 0.2)), max(sx * 0.4, sx * (reach - 0.2)), y + 0.28, y + 0.36, -0.06, 0.06)
        for u in (0.6, 0.95):
            x.taper('WHITE', (sx * u, y, 0.28), (sx * u, y + 0.04, 0.48), 0.045, 0.01)
            x.taper('WHITE', (sx * u, y - 0.28, 0), (sx * u, y - 0.48, 0.04), 0.045, 0.01)
        cactus_col(x, 'CACT', (sx * reach, y - 0.25, 0), 0.34, h)
    x.bc('PINK', (1.35, 2.25 + 1.7 + 0.26, 0), (0.14, 0.1, 0.14))
    x.bc('YELLOW', (1.35, 2.25 + 1.7 + 0.37, 0), 0.06)
    x.ball('CACT2', (0.38, 2.55, 0.5), (0.36, 0.34, 0.22))
    for (dx, dy) in ((0.2, 0.15), (-0.15, 0.05), (0.05, -0.2)):
        x.taper('WHITE', (0.38 + dx, 2.55 + dy, 0.65), (0.38 + dx * 1.3, 2.55 + dy * 1.3, 0.85), 0.04, 0.01)

def leaves_mush(x):
    for i, (yaw, y, L, s, cap) in enumerate(((-40, 2.55, 0.95, 0.55, 'MUSH2'), (150, 3.25, 0.85, 0.5, 'MUSH'), (35, 3.95, 0.75, 0.42, 'MUSH2'), (-130, 4.4, 0.6, 0.32, 'MUSH'))):
        f = x.sub(Ry(D(yaw)), (0, y, 0))
        f.chainc('STALK', [(0.3, 0, 0), (L * 0.7, 0.12, 0), (L, 0.45, 0)], 0.1, 0.08)
        f.cyl('G_CYAN', (L, 0.5, 0), s * 0.82, 0.09, n=8)
        f.cyl(cap, (L, 0.62, 0), s, 0.16, n=8)
        f.cyl(cap, (L, 0.76, 0), s * 0.72, 0.14, n=8)
        f.cyl(cap, (L, 0.88, 0), s * 0.38, 0.12, n=8)
        for a in range(4):
            aa = a * math.pi / 2 + 0.4
            f.bc('G_CYAN', (L + s * 0.86 * math.cos(aa), 0.7, s * 0.86 * math.sin(aa)), 0.06)
        f.bc('G_CYAN', (L, 0.95, 0), 0.05)
    for a in range(5):
        f = x.sub(Ry(a * 1.3)); f.bc('GREEN2', (0.45, 2.35 + 0.05 * a, 0), (0.1, 0.07, 0.14))

def leaves_flytrap(x):
    specs = ((-35, 2.45, 1.75, True), (145, 2.7, 1.7, False), (55, 3.25, 1.5, True), (-115, 3.55, 1.45, False), (100, 4.1, 1.1, False))
    for (yaw, y, L, tr) in specs:
        rise, droop = 0.55, 0.85
        f = vleaf(x, 'GREEN2', D(yaw), (0, y, 0), L, 0.95, rise=rise, droop=droop, rib='GREEN', tipk='RED', n=6, th=0.14)
        if tr:
            mini_trap(f, (0.15 + L + 0.2, rise - droop + 0.22, 0), 0.75)

def leaves_galaxy(x):
    rnd = random.Random(5)
    for k in range(6):
        yaw = k * 60 + 15; y = 2.4 + 0.42 * k
        f = x.sub(Ry(D(yaw)), (0, y, 0))
        f.chainc('VIOLETD', [(0.2, 0, 0), (0.75, 0.25, 0), (1.25, 0.45, 0)], 0.1, 0.07)
        h = f.sub(Rz(D(35)), (1.3, 0.5, 0))
        for j in range(5):
            vleaf(h, 'VIOLET' if j % 2 else 'NAVY', 2 * math.pi * j / 5 + 0.3, (0, 0, 0), 0.8, 0.5, rise=0.15, droop=0.05, th=0.11, n=4, r0=0.1, rib='G_CYAN')
        h.bc('G_PINK' if k % 2 else 'G_CYAN', (0, 0.06, 0), 0.11)
        for j in range(2):
            f.bc(rnd.choice(('G_WHITE', 'G_CYAN', 'G_PINK')), (1.0 + rnd.random() * 0.8, 0.9 + rnd.random() * 0.4, rnd.uniform(-0.4, 0.4)), 0.05)

def leaves_fire(x):
    # two flame wings (phoenix silhouette) fanned in the x-y plane + two low leaves
    for side in (1, -1):
        by = 0 if side > 0 else 180
        for j, (p, L) in enumerate(((-15, 1.55), (0, 1.95), (14, 2.2), (27, 2.1), (40, 1.75))):
            leaf2(x, 'RED', 'ORANGE', D(by + side * 12), (side * 0.12, 3.65 + 0.05 * j, -0.12 - 0.02 * j), L, 0.8, rise=0.0, droop=-0.15,
                  pitch=D(p), rib='G_FIRE', tipk='G_YEL', n=7, th=0.17, w2=0.5)
        x.bc('GOLDC', (side * 0.22, 3.7, -0.1), (0.12, 0.2, 0.15))
    for yaw in (-60, -120):
        leaf2(x, 'RED', 'ORANGE', D(yaw), (0, 2.45, 0), 1.3, 0.7, rise=0.6, droop=0.2, pitch=D(5), rib='G_FIRE', tipk='G_YEL', n=6)

# ------------------------------------------------------------------ BLOOMS
def bloom_daisy(x):
    x.cyl('GREEN', (0, 5.12, 0), 0.16, 0.3, r2=0.24)
    x.chainc('GREEN', [(0, 5.1, 0), (0, 5.45, -0.05), (0, 5.72, -0.12)], 0.12, 0.12)
    h = x.sub(Rx(D(30)), (0, 5.95, 0))
    h.cyl('GREEND', (0, -0.14, 0), 0.42, 0.18)
    sh = lambda t: 0.8 if t < 0.75 else 0.5
    for i in range(12):
        vleaf(h, 'WHITE', 2 * math.pi * i / 12, (0, 0, 0), 1.2, 0.44, rise=0.22, droop=0.1, th=0.1, n=5, r0=0.3, shape=sh)
        vleaf(h, 'CREAM', 2 * math.pi * (i + 0.5) / 12, (0, -0.09, 0), 1.0, 0.36, rise=0.15, droop=0.12, th=0.08, n=4, r0=0.3, shape=sh)
    h.cyl('YELLOW', (0, 0.1, 0), 0.56, 0.2); h.cyl('YELLOW', (0, 0.26, 0), 0.4, 0.14); h.cyl('ORANGE', (0, 0.36, 0), 0.2, 0.08)
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2
        h.bc('ORANGE', (0.48 * math.cos(a), 0.2, 0.48 * math.sin(a)), 0.045)

def bloom_tulip(x):
    x.cyl('GREEN', (0, 5.12, 0), 0.16, 0.3, r2=0.4)
    x.cyl('GREEN', (0, 5.3, 0), 0.42, 0.12)
    for i in range(3):
        f = x.sub(Ry(D(i * 120 + 30)), (0, 5.24, 0)).sub(Rz(D(-10)), (0.48, 0, 0))
        cup_petal(f, 'RED', 2.1, 1.2, 0.26, stripe='REDL', tipk='REDL')
    for i in range(3):
        f = x.sub(Ry(D(i * 120 + 90)), (0, 5.3, 0)).sub(Rz(D(-6)), (0.3, 0, 0))
        cup_petal(f, 'PINK', 1.85, 1.0, 0.22)
    for a in range(5):
        aa = a * 2 * math.pi / 5
        x.st('GREEND', (0, 5.36, 0), (0.15 * math.cos(aa), 6.2, 0.15 * math.sin(aa)), 0.05)
        x.bc('YELLOW', (0.15 * math.cos(aa), 6.25, 0.15 * math.sin(aa)), 0.07)

def bloom_apple(x):
    for a in range(3):
        f = x.sub(Ry(a * 2.1)); f.chainc('BARK', [(0, 5.0, 0), (0.4, 5.4, 0), (0.7, 5.8, 0)], 0.12, 0.09)
    c = (0, 6.42, 0)
    vcrown(x, c, 1.75, 0.42, ('GREEN', 'GREEN2', 'GREEN', 'GREEND'), 3, sy=0.8)
    rnd = random.Random(7)
    for (az, el) in ((-0.3, 0.1), (0.5, -0.25), (1.1, 0.35), (-1.0, -0.15), (0.05, 0.55), (2.2, 0.0), (-2.0, 0.3), (1.8, -0.4)):
        d = Vector((math.sin(az) * math.cos(el), math.sin(el) * 0.8, math.cos(az) * math.cos(el)))
        p = Vector(c) + d * 1.72
        x.ball('RED', tuple(p), 0.25)
        x.bc('REDL', tuple(p + Vector((-0.08, 0.1, 0.18))), 0.05)
        x.st('BARKD', tuple(p + Vector((0, 0.2, 0))), tuple(p + Vector((0.03, 0.36, 0))), 0.04)
        x.bc('GREEN2', tuple(p + Vector((0.1, 0.36, 0))), (0.09, 0.03, 0.06))

def bloom_cactus(x):
    x.cyl('CACTD', (0, 5.12, 0), 0.34, 0.24)
    f = x.sub(Rx(D(18)), (0, 5.3, 0.05)); flower(f, 'PINK', 'PINKL', n=10, L=1.05, W=0.46, cup=0.5, kp2='PINKL')
    f = x.sub(Rz(D(-40)), (0.62, 5.28, -0.2)); flower(f, 'ORANGE', 'YELLOW', n=7, L=0.55, W=0.36, cup=0.3, kp2='YELLOW')
    x.cyl('PINK', (-0.55, 5.3, -0.1), 0.2, 0.3, r2=0.13)
    x.cyl('PINKL', (-0.55, 5.52, -0.1), 0.13, 0.16, r2=0.05)
    x.ball('REDD', (-0.3, 5.22, 0.45), (0.16, 0.2, 0.16))

def bloom_mush(x):
    x.cyl('STALK', (0, 5.25, 0), 0.34, 0.5)
    x.cyl('G_CYAN', (0, 5.47, 0), 1.6, 0.08, n=12)
    for i in range(24):
        f = x.sub(Ry(2 * math.pi * i / 24)); f.b('MUSHD', 0.35, 1.72, 5.38, 5.52, -0.04, 0.04)
    tiers = ((5.65, 1.92, 'MUSH'), (5.95, 1.76, 'MUSH'), (6.25, 1.46, 'MUSH2'), (6.55, 1.06, 'MUSH2'), (6.82, 0.62, 'MUSH'))
    for (y, r, k) in tiers: x.cyl(k, (0, y, 0), r, 0.3 if y < 6.8 else 0.24, n=12)
    for j, (y, r, s, n) in enumerate(((6.1, 1.6, 0.09, 10), (6.4, 1.25, 0.11, 7), (6.7, 0.85, 0.1, 5))):
        for i in range(n):
            a = 2 * math.pi * i / n + j * 0.5
            x.bc('G_CYAN' if (i + j) % 3 else 'G_MINT', (r * math.cos(a), y + 0.02, r * math.sin(a)), (s, s * 0.8, s))
    for i in range(12):
        a = 2 * math.pi * i / 12 + math.pi / 12 * (i % 2)
        if i % 2: x.sub(Ry(-a)).b('G_CYAN', 1.84, 1.9, 5.58, 5.72, -0.12, 0.12)
    x.bc('G_CYAN', (0, 6.97, 0), (0.18, 0.06, 0.18))

def trap_lobe(x, M, s, glow='G_LIME'):
    f = x.sub(M)
    L, W, n = 1.5 * s, 1.6 * s, 7
    cup = 0.2 * s; wt = 0.17 * s
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; tc = (t0 + t1) / 2
        w = W / 2 * max(0.22, math.sqrt(max(0.0, 1 - (2 * tc - 1) ** 2)))
        u0 = -0.1 + L * t0 - 0.02; u1 = -0.1 + L * t1 + 0.02
        f.b('GREEN2', u0, u1, -0.09, 0.09, -w, w)
        for sv in (-1, 1):
            f.b('GREEN2', u0, u1, 0.0, 0.09 + cup, sv * (w - wt), sv * w)
            uc = (u0 + u1) / 2
            f.taper('WHITE', (uc, 0.06 + cup, sv * (w - wt * 0.5)), (uc + 0.03, 0.09 + cup + 0.5 * s, sv * (w + 0.1 * s)), 0.1 * s, 0.012)
        f.b('PINK', u0, u1, 0.05, 0.13, -(w - wt * 0.8), w - wt * 0.8)
        if i in (2, 4): f.b('RED', u0 + 0.05, u1 - 0.05, -0.13, -0.05, -w * 0.5, w * 0.5)
    f.b('GREEN2', L - 0.2, L - 0.08, 0.0, 0.09 + cup, -W * 0.18, W * 0.18)
    for (u, v) in ((0.35, 0.2), (0.7, -0.25), (0.95, 0.15)):
        f.bc(glow, (u * s, 0.16, v * s), 0.06)
    f.b('REDD', -0.2, 0.12, -0.14, 0.14, -0.25 * s, 0.25 * s)

def bloom_flytrap(x, s=1.25, opn=62, side=True):
    x.chainc('GREEN', [(0, 4.98, 0), (0, 5.3, -0.12), (0, 5.45, -0.3)], 0.15, 0.15)
    hinge = Vector((0, 5.5, -0.35))
    base = Ry(D(-90))
    trap_lobe(x.sub(None, hinge), base @ Rz(D(-4)), s)
    trap_lobe(x.sub(None, hinge + Vector((0, 0.06, 0))), base @ Rz(D(opn)) @ FLIP, s)
    if side:
        x.chainc('GREEN', [(0.1, 5.0, 0), (0.6, 5.6, -0.2), (0.95, 6.1, -0.4)], 0.09, 0.08)
        mini_trap(x, (1.05, 6.3, -0.4), 0.9, tilt=-10)
        x.chainc('GREEN', [(-0.1, 5.0, 0), (-0.55, 5.4, 0.1), (-0.85, 5.6, 0.2)], 0.08, 0.07)
        mini_trap(x, (-0.95, 5.75, 0.25), 0.65, seam='G_LIME', tilt=-30)

def bloom_galaxy(x):
    x.cyl('NAVY', (0, 5.1, 0), 0.4, 0.25)
    c = (0, 6.35, 0)
    vcrown(x, c, 1.62, 0.44, ('NAVY', 'VIOLET', 'VIOLETD', 'NAVY'), 11, glow=('G_VIOLET', 'G_CYAN', 'G_PINK'), gp=0.12, sy=0.86, fill='VIOLETD')
    for (az, el) in ((-0.35, 0.05), (0.55, -0.3), (0.2, 0.5), (-1.2, -0.2), (1.35, 0.25)):
        d = Vector((math.sin(az) * math.cos(el), math.sin(el) * 0.86, math.cos(az) * math.cos(el)))
        p = Vector(c) + d * 1.72
        x.star('G_YEL', tuple(p), 0.26, th=0.08, M=Ry(az))
    r = x.sub(Rx(D(14)), c).sub(Rz(D(-16)))
    r.ring('G_CYAN', (0, 0, 0), 1.86, 1.97, 0.07, n=24)
    r.ball('PINK', (1.92 * math.cos(0.6), 0, 1.92 * math.sin(0.6)), 0.16)
    r.ball('G_PINK', (1.92 * math.cos(3.6), 0, 1.92 * math.sin(3.6)), 0.12)
    x.star('G_YEL', (0, 7.55, 0.1), 0.3, th=0.1)
    rnd = random.Random(4)
    for i in range(10):
        a = rnd.random() * 6.28; rr = rnd.uniform(1.75, 1.98); y = rnd.uniform(5.4, 7.6)
        x.bc(rnd.choice(('G_WHITE', 'G_CYAN', 'G_PINK')), (rr * math.cos(a), y, rr * math.sin(a)), 0.045)

def bloom_phoenix(x):
    x.cyl('REDD', (0, 5.1, 0), 0.22, 0.25, r2=0.45)
    x.cyl('GOLDC', (0, 5.3, 0), 0.5, 0.14)
    # tail plumes behind (phoenix silhouette)
    for sx, yaw in ((1, 125), (-1, 55), (0, 90)):
        vleaf(x, 'RED', D(yaw), (0, 5.5, -0.2), 1.75 if sx else 1.95, 0.55, rise=0.0, droop=-0.9, n=8, pitch=D(55), rib='G_YEL', tipk='G_FIRE', r0=0.2)
    h = x.sub(Rx(D(16)), (0, 5.45, 0.05))
    for i in range(8):
        vleaf(h, 'RED', 2 * math.pi * i / 8, (0, 0, 0), 1.6, 0.95, rise=0.55, droop=0.05, th=0.13, n=7, r0=0.3, rib='G_FIRE', tipk='ORANGE', pitch=D(6))
    for i in range(8):
        vleaf(h, 'ORANGE', 2 * math.pi * (i + 0.5) / 8, (0, 0.1, 0), 1.25, 0.75, rise=0.6, droop=0.05, th=0.11, n=5, r0=0.25, rib='G_YEL', tipk='YELLOW', pitch=D(28))
    for i in range(6):
        vleaf(h, 'G_FIRE', 2 * math.pi * (i + 0.25) / 6, (0, 0.2, 0), 0.85, 0.5, rise=0.4, droop=0.0, th=0.09, n=4, r0=0.18, pitch=D(52))
    h.cyl('GOLDC', (0, 0.12, 0), 0.34, 0.2)
    flame(x.g, h.P((0, 0.2, 0)), 1.5, 0.75, kinds=('G_FIRE', 'G_ORANGE', 'G_YEL'), licks=True)
    rnd = random.Random(9)
    for i in range(9):
        a = rnd.random() * 6.28; rr = rnd.uniform(1.3, 1.85); y = rnd.uniform(6.2, 7.6)
        p = Vector((rr * math.cos(a), y, rr * math.sin(a)))
        x.shard(rnd.choice(('G_YEL', 'G_FIRE')), tuple(p - Vector((0, 0.12, 0))), tuple(p + Vector((0, 0.12, 0))), 0.07, n=4, tip=0.5, btip=0.5)

# ------------------------------------------------------------------ SEEDS (display: base y=0, ~1.6-1.9 tall)
def seed_plain(f):
    f.ball('BROWN', (0, 0.72, 0), (0.5, 0.7, 0.45))
    f.taper('BROWN', (0, 1.05, 0), (0, 1.62, 0), 0.5, 0.06)
    f.ball('BROWNL', (-0.2, 0.95, 0.3), (0.1, 0.18, 0.1))
    f.bc('BROWND', (0, 0.05, 0), (0.14, 0.06, 0.14))
    f.b('BROWND', -0.03, 0.03, 0.25, 1.3, 0.38, 0.45)

def seed_sunflower(f):
    f.ball('SEEDK', (0, 0.72, 0), (0.44, 0.72, 0.28))
    f.taper('SEEDK', (0, 1.1, 0), (0, 1.7, 0), 0.42, 0.06)
    for xo in (-0.24, 0.0, 0.24):
        for y in [0.12 + 0.1 * i for i in range(12)]:
            q = 1 - (xo / 0.44) ** 2 - ((y - 0.72) / 0.72) ** 2
            if q <= 0.02: continue
            zf = 0.28 * math.sqrt(q)
            for sz in (1, -1): f.b('SEEDW', xo - 0.045, xo + 0.045, y - 0.055, y + 0.055, sz * (zf - 0.05), sz * (zf + 0.03))
    f.b('SEEDW', -0.035, 0.035, 1.1, 1.5, -0.2, 0.2)

def seed_bean(f):
    f.ball('BEAN', (-0.18, 0.72, 0), (0.42, 0.62, 0.38))
    f.ball('BEAN', (0.2, 0.62, 0), (0.4, 0.56, 0.36))
    f.ball('BEAN2', (0.02, 0.66, 0.05), (0.3, 0.4, 0.36))
    pts = [(-0.42, 0.95, 0.33), (-0.2, 0.62, 0.42), (0.05, 0.5, 0.42), (0.35, 0.55, 0.36)]
    f.chainc('G_LIME', pts, 0.05, 0.05)
    f.chainc('GREEN2', [(-0.2, 1.25, 0), (0.0, 1.5, 0.05), (0.2, 1.72, 0.05), (0.05, 1.9, 0.08), (-0.12, 1.84, 0.1)], 0.07, 0.05)
    vleaf(f, 'G_LIME', D(-20), (0.1, 1.62, 0.05), 0.42, 0.36, rise=0.15, droop=0.1, th=0.07, n=3, r0=0.05)
    for p in ((0.55, 1.2, 0.2), (-0.6, 1.4, 0.1), (0.35, 1.55, -0.2)): f.bc('G_LIME', p, 0.04)

def seed_crystal(f):
    f.cyl('STONED', (0, 0.08, 0), 0.6, 0.16)
    f.cyl('GOLDC', (0, 0.2, 0), 0.52, 0.08)
    for i in range(6):
        a = 2 * math.pi * i / 6 + math.pi / 6
        f.st('GOLDC', (0.46 * math.cos(a), 0.22, 0.46 * math.sin(a)), (0.46 * math.cos(a), 1.56, 0.46 * math.sin(a)), 0.07, 0.07)
    f.ring('GOLDC', (0, 0.9, 0), 0.44, 0.52, 0.06, n=6)
    f.cyl('GOLDC', (0, 1.6, 0), 0.52, 0.1, n=6)
    f.cyl('GOLDD', (0, 1.73, 0), 0.26, 0.16, r2=0.1, n=6)
    f.ball('G_CYAN', (0, 1.88, 0), 0.08, n=6)
    f.shard('G_CYAN', (0, 0.24, 0), (0, 1.42, 0), 0.17, n=6, tip=0.35)
    f.shard('G_MINT', (0.05, 0.24, 0.05), (0.28, 0.85, 0.12), 0.09, n=5, tip=0.4)
    f.shard('G_ICE', (-0.05, 0.24, 0.0), (-0.26, 1.0, -0.08), 0.1, n=5, tip=0.4)

def seed_cosmic(f):
    f.cyl('NAVY', (0, 0.06, 0), 0.42, 0.12)
    f.ring('G_VIOLET', (0, 0.14, 0), 0.25, 0.34, 0.04)
    f.ball('VIOLETD', (0, 1.0, 0), 0.46)
    f.ball('VIOLET', (0.15, 1.12, 0.2), (0.3, 0.26, 0.3))
    f.ball('NAVY', (-0.18, 0.88, 0.16), (0.28, 0.24, 0.3))
    rnd = random.Random(2)
    for i in range(10):
        a = rnd.random() * 6.28; e = rnd.uniform(-1.0, 1.0)
        d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
        f.bc('G_WHITE' if i % 3 else 'G_PINK', tuple(Vector((0, 1.0, 0)) + d * 0.46), 0.04)
    r1 = f.sub(Rx(D(70)) @ Rz(D(20)), (0, 1.0, 0)); r1.ring('G_CYAN', (0, 0, 0), 0.68, 0.78, 0.05, n=16)
    r1.ball('PINKL', (0.73, 0, 0), 0.09, n=6)
    r2 = f.sub(Rx(D(105)) @ Rz(D(-35)), (0, 1.0, 0)); r2.ring('G_PINK', (0, 0, 0), 0.84, 0.9, 0.04, n=16)
    for p in ((0.75, 1.65, 0.1), (-0.7, 1.5, -0.1), (0.55, 0.45, 0.3), (-0.45, 1.85, 0.2)):
        f.star('G_YEL', p, 0.12, th=0.04)
    f.bc('G_VIOLET', (0, 0.4, 0), 0.05); f.bc('G_VIOLET', (0, 0.28, 0), 0.035)

SEEDS = [seed_plain, seed_sunflower, seed_bean, seed_crystal, seed_cosmic]
SEEDGLOW = ['G_SOFT', 'G_YEL', 'G_LIME', 'G_CYAN', 'G_VIOLET']

def seed_soil(x, tier, sc=0.38, pos=SP):
    f = x.sub(Ry(D(25)), (pos[0], pos[1] - 0.16, pos[2]), sc)
    SEEDS[tier](f)
    x.ring(SEEDGLOW[tier], (pos[0], 1.5, pos[2]), 0.27, 0.36, 0.06, n=8)
    for a in range(4):
        x.bc(SEEDGLOW[tier], (pos[0] + 0.5 * math.cos(a * 1.57 + 0.4), 1.52, pos[2] + 0.42 * math.sin(a * 1.57 + 0.4)), 0.035)

def stand(f):
    f.cyl('STONE', (0, 0.15, 0), 0.8, 0.3)
    f.cyl('STONEL', (0, 0.34, 0), 0.68, 0.08)

# ------------------------------------------------------------------ catalogue
PLANTS = {
 'daisy':   dict(pot=pot_clay, stem=stem_daisy, leaves=leaves_daisy, bloom=bloom_daisy, seed=0, rank='common'),
 'tulip':   dict(pot=pot_tin, stem=stem_tulip, leaves=leaves_tulip, bloom=bloom_tulip, seed=1, rank='common'),
 'apple':   dict(pot=pot_crate, stem=stem_trunk, leaves=leaves_apple, bloom=bloom_apple, seed=0, rank='common'),
 'cactus':  dict(pot=lambda x: pot_ceramic(x, 'CERO', 'CERT', 'CERT2'), stem=stem_cactus, leaves=leaves_cactus, bloom=bloom_cactus, seed=2, rank='mid'),
 'mushroom':dict(pot=lambda x: pot_ceramic(x, 'CERP', 'CERM', 'CERP2'), stem=stem_mush, leaves=leaves_mush, bloom=bloom_mush, seed=3, rank='mid'),
 'flytrap': dict(pot=lambda x: pot_ceramic(x, 'CERW', 'CERB', 'CERB2'), stem=stem_flytrap, leaves=leaves_flytrap, bloom=bloom_flytrap, seed=2, rank='mid'),
 'galaxy':  dict(pot=pot_float, stem=stem_galaxy, leaves=leaves_galaxy, bloom=bloom_galaxy, seed=4, rank='wow'),
 'phoenix': dict(pot=pot_urn, stem=stem_fire, leaves=leaves_fire, bloom=bloom_phoenix, seed=3, rank='wow'),
}
ORDER = ['daisy', 'tulip', 'apple', 'cactus', 'mushroom', 'flytrap', 'galaxy', 'phoenix']

# ------------------------------------------------------------------ materials
STUD = {
 'SOIL': (0.2, 0.11, 0.06), 'SOIL2': (0.38, 0.25, 0.14), 'SOILR': (0.25, 0.08, 0.05), 'SOILV': (0.12, 0.06, 0.2),
 'CLAY': (0.85, 0.4, 0.2), 'CLAYD': (0.58, 0.24, 0.11), 'CLAYL': (0.96, 0.58, 0.34),
 'TIN': (0.3, 0.62, 0.9), 'TIND': (0.13, 0.32, 0.6), 'TINL': (0.55, 0.8, 1.0), 'NAIL': (0.15, 0.15, 0.17),
 'WOOD': (0.68, 0.45, 0.22), 'WOOD2': (0.58, 0.36, 0.17), 'WOODD': (0.36, 0.21, 0.09),
 'CERW': (0.96, 0.94, 0.88), 'CERB': (0.12, 0.38, 0.9), 'CERB2': (0.08, 0.2, 0.55), 'CERO': (0.95, 0.55, 0.2), 'CERT': (0.08, 0.72, 0.68), 'CERT2': (0.05, 0.42, 0.45),
 'CERP': (0.4, 0.14, 0.55), 'CERP2': (0.2, 0.06, 0.3), 'CERM': (0.45, 0.95, 0.75),
 'STONE': (0.5, 0.48, 0.5), 'STONED': (0.27, 0.26, 0.3), 'STONEL': (0.7, 0.69, 0.7),
 'GREEN': (0.17, 0.6, 0.14), 'GREEN2': (0.42, 0.85, 0.22), 'GREEND': (0.07, 0.34, 0.08),
 'WHITE': (0.97, 0.97, 0.95), 'CREAM': (1.0, 0.9, 0.7), 'YELLOW': (1.0, 0.78, 0.08), 'ORANGE': (1.0, 0.45, 0.04),
 'RED': (0.88, 0.07, 0.08), 'REDD': (0.5, 0.03, 0.05), 'REDL': (1.0, 0.35, 0.3), 'PINK': (1.0, 0.42, 0.62), 'PINKL': (1.0, 0.72, 0.82),
 'BARK': (0.46, 0.28, 0.13), 'BARK2': (0.4, 0.24, 0.11), 'BARKD': (0.25, 0.14, 0.07),
 'CACT': (0.24, 0.6, 0.3), 'CACT2': (0.36, 0.7, 0.32), 'CACTD': (0.1, 0.38, 0.18),
 'MUSH': (0.55, 0.15, 0.78), 'MUSH2': (0.72, 0.3, 0.9), 'MUSHD': (0.25, 0.05, 0.4), 'STALK': (0.96, 0.9, 0.78),
 'NAVY': (0.06, 0.08, 0.32), 'VIOLET': (0.32, 0.1, 0.6), 'VIOLETD': (0.14, 0.05, 0.3), 'DARK': (0.04, 0.04, 0.05),
 'GOLDC': (1.0, 0.7, 0.1), 'GOLDD': (0.75, 0.42, 0.05),
 'BROWN': (0.55, 0.33, 0.15), 'BROWNL': (0.75, 0.52, 0.28), 'BROWND': (0.32, 0.18, 0.07),
 'SEEDK': (0.1, 0.1, 0.12), 'SEEDW': (0.92, 0.92, 0.88), 'BEAN': (0.36, 0.72, 0.2), 'BEAN2': (0.5, 0.85, 0.3),
}
GLOW = {'G_CYAN': ((0.1, 0.85, 1.0), 4.0), 'G_PINK': ((1.0, 0.25, 0.7), 3.5), 'G_FIRE': ((1.0, 0.3, 0.02), 5.0), 'G_ORANGE': ((1.0, 0.55, 0.05), 5.0),
        'G_YEL': ((1.0, 0.85, 0.2), 4.5), 'G_VIOLET': ((0.65, 0.2, 1.0), 4.0), 'G_LIME': ((0.5, 1.0, 0.1), 3.5), 'G_WHITE': ((1, 1, 1), 4.0),
        'G_MINT': ((0.3, 1.0, 0.7), 3.5), 'G_ICE': ((0.6, 0.9, 1.0), 4.0), 'G_SOFT': ((1.0, 0.95, 0.6), 2.5)}

def mat(kind):
    n = 'p_' + kind; m = bpy.data.materials.get(n)
    if m: return m
    if kind in GLOW:
        c, s = GLOW[kind]; m = bpy.data.materials.new(n); m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = s
        return m
    c = STUD[kind]; m = bpy.data.materials['x_GRASS'].copy(); m.name = n
    m.node_tree.nodes['Mix'].inputs[6].default_value = (*c, 1); return m

# ------------------------------------------------------------------ build
def clear(tag):
    for o in list(bpy.data.objects):
        if o.get('mset') == tag: bpy.data.objects.remove(o, do_unlink=True)

def build_part(fn, name, part, slot, loc, mset, rotz=0.0):
    p, g = make(name); x = X(g); fn(x); out = []
    for o in realize(p):
        o['part'] = part; o['slot'] = slot; o['mset'] = mset
        o.data.materials.clear(); o.data.materials.append(mat(o['kind']))
        o.location = loc; o.rotation_euler = (0, 0, rotz); out.append(o)
    return out

def build_plant(spec, loc, mset, rotz=0.0):
    # spec: {'pot': plant, 'stem': plant, 'leaves': plant, 'bloom': plant, 'seed': tier}
    clear(mset); out = []
    for slot in ('pot', 'stem', 'leaves', 'bloom'):
        pl = spec[slot]; out += build_part(PLANTS[pl][slot], '%s_%s_%s' % (mset, pl, slot), pl, slot, loc, mset, rotz)
    t = spec['seed']; out += build_part(lambda x: seed_soil(x, t), '%s_seed%d' % (mset, t), 'seed_T%d' % t, 'seed', loc, mset, rotz)
    return out

def full(pl): return dict(pot=pl, stem=pl, leaves=pl, bloom=pl, seed=PLANTS[pl]['seed'])

def render(path, loc, target, show, lens=50, res=(1800, 900), samples=20):
    sc = bpy.context.scene
    for o in bpy.data.objects:
        ms = o.get('mset')
        if ms is not None: o.hide_render = ms not in show; o.hide_viewport = ms not in show
    cam = bpy.data.objects.get('cam')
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
