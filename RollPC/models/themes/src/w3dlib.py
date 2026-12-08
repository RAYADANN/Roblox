# w3dlib: shape helpers for wave-3 batch D themes (dapper, diver, donut, drake, drone, elk).
# GAME studs, same conventions as tlib (paired parts: author the LEFT side at +X). Read-only users of tlib/w2clib.
import math
from tlib import *
from w2clib import cyl, ring, _map


def torus(g, kind, c, R0, r, axis='z', n=12, h=None, a0=0.0, a1=2 * math.pi, flat=False):
    """donut: n hull segments around axis; tube approximated by an octagon-ish cross-section (radial r, axial h)"""
    h = r * 1.7 if h is None else h
    span = a1 - a0
    for i in range(n):
        t0 = a0 + span * i / n; t1 = a0 + span * (i + 1) / n
        pts = []
        for t in (t0, t1):
            ct, sn = math.cos(t), math.sin(t)
            for (dr, dw) in ((r, h * 0.22), (r, -h * 0.22), (-r, h * 0.22), (-r, -h * 0.22),
                             (r * 0.55, h / 2), (-r * 0.55, h / 2), (r * 0.55, -h / 2), (-r * 0.55, -h / 2)):
                rr = R0 + dr
                pts.append(_map(axis, c, rr * ct, rr * sn, dw))
        g.hull(kind, pts, flat=flat)


def frosted_donut(g, c, R0, r, axis, dough, frost, sprk=(), front=1, n=12, drips=(), seed=0, h=None):
    """donut + frosting layer on the +normal (front=1) or -normal side, drips at the given angles, sprinkles"""
    h = r * 1.7 if h is None else h
    torus(g, dough, c, R0, r, axis, n=n, h=h)
    fc = list(c)
    off = front * h * 0.30
    if axis == 'z': fc[2] += off
    elif axis == 'x': fc[0] += off
    else: fc[1] += off
    torus(g, frost, tuple(fc), R0, r * 0.92, axis, n=n, h=h * 0.55)
    for a in drips:
        rr = R0 + r * 0.95
        p = _map(axis, c, rr * math.cos(a), rr * math.sin(a), front * h * 0.25)
        q = _map(axis, c, (rr + 0.02) * math.cos(a), (rr + 0.02) * math.sin(a), front * h * 0.25)
        # drip hangs along the outward radial direction
        d = Vector(q) - Vector(p); d.normalize()
        g.taper(frost, p, tuple(Vector(p) + d * r * 0.9), r * 0.45, r * 0.30, r * 0.40, r * 0.28, up=(0, 1, 0) if axis != 'y' else (1, 0, 0))
    if sprk:
        k = 0
        for i in range(n * 2):
            a = 2 * math.pi * (i + 0.37 * ((i * 7 + seed) % 3)) / (n * 2)
            rr = R0 + r * (0.55 if i % 2 else -0.45)
            p = _map(axis, c, rr * math.cos(a), rr * math.sin(a), front * (h * 0.30 + h * 0.28))
            ang = (i * 1.3 + seed)
            g.ob(sprk[k % len(sprk)], p, (0.07, 0.025, 0.025),
                 rot={'z': (0, 0, ang), 'y': (0, ang, 0), 'x': (ang, 0, 0)}[axis], flat=True)
            k += 1


def prop(g, c, L, n=2, ang=0.4, w=0.20, t=0.05, kind='Dark', tip='Accent', hub='Dark', axis='y'):
    """propeller blades in the plane normal to axis, hub at c"""
    cyl(g, hub, c, 0.16, 0.16, axis, n=8)
    for i in range(n):
        a = ang + 2 * math.pi * i / n
        p0 = Vector(_map(axis, c, 0.10 * math.cos(a), 0.10 * math.sin(a), 0))
        p1 = Vector(_map(axis, c, L * math.cos(a), L * math.sin(a), 0))
        d = (p1 - p0).normalized()
        up = {'y': (0, 1, 0), 'z': (0, 0, 1), 'x': (1, 0, 0)}[axis]
        g.taper(kind, tuple(p0), tuple(p1 - d * 0.18), w, t, w * 0.9, t * 0.8, up=up)
        g.taper(tip, tuple(p1 - d * 0.20), tuple(p1), w * 0.92, t + 0.02, w * 0.8, t + 0.02, up=up)


def scales(g, kinds, face, pl, u0, u1, v0, v1, nu, nv, t=0.06, sym=False, flat=False):
    """overlapping pointed shingles (V-bottom), rows staggered, upper rows overlap lower ones (reptile scales)"""
    from lib6 import fp
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for j in range(nv):
        off = du / 2 if j % 2 else 0.0
        cnt = nu if not j % 2 else nu - 1
        for i in range(cnt):
            a = u0 + off + i * du
            k = kinds[(i + j) % len(kinds)]
            tt = t + 0.03 * (j + 1) / nv
            y0 = v0 + j * dv; y1 = y0 + dv * 1.15
            poly = [(a + 0.02, y1), (a + du - 0.02, y1), (a + du - 0.02, y0 + dv * 0.45), (a + du * 0.5, y0 - dv * 0.10), (a + 0.02, y0 + dv * 0.45)]
            pts = [fp(face, pl, u, v, 0) for (u, v) in poly] + [fp(face, pl, u, v, tt) for (u, v) in poly] + \
                  [fp(face, pl, a + du * 0.5, y0 + dv * 0.35, tt + 0.03)]
            g.hull(k, pts, sym=sym, flat=flat)


def tine(g, kind, pts, r0, r1, tip=None):
    """antler / horn: tapered segments along a polyline, optional lighter tip kind on the last segment"""
    n = len(pts) - 1
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        ra = r0 + (r1 - r0) * i / n; rb = r0 + (r1 - r0) * (i + 1) / n
        k = tip if (tip and i == n - 1) else kind
        g.taper(k, a, b, ra * 2, ra * 2, rb * 2, rb * 2, up=(1, 0, 0) if abs(b[0] - a[0]) < 0.6 * abs(b[1] - a[1]) + 1e-6 else (0, 1, 0))


def porthole(g, frame, glass, c, r, axis='z', depth=0.12, bolts=6, boltk='Dark', glow=None, out=1):
    """brass porthole: ring frame + glass disc + bolt heads, optional glow disc behind glass"""
    ring(g, frame, c, r * 0.72, r, depth, axis, n=10)
    gc = list(c)
    idx = {'x': 0, 'y': 1, 'z': 2}[axis]
    gc[idx] -= out * depth * 0.2
    cyl(g, glass if not glow else glow, tuple(gc), r * 0.74, depth * 0.5, axis, n=10)
    for i in range(bolts):
        a = 2 * math.pi * i / bolts + math.pi / bolts
        p = _map(axis, c, r * 0.86 * math.cos(a), r * 0.86 * math.sin(a), out * depth * 0.55)
        g.b(boltk, p[0] - 0.035, p[0] + 0.035, p[1] - 0.035, p[1] + 0.035, p[2] - 0.035, p[2] + 0.035, flat=True)
