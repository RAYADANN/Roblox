# w2clib: extra shape helpers for wave-2 batch C themes (chopper, clap, clicky, cocoa, cogsworth, corny).
# All coords GAME studs, same conventions as tlib (paired parts: author the LEFT side at +X).
import math
from tlib import *


def _map(axis, c, u, v, w):
    """local disc frame -> world. axis = disc normal. u,v in the disc plane, w along the normal"""
    x, y, z = c
    if axis == 'x': return (x + w, y + v, z + u)
    if axis == 'z': return (x + u, y + v, z + w)
    return (x + u, y + w, z + v)                       # 'y'


def cyl(g, kind, c, r, h, axis='y', n=8, rot=None, sym=False, flat=False, r2=None):
    """n-gon prism (r2 = radius at the +w end for a cone frustum)"""
    rot = math.pi / n if rot is None else rot
    r2 = r if r2 is None else r2
    pts = []
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        for w, rr in ((-h / 2, r), (h / 2, r2)):
            pts.append(_map(axis, c, rr * math.cos(a), rr * math.sin(a), w))
    g.hull(kind, pts, sym=sym, flat=flat)


def ring(g, kind, c, r0, r1, h, axis='z', n=8, rot=None, sym=False, flat=False):
    rot = math.pi / n if rot is None else rot
    for i in range(n):
        a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
        pts = [_map(axis, c, r * math.cos(a), r * math.sin(a), w) for a in (a0, a1) for r in (r0, r1) for w in (-h / 2, h / 2)]
        g.hull(kind, pts, sym=sym, flat=flat)


def gear(g, kind, c, r, h, axis='x', teeth=8, tl=0.16, tw=None, hub=None, hubk='Dark', rot=0.0, sym=False, holes=0, holek='Dark'):
    """toothed gear: octagon-ish disc + rectangular teeth. hub = radius of a raised hub"""
    cyl(g, kind, c, r, h, axis, n=max(8, teeth), rot=rot + math.pi / max(8, teeth), sym=sym)
    tw = tw or (2 * math.pi * r / teeth) * 0.5
    for i in range(teeth):
        a = rot + 2 * math.pi * i / teeth
        ca, sa = math.cos(a), math.sin(a)
        q = []
        for (rr, tt) in ((r - 0.04, -tw / 2), (r - 0.04, tw / 2), (r + tl, -tw * 0.38), (r + tl, tw * 0.38)):
            u, v = rr * ca - tt * sa, rr * sa + tt * ca
            for w in (-h / 2, h / 2):
                q.append(_map(axis, c, u, v, w))
        g.hull(kind, q, sym=sym)
    if hub:
        cyl(g, hubk, c, hub, h + 0.08, axis, n=8, sym=sym)
    for i in range(holes):
        a = rot + 2 * math.pi * (i + 0.5) / holes
        cc = _map(axis, c, r * 0.58 * math.cos(a), r * 0.58 * math.sin(a), 0)
        cyl(g, holek, cc, r * 0.16, h + 0.03, axis, n=6, sym=sym, flat=True)


def grid(g, kinds, face, pl, u0, u1, v0, v1, nu, nv, t=0.06, gap=0.03, stagger=True, sym=False):
    """kernel / key grid on a face. kinds alternate by row"""
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for j in range(nv):
        off = (du / 2 if (stagger and j % 2) else 0.0)
        for i in range(nu if not (stagger and j % 2) else nu - 1):
            a = u0 + off + i * du
            k = kinds[(j + i) % len(kinds)] if len(kinds) > 2 else kinds[j % len(kinds)]
            g.f(k, face, pl, a + gap, a + du - gap, v0 + j * dv + gap, v0 + (j + 1) * dv - gap, 0, t, sym=sym)


def stripes(g, k1, k2, face, pl, u0, u1, v0, v1, n, t=0.04, slant=0.6, sym=False):
    """diagonal clapperboard stripes on a face (k2 background, k1 slanted bars)"""
    from lib6 import _clip, fp
    g.f(k2, face, pl, u0, u1, v0, v1, 0, t * 0.6, sym=sym, flat=True)
    h = v1 - v0; w = (u1 - u0) / (2 * n)
    i = -2
    while u0 + i * 2 * w < u1 + h * slant:
        a = u0 + i * 2 * w
        poly = [(a, v0), (a + w, v0), (a + w + h * slant, v1), (a + h * slant, v1)]
        cp = _clip(poly, u0, u1)
        if len(cp) >= 3:
            pts = [fp(face, pl, u, v, 0) for (u, v) in cp] + [fp(face, pl, u, v, t) for (u, v) in cp]
            g.hull(k1, pts, sym=sym, flat=True)
        i += 1


def bands(g, kinds, x0, x1, y0, y1, z0, z1, n, sym=False, pad=0.0):
    """horizontal alternating bands (knit sock / candy wrap)"""
    h = (y1 - y0) / n
    for i in range(n):
        g.b(kinds[i % len(kinds)], x0 - pad, x1 + pad, y0 + i * h, y0 + (i + 1) * h, z0 - pad, z1 + pad, sym=sym)


def path(g, kinds, pts, r, sym=False, step=None):
    """chain of cubes along a polyline, kinds alternate per cube (candy cane / cable / film strip)"""
    g.chain(kinds[0], pts, r, r, step=step, kinds=kinds, sym=sym)
