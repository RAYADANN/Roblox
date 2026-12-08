# MOTHER TREE - hub centrepiece of "Roll A Plant!" (replaces the Assembly Titan in Workspace.BYPC_Mainframe.Titan).
# Coordinates in GAME studs: origin = ground centre of BYPC_Mainframe pivot, +Y up, +Z = front (toward spawn).
# Brick + studs style through titan_v2 lib (lib6/tlib). One MeshPart per (part, kind).
# Hooks kept for code: Core_Glow (seed-heart, Outbreak boss anchor + TitanCoreController pulse), Core_Ring1/2 (spin
# around CoreAxis=+Z), Shards_Shard (floating leaves, bobbed by TitanAmbianceController).
# usage (interactive Blender): exec(open(.../mothertree.py).read()); build_all(outdir)
import sys, os, math, random, json
SRC = 'C:/Projects/Roblox/RollPC/models/titan_v2/src'
for p in (SRC, SRC + '/lib'):
    if p not in sys.path: sys.path.insert(0, p)
import bpy
from mathutils import Vector
import lib6
from lib2 import cyl_between
from tlib import make

PI = math.pi
HEART = (0.0, 38.0, 10.6)        # seed-heart centre (studs, local)

COLORS = {
    'Bark': (0.45, 0.29, 0.18), 'Bark2': (0.27, 0.17, 0.11), 'Moss': (0.36, 0.58, 0.20),
    'Leaf': (0.24, 0.58, 0.22), 'Leaf2': (0.48, 0.79, 0.27), 'LeafD': (0.13, 0.38, 0.19),
    'Blossom': (1.00, 0.60, 0.76), 'Fruit': (1.00, 0.70, 0.30), 'Glow': (0.42, 1.00, 0.62),
    'Hollow': (0.11, 0.07, 0.06),
    'Heart': (1.00, 0.86, 0.34), 'Ring1': (0.30, 0.62, 0.20), 'Ring2': (0.98, 0.76, 0.28),
    'Shard': (0.62, 0.92, 0.30),
    'AMoss': (0.33, 0.60, 0.22), 'Rock': (0.50, 0.52, 0.49), 'Cap': (0.90, 0.26, 0.20), 'Stem': (0.96, 0.91, 0.78),
    'Flower': (1.00, 0.84, 0.25), 'Lamp': (1.00, 0.76, 0.42), 'Wood': (0.52, 0.34, 0.21),
}
NEON = ('Fruit', 'Glow', 'Heart', 'Lamp')
NAMEMAP = {'Core_Heart': 'Core_Glow'}   # the heart must be called Core_Glow (Outbreak.NOM_COEUR_TITAN)


def rod(g, kind, a, b, r, seg=6, r2=None):
    g.hull(kind, cyl_between(Vector(a), Vector(b), r, seg=seg, r2=r2))


def octl(g, kind, y0, y1, r0, r1, cx=0.0, cz=0.0, n=8, a0=0.0, sx=1.0, sz=1.0, c1=None):
    c1 = c1 or (cx, cz)
    pts = []
    for (y, r, (x, z)) in ((y0, r0, (cx, cz)), (y1, r1, c1)):
        for k in range(n):
            a = a0 + 2 * PI * k / n
            pts.append((x + r * sx * math.cos(a), y, z + r * sz * math.sin(a)))
    g.hull(kind, pts)


def trunk_r(y):
    return 8.8 + 6.6 * math.exp(-y / 4.0) + 1.6 * max(0.0, (y - 34) / 16) ** 1.5


def trunk_c(y):
    return (1.3 * math.sin(y / 13.0), -0.8 * math.sin(y / 17.0 + 0.6))


def leaf_blob(g, kind, c, r, rng, n=4):
    """stepped voxel cloud: a vsphere + 2-3 offset lumps, so the canopy reads as built from leaf bricks"""
    g.vsphere(kind, c, r, n=n)
    rx, ry, rz = r
    for _ in range(3):
        a = rng.uniform(0, 2 * PI)
        o = (c[0] + math.cos(a) * rx * 0.55, c[1] + rng.uniform(-0.2, 0.35) * ry, c[2] + math.sin(a) * rz * 0.55)
        s = rng.uniform(0.45, 0.62)
        g.vsphere(kind, o, (rx * s, ry * s * 1.1, rz * s), n=3)


def build():
    rng = random.Random(7)
    tp, t = make('Tree')
    # ---------------------------------------------------------------- trunk: twisted stacked octagons
    H = 46.0
    ys = [0.0]
    while ys[-1] < H:
        ys.append(ys[-1] + (1.6 if ys[-1] < 8 else 2.4))
    for i, (y0, y1) in enumerate(zip(ys[:-1], ys[1:])):
        c0, c1 = trunk_c(y0), trunk_c(y1)
        a0 = y0 * 0.045
        octl(t, 'Bark', y0, y1, trunk_r(y0), trunk_r(y1), c0[0], c0[1], n=9, a0=a0, c1=c1)
    # twisted bark ridges (helix strips) + moss patches
    for k in range(7):
        a_base = 2 * PI * k / 7 + 0.3
        prev = None
        for y in [v * 2.6 for v in range(0, 20)]:
            a = a_base + y * 0.05
            r = trunk_r(y) + 0.35
            cx, cz = trunk_c(y)
            p = (cx + r * math.cos(a), y, cz + r * math.sin(a))
            if prev is not None:
                # leave the hollow (front, y 33-50) clean
                if not (28 < y < 48 and math.sin(a) > 0.55):
                    t.st('Bark2', prev, p, 1.9, 1.3, up=(math.cos(a), 0, math.sin(a)))
            prev = p
    for _ in range(26):
        y = rng.uniform(3, 46); a = rng.uniform(0, 2 * PI)
        if 27 < y < 48 and math.sin(a) > 0.4: continue
        r = trunk_r(y) + 0.2; cx, cz = trunk_c(y)
        t.ob('Moss', (cx + r * math.cos(a), y, cz + r * math.sin(a)), (rng.uniform(1.2, 2.4), rng.uniform(0.6, 1.4), 0.7),
             rot=(0, -a + PI / 2, 0))
    # ---------------------------------------------------------------- hollow with the seed-heart
    hx, hy, hz = HEART
    oval = [(5.6 * math.cos(2 * PI * k / 14), 7.6 * math.sin(2 * PI * k / 14)) for k in range(14)]
    t.hull('Hollow', [(x, hy + y, hz - 0.9) for x, y in oval] + [(x * 0.8, hy + y * 0.8, 2.0) for x, y in oval])
    for k in range(14):  # thick bark lips around the hollow
        a = 2 * PI * k / 14
        x, y = 6.4 * math.cos(a), 8.4 * math.sin(a)
        t.ob('Bark2', (x, hy + y, hz - 0.6), (1.5, 1.6, 1.4 + 0.5 * (k % 2)), rot=(0, 0, a))
    t.ob('Moss', (0, hy + 8.6, hz - 0.2), (3.4, 0.8, 1.6))
    # glowing veins: from the hollow rim down the trunk into the roots
    VEIN_A = (0.55, 1.15, 1.95, 2.55, 3.6, 4.5, 5.4)
    for a_base in VEIN_A:
        prev = None
        for i in range(12):
            y = 31.0 - i * 2.8
            a = a_base + 0.35 * math.sin(i * 0.9 + a_base) - y * 0.01
            r = trunk_r(max(y, 0)) + 0.55
            cx, cz = trunk_c(max(y, 0))
            p = (cx + r * math.cos(a), max(y, 0.3), cz + r * math.sin(a))
            if prev is not None:
                t.st('Glow', prev, p, 0.55, 0.3, up=(math.cos(a), 0, math.sin(a)))
            prev = p
    # ---------------------------------------------------------------- roots
    ROOTS = [(-0.15, 33, 5.5), (0.45, 30, 4.0), (1.1, 26, 2.6), (2.05, 26, 2.6), (2.75, 31, 4.5), (3.45, 34, 6.0),
             (4.15, 30, 5.5), (4.85, 33, 6.0), (5.55, 29, 5.0)]
    for (a, L, hmax) in ROOTS:
        pts = []
        n = 9
        for i in range(n + 1):
            s = i / n
            r = 6.5 + s * L
            aa = a + 0.18 * math.sin(s * 5 + a * 3)
            # arch: rises near the trunk, dips, a second hump, sinks at the tip
            y = hmax * (1 - s) ** 1.4 + 1.2 * math.sin(s * PI * 2.2) * (1 - s) - (0.9 if i == n else 0)
            pts.append(((r * math.cos(aa), max(y, -0.6), r * math.sin(aa)), 4.6 * (1 - s) + 1.1))
        for (p0, w0), (p1, w1) in zip(pts[:-1], pts[1:]):
            d = Vector(p1) - Vector(p0)
            side = Vector((-d.z, 0, d.x)).normalized()
            q = []
            for (p, w) in ((p0, w0), (p1, w1)):
                for sgn in (-1, 1):
                    c = Vector(p) + side * sgn * w / 2
                    q += [(c.x, -0.3, c.z), (c.x, p[1] + w * 0.55, c.z)]
            t.hull('Bark', q)
        for i in range(1, n - 2, 2):  # vein along the root top
            (p0, w0), (p1, w1) = pts[i], pts[i + 1]
            t.st('Glow', (p0[0], p0[1] + w0 * 0.55 + 0.05, p0[2]), (p1[0], p1[1] + w1 * 0.55 + 0.05, p1[2]), 0.45, 0.25,
                 up=(0, 1, 0))
        for i in (2, 5):  # moss tufts on roots
            p, w = pts[i]
            t.ob('Moss', (p[0], p[1] + w * 0.55 + 0.2, p[2]), (w * 0.4, 0.4, w * 0.35), rot=(0, rng.uniform(0, PI), 0))
    # ---------------------------------------------------------------- branches + canopy
    top = Vector((trunk_c(H)[0], H, trunk_c(H)[1]))
    BR = [(0.25, 21, 55), (1.35, 19, 57), (2.3, 21, 54), (3.2, 20, 56), (4.15, 21, 55), (5.15, 20, 57)]
    tips = []
    for (a, R, y) in BR:
        d = Vector((math.cos(a), 0, math.sin(a)))
        p0 = top + d * 3.0 + Vector((0, -5, 0))
        p1 = Vector((d.x * R * 0.55, y - 5, d.z * R * 0.55))
        p2 = Vector((d.x * R, y - 1, d.z * R))
        rod(t, 'Bark', tuple(p0), tuple(p1), 3.6, seg=7, r2=2.6)
        rod(t, 'Bark', tuple(p1), tuple(p2), 2.6, seg=7, r2=1.6)
        t.st('Bark2', tuple(p0 + Vector((0, 2.8, 0))), tuple(p1 + Vector((0, 2.2, 0))), 1.4, 1.0, up=(0, 1, 0))
        # side twig
        q = p1.lerp(p2, 0.4); e = q + Vector((-d.z, 0.4, d.x)) * 9
        rod(t, 'Bark2', tuple(q), tuple(e), 1.3, seg=6, r2=0.7)
        tips.append((p2, d, e))
    rod(t, 'Bark', tuple(top + Vector((0, -6, 0))), (0, 66, 0), 4.4, seg=7, r2=2.4)
    # canopy: a dome of big round lobes (outer ring, inner ring, crown) - dark underside, body, sunlit tops,
    # plus hanging leaf fringes so the underside never reads as a flat slab
    def lobe(c, r, top=True):
        x, y, z = c
        g_ = t
        g_.vsphere('LeafD', (x, y - r[1] * 0.35, z), (r[0] * 0.92, r[1] * 0.7, r[2] * 0.92), n=5)
        g_.vsphere('Leaf', (x, y + r[1] * 0.1, z), r, n=7)
        for _ in range(3):
            a_ = rng.uniform(0, 2 * PI)
            s_ = rng.uniform(0.45, 0.6)
            g_.vsphere('Leaf', (x + math.cos(a_) * r[0] * 0.62, y + rng.uniform(0.0, 0.4) * r[1], z + math.sin(a_) * r[2] * 0.62),
                       (r[0] * s_, r[1] * s_ * 1.2, r[2] * s_), n=4)
        if top:
            g_.vsphere('Leaf2', (x * 0.97, y + r[1] * 0.72, z * 0.97), (r[0] * 0.6, r[1] * 0.32, r[2] * 0.6), n=3)
    for k in range(8):
        a = 2 * PI * k / 8 + 0.2
        R_ = 21.0 + 2.5 * math.sin(k * 1.7)
        c = (R_ * math.cos(a), 55.0 + 2.0 * math.sin(k * 2.3), R_ * math.sin(a))
        lobe(c, (10.5, 7.0, 10.5))
        for j in range(5):   # leaf fringe hanging from the outer rim
            aj = a + (j - 2) * 0.16
            rj = R_ + rng.uniform(2.0, 7.0)
            hj = rng.uniform(2.5, 6.0)
            x, z = rj * math.cos(aj), rj * math.sin(aj)
            yb = c[1] - 5.5
            t.b('LeafD', x - 0.9, x + 0.9, yb - hj, yb, z - 0.9, z + 0.9)
            t.b('Leaf', x - 0.6, x + 0.6, yb - hj - 1.0, yb - hj + 0.2, z - 0.6, z + 0.6)
    for k in range(6):
        a = 2 * PI * k / 6 + 0.6
        lobe((11.0 * math.cos(a), 65.0, 11.0 * math.sin(a)), (10.0, 7.0, 10.0))
    lobe((0, 72.0, 0), (11.0, 7.0, 11.0))
    t.vsphere('Leaf2', (1.0, 79.0, -1.0), (5.0, 2.2, 5.0), n=3)
    # blossoms on top of the canopy
    for _ in range(70):
        a = rng.uniform(0, 2 * PI); r = rng.uniform(4, 31)
        y = 79.0 - (r / 31.0) ** 1.4 * 17 + rng.uniform(-0.8, 0.8)
        c = (r * math.cos(a), y, r * math.sin(a))
        s = rng.uniform(0.6, 1.0)
        t.ob('Blossom', c, (0.9 * s, 0.45 * s, 0.9 * s), rot=(0, rng.uniform(0, PI), 0))
        t.ob('Blossom', (c[0], c[1] + 0.3 * s, c[2]), (0.5 * s, 0.4 * s, 1.25 * s),
             rot=(0, rng.uniform(0, PI), 0))
    # hanging lantern fruits (vine + glowing fruit + leaf cap)
    LAN = []
    for k in range(16):
        a = 2 * PI * k / 16 + rng.uniform(-0.12, 0.12)
        r = rng.uniform(13, 28) if k % 2 else rng.uniform(9, 16)
        y0 = 49.0 if r > 15 else 51.0
        L = rng.uniform(4.5, 10.0)
        x, z = r * math.cos(a), r * math.sin(a)
        if z > 4 and abs(x) < 10: L = 1.0   # keep the heart/boss view free
        t.st('Bark2', (x, y0, z), (x, y0 - L, z), 0.35, 0.35, up=(1, 0, 0))
        fy = y0 - L - 1.6
        s = rng.uniform(1.25, 1.8)
        t.vsphere('Fruit', (x, fy, z), (s, s * 1.2, s), n=4)
        t.ob('Leaf2', (x, fy + s * 1.2 + 0.2, z), (s * 0.8, 0.35, s * 0.8), rot=(0, 0.4, 0))
        t.ob('Leaf', (x + 0.7, fy + s * 1.2 + 0.5, z), (1.0, 0.18, 0.45), rot=(0, 0.2, 0.5))
        LAN.append((x, fy, z))
    # ---------------------------------------------------------------- seed-heart + rings (own part names for code)
    cp, c = make('Core')
    c.vsphere('Heart', HEART, (3.6, 4.6, 2.9), n=6)
    c.b('Heart', hx - 0.5, hx + 0.5, hy + 4.4, hy + 6.0, hz - 0.8, hz + 0.2)          # sprout tip on the seed
    c.ob('Heart', (hx + 1.0, hy + 6.2, hz - 0.3), (1.2, 0.3, 0.6), rot=(0, 0, 0.5))
    c.ring_xy('Ring1', hx, hy, 6.6, 7.6, hz + 0.2, hz + 1.2, n=14, rot=0)            # vine wreath
    for k in range(7):
        a = 2 * PI * k / 7
        c.ob('Ring1', (hx + 7.4 * math.cos(a), hy + 7.4 * math.sin(a), hz + 1.4), (1.3, 0.7, 0.35), rot=(0, 0, a + 0.9))
    c.ring_xy('Ring2', hx, hy, 4.9, 5.4, hz + 1.3, hz + 1.8, n=12, rot=0)             # golden seed ring
    for k in range(4):
        a = 2 * PI * k / 4 + PI / 4
        c.vsphere('Ring2', (hx + 5.15 * math.cos(a), hy + 5.15 * math.sin(a), hz + 1.9), (0.6, 0.6, 0.45), n=2)
    # ---------------------------------------------------------------- floating leaves (bobbed as one mesh)
    sp, s_ = make('Shards')
    FL = []
    for k in range(10):
        a = 2 * PI * k / 10 + 0.3
        r = rng.uniform(22, 34)
        y = rng.uniform(30, 52)
        x, z = r * math.cos(a), r * math.sin(a)
        L = rng.uniform(1.8, 2.8)
        yaw = rng.uniform(0, PI); tilt = rng.uniform(-0.5, 0.5)
        s_.ob('Shard', (x, y, z), (L, 0.18, L * 0.5), rot=(tilt, yaw, 0.2))
        s_.ob('Shard', (x, y + 0.2, z), (L * 0.55, 0.22, L * 0.75), rot=(tilt, yaw, 0.2))
        FL.append((x, y, z))
    # ---------------------------------------------------------------- ambiance (ground dressing)
    ap, g = make('Amb')
    for _ in range(26):   # moss mats between roots
        a = rng.uniform(0, 2 * PI); r = rng.uniform(10, 30)
        x, z = r * math.cos(a), r * math.sin(a)
        w = rng.uniform(2.5, 5.0)
        octl(g, 'AMoss', -0.2, rng.uniform(0.25, 0.6), w, w * 0.8, x, z, n=7, a0=rng.uniform(0, 2), sz=0.75)
    ROCKS = [(0.9, 24), (2.4, 21), (3.9, 25), (5.0, 22), (5.9, 27)]
    for (a, r) in ROCKS:
        x, z = r * math.cos(a), r * math.sin(a)
        for j, sc in enumerate((2.6, 1.6, 1.0)):
            ox, oz = (0, 0) if j == 0 else (rng.uniform(-3, 3), rng.uniform(-3, 3))
            octl(g, 'Rock', -0.3, sc * 1.4, sc * 1.3, sc * 0.8, x + ox, z + oz, n=6, a0=rng.uniform(0, 2))
            g.ob('AMoss', (x + ox, sc * 1.4 + 0.1, z + oz), (sc * 0.8, 0.25, sc * 0.6), rot=(0, rng.uniform(0, 2), 0))
    MUSH = [(1.7, 17), (3.0, 15.5), (4.4, 17), (5.75, 15.5)]
    VENTS = []
    for (a, r) in MUSH:
        x, z = r * math.cos(a), r * math.sin(a)
        for j, sc in enumerate((1.6, 1.1, 0.7)):
            ox, oz = (0, 0) if j == 0 else (math.cos(a + j * 2) * 2.2, math.sin(a + j * 2) * 2.2)
            h = 2.2 * sc + 0.5
            octl(g, 'Stem', -0.2, h, 0.55 * sc, 0.45 * sc, x + ox, z + oz, n=6)
            octl(g, 'Cap', h - 0.2, h + 0.7 * sc, 1.8 * sc, 1.5 * sc, x + ox, z + oz, n=8)
            octl(g, 'Cap', h + 0.7 * sc, h + 1.2 * sc, 1.3 * sc, 0.6 * sc, x + ox, z + oz, n=8)
            for q in range(3):
                aq = q * 2.1 + j
                g.b('Stem', x + ox + math.cos(aq) * sc - 0.22, x + ox + math.cos(aq) * sc + 0.22, h + 0.65 * sc, h + 0.95 * sc,
                    z + oz + math.sin(aq) * sc - 0.22, z + oz + math.sin(aq) * sc + 0.22)
        VENTS.append((x, 1.5, z))
    for _ in range(22):   # flower clusters
        a = rng.uniform(0, 2 * PI); r = rng.uniform(11, 31)
        if r < 22 and 1.2 < a < 1.95: continue
        x, z = r * math.cos(a), r * math.sin(a)
        for q in range(3):
            fx_, fz = x + rng.uniform(-1.4, 1.4), z + rng.uniform(-1.4, 1.4)
            hh = rng.uniform(0.9, 1.8)
            g.b('AMoss', fx_ - 0.12, fx_ + 0.12, 0, hh, fz - 0.12, fz + 0.12)
            g.ob('Flower', (fx_, hh + 0.15, fz), (0.55, 0.18, 0.2), rot=(0, rng.uniform(0, PI), 0))
            g.ob('Flower', (fx_, hh + 0.15, fz), (0.2, 0.18, 0.55), rot=(0, rng.uniform(0, PI), 0))
            g.b('Wood', fx_ - 0.16, fx_ + 0.16, hh + 0.2, hh + 0.42, fz - 0.16, fz + 0.16)
    # small door + lantern at the trunk foot (scale cue), front-left
    da = 2.25
    rr = trunk_r(2.5) + 0.15
    dc = Vector((math.cos(da) * rr, 0, math.sin(da) * rr))
    n_ = Vector((math.cos(da), 0, math.sin(da))); sd = Vector((-n_.z, 0, n_.x))
    def P(u, y, w): v = dc + sd * u + n_ * w; return (v.x, y, v.z)
    g.hull('Wood', [P(u, y, w) for u in (-1.6, 1.6) for y in (0.0, 4.4) for w in (-0.6, 0.35)])
    g.hull('Wood', [P(u, y, w) for (u, y) in ((-1.6, 4.4), (1.6, 4.4), (-0.9, 5.4), (0.9, 5.4), (0, 5.7)) for w in (-0.6, 0.35)])
    for u in (-0.8, 0.0, 0.8):
        g.hull('Rock', [P(u + du, y, w) for du in (-0.08, 0.08) for y in (0.2, 4.6) for w in (0.35, 0.5)])
    g.hull('Lamp', [P(u, y, w) for u in (0.55, 0.85) for y in (2.1, 2.4) for w in (0.35, 0.6)])     # knob
    g.hull('Rock', [P(u, y, w) for u in (-2.3, 2.3) for y in (-0.2, 0.45) for w in (0.3, 2.4)])     # doorstep
    lp = Vector(P(3.4, 0, 1.2))
    g.b('Wood', lp.x - 0.25, lp.x + 0.25, 0, 4.2, lp.z - 0.25, lp.z + 0.25)
    g.b('Wood', lp.x - 0.7, lp.x + 0.7, 4.2, 4.5, lp.z - 0.7, lp.z + 0.7)
    g.b('Lamp', lp.x - 0.5, lp.x + 0.5, 4.5, 5.5, lp.z - 0.5, lp.z + 0.5)
    g.b('Wood', lp.x - 0.75, lp.x + 0.75, 5.5, 5.9, lp.z - 0.75, lp.z + 0.75)
    meta = {'heart': HEART, 'lanterns': LAN, 'floating': FL, 'vents': VENTS, 'door_lamp': (lp.x, 5.0, lp.z),
            'roots': ROOTS}
    return [tp, cp, sp, ap], meta


def build_all(out):
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_homefile(use_empty=True, use_factory_startup=True)
    parts, meta = build()
    obs = []
    for p in parts:
        obs += lib6.realize(p)
    info = {}
    tot = 0
    for o in obs:
        k = o['kind']
        nm = NAMEMAP.get(o.name, o.name)
        o.name = nm
        m = bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k)
        m.diffuse_color = (*[cc ** 2.2 for cc in COLORS[k]], 1)
        o.data.materials.clear(); o.data.materials.append(m)
        n = sum(len(pl.vertices) - 2 for pl in o.data.polygons)
        tot += n
        vs = [o.matrix_world @ v.co for v in o.data.vertices]
        gs = [(v.x * 1.6, v.z * 1.6, -v.y * 1.6) for v in vs]   # lib2.P: game (x, y, z) -> blender (x, -z, y)
        mn = [min(v[i] for v in gs) for i in range(3)]
        mx = [max(v[i] for v in gs) for i in range(3)]
        info[nm] = {'kind': k, 'tris': n, 'min': mn, 'max': mx, 'color': COLORS[k], 'neon': k in NEON}
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'mothertree.blend'))
    json.dump({'parts': info, 'meta': meta, 'tris': tot}, open(os.path.join(out, 'mothertree.json'), 'w'), indent=1)
    return tot, {k: v['tris'] for k, v in info.items()}


def export(out, tag):
    p = os.path.join(out, 'mothertree_%s.fbx' % tag)
    bpy.ops.export_scene.fbx(filepath=p, use_selection=False, apply_unit_scale=True, axis_forward='-Z', axis_up='Y',
                             mesh_smooth_type='FACE')
    return p
