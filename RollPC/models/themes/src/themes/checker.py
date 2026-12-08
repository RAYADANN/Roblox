# CHECKER — Fatal Error components (rank 16, tier 2), Exploit core (Gyro with a checkered-cube heart)
# Read: race car driver — red/white livery, black-and-white checkered panels, racing helmet with visor + spoiler,
# race number roundel, wheels on the boots and shoulders, chrome exhaust pipes with flame tips on the forearms,
# nitro tanks backpack, crossed checkered flags as wings. Tier 2: layered, more neon.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octax, disc, ring, checker

THEME = {
    'name': 'checker', 'core': 'gyro',
    'colors': {'Body': (0.95, 0.95, 0.95), 'Body2': (0.90, 0.12, 0.14), 'Body3': (0.68, 0.71, 0.76),
               'Body4': (1.00, 0.80, 0.10), 'Dark': (0.07, 0.07, 0.09), 'Ring1': (1.00, 0.80, 0.10),
               'Ring2': (0.68, 0.71, 0.76)},
}
WH, RED, CHR, YEL = 'Body', 'Body2', 'Body3', 'Body4'


def wheel(g, c, r, w, axis='x', glow=False):
    """tyre + chrome rim + hub"""
    disc(g, D, c, r, w, axis=axis, n=10)
    disc(g, CHR, c, r * 0.62, w + 0.04, axis=axis, n=10)
    disc(g, D, c, r * 0.24, w + 0.08, axis=axis, n=6)
    if glow:
        ring(g, G, c, r * 0.62, r * 0.70, w + 0.05, axis=axis, n=10)
    for k in range(5):                                                             # spokes
        a = k * 2 * math.pi / 5
        u, v = r * 0.48 * math.cos(a), r * 0.48 * math.sin(a)
        if axis == 'x': p = (c[0], c[1] + v, c[2] + u); h = (w / 2 + 0.03, 0.05, 0.05)
        else: p = (c[0] + u, c[1] + v, c[2]); h = (0.05, 0.05, w / 2 + 0.03)
        g.b(D, p[0] - h[0], p[0] + h[0], p[1] - h[1], p[1] + h[1], p[2] - h[2], p[2] + h[2])


def exhaust(g, a, b, r, glow=False):
    octax(g, CHR, a, b, r, r)
    bb = Vector(b) + (Vector(b) - Vector(a)).normalized() * 0.06
    octax(g, D, b, tuple(bb), r * 0.7, r * 0.7)
    if glow:
        tip = Vector(b) + (Vector(b) - Vector(a)).normalized() * 0.34
        octax(g, G, tuple(bb), tuple(tip), r * 0.8, r * 0.15)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(WH, LX - 0.62, LX + 0.62, 1.10, 1.86, -0.58, 0.58)
        g.b(RED, LX - 0.64, LX + 0.64, 1.10, 1.24, -0.60, 0.60)
        checker(g, 'XY', LX - 0.48, LX + 0.48, 1.30, 1.82, 4, 3, 0.58, 0.04)      # checkered shin guard
        g.b(D, LX - 0.52, LX + 0.52, 1.26, 1.30, 0.58, 0.63)
        g.b(D, LX - 0.52, LX + 0.52, 1.82, 1.86, 0.58, 0.63)
        g.f(RED, 'S', LX + 0.62, -0.58, 0.58, 1.40, 1.56, 0, 0.04)
        g.neon(R.at(2), 'S', LX + 0.66, -0.50, 0.50, 1.46, 1.50, t=0.02)

    def foot(g, R):                                                                # racing boot + heel wheel
        g.b(D, LX - 0.66, LX + 0.66, 0.0, 0.16, -0.92, 1.18)
        g.b(RED, LX - 0.62, LX + 0.62, 0.16, 0.78, -0.84, 0.86)
        g.b(RED, LX - 0.56, LX + 0.56, 0.16, 0.52, 0.86, 1.16)
        g.b(WH, LX - 0.58, LX + 0.58, 0.40, 0.50, 0.86, 1.18)
        g.b(WH, LX - 0.64, LX + 0.64, 0.16, 0.24, -0.86, 1.18)
        wheel(g, (LX + 0.74, 0.42, -0.50), 0.40, 0.18, glow=R.at(2))
        g.neon(R.at(1), 'F', 1.18, LX - 0.40, LX + 0.40, 0.30, 0.34, t=0.02)

    def thigh(g, R):
        g.b(WH, LX - 0.60, LX + 0.60, 2.36, 2.52, -0.54, 0.62)
        g.b(YEL, LX + 0.58, LX + 0.62, 2.24, 2.64, -0.30, 0.30)

    def knee(g, R):
        disc(g, CHR, (LX, 2.00, 0.52), 0.28, 0.14, axis='z', n=8)
        disc(g, RED, (LX, 2.00, 0.60), 0.16, 0.06, axis='z', n=8)
    leg(g, R, thigh=RED, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=RED, chest=WH, belly=WH)
    checker(g, 'XY', -1.00, 1.00, 2.98, 3.26, 8, 2, 0.62, 0.04)                    # checkered belt
    # race number roundel on the right pec
    disc(g, WH, (-1.06, 5.18, 1.00), 0.34, 0.06, axis='z', n=10)
    g.b(D, -1.10, -1.00, 4.96, 5.40, 1.02, 1.06)
    g.b(D, -1.16, -1.06, 5.30, 5.40, 1.02, 1.06)
    g.b(D, -1.18, -0.92, 4.94, 5.00, 1.02, 1.06)
    g.f(YEL, 'S', 1.48, -0.80, 0.50, 4.16, 4.26, 0, 0.03, sym=True)
    g.b(WH, -0.16, 0.16, 5.30, 5.76, 0.68, 0.72)
    g.neon(R.at(2), 'F', 0.66, -0.90, 0.90, 3.27, 3.30, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    g.b(RED, -0.78, 0.78, 6.12, 7.30, -0.72, 0.56)                                # helmet shell
    g.b(RED, -0.66, 0.66, 7.30, 7.50, -0.62, 0.44)
    g.b(RED, -0.70, 0.70, 6.20, 7.20, 0.56, 0.66)
    checker(g, 'XZ', -0.24, 0.24, -0.60, 0.44, 2, 6, 7.50, 0.04)                    # checker stripe over the top
    g.b(D, -0.66, 0.66, 6.60, 7.04, 0.62, 0.72)                                   # visor
    g.b('Eyes', -0.56, 0.56, 6.70, 6.80, 0.70, 0.75)
    g.b('Eyes', -0.40, 0.40, 6.84, 6.92, 0.70, 0.75) if R.at(1) else None
    g.b(CHR, -0.70, 0.70, 7.04, 7.10, 0.62, 0.72)
    g.b(WH, -0.60, 0.60, 6.10, 6.52, 0.52, 0.80)                                  # chin guard
    for x in (-0.36, -0.12, 0.12, 0.36):
        g.b(D, x - 0.05, x + 0.05, 6.22, 6.40, 0.80, 0.82, flat=True)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.78, sx * 0.84))
        g.b(WH, x0, x1, 6.30, 7.20, -0.50, 0.40)
        g.b(YEL, x0, x1, 6.66, 6.76, -0.50, 0.40)
    # rear spoiler fin
    g.b(D, -0.06, 0.06, 7.40, 7.70, -0.70, -0.50)
    g.b(YEL, -0.56, 0.56, 7.70, 7.80, -0.82, -0.44)
    g.b(D, -0.58, 0.58, 7.68, 7.70, -0.84, -0.42)
    g.vent('K', -0.72, -0.40, 0.40, 6.40, 6.90, 3, back=G)


def arms(p, g, R):
    def fore(g, R):
        g.b(RED, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        checker(g, 'XY', 1.52, 2.66, 2.92, 3.32, 4, 2, 0.62, 0.04)
        g.b(WH, 1.44, 2.74, 3.40, 3.50, -0.64, 0.64)
        g.f(D, 'S', 2.74, -0.52, 0.52, 2.96, 3.86, 0, 0.06)
        # twin chrome exhaust pipes on the outer side, firing backwards
        for y in (3.18, 3.62):
            exhaust(g, (2.92, y, 0.40), (2.92, y, -0.90), 0.12, glow=R.at(2))
            g.b(CHR, 2.78, 2.86, y - 0.06, y + 0.06, 0.20, 0.30)
        g.neon(R.at(1), 'F', 0.66, 1.56, 2.62, 3.43, 3.47, t=0.02)

    def upper(g, R):
        g.f(WH, 'S', 2.36, -0.36, 0.36, 4.80, 4.96, 0, 0.04)
        g.f(YEL, 'S', 2.36, -0.36, 0.36, 4.40, 4.50, 0, 0.04)

    def fist(g, R):
        block_fist(g, R, shell=D, knuckle=RED, palm=D)
        g.b(WH, 1.44, 2.72, 2.56, 2.66, 0.58, 0.62)
    arm(g, R, upper=WH, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=WH, layers=2, skip=('crest', 'side'))
    g.b(RED, 1.20, 2.86, 5.94, 6.10, -0.78, 0.78)
    checker(g, 'ZY', -0.60, 0.60, 5.70, 6.30, 4, 2, 2.84, 0.04)
    # wheel standing on the pad, axle along X
    g.b(D, 1.70, 2.40, 6.80, 6.90, -0.20, 0.20)
    wheel(g, (2.06, 7.02, 0.0), 0.56, 0.44, glow=R.at(2))


def reactor(p, g, R):
    base.reactor(g, R, shell=WH)
    cz = -1.34
    for x in (-0.44, 0.44):                                                        # nitro tanks
        octcol(g, CHR, x, cz, 0.30, 3.80, 5.70)
        octcol(g, RED, x, cz, 0.32, 3.80, 4.00)
        octcol(g, RED, x, cz, 0.32, 5.50, 5.70)
        octcol(g, YEL, x, cz, 0.32, 4.60, 4.74)
        octcol(g, D, x, cz, 0.12, 5.70, 5.86)
        exhaust(g, (x, 5.86, cz), (x, 6.40, cz), 0.10, glow=R.at(1))
    g.b(D, -0.80, 0.80, 4.20, 4.30, -1.70, -1.00)
    g.neon(R.at(2), 'K', -1.66, -0.70, 0.70, 4.92, 4.96)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(WH, 0.90, 1.30, 5.30, 6.10, -1.84, -1.56)
    z = -1.74
    octax(g, CHR, (1.00, 5.30, z), (1.62, 7.70, z), 0.08, 0.07)                   # flag pole
    octax(g, G if R.at(2) else YEL, (1.62, 7.70, z), (1.66, 7.86, z), 0.12, 0.10)
    # waving checkered flag
    def wave(u, v): return 0.16 * math.sin((u - 1.6) * 3.4)
    nu, nv = 6, 4
    u0, u1, v0, v1 = 1.60, 3.50, 6.50, 7.68
    du = (u1 - u0) / nu; dv = (v1 - v0) / nv
    for i in range(nu):
        for j in range(nv):
            a = u0 + i * du; b = a + du
            sag = -0.10 * ((a - u0) / (u1 - u0))
            c = v0 + j * dv + sag; d = c + dv
            o = wave(a + du / 2, 0)
            g.b(WH if (i + j) % 2 == 0 else D, a, b, c, d, z + o - 0.03, z + o + 0.03, flat=True)


def core(p, g, R):
    import corebase
    def heart(g, R):
        s = 0.20
        for ix in (-1, 0):
            for iy in (-1, 0):
                for iz in (-1, 0):
                    k = WH if (ix + iy + iz) % 2 == 0 else D
                    g.b(k, ix * 2 * s, ix * 2 * s + 2 * s, iy * 2 * s, iy * 2 * s + 2 * s, iz * 2 * s, iz * 2 * s + 2 * s)
        g.b(G, -0.44, 0.44, -0.03, 0.03, -0.44, 0.44)
    corebase.gyro(g, R, body=RED, heart=heart)
    corebase.gyro_rings(g, R)
