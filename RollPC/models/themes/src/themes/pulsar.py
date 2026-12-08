# PULSAR — Overflow components (rank 9, tier 1), Overflow core (Gyro holding a tiny ringed planet)
# Read: deep space — indigo armour with gold constellations, a neutron-star head shooting two cyan beams,
# ringed magenta planets on the pads (topper "planete"), orbit rings on the shins, comet-tail boots, beam emitters on
# the forearms, a spinning pulsar on the back and comet-shard wings tipped with stars.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc
from w4hlib import cyl, ball, star, ringc
from w4ilib import orbit

THEME = {
    'name': 'pulsar', 'core': 'gyro',
    'colors': {'Body': (0.24, 0.20, 0.56), 'Body2': (0.90, 0.30, 0.80), 'Body3': (1.00, 0.86, 0.40),
               'Body4': (0.42, 0.90, 1.00), 'Dark': (0.08, 0.07, 0.16), 'Ring1': (1.00, 0.86, 0.40), 'Ring2': (0.42, 0.90, 1.00)},
}
IND, MAG, GLD, CYN = 'Body', 'Body2', 'Body3', 'Body4'


def beam(g, a, b, r0, r1, glow=False):
    """pulsar beam: cyan cone widening from a to b, glowing core line"""
    a, b = Vector(a), Vector(b)
    cyl_d = (b - a)
    g.taper(CYN, tuple(a), tuple(b), r0, r0, r1, r1 * 0.5, up=(0, 0, 1))
    g.taper(CYN, tuple(a), tuple(b), r0 * 0.5, r0, r1 * 0.5, r1, up=(0, 0, 1))
    if glow:
        g.taper(G, tuple(a + cyl_d * 0.05), tuple(b + cyl_d.normalized() * 0.02), r0 * 0.4, r0 * 1.04, r1 * 0.3, r1 * 1.04 * 0.5, up=(0, 0, 1))


def sparkle(g, c, s, kind=GLD, axis='z'):
    star(g, kind, c, s * 0.30, s, 4, 0.05, axis=axis)


def constellation(g, pts, z, kind=GLD, line=D):
    for (a, b) in zip(pts[:-1], pts[1:]):
        g.st(line, (a[0], a[1], z + 0.005), (b[0], b[1], z + 0.005), 0.03, 0.02)
    for (x, y) in pts:
        g.b(kind, x - 0.05, x + 0.05, y - 0.05, y + 0.05, z, z + 0.04, flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, IND, LX, 0.0, 0.60, 1.10, 1.86)
        orbit(g, GLD, (LX, 1.50, 0.0), 0.82, 0.82, math.pi / 2 + 0.25, w=0.06, n=12, beads=[0.6] if R.at(1) else None, bead_r=0.08)
        sparkle(g, (LX - 0.20, 1.66, 0.62), 0.14)
        g.b(CYN, LX - 0.06, LX + 0.06, 1.20, 1.40, 0.60, 0.64, flat=True)
        g.neon(R.at(1), 'S', LX + 0.60, -0.30, 0.30, 1.30, 1.33, t=0.03)

    def foot(g, R):                                                               # comet boot with tail fins
        g.b(D, LX - 0.62, LX + 0.62, 0.0, 0.16, -0.80, 1.12)
        g.b(IND, LX - 0.58, LX + 0.58, 0.16, 0.76, -0.70, 0.80)
        g.hull(IND, [(LX - 0.50, 0.16, 0.80), (LX + 0.50, 0.16, 0.80), (LX - 0.40, 0.56, 0.80), (LX + 0.40, 0.56, 0.80),
                     (LX - 0.30, 0.16, 1.24), (LX + 0.30, 0.16, 1.24), (LX - 0.20, 0.30, 1.24), (LX + 0.20, 0.30, 1.24)])
        g.b(GLD, LX - 0.60, LX + 0.60, 0.60, 0.68, -0.72, 0.82)
        for (dx, L, k) in ((-0.30, 0.70, CYN), (0.0, 0.92, MAG), (0.30, 0.70, CYN)):   # comet tail fins
            g.spike(k, (LX + dx, 0.42, -0.64), (LX + dx * 1.3, 0.62, -0.70 - L), 0.18, 0.12, up=(0, 1, 0))
        g.neon(R.at(1), 'S', LX + 0.58, -0.50, 0.60, 0.40, 0.44, t=0.03)

    def knee(g, R):
        ball(g, MAG, (LX, 2.00, 0.46), 0.24, n=8)
        ringc(g, GLD, (LX, 2.00, 0.46), 0.30, 0.38, 0.05, axis='y', n=10)

    def thigh(g, R):
        g.b(MAG, LX - 0.60, LX + 0.60, 2.30, 2.40, -0.54, 0.56)
    leg(g, R, thigh=IND, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=IND, chest=IND, belly=MAG, skip=('abs',))
    for sx in (-1, 1):                                                             # constellations on the pecs
        pts = [(sx * 0.92, 5.40), (sx * 1.16, 5.10), (sx * 1.04, 4.80), (sx * 1.34, 4.60)]
        constellation(g, pts, 0.72)
    sparkle(g, (0.0, 3.56, 0.52), 0.30, kind=GLD)                                    # big gold star on the belly
    g.b(CYN, -0.06, 0.06, 3.50, 3.62, 0.56, 0.60, flat=True)
    for (x, y, s) in ((-0.60, 3.30, 0.10), (0.62, 3.80, 0.12), (0.46, 3.24, 0.08)):
        sparkle(g, (x, y, 0.52), s, kind=CYN)
    g.neon(R.at(1), 'F', 0.53, -0.80, 0.80, 3.98, 4.01, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    # neutron star sphere with a visor band, gold equator ring, two beams from the poles
    ball(g, IND, (0.0, 6.84, 0.0), (0.72, 0.72, 0.68), n=12)
    g.b(D, -0.62, 0.62, 6.66, 6.96, 0.30, 0.62)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.10, sx * 0.46)), 6.74, 6.88, 0.58, 0.64)
    ringc(g, GLD, (0.0, 6.60, 0.0), 0.66, 0.80, 0.08, axis='y', n=12)
    # tilted pulsar axis: one beam out of the crown (up-right), one out of the jaw (down-left)
    ball(g, CYN, (0.26, 7.46, -0.04), 0.17, n=8)
    beam(g, (0.30, 7.50, -0.04), (0.92, 7.94, -0.10), 0.10, 0.60, glow=R.at(1))
    ball(g, CYN, (-0.56, 6.34, 0.0), 0.15, n=8)
    beam(g, (-0.62, 6.30, 0.0), (-1.10, 6.06, 0.0), 0.10, 0.44, glow=R.at(1))
    sparkle(g, (-0.40, 7.64, 0.20), 0.18)
    if R.at(1):
        g.b(G, -0.20, 0.20, 7.50, 7.56, -0.10, 0.10)


def arms(p, g, R):
    def fore(g, R):                                                               # beam emitter gauntlet
        octcol(g, IND, 2.09, 0.0, 0.62, 2.84, 3.96)
        g.b(GLD, 1.46, 2.72, 3.86, 3.96, -0.64, 0.64)
        ringc(g, MAG, (2.09, 3.36, 0.0), 0.62, 0.70, 0.12, axis='y', n=8)
        cyl(g, D, (2.86, 3.30, 0.18), 0.22, 0.22, axis='x', n=8)                       # emitter barrel (outer side)
        beam(g, (2.98, 3.30, 0.18), (3.10, 3.20, 1.10), 0.14, 0.42, glow=R.at(1))
        constellation(g, [(1.80, 3.10), (2.10, 3.60), (2.40, 3.20)], 0.62)

    def upper(g, R):
        sparkle(g, (2.36, 4.70, 0.0), 0.16, axis='x')

    def fist(g, R):
        block_fist(g, R, shell=IND, knuckle=GLD, palm=D)
    arm(g, R, upper=IND, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=IND, layers=1, skip=('front', 'crest'))
    # ringed magenta planet
    ball(g, MAG, (2.06, 6.96, 0.0), 0.50, n=10)
    ringc(g, D, (2.06, 6.94, 0.0), 0.50, 0.52, 0.10, axis='y', n=10)
    orbit(g, GLD, (2.06, 6.96, 0.0), 0.90, 0.90, math.pi / 2 - 0.30, w=0.10, n=14, axis_rot=0.30)
    ball(g, CYN, (2.40, 7.22, 0.30), 0.10, n=6)                                       # moon
    g.b(D, 1.80, 2.32, 6.44, 6.52, -0.40, 0.40)
    g.neon(R.at(1), 'F', 0.80, 1.40, 2.80, 6.30, 6.33, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=IND)
    # spinning pulsar: glowing star + 2 diagonal beams + gold orbit
    c = (0.0, 4.80, -1.56)
    ball(g, G if R.at(1) else CYN, c, 0.36, n=10)
    ringc(g, D, (0.0, 4.80, -1.30), 0.34, 0.44, 0.10, axis='z', n=10)
    beam(g, (0.24, 5.08, -1.56), (0.86, 6.70, -1.62), 0.20, 0.56, glow=R.at(1))
    beam(g, (-0.24, 4.52, -1.56), (-0.86, 3.58, -1.62), 0.20, 0.44, glow=R.at(1))
    orbit(g, GLD, c, 0.72, 0.48, 0.0, w=0.06, n=14, axis_rot=-0.35)
    sparkle(g, (-0.66, 5.80, -1.42), 0.18)
    sparkle(g, (0.70, 3.90, -1.42), 0.14, kind=CYN)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(IND, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    z = -1.74
    # three comet shards: magenta core, cyan edge, star at the tip
    for (a, b, w, k) in (((1.20, 6.00), (3.08, 7.52), 0.50, MAG), ((1.20, 5.70), (3.24, 5.90), 0.44, CYN), ((1.20, 5.40), (2.88, 4.30), 0.40, MAG)):
        a3, b3 = Vector((a[0], a[1], z)), Vector((b[0], b[1], z))
        g.taper(IND, tuple(a3), tuple(b3), w, 0.14, 0.04, 0.06)
        g.taper(k, tuple(a3 + Vector((0, 0, 0.04))), tuple(b3 + (a3 - b3).normalized() * 0.10 + Vector((0, 0, 0.04))), w * 0.6, 0.12, 0.03, 0.06)
        if R.at(1):
            g.taper(G, tuple(a3 + (b3 - a3) * 0.15 + Vector((0, 0, 0.09))), tuple(a3 + (b3 - a3) * 0.75 + Vector((0, 0, 0.09))), 0.06, 0.03, 0.03, 0.03)
        sparkle(g, (b3.x, b3.y, z), 0.22)
    sparkle(g, (2.40, 6.70, z - 0.04), 0.14, kind=CYN)
    sparkle(g, (2.50, 5.20, z - 0.04), 0.12, kind=GLD)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny ringed planet
        ball(g, MAG, (0.0, 0.0, 0.0), 0.44, n=10)
        ringc(g, D, (0.0, 0.0, 0.0), 0.43, 0.46, 0.12, axis='y', n=10)
        orbit(g, 'Glow', (0.0, 0.0, 0.0), 0.72, 0.72, math.pi / 2 - 0.40, w=0.08, n=14)
    corebase.gyro(g, R, body=IND, heart=heart)
    corebase.gyro_rings(g, R)
