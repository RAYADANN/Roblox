# pbase.py - Make a Plant: plant "chassis" per slot + brick helpers (on top of the robot tlib/lib6 v6 brick core).
# All coordinates are GAME studs in the robot frame: origin between the feet, +Y up, +Z = face (front).
# Paired slots (legs=POT half, arms=LEAVES, shoulders=FRUITS, wings=VINES) are authored for the LEFT side at +X only;
# lib6.realize mirrors the right side. Anything centred on x=0 in a paired part must be authored as a HALF (x>=0),
# e.g. x.hb / x.hcyl / x.hring, otherwise the mirror doubles it (coplanar faces -> black squares).
#
# Fixed plant joints (all themes use them, so any part mixes with any other):
#   POT     legs  half pot x 0..POT_R (1.40), y 0..RIM_Y (2.80), soil top SOIL_Y 2.66, |z| <= 1.45
#   STEM    torso from soil (y 2.55) up to the COLLAR y 5.86..6.08 (r 0.40); stem radius >= 0.30 at y 5.2..6.0
#   BLOOM   head  neck y 6.00..6.24 on the collar; top <= 8.20; |x| <= 1.30 below y 7.0, r <= 2.0 above y 7.0
#   LEAVES  arms  petiole from LEAF_ROOT (0.20, 5.40, 0); leaf may droop to y >= 1.8 (outside the pot, x >= 1.45)
#   FRUITS  shoulders  twig from FRUIT_ROOT (0.20, 5.95, 0); fruit x 1.0..2.95, y 4.4..7.0 (under the bloom brim)
#   FROND   reactor  mount on the stem back (0, 4.6..5.2, z -0.3..-0.95); fan |x| <= 1.05, y 3.2..7.0, z -0.2..-2.1
#   VINES   wings  root knot at (0.2..0.8, 5.4..5.95, z -0.3..-1.05); span x <= 3.6, y 3.0..7.9, z -0.2..-2.2
#   SEED    core  authored centred on the origin at display size (~2.7 studs), shrunk x SEED_FIT into SEED_SOCKET
#                 (front of the soil, half buried) by pbuild.
# Kinds: Body/Body2/Body3/Body4 = theme paints, Dark = theme graphite/soil, Accent = rarity tint (runtime),
#        Glow/Eyes = energy colour (runtime, Neon), Ring1/Ring2 = seed only (spin at runtime around Z).
# Rarity: R = Rar(rank): R.t 0..3; the chassis below adds T1 neon veins, T2 glow buds, T3 floating motes on its own;
#         a theme adds its own tiered extras with R.at(n) / R.pick(a, b, c, d).
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__))
ROBOT_SRC = os.environ.get('ROBOT_SRC') or os.path.normpath(os.path.join(HERE, '..', '..', 'models', 'themes', 'src'))
for _d in (ROBOT_SRC, HERE):
    if _d not in sys.path: sys.path.insert(0, _d)
from mathutils import Vector, Matrix
from tlib import Rar, make, xform
from lib6 import SC

B, B2, B3, B4, DK, AC, GL, EY = 'Body', 'Body2', 'Body3', 'Body4', 'Dark', 'Accent', 'Glow', 'Eyes'
KINDS = (B, B2, B3, B4, DK, AC, GL, EY, 'Ring1', 'Ring2')
D = math.radians
def Ry(a): return Matrix.Rotation(a, 3, 'Y')
def Rx(a): return Matrix.Rotation(a, 3, 'X')
def Rz(a): return Matrix.Rotation(a, 3, 'Z')
FLIP = Matrix(((1, 0, 0), (0, -1, 0), (0, 0, 1)))

POT_R, RIM_Y, SOIL_Y = 1.40, 2.80, 2.66
COLLAR_Y, NECK_Y = 5.97, 6.12
LEAF_ROOT = (0.20, 5.40, 0.0)
FRUIT_ROOT = (0.20, 5.95, 0.0)
SEED_SOCKET, SEED_FIT = (0.0, 2.95, 0.82), 0.5
# bounding envelopes per slot (game studs, LEFT side for pairs): xmin xmax ymin ymax zmin zmax
ENV = {'legs': (0.0, 1.46, 0.0, 3.0, -1.46, 1.46), 'torso': (-0.96, 0.96, 2.3, 6.12, -0.96, 0.96),
       'head': (-2.0, 2.0, 5.95, 8.2, -2.0, 2.0), 'arms': (0.0, 3.1, 1.8, 6.6, -1.25, 1.25),
       'shoulders': (0.0, 2.95, 4.4, 7.0, -1.0, 1.0), 'reactor': (-1.06, 1.06, 3.2, 7.0, -2.1, -0.2),
       'wings': (0.0, 3.6, 3.0, 7.9, -2.2, -0.2), 'core': (-1.45, 1.45, -1.45, 1.65, -1.45, 1.45)}


def crv(pts, n):
    """Catmull-Rom curve through pts, n+1 samples"""
    P = [Vector(p) for p in pts]; segs = len(P) - 1; out = []
    for i in range(n + 1):
        t = i / n * segs; k = min(int(t), segs - 1); u = t - k
        p0 = P[max(k - 1, 0)]; p1 = P[k]; p2 = P[k + 1]; p3 = P[min(k + 2, len(P) - 1)]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u ** 3))
    return out


class X:
    """transform wrapper over a tlib TB builder: x.sub(M, t, sc) gives a local frame; all helpers take game studs"""
    def __init__(s, g, M=None, t=(0, 0, 0)):
        s.g = g; s.M = Matrix.Identity(3) if M is None else Matrix(M); s.t = Vector(t)
    def P(s, p): return tuple(s.M @ Vector(p) + s.t)
    def sub(s, M=None, t=(0, 0, 0), sc=1.0):
        M = Matrix.Identity(3) if M is None else Matrix(M)
        return X(s.g, s.M @ (M * sc), s.M @ Vector(t) + s.t)
    # ---- primitives
    def hull(s, k, pts, flat=False):
        assert k in KINDS, k
        s.g.hull(k, [s.P(p) for p in pts], flat=flat)
    def b(s, k, x0, x1, y0, y1, z0, z1, flat=False):
        s.hull(k, [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)], flat)
    def bc(s, k, c, h, flat=False):
        h = (h, h, h) if not isinstance(h, (tuple, list)) else h
        s.b(k, c[0] - h[0], c[0] + h[0], c[1] - h[1], c[1] + h[1], c[2] - h[2], c[2] + h[2], flat)
    def hb(s, k, x1, y0, y1, z0, z1, flat=False):          # half of an x-centred box (paired parts)
        s.b(k, 0.0, x1, y0, y1, z0, z1, flat)
    def cyl(s, k, c, r, h, n=8, r2=None, rot=None):         # vertical n-gon prism / frustum
        rot = math.pi / n if rot is None else rot; r2 = r if r2 is None else r2; pts = []
        for i in range(n):
            a = rot + 2 * math.pi * i / n
            for w, rr in ((-h / 2, r), (h / 2, r2)): pts.append((c[0] + rr * math.cos(a), c[1] + w, c[2] + rr * math.sin(a)))
        s.hull(k, pts)
    def ring(s, k, c, r0, r1, h, n=8, rot=None):            # flat ring around Y
        rot = math.pi / n if rot is None else rot
        for i in range(n):
            u = rot + 2 * math.pi * i / n; v = rot + 2 * math.pi * (i + 1) / n
            s.hull(k, [(c[0] + r * math.cos(a), c[1] + w, c[2] + r * math.sin(a)) for a in (u, v) for r in (r0, r1) for w in (-h / 2, h / 2)])
    def hcyl(s, k, y0, y1, r0, r1, n=12):                   # HALF frustum x >= 0 around the Y axis (pot halves)
        pts = []
        for i in range(n // 2 + 1):
            a = -math.pi / 2 + math.pi * i / (n // 2)
            pts += [(r0 * math.cos(a), y0, r0 * math.sin(a)), (r1 * math.cos(a), y1, r1 * math.sin(a))]
        s.hull(k, pts)
    def hring(s, k, y0, y1, ri, ro, n=12, ro1=None, ri1=None):   # HALF band ring x >= 0
        ro1 = ro if ro1 is None else ro1; ri1 = ri if ri1 is None else ri1
        for i in range(n // 2):
            a0 = -math.pi / 2 + math.pi * i / (n // 2); a1 = -math.pi / 2 + math.pi * (i + 1) / (n // 2)
            s.hull(k, [(r * math.cos(a), y, r * math.sin(a)) for a in (a0, a1) for (y, r) in ((y0, ri), (y0, ro), (y1, ri1), (y1, ro1))])
    def around(s, n, a0=-80, a1=80):
        """yaw frames spread over the +X half (degrees, 0 = +X, +90 = front); never centred on x=0 - use for pot decor"""
        return [s.sub(Ry(-D(a0 + (a1 - a0) * (i + 0.5) / n))) for i in range(n)]
    def ball(s, k, c, r, n=8):
        rr = (r, r, r) if not isinstance(r, (tuple, list)) else r; x, y, z = c; pts = []
        for fy, fr in ((-1.0, 0.0), (-0.72, 0.70), (-0.30, 0.96), (0.30, 0.96), (0.72, 0.70), (1.0, 0.0)):
            if fr == 0: pts.append((x, y + fy * rr[1], z)); continue
            for i in range(n):
                a = math.pi / n + 2 * math.pi * i / n
                pts.append((x + rr[0] * fr * math.cos(a), y + fy * rr[1], z + rr[2] * fr * math.sin(a)))
        s.hull(k, pts)
    def vball(s, k, c, r, n=4, kinds=None):
        """stepped brick sphere: n stacked slabs + cross bars (reads as brick-built, like tlib.vsphere)"""
        rx, ry, rz = (r, r, r) if not isinstance(r, (tuple, list)) else r
        for i in range(n):
            a = -1 + (2 * i + 1) / n; q = math.sqrt(max(0.0, 1 - a * a)) * 0.9 + 0.1
            y0 = c[1] - ry + 2 * ry * i / n; y1 = y0 + 2 * ry / n
            kk = kinds[i % len(kinds)] if kinds else k
            s.b(kk, c[0] - rx * q, c[0] + rx * q, y0, y1, c[2] - rz * q, c[2] + rz * q)
        s.b(k, c[0] - rx, c[0] + rx, c[1] - ry * 0.34, c[1] + ry * 0.34, c[2] - rz * 0.6, c[2] + rz * 0.6)
        s.b(k, c[0] - rx * 0.6, c[0] + rx * 0.6, c[1] - ry * 0.34, c[1] + ry * 0.34, c[2] - rz, c[2] + rz)
    def _fr(s, a, b, up):
        a = Vector(a); b = Vector(b); d = (b - a).normalized(); u = Vector(up)
        if abs(d.dot(u.normalized())) > 0.95: u = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 0, 1))
        s1 = d.cross(u).normalized(); s2 = s1.cross(d).normalized(); return a, b, s1, s2
    def st(s, k, a, b, w, t=None, up=(0, 1, 0)):            # oriented stick a->b (w across, t thick)
        t = w if t is None else t; a, b, s1, s2 = s._fr(a, b, up)
        s.hull(k, [tuple(p + s1 * i * w / 2 + s2 * j * t / 2) for p in (a, b) for i in (-1, 1) for j in (-1, 1)])
    def taper(s, k, a, b, w0, w1, up=(0, 1, 0), t0=None, t1=None):
        a, b, s1, s2 = s._fr(a, b, up); pts = []
        for p, w, t in ((a, w0, t0 if t0 else w0), (b, w1, t1 if t1 else w1)):
            w = max(w, 0.006); t = max(t, 0.006)
            pts += [tuple(p + s1 * i * w / 2 + s2 * j * t / 2) for i in (-1, 1) for j in (-1, 1)]
        s.hull(k, pts)
    def shard(s, k, a, b, r, n=6, tip=0.35, rot=0.0, btip=0.0):   # crystal / spike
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
    def blade(s, k, a, b, w, th=0.08, up=(0, 0, 1), mid=0.45, base=0.35):
        """flat pointed blade (kunai / iris leaf): base width w*base, widest w at 'mid', point at b; flat face normal = up"""
        a = Vector(a); b = Vector(b); d = (b - a).normalized(); n = Vector(up).normalized()
        side = d.cross(n).normalized(); n = side.cross(d).normalized(); m = a.lerp(b, mid); pts = []
        for p, ww in ((a, w * base), (m, w)):
            for i in (-1, 1):
                for j in (-1, 1): pts.append(tuple(p + side * i * ww / 2 + n * j * th / 2))
        pts.append(tuple(b + n * th * 0.2)); pts.append(tuple(b - n * th * 0.2))
        s.hull(k, pts)
    def chain(s, k, pts, r0, r1, step=None, kinds=None):     # brick rope along a curve (cubes)
        L = sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:]))
        step = step or max(0.05, min(r0, r1) * 1.2); n = max(3, int(L / step)); c = crv(pts, n)
        for i, q in enumerate(c):
            r = (r0 + (r1 - r0) * i / n) * (1 + 0.04 * (i % 2)); kk = kinds[i % len(kinds)] if kinds else k
            s.bc(kk, tuple(q), r)
    def tube(s, k, pts, r0, r1, seg=None, kinds=None, up=(0, 1, 0)):   # oriented square sticks along a curve
        L = sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:]))
        seg = seg or max(2, int(L / 0.35)); c = crv(pts, seg)
        for i in range(seg):
            a, b = c[i], c[i + 1]; e = (b - a) * 0.12
            r = r0 + (r1 - r0) * (i + 0.5) / seg; kk = kinds[i % len(kinds)] if kinds else k
            s.st(kk, tuple(a - e), tuple(b + e), 2 * r, 2 * r, up=up)
    def trunk(s, k, pts, r0, r1, n=8, step=0.3, kinds=None):  # vertical-ish trunk of stacked n-gon slices
        L = sum((Vector(b) - Vector(a)).length for a, b in zip(pts[:-1], pts[1:]))
        m = max(3, int(L / step)); c = crv(pts, m)
        for i, q in enumerate(c):
            r = (r0 + (r1 - r0) * i / m) * (1 + 0.05 * (i % 2)); kk = kinds[i % len(kinds)] if kinds else k
            s.cyl(kk, tuple(q), r, step * 1.3, n=n)
    def star(s, k, c, r, th=0.12, n=5, M=None):
        f = s.sub(M, c); f.bc(k, (0, 0, 0), (r * 0.3, r * 0.3, th))
        for i in range(n):
            a = math.pi / 2 + 2 * math.pi * i / n
            f.taper(k, (0, 0, 0), (r * math.cos(a), r * math.sin(a), 0), r * 0.42, 0.02, up=(0, 0, 1))
    def shuriken(s, k, c, r, th=0.08, n=4, M=None, hole=None):
        f = s.sub(M, c); f.cyl(k, (0, 0, 0), r * 0.32, th, n=8) if False else f.bc(k, (0, 0, 0), (r * 0.28, r * 0.28, th / 2))
        for i in range(n):
            a = 2 * math.pi * i / n
            ca, sa = math.cos(a), math.sin(a)
            f.hull(k, [(r * 0.25 * math.cos(a + 1.2), r * 0.25 * math.sin(a + 1.2), z) for z in (-th / 2, th / 2)] +
                   [(r * 0.25 * math.cos(a - 0.9), r * 0.25 * math.sin(a - 0.9), z) for z in (-th / 2, th / 2)] +
                   [(r * ca, r * sa, 0)])
        if hole: f.bc(hole, (0, 0, 0), (r * 0.1, r * 0.1, th / 2 + 0.02))


# ----------------------------------------------------------------------------- leaves / petals
def vleaf(x, k, yaw, base, L, W, rise=0.3, droop=0.4, th=0.12, n=6, r0=0.15, rib=None, pitch=0.0, shape=None,
          tipk=None, flip=False, M=None, ribw=0.045, roll=0.0):
    """stepped leaf: n bricks along local +X (after yaw about Y and pitch about Z), width along local Z, thickness Y.
    M overrides the frame (e.g. Rz(p) @ Rx(90deg) for a leaf whose face looks along Z)."""
    if M is None:
        M = Ry(yaw) @ Rz(pitch) @ Rx(roll)          # roll tilts the leaf face toward the front (+) / back (-)
    if flip: M = M @ FLIP
    f = x.sub(M, base)
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; tc = (t0 + t1) / 2
        w = W / 2 * (shape(tc) if shape else max(0.18, math.sin(math.pi * (0.12 + 0.85 * tc))))
        y = rise * tc - droop * tc * tc
        ya = rise * t0 - droop * t0 * t0; yb = rise * t1 - droop * t1 * t1     # cover the step -> no gaps on steep leaves
        lo = min(y, (ya + y) / 2, (yb + y) / 2); hi = max(y, (ya + y) / 2, (yb + y) / 2)
        u0 = r0 + L * t0 - 0.02; u1 = r0 + L * t1 + 0.02
        f.b(tipk if (tipk and i == n - 1) else k, u0, u1, lo - th / 2, hi + th / 2, -w, w)
        if rib and i < n - 1: f.b(rib, u0 + 0.02, u1 + 0.02, y, y + th / 2 + 0.035, -ribw, ribw)
    return f


def tip_of(L, rise, droop, r0=0.15): return (r0 + L, rise - droop, 0)


def cup_petal(f, k, H, W, lean, n=6, th=0.12, stripe=None, tipk=None):
    """upright cupped petal in local frame: grows along +Y, leans out along +X"""
    for i in range(n):
        t = (i + 0.5) / n; y0 = H * i / n - 0.02; y1 = H * (i + 1) / n + 0.02
        w = W / 2 * (0.55 + 0.45 * math.sin(math.pi * min(1.0, t * 1.15)))
        if i == n - 1: w *= 0.6
        xo = lean * math.sin(math.pi * t * 0.9)
        f.b(tipk if (tipk and i == n - 1) else k, xo - th / 2, xo + th / 2, y0, y1, -w, w)
        if stripe and i < n - 1: f.b(stripe, xo, xo + th / 2 + 0.035, y0 + 0.02, y1 + 0.02, -0.07, 0.07)


def fan(x, k, base, n, L, W, a0, a1, z=0.0, rib=None, tipk=None, th=0.12, droop=0.0, seg=6, kinds=None, dz=0.0):
    """leaves fanned in the XY plane (face looks along Z) from angle a0..a1 degrees (90 = straight up);
    dz (wave 4) = depth offset of every other leaf, avoids coplanar overlaps at the base"""
    for i in range(n):
        a = a0 + (a1 - a0) * (i / max(1, n - 1))
        kk = kinds[i % len(kinds)] if kinds else k
        vleaf(x, kk, 0, (base[0], base[1], base[2] + z + dz * (i % 2)), L, W, rise=0.0, droop=droop, th=th, n=seg, r0=0.1,
              rib=rib, tipk=tipk, M=Rz(D(a)) @ Rx(D(90)))


def vcrown(x, c, R_, step, kinds, seed, glow=(), gp=0.0, sy=1.0, fill=None, holes=0.1):
    """voxel canopy shell (tree crown / bush): cubes of size 'step' on a shell of radius R_"""
    rnd = random.Random(seed); n = int(R_ / step) + 1
    if fill: x.ball(fill, c, (R_ - step * 1.1, (R_ - step * 1.1) * sy, R_ - step * 1.1))
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            for k in range(-n, n + 1):
                p = Vector((i * step, j * step, k * step)); q = Vector((p.x, p.y / sy, p.z)); d = q.length
                if d > R_ or d < R_ - step * 1.25: continue
                if d > R_ - step * 0.6 and rnd.random() < holes: continue
                kk = rnd.choice(glow) if (glow and rnd.random() < gp) else rnd.choice(kinds)
                x.bc(kk, (c[0] + p.x, c[1] + p.y, c[2] + p.z), step / 2)


def motes(x, c, r, n, kinds=(GL,), seed=1, size=0.06, yr=None, shard=False):
    """floating bits around c (T3 magic): small cubes or mini shards on a shell"""
    rnd = random.Random(seed)
    for i in range(n):
        a = rnd.random() * 6.283; e = rnd.uniform(-0.5, 0.9); rr = r * rnd.uniform(0.85, 1.05)
        p = Vector((c[0] + rr * math.cos(a) * math.cos(e), c[1] + (yr or r) * math.sin(e), c[2] + rr * math.sin(a) * math.cos(e)))
        k = kinds[i % len(kinds)]
        if shard: x.shard(k, tuple(p - Vector((0, size * 2, 0))), tuple(p + Vector((0, size * 2, 0))), size, n=4, tip=0.5, btip=0.5)
        else: x.bc(k, tuple(p), size)


def vein(x, R, pts, t=1, w=0.035, kind=GL):
    """thin neon line along a curve if tier >= t"""
    if R.at(t): x.chain(kind, pts, w, w, step=w * 1.6)


# ============================================================================= SLOT CHASSIS
def pot(x, R, prof, rim=B2, soil=DK, n=12, rim_h=0.24, rim_out=0.10, band=None, clumps=B4):
    """HALF pot (legs). prof = [(y, r, kind), ...] bottom->top (lathe of half frustums). Adds rim, soil, tier extras."""
    for (y0, r0, k0), (y1, r1, _) in zip(prof[:-1], prof[1:]):
        x.hcyl(k0, y0, y1, r0, r1, n)
    rt = prof[-1][1]
    x.hring(rim, RIM_Y - rim_h, RIM_Y, rt - 0.16, rt + rim_out, n)
    x.hcyl(soil, RIM_Y - 0.5, SOIL_Y, rt - 0.12, rt - 0.12, n)
    for (px, pz, sz) in ((0.55, -0.35, 0.09), (0.3, 0.55, 0.07), (0.8, 0.25, 0.08), (0.45, -0.75, 0.06)):
        if (px * px + pz * pz) ** 0.5 < rt - 0.3: x.bc(clumps, (px, SOIL_Y + sz * 0.5, pz), (sz, sz * 0.7, sz))
    ym = band if band is not None else (prof[0][0] + RIM_Y) * 0.5
    rm = _r_at(prof, ym)
    if R.at(1): x.hring(GL, ym - 0.05, ym + 0.05, rm - 0.05, rm + 0.035, n)                  # T1 neon band
    if R.at(2):                                                                         # T2 glow studs on rim
        for f in x.around(4): f.bc(GL, (rt + rim_out + 0.02, RIM_Y - rim_h / 2, 0), (0.05, 0.06, 0.08))
    if R.at(3):                                                                         # T3 floating ring bits
        for i, f in enumerate(x.around(5)):
            f.shard(AC if i % 2 else GL, (min(rt, 1.34) - 0.04, RIM_Y + 0.05, 0), (min(rt, 1.34) - 0.04, RIM_Y + 0.19, 0), 0.05, n=4, tip=0.5, btip=0.5)   # wave 10: inside the envelope


def _r_at(prof, y):
    for (y0, r0, _), (y1, r1, _) in zip(prof[:-1], prof[1:]):
        if y0 <= y <= y1: return r0 + (r1 - r0) * (y - y0) / max(1e-6, y1 - y0)
    return prof[-1][1]


def stem(x, R, pts, r0, r1, kinds=(B,), n=8, step=0.3, collar=DK, flare=None, veins=True):
    """STEM (torso): trunk along pts (soil -> collar), root flare at the soil, COLLAR joint at y 5.86..6.08."""
    x.trunk(kinds[0], pts, r0, r1, n=n, step=step, kinds=kinds)
    x.cyl(flare or kinds[0], (0, SOIL_Y + 0.04, 0), r0 * 1.4, 0.2, n=n)
    x.cyl(collar, (0, COLLAR_Y, 0), 0.40, 0.22, n=8)
    if veins and R.at(1):                                                               # T1 spiral neon vein
        N = 16; q = [(0, 0, 0)] * 0
        for i in range(N + 1):
            t = i / N; y = SOIL_Y + 0.2 + (5.7 - SOIL_Y) * t; r = (r0 + (r1 - r0) * t) + 0.02; a = t * 2 * math.pi * 1.25 + 0.6
            q.append((r * math.cos(a), y, r * math.sin(a)))
        x.chain(GL, q, 0.04, 0.04, step=0.06)
    if R.at(2):                                                                         # T2 glow buds
        for (a, y) in ((0.9, 3.6), (3.1, 4.4), (5.2, 5.1)):
            r = r0 + (r1 - r0) * (y - SOIL_Y) / (5.9 - SOIL_Y)
            x.bc(GL, (r * math.cos(a), y, r * math.sin(a)), 0.07)
    if R.at(3): motes(x, (0, 4.2, 0), 0.9, 6, (GL, AC), seed=3, size=0.05, yr=1.2)


def neck(x, R, k=B, r=0.30):
    """BLOOM joint: neck sitting on the stem collar"""
    x.cyl(k, (0, NECK_Y, 0), r, 0.26, n=8)


def petiole(x, R, k, to=(1.25, 5.6, 0.0), r0=0.11, r1=0.08):
    """LEAVES joint: node on the stem + leaf stalk from LEAF_ROOT to 'to' (returns 'to')"""
    x.bc(k, (0.30, LEAF_ROOT[1], 0), (0.13, 0.15, 0.17))
    x.tube(k, [LEAF_ROOT, ((LEAF_ROOT[0] + to[0]) / 2, (LEAF_ROOT[1] + to[1]) / 2 + 0.12, to[2] * 0.5), to], r0, r1)
    if R.at(2): x.bc(GL, (0.42, LEAF_ROOT[1] + 0.16, 0.1), 0.05)
    return to


def twig(x, R, k, to=(1.55, 6.45, 0.0), r0=0.09, r1=0.06):
    """FRUITS joint: twig from FRUIT_ROOT to 'to' (fruits hang from it); returns 'to'"""
    x.bc(k, (0.28, FRUIT_ROOT[1], 0), (0.11, 0.12, 0.13))
    x.tube(k, [FRUIT_ROOT, ((FRUIT_ROOT[0] + to[0]) / 2, (FRUIT_ROOT[1] + to[1]) / 2 + 0.15, to[2] * 0.5), to], r0, r1)
    return to


def hang(x, k, top, L, w=0.04):
    """vertical string from top down by L; returns bottom point"""
    bot = (top[0], top[1] - L, top[2]); x.st(k, top, bot, w, w); return bot


def frond_mount(x, R, k, y=(4.55, 5.25)):
    """FROND joint: block on the stem back; returns the fan base point"""
    x.b(k, -0.26, 0.26, y[0], y[1], -0.98, -0.28)
    x.b(DK, -0.18, 0.18, y[0] + 0.1, y[1] - 0.1, -1.04, -0.98)
    return (0.0, (y[0] + y[1]) / 2, -0.95)


def vine_root(x, R, k):
    """VINES joint: knot behind the stem shoulder; returns the vine start point"""
    x.tube(k, [(0.18, 5.62, -0.28), (0.42, 5.7, -0.62), (0.62, 5.72, -0.92)], 0.12, 0.11)
    x.bc(k, (0.62, 5.72, -0.92), (0.16, 0.17, 0.16))
    if R.at(1): x.bc(GL, (0.62, 5.72, -1.09), (0.07, 0.07, 0.02))
    return (0.66, 5.74, -0.96)


def seed_base(x, R, k=DK):
    """SEED: tiny soil mound under the display seed (sits half buried once shrunk into SEED_SOCKET)"""
    x.cyl(k, (0, -0.62, 0), 0.62, 0.14, n=8)


def pointy_ear(x, k, base, s, out=0, inner=None, lean=0.0):
    """triangular cat/fox ear standing on 'base' (size s; apex shifted out*0.12*s along X, lean*s along Z);
    inner = kind of the inner-ear plate on the front (+Z) face. Added in wave 1 (napcat, tomcat)."""
    bx, by, bz = base; ax = bx + out * 0.12 * s; az = bz + lean * s
    x.hull(k, [(bx + i * 0.22 * s, by, bz + j) for i in (-1, 1) for j in (-0.14 * s, 0.12 * s)] + [(ax, by + 0.5 * s, az)])
    if inner:
        iz = bz + 0.046 * s + 0.72 * lean * s; ix = bx + out * 0.1 * s
        x.hull(inner, [(bx + i * 0.12 * s, by + 0.05 * s, bz + j) for i in (-1, 1) for j in (0.07 * s, 0.135 * s)] +
               [(ix, by + 0.36 * s, iz), (ix, by + 0.36 * s, iz - 0.05 * s)])


# ============================================================================= checks
def bbox(part):
    xs, ys, zs = [], [], []
    for sd, k, pc in part.pieces:
        for p in pc['pts']: xs.append(p[0] / SC); ys.append(p[1] / SC); zs.append(p[2] / SC)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def check_env(part, slot, tol=0.05):
    e = ENV[slot]; bb = bbox(part); bad = []
    for i, nm in enumerate(('xmin', 'xmax', 'ymin', 'ymax', 'zmin', 'zmax')):
        if (i % 2 == 0 and bb[i] < e[i] - tol) or (i % 2 == 1 and bb[i] > e[i] + tol):
            bad.append('%s %.2f (env %.2f)' % (nm, bb[i], e[i]))
    return bad


# ============================================================================= wave 2 helpers (additive)
def rosette(x, c, rings, kinds=(B,), tipk=None, th=0.18, shape=None, off=0.0, seg=4, rise=0.0):
    """succulent rosette (echeveria / mochi ball): rings = [(n, L, W, pitch_deg, r0, dy), ...] outer -> inner.
    Full 360 deg, so in paired parts keep c far enough from x = 0. Added in wave 2 (mochi)."""
    shape = shape or (lambda t: max(0.3, math.sin(math.pi * (0.18 + 0.78 * t))) ** 0.6)
    for j, (n, L, W, p, r0, dy) in enumerate(rings):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (j % 2)) / n + off
            vleaf(x, kinds[(i + j) % len(kinds)], -a, (c[0], c[1] + dy, c[2]), L, W, rise=rise, droop=0.0, th=th * (1 - 0.06 * j),
                  n=seg, r0=r0, pitch=D(p), shape=shape, tipk=tipk)


def dish(x, k, c, M, R_, depth, n=12, rings=3, th=0.08, kinds=None, rib=None, r_in=0.08, ribw=0.04):
    """concave dish / lotus pad: paraboloid bowl opening along local +Y of frame M, bottom centre at c.
    rib = kind of radial ribs on the inner face. Returns the local frame (x.sub). Added in wave 2 (radar)."""
    f = x.sub(M, c)
    for j in range(rings):
        ra = r_in + (R_ - r_in) * j / rings; rb = r_in + (R_ - r_in) * (j + 1) / rings
        ya = depth * (ra / R_) ** 2; yb = depth * (rb / R_) ** 2
        for i in range(n):
            a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
            kk = kinds[(i + j) % len(kinds)] if kinds else k
            f.hull(kk, [(r * math.cos(a), y + dy, r * math.sin(a)) for (r, y) in ((ra, ya), (rb, yb)) for a in (a0, a1) for dy in (0.0, -th)])
    f.cyl(k, (0, -th / 2, 0), r_in + 0.02, th, n=8)
    if rib:
        for i in range(0, n, 2):
            a = 2 * math.pi * (i + 0.5) / n; q = []
            for j in range(4):
                r = r_in + (R_ * 0.92 - r_in) * j / 3; q.append((r * math.cos(a), depth * (r / R_) ** 2 + ribw * 0.3, r * math.sin(a)))
            for p0, p1 in zip(q[:-1], q[1:]): f.st(rib, p0, p1, ribw, ribw)
    return f


# ============================================================================= wave 4 helpers (additive)
# feather + trumpet moved here from themes/seraph.py (unchanged); petal_ring / bell / pinnate_ice added for wave 4.
def feather(x, k, a, b, W, quill=None, up=(0, 0, 1), n=6, th=0.07, vk=None):
    """flat feather a->b: quill + slanted vane blocks on both sides (face normal = up)"""
    a = Vector(a); b = Vector(b); d = (b - a); L = d.length; d.normalize(); nv = Vector(up).normalized()
    side = d.cross(nv).normalized(); nv = side.cross(d).normalized()
    x.st(quill or k, tuple(a), tuple(b), 0.06, th * 1.2, up=tuple(nv))
    for i in range(n):
        t = (i + 0.6) / (n + 0.4); w = W / 2 * max(0.25, math.sin(math.pi * (0.12 + 0.8 * t)))
        p = a + d * L * t
        for sg in (-1, 1):
            q0 = p - d * 0.06; q1 = p + side * sg * w - d * (0.12 * W)
            kk = vk if (vk and i % 2) else k; tv = th * (1.0 + 0.14 * (i % 2))     # alternate thickness: no coplanar overlaps (wave 4)
            x.hull(kk, [tuple(q0 + nv * z) for z in (-tv / 2, tv / 2)] + [tuple(q0 + d * L / n * 1.1 + nv * z) for z in (-tv / 2, tv / 2)] +
                   [tuple(q1 + nv * z) for z in (-tv / 2, tv / 2)] + [tuple(q1 + d * L / n * 1.1 + nv * z) for z in (-tv / 2, tv / 2)])
    tt = th * 0.8
    x.hull(k, [tuple(b + nv * z) for z in (-tt / 2, tt / 2)] + [tuple(b - d * 0.25 + side * sg * W * 0.15 + nv * z) for sg in (-1, 1) for z in (-tt / 2, tt / 2)])


def trumpet(x, R, c, L, r, M=None, k=B, k2=B2, cal=B3, gold=B4, n=5):
    """angel trumpet: calyx + tube + flared 5-point mouth along local +Y from c"""
    f = x.sub(M, c)
    f.cyl(cal, (0, L * 0.12, 0), r * 0.34, L * 0.26, n=6, r2=r * 0.3)
    for i, (y, rr) in enumerate(((0.32, 0.26), (0.5, 0.34), (0.66, 0.48), (0.8, 0.7))):
        f.cyl(k if i < 3 else k2, (0, L * y, 0), r * rr, L * 0.18, n=10, r2=r * (rr + 0.1))
    for i in range(n):                                                              # pointed flare tips
        a = 2 * math.pi * i / n; ca, sa = math.cos(a), math.sin(a)
        f.hull(k2, [(r * 0.62 * math.cos(a + s_ * 0.55), L * 0.86, r * 0.62 * math.sin(a + s_ * 0.55)) for s_ in (-1, 1)] +
               [(r * 0.75 * math.cos(a + s_ * 0.45), L * 0.95, r * 0.75 * math.sin(a + s_ * 0.45)) for s_ in (-1, 1)] +
               [(r * 1.12 * ca, L * 1.0, r * 1.12 * sa), (r * 1.18 * ca, L * 1.06, r * 1.18 * sa)])
    f.cyl(cal, (0, L * 0.85, 0), r * 0.3, 0.04, n=8)
    f.cyl(GL if R.at(1) else gold, (0, L * 0.88, 0), r * 0.1, L * 0.14, n=6)
    return f


def petal_ring(x, c, M, n, r0, L, W, kinds=(B,), th=0.1, cup=0.3, rot=0.0, seg=3, base=0.45, mid=0.5, tip=0.12,
               tipk=None, rib=None, lift=0.0, skip=()):
    """ring of n flat petals radiating in the local XZ plane of frame (M, c); local +Y = facing direction.
    Petal i: from radius r0 out to r0+L, width W at 'mid', base*W at the root, tip*W at the end; cup = rise of the tip
    along +Y (negative = reflexed). Each petal = seg hull segments (bent). Returns the frame. Added in wave 4."""
    f = x.sub(M, c)
    def w_at(t):
        if t <= mid: return W * (base + (1 - base) * math.sin(math.pi / 2 * t / mid))
        return W * (tip + (1 - tip) * math.cos(math.pi / 2 * (t - mid) / (1 - mid)))
    for i in range(n):
        if i in skip: continue
        a = rot + 2 * math.pi * i / n; ca, sa = math.cos(a), math.sin(a); k = kinds[i % len(kinds)]
        for j in range(seg):
            pts = []
            for t in (j / seg, (j + 1) / seg):
                r = r0 + L * t; y = lift + cup * t * t + th * 0.2 * (i % 3); hw = w_at(t) / 2   # per-petal offset: no coplanar overlaps
                for s_ in (-1, 1):
                    for dy in (-th / 2, th / 2):
                        pts.append((r * ca - s_ * hw * sa, y + dy, r * sa + s_ * hw * ca))
            f.hull(tipk if (tipk and j == seg - 1) else k, pts)
        if rib:
            p0 = (r0 + L * 0.1) * ca, lift + th / 2, (r0 + L * 0.1) * sa
            p1 = (r0 + L * 0.7) * ca, lift + cup * 0.49 + th / 2, (r0 + L * 0.7) * sa
            f.st(rib, p0, p1, 0.05, 0.05)
    return f


def bell(x, c, M, r, h, k=B, k2=None, clap=DK, n=10, flare=0.18):
    """bell / campanula flower opening along local -Y of frame (M, c): dome at top (c), rim at y = -h. Added in wave 4."""
    f = x.sub(M, c)
    prof = ((0.0, 0.42), (0.25, 0.62), (0.55, 0.78), (0.8, 0.9), (1.0, 1.0 + flare))
    for (t0, q0), (t1, q1) in zip(prof[:-1], prof[1:]):
        f.hull(k, [(r * q * math.cos(2 * math.pi * i / n), -h * t, r * q * math.sin(2 * math.pi * i / n))
                       for (t, q) in ((t0, q0), (t1, q1)) for i in range(n)])
    f.cyl(k2 or k, (0, 0.02, 0), r * 0.44, 0.1, n=n)
    f.ring(k2 or k, (0, -h * 0.97, 0), r * (1.0 + flare) - 0.02, r * (1.06 + flare), h * 0.1, n=n)
    if clap: f.ball(clap, (0, -h * 0.98, 0), r * 0.22, n=6)
    return f


# ============================================================================= wave 5 helpers (additive)
def lathe(x, k, c, prof, n=10, M=None, lobes=0, dent=0.14, kinds=None, rot=0.0, fine=False):
    """solid of revolution around local +Y of frame (M, c): prof = [(y, r), ...] bottom -> top (r may be 0 at the ends).
    lobes > 0: pumpkin / gourd ribs - every lobe is its own wedge (edges dented by 'dent'), kinds alternate per lobe;
    fine=True samples 5 points per lobe edge (rounder, ~2x tris), default 3.
    Reads as a real round fruit (pumpkin, gourd, bulb, pod) instead of a cube. Added in wave 5."""
    f = x.sub(M, c)
    if not lobes:
        for j, ((y0, r0), (y1, r1)) in enumerate(zip(prof[:-1], prof[1:])):
            pts = []
            for (y, r) in ((y0, r0), (y1, r1)):
                if r < 0.005: pts.append((0, y, 0)); continue
                pts += [(r * math.cos(rot + 2 * math.pi * i / n), y, r * math.sin(rot + 2 * math.pi * i / n)) for i in range(n)]
            f.hull(kinds[j % len(kinds)] if kinds else k, pts)          # no lobes: kinds cycle per section (bands)
        return f
    span = 2 * math.pi / lobes
    for j in range(lobes):
        kk = kinds[j % len(kinds)] if kinds else k; a = rot + span * j
        for (y0, r0), (y1, r1) in zip(prof[:-1], prof[1:]):
            pts = [(0, y0, 0), (0, y1, 0)]
            for (y, r) in ((y0, r0), (y1, r1)):
                if r < 0.005: continue
                for (u, q) in (((-0.5, 1 - dent), (-0.25, 1 - dent * 0.3), (0.0, 1.0), (0.25, 1 - dent * 0.3), (0.5, 1 - dent)) if fine else ((-0.5, 1 - dent), (0.0, 1.0), (0.5, 1 - dent))):
                    t = a + u * span; pts.append((r * q * math.cos(t), y, r * q * math.sin(t)))
            f.hull(kk, pts)
    return f


SPHERE = [(-1.0, 0.0), (-0.8, 0.6), (-0.4, 0.92), (0.0, 1.0), (0.4, 0.92), (0.8, 0.6), (1.0, 0.0)]


def puff(x, k, c, r, ry=None, n=10, kinds=None, M=None, rot=0.0):
    """round lathe ball (n-gon slices) centred on c: r = radius, ry = half height; kinds = colour bands bottom->top.
    Rounder than vball and free of axis-aligned faces (no coplanar fights between neighbouring puffs). Wave 5."""
    ry = r if ry is None else ry
    return lathe(x, k, (c[0], c[1], c[2]), [(y * ry, q * r) for (y, q) in SPHERE], n=n, M=M, kinds=kinds, rot=rot)


def lobed_leaf(x, k, base, M, L, W, lobes=5, spread=110, th=0.1, rib=None, seg=5, kinds=None, droop=0.25, tipk=None):
    """palmate leaf (pumpkin / squash / maple-ish) in frame (M, base): lobes fanned in the local XZ plane around +X
    (spread degrees in total), the middle lobe longest; each lobe lifted a little (no coplanar overlaps). Wave 5."""
    f = x.sub(M, base)
    for i in range(lobes):
        o = i - (lobes - 1) / 2; a = D(spread) * o / max(1, lobes - 1); s_ = 1.0 - 0.16 * abs(o)
        vleaf(f, kinds[i % len(kinds)] if kinds else k, a, (0, th * 0.22 * (i % 2) + 0.01 * abs(o), 0), L * s_, W * s_,
              rise=0.15, droop=droop, th=th, n=seg, r0=0.0, rib=rib, tipk=tipk)
    f.cyl(kinds[0] if kinds else k, (0, 0, 0), W * 0.28, th * 1.3, n=8)
    return f



# ============================================================================= wave 6 helpers (additive)
# heart moved here from themes/floppy.py (floppy keeps its own copy, unchanged); oak_leaf / palm_frond / helmet_dome new.
def _hs(t):
    return (0.86 + 0.14 * math.sin(math.pi / 2 * t / 0.3)) if t < 0.3 else max(0.08, math.cos(math.pi / 2 * (t - 0.3) / 0.7) ** 0.8)


def heart(x, k, base, L, W, M, rise=0.3, droop=0.8, vein=None, th=0.1, n=7):
    """heart / elephant-ear / floppy-ear leaf in frame (M, base): blade along local +X (face +Y), two basal lobes back"""
    f = x.sub(M, base)
    vleaf(f, k, 0.0, (0, 0, 0), L, W, rise=rise, droop=droop, th=th, n=n, r0=0.0, rib=vein, shape=_hs)
    for sg in (-1, 1):
        vleaf(f, k, D(150 * sg), (0.02, -0.02, 0), L * 0.3, W * 0.42, rise=0.05, droop=0.15, th=th * 0.9, n=3, r0=0.0)
    if vein:
        yv = lambda t: rise * t - droop * t * t + th * 0.25 + 0.015
        for t in (0.18, 0.36, 0.54):
            t2 = t + 0.14; w2 = W / 2 * _hs(t2) * 0.8
            for sg in (-1, 1): f.st(vein, (L * t, yv(t), 0), (L * t2, yv(t2), sg * w2), 0.05, th * 0.5 + 0.03, up=(0, 1, 0))
    return f


def oak_leaf(x, k, base, M, L, W, lobes=3, th=0.1, rib=None, kinds=None, droop=0.2, tipk=None):
    """pinnately lobed oak leaf in frame (M, base): midrib blade along local +X (face +Y) + rounded side lobes.
    Lobes are thinner than the midrib blade (their faces stay inside it -> no coplanar overlaps). Wave 6 (hardhat)."""
    f = x.sub(M, base); rise = 0.1
    vleaf(f, k, 0.0, (0, 0, 0), L, W * 0.42, rise=rise, droop=droop, th=th, n=6, r0=0.0, rib=rib, tipk=tipk)
    for i in range(lobes):
        t = 0.24 + 0.52 * i / max(1, lobes - 1); y = rise * t - droop * t * t
        s_ = 1.0 - 0.3 * abs(t - 0.5)
        for sg in (-1, 1):
            kk = kinds[(i + (sg > 0)) % len(kinds)] if kinds else k
            vleaf(f, kk, D(sg * 52), (L * t, y, 0), W * 0.52 * s_, W * 0.36 * s_, rise=0.02, droop=0.08,
                  th=th * (0.82 - 0.08 * (i % 2)), n=3, r0=0.0, shape=lambda u: max(0.45, math.sin(math.pi * (0.25 + 0.7 * u))))
    return f


def palm_frond(x, k, base, M, L, W, n=7, rise=0.35, droop=0.9, th=0.07, rib=None, kinds=None, r=0.06, tipk=None):
    """arched pinnate palm / fern frond in frame (M, base): midrib along local +X arching (rise/droop), leaflets in pairs
    sloping forward and down (flat, face +Y). Alternate leaflets differ in thickness (no coplanar overlaps). Wave 6."""
    f = x.sub(M, base)
    yc = lambda t: rise * t - droop * t * t
    f.tube(rib or k, [(L * t, yc(t), 0) for t in (0.0, 0.33, 0.66, 1.0)], r, r * 0.45)
    for i in range(n):
        t = (i + 0.8) / (n + 0.6); p = Vector((L * t, yc(t), 0))
        ll = W * (0.35 + 0.65 * math.sin(math.pi * (0.15 + 0.8 * t)))
        for sg in (-1, 1):
            kk = (tipk if (tipk and i == n - 1) else (kinds[(i + (sg > 0)) % len(kinds)] if kinds else k))
            d = Vector((0.5, -0.22, sg * 1.0)).normalized()
            tv = th * (1.0 + 0.18 * (i % 2))
            f.taper(kk, tuple(p), tuple(p + d * ll), 0.3 * W, 0.05, up=(0, 1, 0), t0=tv, t1=tv * 0.7)
    return f


HELMET = [(0.0, 1.0), (0.22, 0.98), (0.45, 0.9), (0.68, 0.72), (0.86, 0.46), (0.97, 0.2), (1.0, 0.0)]


def helmet_dome(x, c, r, h, M=None, shell=B, brim=None, ridge=None, n=12, peak=0.35):
    """hard-hat / helmet / cap dome along local +Y of frame (M, c): lathe dome r x h, brim ring with a front (+Z) peak,
    centre ridge front->back. Returns the frame. Wave 6 (hardhat acorn caps, plunder/knight variations)."""
    f = lathe(x, shell, c, [(y * h, q * r) for (y, q) in HELMET], n=n, M=M)
    bk = brim or shell
    f.ring(bk, (0, 0.04 * h, 0), r * 0.9, r * 1.14, 0.08 * h + 0.04, n=n)
    f.hull(bk, [(sx * r * 0.62, yy, r * 0.8) for sx in (-1, 1) for yy in (0.0, 0.1 * h)] +
           [(sx * r * 0.5, yy, r * (1.14 + peak)) for sx in (-1, 1) for yy in (-0.02 * h, 0.06 * h)])
    if ridge:
        q = [(0, h * y + 0.02, r * z) for (z, y) in ((0.9, 0.3), (0.62, 0.78), (0.0, 1.03), (-0.62, 0.78), (-0.9, 0.3))]
        for p0, p1 in zip(q[:-1], q[1:]): f.st(ridge, p0, p1, 0.12 * r, 0.22 * r, up=(1, 0, 0))     # w = raised height, t = width across X
    return f



# ---- wave 8 (additive) -------------------------------------------------------------------------------------------
def torus(x, k, c, R0, r, M=None, n=14, m=8, kinds=None, top=False, a0=0.0, a1=2 * math.pi):
    """torus / donut / wheel rim around local +Y of frame (M, c): ring radius R0, tube radius r; n segments, m tube sides.
    top=True builds only the upper half tube (frosting / glaze cap, flat side at local y=0). kinds alternate per segment.
    Each segment is its own convex hull (inner chord filled, invisible). Added in wave 8 (donut, skipper)."""
    f = x.sub(M, c)
    for i in range(n):
        u = a0 + (a1 - a0) * i / n; v = a0 + (a1 - a0) * (i + 1) / n
        kk = kinds[i % len(kinds)] if kinds else k; pts = []
        for a in (u, v):
            for j in range(m + 1 if top else m):
                b = math.pi * j / m if top else 2 * math.pi * j / m
                rr = R0 + r * math.cos(b); pts.append((rr * math.cos(a), r * math.sin(b), rr * math.sin(a)))
        f.hull(kk, pts)
    return f


def disc(x, k, c, M, R_, th, n=16, grooves=(), gk=DK, label=None, lk=B2, hole=None, hk=DK, rot=None):
    """flat disc / record / pad around local +Y of frame (M, c): body cyl R_ x th, grooves = [(r0, r1), ...] thin rings
    standing 0.015 proud on both faces, label = centre disc radius (0.025 proud), hole = spindle hole plug. Wave 8."""
    f = x.sub(M, c)
    f.cyl(k, (0, 0, 0), R_, th, n=n, rot=rot)
    for (r0, r1) in grooves: f.ring(gk, (0, 0, 0), r0, r1, th + 0.03, n=n, rot=rot)
    if label: f.cyl(lk, (0, 0, 0), label, th + 0.05, n=n, rot=rot)
    if hole: f.cyl(hk, (0, 0, 0), hole, th + 0.08, n=8)
    return f



# ============================================================================= wave 10 helpers (additive)
def eyeball(x, c, r, look=(0, 0, 1), white=B4, iris=DK, pupil=EY):
    """round eye: white puff + iris disc + pupil looking along 'look' (copied from invader, wave 10)"""
    puff(x, white, c, r, n=8)
    d = Vector(look).normalized(); M = d.to_track_quat('Y', 'Z').to_matrix()
    puff(x, iris, tuple(Vector(c) + d * r * 0.72), r * 0.62, ry=r * 0.3, n=8, M=M)
    puff(x, pupil, tuple(Vector(c) + d * r * 0.93), r * 0.32, ry=r * 0.14, n=6, M=M)


def tentacle(x, pts, r0, r1, k=B, sk=B3, n=12, suck=True, side=(0, 0, 1), tipk=None):
    """tapering tentacle along a Catmull-Rom curve (r0 -> r1) with sucker puffs on the underside (copied from invader;
    'side' = vector the sucker side is perpendicular to; tipk = colour of the last segment). Returns the curve points."""
    c = crv(pts, n)
    for i in range(n):
        a, b = c[i], c[i + 1]; t = i / n; r = r0 + (r1 - r0) * t
        kk = tipk if (tipk and i >= n - 2) else k
        x.st(kk, tuple(a - (b - a) * 0.15), tuple(b + (b - a) * 0.15), 2 * r, 2 * r, up=(0, 0, 1))
        if suck and i % 2 == 1 and i < n - 2:
            d = (b - a).normalized(); nrm = d.cross(Vector(side)).normalized()
            if nrm.length < 0.5: continue
            if nrm.y > 0: nrm = -nrm
            puff(x, sk, tuple((a + b) / 2 + nrm * r * 0.9), r * 0.55, ry=r * 0.25, n=6, M=nrm.to_track_quat('Y', 'Z').to_matrix())
    return c


def horn(x, k, pts, r0, r1=0.0, n=6, seg=8, twist=0.0, bands=None, bk=None):
    """tapering horn / antler tine along a curve: seg stacked n-gon frustums, r0 at the base -> r1 at the tip;
    twist (turns) rotates the polygon along the length (spiral unicorn horn); bands = every k-th segment in colour bk."""
    c = crv(pts, seg)
    for i in range(seg):
        a, b = c[i], c[i + 1]; d = (b - a).normalized()
        s1 = d.cross(Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))).normalized(); s2 = d.cross(s1).normalized()
        ra = r0 + (r1 - r0) * i / seg; rb = r0 + (r1 - r0) * (i + 1) / seg
        kk = bk if (bands and bk and i % bands == bands - 1) else k
        pts_ = []
        for (p, rr, tt) in ((a - d * 0.02, ra, i / seg), (b + d * 0.02, max(rb, 0.006), (i + 1) / seg)):
            for j in range(n):
                q = 2 * math.pi * (j / n + twist * tt)
                pts_.append(tuple(p + (s1 * math.cos(q) + s2 * math.sin(q)) * rr))
        x.hull(kk, pts_)
    return c


def orbit(x, c, r, n, M=None, kinds=(GL,), size=0.07, shard=False, phase=0.0, ry=None):
    """T3 floating orbit: n bits evenly on a circle of radius r in the local XZ plane of frame (M, c) (tilt it with M);
    puffs, or mini shards when shard=True. Clean ring of bits = readable 'magic', unlike random motes."""
    f = x.sub(M, c)
    for i in range(n):
        a = phase + 2 * math.pi * i / n; p = (r * math.cos(a), 0.0, r * math.sin(a)); kk = kinds[i % len(kinds)]
        if shard:
            tg = Vector((-math.sin(a), 0, math.cos(a))) * size * 1.6
            f.shard(kk, tuple(Vector(p) - tg), tuple(Vector(p) + tg), size * 0.7, n=4, tip=0.5, btip=0.5)
        else:
            puff(f, kk, p, size, ry=ry, n=6)
    return f
