# w4klib: wave-4 batch K helpers (plunder, popcorn, pulsar, pylon, rackmount, radar). Own file — shared libs untouched.
# All coords GAME studs, same conventions as tlib (paired parts: author the LEFT side at +X).
import math, random
from tlib import *
from w4hlib import cyl, ringc, ball, horn, bezier, star, _frame


def dish(g, kind, c, d, r, depth, n=10, rings=3, t=0.06, back='Dark', inner=None, rot=0.0):
    """parabolic dish at centre c opening toward direction d (concave side faces d). rings of convex sectors."""
    c = Vector(c); d, s1, s2 = _frame(d)
    def P(rr, a, off=0.0):
        z = depth * (rr / r) ** 2
        return c + d * (z + off) + s1 * math.cos(a) * rr + s2 * math.sin(a) * rr
    radii = [r * k / rings for k in range(rings + 1)]
    for j in range(rings):
        k = (inner if (inner and j == 0) else kind)
        for i in range(n):
            a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
            pts = [tuple(P(rr, a, o)) for rr in (radii[j], radii[j + 1]) for a in (a0, a1) for o in (0.0, -t)]
            g.hull(k, pts)
    # rim + back hub
    for i in range(n):
        a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
        g.hull(back, [tuple(P(rr, a, o)) for rr in (r * 0.96, r * 1.04) for a in (a0, a1) for o in (0.02, -t - 0.02)])
    cyl(g, back, tuple(c - d * 0.10), r * 0.22, 0.20, axis='y') if abs(d.y) > 0.99 else \
        g.taper(back, tuple(c - d * 0.02), tuple(c - d * 0.22), r * 0.40, r * 0.40, r * 0.26, r * 0.26, up=tuple(s2))


def feed(g, c, d, r, L, strut='Dark', tip='Glow', n=3, rot=0.0):
    """feed horn struts from dish rim toward the focal point + glowing tip"""
    c = Vector(c); d, s1, s2 = _frame(d)
    f = c + d * L
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        p = c + s1 * math.cos(a) * r * 0.85 + s2 * math.sin(a) * r * 0.85 + d * L * 0.25
        g.st(strut, tuple(p), tuple(f), 0.05, 0.05)
    g.taper(strut, tuple(f - d * 0.10), tuple(f + d * 0.06), 0.16, 0.16, 0.12, 0.12, up=tuple(s2))
    g.taper(tip, tuple(f + d * 0.06), tuple(f + d * 0.12), 0.10, 0.10, 0.06, 0.06, up=tuple(s2))


def wedge_bucket(g, k1, k2, cx, cz, r0, r1, y0, y1, n=12, rz=None, rot=0.0, hollow=None):
    """striped bucket: n solid wedges (axis -> outer face), alternating k1/k2. r0 at y0, r1 at y1."""
    sz = 1.0 if rz is None else rz
    for i in range(n):
        a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
        pts = []
        for (r, y) in ((r0, y0), (r1, y1)):
            ri = 0.0 if hollow is None else r * hollow
            for a in (a0, a1):
                pts.append((cx + r * math.cos(a), y, cz + r * sz * math.sin(a)))
                pts.append((cx + ri * math.cos(a), y, cz + ri * sz * math.sin(a)))
        g.hull(k1 if i % 2 == 0 else k2, pts)


def kernel(g, c, s=1.0, seed=0, puff='Body3', hull_k='Body4', glow=False):
    """popped popcorn kernel: 3-4 lumpy puffs + a small hull bit"""
    rnd = random.Random(seed)
    x, y, z = c
    m = 4 if seed % 3 else 3
    for i in range(m):
        a = 2 * math.pi * i / m + rnd.uniform(-0.4, 0.4); e = rnd.uniform(-0.6, 0.8)
        r = s * rnd.uniform(0.15, 0.21)
        ball(g, 'Glow' if (glow and i == 0) else puff,
             (x + math.cos(a) * math.cos(e) * s * 0.13, y + math.sin(e) * s * 0.13, z + math.sin(a) * math.cos(e) * s * 0.13),
             (r, r * 0.9, r), n=6)
    a = rnd.uniform(0, 2 * math.pi)
    g.ob(hull_k, (x + math.cos(a) * s * 0.14, y - s * 0.10, z + math.sin(a) * s * 0.14), (s * 0.08, s * 0.05, s * 0.08), rot=(0.3, a, 0.2))


def cone_stack(g, cx, cz, y0, h, r0, r1, bands=((0.35, 0.47), (0.62, 0.72)), k='Body', kb='Body2', n=8, rz=None):
    """traffic cone (no base): octagonal frustum with reflective bands at fractions of h"""
    from kitb import octcone
    edges = sorted(set([0.0, 1.0] + [b for bb in bands for b in bb]))
    for a, b in zip(edges[:-1], edges[1:]):
        ra = r0 + (r1 - r0) * a; rb = r0 + (r1 - r0) * b
        band = any(abs(a - b0) < 1e-6 for b0, _ in bands)
        cyl(g, kb if band else k, (cx, y0 + h * (a + b) / 2, cz), ra + (0.01 if band else 0), h * (b - a), axis='y', n=n, r2=rb + (0.01 if band else 0))


def server_face(g, x0, x1, y0, y1, z, body='Body', led='Body3', handle='Body4', bays=4, glow=False, t=0.06):
    """1U/2U server front facing +Z at depth z: dark bezel, drive bays, LED column, handles"""
    g.b(D_, x0, x1, y0, y1, z - 0.04, z + 0.02)
    g.b(body, x0 + 0.04, x1 - 0.04, y0 + 0.03, y1 - 0.03, z, z + t)
    w = (x1 - x0 - 0.40) / bays
    for i in range(bays):
        a = x0 + 0.20 + i * w
        g.b(D_, a + 0.02, a + w - 0.02, y0 + 0.07, y1 - 0.07, z + t, z + t + 0.02, flat=True)
        g.b(led if i % 2 == 0 else ('Glow' if glow else led), a + w - 0.08, a + w - 0.04, y1 - 0.12, y1 - 0.08, z + t + 0.02, z + t + 0.04, flat=True)
    for xx in (x0 + 0.06, x1 - 0.16):
        g.b(handle, xx, xx + 0.10, y0 + 0.05, y1 - 0.05, z + t, z + t + 0.08)


D_ = 'Dark'
