# RAMEN — Meltdown components (rank 23, tier 3), Meltdown core (Fusion Reactor holding a mini ramen bowl)
# Read: a bowl of RAMEN — red lacquer bowl with a white key-pattern band, golden noodles, soft-boiled egg halves
# (white + orange yolk), naruto fish-cake swirls, nori sheets, chopsticks, rising steam.
# Head = ramen bowl full of noodles with egg, naruto, nori and crossed chopsticks; pads = giant egg halves;
# legs = flared bowl greaves + ceramic soup-spoon (renge) boots; forearms = noodle-wrapped bracers with chopsticks;
# chest = naruto pecs + noodle belly; back = steaming stock pot with a ladle; wings = chopsticks lifting noodles
# with nori sails. Tier 3 (steam/broth glow).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4llib import cyl, ringc, ball, horn, bezier, rbox, curl

THEME = {
    'name': 'ramen', 'core': 'reactor',
    'colors': {'Body': (0.80, 0.15, 0.12), 'Body2': (0.98, 0.84, 0.46), 'Body3': (0.97, 0.95, 0.90),
               'Body4': (0.98, 0.58, 0.12), 'Dark': (0.13, 0.11, 0.11), 'Ring1': (0.97, 0.95, 0.90), 'Ring2': (0.80, 0.15, 0.12)},
}
BOWL, NOOD, WHT, YOLK = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def keyband(g, cx, cz, r, y0, y1, rz=None, n=8):
    """white band with red key-pattern notches (ramen bowl rim pattern)"""
    rz = r if rz is None else rz
    octcol(g, WHT, cx, cz, r, y0, y1, rz=rz)
    h = y1 - y0
    for i in range(n):
        a = 2 * PI * i / n + PI / n
        ux, uz = math.cos(a), math.sin(a)
        px, pz = -uz, ux
        for (o, v0, v1) in ((-0.07, 0.25, 0.75), (0.05, 0.25, 0.40)):
            c = (cx + ux * (r * 0.96 + 0.0), cz + uz * (rz * 0.96))
            pts = []
            for w in (o - 0.05, o + 0.05):
                for y in (y0 + h * v0, y0 + h * v1):
                    for d in (0.0, 0.05):
                        pts.append((c[0] + px * w * r * 1.6 + ux * d, y, c[1] + pz * w * r * 1.6 + uz * d))
            g.hull(BOWL, pts, flat=True)


def egg(g, c, r, axis='y', sq=0.55):
    """half soft-boiled egg, cut face pointing +axis"""
    x, y, z = c
    if axis == 'y':
        ball(g, WHT, (x, y, z), (r, r * sq, r * 1.15), n=8)
        ball(g, YOLK, (x, y + r * sq * 0.70, z), (r * 0.52, r * 0.22, r * 0.56), n=8)
    else:
        ball(g, WHT, (x, y, z), (r * sq, r * 1.15, r), n=8)
        ball(g, YOLK, (x + r * sq * 0.70, y, z), (r * 0.22, r * 0.56, r * 0.52), n=8)


def naruto(g, face, pl, u, v, r, t=0.06):
    """white fish-cake disc with a red swirl"""
    from lib6 import fp
    n = 10
    pts = []
    for i in range(n):
        a = 2 * PI * i / n
        for w in (0, t):
            pts.append(fp(face, pl, u + r * math.cos(a) + (0.04 * r if i % 2 else 0) * math.cos(a), v + r * math.sin(a), w))
    g.hull(WHT, pts)
    prev = None
    for i in range(9):
        tt = i / 8; a = tt * 2.2 * PI; rr = r * 0.72 * (1 - 0.8 * tt)
        p = (u + rr * math.cos(a), v + rr * math.sin(a))
        if prev:
            g.hull(BOWL, [fp(face, pl, q[0] + du, q[1] + dv, w) for q in (prev, p) for du in (-0.035, 0.035) for dv in (-0.035, 0.035) for w in (t, t + 0.02)], flat=True)
        prev = p


def noodles(g, cx, cz, r, y, n=5, seed=0, amp=0.05):
    """wavy noodle strands lying across a disc of radius r at height y"""
    for i in range(n):
        zz = cz - r * 0.75 + 1.5 * r * (i + 0.5) / n
        half = math.sqrt(max(0.01, r * r - (zz - cz) ** 2)) * 0.92
        pts = [(cx - half + 2 * half * k / 6, y + (amp if (k + i) % 2 else 0.0), zz + 0.04 * math.sin(k * 1.7 + seed)) for k in range(7)]
        horn(g, NOOD, pts, 0.055, 0.05, n=5)


def chopstick(g, a, b, w=0.10, kind=BOWL, tip=WHT):
    a, b = Vector(a), Vector(b); d = (b - a)
    g.taper(kind, tuple(a), tuple(a + d * 0.62), w, w, w * 0.8, w * 0.8)
    g.taper(tip, tuple(a + d * 0.62), tuple(b), w * 0.8, w * 0.8, w * 0.45, w * 0.45)
    g.taper(D, tuple(a + d * 0.10), tuple(a + d * 0.16), w * 1.15, w * 1.15, w * 1.15, w * 1.15)


def steam(g, base_pt, h, s=1.0, phase=0.0):
    x, y, z = base_pt
    pts = [(x + 0.12 * s * math.sin(phase + k * 1.4), y + h * k / 5, z) for k in range(6)]
    horn(g, G, pts, 0.07 * s, 0.03 * s, n=5)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                   # flared bowl greave
        octcone(g, BOWL, LX, 0.0, 0.48, 0.66, 1.10, 1.86)
        keyband(g, LX, 0.0, 0.62, 1.62, 1.80)
        g.neon(R.at(2), 'F', 0.58, LX - 0.30, LX + 0.30, 1.30, 1.34, t=0.08)

    def foot(g, R):                                                                   # ceramic renge (soup spoon) boot
        g.b(D, LX - 0.60, LX + 0.60, 0.0, 0.12, -0.80, 0.80)
        rbox(g, WHT, LX - 0.56, LX + 0.56, 0.12, 0.74, -0.76, 0.54, c=0.14)
        g.hull(WHT, [(LX + sx * 0.52, 0.12, 0.50) for sx in (-1, 1)] + [(LX + sx * 0.44, 0.50, 0.50) for sx in (-1, 1)]
               + [(LX + sx * 0.36, 0.12, 1.20) for sx in (-1, 1)] + [(LX + sx * 0.28, 0.30, 1.22) for sx in (-1, 1)])
        g.hull(BOWL, [(LX + sx * 0.30, 0.30, 0.70) for sx in (-1, 1)] + [(LX + sx * 0.22, 0.32, 1.10) for sx in (-1, 1)]
               + [(LX + sx * 0.30, 0.34, 0.70) for sx in (-1, 1)] + [(LX + sx * 0.22, 0.36, 1.10) for sx in (-1, 1)], flat=True)
        g.b(BOWL, LX - 0.58, LX + 0.58, 0.60, 0.70, -0.78, 0.52)
        g.neon(R.at(1), 'S', LX + 0.56, -0.60, 0.40, 0.36, 0.40, t=0.03)

    def knee(g, R):
        naruto(g, 'F', 0.46, LX, 2.00, 0.30)
        if R.at(3):
            g.b(G, LX - 0.04, LX + 0.04, 2.30, 2.40, 0.48, 0.52)

    def thigh(g, R):                                                                  # noodle wrap
        for i in range(3):
            y = 2.26 + i * 0.16
            horn(g, NOOD, [(LX + 0.62 * math.cos(a), y + 0.03 * math.sin(3 * a), 0.56 * math.sin(a)) for a in [k * PI / 4 - PI / 2 for k in range(5)]],
                 0.05, 0.05, n=5)
    leg(g, R, thigh=BOWL, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=BOWL, chest=WHT, belly=NOOD, skip=('pecs', 'abs'))
    for sx in (-1, 1):
        g.b(BOWL, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.66, 0.62, 0.72)
        naruto(g, 'F', 0.72, sx * 1.08, 5.16, 0.32)
    # noodle belly (wavy strands) between white key bands
    g.b(WHT, -0.84, 0.84, 3.84, 3.94, -0.58, 0.50)
    for i in range(4):
        y = 3.38 + i * 0.13
        horn(g, NOOD, [(-0.78 + 1.56 * k / 6, y + (0.04 if (k + i) % 2 else 0.0), 0.50) for k in range(7)], 0.055, 0.055, n=5)
    g.b(WHT, -0.84, 0.84, 3.30, 3.36, -0.58, 0.50)
    # chopsticks tucked diagonally across the chest
    g.neon(R.at(1), 'F', 0.72, 0.80, 1.40, 4.72, 4.75, t=0.03, sym=True)
    if R.at(3):
        steam(g, (-0.40, 5.80, 0.40), 0.40, s=0.7)


def head(p, g, R):
    base.neck(g, R)
    octcone(g, BOWL, 0.0, 0.0, 0.50, 0.86, 6.12, 7.16)                                 # the bowl
    octcol(g, D, 0.0, 0.0, 0.54, 6.10, 6.20)                                          # foot ring
    keyband(g, 0.0, 0.0, 0.84, 6.86, 7.06)
    octcol(g, WHT, 0.0, 0.0, 0.88, 7.12, 7.20)                                        # rim
    octcol(g, NOOD, 0.0, 0.0, 0.80, 7.12, 7.22)                                       # broth + noodles
    noodles(g, 0.0, 0.0, 0.78, 7.26, n=5, seed=1)
    egg(g, (0.36, 7.34, 0.30), 0.26)
    naruto(g, 'T', 7.28, -0.34, 0.34, 0.22)
    g.ob(D, (0.0, 7.62, -0.54), (0.42, 0.40, 0.03), rot=(-0.25, 0, 0))                  # nori sheet
    chopstick(g, (-0.70, 7.30, 0.10), (0.60, 8.12, -0.40), w=0.10)
    chopstick(g, (-0.56, 7.30, 0.28), (0.78, 8.06, -0.22), w=0.10)
    # face on the bowl front
    g.b(D, -0.50, 0.50, 6.42, 6.74, 0.66, 0.74)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.10, sx * 0.42)), 6.48, 6.68, 0.72, 0.78)
    if R.at(3):
        for (x, z, ph) in ((-0.30, -0.10, 0.0), (0.10, -0.30, 1.4)):
            steam(g, (x, 7.30, z), 0.80, s=0.9, phase=ph)
    g.neon(R.at(1), 'F', 0.74, -0.40, 0.40, 6.30, 6.33, t=0.02)


def arms(p, g, R):
    def fore(g, R):                                                                  # noodle-wrapped bracer + chopsticks
        octcol(g, BOWL, 2.09, 0.0, 0.60, 2.84, 3.96)
        for i in range(4):
            y = 3.00 + i * 0.26
            pts = [(2.09 + 0.64 * math.cos(a), y + 0.05 * math.sin(2 * a), 0.64 * math.sin(a)) for a in [k * PI / 4 for k in range(9)]]
            horn(g, NOOD, pts, 0.06, 0.06, n=5)
        chopstick(g, (2.78, 2.80, -0.24), (2.78, 4.70, -0.24), w=0.10)
        chopstick(g, (2.78, 2.80, 0.04), (2.78, 4.80, 0.04), w=0.10)
        g.neon(R.at(2), 'F', 0.62, 1.70, 2.48, 3.88, 3.92, t=0.03)

    def upper(g, R):
        naruto(g, 'S', 2.36, 0.0, 4.70, 0.26)

    def fist(g, R):
        block_fist(g, R, shell=WHT, knuckle=BOWL, palm=D)
    arm(g, R, upper=BOWL, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=BOWL, layers=1, skip=('front', 'side', 'crest', 'back'))
    keyband(g, 2.04, 0.0, 0.78, 5.70, 5.84, rz=0.74)
    egg(g, (2.04, 6.56, 0.0), 0.78, sq=0.50)                                            # giant egg half, yolk up
    ball(g, WHT, (2.04, 6.70, 0.0), (0.66, 0.30, 0.76), n=8)
    ball(g, YOLK, (2.04, 6.94, 0.0), (0.42, 0.14, 0.46), n=8)
    if R.at(2):
        ball(g, G, (2.04, 7.04, 0.0), (0.20, 0.08, 0.22), n=6)
    if R.at(3):
        steam(g, (2.30, 7.04, -0.30), 0.50, s=0.7)
    g.neon(R.at(1), 'F', 0.80, 1.40, 2.66, 5.72, 5.76, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=BOWL)
    # steaming stock pot with lid, handles and a ladle
    octcol(g, D, 0.0, -1.50, 0.86, 3.70, 5.30, rz=0.46)
    octcol(g, BOWL, 0.0, -1.50, 0.90, 4.20, 4.70, rz=0.50)
    keyband(g, 0.0, -1.50, 0.92, 4.30, 4.60, rz=0.52)
    octcol(g, WHT, 0.0, -1.50, 0.80, 5.30, 5.40, rz=0.42)
    octcone(g, WHT, 0.0, -1.50, 0.40, 0.14, 5.40, 5.62)
    ball(g, BOWL, (0.0, 5.70, -1.50), 0.10, n=6)
    for sx in (-1, 1):
        g.b(D, *sorted((sx * 0.86, sx * 1.12)), 5.00, 5.10, -1.62, -1.38)
    g.taper(WHT, (0.50, 5.36, -1.70), (1.10, 6.30, -1.80), 0.10, 0.06, 0.10, 0.06)        # ladle handle
    ball(g, WHT, (0.48, 5.32, -1.68), (0.20, 0.10, 0.20), n=6)
    if R.at(3):
        for (x, ph) in ((-0.50, 0.0), (-0.10, 1.2), (0.30, 2.4)):
            steam(g, (x, 5.62, -1.56), 1.00, s=1.0, phase=ph)
    g.neon(R.at(1), 'K', -1.98, -0.60, 0.60, 3.84, 3.88, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.76
    # two big chopsticks lifting noodles, nori sheets as sails
    for (a, b) in (((1.00, 5.70), (3.10, 7.70)), ((1.00, 5.40), (3.24, 5.96))):
        chopstick(g, (a[0], a[1], z), (b[0], b[1], z), w=0.16)
    for i, (x, y) in enumerate(((1.90, 6.46), (2.36, 6.90), (2.80, 7.30))):         # noodle strands hanging
        drop = 1.30 - 0.20 * i
        pts = bezier((x, y, z + 0.06), (x + 0.20, y - drop * 0.5, z + 0.12), (x - 0.06, y - drop, z + 0.06), n=5)
        horn(g, NOOD, pts, 0.06, 0.05, n=5)
        if R.at(3):
            ball(g, G, pts[-1], 0.06, n=6)
    for (c, rot) in (((1.70, 6.10, z - 0.10), 0.5), ((2.60, 5.20, z - 0.10), -0.2)):     # nori sails
        g.ob(D, c, (0.36, 0.44, 0.03), rot=(0, 0, rot))
        g.ob(NOOD, (c[0], c[1], c[2] - 0.04), (0.30, 0.05, 0.02), rot=(0, 0, rot))
    rbox(g, BOWL, 0.90, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)
    egg(g, (3.00, 5.34, z), 0.22, axis='y')


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                  # mini ramen bowl
        octcone(g, BOWL, 0.0, 0.0, 0.28, 0.46, -0.50, 0.12)
        keyband(g, 0.0, 0.0, 0.45, -0.04, 0.08)
        octcol(g, NOOD, 0.0, 0.0, 0.42, 0.10, 0.16)
        noodles(g, 0.0, 0.0, 0.40, 0.18, n=3, seed=3, amp=0.03)
        egg(g, (0.16, 0.22, 0.14), 0.13)
        chopstick(g, (-0.40, 0.14, 0.0), (0.30, 0.60, -0.20), w=0.06)
        g.b('Glow', -0.30, 0.30, -0.36, -0.30, 0.30, 0.36)
    corebase.reactor(g, R, body=BOWL, heart=heart)
    corebase.reactor_ring(g, R)
