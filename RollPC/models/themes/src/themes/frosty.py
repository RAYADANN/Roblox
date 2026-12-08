# FROSTY — Zero-Day components (rank 11, tier 1), Zero-Day core (Crystal pedestal with a snowflake heart)
# Read: snowman — round snowball forms, coal eyes + carrot nose + black top hat, red knitted scarf and mittens,
# twig arms poking out, icicles dripping from snow-capped shoulders, ice-skate boots, giant snowflake wings,
# frozen ice-block backpack. Tier 1: compact, a little neon on the ice.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, octcol, octcone
from w3elib import cyl, ball

THEME = {
    'name': 'frosty', 'core': 'crystal',
    'colors': {'Body': (0.94, 0.97, 1.00), 'Body2': (1.00, 0.52, 0.10), 'Body3': (0.86, 0.16, 0.22),
               'Body4': (0.56, 0.82, 1.00), 'Dark': (0.10, 0.10, 0.13), 'Ring1': (0.56, 0.82, 1.00)},
}
SNOW, CAR, SCF, ICE = 'Body', 'Body2', 'Body3', 'Body4'
TWIG = 'Dark'


def flake(g, c, r, t=0.10, kind=ICE, core=SNOW, rot=0.0, w=0.16):
    """6-armed snowflake in the XY plane (thin along Z)"""
    x, y, z = c
    for k in range(6):
        a = rot + k * math.pi / 3
        d = Vector((math.cos(a), math.sin(a), 0)); n = Vector((-d.y, d.x, 0))
        p0 = Vector(c); p1 = p0 + d * r
        g.st(kind, tuple(p0), tuple(p1), w, t, flat=True)
        for f, L in ((0.45, 0.36), (0.72, 0.26)):
            q = p0 + d * r * f
            for s in (1, -1):
                q0 = q + n * s * w * 0.35
                g.st(kind, tuple(q0), tuple(q0 + (d * 0.6 + n * s).normalized() * r * L), w * 0.75, t * 0.8, flat=True)
        g.b(kind, p1.x - w * 0.6, p1.x + w * 0.6, p1.y - w * 0.6, p1.y + w * 0.6, z - t / 2, z + t / 2, flat=True)
    g.hull(core, [(x + r * 0.22 * math.cos(rot + k * math.pi / 3), y + r * 0.22 * math.sin(rot + k * math.pi / 3), z + s)
                  for k in range(6) for s in (-t * 0.8, t * 0.8)])


def icicle(g, x, ytop, z, L, w=0.12):
    g.spike(ICE, (x, ytop, z), (x, ytop - L, z), w, w, up=(1, 0, 0))


def knit(g, x0, x1, y0, y1, z0, z1, n=3):
    """red knitted band with white stripes"""
    g.b(SCF, x0, x1, y0, y1, z0, z1)
    h = (y1 - y0) / (n * 2 + 1)
    for i in range(n):
        yy = y0 + h * (2 * i + 1)
        g.b(SNOW, x0 - 0.02, x1 + 0.02, yy, yy + h * 0.6, z0 - 0.02, z1 + 0.02)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        octcol(g, SNOW, LX, 0.0, 0.64, 1.10, 1.86, rz=0.62)
        ball(g, SNOW, (LX, 1.50, 0.28), (0.52, 0.34, 0.42))                          # snow lump
        g.b(D, LX - 0.07, LX + 0.07, 1.56, 1.70, 0.68, 0.74)                           # coal button
        g.neon(R.at(1), 'S', LX + 0.66, -0.30, 0.30, 1.30, 1.33, t=0.03)

    def foot(g, R):                                                                # knit boot on an ice skate
        g.b(ICE, LX - 0.07, LX + 0.07, 0.0, 0.10, -0.90, 1.16)                         # skate blade
        g.hull(ICE, [(LX + s, 0.04, 1.16) for s in (-0.07, 0.07)] + [(LX + s, 0.30, 1.40) for s in (-0.07, 0.07)] +
               [(LX + s, 0.10, 1.10) for s in (-0.07, 0.07)])
        for zz in (-0.60, 0.70):
            g.b(D, LX - 0.10, LX + 0.10, 0.08, 0.20, zz - 0.10, zz + 0.10)
        g.b(D, LX - 0.62, LX + 0.62, 0.18, 0.28, -0.90, 1.10)
        g.b(SCF, LX - 0.60, LX + 0.60, 0.28, 0.66, -0.84, 1.08)
        g.b(SCF, LX - 0.52, LX + 0.52, 0.28, 0.56, 1.08, 1.26)
        knit(g, LX - 0.62, LX + 0.62, 0.56, 0.80, -0.82, 0.62, n=1)
        for y in (0.36, 0.48):
            g.b(SNOW, LX - 0.24, LX + 0.24, y, y + 0.04, 1.06, 1.12, flat=True)          # laces

    def thigh(g, R):
        ball(g, SNOW, (LX, 2.46, 0.30), (0.56, 0.30, 0.40))

    def knee(g, R):
        ball(g, SNOW, (LX, 2.00, 0.48), (0.40, 0.26, 0.26))
        g.b(ICE, LX - 0.10, LX + 0.10, 1.94, 2.06, 0.74, 0.80)
    leg(g, R, thigh=SNOW, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=SNOW, chest=SNOW, belly=SNOW, skip=('pecs',))
    for sx in (-1, 1):                                                             # round snow pecs
        ball(g, SNOW, (sx * 1.04, 5.10, 0.62), (0.44, 0.52, 0.30))
    ball(g, SNOW, (0.0, 3.62, 0.40), (0.86, 0.38, 0.30))                           # round belly
    for y in (3.50, 3.80):
        g.b(D, -0.08, 0.08, y, y + 0.14, 0.66, 0.74)                              # coal buttons
    # red scarf around the collar + hanging tail
    knit(g, -1.02, 1.02, 5.56, 5.92, -0.74, 0.82, n=1)
    g.b(SCF, 0.50, 0.86, 4.20, 5.60, 0.82, 0.94)
    g.b(SNOW, 0.50, 0.86, 4.60, 4.72, 0.84, 0.96)
    g.b(SNOW, 0.50, 0.86, 4.90, 5.02, 0.84, 0.96)
    for x in (0.54, 0.66, 0.78):
        g.b(SCF, x - 0.04, x + 0.04, 4.04, 4.20, 0.84, 0.92)
    g.neon(R.at(1), 'F', 0.74, -1.10, -0.84, 4.30, 4.34, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    ball(g, SNOW, (0.0, 6.78, 0.0), (0.76, 0.68, 0.66))
    for sx in (-1, 1):                                                             # coal eyes
        g.b(D, sx * 0.18, sx * 0.40, 6.86, 7.08, 0.54, 0.66)
        g.b('Eyes', sx * 0.22, sx * 0.30, 6.96, 7.04, 0.66, 0.68)
    g.spike(CAR, (0.0, 6.74, 0.56), (0.08, 6.70, 1.38), 0.22, 0.20, up=(1, 0, 0))   # carrot nose
    for (x, y) in ((-0.34, 6.48), (-0.18, 6.38), (0.0, 6.34), (0.18, 6.38), (0.34, 6.48)):
        g.b(D, x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0.58, 0.66)
    # top hat
    cyl(g, D, (0.0, 7.44, -0.04), 0.74, 0.10, n=12)
    cyl(g, D, (0.0, 7.80, -0.04), 0.48, 0.64, n=12)
    cyl(g, SCF, (0.0, 7.58, -0.04), 0.50, 0.14, n=12)
    if R.at(1):
        flake(g, (0.40, 7.62, 0.44), 0.18, t=0.04, w=0.06)
    cyl(g, D, (0.0, 8.14, -0.04), 0.50, 0.04, n=12)


def arms(p, g, R):
    def fore(g, R):
        octcol(g, SNOW, 2.09, 0.0, 0.64, 2.84, 3.96, rz=0.62)
        ball(g, SNOW, (2.40, 3.40, 0.10), (0.40, 0.46, 0.50))
        # twig poking out
        g.st(TWIG, (2.70, 3.50, -0.20), (3.30, 3.90, -0.60), 0.10, 0.10)
        g.st(TWIG, (3.04, 3.70, -0.38), (3.20, 4.10, -0.30), 0.08, 0.08)
        g.st(TWIG, (3.10, 3.74, -0.44), (3.46, 3.70, -0.80), 0.07, 0.07)
        knit(g, 1.42, 2.76, 2.84, 3.04, -0.64, 0.64, n=1)
        g.neon(R.at(1), 'F', 0.66, 1.70, 2.40, 3.70, 3.73, t=0.03)

    def upper(g, R):
        icicle(g, 2.10, 4.30, 0.44, 0.30, 0.12)

    def fist(g, R):                                                                # red knitted mitten
        g.b(SCF, 1.42, 2.74, 1.90, 2.72, -0.58, 0.58)
        ball(g, SCF, (2.08, 2.08, 0.10), (0.66, 0.26, 0.56))
        g.b(SCF, 1.24, 1.44, 2.16, 2.56, 0.0, 0.40)                                  # thumb
        for y in (2.30, 2.50):
            g.b(SNOW, 1.40, 2.76, y, y + 0.05, -0.60, 0.60)
    arm(g, R, upper=SNOW, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=ICE, layers=1, skip=('crest',))
    ball(g, SNOW, (2.04, 6.66, 0.0), (0.86, 0.36, 0.80))                            # snow drift cap
    ball(g, SNOW, (1.80, 6.98, 0.10), (0.40, 0.24, 0.40))
    for (x, L) in ((1.40, 0.36), (1.72, 0.54), (2.08, 0.30), (2.44, 0.48), (2.74, 0.26)):
        icicle(g, x, 5.66, 0.70, L)
    if R.at(1):
        flake(g, (2.06, 6.10, 0.84), 0.26, t=0.05, w=0.07)


def reactor(p, g, R):
    base.reactor(g, R, shell=SNOW)
    zc = -1.56
    g.b(ICE, -0.74, 0.74, 3.80, 5.40, zc - 0.40, zc + 0.36)                           # ice block
    g.b(SNOW, -0.70, 0.70, 3.84, 5.36, zc - 0.42, zc - 0.40, flat=True)
    g.b(ICE, -0.66, 0.66, 3.88, 5.32, zc - 0.44, zc - 0.42)
    flake(g, (0.0, 4.60, zc - 0.46), 0.52, t=0.06, kind=SNOW, core=ICE, w=0.10)
    ball(g, SNOW, (0.0, 5.48, zc), (0.84, 0.22, 0.46))                               # snow cap
    for (x, L) in ((-0.50, 0.30), (-0.10, 0.46), (0.36, 0.34)):
        icicle(g, x, 3.82, zc - 0.30, L, 0.12)
    g.neon(R.at(1), 'K', zc - 0.48, -0.06, 0.06, 4.10, 5.10, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(ICE, 0.88, 1.30, 5.30, 6.10, -1.80, -1.50)
    flake(g, (2.30, 6.50, -1.74), 1.10, t=0.12, w=0.20, rot=math.pi / 12)
    flake(g, (2.80, 5.20, -1.84), 0.56, t=0.10, w=0.14, rot=0.2)
    g.st(ICE, (1.10, 5.70, -1.70), (2.30, 6.50, -1.74), 0.20, 0.12)
    if R.at(1):
        g.b('Glow', 2.22, 2.38, 6.42, 6.58, -1.84, -1.64)


def core(p, g, R):
    import corebase
    def heart(g, R):
        flake(g, (0.0, -0.06, 0.0), 0.58, t=0.10, w=0.12, kind=ICE, core='Glow')
    corebase.crystal(g, R, body=SNOW, heart=heart)
    corebase.reactor_ring(g, R, R0=1.10)
