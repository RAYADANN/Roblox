# grafting.py - the GRAFTING STATION (Roll A Plant!), replaces the robot Fuse Machine / Fusion Forge.
# Same 37 piece names and the same rig as ReplicatedStorage.Shared.Data.FuseMachineMaillages (objet `fuseMachine`):
# pivots, parents and FuseMachineAnims are unchanged, so every piece is built AROUND its old pivot.
# Gabarit studs: origin = machine foot centre, +Y up, +Z = FRONT (towards the player / the floor ring `anneau`).
#   socle (root, Box collision)  potting-bench deck 18 x 14.25 + back greenhouse cabinet, clay-tile roof, watering
#                                globe, pot stack, misting arms (eventG/eventD fx points), hoses/vines, pump body
#   socle_Neon                   greenhouse windows, globe water, misting-nozzle tips, spilled glowing seeds
#   ventiloG/D (+_Neon)          wooden cog wheels (spin about Z at (+-3, 4.5)), glowing flower hubs
#   ram1-3 (+_Neon)              seedling trays; the sprouts glow one by one as plants are deposited (gauge)
#   dock1-3 (+_Neon)             input clay planters (plants stand at the dock anchors), glowing graft strips
#   pince1-3                     leaf clamps (hinge at the old clamp pivots)
#   plateforme (+_Neon)          the big glowing central pot (output, `sortie` anchor on its soil)
#   plaque                       wooden pot lid (hinge at its back edge z = 1)
#   levier (+_Neon)              water-pump handle with a glowing berry knob
#   ecran                        sunflower sign with a dark face panel; visage_* = 8 neon faces on it
#   anneau (+_Neon)              stepping-stone floor ring with a glowing petal ring
import math
from glib import G, octo, hring, disc, discx, leaf, pix, flower, cylx
import gearlib

W2, W, PL, CL, CL2, SO = 'Wood2', 'Wood', 'Plank', 'Clay', 'Clay2', 'Soil'
GL = 'Glow'


def rect_ring(s, kind, x0, x1, z0, z1, y0, y1, w):
    s.b(kind, x0, x1, y0, y1, z0, z0 + w); s.b(kind, x0, x1, y0, y1, z1 - w, z1)
    s.b(kind, x0, x0 + w, y0, y1, z0 + w, z1 - w); s.b(kind, x1 - w, x1, y0, y1, z0 + w, z1 - w)


def planter(s, x0, x1, z0, z1, glow_face, deco_face):
    """input clay planter, x0..x1 / z0..z1, y 0.95..2.3; glow strip on glow_face ('S' +X, 'N' -X, 'F' +Z)"""
    s.b(CL, x0 + 0.15, x1 - 0.15, 0.95, 2.0, z0 + 0.12, z1 - 0.12)                    # body
    rect_ring(s, CL2, x0, x1, z0, z1, 1.95, 2.3, 0.28)                                 # rim
    s.b(SO, x0 + 0.28, x1 - 0.28, 1.95, 2.17, z0 + 0.28, z1 - 0.28)                    # soil
    s.b(CL2, x0 + 0.1, x1 - 0.1, 0.95, 1.12, z0 + 0.05, z1 - 0.05)                     # foot band
    for (u, v) in ((x0 + 0.5, z0 + 0.45), (x1 - 0.45, z1 - 0.5)):                       # soil clods
        s.b('Leaf2', u - 0.12, u + 0.12, 2.15, 2.24, v - 0.12, v + 0.12)
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    if glow_face == 'S':
        s.f(GL, 'S', x1 - 0.12, z0 + 0.7, z1 - 0.7, 1.55, 1.78, 0, 0.16)
        s.f('Cream', 'S', x1 - 0.12, z0 + 0.35, z0 + 0.6, 1.3, 1.85, 0, 0.1)
        s.f('Cream', 'S', x1 - 0.12, z1 - 0.6, z1 - 0.35, 1.3, 1.85, 0, 0.1)
    elif glow_face == 'N':
        s.f(GL, 'N', x0 + 0.12, z0 + 0.7, z1 - 0.7, 1.55, 1.78, 0, 0.16)
        s.f('Cream', 'N', x0 + 0.12, z0 + 0.35, z0 + 0.6, 1.3, 1.85, 0, 0.1)
        s.f('Cream', 'N', x0 + 0.12, z1 - 0.6, z1 - 0.35, 1.3, 1.85, 0, 0.1)
    else:
        s.f(GL, 'F', z1 - 0.12, x0 + 0.7, x1 - 0.7, 1.55, 1.78, 0, 0.16)
        s.f('Cream', 'F', z1 - 0.12, x0 + 0.35, x0 + 0.6, 1.3, 1.85, 0, 0.1)
        s.f('Cream', 'F', z1 - 0.12, x1 - 0.6, x1 - 0.35, 1.3, 1.85, 0, 0.1)
    # leaf emblem on the outer face
    if deco_face == 'N':
        leaf(s, 'Leaf', (x0 + 0.1, 1.25, cz - 0.6), (x0 + 0.1, 1.75, cz + 0.6), 0.5, 0.12, up=(1, 0, 0))
        leaf(s, 'Leaf2', (x0 + 0.06, 1.25, cz - 0.6), (x0 + 0.06, 1.75, cz + 0.6), 0.1, 0.12, up=(1, 0, 0))
    elif deco_face == 'S':
        leaf(s, 'Leaf', (x1 - 0.1, 1.25, cz - 0.6), (x1 - 0.1, 1.75, cz + 0.6), 0.5, 0.12, up=(1, 0, 0))
        leaf(s, 'Leaf2', (x1 - 0.06, 1.25, cz - 0.6), (x1 - 0.06, 1.75, cz + 0.6), 0.1, 0.12, up=(1, 0, 0))
    else:
        leaf(s, 'Leaf', (cx - 0.6, 1.25, z0 + 0.1), (cx + 0.6, 1.75, z0 + 0.1), 0.5, 0.12, up=(0, 0, 1))
    # graft tag stake in a corner
    tx, tz = (x0 + 0.55, z1 - 0.55) if glow_face != 'N' else (x1 - 0.55, z1 - 0.55)
    s.b(W2, tx - 0.05, tx + 0.05, 2.1, 2.9, tz - 0.05, tz + 0.05)
    s.b('Cream', tx - 0.22, tx + 0.22, 2.55, 2.85, tz - 0.04, tz + 0.04)
    s.b('Leaf2', tx - 0.16, tx + 0.16, 2.66, 2.72, tz + 0.04, tz + 0.06)


def wheel(s, cx, cy=4.5):
    """wooden cog wheel facing +Z (z -4.98..-4.55), spins about Z through (cx, cy)"""
    s.ring_xy(W, cx, cy, 1.35, 1.85, -4.98, -4.6, n=10)
    s.ring_xy(PL, cx, cy, 1.38, 1.62, -4.6, -4.56, n=10)
    for i in range(10):
        a = 2 * math.pi * i / 10
        s.ob(W2, (cx + 1.98 * math.cos(a), cy + 1.98 * math.sin(a), -4.79), (0.17, 0.2, 0.17), rot=(0, 0, a))
    for i in range(5):
        a = math.pi / 2 + 2 * math.pi * i / 5
        s.ob(W, (cx + 0.9 * math.cos(a), cy + 0.9 * math.sin(a), -4.78), (0.55, 0.15, 0.16), rot=(0, 0, a))
        s.ob('Brass', (cx + 1.6 * math.cos(a), cy + 1.6 * math.sin(a), -4.55), (0.07, 0.07, 0.03), rot=(0, 0, a))
    disc(s, 'Brass', cx, cy, 0.48, -4.96, -4.58, n=10)
    # glowing flower hub
    disc(s, GL, cx, cy, 0.24, -4.58, -4.5, n=10)
    for i in range(5):
        a = math.pi / 2 + math.pi / 5 + 2 * math.pi * i / 5
        leaf(s, GL, (cx + 0.3 * math.cos(a), cy + 0.3 * math.sin(a), -4.56),
             (cx + 0.78 * math.cos(a), cy + 0.78 * math.sin(a), -4.56), 0.34, 0.05, up=(0, 0, 1))


def tray(s, x0, x1):
    s.b(W2, x0, x1, 0.95, 1.5, 6.0, 6.85)
    s.b(PL, x0 - 0.05, x1 + 0.05, 1.42, 1.52, 5.95, 6.9)
    s.b(SO, x0 + 0.12, x1 - 0.12, 1.5, 1.57, 6.12, 6.73)
    for i in range(3):
        x = x0 + (x1 - x0) * (i + 0.5) / 3
        s.b('Leaf2', x - 0.04, x + 0.04, 1.55, 1.98, 6.4, 6.48)
        leaf(s, GL, (x, 1.95, 6.44), (x + 0.34, 2.22, 6.44), 0.2, 0.06, up=(0, 0, 1))
        leaf(s, GL, (x, 1.95, 6.44), (x - 0.34, 2.22, 6.44), 0.2, 0.06, up=(0, 0, 1))
    s.f('Cream', 'F', 6.85, x0 + 0.2, x0 + 0.75, 1.05, 1.35, 0, 0.04, flat=True)


def build():
    gearlib.STUDS_PER_STUD = 1.0            # machine scale: one stud per stud
    g = G('fuseMachine', 'Grafting Station', 'legendary', glow='#3BE8FF')
    g.cols['Screen'] = gearlib.hexrgb('#1D2A21')

    # ------------------------------------------------------------------ SOCLE (root)
    s = g.part('socle')
    s.b(W2, -9.0, 9.0, 0.0, 0.45, -7.25, 6.9)                                           # deck base
    z = -7.15; k = 0
    while z < 6.8:                                                                       # planks
        z1 = min(z + 1.5, 6.85)
        s.b(PL if k % 2 else W, -8.9, 8.9, 0.45, 0.95, z, z1)
        z = z1 + 0.1; k += 1
    s.b(W2, -9.05, 9.05, 0.25, 0.8, 6.85, 7.05)                                          # front nosing
    s.rivets('Brass', 'F', 7.05, -8.6, 8.6, 0.52, 12, sz=0.14, t=0.04)
    for sx in (-1, 1):                                                                   # side skirts
        s.f(W2, 'S' if sx > 0 else 'N', 9.0 * sx, -7.2, 6.8, 0.1, 0.7, 0, 0.06)
    # back greenhouse cabinet
    s.b(W, -5.6, 5.6, 0.95, 7.0, -7.2, -5.0)
    s.b(W2, -5.9, 5.9, 0.95, 1.35, -7.35, -4.88)                                         # bottom beam
    s.b(W2, -5.9, 5.9, 7.0, 7.5, -7.35, -4.88)                                           # top beam
    s.b(W, -5.6, 5.6, 7.5, 8.4, -7.2, -5.0)
    for sx in (-1, 1):
        x0, x1 = sorted((5.2 * sx, 5.9 * sx))
        s.b(W2, x0, x1, 0.95, 8.5, -5.4, -4.88)                                         # front posts
        s.b(W2, x0, x1, 0.95, 8.5, -7.4, -6.9)                                          # back posts
        xs = 5.62 * sx
        s.b('Glass', min(xs, xs + 0.06 * sx), max(xs, xs + 0.06 * sx), 1.6, 6.6, -6.85, -5.45)   # side glass
        s.b(W2, min(xs, xs + 0.1 * sx), max(xs, xs + 0.1 * sx), 4.0, 4.2, -6.9, -5.4)
    s.b(W2, -0.45, 0.45, 1.35, 7.0, -5.2, -4.88)                                        # centre post
    for x in (-4.1, -2.2, 2.2, 4.1):                                                     # board seams (outside wheels)
        pass
    # tools on the centre post
    s.b('Steel', -0.22, 0.22, 4.9, 5.5, -4.88, -4.8)                                     # trowel blade
    s.b(W2, -0.07, 0.07, 5.5, 6.3, -4.86, -4.78)
    s.b('Brass', -0.12, 0.12, 6.3, 6.42, -4.88, -4.76)
    s.b('Brass', -0.1, 0.1, 3.5, 3.62, -4.88, -4.74)                                     # hose hook
    hring(s, 'Leaf2', 0, -4.62, 0.28, 0.42, 2.6, 2.75, n=8)                              # coiled hose
    hring(s, 'Moss', 0, -4.62, 0.3, 0.44, 2.75, 2.9, n=8)
    # greenhouse window band (glow) + muntins
    for (x0, x1) in ((-5.05, -3.05), (-2.65, -0.6), (0.6, 2.65), (3.05, 5.05)):
        s.b(GL, x0, x1, 7.62, 8.25, -5.02, -4.95)
        s.b(W2, (x0 + x1) / 2 - 0.05, (x0 + x1) / 2 + 0.05, 7.6, 8.27, -4.95, -4.9)
    s.b(W2, -5.2, 5.2, 8.25, 8.4, -5.05, -4.9)
    # clay-tile roof (kept behind the sign, z <= -5.05)
    s.b(CL2, -6.25, 6.25, 8.4, 8.78, -7.65, -5.05)
    s.b(CL, -4.95, 4.95, 8.78, 9.18, -7.55, -5.1)
    s.b(CL2, -3.65, 3.65, 9.18, 9.58, -7.45, -5.15)
    s.b(CL, -2.35, 2.35, 9.58, 9.98, -7.35, -5.2)
    s.b(W2, -1.05, 1.05, 9.98, 10.3, -7.35, -5.2)
    for x in (-5.6, -4.3, -3.0, 3.0, 4.3, 5.6):                                          # tile ridges
        s.b(CL, x - 0.1, x + 0.1, 8.42, 8.82, -7.7, -5.08)
    s.b(W2, -0.3, 0.3, 8.4, 12.0, -5.62, -5.06)                                          # sign mast
    s.b(W2, -1.6, 1.6, 11.0, 11.3, -5.62, -5.06)
    # watering globe (back left)
    gx, gz = -7.3, -5.6
    octo(s, 'Stone', gx, gz, 1.0, 0.95, 2.55)
    octo(s, 'Stone2', gx, gz, 1.18, 2.55, 2.82)
    octo(s, 'Stone2', gx, gz, 1.12, 0.95, 1.2)
    for i, (r, y0, y1, kd) in enumerate(((0.95, 2.82, 3.2, GL), (1.38, 3.2, 3.85, GL), (1.5, 3.85, 4.55, 'Glass'),
                                           (1.38, 4.55, 5.2, 'Glass'), (0.95, 5.2, 5.6, 'Glass'))):
        octo(s, kd, gx, gz, r, y0, y1, n=10)
    hring(s, 'Brass', gx, gz, 1.36, 1.56, 3.78, 3.92, n=10)
    octo(s, 'Brass', gx, gz, 0.6, 5.6, 5.9)
    octo(s, 'Brass', gx, gz, 0.4, 5.9, 6.15)
    s.b('Leaf2', gx - 0.05, gx + 0.05, 6.15, 6.7, gz - 0.05, gz + 0.05)                  # sprout on top
    leaf(s, 'Leaf', (gx, 6.6, gz), (gx + 0.55, 6.95, gz), 0.32, 0.08, up=(0, 0, 1))
    leaf(s, 'Leaf', (gx, 6.6, gz), (gx - 0.5, 7.0, gz), 0.32, 0.08, up=(0, 0, 1))
    for (x, y) in ((-0.5, 4.2), (0.35, 4.75), (0.6, 3.95)):                                # bubbles in the glass
        s.b('White', gx + x - 0.1, gx + x + 0.1, y - 0.1, y + 0.1, gz + 1.38, gz + 1.5)
    # clay pot stack + watering can (back right)
    px, pz = 7.25, -5.7
    octo(s, CL2, px, pz, 1.0, 0.95, 1.25)
    octo(s, CL, px, pz, 1.15, 1.25, 2.1)
    octo(s, CL2, px, pz, 1.3, 2.1, 2.4)
    octo(s, CL, px + 0.1, pz + 0.05, 1.0, 2.4, 3.1)
    octo(s, CL2, px + 0.1, pz + 0.05, 1.15, 3.1, 3.35)
    octo(s, 'Teal', px, pz, 0.62, 3.35, 4.35, n=8)                                       # watering can
    hring(s, 'Teal2', px, pz, 0.58, 0.7, 3.6, 3.72)
    s.b('Teal2', px - 0.08, px + 0.08, 4.35, 4.95, pz - 0.45, pz - 0.3)
    s.b('Teal2', px - 0.08, px + 0.08, 4.85, 4.98, pz - 0.45, pz + 0.45)
    s.b('Teal2', px - 0.08, px + 0.08, 4.35, 4.95, pz + 0.3, pz + 0.45)
    s.taper('Teal', (px - 0.5, 3.6, pz + 0.1), (px - 1.35, 4.5, pz + 0.3), 0.22, 0.22, 0.16, 0.16, up=(0, 0, 1))
    disc(s, 'Brass', px - 1.4, 4.56, 0.2, pz + 0.18, pz + 0.42, n=8)
    # misting arms: nozzles at the eventG / eventD fx points (+-3.875, 6.125, 1.625), spraying +Z
    for sx in (-1, 1):
        x = 3.875 * sx
        s.b('Teal', x - 0.16, x + 0.16, 7.2, 7.52, -4.9, 1.1)
        s.b('Brass', x - 0.22, x + 0.22, 7.14, 7.58, -4.95, -4.7)
        s.b('Brass', x - 0.22, x + 0.22, 7.14, 7.58, -1.5, -1.3)
        s.b('Teal', x - 0.16, x + 0.16, 6.0, 7.2, 0.8, 1.12)
        s.b('Brass', x - 0.2, x + 0.2, 6.0, 6.25, 0.76, 1.16)
        s.b('Teal', x - 0.14, x + 0.14, 5.99, 6.26, 1.12, 1.42)
        disc(s, 'Brass', x, 6.125, 0.36, 1.42, 1.62, n=10)
        disc(s, GL, x, 6.125, 0.22, 1.62, 1.68, n=10)
        for i in range(6):
            a = 2 * math.pi * i / 6
            s.b('Dark', x + 0.27 * math.cos(a) - 0.035, x + 0.27 * math.cos(a) + 0.035,
                6.125 + 0.27 * math.sin(a) - 0.035, 6.125 + 0.27 * math.sin(a) + 0.035, 1.62, 1.65)
    # hoses / graft vines on the deck, docks -> big pot
    s.chain('Leaf2', [(-6.3, 1.12, -4.35), (-4.6, 1.12, -2.6), (-2.7, 1.12, -0.25), (-1.75, 1.12, 1.3)], 0.16, 0.16,
            step=0.3, kinds=['Leaf2', 'Moss'])
    s.chain('Vine', [(6.3, 1.12, -4.35), (4.6, 1.12, -2.6), (2.7, 1.12, -0.25), (1.75, 1.12, 1.3)], 0.15, 0.15,
            step=0.3, kinds=['Vine', 'Leaf2'])
    for (x, zz, a) in ((-4.0, -2.2, 0.9), (-2.3, 0.2, -0.6), (4.0, -2.2, 2.2), (2.3, 0.2, 3.6)):
        leaf(s, 'Leaf', (x, 1.2, zz), (x + 0.6 * math.cos(a), 1.22, zz + 0.6 * math.sin(a)), 0.35, 0.06, up=(0, 1, 0))
    s.chain('Vine', [(0.0, 1.12, -0.7), (0.15, 1.12, 0.2), (0.0, 1.12, 1.0)], 0.13, 0.13, step=0.26)
    for sx in (-1, 1):
        s.chain('Vine', [(3.7 * sx, 1.12, 3.0), (2.9 * sx, 1.12, 3.15), (2.05 * sx, 1.12, 3.0)], 0.13, 0.13, step=0.26)
    # pump body for the lever (pivot 3.125, 2.0, 5.125)
    octo(s, 'Iron', 3.125, 5.125, 0.52, 0.95, 2.25, n=8)
    hring(s, 'Brass', 3.125, 5.125, 0.5, 0.6, 1.55, 1.7)
    octo(s, 'Iron', 3.125, 5.125, 0.38, 2.25, 2.4, n=8)
    s.b('Iron', 3.6, 4.25, 1.85, 2.08, 5.0, 5.25)
    s.b('Iron', 4.12, 4.28, 1.55, 2.08, 5.0, 5.25)
    s.b(GL, 4.14, 4.26, 1.45, 1.55, 5.06, 5.19)                                          # drip
    # seed sack (front left) with spilled glowing seeds
    octo(s, 'Burlap', -7.6, 5.4, 0.85, 0.95, 2.2, n=8)
    octo(s, 'Burlap', -7.6, 5.4, 0.6, 2.2, 2.6, n=8)
    hring(s, 'Twine', -7.6, 5.4, 0.55, 0.68, 2.25, 2.38)
    s.b(SO, -7.15, -6.95, 2.6, 2.72, 5.2, 5.6)
    for (x, zz) in ((-6.6, 6.2), (-6.3, 5.8), (-6.85, 6.55), (-6.1, 6.45)):
        s.b(GL, x - 0.08, x + 0.08, 0.95, 1.06, zz - 0.08, zz + 0.08)
    # crate with sprouts (front right)
    s.b(W, 6.6, 8.4, 0.95, 1.95, 4.9, 6.5)
    s.b(W2, 6.55, 8.45, 1.85, 2.0, 4.85, 6.55)
    s.b(W2, 6.55, 8.45, 1.3, 1.4, 6.5, 6.56)
    s.b(SO, 6.75, 8.25, 1.95, 2.05, 5.05, 6.35)
    for (x, zz) in ((7.1, 5.4), (7.9, 5.9), (7.4, 6.1)):
        s.b('Leaf2', x - 0.04, x + 0.04, 2.0, 2.4, zz - 0.04, zz + 0.04)
        leaf(s, 'Leaf', (x, 2.35, zz), (x + 0.3, 2.6, zz), 0.2, 0.05)
        leaf(s, 'Leaf', (x, 2.35, zz), (x - 0.3, 2.6, zz), 0.2, 0.05)

    # ------------------------------------------------------------------ VENTILOS = wooden cog wheels
    vg = g.part('ventiloG'); wheel(vg, -3.0)
    vd = g.part('ventiloD'); wheel(vd, 3.0)

    # ------------------------------------------------------------------ DOCKS (input planters)
    d1 = g.part('dock1'); planter(d1, -7.75, -3.75, 1.5, 4.5, 'S', 'N')
    d2 = g.part('dock2'); planter(d2, -1.5, 1.5, -4.75, -0.75, 'F', 'K')
    d3 = g.part('dock3'); planter(d3, 3.75, 7.75, 1.5, 4.5, 'N', 'S')

    # ------------------------------------------------------------------ PINCES = leaf clamps
    for name, x in (('pince1', -4.25), ('pince3', 4.25)):
        p = g.part(name)
        p.b(W2, x - 0.2, x + 0.2, 1.72, 2.05, 2.55, 3.45)
        leaf(p, 'Leaf', (x, 1.85, 3.0), (x, 4.05, 3.0), 2.5, 0.26, up=(1, 0, 0), mid=0.42)
        leaf(p, 'Leaf2', (x, 1.85, 3.0), (x, 3.95, 3.0), 0.3, 0.36, up=(1, 0, 0), mid=0.4)
        for (yy, dz) in ((2.45, 1), (2.45, -1), (3.0, 1), (3.0, -1)):
            leaf(p, 'Leaf2', (x, yy, 3.0), (x, yy + 0.45, 3.0 + 0.85 * dz), 0.12, 0.32, up=(1, 0, 0))
        p.b('Moss', x - 0.16, x + 0.16, 3.6, 3.75, 2.85, 3.15)
    p = g.part('pince2')
    p.b(W2, -0.45, 0.45, 1.72, 2.05, -1.45, -1.05)
    leaf(p, 'Leaf', (0, 1.85, -1.25), (0, 4.05, -1.25), 2.5, 0.26, up=(0, 0, 1), mid=0.42)
    leaf(p, 'Leaf2', (0, 1.85, -1.25), (0, 3.95, -1.25), 0.3, 0.36, up=(0, 0, 1), mid=0.4)
    for (yy, dx) in ((2.45, 1), (2.45, -1), (3.0, 1), (3.0, -1)):
        leaf(p, 'Leaf2', (0, yy, -1.25), (0.85 * dx, yy + 0.45, -1.25), 0.12, 0.32, up=(0, 0, 1))
    p.b('Moss', -0.15, 0.15, 3.6, 3.75, -1.41, -1.09)

    # ------------------------------------------------------------------ PLATEFORME = big glowing pot
    p = g.part('plateforme')
    octo(p, CL2, 0, 3, 1.45, 0.3, 0.7, n=10)
    octo(p, CL, 0, 3, 1.55, 0.7, 1.3, n=10)
    octo(p, CL, 0, 3, 1.75, 1.3, 1.88, n=10)
    hring(p, CL2, 0, 3, 1.55, 2.05, 1.88, 2.25, n=10)
    octo(p, SO, 0, 3, 1.62, 1.88, 2.1, n=10)
    hring(p, 'Cream', 0, 3, 1.5, 1.62, 0.95, 1.1, n=10)
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        c = (1.58 * math.cos(a), 1.03, 3 + 1.58 * math.sin(a))
        p.ob('Leaf', c, (0.09, 0.06, 0.09), rot=(0, -a, 0))
    hring(p, GL, 0, 3, 1.7, 1.86, 1.45, 1.62, n=10)
    octo(p, GL, 0, 3, 0.95, 2.1, 2.16, n=10)
    for i in range(5):
        a = 2 * math.pi * i / 5
        p.b(GL, 1.25 * math.cos(a) - 0.07, 1.25 * math.cos(a) + 0.07, 2.1, 2.18,
            3 + 1.25 * math.sin(a) - 0.07, 3 + 1.25 * math.sin(a) + 0.07)

    # ------------------------------------------------------------------ PLAQUE = pot lid (hinge z = 1)
    p = g.part('plaque')
    octo(p, W, 0, 3.08, 2.12, 2.27, 2.52, n=10)
    octo(p, PL, 0, 3.08, 1.72, 2.52, 2.64, n=10)
    for x in (-0.75, 0.0, 0.75):
        p.b(W2, x - 0.04, x + 0.04, 2.64, 2.67, 1.6, 4.55)
    p.b('Brass', -0.65, 0.65, 2.22, 2.6, 0.92, 1.18)
    p.b('Leaf2', -0.06, 0.06, 2.64, 2.95, 3.02, 3.14)
    octo(p, 'Pink', 0, 3.08, 0.22, 2.95, 3.2, n=6)
    leaf(p, 'Leaf', (0, 2.85, 3.08), (0.42, 2.9, 3.4), 0.22, 0.05, up=(0, 1, 0))
    p.b('Brass', -0.3, 0.3, 2.45, 2.62, 5.05, 5.22)

    # ------------------------------------------------------------------ RAM = seedling trays
    for name, (x0, x1) in (('ram1', (-4.5, -2.0)), ('ram2', (-1.25, 1.25)), ('ram3', (2.0, 4.5))):
        tray(g.part(name), x0, x1)

    # ------------------------------------------------------------------ LEVIER = pump handle
    p = g.part('levier')
    p.taper(W2, (3.125, 2.05, 5.12), (3.125, 6.45, 5.98), 0.34, 0.34, 0.28, 0.28, up=(1, 0, 0))
    for t in (0.3, 0.7):
        c = (3.125, 2.05 + 4.4 * t, 5.12 + 0.86 * t)
        p.ob('Brass', c, (0.21, 0.07, 0.21), rot=(-math.atan2(0.86, 4.4), 0, 0))
    cylx(p, 'Brass', (3.125, 2.05, 5.125), 0.2, 0.62, seg=8)
    for (r, y0, y1) in ((0.26, 6.5, 6.62), (0.4, 6.62, 7.1), (0.28, 7.1, 7.22)):
        octo(p, GL, 3.125, 6.125, r, y0, y1, n=8)
    leaf(p, 'Leaf', (3.125, 7.18, 6.1), (3.45, 7.45, 6.3), 0.25, 0.05, up=(0, 1, 0))
    p.b('Leaf2', 3.09, 3.16, 7.18, 7.35, 6.08, 6.15)

    # ------------------------------------------------------------------ ECRAN = sunflower sign
    e = g.part('ecran')
    cy = 10.5
    disc(e, 'Brown', 0, cy, 3.8, -5.0, -4.45, n=16, sy=0.69)                              # seed-head board
    disc(e, 'Screen', 0, cy, 3.45, -4.45, -4.125, n=16, sy=0.665)                         # face panel
    n = 16
    for i in range(n):                                                                    # brown rim (seed ring)
        a0 = 2 * math.pi * i / n; a1 = 2 * math.pi * (i + 1) / n
        q = [(r * math.cos(a), cy + r * ry * math.sin(a)) for a in (a0, a1) for (r, ry) in ((3.42, 0.67), (3.9, 0.69))]
        e.hull('Brown' if i % 2 else 'Soil', [(u, v, zz) for (u, v) in q for zz in (-4.45, -3.82)])
    for i in range(n):                                                                    # seed dots on the rim
        a = 2 * math.pi * (i + 0.5) / n
        x, y = 3.66 * math.cos(a), cy + 3.66 * 0.68 * math.sin(a)
        e.b('Yel2', x - 0.07, x + 0.07, y - 0.07, y + 0.07, -3.82, -3.78)
    for i in range(14):                                                                   # sunflower petals
        a = math.pi / 2 + 2 * math.pi * i / 14
        b0 = (3.3 * math.cos(a), cy + 2.25 * math.sin(a), -4.72)
        b1 = (5.0 * math.cos(a), cy + 3.45 * math.sin(a), -4.72)
        leaf(e, 'Yel' if i % 2 else 'Yel2', b0, b1, 1.45, 0.34, up=(0, 0, 1), mid=0.4)
    leaf(e, 'Leaf', (-0.6, 7.6, -4.82), (-2.9, 6.9, -4.82), 1.0, 0.26, up=(0, 0, 1))      # leaves on the stem
    leaf(e, 'Leaf', (0.6, 7.6, -4.82), (2.9, 6.9, -4.82), 1.0, 0.26, up=(0, 0, 1))
    e.b('Leaf2', -0.2, 0.2, 7.0, 7.9, -4.95, -4.7)

    # ------------------------------------------------------------------ VISAGES (8 neon faces, z -4.12..-3.94)
    FACES = {
        'neutre': (10.375, ['..................', '...###......###...', '..#####....#####..', '..#####....#####..',
                            '...###......###...', '..................', '.#..............#.', '..##..........##..',
                            '....##########....']),
        'cligne': (10.125, ['...###............', '..#####...######..', '..#####...........', '...###............',
                            '..................', '...#..........#...', '....##########....']),
        'miam': (10.5, ['..##........##..', '.#..#......#..#.', '#....#....#....#', '................',
                        '....########....', '....#......#....', '.....#....#.....', '......####......']),
        'regard': (10.25, ['...####.....####..', '..#..###...#..###.', '..#..###...#..###.', '...####.....####..',
                           '..................', '..................', '.......######.....', '..................']),
        'effort': (10.375, ['..#............#..', '...##........##...', '.....#......#.....', '...##........##...',
                            '..#............#..', '..................', '...############...', '...#..#..#..#..#..',
                            '...############...']),
        'ravi': (10.375, ['#..................#', '.#.###........###.#.', '..#...#......#...#..', '.#.....#....#.....#.',
                          '....................', '...##############...', '....#..........#....', '.....#........#.....',
                          '......########......']),
        'fache': (10.625, ['.###..........###.', '...###......###...', '.....#......#.....', '...####....####...',
                           '...####....####...', '..................', '.....########.....', '....#........#....',
                           '...#..........#...']),
        'sablier': (10.5, ['########', '.#....#.', '.##..##.', '..####..', '...##...', '...##...', '..#..#..',
                           '.#.##.#.', '.######.', '########']),
    }
    for name, (cy, rows) in FACES.items():
        v = g.part('visage_' + name, neon_whole=True)
        pix(v, GL, rows, 0.0, cy, 0.25, -4.12, -3.94)

    # ------------------------------------------------------------------ ANNEAU = stepping-stone ring
    a = g.part('anneau')
    octo(a, 'Stone2', 0, 10, 2.55, 0.0, 0.3, n=10)
    octo(a, 'Stone', 0, 10, 2.35, 0.3, 0.45, n=10)
    octo(a, 'Moss', 0, 10, 1.3, 0.45, 0.5, n=10)
    for i in range(10):
        t = 2 * math.pi * (i + 0.5) / 10
        a.b('Moss' if i % 3 else 'Leaf2', 2.2 * math.cos(t) - 0.14, 2.2 * math.cos(t) + 0.14, 0.45, 0.52,
            10 + 2.2 * math.sin(t) - 0.14, 10 + 2.2 * math.sin(t) + 0.14)
    hring(a, GL, 0, 10, 1.5, 1.75, 0.45, 0.62, n=10)
    for i in range(5):
        t = 2 * math.pi * i / 5 + math.pi / 2
        leaf(a, GL, (0.25 * math.cos(t), 0.52, 10 + 0.25 * math.sin(t)),
             (0.95 * math.cos(t), 0.52, 10 + 0.95 * math.sin(t)), 0.42, 0.08, up=(0, 1, 0))
    return g
