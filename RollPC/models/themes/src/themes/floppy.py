# FLOPPY — Zero-Day components (rank 11, tier 1), Encrypted core (Cube vault with a floppy-disk heart)
# Read: 3.5" floppy disk — navy plastic shells with the chamfered corner, sliding SILVER metal shutter with window,
# white label with red stripe and scribbled lines, metal hub. Head = big upright disk with a pixel face on the label,
# shoulders = stacks of disks, back = disk drive with a disk half inserted, wings = fanned disks like a hand of cards.
import base
from base import D, A, G, LX
from tlib import *
from kitb import leg, arm, block_fist, octcol
from w3elib import cyl

THEME = {
    'name': 'floppy', 'core': 'cube',
    'colors': {'Body': (0.15, 0.27, 0.62), 'Body2': (0.80, 0.82, 0.87), 'Body3': (0.97, 0.97, 0.93),
               'Body4': (0.93, 0.24, 0.22), 'Dark': (0.07, 0.08, 0.12), 'Ring1': (0.80, 0.82, 0.87)},
}
NAV, SIL, LAB, RED = 'Body', 'Body2', 'Body3', 'Body4'


class Frame:
    """local frame for a disk: u right, v up, w out of the face"""
    def __init__(s, o, rot=(0, 0, 0), sc=1.0):
        s.o = Vector(o); s.M = Euler(rot, 'XYZ').to_matrix(); s.sc = sc

    def P(s, u, v, w):
        return tuple(s.o + s.M @ (Vector((u, v, w)) * s.sc))

    def box(s, g, kind, u0, u1, v0, v1, w0, w1, flat=False):
        g.hull(kind, [s.P(u, v, w) for u in (u0, u1) for v in (v0, v1) for w in (w0, w1)], flat=flat)

    def poly(s, g, kind, pts, w0, w1):
        g.hull(kind, [s.P(u, v, w) for (u, v) in pts for w in (w0, w1)])


def disk(g, o, rot=(0, 0, 0), sc=1.0, t=0.10, shell=NAV, both=False, face=None, lines=True):
    """3.5in floppy, 1 x 1 (x sc), centred at o, face +w (front). both: detail the back side too (hub)"""
    F = Frame(o, rot, sc)
    h = t / 2 / sc
    F.poly(g, shell, [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.42), (0.42, 0.5), (-0.5, 0.5)], -h, h)
    # shutter (top, metal) + window
    F.box(g, SIL, -0.30, 0.20, 0.12, 0.50, h, h + 0.025)
    F.box(g, D, -0.10, 0.08, 0.20, 0.44, h + 0.025, h + 0.035, flat=True)
    F.box(g, SIL, -0.30, 0.20, 0.12, 0.50, -h - 0.025, -h)
    # label
    F.box(g, LAB, -0.40, 0.40, -0.48, 0.04, h, h + 0.02, flat=True)
    F.box(g, RED, -0.40, 0.40, -0.04, 0.04, h + 0.02, h + 0.03, flat=True)
    if lines and not face:
        for v in (-0.16, -0.30):
            F.box(g, D, -0.32, 0.20 if v > -0.2 else 0.06, v, v + 0.025, h + 0.02, h + 0.03, flat=True)
    if face:
        face(F, h)
    F.box(g, D, -0.48, -0.40, -0.48, -0.40, h, h + 0.02, flat=True)                # write-protect hole
    F.box(g, D, 0.40, 0.48, -0.48, -0.40, h, h + 0.02, flat=True)
    # back hub
    F.box(g, SIL, -0.14, 0.14, -0.14, 0.14, -h - 0.025, -h)
    F.box(g, D, -0.04, 0.04, -0.06, 0.06, -h - 0.035, -h - 0.025, flat=True)
    return F


# ---------------------------------------------------------------------------------------------------------------
def legs(p, g, R):
    def shin(g, R):
        g.b(NAV, LX - 0.62, LX + 0.62, 1.10, 1.86, -0.60, 0.60)
        g.b(LAB, LX - 0.48, LX + 0.48, 1.14, 1.56, 0.60, 0.64, flat=True)           # label
        g.b(RED, LX - 0.48, LX + 0.48, 1.56, 1.62, 0.60, 0.66, flat=True)
        for y in (1.40, 1.26):
            g.b(D, LX - 0.38, LX + 0.20, y, y + 0.03, 0.64, 0.66, flat=True)
        g.b(SIL, LX - 0.40, LX + 0.30, 1.62, 1.86, 0.58, 0.68)                       # shutter
        g.b(D, LX - 0.14, LX + 0.06, 1.66, 1.84, 0.68, 0.70, flat=True)
        g.f(SIL, 'S', LX + 0.62, -0.40, 0.40, 1.20, 1.76, 0, 0.04)
        g.f(D, 'S', LX + 0.66, -0.10, 0.10, 1.40, 1.56, 0, 0.02, flat=True)
        g.neon(R.at(1), 'S', LX + 0.66, -0.36, 0.36, 1.24, 1.27, t=0.03)

    def foot(g, R):                                                                # disk-drive boot
        g.b(D, LX - 0.68, LX + 0.68, 0.0, 0.16, -0.94, 1.20)
        g.b(SIL, LX - 0.64, LX + 0.64, 0.16, 0.76, -0.84, 1.10)
        g.b(NAV, LX - 0.66, LX + 0.66, 0.50, 0.76, -0.86, 1.12)
        g.b(D, LX - 0.50, LX + 0.40, 0.30, 0.40, 1.10, 1.14, flat=True)               # insertion slot
        g.b(NAV, LX - 0.42, LX + 0.32, 0.36, 0.46, 1.06, 1.18)                       # disk half inserted
        g.b(D, LX + 0.46, LX + 0.58, 0.24, 0.36, 1.10, 1.16)                          # eject button
        g.b(G if R.at(1) else A, LX + 0.46, LX + 0.58, 0.40, 0.46, 1.10, 1.14)       # drive LED

    def thigh(g, R):
        g.b(LAB, LX - 0.40, LX + 0.40, 2.24, 2.56, 0.60, 0.63, flat=True)
        g.b(RED, LX - 0.40, LX + 0.40, 2.56, 2.62, 0.60, 0.64, flat=True)

    def knee(g, R):
        g.b(SIL, LX - 0.40, LX + 0.40, 1.80, 2.20, 0.46, 0.70)
        g.b(D, LX - 0.10, LX + 0.10, 1.86, 2.14, 0.70, 0.72)
    leg(g, R, thigh=NAV, shin=shin, foot=foot, knee=knee, thigh_deco=thigh)


def torso(p, g, R):
    base.torso(g, R, shell=NAV, chest=NAV, belly=LAB, skip=('pecs',))
    for sx in (-1, 1):                                                             # shutter pecs
        x0, x1 = sorted((sx * 0.72, sx * 1.42))
        g.b(SIL, x0, x1, 4.84, 5.66, 0.70, 0.82)
        g.b(D, (x0 + x1) / 2 - 0.12, (x0 + x1) / 2 + 0.12, 4.96, 5.54, 0.82, 0.84, flat=True)
        g.neon(R.at(1), 'F', 0.84, (x0 + x1) / 2 - 0.05, (x0 + x1) / 2 + 0.05, 5.02, 5.48, t=0.02)
    g.b(RED, -0.82, 0.82, 3.30, 3.36, -0.57, 0.60)
    for y in (3.50, 3.70):
        g.b(D, -0.40, 0.30, y, y + 0.03, 0.58, 0.60, flat=True)
    g.b(D, -1.16, -0.98, 5.58, 5.74, 0.70, 0.72, flat=True)                         # write-protect holes
    g.b(D, 0.98, 1.16, 5.58, 5.74, 0.70, 0.72, flat=True)


def head(p, g, R):
    base.neck(g, R)
    g.b(NAV, -0.72, 0.72, 6.14, 7.40, -0.56, 0.36)                                   # cartridge body
    def face(F, h):
        F.box(g, D, -0.30, -0.12, -0.32, -0.14, h + 0.02, h + 0.04, flat=True)      # pixel eyes on the label
        F.box(g, D, 0.12, 0.30, -0.32, -0.14, h + 0.02, h + 0.04, flat=True)
        F.box(g, 'Eyes', -0.26, -0.16, -0.26, -0.18, h + 0.04, h + 0.06)
        F.box(g, 'Eyes', 0.16, 0.26, -0.26, -0.18, h + 0.04, h + 0.06)
        F.box(g, D, -0.14, 0.14, -0.44, -0.40, h + 0.02, h + 0.04, flat=True)       # smile
        F.box(g, D, -0.20, -0.14, -0.40, -0.36, h + 0.02, h + 0.04, flat=True)
        F.box(g, D, 0.14, 0.20, -0.40, -0.36, h + 0.02, h + 0.04, flat=True)
    disk(g, (0.0, 6.92, 0.42), sc=1.56, t=0.14, face=face)
    g.b(SIL, -0.60, 0.60, 7.40, 7.52, -0.46, 0.26)
    # eject button antenna + read/write head
    g.b(D, 0.34, 0.50, 7.52, 7.80, -0.20, -0.04)
    g.b(SIL, 0.30, 0.54, 7.80, 7.92, -0.24, 0.0)
    g.b(G if R.at(1) else RED, 0.36, 0.48, 7.92, 7.98, -0.18, -0.06)
    g.f(SIL, 'S', 0.72, -0.40, 0.20, 6.40, 7.20, 0, 0.05); g.f(SIL, 'N', -0.72, -0.40, 0.20, 6.40, 7.20, 0, 0.05)
    g.neon(R.at(1), 'S', 0.77, -0.30, 0.10, 6.78, 6.82, t=0.02)
    g.vent('K', -0.56, -0.40, 0.40, 6.40, 7.00, 3, back=G if R.at(1) else D)


def arms(p, g, R):
    def fore(g, R):
        g.b(NAV, 1.44, 2.74, 2.84, 3.96, -0.62, 0.62)
        g.f(LAB, 'F', 0.62, 1.56, 2.62, 2.92, 3.50, 0, 0.03, flat=True)
        g.f(RED, 'F', 0.62, 1.56, 2.62, 3.50, 3.56, 0, 0.04, flat=True)
        g.b(D, 1.66, 2.30, 3.20, 3.23, 0.64, 0.66, flat=True)
        g.f(SIL, 'S', 2.74, -0.46, 0.30, 3.20, 3.90, 0, 0.08)                       # outer shutter
        g.f(D, 'S', 2.82, -0.20, 0.04, 3.30, 3.80, 0, 0.02, flat=True)
        g.neon(R.at(1), 'S', 2.84, -0.14, -0.02, 3.36, 3.74, t=0.02)
        g.b(SIL, 1.40, 2.78, 3.90, 3.96, -0.64, 0.64)

    def fist(g, R):
        block_fist(g, R, shell=NAV, knuckle=SIL, palm=D)
    arm(g, R, upper=NAV, fore=fore, fist=fist)


def shoulders(p, g, R):
    base.shoulders(g, R, shell=NAV, layers=1, skip=('crest',))
    # a stack of 3 disks lying flat, slightly fanned
    for i, (dy, ry, sh) in enumerate(((0.0, 0.10, NAV), (0.13, -0.14, RED), (0.26, 0.24, NAV))):
        disk(g, (2.06, 6.56 + dy, 0.0), rot=(-math.pi / 2, ry, 0), sc=1.30, t=0.12,
             shell=sh, lines=(i == 2))
    if R.at(1):
        g.b(SIL, 1.30, 2.84, 5.94, 6.04, 0.76, 0.82)


def reactor(p, g, R):
    base.reactor(g, R, shell=SIL)
    zb = -1.40
    g.b(D, -0.70, 0.70, 4.70, 4.84, zb - 0.06, zb)                                   # drive slot
    disk(g, (0.0, 5.10, zb - 0.06 - 0.02), rot=(0, 0, 0), sc=1.18, t=0.10)             # half inserted disk (upright)
    g.b(D, 0.46, 0.66, 3.90, 4.04, zb - 0.06, zb)                                     # eject button
    g.b(G if R.at(1) else RED, -0.66, -0.50, 3.92, 4.02, zb - 0.06, zb)              # busy LED
    g.vent('K', zb, -0.40, 0.30, 3.80, 4.50, 3, back=D)
    g.b(NAV, -0.92, 0.92, 3.62, 3.74, -1.44, -0.96)


def wings(p, g, R):
    base.wing_root(g, R)
    g.b(SIL, 0.88, 1.30, 5.30, 6.10, -1.80, -1.50)
    # hand of cards: fanned disks in the XY plane, face -Z (seen from behind)
    for i, (ang, rr, sh) in enumerate(((0.95, 1.55, NAV), (0.45, 1.70, RED), (-0.05, 1.70, NAV), (-0.55, 1.45, NAV))):
        if i == 3 and not R.at(1): continue
        c = (1.0 + rr * math.cos(ang), 5.70 + rr * math.sin(ang), -1.70 - i * 0.06)
        disk(g, c, rot=(0, math.pi, -ang + 0.3), sc=1.05 if i != 1 else 1.15, t=0.08, shell=sh)
    g.st(SIL, (1.10, 5.70, -1.66), (2.20, 6.60, -1.66), 0.12, 0.06)


def core(p, g, R):
    import corebase
    def heart(g, R):
        Fh = disk(g, (0.0, 0.02, 0.0), rot=(0, 0.4, math.pi / 4), sc=0.86, t=0.12)
        g.b('Glow', -0.06, 0.06, -0.06, 0.10, -0.12, 0.12)
    corebase.cube(g, R, body=NAV, heart=heart)
