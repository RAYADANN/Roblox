# w3flib: wave-3 batch F helpers (geode, glacier, gourd, gridlock, hardhat, hexa). Own file — shared libs untouched.
# All coords GAME studs, same conventions as tlib (paired parts: author the LEFT side at +X).
import math, random
from tlib import *


def _frame(d):
    d = Vector(d).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    return d, s1, s2


def shard(g, kind, a, d, L, r, tip=0.38, n=6, rot=0.0, base=0.85):
    """crystal: n-gon prism from point a along d (length L, radius r) with a pointed tip"""
    a = Vector(a); d, s1, s2 = _frame(d)
    rg = [(math.cos(rot + 2 * math.pi * i / n), math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]
    b = a + d * L * (1 - tip)
    pts = [tuple(a + s1 * u * r * base + s2 * v * r * base) for u, v in rg]
    pts += [tuple(b + s1 * u * r + s2 * v * r) for u, v in rg] + [tuple(a + d * L)]
    g.hull(kind, pts)


def rock(g, kind, c, r, seed=0, n=14, jit=0.22, flat=False):
    """irregular faceted boulder (convex hull of jittered ellipsoid points)"""
    rnd = random.Random(seed)
    rx, ry, rz = (r, r, r) if not isinstance(r, (tuple, list)) else r
    pts = []
    for i in range(n):
        th = rnd.uniform(0, 2 * math.pi); ph = math.acos(rnd.uniform(-1, 1))
        k = 1 - rnd.uniform(0, jit)
        pts.append((c[0] + rx * k * math.sin(ph) * math.cos(th), c[1] + ry * k * math.cos(ph), c[2] + rz * k * math.sin(ph) * math.sin(th)))
    for sx in (-1, 1):                                   # keep the extents
        pts.append((c[0] + sx * rx * 0.9, c[1], c[2])); pts.append((c[0], c[1] + sx * ry * 0.9, c[2])); pts.append((c[0], c[1], c[2] + sx * rz * 0.9))
    g.hull(kind, pts, flat=flat)


def icicle(g, kind, x, y, z, L, w=0.12):
    g.spike(kind, (x, y, z), (x, y - L, z), w, w, up=(1, 0, 0))


def hexp(g, kind, c, r, h, axis='y', rot=0.0, r2=None, flat=False):
    from w2clib import cyl
    cyl(g, kind, c, r, h, axis, n=6, rot=rot, r2=r2, flat=flat)


def hexring(g, kind, c, r0, r1, h, axis='z', rot=0.0):
    from w2clib import ring
    ring(g, kind, c, r0, r1, h, axis, n=6, rot=rot)


def leafplate(g, kind, a, b, w, z, t=0.06, lobes=0, veink='Dark', vein=True):
    """leaf (pointed ellipse) lying in the XY plane at depth z, from stem a to tip b"""
    a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = b3 - a3; L = d.length; d.normalize(); nn = Vector((-d.y, d.x, 0))
    poly = []
    for k in range(10):
        u = k / 9.0
        wv = math.sin(math.pi * u) ** 0.8 * w
        poly.append(a3 + d * L * u + nn * wv)
        poly.append(a3 + d * L * u - nn * wv)
    g.hull(kind, [(p.x, p.y, z + s) for p in poly for s in (-t / 2, t / 2)])
    if vein:
        g.st(veink, tuple(a3 + Vector((0, 0, t / 2 + 0.005))), tuple(a3 + d * L * 0.9 + Vector((0, 0, t / 2 + 0.005))), 0.04, 0.02)


def curl(g, kind, c, r, turns=1.25, axis='z', n=10, sz=0.05, phase=0.0, shrink=0.55):
    """spiral tendril (chain of cubes)"""
    pts = []
    for i in range(n + 1):
        t = i / n; a = phase + t * turns * 2 * math.pi; rr = r * (1 - shrink * t)
        u, v = rr * math.cos(a), rr * math.sin(a)
        if axis == 'z': pts.append((c[0] + u, c[1] + v, c[2]))
        elif axis == 'x': pts.append((c[0], c[1] + v, c[2] + u))
        else: pts.append((c[0] + u, c[1], c[2] + v))
    g.chain(kind, pts, sz, sz * 0.8)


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


def lattice(g, kind, a, b, w, h, n, up=(0, 1, 0), sz=0.07):
    """crane jib: two chords + zig-zag struts from a to b"""
    a, b = Vector(a), Vector(b); d = (b - a); L = d.length; d.normalize()
    u = Vector(up); side = d.cross(u).normalized(); nrm = side.cross(d).normalized()
    top = [a + nrm * h, b + nrm * h * 0.5]; bot = [a, b]
    g.st(kind, tuple(bot[0]), tuple(bot[1]), sz * 1.4, sz * 1.4, up=tuple(nrm))
    g.st(kind, tuple(top[0]), tuple(top[1]), sz * 1.4, sz * 1.4, up=tuple(nrm))
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        p0 = bot[0].lerp(bot[1], t0); q1 = top[0].lerp(top[1], t1 if i % 2 == 0 else t0)
        p1 = bot[0].lerp(bot[1], t1) if i % 2 else p0
        q0 = top[0].lerp(top[1], t0)
        if i % 2 == 0: g.st(kind, tuple(p0), tuple(top[0].lerp(top[1], t1)), sz, sz, up=tuple(nrm))
        else: g.st(kind, tuple(q0), tuple(bot[0].lerp(bot[1], t1)), sz, sz, up=tuple(nrm))
