# BOBA — Cracked components (rank 6, tier 1), Supercharged core (Power Cell = boba cup battery with bunny ears)
# Read: milk-tea body, clear-white cup rims + dome lids, fat pink straws, dark tapioca pearls piled at the bottom
# of every cup, sealing film stripes, cute face. Tier 1: soft rounded build, a little neon.
import base
from base import D, A, G, LX
from tlib import *

THEME = {
    'name': 'boba', 'core': 'cell',
    'colors': {'Body': (0.88, 0.71, 0.53), 'Body2': (0.97, 0.96, 0.93), 'Body3': (1.00, 0.52, 0.70),
               'Body4': (0.17, 0.08, 0.10), 'Dark': (0.36, 0.27, 0.25), 'Ring1': (1.00, 0.52, 0.70)},
}
TEA, CUP, STRAW, PEARL = 'Body', 'Body2', 'Body3', 'Body4'


def pearls(g, x0, x1, y, z0, z1, n=4, r=0.09, rows=2, face_z=None):
    """pile of tapioca pearls (round-ish dark bricks) along x at height y on the front face z1"""
    for row in range(rows):
        k = n - row
        for i in range(k):
            x = x0 + (x1 - x0) * (i + 0.5 + row * 0.5) / n
            yy = y + r + row * r * 1.6
            g.vsphere(PEARL, (x, yy, z1), r, n=2)


def straw(g, a, b, w=0.16, kind=STRAW, cut=True):
    a, b = Vector(a), Vector(b)
    g.taper(kind, tuple(a), tuple(b), w, w, w, w)
    if cut:      # angled tip = dark hole
        d = (b - a).normalized()
        g.taper(D, tuple(b - d * 0.02), tuple(b + d * 0.02), w * 0.6, w * 0.6, w * 0.6, w * 0.6)


def cup(g, x, y0, y1, r0, r1, z, rz=None, face=True, lid=True, film=True):
    """clear cup (white rim + milk tea inside) from y0 to y1, radius r0 bottom -> r1 top, pearls inside"""
    rz = rz or r1
    g.vcone(TEA, (x, 0, z), r0, r1, y0, y1, n=3, zs=rz / r1)
    g.b(CUP, x - r1 - 0.04, x + r1 + 0.04, y1 - 0.10, y1, z - rz - 0.04, z + rz + 0.04)     # rim
    if film:
        g.b(CUP, x - r1 - 0.02, x + r1 + 0.02, y1 - 0.30, y1 - 0.22, z - rz - 0.02, z + rz + 0.02)
    if face:
        pearls(g, x - r0, x + r0, y0, z - rz, z + r0 * rz / r1 + 0.02, n=3, r=min(0.10, r0 * 0.30), rows=2)
    if lid:
        g.vsphere(CUP, (x, y1 + 0.02, z), (r1 * 0.90, r1 * 0.45, rz * 0.90), n=2)


def legs(p, g, R):
    def foot(g, R):
        g.b(CUP, LX - 0.66, LX + 0.66, 0.20, 0.36, -0.86, 1.18)                       # cup base
        g.b(TEA, LX - 0.60, LX + 0.60, 0.36, 0.76, -0.80, 1.12)
        for i, x in enumerate((-0.40, -0.12, 0.16, 0.44)):                           # pearls at the toe
            g.vsphere(PEARL, (LX + x, 0.50, 1.14), 0.12, n=2)
        g.b(CUP, LX - 0.64, LX + 0.64, 0.70, 0.80, -0.84, 1.16)
    base.legs(g, R, shell=TEA, plate=CUP, foot=foot, skip=('shinplate', 'kneecap'))
    # shin = boba cup: tea fill, white rim, sealing film band, pearls piled at the bottom front
    g.b(TEA, LX - 0.66, LX + 0.66, 1.10, 1.86, -0.64, 0.70)
    g.b(CUP, LX - 0.70, LX + 0.70, 1.76, 1.88, -0.68, 0.74)
    g.b(STRAW, LX - 0.70, LX + 0.70, 1.56, 1.62, -0.68, 0.74)                       # printed band
    for x in (-0.44, -0.14, 0.16, 0.46):
        g.vsphere(PEARL, (LX + x, 1.26, 0.74), 0.15, n=2)
    for x in (-0.30, 0.0, 0.30):
        g.vsphere(PEARL, (LX + x, 1.50, 0.74), 0.14, n=2)
    # knee = dome lid with straw stub
    g.vsphere(CUP, (LX, 2.00, 0.52), (0.46, 0.22, 0.40), n=2)
    straw(g, (LX + 0.10, 2.06, 0.60), (LX + 0.28, 2.40, 0.86), w=0.14)
    g.neon(R.at(1), 'F', 0.74, LX - 0.50, LX + 0.50, 1.66, 1.70)


def torso(p, g, R):
    base.torso(g, R, shell=TEA, chest=CUP, belly=TEA)
    # belly = cup bottom full of pearls
    g.b(CUP, -0.88, 0.88, 3.30, 3.40, 0.44, 0.62)
    for x in (-0.66, -0.33, 0.0, 0.33, 0.66):
        g.vsphere(PEARL, (x, 3.52, 0.56), 0.14, n=2)
    for x in (-0.50, -0.16, 0.18, 0.52):
        g.vsphere(PEARL, (x, 3.78, 0.54), 0.13, n=2)
    # big straw from the belt over the shoulder (diagonal sash)
    straw(g, (-1.10, 3.30, 0.72), (0.30, 6.10, 0.70), w=0.20, cut=False)
    g.b(CUP, -1.06, 1.06, 2.98, 3.08, -0.64, 0.68)                                   # cup rim belt


def head(p, g, R):
    base.neck(g, R)
    # head = boba cup (wider at the top) with a dome lid and a tall straw
    g.vcone(TEA, (0, 0, -0.02), 0.58, 0.88, 6.12, 7.40, n=4, zs=0.78)
    g.b(CUP, -0.90, 0.90, 7.32, 7.44, -0.74, 0.70)
    g.b(STRAW, -0.86, 0.86, 7.06, 7.14, -0.72, 0.68)                                 # printed band
    g.vsphere(CUP, (0, 7.50, -0.02), (0.80, 0.26, 0.66), n=2)
    g.b(CUP, -0.24, 0.24, 7.70, 7.80, -0.20, 0.20)
    straw(g, (0.26, 7.40, 0.10), (0.34, 7.96, 0.14), w=0.26, cut=False)
    straw(g, (0.34, 7.90, 0.14), (0.70, 8.12, 0.16), w=0.26)
    # pearls piled at the bottom of the face
    for sx in (-1, 1):                                                               # pearls peeking at the cup bottom corners
        g.vsphere(PEARL, (sx * 0.56, 6.26, 0.50), 0.14, n=2)
    # cute face: big round eyes with catch-lights + blush + tiny smile
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 0.12, sx * 0.50))
        g.b(D, x0 - 0.05, x1 + 0.05, 6.54, 6.98, 0.58, 0.63)
        g.b('Eyes', x0, x1, 6.58, 6.94, 0.60, 0.68)
        g.b(CUP, x0 + 0.04, x0 + 0.14, 6.80, 6.90, 0.68, 0.71)
        g.b(STRAW, sx * 0.64 - 0.10, sx * 0.64 + 0.10, 6.48, 6.56, 0.56, 0.64, flat=True)
    g.b(D, -0.12, 0.12, 6.46, 6.50, 0.58, 0.64)
    g.b(D, -0.16, -0.12, 6.50, 6.54, 0.58, 0.64); g.b(D, 0.12, 0.16, 6.50, 6.54, 0.58, 0.64)
    g.neon(R.at(1), 'S', 0.84, -0.30, 0.30, 7.18, 7.22, sym=True)


def arms(p, g, R):
    def fist(g, R):
        # paw = mini cup bottom with pearls
        g.b(TEA, 1.44, 2.74, 1.90, 2.72, -0.58, 0.58)
        g.b(CUP, 1.40, 2.78, 1.84, 1.96, -0.62, 0.62)
        for x in (1.70, 2.08, 2.46):
            g.vsphere(PEARL, (x, 2.10, 0.60), 0.12, n=2)
        g.b(CUP, 1.30, 1.44, 2.02, 2.52, -0.02, 0.46)
    base.arms(g, R, shell=TEA, gaunt=TEA, fist=fist, skip=('gauntside', 'gauntfront'))
    # forearm = takeaway cup with rim, film band and pearls on the outside
    g.b(CUP, 1.40, 2.78, 3.82, 3.94, -0.66, 0.66)
    g.b(STRAW, 1.42, 2.76, 3.40, 3.48, -0.64, 0.64)
    for z in (-0.32, 0.0, 0.32):
        g.vsphere(PEARL, (2.78, 3.08, z), 0.15, n=2)
    for z in (-0.16, 0.16):
        g.vsphere(PEARL, (2.78, 3.32, z), 0.14, n=2)
    for x in (1.74, 2.06, 2.38):
        g.vsphere(PEARL, (x, 3.08, 0.66), 0.15, n=2)
    straw(g, (2.30, 3.90, -0.30), (2.60, 4.60, -0.62), w=0.14)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=TEA, layers=1, skip=('front',))
    # pad = upturned dome lid with straw
    g.vsphere(CUP, (2.04, 6.44, 0.0), (0.86, 0.24, 0.76), n=2)
    g.b(STRAW, 1.22, 2.86, 6.22, 6.30, -0.78, 0.78)
    straw(g, (2.30, 6.50, -0.10), (2.90, 7.40, -0.30), w=0.22)
    for x in (1.60, 1.96, 2.32):
        g.vsphere(PEARL, (x, 5.86, 0.82), 0.15, n=2)


def reactor(p, g, R):
    base.reactor(g, R, shell=TEA)
    # back = big boba cup tank with pearls and a straw hose
    cup(g, 0.0, 3.70, 5.50, 0.56, 0.70, -1.40, rz=0.30, face=False, lid=True)
    for x in (-0.36, -0.12, 0.12, 0.36):
        g.vsphere(PEARL, (x, 3.86, -1.72), 0.12, n=2)
    for x in (-0.24, 0.0, 0.24):
        g.vsphere(PEARL, (x, 4.06, -1.72), 0.11, n=2)
    straw(g, (0.10, 5.50, -1.40), (0.44, 6.60, -1.60), w=0.20)
    g.neon(R.at(1), 'K', -1.72, -0.50, 0.50, 4.60, 4.64)


def bead_straw(g, a, b, w, n):
    """straw with pearls being sucked up along it"""
    straw(g, a, b, w)
    a, b = Vector(a), Vector(b)
    for i in range(n):
        c = a.lerp(b, 0.18 + 0.72 * i / max(1, n - 1))
        g.vsphere(PEARL, (c.x, c.y, c.z + w * 0.5 + 0.08), 0.15, n=2)


def wings(p, g, R):
    base.wing_root(g, R)
    z = -1.72
    cup(g, 1.30, 4.70, 5.70, 0.30, 0.40, -1.62, rz=0.30, face=False, lid=True, film=True)
    # three fat straws fanned out, pearls riding up each one
    bead_straw(g, (1.20, 5.90, -1.66), (2.70, 7.70, z), 0.26, 4)
    bead_straw(g, (1.30, 5.60, -1.66), (3.50, 6.30, z), 0.24, 4)
    bead_straw(g, (1.30, 5.20, -1.66), (3.30, 4.50, z), 0.22, 3)
    g.neon(R.at(1), 'K', z - 0.13, 1.40, 2.80, 6.00, 6.04)


def core(p, g, R):
    import corebase
    corebase.cell(g, R, body=TEA, skip=('handle', 'terminals'))
    # dome lid + straw + bunny ears (topper "lapin")
    g.vsphere(CUP, (0, 1.06, 0), (0.70, 0.22, 0.52), n=2)
    straw(g, (0.18, 1.10, 0.0), (0.40, 1.56, -0.10), w=0.16)
    for sx in (-1, 1):
        g.taper(CUP, (sx * 0.32, 1.10, 0.10), (sx * 0.46, 1.58, 0.10), 0.22, 0.10, 0.18, 0.08)
        g.taper(STRAW, (sx * 0.33, 1.18, 0.15), (sx * 0.45, 1.52, 0.15), 0.10, 0.04, 0.08, 0.04)
    for x in (-0.36, 0.0, 0.36):
        g.vsphere(PEARL, (x, -0.66, 0.60), 0.13, n=2)
    g.ring('Ring1', 1.20, 0.08, 0.10, n=16)
