# tlib: theme-generator toolkit on top of lib6 (v6 brick style).
# Coordinates are GAME studs (robot at ROBOT_SCALE 1.6), robot frame: origin = between the feet, +Y up, +Z = face.
# Paired parts (legs/arms/shoulders/wings) are authored for the LEFT side at +X; the right side is mirrored.
# Kinds (become the part-name suffix in Studio):
#   Body  Body2  Body3  -> theme paint (never retinted). Body2/Body3 export as <seg>_Paint2_Body / _Paint3_Body
#   Dark                -> theme graphite (never retinted)
#   Accent              -> rarity tint at runtime
#   Glow, Eyes          -> core energy colour at runtime (Neon)
#   Ring1, Ring2        -> core only, spin at runtime
import math
from mathutils import Vector, Matrix, Euler
from lib6 import Bld, SC, fb, fp, GLOWK
from lib2 import Part, H, bx, strip, mirror

TIER_EDGES = (6, 12, 19)   # rank < 6 -> T0, < 12 -> T1, < 19 -> T2, else T3


class Rar:
    """Rarity context for one item."""
    def __init__(self, rank):
        self.rank = rank
        self.t = sum(rank >= e for e in TIER_EDGES)        # 0..3
        self.p = min(1.0, rank / 25.0)                      # 0..1 continuous power

    def at(self, t):            # True when tier >= t
        return self.t >= t

    def pick(self, *vals):      # pick(v0, v1, v2, v3) by tier
        return vals[min(self.t, len(vals) - 1)]


def rotY(p, a):
    x, y, z = p; c, s = math.cos(a), math.sin(a)
    return (x * c + z * s, y, -x * s + z * c)


def rotX(p, a):
    x, y, z = p; c, s = math.cos(a), math.sin(a)
    return (x, y * c - z * s, y * s + z * c)


def rotZ(p, a):
    x, y, z = p; c, s = math.cos(a), math.sin(a)
    return (x * c - y * s, x * s + y * c, z)


class TB(Bld):
    """Bld + shape helpers used by the theme modules (all in game studs)."""

    # --- oriented box: centre c, half sizes h, Euler (rx, ry, rz) radians applied X then Y then Z
    def ob(s, kind, c, h, rot=(0, 0, 0), sym=False, flat=False):
        M = Euler(rot, 'XYZ').to_matrix()
        pts = [tuple(Vector(c) + M @ Vector(q)) for q in bx(-h[0], h[0], -h[1], h[1], -h[2], h[2])]
        s.hull(kind, pts, sym=sym, flat=flat)

    # --- stepped "voxel" ellipsoid made of n stacked slabs (reads as brick-built sphere)
    def vsphere(s, kind, c, r, n=3, sym=False, flat=False, squash=1.0):
        rx, ry, rz = (r, r, r) if not isinstance(r, (tuple, list)) else r
        ry *= squash
        for i in range(n):
            a = -1 + (2 * i + 1) / n
            k = math.sqrt(max(0.0, 1 - a * a)) * 0.92 + 0.08
            y0 = c[1] - ry + 2 * ry * i / n; y1 = y0 + 2 * ry / n
            s.b(kind, c[0] - rx * k, c[0] + rx * k, y0, y1, c[2] - rz * k, c[2] + rz * k, sym=sym, flat=flat)
        # cross bar for roundness
        s.b(kind, c[0] - rx, c[0] + rx, c[1] - ry * 0.34, c[1] + ry * 0.34, c[2] - rz * 0.55, c[2] + rz * 0.55, sym=sym, flat=flat)
        s.b(kind, c[0] - rx * 0.55, c[0] + rx * 0.55, c[1] - ry * 0.34, c[1] + ry * 0.34, c[2] - rz, c[2] + rz, sym=sym, flat=flat)

    # --- stepped pyramid / cone along +Y (n square slabs from r0 at y0 to r1 at y1)
    def vcone(s, kind, c, r0, r1, y0, y1, n=3, sym=False, flat=False, zs=1.0):
        for i in range(n):
            t = i / max(1, n - 1) if n > 1 else 0
            r = r0 + (r1 - r0) * t
            a = y0 + (y1 - y0) * i / n; b = y0 + (y1 - y0) * (i + 1) / n
            s.b(kind, c[0] - r, c[0] + r, a, b, c[2] - r * zs, c[2] + r * zs, sym=sym, flat=flat)

    # --- smooth tapered prism (convex hull of two rectangles) from a to b
    def taper(s, kind, a, b, w0, t0, w1, t1, up=(0, 0, 1), sym=False, flat=False):
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized(); u = Vector(up)
        side = d.cross(u)
        if side.length < 1e-4: side = d.cross(Vector((1, 0, 0)))
        side.normalize(); nrm = side.cross(d).normalized()
        pts = []
        for p, w, t in ((a, w0, t0), (b, w1, t1)):
            for sx in (-w / 2, w / 2):
                for sz in (-t / 2, t / 2):
                    pts.append(tuple(p + side * sx + nrm * sz))
        s.hull(kind, pts, sym=sym, flat=flat)

    # --- spike: tapered to a point
    def spike(s, kind, a, b, w, t=None, up=(0, 0, 1), sym=False):
        t = w if t is None else t
        s.taper(kind, a, b, w, t, w * 0.12, t * 0.12, up, sym)

    # --- flat convex polygon (u,v in plane) extruded: plane 'XY' (thickness along z), 'ZY' (along x), 'XZ' (along y)
    def plate(s, kind, plane, poly, t0, t1, sym=False, flat=False):
        pts = []
        for (u, v) in poly:
            for t in (t0, t1):
                if plane == 'XY': pts.append((u, v, t))
                elif plane == 'ZY': pts.append((t, v, u))
                else: pts.append((u, t, v))
        s.hull(kind, pts, sym=sym, flat=flat)

    # --- polyline of bricks (stepped "tentacle" / rope), radii taper r0->r1
    def chain(s, kind, pts, r0, r1, step=None, kinds=None, sym=False, flat=False):
        segs = list(zip(pts[:-1], pts[1:]))
        tot = sum((Vector(b) - Vector(a)).length for a, b in segs)
        acc = 0.0; k = 0
        for a, b in segs:
            a, b = Vector(a), Vector(b); L = (b - a).length
            st = step or max(0.08, min(r0, r1) * 1.6)
            m = max(1, int(L / st))
            for i in range(m):
                c = a.lerp(b, (i + 0.5) / m)
                f = (acc + L * (i + 0.5) / m) / tot
                r = r0 + (r1 - r0) * f
                kd = kinds[k % len(kinds)] if kinds else kind
                s.b(kd, c.x - r, c.x + r, c.y - r, c.y + r, c.z - r, c.z + r, sym=sym, flat=flat)
                k += 1
            acc += L

    # --- row of teeth (small downward wedges) on face plane
    def teeth(s, kind, face, pl, u0, u1, v, n, h=0.12, t=0.06, down=True, sym=False):
        w = (u1 - u0) / n
        for i in range(n):
            a = u0 + i * w
            tip = v - h if down else v + h
            q = [(a + w * 0.08, v), (a + w * 0.92, v), (a + w * 0.5, tip)]
            pts = [fp(face, pl, uu, vv, tt) for (uu, vv) in q for tt in (0, t)]
            s.hull(kind, pts, sym=sym, flat=True)

    # --- octagonal (n-gon) ring facing +Z, centred at (cx, cy), radial band r0..r1, depth z0..z1
    def ring_xy(s, kind, cx, cy, r0, r1, z0, z1, n=8, rot=math.pi / 8, sym=False, flat=False):
        for i in range(n):
            a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
            q = [(cx + r * math.cos(a), cy + r * math.sin(a)) for a in (a0, a1) for r in (r0, r1)]
            s.hull(kind, [(u, v, z) for (u, v) in q for z in (z0, z1)], sym=sym, flat=flat)

    # --- glowing strip (thin neon line on a face) only if cond
    def neon(s, cond, face, pl, u0, u1, v0, v1, t=0.03, sym=False, kind='Glow'):
        if cond:
            s.f(kind, face, pl, u0, u1, v0, v1, 0, t, sym=sym)


def make(name, paired=False, sidename=''):
    p = Part(name, paired=paired, sidename=sidename)
    return p, TB(p)


def xform(part, scale=1.0, offset=(0, 0, 0), rot_y=0.0):
    """scale (around origin) then rotate about Y then translate; offset in GAME studs"""
    o = tuple(c * SC for c in offset)
    def tr(p):
        q = (p[0] * scale, p[1] * scale, p[2] * scale)
        if rot_y: q = rotY(q, rot_y)
        return (q[0] + o[0], q[1] + o[1], q[2] + o[2])
    out = []
    for sd, k, pc in part.pieces:
        q = dict(pc)
        q['pts'] = [tr(p) for p in pc['pts']]
        out.append((sd, k, q))
    part.pieces = out


def remap(part, mapping):
    """rename kinds, e.g. {'Body': 'Body2'}"""
    part.pieces = [(sd, mapping.get(k, k), pc) for (sd, k, pc) in part.pieces]


def merge(dst, src):
    dst.pieces.extend(src.pieces)
