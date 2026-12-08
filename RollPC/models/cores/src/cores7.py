# Core collectibles v1. GAME studs, origin = core centre, front +z, y up. Display size ~2.7 studs.
import math
from lib6 import *

def rotp(p, r):
    x, y, z = p
    for _ in range(r % 4):
        x, z = z, -x
    return (x, y, z)

class G(Bld):
    """Bld + rotated helpers around Y (r * 90 deg)"""
    def br(s, kind, x0, x1, y0, y1, z0, z1, r=0, flat=False):
        pts = [rotp(p, r) for p in bx(x0, x1, y0, y1, z0, z1)]
        xs = [p[0] for p in pts]; zs = [p[2] for p in pts]
        s.b(kind, min(xs), max(xs), y0, y1, min(zs), max(zs), flat=flat)
    def hr(s, kind, pts, r=0, flat=False):
        s.hull(kind, [rotp(p, r) for p in pts], flat=flat)
    def str_(s, kind, a, b, w, t, up=(0, 0, 1), r=0, flat=False):
        s.st(kind, rotp(a, r), rotp(b, r), w, t, rotp(up, r), flat=flat)
    def ring(s, kind, R, w, t, n=8, nodes=None, node_kind=None, rot=0.0):
        """octagonal brick ring in XY plane (axis Z), centred at origin"""
        vs = [(R * math.cos(rot + 2 * math.pi * i / n), R * math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]
        for i in range(n):
            a = vs[i]; b = vs[(i + 1) % n]
            # outer/inner quad of segment
            def off(p, d):
                L = math.hypot(*p); return (p[0] * (L + d) / L, p[1] * (L + d) / L)
            q = [off(a, w / 2), off(b, w / 2), off(a, -w / 2), off(b, -w / 2)]
            s.hull(kind, [(u, v, z) for (u, v) in q for z in (-t / 2, t / 2)])
        if nodes:
            for (u, v) in vs:
                ang = math.atan2(v, u)
                c, sn = math.cos(ang), math.sin(ang)
                h = nodes
                loc = [(-h, -h), (h, -h), (h, h), (-h, h)]
                pts = [(u + c * a - sn * b, v + sn * a + c * b, z) for (a, b) in loc for z in (-t / 2 - 0.04, t / 2 + 0.04)]
                s.hull(node_kind or kind, pts)

def octprism(y0, y1, r0, r1, n=8, rot=math.pi / 8):
    pts = []
    for (y, r) in ((y0, r0), (y1, r1)):
        for i in range(n):
            a = rot + 2 * math.pi * i / n
            pts.append((r * math.cos(a), y, r * math.sin(a)))
    return pts

# ============================================================ 1. BATTERY (common)

def rotA(p, a):
    x, y, z = p; c, s = math.cos(a), math.sin(a)
    return (x * c + z * s, y, -x * s + z * c)

def boxA(g, kind, x0, x1, y0, y1, z0, z1, a, flat=False):
    g.hull(kind, [rotA(p, a) for p in bx(x0, x1, y0, y1, z0, z1)], flat=flat)

def para(g, kind, face, pl, quad, t0, t1, sym=False, flat=False):
    pts = [fp(face, pl, u, v, t0) for (u, v) in quad] + [fp(face, pl, u, v, t1) for (u, v) in quad]
    g.hull(kind, pts, sym=sym, flat=flat)

BOLT = [[(0.12, 0.46), (0.30, 0.46), (0.10, 0.08), (-0.08, 0.08)],
        [(-0.16, 0.14), (0.18, 0.14), (0.18, 0.02), (-0.16, 0.02)],
        [(0.04, 0.08), (0.20, 0.08), (-0.14, -0.46), (-0.22, -0.46)]]

# ============================================================ 1. POWER CELL (battery)
def core_cell():
    p = Part('core_cell'); g = G(p)
    # base + feet
    g.b('Dark', -0.90, 0.90, -1.35, -1.12, -0.70, 0.70)
    for x in (-0.64, -0.21, 0.21, 0.64):
        g.f('Dark', 'F', 0.70, x - 0.15, x + 0.15, -1.31, -1.16, 0, 0.06, flat=True)
        g.f('Dark', 'K', -0.70, x - 0.15, x + 0.15, -1.31, -1.16, 0, 0.06, flat=True)
    g.b('Accent', -0.84, 0.84, -1.12, -1.04, -0.64, 0.64)
    # shell + corner straps
    g.b('Body', -0.78, 0.78, -1.04, 0.70, -0.56, 0.56)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 0.68, sx * 0.84)); z0, z1 = sorted((sz * 0.46, sz * 0.62))
            g.b('Dark', x0, x1, -1.04, 0.70, z0, z1)
            for y in (-0.70, 0.36):
                g.b('Accent', x0 - 0.02, x1 + 0.02, y, y + 0.10, z0 - 0.02, z1 + 0.02)
    # cap
    g.b('Dark', -0.88, 0.88, 0.70, 0.88, -0.68, 0.68)
    g.b('Body', -0.74, 0.74, 0.88, 0.95, -0.54, 0.54)
    g.rivets('Accent', 'F', 0.68, -0.78, 0.78, 0.79, 8, sz=0.08)
    g.rivets('Accent', 'K', -0.68, -0.78, 0.78, 0.79, 8, sz=0.08)
    g.f('Glow', 'F', 0.68, -0.20, 0.20, 0.76, 0.82, 0, 0.03)
    # terminals (+ left big, - right)
    g.b('Accent', -0.54, -0.18, 0.95, 1.06, -0.20, 0.20)
    g.b('Dark', -0.46, -0.26, 1.06, 1.14, -0.12, 0.12)
    g.b('Glow', -0.42, -0.30, 1.14, 1.17, -0.03, 0.03)
    g.b('Glow', -0.39, -0.33, 1.14, 1.17, -0.09, 0.09)
    g.b('Dark', 0.18, 0.54, 0.95, 1.03, -0.20, 0.20)
    g.b('Body', 0.26, 0.46, 1.03, 1.09, -0.12, 0.12)
    g.b('Dark', 0.30, 0.42, 1.09, 1.11, -0.02, 0.02, flat=True)
    # carry handle
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.60, sx * 0.74))
        g.b('Dark', x0, x1, 0.95, 1.24, -0.10, 0.10)
        g.b('Accent', x0 - 0.03, x1 + 0.03, 0.95, 1.03, -0.14, 0.14)
    g.b('Accent', -0.76, 0.76, 1.22, 1.35, -0.12, 0.12)
    g.b('Dark', -0.34, 0.34, 1.20, 1.37, -0.15, 0.15)
    for x in (-0.22, -0.07, 0.08, 0.23):
        g.b('Body', x - 0.03, x + 0.03, 1.20, 1.375, -0.16, 0.16, flat=True)
    # front charge window: frame + 4 cells (top one empty)
    g.f('Dark', 'F', 0.56, -0.58, 0.58, -0.84, 0.60, 0, 0.03, flat=True)
    g.f('Dark', 'F', 0.56, -0.58, 0.58, 0.50, 0.60, 0, 0.11)
    g.f('Dark', 'F', 0.56, -0.58, 0.58, -0.84, -0.74, 0, 0.11)
    g.f('Dark', 'F', 0.56, -0.58, -0.48, -0.74, 0.50, 0, 0.11)
    g.f('Dark', 'F', 0.56, 0.48, 0.58, -0.74, 0.50, 0, 0.11)
    for i, v in enumerate((-0.68, -0.38, -0.08, 0.22)):
        g.f('Glow' if i < 3 else 'Body', 'F', 0.56, -0.42, 0.42, v, v + 0.24, 0, 0.07 if i < 3 else 0.05)
        g.f('Dark', 'F', 0.56, -0.02, 0.02, v + 0.02, v + 0.22, 0, 0.08, flat=True)
    g.rivets('Accent', 'F', 0.67, -0.53, 0.53, 0.55, 2, sz=0.07, t=0.04)
    g.rivets('Accent', 'F', 0.67, -0.53, 0.53, -0.79, 2, sz=0.07, t=0.04)
    # label plate + hazard band
    g.f('Accent', 'F', 0.56, -0.40, 0.40, 0.61, 0.69, 0, 0.05)
    g.hazard('F', 0.56, -0.70, 0.70, -1.00, -0.88, 9)
    # side: bolt emblem on dark plate, vents, clamps
    g.panel('S', 0.78, -0.38, 0.38, -0.04, 0.62, fk='Dark', ik='Dark', d=0.06, rk='Accent', sym=True)
    for q in BOLT:
        para(g, 'Glow', 'S', 0.78, [(u * 0.62, v * 0.55 + 0.29) for (u, v) in q], 0.0, 0.08, sym=True)
    g.vent('S', 0.78, -0.38, 0.38, -0.92, -0.14, 5, sym=True)
    # back: panel + cable port + glow strip
    g.panel('K', -0.56, -0.50, 0.50, -0.70, 0.50, fk='Dark', ik='Body', d=0.07, rk='Accent')
    g.f('Glow', 'K', -0.63, -0.30, 0.30, 0.30, 0.36, 0, 0.03)
    g.f('Dark', 'K', -0.63, -0.16, 0.16, -0.50, -0.20, 0, 0.12)
    g.f('Accent', 'K', -0.75, -0.10, 0.10, -0.44, -0.26, 0, 0.05)
    return p

# ============================================================ 2. FUSION REACTOR (canister + orbit ring)
def core_reactor():
    p = Part('core_reactor'); g = G(p)
    # stepped octagonal caps
    g.hull('Dark', octprism(-1.35, -1.14, 0.98, 0.98))
    g.hull('Body', octprism(-1.14, -0.88, 0.90, 0.90))
    g.hull('Accent', octprism(-1.04, -0.97, 0.94, 0.94))
    g.hull('Dark', octprism(-0.88, -0.80, 0.70, 0.70))
    g.hull('Dark', octprism(0.80, 0.88, 0.70, 0.70))
    g.hull('Body', octprism(0.88, 1.12, 0.90, 0.90))
    g.hull('Accent', octprism(0.97, 1.04, 0.94, 0.94))
    g.hull('Dark', octprism(1.12, 1.20, 0.78, 0.60))
    # cap front details: glow pips + rivets + hazard plate
    for i in range(3):
        x = -0.24 + i * 0.24
        g.f('Glow', 'F', 0.86, x - 0.07, x + 0.07, -1.28, -1.20, 0, 0.03)
        g.f('Glow', 'F', 0.86, x - 0.07, x + 0.07, 0.92, 0.98, 0, 0.03)
    for r in range(4):
        g.br('Dark', -0.28, 0.28, -1.11, -1.06, 0.82, 0.88, r, flat=True)
        g.br('Dark', -0.28, 0.28, 1.06, 1.10, 0.82, 0.88, r, flat=True)
    # top valve: stacked + beacon + spokes
    g.b('Body', -0.36, 0.36, 1.20, 1.26, -0.36, 0.36)
    g.b('Dark', -0.18, 0.18, 1.26, 1.33, -0.18, 0.18)
    g.b('Glow', -0.10, 0.10, 1.26, 1.35, -0.10, 0.10)
    for r in range(4):
        g.br('Accent', -0.05, 0.05, 1.20, 1.29, 0.20, 0.46, r)
    # glow core tube + dark bands + inner rods
    g.hull('Glow', octprism(-0.80, 0.80, 0.42, 0.42))
    for y in (-0.48, 0.0, 0.48):
        g.hull('Dark', octprism(y - 0.05, y + 0.05, 0.47, 0.47))
        g.hull('Accent', octprism(y - 0.02, y + 0.02, 0.50, 0.50))
    # cage posts at diagonals with clamps
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        boxA(g, 'Dark', 0.52, 0.70, -0.82, 0.82, -0.09, 0.09, a)
        for y in (-0.56, 0.56):
            boxA(g, 'Accent', 0.48, 0.76, y - 0.10, y + 0.10, -0.12, 0.12, a)
            boxA(g, 'Glow', 0.76, 0.79, y - 0.04, y + 0.04, -0.05, 0.05, a)
        boxA(g, 'Body', 0.60, 0.74, -0.24, 0.24, -0.11, 0.11, a)
    # ring holders: 4 short arms at y=0 on axes reaching the orbit ring
    for r in range(4):
        g.br('Dark', -0.06, 0.06, -0.05, 0.05, 0.50, 0.86, r)
    # back cable bundle
    g.cable([(-0.30, -0.86, -0.70), (-0.30, -0.40, -0.80), (-0.30, 0.40, -0.80), (-0.30, 0.86, -0.70)], sz=0.10)
    return p

def core_reactor_rings():
    p = Part('core_reactor'); g = G(p)
    g.ring('Ring1', 1.00, 0.16, 0.14, n=12, nodes=0.08, node_kind='Ring1')
    return p

# ============================================================ 3. GYRO CORE (gate + 2 gimbal rings)
def core_gyro():
    p = Part('core_gyro'); g = G(p)
    g.b('Dark', -1.42, 1.42, -1.35, -1.14, -0.72, 0.72)
    g.b('Body', -1.30, 1.30, -1.14, -1.00, -0.60, 0.60)
    g.hazard('F', 0.72, -1.30, 1.30, -1.32, -1.17, 14)
    g.rivets('Accent', 'F', 0.60, -1.15, 1.15, -1.07, 8, sz=0.07)
    for x in (-0.80, 0.80):
        g.b('Dark', x - 0.16, x + 0.16, -1.00, -0.92, 0.10, 0.42)
        g.b('Glow', x - 0.10, x + 0.10, -0.92, -0.89, 0.16, 0.36)
    # emitters top/bottom
    g.b('Dark', -0.26, 0.26, -1.00, -0.86, -0.26, 0.26)
    g.b('Accent', -0.16, 0.16, -0.86, -0.78, -0.16, 0.16)
    g.b('Glow', -0.08, 0.08, -0.78, -0.74, -0.08, 0.08)
    g.b('Dark', -0.26, 0.26, 0.86, 1.00, -0.26, 0.26)
    g.b('Accent', -0.16, 0.16, 0.78, 0.86, -0.16, 0.16)
    g.b('Glow', -0.08, 0.08, 0.74, 0.78, -0.08, 0.08)
    for sx in (-1, 1):
        def X(a, b): return sorted((sx * a, sx * b))
        g.b('Body', *X(1.12, 1.38), -1.00, 1.00, -0.34, 0.34)
        g.b('Dark', *X(1.08, 1.42), -0.20, 0.20, -0.38, 0.38)
        g.b('Accent', *X(0.96, 1.08), -0.12, 0.12, -0.12, 0.12)           # ring axle
        g.b('Dark', *X(0.90, 0.96), -0.07, 0.07, -0.07, 0.07)
        g.b('Glow', *X(1.20, 1.30), 0.30, 0.80, 0.34, 0.37)
        g.b('Glow', *X(1.20, 1.30), -0.80, -0.30, 0.34, 0.37)
        g.b('Dark', *X(1.08, 1.42), -1.00, -0.86, -0.38, 0.38)
        g.b('Dark', *X(1.38, 1.46), 0.40, 0.84, -0.24, 0.24)
        g.rivets('Accent', 'F', 0.34, *X(1.16, 1.34), 0.92, 2, sz=0.06)
    g.vent('K', -0.34, 1.16, 1.34, -0.80, 0.80, 6, sym=True)
    # top bar
    g.b('Dark', -1.46, 1.46, 1.00, 1.18, -0.40, 0.40)
    g.b('Body', -1.20, 1.20, 1.18, 1.30, -0.30, 0.30)
    g.b('Accent', -1.50, -1.10, 0.96, 1.24, -0.44, 0.44)
    g.b('Accent', 1.10, 1.50, 0.96, 1.24, -0.44, 0.44)
    g.rivets('Accent', 'F', 0.40, -0.9, 0.9, 1.09, 7, sz=0.07)
    g.f('Glow', 'T', 1.30, -0.60, 0.60, -0.05, 0.05, 0, 0.03)
    # heart: voxel sphere + caged corners
    g.b('Glow', -0.30, 0.30, -0.30, 0.30, -0.30, 0.30)
    g.b('Glow', -0.40, 0.40, -0.18, 0.18, -0.18, 0.18)
    g.b('Glow', -0.18, 0.18, -0.40, 0.40, -0.18, 0.18)
    g.b('Glow', -0.18, 0.18, -0.18, 0.18, -0.40, 0.40)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                c = (sx * 0.29, sy * 0.29, sz * 0.29)
                g.b('Dark', c[0] - 0.09, c[0] + 0.09, c[1] - 0.09, c[1] + 0.09, c[2] - 0.09, c[2] + 0.09)
    return p

def core_gyro_rings():
    p = Part('core_gyro'); g = G(p)
    g.ring('Ring1', 0.90, 0.14, 0.14, n=12, nodes=0.08)
    g.ring('Ring2', 0.66, 0.10, 0.10, n=12, nodes=0.06)
    return p

# ============================================================ 4. CRYSTAL CORE
def gem(r, ytop, ybot, h0, h1, n=6, rot=0.0):
    pts = [(0, ytop, 0), (0, ybot, 0)]
    for y in (h0, h1):
        for i in range(n):
            a = rot + 2 * math.pi * i / n
            pts.append((r * math.cos(a), y, r * math.sin(a)))
    return pts

def core_crystal():
    p = Part('core_crystal'); g = G(p)
    # stepped base housing
    g.b('Dark', -0.95, 0.95, -1.35, -1.16, -0.95, 0.95)
    g.b('Body', -0.86, 0.86, -1.16, -0.86, -0.86, 0.86)
    g.b('Accent', -0.90, 0.90, -0.96, -0.88, -0.90, 0.90)
    g.b('Dark', -0.66, 0.66, -0.86, -0.76, -0.66, 0.66)
    g.b('Accent', -0.46, 0.46, -0.76, -0.70, -0.46, 0.46)
    for r in range(4):
        g.br('Dark', -0.52, 0.52, -1.12, -0.98, 0.86, 0.92, r)
        g.br('Glow', -0.38, 0.38, -1.07, -1.03, 0.92, 0.94, r)
        g.br('Dark', 0.80, 0.98, -1.35, -0.82, 0.80, 0.98, r)
        g.br('Accent', 0.78, 1.00, -0.86, -0.78, 0.78, 1.00, r)
        g.br('Dark', -0.62, -0.56, -1.33, -1.18, 0.95, 0.99, r, flat=True)
        g.br('Dark', 0.56, 0.62, -1.33, -1.18, 0.95, 0.99, r, flat=True)
    # big gem
    g.hull('Shell', gem(0.52, 1.32, -0.76, -0.30, 0.40, rot=0.0))
    g.hull('Glow', gem(0.30, 1.02, -0.56, -0.20, 0.36, rot=math.pi / 6))
    g.hull('Dark', [(x, y, z) for y in (0.34, 0.50) for (x, _, z) in octprism(0, 0, 0.56, 0.56, n=6, rot=0)[:6]])
    g.hull('Accent', [(x, y, z) for y in (0.39, 0.45) for (x, _, z) in octprism(0, 0, 0.60, 0.60, n=6, rot=0)[:6]])
    # shards around base
    for (a, s) in ((0.35, 1.0), (1.9, 0.75), (3.4, 0.9), (4.8, 0.7)):
        x, z = 0.50 * math.cos(a), 0.50 * math.sin(a)
        pts = gem(0.10 * s, -0.70 + 0.50 * s, -0.76, -0.74, -0.62, n=4, rot=a)
        g.hull('Glow', [(px + x, py, pz + z) for (px, py, pz) in pts])
    # 4 claws at diagonals: upright, knuckle, finger leaning in, glowing tip
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        boxA(g, 'Dark', 0.60, 0.76, -0.80, 0.10, -0.10, 0.10, a)
        boxA(g, 'Accent', 0.56, 0.80, -0.50, -0.34, -0.13, 0.13, a)
        boxA(g, 'Accent', 0.56, 0.80, 0.02, 0.18, -0.13, 0.13, a)
        boxA(g, 'Dark', 0.80, 0.84, -0.30, -0.06, -0.05, 0.05, a, flat=True)
        g.hull('Dark', [rotA(q, a) for q in [(0.60, 0.10, -0.09), (0.60, 0.10, 0.09), (0.76, 0.10, -0.09), (0.76, 0.10, 0.09),
                                              (0.52, 0.36, -0.07), (0.52, 0.36, 0.07), (0.66, 0.40, -0.07), (0.66, 0.40, 0.07)]])
        boxA(g, 'Accent', 0.54, 0.70, 0.34, 0.50, -0.09, 0.09, a)
        boxA(g, 'Glow', 0.70, 0.73, 0.38, 0.46, -0.04, 0.04, a)
    g.rivets('Accent', 'F', 0.95, -0.7, 0.7, -1.25, 6, sz=0.07)
    return p

def shift(p, dy):
    p.pieces = [(sd, k, dict(pc, pts=[(x, y + dy * SC, z) for (x, y, z) in pc['pts']])) for (sd, k, pc) in p.pieces]

def core_crystal_rings():
    p = Part('core_crystal'); g = G(p)
    g.ring('Ring1', 0.46, 0.08, 0.08, n=6, nodes=0.06, rot=math.pi / 6)
    shift(p, 0.95)
    return p

# ============================================================ 5. CUBE HEART (armoured vault cube, glowing windows)
def core_cube():
    p = Part('core_cube'); g = G(p)
    A = 0.92; yc = 0.02
    def Y(a, b): return (a + yc, b + yc)
    # 12 edge beams
    T = 0.18; i0, i1 = A - T, A
    for s1 in (-1, 1):
        for s2 in (-1, 1):
            a0, a1 = sorted((s1 * i0, s1 * i1)); b0, b1 = sorted((s2 * i0, s2 * i1))
            g.b('Dark', -i0, i0, *Y(a0, a1), b0, b1)
            g.b('Dark', a0, a1, *Y(-i0, i0), b0, b1)
            g.b('Dark', a0, a1, *Y(b0, b1), -i0, i0)
    # corner caps
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                c = (sx * (A - 0.06), sy * (A - 0.06) + yc, sz * (A - 0.06))
                g.b('Accent', c[0] - 0.16, c[0] + 0.16, c[1] - 0.16, c[1] + 0.16, c[2] - 0.16, c[2] + 0.16)
                g.b('Dark', c[0] - 0.19, c[0] + 0.19, c[1] - 0.04, c[1] + 0.04, c[2] - 0.19, c[2] + 0.19)
    # front/back: window frame around a big square window
    for r in (0, 2):
        g.br('Body', -0.74, 0.74, *Y(0.42, 0.74), 0.66, 0.80, r)
        g.br('Body', -0.74, 0.74, *Y(-0.74, -0.42), 0.66, 0.80, r)
        g.br('Body', -0.74, -0.42, *Y(-0.42, 0.42), 0.66, 0.80, r)
        g.br('Body', 0.42, 0.74, *Y(-0.42, 0.42), 0.66, 0.80, r)
        g.br('Dark', -0.46, 0.46, *Y(0.38, 0.46), 0.70, 0.86, r)
        g.br('Dark', -0.46, 0.46, *Y(-0.46, -0.38), 0.70, 0.86, r)
        g.br('Dark', -0.46, -0.38, *Y(-0.38, 0.38), 0.70, 0.86, r)
        g.br('Dark', 0.38, 0.46, *Y(-0.38, 0.38), 0.70, 0.86, r)
        for (u, v) in ((-0.58, 0.58), (0.58, 0.58), (-0.58, -0.58), (0.58, -0.58)):
            g.br('Accent', u - 0.06, u + 0.06, *Y(v - 0.06, v + 0.06), 0.80, 0.84, r, flat=True)
        g.br('Glow', -0.30, 0.30, *Y(0.56, 0.62), 0.80, 0.83, r)
    # left/right: solid armour + vents + glow slits
    for r in (1, 3):
        g.br('Body', -0.74, 0.74, *Y(-0.74, 0.74), 0.66, 0.78, r)
        g.br('Dark', -0.56, 0.56, *Y(0.30, 0.62), 0.78, 0.82, r)
        for k in range(4):
            v = 0.34 + k * 0.07
            g.br('Glow', -0.48, 0.48, *Y(v, v + 0.03), 0.80, 0.83, r)
        g.br('Dark', -0.56, 0.56, *Y(-0.62, 0.20), 0.78, 0.81, r, flat=True)
        for k in range(5):
            v = -0.56 + k * 0.15
            g.br('Body', -0.50, 0.50, *Y(v, v + 0.07), 0.81, 0.86, r, flat=True)
    # heart: tilted glowing cube on axles
    from mathutils import Euler, Vector as V
    Rm = Euler((math.atan(1 / math.sqrt(2)), 0, math.pi / 4)).to_matrix()
    g.hull('Glow', [tuple(Rm @ V(q) + V((0, yc, 0))) for q in bx(-0.34, 0.34, -0.34, 0.34, -0.34, 0.34)])
    for sx in (-1, 1):
        g.b('Dark', *sorted((sx * 0.40, sx * 0.66)), *Y(-0.06, 0.06), -0.06, 0.06)
        g.b('Accent', *sorted((sx * 0.36, sx * 0.46)), *Y(-0.10, 0.10), -0.10, 0.10)
    # crown
    top = A + yc
    g.b('Dark', -0.52, 0.52, top, top + 0.10, -0.52, 0.52)
    g.b('Body', -0.36, 0.36, top + 0.10, top + 0.18, -0.36, 0.36)
    g.b('Accent', -0.22, 0.22, top + 0.18, top + 0.24, -0.22, 0.22)
    g.b('Glow', -0.10, 0.10, top + 0.24, top + 0.32, -0.10, 0.10)
    g.rivets('Accent', 'F', 0.52, -0.40, 0.40, top + 0.05, 4, sz=0.06)
    # base
    bot = -A + yc
    g.b('Dark', -0.70, 0.70, bot - 0.14, bot, -0.70, 0.70)
    g.b('Accent', -0.80, 0.80, bot - 0.22, bot - 0.14, -0.80, 0.80)
    g.b('Dark', -0.90, 0.90, -1.35, bot - 0.22, -0.90, 0.90)
    g.hazard('F', 0.90, -0.80, 0.80, -1.33, bot - 0.24, 10)
    return p

def core_cube_rings():
    p = Part('core_cube'); g = G(p)
    g.ring('Ring1', 1.42, 0.07, 0.07, n=16)
    for i in range(4):
        a = 2 * math.pi * i / 4 + math.pi / 4; x, y = 1.42 * math.cos(a), 1.42 * math.sin(a); h = 0.11
        c, s_ = math.cos(a), math.sin(a)
        g.hull('Ring1', [(x + c * u - s_ * v, y + s_ * u + c * v, w) for u in (-h, h) for v in (-h, h) for w in (-h, h)])
    return p

CORES = [('core_cell', [core_cell]), ('core_reactor', [core_reactor, core_reactor_rings]), ('core_gyro', [core_gyro, core_gyro_rings]),
         ('core_crystal', [core_crystal, core_crystal_rings]), ('core_cube', [core_cube, core_cube_rings])]
