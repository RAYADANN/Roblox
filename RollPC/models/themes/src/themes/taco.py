# TACO — Meltdown components (rank 23, tier 3), Meltdown core (Cube vault holding a tiny glowing taco)
# Read: loaded taco — toasted tortilla shell, frilly lettuce, tomato cubes, melted cheese, seasoned meat, hot chilies.
# Head = tortilla face with a giant taco shell crest stuffed with fillings (topper "taco"); pads = fanned nacho chips
# with cheese drips; legs = red chili-pepper shins on mini-taco boots; forearms = rolled taquitos in foil bands;
# chest = lettuce collar with salsa and dripping cheese; back = twin hot-sauce bottles; wings = fans of red chilies.
# Tier 3: glowing hot-sauce, flaming chili tips, molten cheese.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol, octcone, disc
from w5plib import squeeze_x, cyl, ringc, ball, horn, bezier

THEME = {
    'name': 'taco', 'core': 'cube',
    'colors': {'Body': (0.92, 0.66, 0.28), 'Body2': (0.44, 0.78, 0.22), 'Body3': (0.90, 0.20, 0.14),
               'Body4': (1.00, 0.88, 0.30), 'Dark': (0.24, 0.14, 0.09), 'Ring1': (1.00, 0.88, 0.30), 'Ring2': (0.44, 0.78, 0.22)},
}
TORT, LET, TOM, CHZ = 'Body', 'Body2', 'Body3', 'Body4'
MEAT = D


def shell(g, c, r, L, t=0.10, n=7, kind=TORT, spots=True):
    """U-shaped taco shell lying along Z, opening upward; c = centre of the U bottom arc"""
    x, y, z = c
    for i in range(n):
        a0 = math.pi + math.pi * i / n; a1 = math.pi + math.pi * (i + 1) / n
        pts = []
        for a in (a0, a1):
            for rr in (r - t, r):
                for zz in (z - L / 2, z + L / 2):
                    pts.append((x + rr * math.cos(a), y + r + rr * math.sin(a), zz))
        g.hull(kind, pts)
    if spots:
        for (a, dz) in ((1.25, -0.2), (1.6, 0.25), (1.9, -0.05)):
            aa = math.pi + a
            g.b(MEAT, x + r * math.cos(aa) - 0.04, x + r * math.cos(aa) + 0.04, y + r + r * math.sin(aa) - 0.04,
                y + r + r * math.sin(aa) + 0.04, z + dz * L - 0.04, z + dz * L + 0.04)


def taco(g, c, r, w, normal='z', t=0.08, n=8, R=None, fill=True):
    """folded taco: two half-moon tortilla plates (flat top, round bottom) +-w along `normal`, fold at the bottom,
    fillings between them along the top. c = centre of the flat top edge."""
    x, y, z = c
    def P(u, v, o):
        return (x + u, y + v, z + o) if normal == 'z' else (x + o, y + v, z + u)
    for sgn in (-1, 1):                                                           # the two half-moon sides
        g.hull(TORT, [P(r * math.cos(a), r * math.sin(a) * 0.92, sgn * w + d)
                      for a in [math.pi + math.pi * i / (2 * n) for i in range(2 * n + 1)] for d in (-t / 2, t / 2)])
    # fold (bottom) strip
    for i in range(n):
        a0 = math.pi + math.pi * i / n; a1 = math.pi + math.pi * (i + 1) / n
        g.hull(TORT, [P(r * math.cos(a), r * math.sin(a) * 0.92, o) for a in (a0, a1) for o in (-w, w)]
               + [P(r * 0.88 * math.cos(a), r * 0.88 * math.sin(a) * 0.92, o) for a in (a0, a1) for o in (-w * 0.6, w * 0.6)])
    for (u, v) in ((-0.45, -0.30), (0.30, -0.50), (0.05, -0.20)):              # toasted spots
        for sgn in (-1, 1):
            q = P(u * r, v * r, sgn * (w + t / 2))
            g.b(MEAT, q[0] - 0.04, q[0] + 0.04, q[1] - 0.04, q[1] + 0.04, q[2] - 0.04, q[2] + 0.04)
    if not fill:
        return
    # fillings poking out of the top: meat bed, lettuce frills, tomato cubes, cheese
    g.hull(MEAT, [P(u, v, o) for u in (-r * 0.92, r * 0.92) for v in (-0.20, 0.02) for o in (-w * 0.8, w * 0.8)])
    m = max(3, int(2 * r / 0.24))
    for i in range(m):
        u = -r * 0.86 + 2 * r * 0.86 * (i + 0.5) / m
        for sgn in (-1, 1):
            g.hull(LET, [P(u - 0.11, 0.0, sgn * w * 0.5), P(u + 0.11, 0.0, sgn * w * 0.5), P(u, 0.0, sgn * w * 0.9),
                         P(u + 0.02, 0.24, sgn * (w + 0.06)), P(u - 0.02, 0.24, sgn * (w + 0.06)), P(u, 0.18, sgn * w * 0.6)])
        k = (TOM, CHZ, LET)[i % 3]
        q = P(u, 0.10, 0.0)
        if k == TOM:
            g.b(TOM, q[0] - 0.09, q[0] + 0.09, q[1] - 0.06, q[1] + 0.12, q[2] - 0.09, q[2] + 0.09)
        elif k == CHZ:
            q0 = P(u - 0.12, 0.06, -w * 0.7); q1 = P(u + 0.12, 0.12, w * 0.7)
            g.b(CHZ, q0[0], q1[0], q0[1], q1[1], q0[2], q1[2])


def fillings(g, c, w, L, h=0.22, R=None):
    """meat bed + lettuce frills + tomato cubes + cheese shreds filling a shell opening (centre c = top centre)"""
    x, y, z = c
    g.b(MEAT, x - w * 0.42, x + w * 0.42, y - h, y + 0.02, z - L / 2 + 0.04, z + L / 2 - 0.04)
    k = 0
    for i in range(int(L / 0.24)):
        zz = z - L / 2 + 0.14 + i * 0.24
        for sx in (-1, 1):
            g.spike(LET, (x + sx * w * 0.30, y - 0.04, zz), (x + sx * w * 0.56, y + 0.22, zz + 0.04), 0.22, 0.10, up=(0, 0, 1))
        if i % 2 == 0:
            g.b(TOM, x - 0.09 + 0.08 * ((i // 2) % 2 * 2 - 1), x + 0.09 + 0.08 * ((i // 2) % 2 * 2 - 1), y, y + 0.16, zz - 0.08, zz + 0.08)
        else:
            g.ob(CHZ, (x, y + 0.10, zz), (w * 0.26, 0.03, 0.03), rot=(0, 0.5 * (1 if i % 4 == 1 else -1), 0))


def chili(g, a, b, r, kind=TOM, stem=LET, tip=None):
    """chili pepper from stem a to curved tip b"""
    a, b = Vector(a), Vector(b)
    m = a.lerp(b, 0.5) + Vector((0, -0.12, 0))
    pts = bezier(tuple(a), tuple(m), tuple(b), n=4)
    horn(g, kind, pts, r, r * 0.20, n=6)
    d = (a - b).normalized()
    horn(g, stem, [tuple(a + d * 0.0), tuple(a + d * 0.16), tuple(a + d * 0.24 + Vector((0, 0.10, 0)))], r * 0.45, r * 0.25, n=5)
    if tip:
        ball(g, tip, tuple(b), r * 0.40, n=6)


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def thigh(g, R):                                                              # tortilla-wrapped thigh with cheese drip
        g.b(TORT, LX - 0.60, LX + 0.60, 2.16, 2.70, -0.54, 0.54)
        g.b(CHZ, LX - 0.62, LX + 0.62, 2.56, 2.72, -0.56, 0.56)
        for (dx, L) in ((-0.36, 0.20), (-0.06, 0.32), (0.26, 0.16)):
            g.b(CHZ, LX + dx - 0.08, LX + dx + 0.08, 2.56 - L, 2.58, 0.54, 0.60)
            ball(g, CHZ, (LX + dx, 2.56 - L, 0.58), 0.08, n=6)
        g.neon(R.at(3), 'S', LX + 0.60, -0.40, 0.40, 2.36, 2.40, t=0.03)

    def shin(g, R):                                                               # big red chili pepper shin
        octcone(g, TOM, LX, 0.0, 0.40, 0.58, 1.10, 1.86)
        octcol(g, LET, LX, 0.0, 0.50, 1.80, 1.90)                                  # green calyx at the knee
        for k in range(5):
            a = 2 * math.pi * k / 5
            g.taper(LET, (LX + 0.40 * math.cos(a), 1.84, 0.40 * math.sin(a)), (LX + 0.60 * math.cos(a), 1.66, 0.60 * math.sin(a)),
                    0.22, 0.05, 0.04, 0.03, up=(0, 1, 0))
        g.b(CHZ, LX - 0.04, LX + 0.04, 1.20, 1.66, 0.46, 0.54)                     # highlight
        g.neon(R.at(2), 'S', LX + 0.48, -0.20, 0.20, 1.30, 1.34, t=0.03)

    def foot(g, R):                                                               # mini-taco boot (shell along z)
        g.b(D, LX - 0.58, LX + 0.58, 0.0, 0.08, -0.80, 1.10)
        taco(g, (LX, 0.84, 0.16), 0.86, 0.42, normal='x', t=0.10)
        g.neon(R.at(1), 'S', LX + 0.58, -0.50, 0.50, 0.40, 0.44, t=0.03)
    leg(g, R, thigh=TORT, shin=shin, foot=foot, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=TORT, chest=TORT, belly=MEAT, skip=('abs', 'pecs'))
    # meat belly with tomato & onion bits
    g.b(MEAT, -0.78, 0.78, 3.30, 3.96, 0.42, 0.54)
    for (x, y, k) in ((-0.50, 3.50, TOM), (-0.16, 3.74, CHZ), (0.20, 3.44, TOM), (0.52, 3.70, LET), (0.0, 3.56, CHZ)):
        g.b(k, x - 0.09, x + 0.09, y - 0.08, y + 0.08, 0.54, 0.62)
    # toasted tortilla pecs
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.74, sx * 1.44))
        g.b(TORT, x0, x1, 4.64, 5.60, 0.70, 0.82)
        for (dx, dy) in ((0.20, 0.30), (0.46, 0.70), (0.30, 0.82), (0.56, 0.20)):
            x = sx * (0.74 + dx)
            g.b(MEAT, x - 0.04, x + 0.04, 4.64 + dy - 0.04, 4.64 + dy + 0.04, 0.82, 0.84, flat=True)
    # lettuce frill collar + melted cheese drips
    for k in range(9):
        x = -1.20 + k * 0.30
        g.spike(LET, (x, 5.66, 0.72), (x * 1.06, 5.44, 0.92), 0.36, 0.12, up=(0, 0, 1))
    g.b(CHZ, -1.30, 1.30, 5.62, 5.76, 0.66, 0.86)
    for (x, L) in ((-1.0, 0.40), (-0.50, 0.26), (0.0, 0.12), (0.50, 0.30), (1.0, 0.46)):
        g.b(CHZ, x - 0.08, x + 0.08, 5.62 - L, 5.66, 0.82, 0.88)
        ball(g, G if R.at(3) else CHZ, (x, 5.62 - L, 0.86), 0.09, n=6)
    # salsa cubes on the shoulders of the chest
    for sx in (-1, 1):
        for (dx, dz) in ((0.0, 0.0), (0.18, 0.14), (-0.12, 0.20)):
            g.b(TOM, sx * 1.10 + dx - 0.08, sx * 1.10 + dx + 0.08, 5.76, 5.90, 0.30 + dz - 0.08, 0.30 + dz + 0.08)


def head(p, g, R):
    base.neck(g, R)
    g.b(TORT, -0.62, 0.62, 6.12, 7.00, -0.56, 0.52)                                # tortilla face
    for (x, y) in ((-0.44, 6.24), (0.40, 6.30), (0.50, 6.86), (-0.50, 6.92)):
        g.b(MEAT, x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.52, 0.54, flat=True)
    # eyes + big grin with a lettuce tongue
    for sx in (-1, 1):
        g.b(D, sx * 0.26 - 0.17, sx * 0.26 + 0.17, 6.58, 6.84, 0.52, 0.56)
        g.b('Eyes', sx * 0.26 - 0.12, sx * 0.26 + 0.12, 6.62, 6.80, 0.56, 0.58)
        g.b(D, sx * 0.26 - 0.20, sx * 0.26 + 0.12, 6.88, 6.92, 0.52, 0.56)          # brows
    g.b(D, -0.30, 0.30, 6.28, 6.44, 0.52, 0.56)
    g.b(LET, -0.14, 0.14, 6.28, 6.36, 0.56, 0.58)
    # giant folded taco crest (half-moon reads from the front)
    taco(g, (0.0, 7.72, -0.04), 0.74, 0.30, normal='z', t=0.10)
    if R.at(3):                                                                   # glowing hot-sauce drizzle
        g.st(G, (-0.56, 7.78, 0.20), (0.56, 7.84, -0.20), 0.05, 0.03, up=(0, 1, 0))


def arms(p, g, R):
    def fore(g, R):                                                               # rolled taquito with foil bands
        octcol(g, TORT, 2.09, 0.0, 0.58, 2.86, 3.96)
        for y in (2.92, 3.84):
            octcol(g, A, 2.09, 0.0, 0.62, y - 0.06, y + 0.06)
        g.st(TORT, (2.66, 3.86, 0.20), (2.66, 2.96, -0.30), 0.12, 0.04, up=(1, 0, 0))   # wrap seam
        for y in (3.10, 3.40, 3.68):
            g.b(MEAT, 2.62, 2.66, y - 0.04, y + 0.04, 0.30, 0.38)
        for (y, z) in ((3.20, 0.58), (3.56, 0.58)):                               # fillings peeking out of the front
            g.spike(LET, (2.09, y, 0.50), (2.09, y + 0.10, 0.76), 0.26, 0.10, up=(1, 0, 0))
        g.b(TOM, 1.96, 2.22, 3.32, 3.46, 0.56, 0.66)
        g.neon(R.at(2), 'S', 2.66, -0.06, 0.06, 3.00, 3.80, t=0.03)

    def fist(g, R):
        block_fist(g, R, shell=TORT, knuckle=TOM)
    arm(g, R, upper=TORT, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=TORT, layers=1, skip=('front', 'side', 'crest'))
    g.b(MEAT, 1.30, 2.76, 6.40, 6.48, -0.64, 0.64)
    # fanned nacho chips (triangles) standing up on the pad
    for k, (a, h, kind) in enumerate(((-0.55, 0.86, TORT), (-0.18, 1.02, CHZ), (0.20, 1.06, TORT), (0.58, 0.88, CHZ))):
        cz = -0.48 + k * 0.32
        ax = 2.04 + 0.14 * math.sin(a * 3)
        tipx = ax + 0.50 * math.sin(a); tipy = 6.48 + h
        g.hull(TORT, [(ax - 0.50, 6.44, cz - 0.04), (ax + 0.50, 6.44, cz - 0.04), (tipx, tipy, cz - 0.04 - 0.10),
                      (ax - 0.50, 6.44, cz + 0.04), (ax + 0.50, 6.44, cz + 0.04), (tipx, tipy, cz + 0.04 - 0.10)])
        g.b(MEAT, tipx - 0.03, tipx + 0.03, tipy - 0.34, tipy - 0.28, cz + 0.02, cz + 0.06, flat=True)
    # cheese sauce pooled + dripping off the side
    g.b(CHZ, 1.40, 2.74, 6.44, 6.56, -0.66, 0.66)
    for (z, L) in ((-0.40, 0.40), (0.06, 0.22), (0.46, 0.34)):
        g.b(CHZ, 2.84, 2.92, 6.40 - L, 6.52, z - 0.09, z + 0.09)
        ball(g, G if R.at(3) else CHZ, (2.90, 6.40 - L, z), 0.09, n=6)
    # jalapeno slices
    for (x, z) in ((1.60, 0.52), (2.50, -0.50)):
        disc(g, LET, (x, 6.58, z), 0.12, 0.04, axis='y', n=8)
    g.neon(R.at(1), 'F', 0.76, 1.40, 2.70, 5.90, 5.94, t=0.03)


def reactor(p, g, R):
    base.reactor(g, R, shell=TORT)
    # twin hot-sauce bottles with green caps and labels
    for sx in (-1, 1):
        x = sx * 0.46
        cyl(g, TOM, (x, 4.30, -1.70), 0.34, 1.10, axis='y', n=8)
        cyl(g, TOM, (x, 5.02, -1.70), 0.14, 0.36, axis='y', n=8, r2=0.10)
        cyl(g, LET, (x, 5.30, -1.70), 0.13, 0.20, axis='y', n=8)
        g.b(CHZ, x - 0.30, x + 0.30, 4.10, 4.50, -2.06, -2.02)
        ball(g, TOM, (x, 4.30, -2.08), (0.10, 0.12, 0.03), n=6)                    # tiny chili logo
        if R.at(3):
            g.b(G, x - 0.24, x + 0.24, 3.80, 3.90, -2.06, -2.02)
    # tortilla chip bag strap
    g.b(MEAT, -0.90, 0.90, 4.70, 4.80, -2.04, -1.36)
    g.neon(R.at(2), 'K', -1.46, -0.80, 0.80, 3.70, 3.73, t=0.02)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.70
    g.b(TORT, 0.86, 1.24, 5.30, 6.20, -1.86, -1.56)
    g.b(LET, 0.94, 1.30, 5.70, 6.00, -1.90, -1.52)
    # fan of chili peppers bursting outwards, flaming tips at tier 3
    for k, (tx, ty, r) in enumerate(((2.40, 7.80, 0.22), (3.30, 7.20, 0.24), (3.50, 6.10, 0.22), (2.90, 5.00, 0.20))):
        chili(g, (1.20, 5.86, z - 0.06 * (k % 2)), (tx, ty, z - 0.06 * (k % 2)), r, kind=TOM if k != 2 else CHZ,
              tip=G if R.at(3) else None)
    squeeze_x(p, 1.2, 3.40)                                                       # wing width budget (<= 4.3 raw)


def core(p, g, R):
    import corebase
    def heart(g, R):                                                              # tiny taco with glowing salsa
        shell(g, (0.0, -0.44, 0.0), 0.40, 0.66, t=0.08, n=6, spots=False)
        g.b(MEAT, -0.28, 0.28, -0.20, -0.04, -0.28, 0.28)
        for sx in (-1, 1):
            g.spike(LET, (sx * 0.18, -0.08, 0.0), (sx * 0.38, 0.12, 0.04), 0.22, 0.08, up=(0, 0, 1))
        g.b('Glow', -0.10, 0.10, -0.06, 0.08, -0.10, 0.10)
        g.b(CHZ, -0.24, 0.24, -0.04, 0.0, -0.04, 0.04)
    corebase.cube(g, R, body=TORT, heart=heart)
    g.ring('Ring1', 1.12, 0.08, 0.08, n=8)
