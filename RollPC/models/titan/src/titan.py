# REACTOR TITAN v2 - hub centrepiece for Make a Robot (replaces BYPC_Mainframe visuals).
# Authored in FINAL studs: origin = ground centre of the old Mainframe pivot, +Y up, +Z = face (toward spawn).
# Brick + studs style (lib6: convex-hull bricks, stud UVs = 1 tile per stud).
# Pose: torso rises from a fortress plinth, leaning forward (LEAN) onto two planted fists; reactor heart in the chest.
# Objects: Titan_<kind> (static) + Core_Glow (pulsing heart) + Core_Ring1 / Core_Ring2 (spin about the core axis).
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
import lib6
from lib6 import SC
from lib2 import ob as obpts, cyl
from tlib import make, rotX

B, Y, G3, D, GL, EY = 'Body', 'Body2', 'Body3', 'Dark', 'Glow', 'Eyes'
PI = math.pi
LEAN = math.radians(11)       # upper body leans forward around the waist
PIV_Y = 15.0
CORE_C0 = (0.0, 31.5, 11.0)   # core centre before lean


def leanp(p):
    q = rotX((p[0], p[1] - PIV_Y, p[2]), LEAN)
    return (q[0], q[1] + PIV_Y, q[2])


def lean_part(part):
    for i, (sd, k, pc) in enumerate(part.pieces):
        q = dict(pc)
        q['pts'] = [tuple(c * SC for c in leanp(tuple(c / SC for c in pt))) for pt in pc['pts']]
        part.pieces[i] = (sd, k, q)


HEAD_S = 1.22


def scale_part(part, k, c):
    for i, (sd, kd, pc) in enumerate(part.pieces):
        q = dict(pc)
        q['pts'] = [tuple((cc / SC - c[j]) * k * SC + c[j] * SC for j, cc in enumerate(pt)) for pt in pc['pts']]
        part.pieces[i] = (sd, kd, q)


CORE_C = leanp(CORE_C0)       # world core centre (for Studio attachment)
CORE_AXIS = (0.0, -math.sin(LEAN), math.cos(LEAN))


def cable(g, pts, sz, band=Y, every=2):
    """continuous cable: square segments + overlapping joint collars"""
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        g.st(D, a, b, sz, sz, up=(0, 1, 0) if abs(a[1] - b[1]) < 0.9 * math.dist(a, b) else (0, 0, 1))
    for i, c in enumerate(pts[1:-1]):
        r = sz * 0.68
        g.b(band if i % every == 0 else D, c[0] - r, c[0] + r, c[1] - r, c[1] + r, c[2] - r, c[2] + r)


def octp(g, kind, y0, y1, r0, r1, cx=0.0, cz=0.0, n=8, rot=PI / 8):
    pts = []
    for (y, r) in ((y0, r0), (y1, r1)):
        for k in range(n):
            a = rot + 2 * PI * k / n
            pts.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
    g.hull(kind, pts)


def disc_z(g, kind, cx, cy, r, z0, z1, n=8, rot=PI / 8):
    g.hull(kind, [(cx + r * math.cos(rot + 2 * PI * k / n), cy + r * math.sin(rot + 2 * PI * k / n), z)
                  for z in (z0, z1) for k in range(n)])


# ======================================================================= LOWER (not leaned): plinth, hips, fists
def lower(g):
    g.hull(D, obpts(0.0, 1.6, (-17, 17, -16, 13), (-16.6, 16.6, -15.6, 12.6), c=4.5))
    g.hull(G3, obpts(1.6, 3.2, (-15.5, 15.5, -14.5, 11.5), (-15, 15, -14, 11), c=4))
    g.hazard('F', 12.95, -12.5, 12.5, 0.2, 1.4, 12, k1=Y, k2=D)
    for sx in (-1, 1):  # lamps by the door
        x = sx * 9.6
        g.b(D, x - 0.9, x + 0.9, 3.2, 6.4, 10.0, 11.8)
        g.b(Y, x - 1.1, x + 1.1, 5.6, 6.2, 9.8, 12.0)
        g.b(GL, x - 0.6, x + 0.6, 6.4, 7.2, 10.3, 11.5)
        # power cables plugged into the island behind
        cable(g, [(sx * 7, 6, -10.5), (sx * 9, 3.6, -15), (sx * 12, 1.0, -18.5), (sx * 16, 0.8, -21.5), (sx * 19, 0.8, -22.5)], 1.6)
    # hips
    g.hull(B, obpts(3.2, 14.5, (-12.5, 12.5, -9, 9), (-13.5, 13.5, -9.5, 9.5), c=2))
    for sx in (-1, 1):
        g.hull(D, cyl((sx * 13.8, 9.5, 0.0), 'x', 3.8, 2.2, seg=8))
        g.hull(Y, cyl((sx * 15.1, 9.5, 0.0), 'x', 2.5, 0.8, seg=8))
        g.hull(GL, cyl((sx * 15.6, 9.5, 0.0), 'x', 1.0, 0.4, seg=8))
        x0, x1 = sorted((sx * 6.8, sx * 13.0))
        g.ob(Y, ((x0 + x1) / 2, 9.0, 10.1), ((x1 - x0) / 2, 4.6, 0.6), rot=(-0.08, 0, 0))
        g.ob(D, ((x0 + x1) / 2, 4.6, 10.6), ((x1 - x0) / 2 + 0.1, 0.4, 0.5), rot=(-0.08, 0, 0))
    g.b(D, -9.0, 9.0, 4.4, 12.0, -10.2, -9.2)
    g.vent('K', -10.2, -7.6, 7.6, 5.0, 11.4, 4, fk=D, sk=G3, back=GL, d=0.6, fw=0.6)
    g.hazard('K', -9.4, -12.4, 12.4, 12.6, 14.0, 10, k1=Y, k2=D)
    # tower entrance: framed glowing portal
    g.b(D, -6.4, -4.6, 3.2, 12.8, 9.0, 11.6)
    g.b(D, 4.6, 6.4, 3.2, 12.8, 9.0, 11.6)
    g.b(D, -6.4, 6.4, 11.4, 13.6, 9.0, 11.8)
    g.b(Y, -6.9, 6.9, 12.8, 14.2, 9.4, 12.2)
    g.hazard('F', 11.8, -6.2, 6.2, 11.5, 12.7, 7, k1=Y, k2=D)
    g.b(GL, -4.6, 4.6, 3.2, 11.4, 9.3, 9.6)
    for y in (5.3, 7.7, 10.0):
        g.b(D, -4.6, 4.6, y - 0.15, y + 0.15, 9.55, 9.75, flat=True)
    # ---- fists planted on the ground (knuckles down, fingers curled forward)
    for sx in (1,):
        g.b(B, 16.0, 25.6, 1.6, 8.8, 3.6, 11.0, sym=True)                      # back of hand
        g.b(Y, 16.4, 25.2, 8.6, 9.4, 4.4, 10.4, sym=True)                      # hand plate
        g.b(D, 16.4, 25.2, 0.0, 1.6, 3.6, 11.4, sym=True)                      # palm on ground
        for i in range(4):
            x0 = 16.2 + i * 2.35
            g.b(G3, x0, x0 + 2.15, 3.4, 8.2, 11.0, 13.6, sym=True)             # knuckle row
            g.b(Y, x0 + 0.15, x0 + 2.0, 6.6, 8.6, 10.8, 13.9, sym=True)        # knuckle caps
            g.b(G3, x0 + 0.1, x0 + 2.05, 0.0, 3.6, 10.6, 13.0, sym=True)       # curled fingers
            g.b(GL, x0 + 0.7, x0 + 1.45, 7.3, 7.9, 13.9, 14.15, sym=True)
        g.b(G3, 14.2, 16.4, 0.0, 4.8, 7.4, 12.0, sym=True)                     # thumb
        g.b(Y, 14.0, 16.5, 4.0, 5.4, 7.2, 12.2, sym=True)
        # cracked ground / rubble around the fist (it slammed down)
        for (x, z, s, a) in ((27.2, 6.0, 1.3, 0.4), (26.6, 12.2, 0.9, -0.5), (14.6, 13.6, 1.0, 0.7), (22.0, 15.0, 0.8, 0.2),
                             (27.8, 9.2, 0.7, 1.1)):
            g.ob(G3, (x, s * 0.35, z), (s, s * 0.55, s * 0.8), rot=(0.25, a, 0.18), sym=True)
        for (x0, z0, x1, z1) in ((25.8, 4.0, 29.5, 2.2), (25.8, 10.5, 29.0, 13.8), (18.0, 13.8, 17.0, 17.0)):
            g.st(D, (x0, 0.05, z0), (x1, 0.05, z1), 0.35, 0.12, up=(0, 1, 0), sym=True)


# ======================================================================= UPPER (leaned)
def upper(g):
    # abdomen bands
    g.hull(D, obpts(13.5, 25.0, (-11, 11, -8.5, 8.5), (-13, 13, -9, 9), c=2))
    for i, (y0, y1, w) in enumerate(((14.0, 17.0, 10.6), (17.4, 20.6, 11.6), (21.0, 24.4, 12.6))):
        g.hull(B, obpts(y0, y1, (-w, w, -8.6, 8.9 + i * 0.4), (-w - 0.5, w + 0.5, -8.9, 9.3 + i * 0.4), c=1.6))
        g.b(G3, -3.2, 3.2, y0 + 0.4, y1 - 0.4, 8.9 + i * 0.4, 9.8 + i * 0.4)
        g.neon(True, 'F', 9.0 + i * 0.4, -w + 1.5, -4.0, (y0 + y1) / 2 - 0.25, (y0 + y1) / 2 + 0.25, t=0.5, sym=True)
    # chest: strong V taper
    g.hull(B, obpts(24.5, 43.0, (-14.0, 14.0, -10, 10), (-19, 19, -10.5, 10.5), c=2.6))
    cx, cy, cz = CORE_C0
    disc_z(g, D, cx, cy, 9.2, 9.6, 10.9, n=12, rot=0)
    g.ring_xy(D, cx, cy, 8.0, 9.8, 10.0, 12.8, n=12, rot=0)
    g.ring_xy(Y, cx, cy, 9.8, 11.4, 10.0, 11.8, n=12, rot=0)
    for k in range(6):  # clamps
        a = PI / 2 + 2 * PI * k / 6
        px, py = cx + 10.6 * math.cos(a), cy + 10.6 * math.sin(a)
        g.ob(D, (px, py, 12.0), (1.0, 1.3, 0.6), rot=(0, 0, a))
        g.ob(GL, (px, py, 12.65), (0.35, 0.6, 0.12), rot=(0, 0, a))
    for sx in (-1, 1):
        # yellow pec armour wedges flanking the top of the core
        x0, x1 = sorted((sx * 5.0, sx * 18.4))
        g.ob(Y, ((x0 + x1) / 2, 40.6, 11.0), ((x1 - x0) / 2, 2.4, 0.9), rot=(-0.15, 0, sx * -0.09))
        g.ob(D, ((x0 + x1) / 2, 38.0, 11.1), ((x1 - x0) / 2 - 0.6, 0.3, 0.6), rot=(-0.15, 0, sx * -0.09))
        x0, x1 = sorted((sx * 12.0, sx * 16.4))
        for j, y in enumerate((25.6, 28.8, 32.0)):
            g.b(G3, x0, x1, y, y + 2.4, 9.6, 11.0 + j * 0.15)
            g.b(GL, x0 + 0.6, x1 - 0.6, y + 0.9, y + 1.5, 10.9 + j * 0.15, 11.3 + j * 0.15)
        xa, xb = sorted((sx * 15.8, sx * 19.0))
        g.b(D, xa, xb, 27.5, 37.5, -6.5, 6.5)
    g.vent('S', 19.0, -5.8, 5.8, 28.1, 36.9, 5, fk=D, sk=G3, back=GL, d=0.6, fw=0.6, sym=True)
    # armoured collar rising behind the head (mech silhouette)
    g.hull(D, obpts(42.6, 46.0, (-11, 11, -9, 7), (-9, 9, -7.5, 5.5), c=1.5))
    g.ob(Y, (0, 44.0, 7.6), (7.0, 1.7, 0.8), rot=(-0.35, 0, 0))
    for sx in (-1, 1):
        g.hull(Y, [(sx * x, y, z) for (x, y, z) in ((7.5, 43.0, -9.0), (12.5, 43.0, -7.0), (7.5, 43.0, -3.0),
                                                     (12.5, 43.0, -3.0), (7.8, 52.0, -8.8), (10.4, 50.5, -7.6),
                                                     (8.0, 51.0, -5.6))])
    g.b(D, -4.6, 4.6, 45.5, 48.0, -4.5, 3.5)
    # ---- SHOULDERS (stepped pauldrons + cooling towers)
    g.vsphere(D, (20.0, 38.0, 0.0), 4.8, n=3, sym=True)
    g.hull(B, [(x, y, z) for (y, xs, zs) in ((34.0, (16.5, 31.0), 9.6), (42.0, (16.5, 31.0), 9.6))
               for x in xs for z in (-zs, zs)], sym=True)
    g.hull(Y, [(x, y, z) for (y, xs, zs) in ((42.0, (16.8, 30.6), 9.2), (45.6, (17.6, 28.6), 7.6))
               for x in xs for z in (-zs, zs)], sym=True)
    g.hull(B, [(x, y, z) for (y, xs, zs) in ((45.6, (18.2, 28.0), 7.2), (47.0, (19.0, 27.0), 6.2))
               for x in xs for z in (-zs, zs)], sym=True)
    g.hazard('F', 9.6, 17.0, 30.6, 34.6, 36.4, 7, k1=Y, k2=D, sym=True)
    g.b(GL, 19.0, 28.6, 39.0, 39.8, 9.5, 10.0, sym=True)
    g.b(D, 17.4, 30.2, 37.4, 38.2, 9.5, 9.9, sym=True)
    g.vent('S', 31.0, -6.4, 6.4, 35.4, 41.0, 4, fk=D, sk=G3, back=GL, d=0.6, fw=0.6, sym=True)
    for sx in (-1, 1):
        c = sx * 23.4; z = -3.0
        octp(g, D, 47.0, 48.0, 3.7, 3.7, c, z)
        octp(g, G3, 48.0, 52.6, 3.3, 2.6, c, z)
        octp(g, G3, 52.6, 54.6, 2.6, 3.0, c, z)
        octp(g, D, 54.6, 55.4, 3.2, 3.2, c, z)
        octp(g, GL, 55.4, 55.7, 2.3, 2.3, c, z)
        octp(g, Y, 50.0, 50.8, 3.05, 3.05, c, z)
        octp(g, D, 47.0, 51.4, 1.6, 1.5, sx * 19.4, -6.0)
        octp(g, GL, 51.4, 51.7, 1.0, 1.0, sx * 19.4, -6.0)
    # ---- BACK: reactor pack, coolant tanks, cables into the heart
    g.hull(G3, obpts(23.0, 44.5, (-12, 12, -16, -9.5), (-11, 11, -15.5, -9.5), c=1.5))
    for y in range(25, 44, 3):
        g.b(D, -10.5, 10.5, y, y + 1.0, -17.0, -15.5)
    for sx in (-1, 1):
        c = sx * 6.5
        g.hull(Y, cyl((c, 35.0, -18.5), 'y', 3.6, 22.0, seg=8))
        for yb in (25.5, 34.5, 43.5):
            g.hull(D, cyl((c, yb, -18.5), 'y', 3.9, 1.2, seg=8))
        g.b(GL, c - 0.8, c + 0.8, 28.0, 32.5, -22.2, -21.8)
        g.b(GL, c - 0.8, c + 0.8, 37.0, 41.5, -22.2, -21.8)
        octp(g, D, 46.0, 47.5, 2.6, 2.0, c, -18.5)
        cable(g, [(c, 46.8, -18.5), (sx * 9.5, 48.6, -13.5), (sx * 12.6, 48.2, -4.0), (sx * 13.4, 45.0, 6.0),
                  (sx * 12.0, 40.4, 11.4), (sx * 9.0, 36.6, 12.2)], 1.6)


def head(g):
    hz, hy = 1.6, 47.2
    g.hull(B, [(x, y, z) for (y, xs, z0, z1) in ((hy, 6.2, hz - 5.2, hz + 5.2), (hy + 5.0, 7.2, hz - 5.8, hz + 5.8),
                                                 (hy + 9.6, 6.0, hz - 5.2, hz + 3.6))
               for x in (-xs, xs) for z in (z0, z1)])
    g.b(D, -5.8, 5.8, hy + 0.8, hy + 6.6, hz + 4.8, hz + 6.3)               # face plate
    for sx in (-1, 1):                                                       # V visor
        g.ob(EY, (sx * 2.65, hy + 4.6, hz + 6.35), (2.3, 0.62, 0.3), rot=(0, 0, sx * 0.2))
        g.ob(Y, (sx * 3.1, hy + 6.55, hz + 6.0), (3.4, 0.7, 0.9), rot=(-0.2, 0, sx * 0.24))   # brow
    g.b(D, -0.5, 0.5, hy + 3.4, hy + 6.4, hz + 6.2, hz + 6.9)
    g.b(G3, -4.0, 4.0, hy - 0.4, hy + 2.6, hz + 4.6, hz + 6.6)               # jaw guard
    g.vent('F', hz + 6.6, -3.2, 3.2, hy - 0.1, hy + 2.3, 3, fk=D, sk=G3, back=GL, d=0.4, fw=0.4)
    g.hull(Y, [(x, y, z) for x in (-1.0, 1.0) for (y, z) in ((hy + 9.2, hz - 4.6), (hy + 9.2, hz + 3.6),
                                                             (hy + 12.6, hz - 4.2), (hy + 11.0, hz + 2.6))])
    g.b(GL, -0.35, 0.35, hy + 9.4, hy + 11.0, hz + 3.0, hz + 3.6)
    for sx in (-1, 1):                                                       # swept ear fins
        g.hull(Y, [(sx * x, y, z) for (x, y, z) in ((6.6, hy + 2.6, hz + 2.0), (6.6, hy + 6.8, hz + 2.0),
                                                     (6.6, hy + 2.6, hz - 2.4), (8.0, hy + 3.2, hz + 0.6),
                                                     (8.0, hy + 5.8, hz + 0.6), (7.6, hy + 9.8, hz - 6.0),
                                                     (6.6, hy + 9.2, hz - 5.0))])
        g.hull(GL, cyl((sx * 7.95, hy + 4.4, hz + 0.4), 'x', 0.9, 0.3, seg=8))


# ======================================================================= ARMS (world space, shoulder follows the lean)
def arms(g):
    S = leanp((21.0, 37.5, 0.0))
    E = (26.0, 22.0, 2.0)      # elbow
    W = (21.0, 10.0, 7.4)      # wrist
    g.taper(B, S, E, 9.4, 9.4, 8.0, 8.0, sym=True)
    g.ob(Y, ((S[0] + E[0]) / 2 + 4.2, (S[1] + E[1]) / 2, (S[2] + E[2]) / 2), (0.8, 5.4, 3.6), rot=(0, 0, 0.32), sym=True)
    g.vsphere(D, E, 4.6, n=3, sym=True)
    g.ob(Y, (E[0] + 3.4, E[1], E[2] - 0.6), (1.0, 3.6, 3.4), rot=(0, 0.2, 0), sym=True)
    g.ob(GL, (E[0] + 4.45, E[1], E[2] - 0.8), (0.2, 1.2, 1.2), rot=(0, 0.2, 0), sym=True)
    g.taper(B, (E[0] - 0.4, E[1] + 0.6, E[2]), W, 9.0, 9.0, 10.4, 9.6, sym=True)          # forearm
    g.taper(Y, (E[0] + 3.4, E[1] - 2.0, E[2] + 0.6), (W[0] + 4.6, W[1] + 1.4, W[2] + 0.4), 1.4, 7.2, 1.4, 8.0, sym=True)
    g.taper(GL, (E[0] + 4.2, E[1] - 3.4, E[2] + 1.2), (W[0] + 5.3, W[1] + 3.4, W[2] + 0.2), 0.4, 1.0, 0.4, 1.0, sym=True)
    g.taper(G3, (E[0] - 2.0, E[1] - 1.0, E[2] + 4.0), (W[0] - 2.0, W[1] + 1.4, W[2] + 4.4), 3.0, 1.2, 3.6, 1.2, sym=True)
    g.piston((S[0] + 1.5, S[1] - 2.0, S[2] - 4.8), (E[0] - 0.5, E[1] + 1.0, E[2] - 4.4), 2.2, sk=D, rk=G3, ck=Y, sym=True)
    g.b(D, 15.8, 25.8, 8.6, 10.8, 3.2, 11.2, sym=True)                                     # wrist cuff
    g.b(Y, 15.6, 26.0, 9.4, 10.2, 3.0, 11.4, sym=True)


def build():
    p, g = make('Titan')
    lower(g); arms(g)
    pu, gu = make('Titan')
    upper(gu); lean_part(pu)
    ph, gh = make('Titan')
    head(gh); scale_part(ph, HEAD_S, (0.0, 46.0, 1.6)); lean_part(ph)
    p.pieces += pu.pieces + ph.pieces
    return p


def build_core():
    p, g = make('Core')
    cx, cy, cz = CORE_C0
    g.vsphere(GL, (cx, cy, cz + 0.4), (6.4, 6.4, 3.4), n=5)
    pr, gr = make('Core')
    gr.ring_xy('Ring1', cx, cy, 6.8, 7.8, cz + 2.6, cz + 3.6, n=12, rot=0)
    for k in range(4):
        a = 2 * PI * k / 4 + PI / 12
        gr.ob('Ring1', (cx + 7.3 * math.cos(a), cy + 7.3 * math.sin(a), cz + 3.9), (1.1, 1.1, 0.5), rot=(0, 0, a))
    g.vsphere(EY, (cx, cy, cz + 3.2), (2.4, 2.4, 1.2), n=3)
    gr.ring_xy('Ring2', cx, cy, 4.2, 4.8, cz + 3.4, cz + 3.9, n=12, rot=0)
    p.pieces += pr.pieces
    lean_part(p)
    return p


COLORS = {B: (0.27, 0.36, 0.52), Y: (0.98, 0.74, 0.10), G3: (0.78, 0.80, 0.83), D: (0.11, 0.11, 0.13),
          GL: (0.0, 0.80, 1.0), EY: (0.20, 0.95, 1.0), 'Ring1': (0.98, 0.74, 0.10), 'Ring2': (0.11, 0.11, 0.13)}


def realize_all():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obs = lib6.realize(build()) + lib6.realize(build_core())
    tot = 0
    for o in obs:
        n = len(o.data.polygons); tot += n
        print(o.name, n)
    print('TOTAL tris', tot, 'objects', len(obs), 'CORE_C', CORE_C, 'AXIS', CORE_AXIS)
    return obs


if __name__ == '__main__':
    obs = realize_all()
    out = os.path.join(HERE, 'out')
    for o in obs:
        o.data.materials.clear()
        m = bpy.data.materials.get('M_' + o['kind']) or bpy.data.materials.new('M_' + o['kind'])
        o.data.materials.append(m)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'titan.blend'))
