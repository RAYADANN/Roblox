# w5olib: wave-5 batch O helpers (sprout, stag, storm, striker, sub, sundae). Copy of w5mlib (own file) + additions at the end.
# All coords GAME studs, same conventions as tlib (paired parts: author the LEFT side at +X).
import math
from tlib import *


def _map(axis, c, u, v, w):
    x, y, z = c
    if axis == 'x': return (x + w, y + v, z + u)
    if axis == 'z': return (x + u, y + v, z + w)
    return (x + u, y + w, z + v)


def cyl(g, kind, c, r, h, axis='y', n=8, rot=None, r2=None, flat=False):
    """n-gon prism along axis (r2 = radius at +h/2 end -> frustum)"""
    rot = math.pi / n if rot is None else rot
    r2 = r if r2 is None else r2
    pts = []
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        for w, rr in ((-h / 2, r), (h / 2, r2)):
            pts.append(_map(axis, c, rr * math.cos(a), rr * math.sin(a), w))
    g.hull(kind, pts, flat=flat)


def ringc(g, kind, c, r0, r1, h, axis='z', n=8, rot=None):
    rot = math.pi / n if rot is None else rot
    for i in range(n):
        a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
        g.hull(kind, [_map(axis, c, r * math.cos(a), r * math.sin(a), w) for a in (a0, a1) for r in (r0, r1) for w in (-h / 2, h / 2)])


def ball(g, kind, c, r, n=8):
    """faceted sphere (convex hull of lat/long points)"""
    rx, ry, rz = (r, r, r) if not isinstance(r, (tuple, list)) else r
    pts = [(c[0], c[1] + ry, c[2]), (c[0], c[1] - ry, c[2])]
    for la in (-0.55, 0.0, 0.55):
        k = math.cos(la)
        for i in range(n):
            a = 2 * math.pi * i / n + (math.pi / n if la else 0)
            pts.append((c[0] + rx * k * math.cos(a), c[1] + ry * math.sin(la), c[2] + rz * k * math.sin(a)))
    g.hull(kind, pts)


def _frame(d):
    d = Vector(d).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    return d, s1, s2


def shard(g, kind, a, d, L, r, tip=0.38, n=6, rot=0.0, base=0.85):
    a = Vector(a); d, s1, s2 = _frame(d)
    rg = [(math.cos(rot + 2 * math.pi * i / n), math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]
    b = a + d * L * (1 - tip)
    pts = [tuple(a + s1 * u * r * base + s2 * v * r * base) for u, v in rg]
    pts += [tuple(b + s1 * u * r + s2 * v * r) for u, v in rg] + [tuple(a + d * L)]
    g.hull(kind, pts)


def horn(g, kind, pts, r0, r1, n=6, kinds=None):
    """curved tapering horn/tail through a polyline: one octagonal frustum per segment"""
    segs = list(zip(pts[:-1], pts[1:])); m = len(segs)
    for i, (a, b) in enumerate(segs):
        ra = r0 + (r1 - r0) * i / m; rb = r0 + (r1 - r0) * (i + 1) / m
        a, b = Vector(a), Vector(b); d, s1, s2 = _frame(b - a)
        q = []
        for (p, r) in ((a, ra), (b, max(rb, 0.012))):
            for k in range(n):
                t = 2 * math.pi * k / n
                q.append(tuple(p + s1 * math.cos(t) * r + s2 * math.sin(t) * r))
        g.hull(kinds[i % len(kinds)] if kinds else kind, q)


def bezier(a, b, c, n=6):
    a, b, c = Vector(a), Vector(b), Vector(c)
    return [tuple(a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t) for t in [i / n for i in range(n + 1)]]


def leafplate(g, kind, a, b, w, z, t=0.06, veink='Dark', vein=True):
    a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = b3 - a3; L = d.length; d.normalize(); nn = Vector((-d.y, d.x, 0))
    poly = []
    for k in range(10):
        u = k / 9.0
        wv = math.sin(math.pi * u) ** 0.8 * w
        poly.append(a3 + d * L * u + nn * wv); poly.append(a3 + d * L * u - nn * wv)
    g.hull(kind, [(p.x, p.y, z + s) for p in poly for s in (-t / 2, t / 2)])
    if vein:
        g.st(veink, tuple(a3 + Vector((0, 0, t / 2 + 0.005))), tuple(a3 + d * L * 0.9 + Vector((0, 0, t / 2 + 0.005))), 0.04, 0.02)


def curl(g, kind, c, r, turns=1.25, axis='z', n=10, sz=0.05, phase=0.0, shrink=0.55):
    pts = []
    for i in range(n + 1):
        t = i / n; a = phase + t * turns * 2 * math.pi; rr = r * (1 - shrink * t)
        pts.append(_map(axis, c, rr * math.cos(a), rr * math.sin(a), 0))
    g.chain(kind, pts, sz, sz * 0.8)


def pix(g, rows, face, pl, u0, v0, s, t, kinds, sym=False, gap=0.0):
    """pixel bitmap on a face. rows: list of strings top->bottom; char -> kind via dict kinds (' ' / '.' = none).
    u grows with column, v decreases with row. For 'F' u=x, v=y."""
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            k = kinds.get(ch)
            if not k: continue
            u = u0 + i * s; v = v0 - (j + 1) * s
            g.f(k, face, pl, u + gap, u + s - gap, v + gap, v + s - gap, 0, t, sym=sym, flat=(k not in ('Glow', 'Eyes')))


def vox(g, rows, x0, ytop, z0, z1, s, kinds, sym=False):
    """pixel bitmap extruded as voxels in the XY plane between z0..z1 (column -> +x, row -> -y)"""
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            k = kinds.get(ch)
            if not k: continue
            x = x0 + i * s; y = ytop - (j + 1) * s
            g.b(k, x, x + s, y, y + s, z0, z1, sym=sym)


def brilliant(g, crown, pav, c, r, h_c=0.35, h_p=0.6, n=8, axis='y', rot=0.0, table=0.55):
    """brilliant-cut gem: crown (table + crown facets) in kind `crown`, pavilion (point) in kind `pav`.
    axis = direction the table faces"""
    up = {'y': Vector((0, 1, 0)), 'z': Vector((0, 0, 1)), 'x': Vector((1, 0, 0)), '-z': Vector((0, 0, -1))}[axis]
    d, s1, s2 = _frame(up)
    C = Vector(c)
    gird = [C + (s1 * math.cos(rot + 2 * math.pi * i / n) + s2 * math.sin(rot + 2 * math.pi * i / n)) * r for i in range(n)]
    tab = [C + up * h_c * r + (s1 * math.cos(rot + math.pi / n + 2 * math.pi * i / n) + s2 * math.sin(rot + math.pi / n + 2 * math.pi * i / n)) * r * table for i in range(n)]
    g.hull(crown, [tuple(p) for p in gird + tab] + [tuple(p - up * 0.02 * r) for p in gird])
    g.hull(pav, [tuple(p - up * 0.02 * r) for p in gird] + [tuple(C - up * h_p * r)])


def trefoil(g, face, pl, u, v, r, t=0.04, k1='Body', k2='Dark', sym=False):
    """radiation trefoil: dark disc ring + 3 blades + hub on a face (approximated with wedges)"""
    from lib6 import fp
    def wedge(kind, a0, a1, r0, r1, tt):
        q = []
        for a in (a0, (a0 + a1) / 2, a1):
            for rr in (r0, r1):
                q.append((u + rr * math.cos(a), v + rr * math.sin(a)))
        g.hull(kind, [fp(face, pl, uu, vv, w) for (uu, vv) in q for w in (0, tt)], sym=sym, flat=True)
    # backing disc in k1
    n = 10
    for i in range(n):
        a0 = 2 * math.pi * i / n; a1 = a0 + 2 * math.pi / n
        wedge(k1, a0, a1, 0.0, r * 1.05, t)
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        wedge(k2, a - math.pi / 6, a + math.pi / 6, r * 0.30, r * 0.95, t + 0.02)
    g.f(k2, face, pl, u - r * 0.16, u + r * 0.16, v - r * 0.16, v + r * 0.16, 0, t + 0.02, sym=sym, flat=True)


def orbit(g, kind, c, rx, ry, tilt, w=0.05, n=16, axis_rot=0.0, beads=None, bead_kind='Glow', bead_r=0.10):
    """elliptical orbit ring (atom) in a plane tilted by `tilt` about the X axis, then rotated axis_rot about Z"""
    def P(a):
        x, y, z = rx * math.cos(a), ry * math.sin(a), 0.0
        y, z = y * math.cos(tilt), y * math.sin(tilt)
        ca, sa = math.cos(axis_rot), math.sin(axis_rot)
        x, y = x * ca - y * sa, x * sa + y * ca
        return Vector((c[0] + x, c[1] + y, c[2] + z))
    for i in range(n):
        a, b = P(2 * math.pi * i / n), P(2 * math.pi * (i + 1) / n)
        g.st(kind, tuple(a), tuple(b + (b - a).normalized() * w * 0.5), w, w)
    if beads:
        for a in beads:
            p = P(a); ball(g, bead_kind, tuple(p), bead_r, n=6)


def ribbed(g, k1, k2, cx, cz, r, y0, y1, ribs=8, bulge=None, rz=None, n=5, sw=0.13, t=0.05):
    """gourd / squash body: stacked octagon slices + 8 (or 4) raised dark stripes following the bulge"""
    from kitb import octcol
    rz = r if rz is None else rz
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        f = bulge((t0 + t1) / 2) if bulge else 1.0
        octcol(g, k1, cx, cz, r * f, y0 + (y1 - y0) * t0, y0 + (y1 - y0) * t1, rz=rz * f)
    dirs = [(1, 0), (0, 1), (-1, 0), (0, -1)] + ([(0.85, 0.85), (-0.85, 0.85), (-0.85, -0.85), (0.85, -0.85)] if ribs > 4 else [])
    for (dx, dz) in dirs:
        L = math.hypot(dx, dz); ux, uz = dx / L, dz / L; px, pz = -uz, ux
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            f = bulge((t0 + t1) / 2) if bulge else 1.0
            ya, yb = y0 + (y1 - y0) * t0, y0 + (y1 - y0) * t1
            ox, oz = cx + dx * r * f, cz + dz * rz * f
            pts = []
            for y in (ya, yb):
                for w in (-sw / 2, sw / 2):
                    for d in (-0.02, t):
                        pts.append((ox + ux * d + px * w, y, oz + uz * d + pz * w))
            g.hull(k2, pts, flat=True)




# ---------------------------------------------------------------- wave-4 J additions
def leaf3(g, kind, a, b, w, t=0.05, nrm=(0, 0, 1), vein=None, n=8, pw=0.8, cup=0.0):
    """leaf / petal / feather blade from a to b in any orientation; width along (b-a) x nrm; cup bends edges along nrm"""
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; d.normalize()
    nv = Vector(nrm).normalized(); sd = d.cross(nv)
    if sd.length < 1e-4: sd = d.cross(Vector((1, 0, 0)))
    sd.normalize(); nv = sd.cross(d).normalized()
    pts = []
    for k in range(n + 1):
        u = k / n; wv = (math.sin(math.pi * u) ** pw) * w
        for sg in (-1, 1):
            p = a + d * L * u + sd * wv * sg + nv * cup * (wv / max(w, 1e-4)) ** 2
            pts += [tuple(p + nv * t / 2), tuple(p - nv * t / 2)]
    g.hull(kind, pts)
    if vein:
        g.st(vein, tuple(a + nv * (t / 2 + 0.005)), tuple(a + d * L * 0.85 + nv * (t / 2 + 0.005)), 0.035, 0.02, up=tuple(nv))


def star(g, kind, c, r, t=0.06, axis='z', ri=0.45, rot=None, pts_n=5):
    """flat 5-point star (centre pentagon + n triangle rays), plane normal = axis"""
    rot = math.pi / 2 if rot is None else rot
    inner = [_map(axis, c, r * ri * math.cos(rot + math.pi / pts_n + 2 * math.pi * i / pts_n),
                  r * ri * math.sin(rot + math.pi / pts_n + 2 * math.pi * i / pts_n), w)
             for i in range(pts_n) for w in (-t / 2, t / 2)]
    g.hull(kind, inner)
    for i in range(pts_n):
        a = rot + 2 * math.pi * i / pts_n
        q = [(r * math.cos(a), r * math.sin(a))]
        for da in (-math.pi / pts_n, math.pi / pts_n):
            q.append((r * ri * math.cos(a + da), r * ri * math.sin(a + da)))
        g.hull(kind, [_map(axis, c, u, v, w) for (u, v) in q for w in (-t / 2, t / 2)])


def sparkle(g, kind, c, r, t=0.04, axis='z'):
    """4-point twinkle"""
    star(g, kind, c, r, t, axis, ri=0.28, rot=math.pi / 2, pts_n=4)


def heart_rows():
    return [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]


def diamonds(g, k1, k2, cx, cz, r, y0, y1, rows=4, cols=8, rz=None, t=0.05, start=0.0, arc=2 * math.pi):
    """pineapple-skin: staggered raised diamond studs on an elliptic column (axis Y)"""
    rz = r if rz is None else rz
    h = (y1 - y0) / rows
    for j in range(rows):
        for i in range(cols):
            a = start + arc * (i + (0.5 if j % 2 else 0.0)) / cols
            if arc < 2 * math.pi - 1e-3 and (i + (0.5 if j % 2 else 0.0)) >= cols - 0.01: continue
            cxp, czp = cx + r * math.cos(a), cz + rz * math.sin(a)
            nx, nz = math.cos(a) / r, math.sin(a) / rz; L = math.hypot(nx, nz); nx, nz = nx / L, nz / L
            px, pz = -nz, nx
            ym = y0 + h * (j + 0.5); dw = (2 * math.pi * min(r, rz) / cols) * 0.42 * (arc / (2 * math.pi)) ** 0.0
            q = [(0, h * 0.46), (dw, 0), (0, -h * 0.46), (-dw, 0)]
            pts = []
            for (u, v) in q:
                for dd in (-0.02, t):
                    pts.append((cxp + px * u + nx * dd, ym + v, czp + pz * u + nz * dd))
            g.hull(k1, pts)
            g.hull(k2, [(cxp + px * u * 0.25 + nx * (t + 0.01), ym + v * 0.25, czp + pz * u * 0.25 + nz * (t + 0.01)) for (u, v) in q]
                   + [(cxp + px * u * 0.25 + nx * (t - 0.02), ym + v * 0.25, czp + pz * u * 0.25 + nz * (t - 0.02)) for (u, v) in q])


# ---------------------------------------------------------------- wave-5 O additions
def zigzag(g, kind, pts, w, t, up=(0, 0, 1)):
    """lightning bolt / zigzag ribbon through pts (flat ribbon width w, thickness t; widening joints)"""
    for a, b in zip(pts[:-1], pts[1:]):
        g.st(kind, a, b, w, t, up=up)
    for p in pts[1:-1]:
        g.b(kind, p[0] - w * 0.55, p[0] + w * 0.55, p[1] - w * 0.55, p[1] + w * 0.55, p[2] - t / 2, p[2] + t / 2)


def bolt(g, kind, c, h, w=0.30, t=0.08, axis='z', flip=1):
    """classic 2-step lightning bolt (solid polygon pieces) centred c, height h, plane normal = axis"""
    q1 = [(-0.10, 0.50), (0.32, 0.50), (0.10, 0.08), (-0.30, 0.02)]
    q2 = [(-0.22, 0.10), (0.30, 0.12), (-0.05, -0.50), (0.02, 0.05)]
    for q in (q1, q2):
        g.hull(kind, [_map(axis, c, u * flip * (w / 0.3), v * h, s) for (u, v) in q for s in (-t / 2, t / 2)])


def cloud(g, kind, c, s, seed=0, n=5, flat=1.0):
    """puffy cloud: cluster of faceted balls, flat bottom"""
    import random
    rnd = random.Random(seed)
    x, y, z = c
    ball(g, kind, (x, y, z), (s * 0.62, s * 0.42 * flat, s * 0.48), n=8)
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.3, 0.3)
        rr = s * rnd.uniform(0.30, 0.42)
        ball(g, kind, (x + math.cos(a) * s * 0.55, y + rr * 0.35 * flat + rnd.uniform(0, 0.12) * s, z + math.sin(a) * s * 0.38), (rr, rr * flat, rr), n=8)
    ball(g, kind, (x - s * 0.05, y + s * 0.38 * flat, z), (s * 0.40, s * 0.36 * flat, s * 0.36), n=8)


def drop(g, kind, c, r):
    """rain drop (teardrop, point up)"""
    ball(g, kind, c, (r, r * 0.95, r), n=6)
    g.hull(kind, [(c[0] + r * 0.6 * math.cos(a), c[1] + r * 0.3, c[2] + r * 0.6 * math.sin(a)) for a in [k * math.pi / 3 for k in range(6)]] + [(c[0], c[1] + r * 2.0, c[2])])


def zigbolt(g, kind, pts, w0, w1, t, axis='z'):
    """continuous lightning bolt: parallelogram segments offset along ONE shared direction (perp. to start->end in the
    plane with normal `axis`), so neighbouring segments share edges. width tapers w0 -> w1."""
    P = [Vector(p) for p in pts]
    nax = {'z': Vector((0, 0, 1)), 'x': Vector((1, 0, 0)), 'y': Vector((0, 1, 0))}[axis]
    d = (P[-1] - P[0]).normalized(); off = d.cross(nax).normalized()
    m = len(P) - 1
    for i in range(m):
        wa = w0 + (w1 - w0) * i / m; wb = w0 + (w1 - w0) * (i + 1) / m
        q = []
        for (p, w) in ((P[i], wa), (P[i + 1], wb)):
            for s in (-0.5, 0.5):
                for tt in (-t / 2, t / 2):
                    q.append(tuple(p + off * s * w + nax * tt))
        g.hull(kind, q)
    tip = P[-1] + (P[-1] - P[-2]).normalized() * w1 * 1.2
    g.hull(kind, [tuple(P[-1] + off * s * w1 + nax * tt) for s in (-0.5, 0.5) for tt in (-t / 2, t / 2)] + [tuple(tip)])
