# w5plib: wave-5 batch P helpers (sunny, surf, taco, telly, tinker, tomcat). Own copy of w5mlib — shared libs untouched.
# w6rlib: wave-6 batch R helpers (twister, unicorn, vinyl, volt, waddle, wasd). Own copy of w5plib — shared libs untouched.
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


def squeeze_x(part, x0=1.2, xmax=3.40):
    """compress everything beyond x0 (game studs, +X side) so the outermost point lands at xmax (wing width budget)"""
    from lib6 import SC
    mx = max(p[0] for _, _, pc in part.pieces for p in pc['pts']) / SC
    if mx <= xmax:
        return
    k = (xmax - x0) / (mx - x0)
    out = []
    for sd, kd, pc in part.pieces:
        q = dict(pc)
        q['pts'] = [((x0 + (p[0] / SC - x0) * k) * SC if p[0] / SC > x0 else p[0], p[1], p[2]) for p in pc['pts']]
        out.append((sd, kd, q))
    part.pieces = out

# ---- copied from w4llib (rbox, blob, sector, meridians, arcband, cloud, star5)
def rbox(g, kind, x0, x1, y0, y1, z0, z1, c=0.12, sym=False):
    """chamfered (soft) box: every edge cut by c"""
    pts = []
    for x, dx in ((x0, 1), (x1, -1)):
        for y, dy in ((y0, 1), (y1, -1)):
            for z, dz in ((z0, 1), (z1, -1)):
                pts += [(x + dx * c, y + dy * c, z), (x + dx * c, y, z + dz * c), (x, y + dy * c, z + dz * c)]
    g.hull(kind, pts, sym=sym)


def blob(g, kind, face, pl, u, v, r, t=0.04, n=7, seed=0, sym=False):
    """irregular flat spot on a face (cow spot / seed patch)"""
    from lib6 import fp
    import random
    rnd = random.Random(seed)
    q = []
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.25, 0.25)
        rr = r * rnd.uniform(0.65, 1.0)
        q.append((u + rr * math.cos(a), v + rr * math.sin(a) * rnd.uniform(0.7, 1.0)))
    g.hull(kind, [fp(face, pl, uu, vv, w) for (uu, vv) in q for w in (0, t)], sym=sym, flat=True)


def sector(g, kind, c, r0, r1, a0, a1, z0, z1, n=6):
    """annular (or full if r0=0) sector in the XY plane, thickness z0..z1, convex pieces"""
    for i in range(n):
        b0 = a0 + (a1 - a0) * i / n; b1 = a0 + (a1 - a0) * (i + 1) / n
        pts = []
        for a in (b0, b1):
            for r in ((r0, r1) if r0 > 0 else (0.0, r1)):
                for z in (z0, z1):
                    pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a), z))
        g.hull(kind, pts)


def meridians(g, kind, c, r, n=6, w=0.06, lat=0.92, k=7, phase=0.0, sq=1.0):
    """stripes along the meridians of a sphere of radius r (melon stripes)"""
    for j in range(n):
        lon = phase + 2 * math.pi * j / n
        pts = []
        for i in range(k + 1):
            la = -lat * math.pi / 2 + lat * math.pi * i / k
            pts.append((c[0] + r * math.cos(la) * math.cos(lon), c[1] + r * sq * math.sin(la), c[2] + r * math.cos(la) * math.sin(lon)))
        horn(g, kind, pts, w, w, n=4)


# ---------------------------------------------------------------- wave-4 batch L additions
def arcband(g, kinds, c, r0, r1, a0, a1, z0, z1, n=10):
    """rainbow arc in the XY plane: len(kinds) concentric bands from outer (kinds[0]) to inner"""
    m = len(kinds); w = (r1 - r0) / m
    for i, k in enumerate(kinds):
        ro = r1 - i * w; ri = ro - w
        sector(g, k, c, ri, ro, a0, a1, z0, z1, n=n)


def cloud(g, kind, c, r, plane='xy', seed=0, n=5):
    """puffy cloud: a cluster of faceted balls along x (or z when plane='zy')"""
    import random
    rnd = random.Random(seed)
    for i in range(n):
        t = -1 + 2 * i / max(1, n - 1)
        rr = r * (0.62 + 0.38 * (1 - abs(t)) ) * rnd.uniform(0.9, 1.05)
        off = t * r * 1.15
        dy = (1 - abs(t)) * r * 0.30
        p = (c[0] + off, c[1] + dy, c[2]) if plane == 'xy' else (c[0], c[1] + dy, c[2] + off)
        ball(g, kind, p, rr, n=8)


def star5(g, kind, c, r, t, axis='z', ri=0.42, rot=None, n=5):
    """flat n-point star (pieces = one convex kite per point)"""
    rot = math.pi / 2 if rot is None else rot
    for k in range(n):
        a = rot + 2 * math.pi * k / n; da = math.pi / n
        q = [(0.0, 0.0), (ri * r * math.cos(a - da), ri * r * math.sin(a - da)), (r * math.cos(a), r * math.sin(a)),
             (ri * r * math.cos(a + da), ri * r * math.sin(a + da))]
        g.hull(kind, [_map(axis, c, u, v, w) for (u, v) in q for w in (-t / 2, t / 2)], flat=True)


def merlons(g, kind, cx, cz, r, y0, h, n=8, w=0.5, rz=None, rot=0.0):
    """battlement teeth around an octagonal rim (w = fraction of the arc covered by a merlon)"""
    rz = r if rz is None else rz
    for i in range(n):
        a = rot + 2 * math.pi * i / n; da = math.pi / n * w
        pts = []
        for b in (a - da, a + da):
            for rr in (0.80, 1.0):
                for y in (y0, y0 + h):
                    pts.append((cx + r * rr * math.cos(b), y, cz + rz * rr * math.sin(b)))
        g.hull(kind, pts)




# ---------------------------------------------------------------- wave-6 batch R additions
def funnel(g, kinds, c, y0, y1, r0, r1, n=7, wob=0.06, phase=0.0, twist=0.22, zs=1.0, ex=0.8, m=8):
    """tornado funnel along Y: n stacked frustum slices (radius r0 at y0 -> r1 at y1, power ex), centres wobble,
    slices twist; kinds alternate per slice.  Returns a function f(t)->(centre, radius) for helices."""
    def at(t):
        r = r0 + (r1 - r0) * (t ** ex)
        ox = wob * math.sin(phase + t * 5.0); oz = wob * math.cos(phase + t * 5.0)
        return (c[0] + ox, y0 + (y1 - y0) * t, c[2] + oz), r
    for i in range(n):
        ta, tb = i / n, (i + 1) / n
        (ca, ra), (cb, rb) = at(ta), at(tb)
        pts = []
        for (cc, rr) in ((ca, ra), (cb, rb)):
            for k in range(m):
                a = math.pi / m + twist * i + 2 * math.pi * k / m
                pts.append((cc[0] + rr * math.cos(a), cc[1], cc[2] + rr * zs * math.sin(a)))
        g.hull(kinds[i % len(kinds)], pts)
    return at


def helix(g, kind, at, t0, t1, turns, w, k=20, ph=0.0, out=0.02, zs=1.0, w1=None):
    """spiral ribbon wrapped around a funnel given by at(t)->(centre, r)"""
    pts = []
    for i in range(k + 1):
        t = t0 + (t1 - t0) * i / k
        c, r = at(t)
        a = ph + 2 * math.pi * turns * i / k
        pts.append((c[0] + (r + out) * math.cos(a), c[1], c[2] + (r + out) * zs * math.sin(a)))
    horn(g, kind, pts, w, w if w1 is None else w1, n=5)


def plank(g, kind, c, L, w=0.16, t=0.05, rot=(0, 0, 0), nails='Dark'):
    """wooden board (debris) with two nail dots"""
    g.ob(kind, c, (L / 2, w / 2, t / 2), rot=rot)
    M = Euler(rot, 'XYZ').to_matrix()
    for s in (-0.38, 0.38):
        p = Vector(c) + M @ Vector((s * L, 0, t / 2 + 0.005))
        g.ob(nails, tuple(p), (0.025, 0.025, 0.012), rot=rot)


def ecyl(g, kind, c, rx, rz, y0, y1, n=8, rx2=None, rz2=None, rot=None):
    """elliptic n-gon prism/frustum along Y"""
    rot = math.pi / n if rot is None else rot
    rx2 = rx if rx2 is None else rx2; rz2 = rz if rz2 is None else rz2
    pts = []
    for (y, a_, b_) in ((y0, rx, rz), (y1, rx2, rz2)):
        for k in range(n):
            a = rot + 2 * math.pi * k / n
            pts.append((c[0] + a_ * math.cos(a), y, c[2] + b_ * math.sin(a)))
    g.hull(kind, pts)


def spiral_horn(g, a, b, r0, k1, k2, segs=5, turns=2.5, rib=None, tip=0.015):
    """unicorn-style twisted horn from a (base) to b (tip): tapered frustum segments (kinds k1) wrapped by a spiral
    ridge (kind k2)."""
    a, b = Vector(a), Vector(b)
    d, s1, s2 = _frame(b - a)
    pts = [tuple(a.lerp(b, i / segs)) for i in range(segs + 1)]
    horn(g, k1, pts, r0, tip, n=8)
    rib = r0 * 0.30 if rib is None else rib
    hp = []
    k = int(turns * 10)
    for i in range(k + 1):
        t = i / k * 0.92
        r = r0 + (tip - r0) * t
        ang = 2 * math.pi * turns * t
        p = a.lerp(b, t) + (s1 * math.cos(ang) + s2 * math.sin(ang)) * r * 0.92
        hp.append(tuple(p))
    horn(g, k2, hp, rib, rib * 0.3, n=4)


def wavy_lock(g, kinds, a, d, L, w0, amp=0.12, waves=1.5, side=(1, 0, 0), k=6, w1=0.03):
    """flowing hair lock: tapered chain from a along direction d with a sine sway along `side`"""
    a, d, sd = Vector(a), Vector(d).normalized(), Vector(side).normalized()
    pts = [tuple(a + d * L * (i / k) + sd * amp * math.sin(waves * math.pi * i / k)) for i in range(k + 1)]
    horn(g, kinds[0], pts, w0, w1, n=6, kinds=kinds)


class Rot:
    """proxy builder: every hull/box drawn through it is rotated by Euler `rot` (XYZ) about `o` (game studs).
    Works with all helpers that draw via g.hull / g.b / g.st / g.f."""
    def __init__(s, g, o, rot):
        s.g = g; s.o = Vector(o); s.M = Euler(rot, 'XYZ').to_matrix()

    def _t(s, p):
        return tuple(s.o + s.M @ (Vector(p) - s.o))

    def hull(s, kind, pts, sym=False, flat=False):
        s.g.hull(kind, [s._t(p) for p in pts], sym=sym, flat=flat)

    def b(s, kind, x0, x1, y0, y1, z0, z1, sym=False, flat=False):
        s.hull(kind, [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)], sym=sym, flat=flat)

    def f(s, kind, face, pl, u0, u1, v0, v1, t0, t1, sym=False, flat=False):
        from lib6 import fb
        s.b(kind, *fb(face, pl, u0, u1, v0, v1, t0, t1), sym=sym, flat=flat)

    def st(s, kind, a, b, w, t, up=(0, 0, 1), sym=False, flat=False):
        from lib2 import strip
        s.hull(kind, [tuple(p) for p in strip(a, b, w, t, up)], sym=sym, flat=flat)

    def ob(s, kind, c, h, rot=(0, 0, 0), sym=False, flat=False):
        M = Euler(rot, 'XYZ').to_matrix()
        s.hull(kind, [tuple(Vector(c) + M @ Vector((x, y, z))) for x in (-h[0], h[0]) for y in (-h[1], h[1]) for z in (-h[2], h[2])], sym=sym, flat=flat)
