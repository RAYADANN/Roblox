# KNIGHT — Exploit components (rank 13, tier 2), Zero-Day core (Crystal pedestal holding a tiny great helm + sword)
# Read: medieval knight in plate armour — polished steel, royal-blue tabard with a gold cross, red plume.
# Head = great helm (flat top, cross visor slit, breaths, red plume); pads = layered pauldrons with a raised
# haute-piece ridge + gold edge; legs = greaves with a fan poleyn + pointed lamed sabatons; forearms = vambrace with a
# heater shield (blue, gold cross); back = two crossed swords behind a crest; wings = lances with swallow-tail pennons.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'knight', 'core': 'crystal',
    'colors': {'Body': (0.76, 0.79, 0.84), 'Body2': (0.12, 0.24, 0.62), 'Body3': (0.98, 0.76, 0.24),
               'Body4': (0.80, 0.10, 0.12), 'Dark': (0.13, 0.14, 0.17), 'Ring1': (0.98, 0.76, 0.24), 'Ring2': (0.76, 0.79, 0.84)},
}
STL, BLU, GOLD, RED = 'Body', 'Body2', 'Body3', 'Body4'


def heater(g, cx, cy, z, w, h, t=0.08, face='+z', crest=True, glow=False, plane='XY'):
    """heater shield (flat top, pointed bottom) in the XY plane at depth z (thickness toward +z), or ZY plane at x"""
    poly = [(-w, h * 0.45), (w, h * 0.45), (w, -h * 0.05), (w * 0.62, -h * 0.36), (0.0, -h * 0.55), (-w * 0.62, -h * 0.36), (-w, -h * 0.05)]
    def P(u, v, d):
        if plane == 'XY': return (cx + u, cy + v, z + d)
        return (z + d, cy + v, cx + u)                                             # ZY: cx is z centre, z is x plane
    g.hull(STL, [P(u * 1.08, v * 1.06 + (0.02 if v > 0 else 0), d) for (u, v) in poly for d in (0.0, t)])
    sg = 1 if t > 0 else -1
    g.hull(BLU, [P(u * 0.94, v * 0.92, d) for (u, v) in poly for d in (t, t + 0.03 * sg)])
    if crest:                                                                      # gold cross
        g.hull(GOLD, [P(u, v, d) for u in (-w * 0.12, w * 0.12) for v in (-h * 0.42, h * 0.36) for d in (t + 0.03 * sg, t + 0.06 * sg)])
        g.hull(GOLD, [P(u, v, d) for u in (-w * 0.72, w * 0.72) for v in (h * 0.05, h * 0.20) for d in (t + 0.03 * sg, t + 0.06 * sg)])
        if glow:
            g.hull(G, [P(u, v, d) for u in (-w * 0.08, w * 0.08) for v in (h * 0.08, h * 0.17) for d in (t + 0.06 * sg, t + 0.08 * sg)])


def sword(g, a, d, L, w=0.16, guard=0.70, glow=False, up=(0, 0, 1)):
    """sword from pommel a along d: pommel, grip, crossguard, blade with fuller"""
    a = Vector(a); d = Vector(d).normalized()
    ball(g, GOLD, tuple(a), 0.09, n=6)
    g.taper(D, tuple(a + d * 0.06), tuple(a + d * L * 0.20), 0.09, 0.09, 0.08, 0.08, up=up)
    gc = a + d * L * 0.22
    sd = d.cross(Vector(up)).normalized()
    g.taper(GOLD, tuple(gc - sd * guard / 2), tuple(gc + sd * guard / 2), 0.10, 0.12, 0.10, 0.12, up=tuple(d))
    for s in (-1, 1):
        ball(g, GOLD, tuple(gc + sd * s * guard / 2), 0.07, n=6)
    b0 = gc + d * 0.06; tip = a + d * L
    g.taper(STL, tuple(b0), tuple(tip - d * 0.22), w, 0.05, w * 0.85, 0.05, up=up)
    g.taper(STL, tuple(tip - d * 0.22), tuple(tip), w * 0.85, 0.05, 0.01, 0.01, up=up)
    g.taper(G if glow else D, tuple(b0 + d * 0.05), tuple(tip - d * 0.30), w * 0.25, 0.07, w * 0.18, 0.07, up=up)


def lames(g, x0, x1, y0, y1, z0, z1, n, k=STL, edge=D, step=0.03):
    """overlapping horizontal armour plates (each lower plate a bit wider)"""
    h = (y1 - y0) / n
    for i in range(n):
        e = step * i
        ya = y1 - (i + 1) * h; yb = y1 - i * h
        g.b(k, x0 - e, x1 + e, ya, yb, z0 - e, z1 + e)
        g.b(edge, x0 - e - 0.01, x1 + e + 0.01, ya, ya + 0.03, z0 - e - 0.01, z1 + e + 0.01, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # greave with a central ridge
        octcol(g, STL, LX, 0.0, 0.60, 1.10, 1.86)
        g.hull(STL, [(LX - 0.20, 1.12, 0.58), (LX + 0.20, 1.12, 0.58), (LX - 0.20, 1.86, 0.58), (LX + 0.20, 1.86, 0.58),
                     (LX, 1.12, 0.74), (LX, 1.86, 0.74)])
        g.b(GOLD, LX - 0.62, LX + 0.62, 1.78, 1.86, -0.62, 0.66)
        g.neon(R.at(1), 'S', LX + 0.62, -0.30, 0.30, 1.46, 1.49, t=0.03)
        g.neon(R.at(2), 'F', 0.66, LX - 0.03, LX + 0.03, 1.20, 1.70, t=0.10)

    def foot(g, R):                                                               # pointed sabaton with lames
        g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.14, -0.84, 0.92)
        g.b(STL, LX - 0.56, LX + 0.56, 0.14, 0.76, -0.80, 0.30)
        for i, z in enumerate((0.30, 0.56, 0.80)):
            w = 0.56 - i * 0.10; h = 0.70 - i * 0.14
            g.b(STL, LX - w, LX + w, 0.14, 0.14 + h, z - 0.02, z + 0.26)
            g.b(GOLD if i == 0 else D, LX - w - 0.01, LX + w + 0.01, 0.14 + h - 0.04, 0.14 + h + 0.01, z - 0.03, z + 0.27, flat=True)
        g.hull(STL, [(LX - 0.30, 0.14, 1.04), (LX + 0.30, 0.14, 1.04), (LX - 0.24, 0.40, 1.04), (LX + 0.24, 0.40, 1.04),
                     (LX - 0.05, 0.14, 1.50), (LX + 0.05, 0.14, 1.50), (LX, 0.22, 1.50)])
        g.b(GOLD, LX - 0.58, LX + 0.58, 0.66, 0.76, -0.82, 0.30)
        g.neon(R.at(1), 'S', LX + 0.56, -0.60, 0.20, 0.40, 0.43, t=0.03)

    def knee(g, R):                                                               # poleyn with side fan
        ball(g, STL, (LX, 2.00, 0.50), (0.36, 0.30, 0.26), n=8)
        g.hull(STL, [(LX + 0.40, 1.80, 0.30), (LX + 0.40, 2.20, 0.30), (LX + 0.52, 1.66, 0.00), (LX + 0.52, 2.34, 0.00),
                     (LX + 0.46, 1.80, 0.30), (LX + 0.46, 2.20, 0.30)])
        g.b(GOLD, LX - 0.06, LX + 0.06, 1.84, 2.18, 0.74, 0.78)
        if R.at(2):
            g.spike(STL, (LX, 2.04, 0.70), (LX, 2.10, 1.02), 0.16, 0.16, up=(1, 0, 0))

    def thigh(g, R):                                                              # cuisse lames + tabard skirt
        lames(g, LX - 0.58, LX + 0.58, 2.16, 2.70, -0.52, 0.56, 3)
    leg(g, R, thigh=STL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=STL, chest=STL, belly=STL, skip=('abs', 'pecs'))
    # blue tabard over the belly with a gold cross, fauld lames at the hips
    g.b(BLU, -0.84, 0.84, 3.12, 3.98, -0.60, 0.52)
    g.b(GOLD, -0.08, 0.08, 3.20, 3.90, 0.52, 0.56)
    g.b(GOLD, -0.40, 0.40, 3.62, 3.74, 0.52, 0.56)
    g.b(GOLD, -0.86, 0.86, 3.90, 3.98, -0.62, 0.54)
    for sx in (-1, 1):
        lames(g, *sorted((sx * 0.62, sx * 1.06)), 2.84, 3.30, -0.62, 0.66, 3)
    # breastplate: rounded pecs with a central ridge + gold edging
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(STL, x0, x1, 4.66, 5.66, 0.70, 0.84)
        g.b(STL, x0 + 0.06, x1 - 0.06, 4.76, 5.56, 0.84, 0.92)
        g.b(GOLD, x0, x1, 4.62, 4.70, 0.70, 0.88)
        g.neon(R.at(2), 'F', 0.92, x0 + 0.20, x1 - 0.20, 5.20, 5.24, t=0.02)
    g.b(GOLD, -0.94, 0.94, 5.70, 5.80, -0.64, 0.46)
    g.neon(R.at(1), 'F', 0.53, -0.80, 0.80, 3.15, 3.18, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # great helm: flat-top octagonal bucket
    octcol(g, STL, 0.0, -0.02, 0.66, 6.10, 7.50, rz=0.64)
    octcol(g, STL, 0.0, -0.02, 0.58, 7.50, 7.62, rz=0.56)
    octcol(g, D, 0.0, -0.02, 0.69, 6.10, 6.20, rz=0.67)
    g.hull(STL, [(-0.10, 6.16, 0.62), (0.10, 6.16, 0.62), (-0.10, 7.40, 0.62), (0.10, 7.40, 0.62), (0.0, 6.16, 0.74), (0.0, 7.40, 0.74)])
    # cross-shaped visor slit
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.10, sx * 0.56))
        g.b(D, x0, x1, 6.88, 7.02, 0.56, 0.66)
        g.b('Eyes', x0 + 0.04, x1 - 0.04, 6.91, 6.99, 0.62, 0.67)
    g.b(D, -0.06, 0.06, 6.40, 6.96, 0.70, 0.76)
    for (x, y) in ((0.24, 6.56), (0.38, 6.56), (0.24, 6.40), (0.38, 6.40), (0.52, 6.48)):   # breaths
        for sx in (-1, 1):
            g.b(D, sx * x - 0.035, sx * x + 0.035, y - 0.035, y + 0.035, 0.58, 0.66)
    # gold cross trim
    g.b(GOLD, -0.68, 0.68, 7.30, 7.38, -0.68, 0.64)
    g.b(GOLD, -0.05, 0.05, 7.02, 7.58, 0.62, 0.68)
    # red plume sweeping back from a gold crest holder
    octcol(g, GOLD, 0.0, -0.10, 0.10, 7.60, 7.74)
    pts = bezier((0.0, 7.70, -0.06), (0.0, 8.26, -0.34), (0.0, 7.80, -1.00), n=5)
    horn(g, RED, pts, 0.20, 0.10, n=8)
    for (y, z, r) in ((8.02, -0.34, 0.16), (7.88, -0.72, 0.13), (7.66, -1.00, 0.10)):
        ball(g, RED, (0.0, y, z), (0.08, r, r), n=6)
    g.neon(R.at(1), 'F', 0.62, -0.50, 0.50, 6.24, 6.27, t=0.03)


def arms(p, g, R):
    def fore(g, R):                                                               # vambrace + heater shield
        octcol(g, STL, 2.09, 0.0, 0.62, 2.84, 3.96)
        g.b(GOLD, 1.46, 2.72, 3.86, 3.96, -0.64, 0.64)
        heater(g, 0.0, 3.30, 2.70, 0.60, 1.46, t=0.08, plane='ZY', glow=R.at(2))
        g.neon(R.at(1), 'F', 0.64, 1.70, 2.48, 3.30, 3.33, t=0.03)

    def upper(g, R):
        lames(g, 1.60, 2.36, 4.34, 5.04, -0.42, 0.42, 3)

    def fist(g, R):                                                               # plate gauntlet
        block_fist(g, R, shell=STL, knuckle=GOLD, palm=D)
    arm(g, R, upper=STL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=STL, layers=1, skip=('front', 'side', 'crest'))
    # layered pauldron: 3 lames stepping down the outer side + domed cop + haute-piece ridge
    for i, (y0, y1, xo) in enumerate(((6.24, 6.56, 2.90), (5.94, 6.26, 3.00), (5.64, 5.96, 3.10))):
        g.b(STL, 1.24, xo, y0, y1, -0.78 - i * 0.03, 0.78 + i * 0.03)
        g.b(GOLD, xo - 0.02, xo + 0.04, y0, y1, -0.74 - i * 0.03, 0.74 + i * 0.03)
        g.b(D, 1.22, xo + 0.02, y0, y0 + 0.03, -0.80 - i * 0.03, 0.80 + i * 0.03, flat=True)
    ball(g, STL, (2.14, 6.52, 0.0), (0.74, 0.30, 0.72), n=10)
    g.hull(STL, [(1.36, 6.50, -0.66), (1.36, 6.50, 0.66), (1.36, 6.98, -0.50), (1.36, 6.98, 0.50),
                 (1.48, 6.50, -0.66), (1.48, 6.50, 0.66), (1.48, 6.94, -0.50), (1.48, 6.94, 0.50)])
    g.b(GOLD, 1.34, 1.50, 6.92, 7.00, -0.52, 0.52)
    g.b(GOLD, 2.08, 2.20, 6.76, 6.84, -0.60, 0.60)
    for z in (-0.40, 0.0, 0.40):
        ball(g, GOLD, (2.92, 6.48, z), 0.05, n=6)
    if R.at(2):
        g.spike(STL, (2.40, 6.74, 0.0), (2.86, 7.16, 0.0), 0.26, 0.20, up=(0, 0, 1))
    g.neon(R.at(2), 'F', 0.80, 1.40, 2.80, 6.14, 6.17, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=STL)
    # two crossed swords behind a blue heraldic crest
    sword(g, (-0.86, 3.40, -1.58), (0.55, 1.0, 0), 3.40, w=0.20, glow=R.at(2))
    sword(g, (0.86, 3.40, -1.66), (-0.55, 1.0, 0), 3.40, w=0.20, glow=R.at(2))
    g.b(BLU, -0.56, 0.56, 4.20, 5.30, -1.56, -1.40)
    g.b(GOLD, -0.60, 0.60, 5.24, 5.32, -1.58, -1.38)
    heater(g, 0.0, 4.82, -1.70, 0.48, 1.20, t=-0.08, plane='XY', glow=R.at(2))


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(STL, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    z = -1.76
    for (a, b, pen) in (((1.10, 5.90), (3.20, 7.85), True), ((1.10, 5.50), (3.50, 5.40), True), ((1.10, 5.30), (2.70, 4.20), False)):
        a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z)); d = (b3 - a3).normalized(); L = (b3 - a3).length
        g.taper(D, tuple(a3), tuple(a3 + d * L * 0.70), 0.12, 0.12, 0.10, 0.10, up=(0, 0, 1))
        cyl_c = a3 + d * L * 0.30
        g.taper(STL, tuple(a3 + d * L * 0.22), tuple(a3 + d * L * 0.32), 0.30, 0.30, 0.16, 0.16, up=(0, 0, 1))   # vamplate
        g.spike(STL, tuple(a3 + d * L * 0.68), tuple(b3), 0.14, 0.14, up=(0, 0, 1))
        if pen:                                                                   # swallow-tail pennon
            nn = Vector((d.y, -d.x, 0)) if d.y > 0 else Vector((-d.y, d.x, 0))
            if nn.y > 0: nn = -nn
            p0 = a3 + d * L * 0.40; p1 = a3 + d * L * 0.66
            q0 = p0 + nn * 0.80 - d * 0.10; q1 = p1 + nn * 0.66 + d * 0.06
            g.hull(BLU, [tuple(v + Vector((0, 0, s))) for v in (p0, p1, q0 + d * 0.06, (p0 + p1) / 2 + nn * 0.34) for s in (-0.03, 0.03)])
            g.hull(RED, [tuple(v + Vector((0, 0, s))) for v in (p1, (p0 + p1) / 2 + nn * 0.34, q1) for s in (-0.03, 0.03)])
            g.b(GOLD, *sorted((p0.x - 0.05, p0.x + 0.05)), p0.y - 0.05, p0.y + 0.05, z - 0.06, z + 0.06)
            if R.at(2):
                g.st(G, tuple(p0 + nn * 0.10 + Vector((0, 0, 0.04))), tuple(p1 + nn * 0.10 + Vector((0, 0, 0.04))), 0.04, 0.02)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny great helm with plume + glowing slit
        octcol(g, STL, 0.0, 0.0, 0.40, -0.66, 0.24, rz=0.38)
        octcol(g, STL, 0.0, 0.0, 0.34, 0.24, 0.32, rz=0.32)
        g.b(D, -0.30, 0.30, 0.0, 0.10, 0.34, 0.40)
        g.b('Glow', -0.26, 0.26, 0.02, 0.08, 0.38, 0.42)
        g.b('Glow', -0.04, 0.04, -0.40, 0.08, 0.38, 0.42)
        g.b(GOLD, -0.42, 0.42, 0.14, 0.20, -0.40, 0.40)
        horn(g, RED, bezier((0.0, 0.30, 0.0), (0.0, 0.70, -0.16), (0.0, 0.46, -0.56), n=4), 0.14, 0.06, n=6)
    corebase.crystal(g, R, body=BLU, heart=heart)
