# w3elib: shape helpers for wave-3 batch E themes (ember, fennec, floppy, fries, frosty, geode).
# Own copy (do not edit shared files). GAME studs, same conventions as tlib.
import math
from tlib import *


def _map(axis, c, u, v, w):
    x, y, z = c
    if axis == 'x': return (x + w, y + v, z + u)
    if axis == 'z': return (x + u, y + v, z + w)
    return (x + u, y + w, z + v)


def cyl(g, kind, c, r, h, axis='y', n=8, rot=None, r2=None, flat=False):
    """n-gon prism centred at c, height h along axis (r2: radius at +end)"""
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
    """faceted ball (two stacked octagonal frusta + equator band) - smoother than vsphere"""
    x, y, z = c
    rr = (r, r, r) if not isinstance(r, (tuple, list)) else r
    pts = []
    for (fy, fr) in ((-1.0, 0.0), (-0.72, 0.70), (-0.30, 0.96), (0.30, 0.96), (0.72, 0.70), (1.0, 0.0)):
        if fr == 0:
            pts.append((x, y + fy * rr[1], z)); continue
        for i in range(n):
            a = math.pi / n + 2 * math.pi * i / n
            pts.append((x + rr[0] * fr * math.cos(a), y + fy * rr[1], z + rr[2] * fr * math.sin(a)))
    g.hull(kind, pts)


def flame(g, base, h, w, lean=(0.0, 0.0), kinds=('Body', 'Body2', 'Body4'), d=None, licks=True, face=1):
    """chunky cartoon flame standing on base: fat bulb + curling tongue, 3 nested colour layers (outer->inner),
    tip leans by lean*h; side licks for big flames"""
    x, y, z = base; d = w * 0.75 if d is None else d
    lx, lz = lean
    def ringpts(cx, cy, cz, ww, dd):
        return [(cx + u * ww / 2, cy, cz + v * dd / 2) for (u, v) in
                ((1, 0), (0.7, 0.7), (0, 1), (-0.7, 0.7), (-1, 0), (-0.7, -0.7), (0, -1), (0.7, -0.7))]
    for i, k in enumerate(kinds):
        s = 1.0 - i * 0.28
        hh = h * (1.0 - i * 0.20)
        fz = z + face * i * d * 0.30
        def P(t, sc):
            return (x + lx * hh * t * t, y + hh * t, fz + lz * hh * t * t, sc)
        low = []
        for (t, sc) in ((0.0, 0.74), (0.14, 1.0), (0.36, 1.0), (0.60, 0.68)):
            cx, cy, cz, _ = P(t, sc)
            low += ringpts(cx, cy, cz, w * s * sc, d * s * sc)
        g.hull(k, low)
        cx, cy, cz, _ = P(0.56, 0)
        up = ringpts(cx, cy, cz, w * s * 0.66, d * s * 0.66)
        tx, ty, tz, _ = P(1.0, 0)
        up.append((tx + lx * 0.15 * hh + 0.0, ty, tz))
        mx, my, mz, _ = P(0.80, 0)
        up += [(mx + u * w * s * 0.20, my, mz + v * d * s * 0.20) for (u, v) in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        g.hull(k, up)
    if licks and w > 0.34:
        for sx in (-1, 1):
            bx0 = x + sx * w * 0.36; by0 = y + h * 0.16
            tip = (bx0 + sx * w * 0.42 + lx * h * 0.2, by0 + h * 0.46, z + lz * h * 0.2)
            pts = [(bx0 + u * w * 0.16, by0 + vv, z + v * d * 0.22) for (u, v) in ((1, 0), (-1, 0), (0, 1), (0, -1)) for vv in (0.0, h * 0.14)]
            pts.append(tip)
            g.hull(kinds[0], pts)


def shard(g, kind, a, b, r, n=6, tip=0.30, rot=0.0):
    """crystal: hex prism from a to b with a pointed tip (last `tip` fraction)"""
    a, b = Vector(a), Vector(b); dv = b - a; L = dv.length; d = dv.normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    s1 = d.cross(up).normalized(); s2 = d.cross(s1).normalized()
    m = a + d * L * (1 - tip)
    pts = []
    for p in (a, m):
        for i in range(n):
            t = rot + 2 * math.pi * i / n
            pts.append(tuple(p + s1 * math.cos(t) * r + s2 * math.sin(t) * r))
    pts.append(tuple(b))
    g.hull(kind, pts)


def tuft(g, kind, base, dirv, L, w):
    """fur tuft / feather: flat-ish tapered blade"""
    a = Vector(base); b = a + Vector(dirv).normalized() * L
    g.taper(kind, tuple(a), tuple(b), w, w * 0.55, w * 0.10, w * 0.10)
