# UNICORN — Firmware components (rank 18, tier 2), Blackhat core (Crystal claws holding a spiral horn; topper
# "corne_licorne")
# Read: a magical UNICORN — pearl-white body, a long GOLD SPIRAL HORN, a flowing pink + lavender pastel mane and
# tail, gold hooves, gold stars and hearts.  (Pegasus is white/blue with feather wings; unicorn has NO feathers:
# its identity is the horn, the pastel mane and star magic.)
# Head = horse head with a big gold spiral horn and a pink/lavender mane crest; pads = cascading mane curls with a
# gold star; legs = twisted candy-stripe stockings + fluffy fetlocks + gold hooves; forearms = bracers carrying a
# spiral horn lance, star-gem fists; chest = gold star emblems + heart; back = long flowing pastel tail on a gold
# clasp; wings = fanned mane ribbons ending in gold stars.  Tier 2: glowing heart, horn spiral glow, star sparkles.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, disc, ring
from w6rlib import squeeze_x, cyl, ringc, ball, horn, bezier, curl, rbox, star, sparkle, spiral_horn, wavy_lock, funnel, helix

THEME = {
    'name': 'unicorn', 'core': 'crystal',
    'colors': {'Body': (0.97, 0.95, 0.99), 'Body2': (0.98, 0.50, 0.78), 'Body3': (1.00, 0.80, 0.30),
               'Body4': (0.66, 0.54, 0.98), 'Dark': (0.24, 0.16, 0.34), 'Ring1': (1.00, 0.80, 0.30), 'Ring2': (0.98, 0.50, 0.78)},
}
PEARL, PINK, GOLD, LAV = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi
MANE = (PINK, LAV)


def heart(g, kind, c, s, t=0.08, axis='z'):
    """pixel heart (row runs) centred c, width ~1.1*s; axis z faces +Z, axis x faces +X"""
    rows = [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]
    p = 1.1 * s / 7
    for j, row in enumerate(rows):
        i = 0
        while i < 7:
            if row[i] != 'X': i += 1; continue
            k = i
            while k < 7 and row[k] == 'X': k += 1
            u0 = (i - 3.5) * p; u1 = (k - 3.5) * p; v1 = (3 - j) * p; v0 = v1 - p
            if axis == 'z': g.b(kind, c[0] + u0, c[0] + u1, c[1] + v0, c[1] + v1, c[2] - t / 2, c[2] + t / 2)
            else: g.b(kind, c[0] - t / 2, c[0] + t / 2, c[1] + v0, c[1] + v1, c[2] + u0, c[2] + u1)
            i = k


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                  # twisted candy-stripe stocking
        at = funnel(g, (PEARL,), (LX, 0, 0.0), 1.10, 1.86, 0.50, 0.58, n=3, wob=0.0, ex=1.0)
        helix(g, PINK, at, 0.0, 1.0, 1.5, 0.08, k=14, out=0.0)
        helix(g, LAV, at, 0.0, 1.0, 1.5, 0.08, k=14, ph=PI, out=0.0)
        star(g, GOLD, (LX, 1.50, 0.62), 0.20, t=0.06, axis='z')
        g.neon(R.at(2), 'S', LX + 0.58, -0.20, 0.20, 1.72, 1.76, t=0.03)

    def foot(g, R):                                                                  # fluffy fetlock + gold hoof
        cyl(g, GOLD, (LX, 0.12, 0.10), 0.66, 0.24, axis='y', n=10, r2=0.62)
        cyl(g, D, (LX, 0.02, 0.10), 0.62, 0.06, axis='y', n=10)
        cyl(g, PEARL, (LX, 0.48, 0.10), 0.60, 0.48, axis='y', n=10, r2=0.50)
        g.b(D, LX - 0.30, LX + 0.30, 0.0, 0.26, 0.68, 0.78)                          # hoof notch
        for k in range(8):                                                           # fetlock tufts
            a = 2 * PI * k / 8 + 0.2
            ball(g, MANE[k % 2], (LX + 0.56 * math.cos(a), 0.82, 0.10 + 0.56 * math.sin(a)), (0.20, 0.18, 0.20), n=6)
        g.neon(R.at(1), 'F', 0.74, LX - 0.30, LX + 0.30, 0.20, 0.23, t=0.03)

    def knee(g, R):
        ball(g, PINK, (LX, 2.00, 0.50), (0.20, 0.20, 0.12), n=8)
        if R.at(2):
            ball(g, G, (LX, 2.00, 0.60), (0.08, 0.08, 0.05), n=6)

    def thigh(g, R):
        star(g, GOLD, (LX + 0.62, 2.44, 0.0), 0.20, t=0.06, axis='x')
    leg(g, R, thigh=PEARL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=PEARL, chest=PEARL, belly=LAV)
    for sx in (-1, 1):
        star(g, GOLD, (sx * 1.06, 5.18, 1.00), 0.30, t=0.08, axis='z')
        if R.at(2):
            star(g, G, (sx * 1.06, 5.18, 1.05), 0.12, t=0.04, axis='z')
    heart(g, PINK, (0.0, 3.66, 0.62), 0.60, t=0.10)
    if R.at(2):
        heart(g, G, (0.0, 3.68, 0.68), 0.26, t=0.04)
    # mane flowing down from the collar over the back
    for k, x in enumerate((-0.70, -0.35, 0.0, 0.35, 0.70)):
        wavy_lock(g, (MANE[k % 2], MANE[(k + 1) % 2]), (x, 5.98, -0.70), (0.0, -0.6, -0.35), 1.10, 0.14, amp=0.10, side=(1, 0, 0))
    g.b(GOLD, -1.02, 1.02, 3.10, 3.22, 0.62, 0.68)


def head(p, g, R):
    base.neck(g, R)
    g.b(PEARL, -0.50, 0.50, 6.10, 7.10, -0.56, 0.40)                                 # skull
    g.taper(PEARL, (0.0, 6.70, 0.20), (0.0, 6.40, 1.04), 0.82, 0.74, 0.62, 0.56, up=(0, 1, 0))
    g.taper(PEARL, (0.0, 6.42, 0.98), (0.0, 6.34, 1.24), 0.62, 0.56, 0.56, 0.48, up=(0, 1, 0))  # soft nose
    for sx in (-1, 1):
        g.b(PINK, sx * 0.15 - 0.08, sx * 0.15 + 0.08, 6.38, 6.52, 1.22, 1.28)
        g.b('Eyes', sx * 0.30 - 0.14, sx * 0.30 + 0.14, 6.78, 6.94, 0.40, 0.44, flat=True)
        g.b(D, sx * 0.30 - 0.16, sx * 0.30 + 0.16, 6.94, 6.98, 0.40, 0.44, flat=True)  # lashes line
        for j in range(3):
            g.st(D, (sx * (0.20 + j * 0.08), 6.96, 0.43), (sx * (0.24 + j * 0.10), 7.06, 0.46), 0.03, 0.02)
        g.hull(PEARL, [(sx * 0.18, 7.10, -0.22), (sx * 0.46, 7.10, -0.22), (sx * 0.18, 7.10, 0.04), (sx * 0.46, 7.10, 0.04),
                       (sx * 0.40, 7.60, -0.12)])
        g.hull(PINK, [(sx * 0.24, 7.12, 0.05), (sx * 0.40, 7.12, 0.05), (sx * 0.36, 7.48, -0.06), (sx * 0.24, 7.12, 0.07),
                      (sx * 0.40, 7.12, 0.07)])
    # gold spiral horn from the forehead, angled forward-up
    cyl(g, GOLD, (0.0, 7.10, 0.24), 0.18, 0.10, axis='y', n=8)
    spiral_horn(g, (0.0, 7.12, 0.24), (0.0, 8.18, 0.62), 0.16, GOLD, PEARL if not R.at(2) else G, segs=5, turns=3.0, rib=0.05)
    # mane crest: alternating pink / lavender locks over the crown and down the back of the head
    for k, (y, z) in enumerate(((7.10, 0.02), (7.12, -0.20), (7.04, -0.42), (6.80, -0.60), (6.48, -0.66), (6.18, -0.66))):
        wavy_lock(g, (MANE[k % 2],), (0.0, y, z), (0.0, 0.55 - k * 0.18, -0.8), 0.52, 0.17, amp=0.08, side=(1, 0, 0), k=4)
    wavy_lock(g, (PINK, LAV), (0.10, 7.12, 0.30), (0.5, -0.6, 0.4), 0.50, 0.10, amp=0.06, side=(0, 0, 1), k=4)  # forelock
    if R.at(2):
        sparkle(g, G, (-0.46, 7.84, 0.40), 0.14, axis='z')


def arms(p, g, R):
    def fore(g, R):                                                                  # pearl bracer + spiral horn lance
        octcol(g, PEARL, 2.09, 0.0, 0.62, 2.84, 3.96)
        for y in (2.94, 3.86):
            octcol(g, GOLD, 2.09, 0.0, 0.66, y - 0.05, y + 0.05)
        star(g, PINK, (2.09, 3.42, 0.66), 0.30, t=0.08, axis='z')
        spiral_horn(g, (2.78, 3.90, 0.10), (2.92, 2.10, 0.46), 0.15, GOLD, PEARL if not R.at(2) else G, segs=5, turns=2.5, rib=0.045)
        cyl(g, GOLD, (2.78, 3.92, 0.10), 0.20, 0.12, axis='y', n=8)
        g.neon(R.at(2), 'K', -0.62, 1.70, 2.48, 3.40, 3.44, t=0.03)

    def fist(g, R):                                                                  # star-gem fist
        block_fist(g, R, shell=PEARL, knuckle=GOLD, palm=D)
        star(g, LAV, (2.09, 2.30, 0.74), 0.22, t=0.06, axis='z')

    def upper(g, R):
        for k in range(3):
            wavy_lock(g, (MANE[k % 2],), (1.70 + k * 0.30, 5.10, -0.40), (0.1, -1, -0.15), 0.66, 0.11, amp=0.06, side=(0, 0, 1), k=4)
    arm(g, R, upper=PEARL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=PEARL, layers=2, skip=('front', 'side'))
    # cascading mane curls over the pad + a big gold star on top
    for k, z in enumerate((-0.56, -0.28, 0.0, 0.28, 0.56)):
        kd = MANE[k % 2]
        horn(g, kd, bezier((1.60, 6.86, z), (2.70, 7.10, z * 1.1), (3.04, 6.10, z * 1.15), n=5), 0.17, 0.08, n=6)
        curl(g, kd, (2.94, 5.96, z * 1.15), 0.14, turns=1.0, axis='z', n=8, sz=0.07)
    star(g, GOLD, (2.00, 7.20, 0.0), 0.36, t=0.10, axis='z')
    if R.at(2):
        star(g, G, (2.00, 7.20, 0.06), 0.14, t=0.04, axis='z')
        sparkle(g, G, (2.60, 7.40, 0.30), 0.10, axis='z')


def reactor(p, g, R):
    base.reactor(g, R, shell=PEARL)
    # gold clasp + long flowing pastel tail
    cyl(g, GOLD, (0.0, 5.10, -1.50), 0.30, 0.20, axis='z', n=8)
    heart(g, PINK, (0.0, 5.12, -1.62), 0.26, t=0.06)
    for k, (dx, L) in enumerate(((-0.80, 1.50), (-0.52, 1.66), (-0.24, 1.76), (0.04, 1.80), (0.30, 1.74), (0.56, 1.60), (0.82, 1.44))):
        wavy_lock(g, (MANE[k % 2], MANE[k % 2], PEARL if k % 3 == 0 else MANE[(k + 1) % 2]), (dx * 0.35, 5.20, -1.58), (dx * 0.55, -1, -0.12), L, 0.27,
                  amp=0.14, waves=1.5 + (k % 3) * 0.25, side=(1, 0, 0), k=6, w1=0.07)
    for k, dx in enumerate((-0.66, -0.22, 0.22, 0.66)):
        curl(g, MANE[k % 2], (dx * 1.2, 3.66, -1.80), 0.18, turns=1.0, axis='z', n=8, sz=0.09)
    if R.at(2):
        for (x, y) in ((-0.70, 4.40), (0.72, 4.00), (0.20, 5.70)):
            sparkle(g, G, (x, y, -1.70), 0.13, axis='z')


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.62
    # fan of flowing mane ribbons, tipped with gold stars
    for k, (ang, L) in enumerate(((1.05, 2.10), (0.70, 2.50), (0.35, 2.40), (0.02, 2.00))):
        d = (math.cos(ang), math.sin(ang), -0.05)
        kd = (PINK, LAV, PEARL, PINK)[k]
        wavy_lock(g, (kd,), (1.10, 5.60, z), d, L, 0.20, amp=0.18, waves=1.8, side=(-math.sin(ang), math.cos(ang), 0), k=7, w1=0.07)
        tip = (1.10 + d[0] * L, 5.60 + d[1] * L, z - 0.10)
        star(g, GOLD, tip, 0.24 - 0.02 * k, t=0.08, axis='z')
    if R.at(2):
        for (x, y) in ((2.10, 7.10), (3.00, 6.30)):
            sparkle(g, G, (x, y, z - 0.12), 0.12, axis='z')
    squeeze_x(p, 1.2, 3.30)                                                         # wing width budget (<= 4.2 raw)


def core(p, g, R):
    import corebase
    def heart_(g, R):                                                                # spiral horn crystal + stars
        cyl(g, GOLD, (0.0, -0.56, 0.0), 0.26, 0.12, axis='y', n=8)
        spiral_horn(g, (0.0, -0.52, 0.0), (0.0, 0.70, 0.0), 0.22, GOLD, 'Glow', segs=5, turns=3.0, rib=0.06)
        for (x, y) in ((-0.40, 0.10), (0.40, -0.10)):
            star(g, PINK, (x, y, 0.10), 0.16, t=0.05, axis='z')
    corebase.crystal(g, R, body=PEARL, heart=heart_)
