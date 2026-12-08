# KABOOM — Blackout components (rank 25, tier 3), Blackout core (Cube vault with a lit cartoon bomb inside)
# Read: cartoon demolition bot — round black bombs with lit fuses, red TNT sticks, hazard stripes, explosions.
# Head = round bomb with a burning fuse + angry eyes; pads = TNT bundles with a digital timer; legs = dynamite-stick
# shins + landmine feet; forearms = bomb mortar barrels with muzzle blast; back = giant bomb + TNT crate;
# wings = cartoon explosion bursts (orange/yellow star blasts with smoke + shrapnel). Tier 3: max neon, big silhouette.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4hlib import cyl, ringc, ball, horn, bezier, star, flame

THEME = {
    'name': 'kaboom', 'core': 'cube',
    'colors': {'Body': (0.17, 0.18, 0.23), 'Body2': (0.88, 0.14, 0.10), 'Body3': (1.00, 0.52, 0.06),
               'Body4': (1.00, 0.86, 0.22), 'Dark': (0.05, 0.05, 0.06), 'Ring1': (0.88, 0.14, 0.10), 'Ring2': (1.00, 0.86, 0.22)},
}
BOMB, TNT, FIRE, YEL = 'Body', 'Body2', 'Body3', 'Body4'


def spark(g, c, s=1.0, R=None):
    """burning fuse tip: yellow burst + orange outer + glowing core"""
    star(g, FIRE, c, 0.07 * s, 0.24 * s, 6, 0.04, axis='z')
    star(g, YEL, (c[0], c[1], c[2] + 0.03), 0.05 * s, 0.15 * s, 6, 0.04, axis='z', rot=0.5)
    ball(g, G, c, 0.07 * s, n=6)


def fuse(g, pts, r=0.045):
    horn(g, YEL, pts, r, r * 0.8, n=6, kinds=(YEL, D))


def tnt(g, c, L, r=0.16, axis='y', band=True):
    cyl(g, TNT, c, r, L, axis=axis, n=8)
    if band:
        cyl(g, D, c, r + 0.02, 0.08, axis=axis, n=8)
    o = {'y': (0, L / 2, 0), 'z': (0, 0, L / 2), 'x': (L / 2, 0, 0)}[axis]
    cyl(g, YEL, (c[0] + o[0], c[1] + o[1], c[2] + o[2]), r * 0.85, 0.03, axis=axis, n=8)


def bomb(g, c, r, fuse_to=None, R=None, lit=True):
    ball(g, BOMB, c, r, n=10)
    rx, ry, rz = r if isinstance(r, (tuple, list)) else (r, r, r)
    cyl(g, D, (c[0], c[1] + ry * 0.98, c[2]), rx * 0.30, ry * 0.22, axis='y', n=8)
    if fuse_to:
        top = (c[0], c[1] + ry * 1.08, c[2])
        fuse(g, bezier(top, (top[0], top[1] + 0.25, top[2]), fuse_to, n=4))
        if lit: spark(g, fuse_to, 0.9)


def hazard_band(g, x0, x1, y0, y1, z, n=6):
    w = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * w
        k = YEL if i % 2 == 0 else D
        g.hull(k, [(a, y0, z), (a + w, y0, z), (a + w * 1.3, y1, z), (a + w * 0.3, y1, z),
                   (a, y0, z + 0.04), (a + w, y0, z + 0.04), (a + w * 1.3, y1, z + 0.04), (a + w * 0.3, y1, z + 0.04)], flat=True)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                               # bundle of dynamite sticks
        octcol(g, D, LX, 0.0, 0.40, 1.10, 1.86)
        for (dx, dz) in ((-0.32, 0.30), (0.0, 0.40), (0.32, 0.30), (-0.40, -0.10), (0.40, -0.10), (0.0, -0.38)):
            tnt(g, (LX + dx, 1.48, dz), 0.80, r=0.18, band=False)
        g.b(D, LX - 0.62, LX + 0.62, 1.58, 1.70, -0.60, 0.62)
        g.b(YEL, LX - 0.14, LX + 0.14, 1.56, 1.72, 0.60, 0.66)
        g.neon(R.at(1), 'S', LX + 0.62, -0.30, 0.30, 1.62, 1.66, t=0.03)
        fuse(g, [(LX + 0.32, 1.88, 0.30), (LX + 0.50, 2.06, 0.46), (LX + 0.62, 2.04, 0.68)])
        if R.at(3): spark(g, (LX + 0.64, 2.04, 0.72), 0.7)

    def foot(g, R):                                                               # landmine foot
        disc(g, D, (LX, 0.08, 0.14), 0.86, 0.16, axis='y', n=10)
        disc(g, BOMB, (LX, 0.40, 0.14), 0.78, 0.48, axis='y', n=10)
        ringc(g, YEL, (LX, 0.34, 0.14), 0.76, 0.84, 0.14, axis='y', n=10)
        for k in range(10):
            if k % 2:
                a0 = math.pi / 10 + 2 * math.pi * k / 10; a1 = a0 + 2 * math.pi / 10
                g.hull(D, [(LX + r * math.cos(a), y, 0.14 + r * math.sin(a)) for a in (a0, a1) for r in (0.75, 0.85) for y in (0.26, 0.42)])
        cyl(g, TNT, (LX, 0.70, 0.62), 0.12, 0.10, axis='y', n=8)                    # trigger button
        g.neon(R.at(1), 'F', 0.86, LX - 0.30, LX + 0.30, 0.50, 0.54, t=0.03)
        if R.at(2):
            for a in (0.6, 1.6, 2.6):
                ball(g, G, (LX + 0.70 * math.cos(a), 0.66, 0.14 + 0.70 * math.sin(a)), 0.06, n=6)

    def knee(g, R):
        g.b(YEL, LX - 0.36, LX + 0.36, 1.80, 2.22, 0.46, 0.58)
        hazard_band(g, LX - 0.34, LX + 0.30, 1.86, 2.16, 0.58, n=4)
        if R.at(2):
            g.spike(D, (LX, 2.10, 0.58), (LX, 2.40, 0.96), 0.22, 0.16, up=(1, 0, 0))

    def thigh(g, R):
        hazard_band(g, LX - 0.56, LX + 0.50, 2.18, 2.34, 0.60, n=6)
    leg(g, R, thigh=BOMB, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=BOMB, chest=BOMB, belly=BOMB, skip=('abs',))
    g.b(D, -0.86, 0.86, 3.30, 3.94, -0.58, 0.50)
    for x in (-0.56, 0.0, 0.56):                                                  # grenade belt
        ball(g, 'Body', (x, 3.62, 0.62), 0.22, n=8)
        g.b(D, x - 0.06, x + 0.06, 3.82, 3.92, 0.56, 0.68)
        ringc(g, YEL, (x + 0.10, 3.92, 0.62), 0.04, 0.08, 0.03, axis='z', n=6)
        g.neon(R.at(2), 'F', 0.84, x - 0.08, x + 0.08, 3.58, 3.62, t=0.02)
    hazard_band(g, -1.00, 1.00, 3.06, 3.26, 0.66, n=10)
    for sx in (-1, 1):                                                            # TNT sticks strapped on the pecs
        for k in range(3):
            tnt(g, (sx * (0.86 + k * 0.22), 5.14, 0.92), 0.88, r=0.10, band=False)
        g.b(D, *sorted((sx * 0.72, sx * 1.48)), 5.00, 5.10, 0.84, 1.04)
    g.neon(R.at(1), 'F', 0.51, -0.84, 0.84, 3.30, 3.33, t=0.03)


def head(p, g, R):
    base.neck(g, R)
    c = (0.0, 6.86, 0.0)
    ball(g, BOMB, c, (0.76, 0.74, 0.70), n=12)
    ball(g, BOMB, (-0.30, 7.22, 0.42), 0.16, n=6)
    # angry slanted eyes + frown
    for sx in (-1, 1):
        g.hull(D, [(sx * 0.12, 6.92, 0.66), (sx * 0.52, 7.04, 0.54), (sx * 0.12, 6.80, 0.68), (sx * 0.50, 6.80, 0.56),
                   (sx * 0.12, 6.92, 0.70), (sx * 0.52, 7.04, 0.58), (sx * 0.12, 6.80, 0.72), (sx * 0.50, 6.80, 0.60)])
        g.hull('Eyes', [(sx * 0.16, 6.90, 0.71), (sx * 0.46, 6.98, 0.61), (sx * 0.16, 6.83, 0.72), (sx * 0.44, 6.84, 0.62),
                        (sx * 0.16, 6.90, 0.74), (sx * 0.46, 6.98, 0.64), (sx * 0.16, 6.83, 0.75), (sx * 0.44, 6.84, 0.65)])
        g.ob(D, (sx * 0.30, 7.12, 0.60), (0.22, 0.04, 0.05), rot=(0, 0, sx * 0.35))   # brows
    g.hull(D, [(-0.28, 6.48, 0.66), (0.28, 6.48, 0.66), (-0.20, 6.56, 0.66), (0.20, 6.56, 0.66),
               (-0.28, 6.48, 0.70), (0.28, 6.48, 0.70), (-0.20, 6.56, 0.70), (0.20, 6.56, 0.70)])
    g.b(D, -0.22, 0.22, 6.40, 6.48, 0.62, 0.68)
    # fuse cap + burning fuse
    cyl(g, D, (0.0, 7.62, 0.0), 0.24, 0.20, axis='y', n=8)
    ringc(g, YEL, (0.0, 7.58, 0.0), 0.24, 0.28, 0.06, axis='y', n=8)
    fuse(g, bezier((0.0, 7.70, 0.0), (0.04, 8.00, -0.10), (0.30, 7.92, -0.30), n=4), r=0.06)
    spark(g, (0.34, 7.92, -0.32), 1.2 if R.at(3) else 0.9)
    # crack lines (it's about to blow)
    if R.at(2):
        g.st(G, (0.40, 7.30, 0.52), (0.58, 7.02, 0.44), 0.04, 0.02)
        g.st(G, (0.58, 7.02, 0.44), (0.52, 6.80, 0.52), 0.04, 0.02)
    g.neon(R.at(1), 'F', 0.36, -0.30, 0.30, 6.16, 6.20, t=0.03)


def arms(p, g, R):
    def fore(g, R):                                                               # bomb mortar barrel pointing forward
        g.b(BOMB, 1.48, 2.70, 2.86, 3.94, -0.58, 0.50)
        hazard_band(g, 1.52, 2.62, 2.92, 3.10, 0.50, n=5)
        cyl(g, D, (2.09, 3.52, 0.62), 0.40, 0.52, axis='z', n=10)
        cyl(g, BOMB, (2.09, 3.52, 1.02), 0.34, 0.40, axis='z', n=10, r2=0.40)
        ringc(g, TNT, (2.09, 3.52, 1.22), 0.30, 0.44, 0.10, axis='z', n=10)
        cyl(g, D, (2.09, 3.52, 1.26), 0.28, 0.04, axis='z', n=10)
        if R.at(3):                                                               # muzzle blast
            star(g, FIRE, (2.09, 3.52, 1.34), 0.16, 0.50, 7, 0.05, axis='z')
            star(g, YEL, (2.09, 3.52, 1.38), 0.10, 0.30, 7, 0.05, axis='z', rot=0.4)
        g.neon(R.at(1), 'S', 2.70, -0.40, 0.40, 3.40, 3.43, t=0.03)
        g.neon(R.at(2), 'S', 2.70, -0.40, 0.40, 3.60, 3.63, t=0.03)

    def upper(g, R):
        for k in range(3):
            tnt(g, (2.36 + 0.06, 4.70, -0.24 + k * 0.24), 0.62, r=0.10, band=False)
        g.b(D, 2.34, 2.56, 4.60, 4.70, -0.40, 0.40)

    def fist(g, R):
        block_fist(g, R, shell=BOMB, knuckle=TNT, palm=D)
    arm(g, R, upper=BOMB, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=BOMB, layers=1, skip=('front', 'crest'))
    hazard_band(g, 1.26, 2.82, 5.66, 5.86, 0.77, n=8)
    # TNT bundle (sticks along Z) strapped on top, with a digital timer
    for i, (dx, dy) in enumerate(((-0.40, 0.0), (0.0, 0.0), (0.40, 0.0), (-0.20, 0.32), (0.20, 0.32))):
        tnt(g, (2.04 + dx, 6.70 + dy, 0.0), 1.30, r=0.19, axis='z', band=False)
    for z in (-0.34, 0.34):
        g.b(D, 1.40, 2.68, 6.48, 7.10, z - 0.06, z + 0.06)
    g.b(D, 1.62, 2.46, 6.36, 6.66, 0.66, 0.78)                                      # timer
    g.b(G if R.at(1) else TNT, 1.68, 2.40, 6.42, 6.60, 0.78, 0.81)
    for x in (1.80, 2.00, 2.24):
        g.b(D, x, x + 0.04, 6.44, 6.58, 0.81, 0.82, flat=True)
    g.cable([(1.62, 6.52, 0.74), (1.50, 6.80, 0.70), (1.70, 7.02, 0.40)], sz=0.06, kinds=(TNT, YEL))
    fuse(g, [(2.24, 7.02, -0.40), (2.50, 7.30, -0.50), (2.70, 7.40, -0.30)])
    spark(g, (2.72, 7.40, -0.26), 1.0 if R.at(3) else 0.7)


def reactor(p, g, R):
    base.reactor(g, R, shell=BOMB)
    # TNT crate on the back + a giant bomb on top of it
    g.b(TNT, -0.86, 0.86, 3.60, 4.60, -1.90, -1.30)
    g.b(D, -0.88, 0.88, 3.58, 3.68, -1.92, -1.28); g.b(D, -0.88, 0.88, 4.52, 4.62, -1.92, -1.28)
    g.b(YEL, -0.50, 0.50, 3.84, 4.36, -1.93, -1.90)
    for x in (-0.36, -0.12, 0.12, 0.36):                                           # "TNT"-ish block letters
        g.b(D, x - 0.06, x + 0.06, 3.92, 4.28, -1.96, -1.93, flat=True)
    bomb(g, (0.0, 5.34, -1.50), (0.74, 0.74, 0.46), fuse_to=(0.44, 6.50, -1.70))
    g.neon(R.at(1), 'K', -1.93, -0.80, 0.80, 4.64, 4.68, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(BOMB, 0.90, 1.30, 5.30, 6.20, -1.84, -1.58)
    # two explosion bursts (big + small), smoke puffs, flying shrapnel
    jit = (1.0, 0.72, 0.92, 0.66, 1.0, 0.80, 0.94, 0.70, 0.86)
    star(g, FIRE, (2.50, 6.60, -1.76), 0.62, 1.20, 9, 0.08, axis='z', jitter=jit)
    star(g, YEL, (2.50, 6.60, -1.84), 0.42, 0.78, 9, 0.06, axis='z', rot=0.35, jitter=jit)
    ball(g, G, (2.50, 6.60, -1.90), 0.22, n=8)
    star(g, FIRE, (1.90, 4.90, -1.70), 0.30, 0.62, 7, 0.07, axis='z', rot=0.2, jitter=jit)
    star(g, YEL, (1.90, 4.90, -1.76), 0.18, 0.38, 7, 0.05, axis='z', rot=0.6, jitter=jit)
    for (x, y, r) in ((1.40, 6.70, 0.24), (3.20, 5.40, 0.22), (1.60, 7.40, 0.16)):  # smoke puffs
        ball(g, D, (x, y, -1.66), r, n=8)
    for (a, b) in (((3.30, 7.40), (3.50, 7.75)), ((3.40, 6.10), (3.58, 6.00)), ((2.80, 4.70), (3.00, 4.50))):
        g.spike(BOMB, (a[0], a[1], -1.76), (b[0], b[1], -1.76), 0.16, 0.08)
    if R.at(3):
        for (x, y) in ((3.10, 7.30), (3.30, 6.50), (2.40, 7.62)):
            ball(g, G, (x, y, -1.80), 0.06, n=6)


def core(p, g, R):
    import corebase
    def heart(g, R):
        ball(g, BOMB, (0.0, -0.02, 0.0), 0.48, n=10)
        cyl(g, D, (0.0, 0.48, 0.0), 0.14, 0.12, axis='y', n=8)
        fuse(g, bezier((0.0, 0.54, 0.0), (0.06, 0.70, 0.10), (0.24, 0.66, 0.30), n=3), r=0.04)
        spark(g, (0.26, 0.66, 0.34), 0.8)
        for sx in (-1, 1):
            g.b('Eyes', *sorted((sx * 0.10, sx * 0.26)), 0.04, 0.12, 0.44, 0.48)
    corebase.cube(g, R, body=TNT, heart=heart)
    for k in range(4):                                                             # hazard ring segments (spin)
        a = k * math.pi / 2 + math.pi / 4
        g.ob('Ring2', (1.18 * math.cos(a), 1.18 * math.sin(a), 0.0), (0.16, 0.06, 0.08), rot=(0, 0, a + math.pi / 2))
    g.ring('Ring1', 1.18, 0.06, 0.06, n=12)
