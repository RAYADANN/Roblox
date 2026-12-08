# CLAP — Core Dump components (rank 24, tier 3), Core Dump core (Cube Vault + clapper topper + film-reel ring)
# Read: movie clapperboard. Slate head with an open striped clapper crest, slate chest with chalk lines, film reels on
# the pads, vintage movie camera on the back, film-strip ribbon wings with lit frames, film-wrapped shins/forearms,
# gold star accents. Tier 3: big crest + wings, layered slates, lots of neon.
import base
from base import D, A, G, LX
from tlib import *
from w2clib import cyl, ring, gear, grid, stripes, bands, path

THEME = {
    'name': 'clap', 'core': 'cube',
    'colors': {'Body': (0.17, 0.17, 0.20), 'Body2': (0.96, 0.96, 0.94), 'Body3': (0.98, 0.76, 0.18),
               'Body4': (0.82, 0.10, 0.16), 'Dark': (0.05, 0.05, 0.07), 'Ring1': (0.26, 0.26, 0.30)},
}
SL, WH, GD, RC = 'Body', 'Body2', 'Body3', 'Body4'


def star(g, kind, c, r, t=0.06, face='F'):
    """5-point star on a front face (z = c[2]) — 5 convex spikes + pentagon centre"""
    x, y, z = c
    for k in range(5):
        a = math.pi / 2 + k * 2 * math.pi / 5
        a1 = a - math.pi / 5; a2 = a + math.pi / 5
        q = [(x + r * math.cos(a), y + r * math.sin(a)), (x + r * 0.42 * math.cos(a1), y + r * 0.42 * math.sin(a1)),
             (x + r * 0.42 * math.cos(a2), y + r * 0.42 * math.sin(a2)), (x, y)]
        g.hull(kind, [(u, v, z + w) for (u, v) in q for w in (0, t)])


def film(g, face, pl, u0, u1, v0, v1, vertical=True, frames=None, t=0.05):
    """film strip on a face: dark strip, white sprocket holes on both edges, lit frames"""
    g.f(D, face, pl, u0, u1, v0, v1, 0, t)
    w = u1 - u0
    if vertical:
        n = max(2, int((v1 - v0) / 0.16))
        for i in range(n):
            v = v0 + (i + 0.5) * (v1 - v0) / n
            for u in (u0 + w * 0.12, u1 - w * 0.12):
                g.f(WH, face, pl, u - 0.035, u + 0.035, v - 0.035, v + 0.035, t, t + 0.015, flat=True)
        nf = frames or max(1, int((v1 - v0) / (w * 0.9)))
        for i in range(nf):
            a = v0 + i * (v1 - v0) / nf
            g.f(G, face, pl, u0 + w * 0.26, u1 - w * 0.26, a + 0.04, a + (v1 - v0) / nf - 0.04, t, t + 0.02)


def clapper(g, x0, x1, y, z0, z1, ang=0.42, h=0.26, n=5, hinge_left=True):
    """clapper stick: striped bar hinged at x0, opened by ang (radians)"""
    L = x1 - x0
    def P(u, v): return (x0 + u * math.cos(ang) - v * math.sin(ang), y + u * math.sin(ang) + v * math.cos(ang))
    g.hull(SL, [(*P(u, v), z) for (u, v) in ((0, 0), (L, 0), (0, h), (L, h)) for z in (z0, z1)])
    w = L / (2 * n)
    for i in range(n):
        a = i * 2 * w + w * 0.2
        q = [(a, 0), (a + w, 0), (a + w + h * 0.6, h), (a + h * 0.6, h)]
        q = [(max(0, min(L, u)), v) for (u, v) in q]
        g.hull(WH, [(*P(u, v), z) for (u, v) in q for z in (z1, z1 + 0.03)], flat=True)
        g.hull(WH, [(*P(u, v), z) for (u, v) in q for z in (z0 - 0.03, z0)], flat=True)


def legs(p, g, R):
    base.legs(g, R, shell=SL, plate=SL, foot='claw', skip=('shinplate',))
    # film strip wrapped over the shin (front + outer side), gold toe caps, red carpet sole
    film(g, 'F', 0.60, LX - 0.40, LX + 0.40, 1.12, 1.86, frames=2)
    film(g, 'S', LX + 0.62, -0.40, 0.40, 1.12, 1.86, frames=2)
    g.b(RC, LX - 0.76, LX + 0.76, 0.0, 0.10, -1.04, 1.66)
    # slate thigh plate with diagonal stripes
    stripes(g, WH, SL, 'F', 0.64, LX - 0.46, LX + 0.46, 2.18, 2.42, 3)
    star(g, GD, (LX, 2.58, 0.66), 0.16)
    # gold lens kneecap
    cyl(g, GD, (LX, 2.02, 0.90), 0.28, 0.14, 'z', n=8)
    cyl(g, D, (LX, 2.02, 0.98), 0.18, 0.06, 'z', n=8)
    cyl(g, G, (LX, 2.02, 1.01), 0.10, 0.04, 'z', n=8)
    g.neon(True, 'S', LX + 0.70, -0.50, 0.50, 0.30, 0.34)


def torso(p, g, R):
    base.torso(g, R, shell=SL, chest=SL, belly=SL, skip=('pecs',))
    # slate chest: striped clapper bar across the top, chalk lines, gold star badges
    stripes(g, WH, SL, 'F', 0.70, -1.42, 1.42, 5.40, 5.74, 8, t=0.06)
    g.b(SL, -1.44, 1.44, 5.36, 5.42, 0.62, 0.78)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.80, sx * 1.42))
        g.b(SL, x0, x1, 4.40, 5.36, 0.70, 0.82)
        for y in (4.62, 4.90, 5.16):
            g.b(WH, x0 + 0.06, x1 - 0.06, y, y + 0.035, 0.82, 0.84, flat=True)          # chalk lines
        g.b(WH, x0 + 0.30, x0 + 0.33, 4.46, 5.30, 0.82, 0.84, flat=True)
    star(g, GD, (1.12, 4.04, 0.82), 0.22)
    star(g, GD, (-1.12, 4.04, 0.82), 0.22)
    g.neon(True, 'F', 0.84, 0.84, 1.38, 4.42, 4.46, sym=True)
    # red-carpet belt with gold buckle
    g.b(RC, -1.08, 1.08, 3.04, 3.28, -0.66, 0.70)
    g.b(GD, -0.22, 0.22, 3.00, 3.32, 0.70, 0.78)
    g.b(D, -0.10, 0.10, 3.10, 3.22, 0.78, 0.80)


def head(p, g, R):
    base.neck(g, R)
    # slate: black board with white frame lines and chalk text rows; eyes in the "SCENE" box
    g.b(SL, -0.86, 0.86, 6.12, 7.20, -0.56, 0.56)
    g.b(D, -0.90, 0.90, 6.10, 6.18, -0.60, 0.60)
    g.b(WH, -0.80, 0.80, 6.96, 7.00, 0.56, 0.58, flat=True)
    g.b(WH, -0.80, 0.80, 6.44, 6.48, 0.56, 0.58, flat=True)
    g.b(WH, -0.02, 0.02, 6.20, 6.44, 0.56, 0.58, flat=True)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.14, sx * 0.62))
        g.b(D, x0 - 0.03, x1 + 0.03, 6.58, 6.90, 0.56, 0.62)
        g.b('Eyes', x0, x1, 6.62, 6.86, 0.58, 0.66)
        g.b(WH, sx * 0.50 - 0.20, sx * 0.50 + 0.10, 6.28, 6.31, 0.56, 0.58, flat=True)
        g.b(WH, sx * 0.30 - 0.14, sx * 0.30 + 0.14, 6.34, 6.37, 0.56, 0.58, flat=True)
    # fixed striped bar on top of the slate
    stripes(g, WH, SL, 'F', 0.56, -0.86, 0.86, 7.00, 7.20, 5, t=0.05)
    g.b(SL, -0.90, 0.90, 7.20, 7.44, -0.30, 0.30)
    stripes(g, WH, SL, 'F', 0.30, -0.90, 0.90, 7.20, 7.44, 5, t=0.04)
    # open clapper (hinged left, raised to the right) = crest
    g.b(GD, -0.98, -0.72, 7.30, 7.58, -0.36, 0.36)
    cyl(g, GD, (-0.86, 7.50, 0.0), 0.12, 0.80, 'z', n=6)
    clapper(g, -0.86, 1.00, 7.50, -0.26, 0.26, ang=0.22, h=0.26, n=5)
    star(g, GD, (-0.86, 7.78, 0.27), 0.24)                                           # hinge star crest
    g.b(WH, -0.90, 0.90, 6.10, 6.14, 0.56, 0.60, flat=True)
    # gold star on the board corner + neon edge
    star(g, GD, (0.62, 6.30, 0.58), 0.16)
    g.neon(True, 'S', 0.86, -0.50, 0.50, 6.20, 6.24, sym=True)
    g.neon(True, 'F', 0.62, -0.84, 0.84, 6.12, 6.16)
    g.vent('K', -0.56, -0.40, 0.40, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    base.arms(g, R, shell=SL, gaunt=SL, skip=('gauntside', 'gauntfront'))
    # forearm = mini clapperboard on the outer side (striped top bar), film strip on the front
    g.f(SL, 'S', 2.74, -0.58, 0.58, 2.92, 3.70, 0, 0.12)
    for y in (3.12, 3.34, 3.54):
        g.f(WH, 'S', 2.86, -0.46, 0.46, y, y + 0.035, 0, 0.015, flat=True)
    stripes(g, WH, SL, 'S', 2.86, -0.58, 0.58, 3.70, 3.92, 4, t=0.05)
    g.f(GD, 'S', 2.86, -0.62, -0.44, 3.66, 3.96, 0, 0.10)
    film(g, 'F', 0.62, 1.66, 2.52, 2.90, 3.90, vertical=True, frames=2)
    g.neon(True, 'S', 2.92, -0.50, 0.50, 2.96, 3.00)
    # gold star knuckle
    star(g, GD, (2.08, 2.30, 0.72), 0.18)


def reel(g, c, r, axis='x', hole_k=None):
    """film reel disc: rim + spokes look via 5 holes + gold hub"""
    cyl(g, SL, c, r, 0.14, axis, n=12)
    ring(g, D, c, r - 0.06, r + 0.02, 0.18, axis, n=12)
    for k in range(5):
        a = math.pi / 2 + k * 2 * math.pi / 5
        from w2clib import _map
        cc = _map(axis, c, r * 0.55 * math.cos(a), r * 0.55 * math.sin(a), 0)
        cyl(g, hole_k or WH, cc, r * 0.20, 0.17, axis, n=6, flat=True)
    cyl(g, GD, c, r * 0.20, 0.22, axis, n=6)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=SL, layers=3, skip=('crest', 'side'))
    stripes(g, WH, SL, 'F', 0.76, 1.22, 2.84, 5.62, 5.86, 5, t=0.05)
    # big film reel standing on the pad (facing out) + film loop down the side
    reel(g, (2.06, 7.02, -0.10), 0.58, 'x')
    star(g, GD, (2.06, 6.12, 0.78), 0.26)
    g.b(GD, 2.96, 3.06, 5.70, 6.50, -0.72, 0.72)
    g.b(D, 1.86, 2.26, 6.80, 6.96, -0.36, 0.20)
    film(g, 'S', 3.02, -0.62, -0.34, 5.70, 6.90, frames=3)
    g.neon(True, 'K', -0.76, 1.30, 2.76, 6.62, 6.66)


def reactor(p, g, R):
    base.reactor(g, R, shell=SL)
    # vintage movie camera body with lens pointing back + two reels on top
    g.b(SL, -0.66, 0.66, 4.00, 5.30, -1.66, -0.98)
    g.b(D, -0.70, 0.70, 4.60, 4.70, -1.70, -0.96)
    cyl(g, D, (0.0, 4.60, -1.80), 0.30, 0.28, 'z', n=8)
    cyl(g, GD, (0.0, 4.60, -1.90), 0.34, 0.08, 'z', n=8)
    cyl(g, G, (0.0, 4.60, -1.93), 0.20, 0.04, 'z', n=8)
    reel(g, (0.0, 5.92, -1.04), 0.58, 'x')
    reel(g, (0.0, 6.10, -1.52), 0.42, 'x')
    g.b(D, -0.10, 0.10, 5.30, 5.50, -1.70, -0.98)
    stripes(g, WH, SL, 'K', -1.66, -0.66, 0.66, 4.06, 4.40, 5, t=0.05)
    g.neon(True, 'S', 0.66, -1.60, -1.04, 4.96, 5.02, sym=True)


def wings(p, g, R):
    base.wing_root(g, R)
    # two film-strip ribbons sweeping up and out, frames lit; gold spotlight at the tip
    def ribbon(pts, w=0.40):
        for (a, b) in zip(pts[:-1], pts[1:]):
            a, b = Vector(a), Vector(b)
            g.taper(D, tuple(a), tuple(b), w, 0.06, w, 0.06)
            d = (b - a); L = d.length; n = max(1, int(L / 0.16))
            side = Vector((-d.y, d.x, 0)).normalized()
            for i in range(n):
                c = a + d * ((i + 0.5) / n)
                for s_ in (-1, 1):
                    q = c + side * s_ * w * 0.38 + Vector((0, 0, -0.04))
                    g.b(WH, q.x - 0.03, q.x + 0.03, q.y - 0.03, q.y + 0.03, q.z - 0.02, q.z, flat=True)
            g.taper(G, tuple(a + d * 0.12 + Vector((0, 0, -0.035))), tuple(b - d * 0.12 + Vector((0, 0, -0.035))),
                    w * 0.42, 0.02, w * 0.42, 0.02)
    ribbon([(1.10, 5.60, -1.70), (1.80, 6.40, -1.74), (2.50, 7.30, -1.78), (3.30, 7.70, -1.80)])
    ribbon([(1.10, 5.30, -1.84), (2.00, 5.20, -1.85), (2.80, 5.60, -1.86), (3.36, 6.30, -1.87)], w=0.36)
    # gold stars riding the ribbon tips (no floating props)
    g.b(SL, 1.00, 1.56, 5.10, 6.10, -1.92, -1.56)                                   # slate clamp holding the reels
    stripes(g, WH, SL, 'S', 1.56, -1.92, -1.56, 5.84, 6.10, 2, t=0.04)
    star(g, GD, (3.20, 7.56, -1.76), 0.26)
    star(g, GD, (3.22, 6.16, -1.84), 0.22)
    star(g, GD, (1.90, 6.70, -1.62), 0.22)


def core(p, g, R):
    import corebase
    corebase.cube(g, R, body=SL, skip=('crown',))
    # mini clapperboard topper
    g.b(SL, -0.62, 0.62, 0.94, 1.28, -0.20, 0.20)
    stripes(g, WH, SL, 'F', 0.20, -0.62, 0.62, 1.10, 1.28, 4, t=0.04)
    g.b(GD, -0.72, -0.56, 1.24, 1.42, -0.16, 0.16)
    clapper(g, -0.64, 0.70, 1.36, -0.14, 0.14, ang=0.40, h=0.18, n=4)
    # film-reel ring with sprocket nodes (spins)
    g.ring('Ring1', 1.28, 0.20, 0.10, n=16, nodes=0.07, node_kind='Ring1')
