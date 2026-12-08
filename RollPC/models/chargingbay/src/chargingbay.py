# CHARGING BAY - robot reskin of the Data Center building (Make a Robot).
# Frame = ServerStorage.BYPC_DataCenterGabarit: origin = ground centre (Racine), +Y up, entrance toward -Z. Units = studs.
# Brick + studs style (lib6 convex-hull bricks, 1 UV tile per stud). Objects become MeshParts named CB_<kind>:
#   static:   Body Body2 Floor Dark Accent Glow                 (merged, no Partie attribute, no collision)
#   per pod:  Pod1..Pod8   -> baie1..baie8  (pod shell)          Lum1..Lum8 -> lum1..lum8 (charge rings, Role neon)
#   animated: Gen1 / Gen1N -> ventilo1 (+ _neon)  Shield Generator emitter, spins about Y at (-6.5, *, 0.5)
#             Gen2 / Gen2N -> ventilo2 (+ _neon)  power turbine rotor,    spins about Y at ( 6.5, *, 0.5)
#             SignN -> neon_enseigne   Ceil1/Ceil2 -> plafond1/plafond2
# Kept from the original gabarit (not rebuilt): ecran, moniteur, visage_neutre/content/clin, yeux.
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
import lib6
from lib6 import SC
from lib2 import cyl
from tlib import make, rotY

B, B2, FL, D, A, GL = 'Body', 'Body2', 'Floor', 'Dark', 'Accent', 'Glow'
PI = math.pi

COLORS = {B: (0.86, 0.88, 0.91), B2: (0.27, 0.36, 0.52), FL: (0.50, 0.53, 0.58), D: (0.11, 0.11, 0.13),
          A: (0.98, 0.74, 0.10), GL: (0.0, 0.80, 1.0)}
for i in range(1, 9):
    COLORS['Pod%d' % i] = COLORS[B]
NEON_ANIM = (0.24, 0.55, 1.0)   # #3D8BFF, the colour DataCenterAnim paints Role=neon parts
for k in ['Lum%d' % i for i in range(1, 9)] + ['Gen1N', 'Gen2N', 'SignN', 'Ceil1', 'Ceil2']:
    COLORS[k] = NEON_ANIM
COLORS['Gen1'] = COLORS[A]
COLORS['Gen2'] = COLORS[A]
NEONS = {k for k in COLORS if k == GL or k.startswith('Lum') or k in ('Gen1N', 'Gen2N', 'SignN', 'Ceil1', 'Ceil2')}

# map object kind -> Studio part name / Partie / Role
STUDIO = {B: ('CB_Body', None, None), B2: ('CB_Body2', None, None), FL: ('CB_Floor', None, None),
          D: ('CB_Dark', None, None), A: ('CB_Accent', None, None), GL: ('CB_Glow', None, None),
          'Gen1': ('ventilo1', 'ventilo1', 'habit'), 'Gen1N': ('ventilo1_neon', 'ventilo1', 'neon'),
          'Gen2': ('ventilo2', 'ventilo2', 'habit'), 'Gen2N': ('ventilo2_neon', 'ventilo2', 'neon'),
          'SignN': ('neon_enseigne', 'neon_enseigne', 'neon'),
          'Ceil1': ('plafond1', 'plafond1', 'neon'), 'Ceil2': ('plafond2', 'plafond2', 'neon')}
for i in range(1, 9):
    STUDIO['Pod%d' % i] = ('baie%d' % i, 'baie%d' % i, 'habit')
    STUDIO['Lum%d' % i] = ('lum%d' % i, 'lum%d' % i, 'neon')

# pod centres (from the original racks): back row faces -Z, left column faces +X
PODS = [(7.75, 5.625, 0), (5.25, 5.625, 0), (-5.25, 5.625, 0), (-7.75, 5.625, 0),
        (-9.625, 2.75, -PI / 2), (-9.625, 0.25, -PI / 2), (-9.625, -2.25, -PI / 2), (-9.625, -4.75, -PI / 2)]


def transform(part, fn, start=0):
    for i in range(start, len(part.pieces)):
        sd, k, pc = part.pieces[i]
        q = dict(pc)
        q['pts'] = [tuple(c * SC for c in fn(tuple(c / SC for c in p))) for p in pc['pts']]
        part.pieces[i] = (sd, k, q)


# ============================================================ POD (local: floor top y=0.75, front = -Z)
def pod(g, n):
    P, L = 'Pod%d' % n, 'Lum%d' % n
    g.b(D, -1.3, 1.3, 0.75, 1.15, -1.45, 1.4)                        # plinth
    g.b(A, -1.05, 1.05, 1.15, 1.3, -1.45, -1.15, flat=True)           # yellow step lip
    g.b(L, -0.8, 0.8, 1.15, 1.2, -0.95, 0.7)                          # charge pad
    # capsule shell
    g.b(P, -1.25, 1.25, 1.15, 6.6, 0.85, 1.375)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 1.25, sx * 0.92))
        g.b(P, x0, x1, 1.15, 6.6, -1.3, 0.85)
    g.b(P, -1.25, 1.25, 6.6, 7.0, -1.3, 1.375)
    g.b(P, -0.95, 0.95, 7.0, 7.3, -1.0, 1.1)
    # dark front frame + yellow lintel stripe
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 1.3, sx * 1.02))
        g.b(D, x0, x1, 1.15, 6.7, -1.45, -1.25)
        x0, x1 = sorted((sx * 1.24, sx * 1.1))
        g.b(L, x0, x1, 1.6, 6.15, -1.5, -1.45)                        # front glow rails
    g.b(D, -1.3, 1.3, 6.25, 6.7, -1.45, -1.25)
    g.b(A, -0.9, 0.9, 6.35, 6.6, -1.5, -1.45, flat=True)
    g.b(L, -0.25, 0.25, 6.75, 6.95, -1.38, -1.3)                     # status lamp on the dome
    g.b(D, -0.92, 0.92, 1.2, 6.55, 0.72, 0.85)                        # inner back panel
    # charge rings (U-shaped bands inside the capsule)
    for y in (2.3, 4.6):
        for sx in (-1, 1):
            x0, x1 = sorted((sx * 0.92, sx * 0.86))
            g.b(L, x0, x1, y, y + 0.2, -1.2, 0.72)
        g.b(L, -0.86, 0.86, y, y + 0.2, 0.66, 0.72)
    # dormant robot, plugged in
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.58, sx * 0.14))
        g.b(B2, x0, x1, 1.45, 2.65, -0.3, 0.22)                       # legs
        g.b(D, x0 - 0.04 * sx, x1, 1.2, 1.45, -0.5, 0.25, flat=True)  # feet
        x0, x1 = sorted((sx * 0.84, sx * 0.72))
        g.b(B2, x0, x1, 2.75, 4.3, -0.25, 0.18)                       # arms
        x0, x1 = sorted((sx * 0.86, sx * 0.6))
        g.b(D, x0, x1, 4.15, 4.6, -0.32, 0.25, flat=True)             # shoulder pads
    g.b(D, -0.6, 0.6, 2.6, 3.0, -0.3, 0.25)                           # hips
    g.b(B2, -0.7, 0.7, 3.0, 4.5, -0.42, 0.32)                         # torso
    g.b(A, -0.42, 0.42, 3.55, 4.3, -0.5, -0.42, flat=True)            # chest plate
    g.b(GL, -0.16, 0.16, 3.75, 4.08, -0.56, -0.5)                     # core
    g.b(B2, -0.36, 0.36, 4.6, 5.25, -0.38, 0.22)                      # head
    g.b(D, -0.3, 0.3, 4.8, 5.05, -0.44, -0.38, flat=True)             # visor
    g.b(GL, -0.24, 0.24, 4.88, 4.97, -0.47, -0.44)                    # eyes
    g.b(A, -0.05, 0.05, 5.25, 5.6, -0.05, 0.05, flat=True)            # antenna
    g.b(D, -0.09, 0.09, 3.85, 4.05, 0.32, 0.72, flat=True)            # charge cable
    # power feed up to the ceiling conduit
    g.b(D, -0.25, 0.25, 7.3, 9.5, 0.2, 0.7)
    g.b(A, -0.32, 0.32, 8.0, 8.25, 0.13, 0.77, flat=True)


# ============================================================ SHELL
def shell(g):
    # floor + entrance ramp
    g.b(D, -11.0, 11.0, 0.0, 0.55, -8.0, 7.0)
    g.b(FL, -10.95, 10.95, 0.55, 0.75, -7.95, 6.95)
    for i in range(8):                                                # hazard ramp
        x0 = -8 + i * 2
        g.hull(A if i % 2 == 0 else D, [(x, y, z) for x in (x0, x0 + 2) for (y, z) in
                                        ((0.0, -9.75), (0.0, -8.0), (0.75, -8.0), (0.12, -9.75))])
    # walkway stripes in front of the pods
    g.b(A, -8.6, 8.6, 0.75, 0.8, 3.75, 3.95, flat=True)
    g.b(A, -8.0, -7.8, 0.75, 0.8, -6.5, 3.95, flat=True)
    # walls
    g.b(B, -11.75, 11.75, 0.75, 9.5, 7.0, 8.0)                       # back
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 11.0, sx * 12.0))
        g.b(B, x0, x1, 0.75, 9.5, -7.0, 7.0)                          # sides
        x0, x1 = sorted((sx * 8.0, sx * 12.0))
        g.b(B, x0, x1, 0.75, 9.5, -8.0, -7.0)                         # front pillars
        x0, x1 = sorted((sx * 11.9, sx * 12.25))
        g.b(D, x0, x1, 0.0, 9.6, -8.3, -7.7)                          # corner posts
        g.b(D, x0, x1, 0.0, 9.6, 7.7, 8.3)
        x0, x1 = sorted((sx * 7.7, sx * 8.2))
        g.b(D, x0, x1, 0.6, 7.7, -8.25, -6.9)                         # door jambs
    g.b(D, -11.75, 11.75, 0.0, 0.75, 7.95, 8.15)                      # skirting (outside)
    g.b(B, -8.0, 8.0, 7.5, 9.5, -8.0, -7.0)                           # lintel
    g.b(D, -8.2, 8.2, 7.45, 7.75, -8.25, -6.9)
    # door hazard on the pillar faces
    for sx in (-1, 1):
        u0, u1 = sorted((sx * 8.2, sx * 9.4))
        g.hazard('K', -8.0, u0, u1, 0.75, 7.4, 4, t=0.06, k1=A, k2=D)
    # outer walls: ribs, blue panel band, glow strip, hazard base
    for sx in (-1, 1):
        f = 'S' if sx > 0 else 'N'
        pw = sx * 12.0
        for z in (-3.5, 0.0, 3.5):
            g.f(D, f, pw, z - 0.35, z + 0.35, 0.75, 9.5, 0, 0.25)
        for (z0, z1) in ((-7.0, -3.85), (-3.15, -0.35), (0.35, 3.15), (3.85, 7.0)):
            g.f(B2, f, pw, z0 + 0.25, z1 - 0.25, 3.0, 7.0, 0, 0.12)
            g.f(GL, f, pw, z0 + 0.6, z1 - 0.6, 6.2, 6.4, 0.12, 0.17)
        g.hazard(f, pw, -7.6, 7.6, 0.75, 1.6, 9, t=0.08, k1=A, k2=D)
    for x in (-7.5, -2.5, 2.5, 7.5):
        g.f(D, 'F', 8.0, x - 0.35, x + 0.35, 0.75, 9.5, 0, 0.25)
    for (x0, x1) in ((-11.6, -7.85), (-7.15, -2.85), (-2.15, 2.15), (2.85, 7.15), (7.85, 11.6)):
        g.f(B2, 'F', 8.0, x0 + 0.25, x1 - 0.25, 3.0, 7.0, 0, 0.12)
    g.hazard('F', 8.0, -11.6, 11.6, 0.75, 1.6, 13, t=0.08, k1=A, k2=D)
    for sx in (-1, 1):                                                # front pillar decoration
        u0, u1 = sorted((sx * 9.8, sx * 11.6))
        g.f(B2, 'K', -8.0, u0, u1, 1.8, 6.6, 0, 0.12)
        g.f(D, 'K', -8.12, u0 + 0.35, u1 - 0.35, 2.2, 4.6, 0, 0.12)
        for y in (2.5, 3.1, 3.7, 4.3):                               # battery gauge
            g.f(GL, 'K', -8.24, u0 + 0.55, u1 - 0.55, y, y + 0.35, 0, 0.05)
        g.f(A, 'K', -8.12, u0 + 0.2, u1 - 0.2, 5.4, 6.2, 0, 0.1)
    # interior wall ribs + glow strip on the inner walls
    for sx in (-1, 1):
        f = 'N' if sx > 0 else 'S'
        pl = sx * 11.0
        for z in (-6.0, -1.0, 4.0):
            if sx < 0 and z > -6.5:
                continue                                              # left wall is covered by pods
            g.f(D, f, pl, z - 0.3, z + 0.3, 0.75, 9.5, 0, 0.2)
    g.f(GL, 'K', 7.0, -3.9, 3.9, 8.75, 8.9, 0, 0.05)
    # roof
    g.b(D, -12.5, 12.5, 9.5, 10.0, -8.5, 8.5)
    g.b(B, -12.3, 12.3, 10.0, 10.95, -8.3, 8.3)
    g.b(A, -12.55, 12.55, 10.55, 10.85, -8.55, 8.55, flat=True)
    g.b(D, -12.4, 12.4, 10.95, 11.25, -8.4, 8.4)
    g.f(GL, 'K', -8.55, -12.0, 12.0, 10.12, 10.32, 0, 0.05)
    for z in (-6.5, 6.5):                                             # roof vents
        g.vent('T', 11.25, -2.5, 2.5, z - 0.9, z + 0.9, 3, fk=D, sk=B2, back=GL, d=0.25, fw=0.2)
    # ceiling conduit along the influx path (-9.9,*,-5.5)->(-9.9,*,6)->(8.5,*,6)
    g.b(D, -10.35, -9.45, 8.8, 9.5, -6.0, 6.45)
    g.b(D, -10.35, 8.9, 8.8, 9.5, 5.55, 6.45)
    g.b(GL, -10.05, -9.75, 8.74, 8.8, -5.8, 5.6)
    g.b(GL, -9.75, 8.7, 8.74, 8.8, 5.85, 6.15)
    for z in (-4.5, -1.5, 1.5, 4.5):
        g.b(A, -10.45, -9.35, 8.7, 9.5, z - 0.2, z + 0.2, flat=True)
    for x in (-6.5, -3.0, 3.0, 6.5):
        g.b(A, x - 0.2, x + 0.2, 8.7, 9.5, 5.45, 6.55, flat=True)
    # ceiling light housings
    for z in (-3.75, 0.25):
        g.b(D, -7.3, 7.3, 9.3, 9.5, z - 0.45, z + 0.45)
    # sign box (enseigne): text goes on the code-read part "Enseigne" (z -9.2..-9.1)
    g.b(D, -11.0, 11.0, 7.6, 11.4, -9.1, -8.0)
    g.b(A, -11.2, 11.2, 11.2, 11.6, -9.3, -8.0)
    g.b(A, -11.2, 11.2, 8.3, 8.6, -9.3, -8.0)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 10.9, sx * 11.5))
        g.b(B2, x0, x1, 7.45, 11.7, -9.4, -7.95)
        g.b(GL, x0 + 0.15, x1 - 0.15, 9.2, 10.4, -9.45, -9.4)


# ============================================================ CONSOLE (Terminal box 4.5 x 2.75 x 2.75 at (0,2.125,-0.375))
def console(g):
    g.b(D, -2.4, 2.4, 0.75, 1.1, -1.9, 1.1)
    g.b(B, -2.1, 2.1, 1.1, 3.1, -1.45, 0.95)
    g.hull(A, [(x, y, z) for x in (-2.3, 2.3) for (y, z) in ((3.1, -1.8), (3.1, 1.05), (3.45, 1.05), (3.3, -1.8))])
    g.b(B2, -1.7, 1.7, 1.35, 2.85, -1.55, -1.45)
    g.hazard('K', -1.9, -2.4, 2.4, 0.75, 1.1, 6, t=0.05, k1=A, k2=D)
    for i, x in enumerate((-1.4, -0.7, 0.7, 1.4)):                    # buttons on the desk
        g.b(GL if i % 2 == 0 else D, x - 0.22, x + 0.22, 3.32, 3.5, -1.5, -1.1, flat=True)
    for y in (1.6, 2.0, 2.4):                                         # power gauge on the front
        g.b(GL, -1.3, 1.3, y, y + 0.22, -1.6, -1.55)
    g.b(D, -0.35, 0.35, 3.3, 4.0, 0.3, 0.9)                           # monitor stand
    for sx in (-1, 1):                                                # side power cells
        x0, x1 = sorted((sx * 2.1, sx * 2.45))
        g.b(D, x0, x1, 1.3, 2.9, -1.0, 0.6)
        g.f(GL, 'S' if sx > 0 else 'N', sx * 2.45, -0.6, 0.2, 1.6, 2.6, 0, 0.05)


# ============================================================ WALL SCREEN (robot head around the face, ecran_mural)
def wallscreen(g):
    g.b(D, -2.75, 2.75, 2.8, 7.2, 6.25, 7.0)
    g.b(B2, -3.75, 3.75, 7.2, 7.75, 5.65, 7.0)
    g.b(B2, -3.75, 3.75, 2.25, 2.8, 5.65, 7.0)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 2.75, sx * 3.75))
        g.b(B2, x0, x1, 2.8, 7.2, 5.65, 7.0)
        x0, x1 = sorted((sx * 3.75, sx * 4.3))
        g.b(D, x0, x1, 3.9, 6.1, 5.9, 6.95)                           # ears
        x0, x1 = sorted((sx * 4.3, sx * 4.45))
        g.b(GL, x0, x1, 4.5, 5.5, 6.1, 6.75)
    g.b(A, -3.3, 3.3, 7.75, 8.05, 5.8, 6.9, flat=True)                # brow
    g.b(A, -2.0, 2.0, 1.95, 2.25, 5.8, 6.9, flat=True)                # chin
    g.b(A, -0.12, 0.12, 8.05, 8.9, 6.2, 6.5, flat=True)               # antenna
    g.b(GL, -0.22, 0.22, 8.9, 9.2, 6.13, 6.57)


# ============================================================ BATTERY WALL (right wall) + battery crates (old boxes)
def batteries(g):
    for z in (-1.3, 1.2, 3.6):
        c = (9.95, 0.0, z)
        g.hull(D, cyl((9.95, 1.0, z), 'y', 1.0, 0.5, seg=8, rot=PI / 8))
        g.hull(B2, cyl((9.95, 3.45, z), 'y', 0.88, 4.4, seg=8, rot=PI / 8))
        g.hull(A, cyl((9.95, 5.85, z), 'y', 0.95, 0.4, seg=8, rot=PI / 8))
        g.hull(D, cyl((9.95, 6.25, z), 'y', 0.4, 0.4, seg=8, rot=PI / 8))
        g.b(GL, 8.98, 9.1, 1.6, 5.2, z - 0.22, z + 0.22)              # charge level window
        g.b(A, 8.95, 9.15, 1.35, 1.55, z - 0.4, z + 0.4, flat=True)
        g.b(D, 9.75, 10.15, 6.45, 8.8, z - 0.2, z + 0.2)              # feed up to the roof
    g.b(D, 9.2, 11.0, 8.6, 9.3, -2.0, 7.0)                            # header conduit
    g.b(GL, 9.15, 9.2, 8.8, 9.1, -1.8, 6.8)
    # junction box next to pod 1
    g.b(D, 9.2, 11.0, 0.75, 7.2, 4.7, 6.95)
    g.f(B2, 'N', 9.2, 4.9, 6.75, 1.2, 6.8, 0, 0.1)
    g.hazard('N', 9.1, 4.95, 6.7, 1.3, 2.6, 4, t=0.05, k1=A, k2=D)
    for y in (3.2, 4.0, 4.8, 5.6):
        g.f(GL, 'N', 9.1, 5.2, 6.45, y, y + 0.4, 0, 0.05)
    # battery crates (were the cardboard boxes)
    for (x0, x1, y0, y1, z0, z1) in ((8.5, 10.5, 0.75, 2.25, -6.5, -4.5), (8.5, 10.0, 0.75, 2.0, -4.0, -2.5),
                                     (8.75, 10.25, 2.25, 3.5, -6.25, -4.75)):
        g.b(B2, x0, x1, y0, y1 - 0.2, z0, z1)
        g.b(A, x0 - 0.05, x1 + 0.05, y1 - 0.2, y1, z0 - 0.05, z1 + 0.05, flat=True)
        g.b(D, x0 + 0.2, x0 + 0.5, y1, y1 + 0.2, z0 + 0.3, z0 + 0.6, flat=True)
        g.b(D, x1 - 0.5, x1 - 0.2, y1, y1 + 0.2, z1 - 0.6, z1 - 0.3, flat=True)
        g.f(GL, 'N', x0, z0 + 0.3, z1 - 0.3, y0 + 0.35, y0 + 0.55, 0, 0.04)


# ============================================================ ROOF MACHINES
def shield_generator(g):          # clim1 / ventilo1 at (-6.5, 11.25.., 0.5)
    cx, cz = -6.5, 0.5
    g.hull(D, cyl((cx, 11.6, cz), 'y', 3.0, 0.7, seg=8, rot=PI / 8))
    g.hull(B2, cyl((cx, 12.35, cz), 'y', 2.4, 0.8, seg=8, rot=PI / 8))
    g.hull(A, cyl((cx, 12.45, cz), 'y', 2.55, 0.3, seg=8, rot=PI / 8))
    g.hull(D, cyl((cx, 12.9, cz), 'y', 1.6, 0.3, seg=8, rot=PI / 8))
    g.hull(GL, cyl((cx, 13.9, cz), 'y', 0.55, 1.8, seg=8, rot=PI / 8))       # shield crystal column
    g.hull(D, cyl((cx, 14.85, cz), 'y', 0.75, 0.2, seg=8, rot=PI / 8))
    g.hull(GL, cyl((cx, 15.15, cz), 'y', 0.35, 0.4, seg=8, rot=PI / 8))
    for k in range(4):                                                # hazard feet
        a = PI / 4 + k * PI / 2
        g.ob(A, (cx + 2.55 * math.cos(a), 11.4, cz + 2.55 * math.sin(a)), (0.4, 0.15, 0.6), rot=(0, -a, 0))
    # spinning emitter: 4 prongs with glowing tips (ventilo1)
    for k in range(4):
        a = k * PI / 2
        ca, sa = math.cos(a), math.sin(a)
        g.taper('Gen1', (cx + 0.9 * ca, 13.05, cz + 0.9 * sa), (cx + 2.1 * ca, 14.3, cz + 2.1 * sa), 0.55, 0.4, 0.3, 0.3,
                up=(0, 1, 0))
        g.ob('Gen1N', (cx + 2.15 * ca, 14.45, cz + 2.15 * sa), (0.22, 0.22, 0.22), rot=(0, -a, 0))
    for k in range(8):                                                # rotating ring (8 segments)
        a0, a1 = k * PI / 4, (k + 1) * PI / 4
        pts = [(cx + r * math.cos(a), y, cz + r * math.sin(a)) for a in (a0, a1) for r in (1.5, 1.85) for y in (13.0, 13.25)]
        g.hull('Gen1N' if k % 2 == 0 else 'Gen1', pts)


def turbine(g):                   # clim2 / ventilo2 at (6.5, 11.25.., 0.5)
    cx, cz = 6.5, 0.5
    g.b(D, cx - 3.25, cx + 3.25, 11.25, 11.6, cz - 3.0, cz + 3.0)
    g.b(B2, cx - 3.0, cx + 3.0, 11.6, 12.8, cz - 2.75, cz + 2.75)
    g.vent('K', cz - 2.75, cx - 2.6, cx + 2.6, 11.75, 12.65, 3, fk=D, sk=B2, back=GL, d=0.15, fw=0.12)
    g.vent('F', cz + 2.75, cx - 2.6, cx + 2.6, 11.75, 12.65, 3, fk=D, sk=B2, back=GL, d=0.15, fw=0.12)
    g.b(A, cx - 3.1, cx + 3.1, 12.8, 13.0, cz - 2.85, cz + 2.85, flat=True)
    for k in range(8):                                                # guard ring (static, dark)
        a0, a1 = PI / 8 + k * PI / 4, PI / 8 + (k + 1) * PI / 4
        pts = [(cx + r * math.cos(a), y, cz + r * math.sin(a)) for a in (a0, a1) for r in (2.2, 2.55) for y in (13.0, 13.9)]
        g.hull(D, pts)
    g.hull(D, cyl((cx, 13.2, cz), 'y', 0.5, 0.4, seg=8, rot=PI / 8))
    # rotor: 4 blades + glowing hub (ventilo2)
    for k in range(4):
        a = k * PI / 2 + PI / 8
        ca, sa = math.cos(a), math.sin(a)
        g.ob('Gen2', (cx + 1.15 * ca, 13.45, cz + 1.15 * sa), (0.95, 0.06, 0.32), rot=(0.35, -a, 0))
    g.hull('Gen2N', cyl((cx, 13.5, cz), 'y', 0.42, 0.3, seg=8, rot=0))


# ============================================================ ANIMATED NEONS (sign strip, ceiling lights)
def neons(g):
    for i in range(7):
        x0 = -10.5 + i * 3.0
        g.b('SignN', x0 + 0.1, x0 + 2.9, 7.8, 8.2, -9.25, -9.0)
    for z, k in ((-3.75, 'Ceil1'), (0.25, 'Ceil2')):
        for i in range(4):
            x0 = -7.0 + i * 3.5
            g.b(k, x0 + 0.1, x0 + 3.4, 9.15, 9.3, z - 0.25, z + 0.25)


def build():
    p, g = make('CB')
    shell(g); console(g); wallscreen(g); batteries(g); shield_generator(g); turbine(g); neons(g)
    for n, (cx, cz, a) in enumerate(PODS, 1):
        s = len(p.pieces)
        pod(g, n)
        transform(p, lambda q, a=a, cx=cx, cz=cz: (lambda r: (r[0] + cx, r[1], r[2] + cz))(rotY(q, a)), s)
    return p


def realize_all():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obs = lib6.realize(build())
    tot = 0
    for o in obs:
        tot += len(o.data.polygons)
    print('TOTAL tris', tot, 'objects', len(obs))
    return obs


def bbox_studs(o):
    # lib2.P: roblox (x, y, z) -> blender (x, -z, y); undo and scale back to studs
    vs = [v.co for v in o.data.vertices]
    xs = [v.x / SC for v in vs]; ys = [v.z / SC for v in vs]; zs = [-v.y / SC for v in vs]
    mn = (min(xs), min(ys), min(zs)); mx = (max(xs), max(ys), max(zs))
    return [(a + b) / 2 for a, b in zip(mn, mx)], [b - a for a, b in zip(mn, mx)]


if __name__ == '__main__':
    import json
    obs = realize_all()
    out = os.path.join(HERE, 'out')
    meta = {}
    for o in obs:
        k = o['kind']
        c, s = bbox_studs(o)
        meta[o.name] = {'kind': k, 'studio': STUDIO[k], 'center': c, 'size': s, 'color': COLORS[k],
                        'neon': k in NEONS, 'tris': len(o.data.polygons)}
        print(o.name, len(o.data.polygons), [round(v, 2) for v in c], [round(v, 2) for v in s])
        o.data.materials.clear()
        m = bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k)
        o.data.materials.append(m)
    json.dump(meta, open(os.path.join(out, 'parts.json'), 'w'), indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'chargingbay.blend'))
    bpy.ops.object.select_all(action='SELECT')
    tag = sys.argv[-1] if sys.argv[-1].startswith('v') else 'v1'
    bpy.ops.export_scene.fbx(filepath=os.path.join(out, 'chargingbay_%s.fbx' % tag), use_selection=True,
                             object_types={'MESH'}, mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z',
                             axis_up='Y', apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False,
                             add_leaf_bones=False, use_custom_props=False, path_mode='STRIP')
