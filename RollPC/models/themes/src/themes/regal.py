# REGAL — Encrypted components (rank 8, tier 1), Hacked core (Cube Vault treasury holding a mini crown)
# Read: a KING — royal purple, gold, white ermine with black tail spots, ruby jewels, crown, sceptre, cape.
# Head = purple helm wearing a gold crown with ruby-tipped points and an ermine band; pads = ermine mantle pads with
# gold epaulette fringe; legs = purple hose with gold garters + pointed royal shoes with gold buckles; forearms = gold
# cuffs with a ruby; fists = white royal gloves; chest = gold chain of office + red sash; back = royal cape with an
# ermine hem and a gold orb clasp; wings = fleur-de-lis sceptres. Tier 1 (modest, little glow).
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w4llib import cyl, ringc, ball, rbox, brilliant

THEME = {
    'name': 'regal', 'core': 'cube',
    'colors': {'Body': (0.42, 0.16, 0.62), 'Body2': (0.97, 0.77, 0.22), 'Body3': (0.97, 0.96, 0.92),
               'Body4': (0.82, 0.08, 0.18), 'Dark': (0.14, 0.10, 0.16), 'Ring1': (0.97, 0.77, 0.22), 'Ring2': (0.42, 0.16, 0.62)},
}
PUR, GOLD, ERM, RUBY = 'Body', 'Body2', 'Body3', 'Body4'
PI = math.pi


def ermine_spots(g, face, pl, u0, u1, v, n, sym=False):
    for i in range(n):
        u = u0 + (u1 - u0) * (i + 0.5) / n
        g.f(D, face, pl, u - 0.04, u + 0.04, v - 0.07 + (0.05 if i % 2 else 0), v + 0.05 + (0.05 if i % 2 else 0), 0, 0.03, sym=sym, flat=True)


def fleur(g, c, s=1.0, z=None, kind=GOLD, gem=RUBY):
    """fleur-de-lis in the XY plane at depth c[2]"""
    x, y, zz = c; t = 0.06 * s
    g.hull(kind, [(x, y + 0.42 * s, zz), (x - 0.10 * s, y + 0.10 * s, zz), (x + 0.10 * s, y + 0.10 * s, zz), (x, y - 0.06 * s, zz)]
           + [(x, y + 0.36 * s, zz + t), (x, y + 0.36 * s, zz - t), (x, y, zz + t), (x, y, zz - t)])
    for sx in (-1, 1):
        g.hull(kind, [(x + sx * 0.06 * s, y + 0.04 * s, zz), (x + sx * 0.30 * s, y + 0.30 * s, zz), (x + sx * 0.34 * s, y + 0.12 * s, zz),
                      (x + sx * 0.14 * s, y - 0.06 * s, zz)] + [(x + sx * 0.22 * s, y + 0.16 * s, zz + d) for d in (-t, t)])
    g.b(kind, x - 0.22 * s, x + 0.22 * s, y - 0.10 * s, y - 0.02 * s, zz - t, zz + t)
    if gem:
        ball(g, gem, (x, y + 0.04 * s, zz + t * 0.8), 0.06 * s, n=6)


def crown(g, cx, cy, cz, r, h, n=8, rz=None, glow=False):
    rz = r if rz is None else rz
    octcol(g, ERM, cx, cz, r + 0.06, cy, cy + h * 0.30, rz=rz + 0.06)                 # ermine band
    for k in range(6):
        a = PI / 6 + 2 * PI * k / 6
        g.b(D, cx + (r + 0.06) * math.cos(a) - 0.03, cx + (r + 0.06) * math.cos(a) + 0.03, cy + 0.04, cy + h * 0.22,
            cz + (rz + 0.07) * math.sin(a) - 0.03, cz + (rz + 0.07) * math.sin(a) + 0.03)
    octcol(g, GOLD, cx, cz, r, cy + h * 0.30, cy + h * 0.55, rz=rz)
    for k in range(n):                                                                 # points
        a = PI / 2 + 2 * PI * k / n
        px, pz = cx + r * 0.92 * math.cos(a), cz + rz * 0.92 * math.sin(a)
        tx, tz = math.cos(a + PI / 2), math.sin(a + PI / 2)
        g.hull(GOLD, [(px + tx * 0.16 * sx, cy + h * 0.55, pz + tz * 0.16 * sx) for sx in (-1, 1)]
               + [(px - math.cos(a) * 0.06 + tx * 0.16 * sx, cy + h * 0.55, pz - math.sin(a) * 0.06 + tz * 0.16 * sx) for sx in (-1, 1)]
               + [(px, cy + h * 0.95, pz)])
        ball(g, RUBY if k % 2 == 0 else ERM, (px, cy + h, pz), 0.06, n=6)
    ball(g, RUBY, (cx, cy + h * 0.42, cz + rz + 0.02), 0.10, n=6)
    if glow:
        g.b(G, cx - r, cx + r, cy + h * 0.30, cy + h * 0.33, cz - 0.02, cz + 0.02)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):                                                                   # purple hose + gold garter
        octcol(g, PUR, LX, 0.0, 0.56, 1.10, 1.86)
        octcol(g, GOLD, LX, 0.0, 0.60, 1.70, 1.84)
        ball(g, RUBY, (LX, 1.77, 0.60), 0.07, n=6)
        for y in (1.24, 1.48):
            octcol(g, D, LX, 0.0, 0.58, y, y + 0.04)
        g.neon(R.at(1), 'S', LX + 0.58, -0.04, 0.04, 1.20, 1.66, t=0.03)

    def foot(g, R):                                                                   # pointed royal shoe with buckle
        g.b(D, LX - 0.56, LX + 0.56, 0.0, 0.12, -0.78, 0.84)
        rbox(g, PUR, LX - 0.52, LX + 0.52, 0.12, 0.76, -0.74, 0.44, c=0.12)
        g.hull(PUR, [(LX + sx * 0.48, 0.12, 0.40) for sx in (-1, 1)] + [(LX + sx * 0.40, 0.50, 0.40) for sx in (-1, 1)]
               + [(LX, 0.14, 1.36), (LX, 0.26, 1.30)])
        g.b(GOLD, LX - 0.24, LX + 0.24, 0.34, 0.58, 0.46, 0.54)                         # buckle
        g.b(D, LX - 0.14, LX + 0.14, 0.40, 0.52, 0.54, 0.56)
        g.b(ERM, LX - 0.54, LX + 0.54, 0.62, 0.78, -0.76, 0.46)                         # ermine cuff

    def knee(g, R):
        disc(g, GOLD, (LX, 2.00, 0.48), 0.24, 0.06, axis='z', n=8)
        ball(g, RUBY, (LX, 2.00, 0.54), 0.10, n=6)

    def thigh(g, R):
        for i in range(3):                                                            # puffed slashed breeches
            z = -0.36 + i * 0.36
            g.b(GOLD if i == 1 else PUR, LX + 0.58, LX + 0.66, 2.20, 2.66, z - 0.12, z + 0.12)
    leg(g, R, thigh=PUR, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=PUR, chest=PUR, belly=GOLD, skip=('pecs',))
    for sx in (-1, 1):
        g.b(PUR, *sorted((sx * 0.72, sx * 1.46)), 4.66, 5.66, 0.62, 0.72)
    # red sash from left shoulder to right hip (behind the chain)
    # gold chain of office: links over the shoulders down to a medallion on the belly
    for sx in (-1, 1):
        pts = [(sx * 0.90, 5.70, 0.74), (sx * 1.00, 5.10, 0.80), (sx * 0.86, 4.40, 0.80), (sx * 0.50, 3.96, 0.74)]
        g.chain(GOLD, pts, 0.07, 0.07, kinds=(GOLD, GOLD, RUBY))
    disc(g, GOLD, (0.0, 3.70, 0.60), 0.26, 0.08, axis='z', n=8)
    ball(g, RUBY, (0.0, 3.70, 0.66), 0.11, n=6)
    g.b(ERM, -0.94, 0.94, 5.70, 5.86, -0.66, 0.50)                                    # ermine collar
    ermine_spots(g, 'F', 0.50, -0.90, 0.90, 5.78, 6)
    g.neon(R.at(1), 'F', 0.72, 0.80, 1.40, 4.72, 4.75, t=0.03, sym=True)


def head(p, g, R):
    base.neck(g, R)
    rbox(g, PUR, -0.64, 0.64, 6.12, 7.16, -0.60, 0.58, c=0.14)
    g.b(D, -0.52, 0.52, 6.58, 6.84, 0.56, 0.64)
    for sx in (-1, 1):
        g.b('Eyes', *sorted((sx * 0.12, sx * 0.42)), 6.62, 6.80, 0.62, 0.68)
    g.b(GOLD, -0.06, 0.06, 6.24, 6.58, 0.58, 0.66)                                   # nose guard
    for sx in (-1, 1):                                                                # gold moustache-plate
        g.hull(GOLD, [(sx * 0.06, 6.44, 0.60), (sx * 0.06, 6.52, 0.60), (sx * 0.40, 6.34, 0.60), (sx * 0.40, 6.40, 0.60),
                      (sx * 0.06, 6.44, 0.66), (sx * 0.40, 6.36, 0.64)])
    crown(g, 0.0, 7.08, -0.01, 0.60, 0.90, n=8, rz=0.56, glow=R.at(1))
    g.neon(R.at(1), 'F', 0.58, -0.40, 0.40, 6.30, 6.33, t=0.02) if False else None


def arms(p, g, R):
    def fore(g, R):                                                                  # purple sleeve + gold cuffs + ruby
        octcol(g, PUR, 2.09, 0.0, 0.60, 2.84, 3.96)
        octcol(g, GOLD, 2.09, 0.0, 0.64, 2.86, 3.14)
        octcol(g, GOLD, 2.09, 0.0, 0.64, 3.72, 3.92)
        brilliant(g, RUBY, RUBY, (2.70, 3.43, 0.0), 0.18, axis='x')
        for z in (-0.40, 0.40):
            ball(g, ERM, (2.68, 3.43, z), 0.06, n=6)
        g.neon(R.at(1), 'F', 0.62, 1.70, 2.48, 3.40, 3.43, t=0.03)

    def upper(g, R):                                                                  # puffed sleeve
        g.b(GOLD, 2.34, 2.42, 4.36, 5.02, -0.10, 0.10)

    def fist(g, R):                                                                   # white royal gloves
        block_fist(g, R, shell=ERM, knuckle=GOLD, palm=ERM)
    arm(g, R, upper=PUR, fore=fore, fist=fist, upper_deco=upper)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=PUR, layers=1, skip=('front', 'side', 'crest', 'back'))
    rbox(g, ERM, 1.24, 2.92, 6.28, 6.80, -0.82, 0.82, c=0.18)                           # ermine mantle
    for (x, z) in ((1.50, -0.50), (1.90, 0.10), (2.30, -0.36), (2.62, 0.44), (1.60, 0.56), (2.20, 0.62), (2.70, -0.20)):
        g.b(D, x - 0.04, x + 0.04, 6.80, 6.83, z - 0.08, z + 0.06, flat=True)
    ermine_spots(g, 'F', 0.82, 1.36, 2.80, 6.54, 4)
    ermine_spots(g, 'S', 2.92, -0.70, 0.70, 6.54, 4)
    g.b(GOLD, 1.30, 2.96, 6.20, 6.30, -0.84, 0.84)
    for i in range(9):                                                                # gold epaulette fringe
        z = -0.72 + i * 0.18
        g.hull(GOLD, [(2.96, 6.22, z - 0.04), (2.96, 6.22, z + 0.04), (3.00, 6.22, z), (2.98, 5.84, z - 0.02), (2.98, 5.84, z + 0.02)])
    disc(g, GOLD, (2.06, 6.84, 0.0), 0.18, 0.06, axis='y', n=8)                          # button
    ball(g, RUBY, (2.06, 6.90, 0.0), 0.07, n=6)
    g.neon(R.at(1), 'F', 0.84, 1.40, 2.66, 5.68, 5.72, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=PUR)
    # royal cape: folds of purple, ermine hem, gold collar clasp with an orb
    for i in range(6):
        x = -0.95 + i * 0.38
        g.b(PUR, x, x + 0.38, 3.50 + (0.06 if i % 2 else 0.0), 5.66, -1.56 - (0.08 if i % 2 else 0.0), -1.40 - (0.08 if i % 2 else 0.0))
    g.b(ERM, -1.00, 1.30, 3.36, 3.62, -1.70, -1.40)
    ermine_spots(g, 'K', -1.70, -0.96, 1.26, 3.48, 8)
    g.b(GOLD, -1.04, 1.34, 5.60, 5.76, -1.66, -1.36)
    ball(g, GOLD, (0.18, 5.10, -1.70), 0.26, n=8)                                       # orb
    g.b(GOLD, 0.15, 0.21, 5.34, 5.58, -1.72, -1.66)
    g.b(GOLD, 0.06, 0.30, 5.44, 5.50, -1.72, -1.66)
    g.b(RUBY, -0.10, 0.46, 5.08, 5.14, -1.97, -1.93)
    g.neon(R.at(1), 'K', -1.56, -0.60, 0.60, 3.70, 3.73, t=0.03)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.74
    for (a, b, s) in (((1.10, 5.70), (2.50, 7.20), 1.0), ((1.10, 5.30), (2.86, 5.90), 0.85)):
        a3 = Vector((a[0], a[1], z)); b3 = Vector((b[0], b[1], z)); d = (b3 - a3).normalized()
        g.taper(GOLD, tuple(a3), tuple(b3), 0.12, 0.12, 0.10, 0.10)                       # sceptre rod
        for f in (0.30, 0.60):
            c = a3 + (b3 - a3) * f
            g.taper(GOLD, tuple(c - d * 0.06), tuple(c + d * 0.06), 0.20, 0.20, 0.20, 0.20)
        ball(g, RUBY, tuple(b3 + d * 0.10), 0.12, n=6)
        ang = math.atan2(d.y, d.x) - PI / 2
        tip = b3 + d * 0.16
        # fleur-de-lis head, rotated along the rod
        M = Matrix.Rotation(ang, 3, 'Z')
        sub = []
        class _G:
            def hull(self_, kind, pts, **kw): g.hull(kind, [tuple(Vector(tip) + M @ (Vector(p) - Vector((0, 0, 0)))) for p in pts])
            def b(self_, kind, x0, x1, y0, y1, z0, z1, **kw): g.hull(kind, [tuple(Vector(tip) + M @ Vector(p)) for p in bx(x0, x1, y0, y1, z0, z1)])
        fleur(_G(), (0.0, 0.0, 0.0), s=0.95 * s, gem=None)
    rbox(g, PUR, 0.90, 1.40, 5.40, 6.30, -1.86, -1.58, c=0.08)
    # small ermine pennant between the sceptres
    g.hull(ERM, [(1.30, 6.00, z), (2.20, 6.40, z), (2.40, 5.70, z), (1.30, 5.60, z)] + [(1.30, 6.00, z - 0.05), (2.40, 5.70, z - 0.05)])
    for (x, y) in ((1.70, 5.90), (2.10, 5.90)):
        g.b(D, x - 0.03, x + 0.03, y - 0.08, y + 0.04, z + 0.0, z + 0.03, flat=True)
    if R.at(1):
        g.b(G, 1.40, 2.20, 5.66, 5.69, z - 0.02, z + 0.03)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                                  # mini crown on a cushion
        rbox(g, RUBY, -0.40, 0.40, -0.40, -0.20, -0.40, 0.40, c=0.06)
        crown(g, 0.0, -0.20, 0.0, 0.28, 0.52, n=6)
        g.b('Glow', -0.08, 0.08, -0.04, 0.04, 0.30, 0.34)
    corebase.cube(g, R, body=PUR, heart=heart)
