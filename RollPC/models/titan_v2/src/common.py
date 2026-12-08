# REACTOR TITAN v2 - shared kit (palette, helpers, titan parts, ambiance, FX/light markers).
# All coordinates in GAME studs: origin = ground centre of the old Mainframe pivot, +Y up, +Z = face (toward spawn, ~32 studs out).
# Brick + studs style via lib6 (convex-hull bricks, stud UVs 1 tile per stud). Objects are grouped per kind -> one MeshPart each.
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
from mathutils import Vector, Matrix, Euler
import lib6
from lib6 import SC
from lib2 import ob as obpts, cyl, cyl_between
from tlib import make, rotX, rotY, rotZ

PI = math.pi
# ---- titan kinds
B, B2, B3, D, GL, EY, AC = 'Body', 'Body2', 'Body3', 'Dark', 'Glow', 'Eyes', 'Accent'
# ---- ambiance kinds (separate model "Amb")
RK, RD, RM, RG, SH = 'Rock', 'AmbDark', 'AmbMetal', 'AmbGlow', 'Shard'

# sRGB colours (Studio Color3). Black-gunmetal body, deep violet armour, purple/magenta neon.
COLORS = {
    B: (0.17, 0.165, 0.20),   # gunmetal black
    B2: (0.20, 0.11, 0.32),   # deep violet armour plates
    B3: (0.33, 0.32, 0.38),   # steel mechanics (pistons, joints)
    D: (0.06, 0.055, 0.08),   # near-black
    AC: (0.45, 0.16, 0.75),   # violet metal trim (non-neon)
    GL: (0.62, 0.20, 1.00),   # purple neon (Neon)
    EY: (1.00, 0.18, 0.80),   # magenta neon eyes (Neon)
    RK: (0.14, 0.13, 0.16),   # cracked basalt ground
    RD: (0.05, 0.045, 0.06),
    RM: (0.25, 0.24, 0.29),
    RG: (0.62, 0.20, 1.00),
    SH: (0.86, 0.32, 1.00),   # floating energy shards (Neon)
    'Glow': (0.62, 0.20, 1.00),
    'Ring1': (0.45, 0.16, 0.75), 'Ring2': (0.06, 0.055, 0.08), 'Heart': (0.80, 0.35, 1.0),
}
NEON = (GL, EY, RG, SH, 'Heart')

FX = []       # (type, (x,y,z) studs, note) -> particle emitters for the VFX agent
LIGHTS = []   # ((x,y,z), (r,g,b), range_studs, brightness) -> PointLights


def fx(kind, p, note=''):
    FX.append({'type': kind, 'pos': [round(c, 2) for c in p], 'note': note})


def light(p, col=(0.62, 0.2, 1.0), rng=40, br=4):
    LIGHTS.append({'pos': [round(c, 2) for c in p], 'color': col, 'range': rng, 'brightness': br})


# ======================================================================= transforms
def place(dst, src, M=None, t=(0, 0, 0), s=1.0):
    """copy src pieces into dst: p' = M @ (p*s) + t   (studs)"""
    M = M or Matrix.Identity(3)
    t = Vector(t)
    for sd, k, pc in src.pieces:
        q = dict(pc)
        q['pts'] = [tuple(((M @ (Vector(p) / SC * s)) + t) * SC) for p in pc['pts']]
        dst.pieces.append((sd, k, q))


def rot(rx=0, ry=0, rz=0):
    return Euler((rx, ry, rz), 'XYZ').to_matrix()


def aim(d, up_hint=(0, 0, 1)):
    """matrix that maps local -Y onto direction d, keeping local +Z close to up_hint"""
    d = Vector(d).normalized()
    y = -d
    z = Vector(up_hint); z = (z - y * z.dot(y))
    if z.length < 1e-4: z = Vector((1, 0, 0)) - y * y.x
    z.normalize(); x = y.cross(z)
    return Matrix((x, y, z)).transposed()


# ======================================================================= primitive helpers
def octp(g, kind, y0, y1, r0, r1, cx=0.0, cz=0.0, n=8, rot_=PI / 8):
    g.hull(kind, [(cx + r * math.cos(rot_ + 2 * PI * k / n), y, cz + r * math.sin(rot_ + 2 * PI * k / n))
                  for (y, r) in ((y0, r0), (y1, r1)) for k in range(n)])


def disc_z(g, kind, cx, cy, r, z0, z1, n=8, rot_=PI / 8):
    g.hull(kind, [(cx + r * math.cos(rot_ + 2 * PI * k / n), cy + r * math.sin(rot_ + 2 * PI * k / n), z)
                  for z in (z0, z1) for k in range(n)])


def rod(g, kind, a, b, r, seg=6, r2=None):
    g.hull(kind, cyl_between(Vector(a), Vector(b), r, seg=seg, r2=r2))


def pipe(g, pts, r, kind=D, collar=AC, glow=None, seg=6, every=1):
    for a, b in zip(pts[:-1], pts[1:]):
        rod(g, kind, a, b, r, seg)
    for i, c in enumerate(pts[1:-1]):
        k = (glow if (glow and i % 2 == 1) else collar)
        if i % every == 0:
            g.b(k, c[0] - r * 1.3, c[0] + r * 1.3, c[1] - r * 1.3, c[1] + r * 1.3, c[2] - r * 1.3, c[2] + r * 1.3)


def chain(g, a, b, link=3.2, w=1.5, kind=D, sag=0.0):
    a, b = Vector(a), Vector(b)
    L = (b - a).length; n = max(2, int(L / (link * 0.8)))
    d = (b - a).normalized()
    side0 = d.cross(Vector((0, 1, 0)))
    if side0.length < 1e-3: side0 = d.cross(Vector((1, 0, 0)))
    side0.normalize(); side1 = d.cross(side0).normalized()
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        p0 = a.lerp(b, t0); p1 = a.lerp(b, t1)
        sg = sag * 4 * ((t0 + t1) / 2) * (1 - (t0 + t1) / 2)
        p0 = p0 - Vector((0, sg, 0)); p1 = p1 - Vector((0, sg, 0))
        sd = side0 if i % 2 == 0 else side1
        nr = side1 if i % 2 == 0 else side0
        ext = d * (link * 0.12)
        for sx in (-1, 1):  # two side bars of an open link
            c0 = p0 - ext + sd * (sx * w * 0.42); c1 = p1 + ext + sd * (sx * w * 0.42)
            g.hull(kind, [tuple(c + sd * (u * w * 0.16) + nr * (v * w * 0.16)) for c in (c0, c1) for u in (-1, 1) for v in (-1, 1)])


def spike(g, kind, a, b, w):
    g.taper(kind, a, b, w, w, w * 0.12, w * 0.12)


# ======================================================================= plinth + portal (tower entrance)
def plinth(g0, top=13.0, r=23.0, portal_w=10.0, portal_h=11.0, cz=0.0):
    """octagonal armoured fortress base centred at (0, cz); glowing portal on the front (+Z) face. returns front z"""
    tmp, g = make('tmp')
    zf = _plinth(g, top, r, portal_w, portal_h, cz)
    place(g0.p, tmp, None, (0, 0, cz))
    return zf + cz


def _plinth(g, top, r, portal_w, portal_h, cz):
    octp(g, D, 0.0, 1.4, r + 3.0, r + 2.6)
    octp(g, B, 1.4, 3.0, r + 1.8, r + 1.4)
    octp(g, B, 3.0, top - 1.6, r, r - 1.6)
    octp(g, B2, top - 1.6, top, r - 1.2, r - 1.6)
    octp(g, D, top - 2.4, top - 1.6, r - 0.6, r - 0.6)
    zf = (r - 1.0) * math.cos(PI / 8)
    # glow seam ring under the crown (front 5 faces)
    for k in range(8):
        a0 = PI / 8 + 2 * PI * k / 8 + PI / 8
        c = Vector((math.cos(a0), 0, math.sin(a0)))
        if c.z < -0.5: continue
        p = c * ((r - 0.5) * math.cos(PI / 8))
        tng = Vector((-c.z, 0, c.x))
        a = p + tng * 6.0 + Vector((0, top - 3.0, 0)); b = p - tng * 6.0 + Vector((0, top - 3.0, 0))
        g.st(GL, tuple(a), tuple(b), 0.5, 0.5, up=(0, 1, 0))
    # buttresses on the diagonals
    for k in range(4):
        a = PI / 4 + PI / 2 * k
        c = Vector((math.cos(a), 0, math.sin(a)))
        p0 = c * (r - 2.0); p1 = c * (r + 3.2)
        g.hull(B2, [(p.x + tx, y, p.z + tz) for (p, y) in ((p0, top + 1.0), (p0, 0.0), (p1, 0.0), (p1, 4.0))
                    for (tx, tz) in ((c.z * 2.0, -c.x * 2.0), (-c.z * 2.0, c.x * 2.0))])
        g.hull(GL, [(p.x + tx, y, p.z + tz) for (p, y) in ((c * (r + 1.2), 3.0), (c * (r + 1.2), 8.0), (c * (r + 1.5), 3.0), (c * (r + 1.5), 7.0))
                    for (tx, tz) in ((c.z * 0.35, -c.x * 0.35), (-c.z * 0.35, c.x * 0.35))])
    # portal: heavy frame, chevron lintel, recessed glow plane, floor light strip
    w, h = portal_w / 2, portal_h
    g.b(D, -w - 2.6, -w, 0, h + 1.0, zf - 0.5, zf + 2.2)
    g.b(D, w, w + 2.6, 0, h + 1.0, zf - 0.5, zf + 2.2)
    g.hull(B2, [(x, y, z) for (x, y) in ((-w - 3.4, h + 0.6), (w + 3.4, h + 0.6), (-w - 1.0, h + 4.0), (w + 1.0, h + 4.0))
                for z in (zf - 0.5, zf + 2.6)])
    g.hull(AC, [(x, y, z) for (x, y) in ((-1.4, h + 1.2), (1.4, h + 1.2), (0, h + 3.4)) for z in (zf + 2.6, zf + 3.0)])
    for sx in (-1, 1):
        g.b(GL, sx * (w + 0.1) - 0.3, sx * (w + 0.1) + 0.3, 0.4, h - 0.2, zf + 2.2, zf + 2.4)
        g.b(B3, sx * (w + 1.3) - 0.9, sx * (w + 1.3) + 0.9, 0.0, 2.0, zf + 2.0, zf + 3.0)
    g.b(GL, -w, w, 0.0, h, zf - 0.3, zf + 0.1)                          # portal surface (Neon, add Beam/particles)
    for y in (h * 0.3, h * 0.55, h * 0.8):
        g.b(D, -w, w, y - 0.15, y + 0.15, zf + 0.1, zf + 0.35, flat=True)
    g.b(GL, -w + 0.6, w - 0.6, 0.0, 0.12, zf + 2.4, zf + 7.0)           # floor runway light
    fx('portal_swirl', (0, h / 2, zf + 0.4 + cz), 'vertical swirl particles + light beams on the portal plane')
    light((0, h * 0.5, zf + 5 + cz), (0.7, 0.25, 1.0), 26, 3)
    return zf


# ======================================================================= titan parts (local builders)
def head(menace=1.0):
    """neck base at origin, face +Z. ~12 wide, ~13 tall. horned crest, V eyes, grille jaw"""
    p, g = make('Titan')
    g.hull(B, [(x, y, z) for (y, xs, z0, z1) in ((0.0, 5.2, -5.0, 4.6), (5.5, 6.4, -5.8, 6.0), (11.0, 5.0, -5.0, 3.2))
               for x in (-xs, xs) for z in (z0, z1)])
    # brow ridge (heavy, angry) + V eyes
    for sx in (-1, 1):
        g.hull(B2, [(sx * x, y, z) for (x, y, z) in ((0.2, 7.0, 7.0), (0.2, 8.6, 6.0), (6.8, 8.6, 5.0), (6.8, 10.0, 4.0),
                                                     (6.6, 7.6, 6.2), (0.2, 6.0, 7.4), (0.2, 10.4, 3.2), (6.4, 10.6, 2.0))])
        g.hull(EY, [(sx * x, y, z) for (x, y, z) in ((0.9, 5.4, 6.4), (0.9, 6.3, 6.4), (5.6, 6.6, 5.9), (5.6, 7.4, 5.9),
                                                     (0.9, 5.4, 6.9), (0.9, 6.3, 6.9), (5.6, 6.6, 6.4), (5.6, 7.4, 6.4))])
        # cheek armour + jaw hinge piston
        g.hull(B2, [(sx * x, y, z) for (x, y, z) in ((5.6, 1.0, 5.8), (6.8, 1.0, 2.0), (6.8, 5.6, 4.8), (5.6, 5.0, 6.4),
                                                     (6.3, 0.6, 5.0), (7.2, 4.6, 1.0))])
        g.hull(B3, cyl((sx * 6.9, 3.2, -1.0), 'x', 1.6, 1.4, seg=6))
        g.hull(GL, cyl((sx * 7.7, 3.2, -1.0), 'x', 0.8, 0.3, seg=6))
        # swept horns
        spike(g, D, (sx * 5.0, 9.6, 1.0), (sx * 9.0 * menace, 16.5, -6.0), 2.4)
        spike(g, AC, (sx * 4.4, 10.4, -1.0), (sx * 6.4, 14.0, -8.5), 1.4)
    # jaw: dark mask with grille glowing behind
    g.hull(D, [(x, y, z) for (x, y, z) in ((-4.6, 0.0, 4.4), (4.6, 0.0, 4.4), (-3.4, -0.8, 6.8), (3.4, -0.8, 6.8),
                                          (-5.2, 5.0, 5.6), (5.2, 5.0, 5.6), (-4.2, 4.8, 7.2), (4.2, 4.8, 7.2))])
    g.b(GL, -3.0, 3.0, 0.4, 3.8, 6.4, 7.0)
    for i in range(5):
        x = -2.7 + i * 1.35
        g.b(D, x - 0.3, x + 0.3, 0.2, 4.0, 6.9, 7.6, flat=True)
    # crest blade
    g.hull(B2, [(x, y, z) for x in (-0.9, 0.9) for (y, z) in ((10.6, 3.0), (11.0, -5.0), (15.6, -7.0), (13.2, 1.0))])
    g.b(GL, -0.3, 0.3, 11.2, 13.4, 1.0, 1.9)
    g.b(GL, -4.0, 4.0, 10.9, 11.3, -2.0, 1.8, flat=False)   # forehead seam
    return p


def torso(core_c, lean=0.0):
    """waist at origin. returns part. core_c = socket centre local (0, 17, 11)"""
    p, g = make('Titan')
    # abdomen
    g.hull(D, obpts(0.0, 12.5, (-10, 10, -8, 8), (-12, 12, -8.5, 8.5), c=2))
    for i, (y0, y1, w) in enumerate(((0.4, 3.8, 10.6), (4.2, 7.8, 11.4), (8.2, 11.8, 12.4))):
        g.hull(B, obpts(y0, y1, (-w, w, -8.4, 8.8 + i * 0.4), (-w - 0.5, w + 0.5, -8.8, 9.2 + i * 0.4), c=1.6))
        g.b(B2, -3.0, 3.0, y0 + 0.3, y1 - 0.3, 8.6 + i * 0.4, 9.9 + i * 0.4)
        g.b(GL, -w + 1.0, w - 1.0, y1 + 0.02, y1 + 0.38, -8.0, 9.0 + i * 0.4)     # glowing seams between bands
    # chest: heavy V taper
    g.hull(B, obpts(11.5, 29.0, (-15.0, 15.0, -10, 10), (-21, 21, -10.5, 11.0), c=2.8))
    cx, cy, cz = core_c
    disc_z(g, D, cx, cy, 8.4, cz - 1.6, cz - 0.4, n=12, rot_=0)
    g.ring_xy(D, cx, cy, 7.2, 9.0, cz - 1.0, cz + 1.6, n=12, rot=0)
    g.ring_xy(AC, cx, cy, 9.0, 10.4, cz - 1.0, cz + 1.0, n=12, rot=0)
    for k in range(8):  # clamps
        a = PI / 2 + 2 * PI * k / 8
        px, py = cx + 9.7 * math.cos(a), cy + 9.7 * math.sin(a)
        g.ob(D, (px, py, cz + 1.4), (0.9, 1.4, 0.7), rot=(0, 0, a))
        g.ob(GL, (px, py, cz + 2.15), (0.3, 0.7, 0.1), rot=(0, 0, a))
    for sx in (-1, 1):
        # pec armour: angled violet slabs over the core, glow seam under
        x0, x1 = sorted((sx * 4.0, sx * 20.0))
        g.ob(B2, ((x0 + x1) / 2, 26.0, 11.2), ((x1 - x0) / 2, 2.8, 1.2), rot=(-0.22, 0, sx * -0.12))
        g.ob(GL, ((x0 + x1) / 2, 23.0, 11.3), ((x1 - x0) / 2 - 1.0, 0.25, 0.6), rot=(-0.22, 0, sx * -0.12))
        # rib plates
        x0, x1 = sorted((sx * 11.0, sx * 16.0))
        for j, y in enumerate((12.4, 15.4, 18.4)):
            g.b(B, x0, x1, y, y + 2.4, 9.4, 10.8 + j * 0.15)
            g.b(GL, x0 + 0.5, x1 - 0.5, y - 0.35, y + 0.05, 9.4, 10.6)
        xa, xb = sorted((sx * 17.0, sx * 21.6))
        g.b(D, xa, xb, 14.0, 24.0, -7.0, 7.0)
    g.vent('S', 21.3, -5.6, 5.6, 14.8, 23.2, 5, fk=D, sk=B3, back=GL, d=0.6, fw=0.6, sym=True)
    # hunched armoured collar / gorget rising behind the head
    g.hull(D, obpts(28.6, 31.5, (-12, 12, -10, 7), (-9, 9, -8, 5), c=1.5))
    for sx in (-1, 1):
        g.hull(B2, [(sx * x, y, z) for (x, y, z) in ((6.0, 28.0, -10.5), (14.0, 28.0, -9.0), (6.0, 28.0, -3.0), (13.0, 28.0, -2.0),
                                                     (7.0, 39.0, -11.0), (10.5, 37.0, -9.6), (7.6, 37.0, -6.0))])
        g.b(GL, sx * 7.6 - 0.3, sx * 7.6 + 0.3, 30.0, 35.5, -6.8, -6.2)
    # back reactor pack + exhaust stacks
    g.hull(B3, obpts(10.0, 29.0, (-12, 12, -16.5, -9.8), (-11, 11, -15.5, -9.8), c=1.6))
    for y in range(12, 28, 3):
        g.b(D, -10.6, 10.6, y, y + 1.0, -17.4, -15.8)
    for sx in (-1, 1):
        c = sx * 6.8
        octp(g, D, 26.0, 29.0, 3.2, 3.0, c, -14.0)
        octp(g, B, 29.0, 37.0, 2.8, 2.4, c, -14.0)
        octp(g, D, 37.0, 38.2, 3.0, 3.0, c, -14.0)
        octp(g, GL, 38.2, 38.5, 2.0, 2.0, c, -14.0)
    return p


def stacks_fx(M, t, s=1.0):
    for sx in (-1, 1):
        q = M @ (Vector((sx * 6.8, 38.6, -14.0)) * s) + Vector(t)
        fx('exhaust_smoke', tuple(q), 'dark purple smoke + embers rising from back stacks')


def pauldron(g, sx, S, big=1.0):
    """layered menacing shoulder armour around joint S (world)"""
    Sx, Sy, Sz = S
    i, o = Sx - sx * 3.0, Sx + sx * 13.5 * big
    g.vsphere(D, S, 5.2, n=3)
    g.hull(B, [(i, Sy + 9.0, z) for z in (-10, 10)] + [(o, Sy + 1.0, z) for z in (-11, 11)] +
           [(i, Sy - 1.0, z) for z in (-10, 10)] + [(o + sx * 1.0, Sy - 4.0, z) for z in (-11.5, 11.5)])
    g.hull(B2, [(Sx + sx * 4.0, Sy - 1.5, z) for z in (-11.6, 11.6)] + [(o + sx * 2.6, Sy - 4.5, z) for z in (-12.2, 12.2)] +
           [(Sx + sx * 5.0, Sy - 9.0, z) for z in (-11.0, 11.0)] + [(o + sx * 3.4, Sy - 11.0, z) for z in (-11.6, 11.6)])
    g.hull(B, [(Sx + sx * 6.5, Sy - 9.0, z) for z in (-10.4, 10.4)] + [(o + sx * 3.6, Sy - 11.2, z) for z in (-11.0, 11.0)] +
           [(Sx + sx * 7.0, Sy - 14.5, z) for z in (-9.6, 9.6)] + [(o + sx * 4.2, Sy - 16.0, z) for z in (-10.2, 10.2)])
    # glow seams between layers (front)
    g.st(GL, (Sx + sx * 4.4, Sy - 1.9, 11.7), (o + sx * 2.4, Sy - 4.9, 12.3), 0.5, 0.4, up=(0, 0, 1))
    g.st(GL, (Sx + sx * 6.8, Sy - 9.6, 11.1), (o + sx * 3.3, Sy - 11.6, 11.7), 0.5, 0.4, up=(0, 0, 1))
    # back-swept blades on top
    for k, (dx, h) in enumerate(((3.0, 13.0), (7.0, 11.0), (11.0, 8.5))):
        x = Sx + sx * dx * big
        y0 = Sy + 8.0 - (dx / 13.5) * 5.0
        g.hull(B2 if k != 1 else D, [(x - 0.9, y0, 5.0), (x + 0.9, y0, 5.0), (x - 0.9, y0, -6.0), (x + 0.9, y0, -6.0),
                                     (x - 0.3, y0 + h, -10.0), (x + 0.3, y0 + h, -10.0)])


def arm(g, sx, S, E, W, up=(0, 0, 1)):
    g.taper(B, S, E, 8.6, 8.6, 7.6, 7.6, up=up)
    g.taper(D, Vector(S).lerp(Vector(E), 0.15) + Vector((sx * 0.0, 0, 0)), Vector(S).lerp(Vector(E), 0.9), 9.6, 4.0, 9.0, 4.0, up=up)
    g.vsphere(D, E, 4.6, n=3)
    d = (Vector(W) - Vector(E)).normalized()
    out = Vector((sx, 0, 0))
    # elbow spike (points back/out)
    spike(g, B2, tuple(Vector(E) - d * 1.0), tuple(Vector(E) - d * 7.5 + out * 2.0), 3.0)
    # forearm gauntlet
    g.taper(B, tuple(Vector(E) + d * 1.0), W, 9.0, 9.0, 10.6, 10.0, up=up)
    g.taper(B2, tuple(Vector(E) + d * 2.0 + out * 4.4), tuple(Vector(W) - d * 1.0 + out * 5.0), 1.6, 8.0, 1.6, 8.6, up=up)
    g.taper(GL, tuple(Vector(E) + d * 3.0 + out * 5.3), tuple(Vector(W) - d * 2.0 + out * 5.9), 0.5, 1.1, 0.5, 1.1, up=up)
    g.piston(tuple(Vector(S) + Vector((0, -2.0, -4.4))), tuple(Vector(E) + Vector((0, 1.0, -4.0))), 2.0, sk=D, rk=B3, ck=AC)


def fist(sx, kind_cuff=AC, open_=False):
    """local: wrist at origin, hand along -Y, knuckles toward +Z"""
    p, g = make('Titan')
    g.b(D, -5.6, 5.6, -1.6, 1.2, -5.2, 5.2)
    g.b(kind_cuff, -5.9, 5.9, -0.6, 0.6, -5.5, 5.5)
    g.b(B, -4.8, 4.8, -8.0, -1.2, -4.2, 3.6)
    g.b(B2, -4.4, 4.4, -7.4, -1.8, -4.9, -4.0)
    if not open_:
        for i in range(4):
            x0 = -4.7 + i * 2.4
            g.b(B3, x0, x0 + 2.2, -11.0, -6.8, -1.0, 4.6)
            g.b(B2, x0 + 0.1, x0 + 2.1, -8.6, -6.4, 3.4, 5.2)
            g.b(GL, x0 + 0.7, x0 + 1.5, -8.0, -7.0, 5.2, 5.45)
        g.b(B3, sx * 4.6 - 1.3, sx * 4.6 + 1.3, -7.0, -2.6, 2.0, 5.4)
    else:
        for i in range(4):  # spread claws
            x = -3.6 + i * 2.4
            a = (x * 0.06)
            g.taper(B3, (x, -7.5, 1.0), (x * 1.35, -13.5, 3.2), 1.9, 1.9, 1.5, 1.5)
            spike(g, D, (x * 1.35, -13.3, 3.2), (x * 1.5, -16.5, 5.0), 1.5)
            g.b(GL, x - 0.5, x + 0.5, -7.6, -6.6, 3.0, 3.8)
        g.taper(B3, (sx * 4.4, -3.0, 2.5), (sx * 7.6, -7.4, 5.0), 1.8, 1.8, 1.5, 1.5)
        g.b(GL, -2.6, 2.6, -6.4, -3.0, 3.6, 3.9)   # palm emitter
    return p


def leg(g, sx, Hp, K, A, foot_M=None, armour=True, k=1.0):
    dt = (Vector(K) - Vector(Hp)).normalized()
    ur = Vector((0, 0.7, 1)).normalized()
    nt = (ur - dt * dt.dot(ur)).normalized()
    g.taper(B, Hp, K, 10.5 * k, 11.0 * k, 9.6 * k, 10.0 * k, up=tuple(nt))
    if armour:
        g.taper(B2, tuple(Vector(Hp) + dt * 2.0 + nt * 5.6), tuple(Vector(K) - dt * 3.0 + nt * 5.2), 8.0 * k, 1.6, 6.8 * k, 1.6, up=tuple(nt))
        g.taper(GL, tuple(Vector(Hp) + dt * 4.0 + nt * 6.5), tuple(Vector(K) - dt * 5.0 + nt * 6.1), 0.6, 0.5, 0.6, 0.5, up=tuple(nt))
    g.vsphere(D, K, 5.0 * k, n=3)
    g.taper(B, K, A, 9.6 * k, 10.0 * k, 8.4 * k, 9.0 * k)
    if armour:
        dk = (Vector(A) - Vector(K)).normalized()
        fwd = Vector((0, 0, 1)) - dk * dk.z; fwd.normalize()
        g.taper(B2, tuple(Vector(K) + dk * 2.0 + fwd * 5.0 * k), tuple(Vector(A) - dk * 2.0 + fwd * 4.6 * k), 8.0 * k, 1.6, 7.0 * k, 1.6)
        g.taper(GL, tuple(Vector(K) + dk * 4.0 + fwd * (5.0 * k + 0.9)), tuple(Vector(A) - dk * 4.0 + fwd * (4.6 * k + 0.9)), 0.6, 0.5, 0.6, 0.5)
        # kneepad with spike
        g.ob(B2, tuple(Vector(K) + fwd * 4.6 * k), (5.2 * k, 4.6 * k, 1.8), rot=(math.atan2(-fwd.y, fwd.z), 0, 0))
        spike(g, D, tuple(Vector(K) + fwd * 5.6 * k), tuple(Vector(K) + fwd * (10.0 * k) + Vector((0, 2.0, 0))), 3.2)
    g.vsphere(D, A, 3.6 * k, n=2)


def foot(sx):
    """local: ankle at origin, sole at y=-4.5, toes +Z"""
    p, g = make('Titan')
    g.hull(B, [(x, y, z) for x in (-5.6, 5.6) for (y, z) in ((-4.5, -6.0), (-4.5, 8.0), (0.5, -4.6), (-1.0, 5.0))])
    g.hull(B2, [(x, y, z) for x in (-5.8, 5.8) for (y, z) in ((-2.6, 3.8), (-0.6, 3.2), (-2.4, 9.6), (-4.0, 9.8))])
    g.b(D, -6.0, 6.0, -4.5, -3.6, -6.4, 9.0, flat=True)
    for x in (-3.8, 0.0, 3.8):
        spike(g, D, (x, -3.6, 9.2), (x, -4.3, 12.6), 2.0)
    g.b(GL, -4.4, 4.4, -2.0, -1.6, 9.5, 9.9)
    return p


def build_core(c, lean_M=None, scale=1.0, r=6.0):
    p, g = make('Core')
    cx, cy, cz = c
    g.vsphere('Heart', (0, 0, 0.6), (r, r, r * 0.55), n=5)
    pr, gr = make('Core')
    gr.ring_xy('Ring1', 0, 0, r + 0.6, r + 1.7, 2.4, 3.4, n=12, rot=0)
    for k in range(4):
        a = 2 * PI * k / 4 + PI / 12
        gr.ob('Ring1', ((r + 1.2) * math.cos(a), (r + 1.2) * math.sin(a), 3.7), (1.1, 1.1, 0.5), rot=(0, 0, a))
    g.vsphere(EY, (0, 0, 3.0), (r * 0.38, r * 0.38, r * 0.2), n=3)
    gr.ring_xy('Ring2', 0, 0, r * 0.7, r * 0.8, 3.4, 3.9, n=12, rot=0)
    p.pieces += pr.pieces
    out, go = make('Core')
    place(out, p, lean_M, (cx, cy, cz))
    return out


# ======================================================================= ambiance
def ground(g, rng, r0=24.0, r1=40.0, n=34, front_clear=True):
    """broken basalt slabs + radial glowing fissures; keeps the spawn lane (+Z) flat"""
    for i in range(n):
        a = rng.uniform(0, 2 * PI)
        r = rng.uniform(r0, r1)
        x, z = r * math.cos(a), r * math.sin(a)
        if front_clear and z > 14 and abs(x) < 16: continue
        s = rng.uniform(2.2, 4.6)
        h = rng.uniform(0.6, 1.8)
        tilt = rng.uniform(-0.25, 0.25)
        pts = []
        for k in range(5):
            aa = a + 2 * PI * k / 5 + rng.uniform(-0.3, 0.3)
            rr = s * rng.uniform(0.7, 1.1)
            px, pz = x + rr * math.cos(aa), z + rr * math.sin(aa)
            pts += [(px, 0.0, pz), (px, h + tilt * (px - x), pz)]
        g.hull(RK, pts)


def fissure(g, rng, a, r0, r1, w=0.9, jag=2.0):
    """zig-zag glowing crack from radius r0 to r1 at angle a; dark lips on both sides"""
    pts = []
    n = max(3, int((r1 - r0) / 4.0))
    for i in range(n + 1):
        r = r0 + (r1 - r0) * i / n
        aa = a + (rng.uniform(-1, 1) * jag / max(r, 1) if 0 < i < n else 0)
        pts.append(Vector((r * math.cos(aa), 0.0, r * math.sin(aa))))
    for i, (p0, p1) in enumerate(zip(pts[:-1], pts[1:])):
        ww = w * (1.0 - 0.6 * i / n)
        g.st(RG, tuple(p0 + Vector((0, 0.06, 0))), tuple(p1 + Vector((0, 0.06, 0))), ww, 0.12, up=(0, 1, 0))
        d = (p1 - p0).normalized(); sd = Vector((-d.z, 0, d.x))
        for s in (-1, 1):
            g.st(RD, tuple(p0 + sd * s * (ww * 0.5 + 0.35) + Vector((0, 0.25, 0))), tuple(p1 + sd * s * (ww * 0.5 + 0.35) + Vector((0, 0.25, 0))),
                 0.7, 0.5, up=(0, 1, 0))
    return pts


def vent(g, x, z, h=5.0, r=2.2):
    octp(g, RM, 0.0, 1.0, r + 1.0, r + 0.8, x, z)
    octp(g, RD, 1.0, h, r, r * 0.85, x, z)
    octp(g, RM, h, h + 0.8, r * 1.05, r * 1.05, x, z)
    octp(g, RG, h + 0.8, h + 0.95, r * 0.7, r * 0.7, x, z)
    fx('steam_vent', (x, h + 1.0, z), 'purple-tinted steam column, periodic burst')
    light((x, h + 2.0, z), (0.6, 0.2, 1.0), 14, 1.5)


def socket(g, x, z, r=2.6):
    octp(g, RM, 0.0, 1.2, r + 1.6, r + 1.2, x, z)
    octp(g, RG, 1.2, 1.4, r + 0.6, r + 0.6, x, z)
    octp(g, RD, 1.4, 2.4, r + 0.4, r, x, z)


def anchor(g, x, z, s=3.0):
    g.b(RM, x - s, x + s, 0.0, s * 0.9, z - s, z + s)
    g.b(RD, x - s * 0.7, x + s * 0.7, s * 0.9, s * 1.5, z - s * 0.7, z + s * 0.7)
    g.b(RG, x - s * 1.02, x + s * 1.02, s * 0.5, s * 0.62, z - s * 1.02, z + s * 1.02)
    g.b(RM, x - 0.7, x + 0.7, s * 1.5, s * 2.2, z - 0.7, z + 0.7)


def shard(g, c, s, rng):
    a = rng.uniform(0, PI)
    t = rng.uniform(-0.4, 0.4)
    pts = [(c[0], c[1] + s * 1.6, c[2]), (c[0] + t, c[1] - s * 1.4, c[2] - t)]
    for k in range(5):
        aa = a + 2 * PI * k / 5
        pts.append((c[0] + s * 0.55 * math.cos(aa), c[1] + rng.uniform(-0.2, 0.3) * s, c[2] + s * 0.55 * math.sin(aa)))
    g.hull(SH, pts)


def tris_report(obs):
    tot = 0
    for o in obs:
        tot += len(o.data.polygons)
    return tot


def realize(parts):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obs = []
    for p in parts:
        obs += lib6.realize(p)
    tot = 0
    for o in obs:
        n = len(o.data.polygons); tot += n
        print('  ', o.name, n)
    print('TOTAL tris', tot, 'MeshParts', len(obs))
    return obs, tot
