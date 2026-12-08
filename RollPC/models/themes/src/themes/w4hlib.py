# w4hlib: wave-4 batch H helpers (jingle, jumbo, kaboom, knight, kunai, magma). Own file — shared libs untouched.
# All coords GAME studs, same conventions as tlib (paired parts: author the LEFT side at +X).
import math, random
from tlib import *


def _map(axis, c, u, v, w):
    x, y, z = c
    if axis == 'x': return (x + w, y + v, z + u)
    if axis == 'z': return (x + u, y + v, z + w)
    return (x + u, y + w, z + v)


def _frame(d):
    d = Vector(d).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    return d, s1, s2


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
    rx, ry, rz = (r, r, r) if not isinstance(r, (tuple, list)) else r
    pts = [(c[0], c[1] + ry, c[2]), (c[0], c[1] - ry, c[2])]
    for la in (-0.55, 0.0, 0.55):
        k = math.cos(la)
        for i in range(n):
            a = 2 * math.pi * i / n + (math.pi / n if la else 0)
            pts.append((c[0] + rx * k * math.cos(a), c[1] + ry * math.sin(la), c[2] + rz * k * math.sin(a)))
    g.hull(kind, pts)


def horn(g, kind, pts, r0, r1, n=6, kinds=None):
    """tapering tube through a polyline (one frustum per segment)"""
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


def shard(g, kind, a, d, L, r, tip=0.38, n=6, rot=0.0, base=0.85):
    a = Vector(a); d, s1, s2 = _frame(d)
    rg = [(math.cos(rot + 2 * math.pi * i / n), math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]
    b = a + d * L * (1 - tip)
    pts = [tuple(a + s1 * u * r * base + s2 * v * r * base) for u, v in rg]
    pts += [tuple(b + s1 * u * r + s2 * v * r) for u, v in rg] + [tuple(a + d * L)]
    g.hull(kind, pts)


def rock(g, kind, c, r, seed=0, n=14, jit=0.22, flat=False):
    rnd = random.Random(seed)
    rx, ry, rz = (r, r, r) if not isinstance(r, (tuple, list)) else r
    pts = []
    for i in range(n):
        th = rnd.uniform(0, 2 * math.pi); ph = math.acos(rnd.uniform(-1, 1))
        k = 1 - rnd.uniform(0, jit)
        pts.append((c[0] + rx * k * math.sin(ph) * math.cos(th), c[1] + ry * k * math.cos(ph), c[2] + rz * k * math.sin(ph) * math.sin(th)))
    for sx in (-1, 1):
        pts.append((c[0] + sx * rx * 0.9, c[1], c[2])); pts.append((c[0], c[1] + sx * ry * 0.9, c[2])); pts.append((c[0], c[1], c[2] + sx * rz * 0.9))
    g.hull(kind, pts, flat=flat)


def star(g, kind, c, r0, r1, pts_n, t, axis='z', rot=0.0, jitter=None):
    """star / burst polygon: centre disc + one wedge per spike (concave outline from convex pieces)"""
    n = pts_n
    inner = [(r0 * math.cos(rot + math.pi / n + 2 * math.pi * i / n), r0 * math.sin(rot + math.pi / n + 2 * math.pi * i / n)) for i in range(n)]
    g.hull(kind, [_map(axis, c, u, v, w) for (u, v) in inner for w in (-t / 2, t / 2)])
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        rr = r1 * (jitter[i % len(jitter)] if jitter else 1.0)
        tip = (rr * math.cos(a), rr * math.sin(a))
        q = [inner[i - 1], inner[i], tip]
        g.hull(kind, [_map(axis, c, u, v, w) for (u, v) in q for w in (-t / 2, t / 2)])


def kunai(g, c, d, L, w, blade='Body3', grip='Body4', wrap='Dark', ring='Dark', up=(0, 1, 0), t=0.05):
    """kunai knife from pommel point c along d: ring pommel, wrapped grip (35%), leaf blade (65%)"""
    c = Vector(c); d = Vector(d).normalized(); u = Vector(up)
    sd = d.cross(u)
    if sd.length < 1e-3: sd = d.cross(Vector((1, 0, 0)))
    sd.normalize(); nn = sd.cross(d).normalized()
    # ring pommel (in the plane of the blade)
    rr = w * 0.9
    rc = c - d * rr * 0.4
    for i in range(6):
        a0 = 2 * math.pi * i / 6; a1 = a0 + 2 * math.pi / 6
        q = []
        for a in (a0, a1):
            for r in (rr * 0.55, rr):
                p = rc + d * math.cos(a) * r + sd * math.sin(a) * r
                q += [tuple(p + nn * t * 0.6), tuple(p - nn * t * 0.6)]
        g.hull(ring, q)
    # grip with wraps
    gl = L * 0.34
    g.taper(grip, tuple(c + d * rr * 0.5), tuple(c + d * gl), w * 0.55, t * 1.4, w * 0.6, t * 1.4, up=tuple(nn))
    for k in range(3):
        f = rr * 0.5 + (gl - rr * 0.5) * (k + 0.5) / 3
        g.taper(wrap, tuple(c + d * (f - 0.03)), tuple(c + d * (f + 0.03)), w * 0.66, t * 1.7, w * 0.66, t * 1.7, up=tuple(nn))
    # blade: leaf diamond
    b0 = c + d * gl; bm = c + d * (gl + (L - gl) * 0.35); tip = c + d * L
    q = [b0 + sd * w * 0.35, b0 - sd * w * 0.35, bm + sd * w, bm - sd * w, tip]
    g.hull(blade, [tuple(p + nn * s) for p in q[:4] for s in (t / 2, -t / 2)] + [tuple(tip)] + [tuple(bm + nn * t * 1.2), tuple(bm - nn * t * 1.2)])


def shuriken(g, kind, c, r, t, axis='z', rot=0.0, hub='Dark', n=4, hole='Glow'):
    star(g, kind, c, r * 0.32, r, n, t, axis=axis, rot=rot)
    cyl(g, hub, c, r * 0.20, t * 1.6, axis=axis, n=8)
    if hole:
        cyl(g, hole, c, r * 0.09, t * 1.9, axis=axis, n=6)


def bell(g, c, r, kind='Body3', slit='Dark', loop='Dark', glow=False):
    """round jingle (sleigh) bell: sphere + slit + two holes + top loop"""
    x, y, z = c
    ball(g, kind, c, r, n=10)
    g.b(slit, x - r * 0.75, x + r * 0.75, y - r * 0.42, y - r * 0.32, z, z + r * 1.0)
    for sx in (-1, 1):
        g.b('Glow' if glow else slit, x + sx * r * 0.80 - 0.05, x + sx * r * 0.80 + 0.05, y - r * 0.47, y - r * 0.27, z + r * 0.35, z + r * 0.75)
    ringc(g, loop, (x, y + r + 0.05, z), r * 0.12, r * 0.24, 0.05, axis='z', n=6)
    g.b(kind, x - r * 0.6, x + r * 0.6, y - 0.02, y + 0.02, z - r * 1.02, z + r * 1.02, flat=True)   # seam band


def stripes_col(g, cx, cz, r, y0, y1, n, k1, k2, rz=None):
    from kitb import octcol
    h = (y1 - y0) / n
    for i in range(n):
        k = k1 if i % 2 == 0 else k2
        octcol(g, k, cx, cz, r + (0.0 if k == k1 else 0.02), y0 + i * h, y0 + (i + 1) * h, rz=(None if rz is None else rz + (0.0 if k == k1 else 0.02)))


def flame(g, kind, base, h, w, lean=(0, 0, 0), t=0.10, n=3):
    """stylised flame tongue: stacked tapering hulls, leaning by `lean` per unit height"""
    bx_, by, bz = base
    prev = None
    for i in range(n + 1):
        f = i / n
        y = by + h * f
        ww = w * (1 - f) ** 0.8 * (1 + 0.25 * math.sin(math.pi * f))
        cx = bx_ + lean[0] * h * f * f; cz = bz + lean[2] * h * f * f
        cur = [(cx - ww, y, cz - t), (cx + ww, y, cz - t), (cx - ww, y, cz + t), (cx + ww, y, cz + t)] if ww > 0.01 else [(cx, y, cz)]
        if prev:
            g.hull(kind, prev + cur)
        prev = cur
