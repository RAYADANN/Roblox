# The 19 tower gear wearables, robot brick style. See gearlib header for the frame.
# Kinds: Body (rarity colour), Body2 (darker rarity), Dark (graphite), Accent (steel), Lt (light), Hz (hazard yellow),
#        Blk, Cool (coolant cyan), Red, Cu (copper), Glow (-> <partie>_Neon, Neon material).
import math
from lib2 import cyl
from gearlib import Gear

D, A, B, B2, G, L, HZ = 'Dark', 'Accent', 'Body', 'Body2', 'Glow', 'Lt', 'Hz'


def cylx(s, kind, c, r, h, seg=8, axis='x', flat=False):
    s.hull(kind, cyl(c, axis, r, h, seg, rot=math.pi / seg), flat=flat)


def cog(s, kind_ring, kind_teeth, cx, cy, z0, z1, r0, r1, teeth=8, tl=0.09):
    s.ring_xy(kind_ring, cx, cy, r0, r1, z0, z1, n=8)
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        c = (cx + (r1 + tl / 2) * math.cos(a), cy + (r1 + tl / 2) * math.sin(a), (z0 + z1) / 2)
        s.ob(kind_teeth, c, (tl / 2 + 0.02, 0.06, (z1 - z0) / 2), rot=(0, 0, a))


# =========================================================================== HEAD
def pilot_visor():                                      # firewallVisor, common, tete
    g = Gear('firewallVisor', 'Pilot Visor', 'common', glow='#3AC8FF', body='#C3C9D2')
    s = g.part('visiere')
    s.b(D, -0.78, 0.78, 4.40, 4.98, 0.56, 0.76)                         # frame
    s.b(B, -0.82, 0.82, 4.96, 5.12, 0.36, 0.84)                         # brow
    s.b(A, -0.60, 0.60, 5.12, 5.18, 0.52, 0.80)
    s.rivets(D, 'F', 0.84, -0.66, 0.66, 5.04, 5, sz=0.07)
    s.b(B, -0.72, 0.72, 4.32, 4.42, 0.56, 0.82)                         # lower lip
    s.b(D, -0.10, 0.10, 4.26, 4.40, 0.64, 0.86)                         # nose bridge
    for x in (-0.26, 0.0, 0.26):                                        # visor slats
        s.b(D, x - 0.035, x + 0.035, 4.46, 4.92, 0.76, 0.84)
    s.b(B, 0.62, 0.84, 4.36, 5.00, -0.06, 0.78, sym=True)               # side pods
    s.f(D, 'S', 0.84, 0.06, 0.58, 4.46, 4.90, 0, 0.05, sym=True)
    cylx(s, A, (0.92, 4.68, 0.30), 0.16, 0.12)                          # hinges
    cylx(s, A, (-0.92, 4.68, 0.30), 0.16, 0.12)
    s.f(HZ, 'S', 0.84, -0.04, 0.04, 4.40, 4.96, 0, 0.04, sym=True, flat=True)
    s.b(D, 0.70, 0.78, 5.00, 5.42, 0.04, 0.12)                          # antenna
    s.b(A, 0.67, 0.81, 5.42, 5.50, 0.01, 0.15)
    s.b(G, -0.68, 0.68, 4.50, 4.88, 0.74, 0.79)                         # glass (neon)
    s.b(G, 0.68, 0.80, 5.50, 5.60, 0.02, 0.14)
    return g


def miners_helmet():                                    # minersHelmet, uncommon, tete
    g = Gear('minersHelmet', "Miner's Helmet", 'uncommon', glow='#FFE37A')
    s = g.part('casque')
    s.b(D, -0.86, 0.86, 4.96, 5.08, -0.84, 0.98)                        # brim
    s.b(B, -0.74, 0.74, 5.08, 5.40, -0.74, 0.76)
    s.b(B, -0.62, 0.62, 5.40, 5.64, -0.62, 0.64)
    s.b(B, -0.46, 0.46, 5.64, 5.82, -0.46, 0.48)
    s.b(A, -0.09, 0.09, 5.08, 5.90, -0.78, 0.80)                        # crest
    s.b(HZ, -0.75, 0.75, 5.10, 5.18, -0.75, 0.77)                       # hazard band
    s.hazard('F', 0.77, -0.70, 0.70, 5.18, 5.36, 6, t=0.04, k1=HZ, k2=D)
    s.rivets(A, 'S', 0.74, -0.6, 0.6, 5.28, 4, sz=0.08, sym=True)
    s.b(D, 0.74, 0.86, 4.80, 5.30, -0.40, 0.30, sym=True)               # ear guards
    s.b(A, 0.86, 0.90, 4.90, 5.20, -0.26, 0.16, sym=True)
    # side lamp (left)
    s.b(D, 0.62, 0.90, 5.20, 5.52, 0.30, 0.72)
    s.b(A, 0.60, 0.92, 5.18, 5.24, 0.30, 0.74)
    s.b(G, 0.66, 0.86, 5.26, 5.48, 0.72, 0.76)
    # cog support arm to the spinning badge
    s.b(D, -0.06, 0.06, 5.30, 5.58, 0.76, 0.82)
    p = g.part('piece')                                  # spinning cog, centre (0.0625, 5.4375, 0.875)
    cog(p, HZ, HZ, 0.0625, 5.4375, 0.82, 0.93, 0.10, 0.21, teeth=8, tl=0.07)
    p.b(D, 0.0625 - 0.07, 0.0625 + 0.07, 5.3675, 5.5075, 0.80, 0.95)
    return g


def scanner_visor():                                    # NEW scannerVisor, mythic, tete
    g = Gear('scannerVisor', 'Scanner Visor', 'mythic')
    s = g.part('visiere')
    s.b(D, -0.74, 0.74, 4.56, 4.84, 0.56, 0.72)                         # band front
    s.b(D, 0.64, 0.76, 4.52, 4.88, -0.70, 0.72, sym=True)               # band sides
    s.b(D, -0.76, 0.76, 4.52, 4.88, -0.76, -0.64)                       # band back
    s.b(B, -0.40, 0.20, 4.60, 4.80, 0.72, 0.78)
    # big scanner monocle over the LEFT eye (+X)
    s.b(B, 0.10, 0.66, 4.34, 5.02, 0.62, 0.86)
    s.ring_xy(A, 0.38, 4.68, 0.17, 0.28, 0.86, 0.96, n=8)
    s.ring_xy(D, 0.38, 4.68, 0.10, 0.17, 0.86, 1.02, n=8)
    s.b(G, 0.30, 0.46, 4.60, 4.76, 0.86, 1.00)                          # lens
    s.b(G, -0.56, -0.14, 4.64, 4.72, 0.72, 0.76)                        # scan line, right eye
    s.b(B, 0.76, 0.90, 4.40, 5.06, -0.20, 0.50)                         # side scanner box
    s.vent('S', 0.90, -0.10, 0.40, 4.48, 4.98, 3, fk=D, sk=B, back=D, d=0.04)
    s.b(A, 0.80, 0.86, 5.06, 5.62, 0.10, 0.16)                          # antenna mast
    s.b(D, 0.76, 0.90, 5.30, 5.36, 0.06, 0.20)
    s.b(G, 0.78, 0.88, 5.62, 5.72, 0.08, 0.18)
    s.rivets(A, 'F', 0.72, -0.70, -0.40, 4.70, 2, sz=0.07)
    return g


# =========================================================================== NECK
def antenna_headset():                                  # neckHeadset, epic, cou
    g = Gear('neckHeadset', 'Antenna Headset', 'epic')
    s = g.part('casque')
    s.b(D, -0.80, 0.80, 4.02, 4.22, -0.88, -0.64)                       # back band
    s.b(D, 0.64, 0.80, 4.02, 4.22, -0.64, -0.30, sym=True)
    s.b(A, -0.60, 0.60, 4.22, 4.28, -0.86, -0.66)
    s.b(B, 0.74, 1.10, 4.04, 4.68, -0.46, 0.22, sym=True)               # ear cups
    s.b(D, 1.10, 1.16, 4.12, 4.60, -0.38, 0.14, sym=True)
    s.ring_xy(A, 0, 0, 0, 0, 0, 0) if False else None
    s.f(A, 'S', 1.16, -0.30, 0.06, 4.20, 4.52, 0, 0.04, sym=True)
    s.f(G, 'S', 1.20, -0.20, -0.04, 4.28, 4.44, 0, 0.03, sym=True)
    s.b(D, 0.86, 0.96, 4.68, 5.08, -0.24, -0.14, sym=True)              # antennas
    s.b(A, 0.84, 0.98, 4.84, 4.90, -0.26, -0.12, sym=True)
    s.b(G, 0.85, 0.97, 5.08, 5.18, -0.25, -0.13, sym=True)
    s.vent('F', 0.22, 0.78, 1.06, 4.14, 4.58, 3, fk=D, sk=B2, back=D, d=0.04, sym=True)
    s.b(A, 0.82, 0.90, 4.18, 4.26, 0.22, 0.60)                          # mic boom (left)
    s.b(A, 0.82, 0.90, 4.18, 4.26, 0.52, 0.60)
    m = g.part('micro')                                  # (0.875, 4.25, 0.6875)
    m.b(D, 0.76, 0.99, 4.13, 4.37, 0.50, 0.84)
    m.b(B, 0.79, 0.96, 4.16, 4.34, 0.84, 0.88)
    m.b(G, 0.80, 0.95, 4.18, 4.32, 0.88, 0.92)
    return g


def gear_chain():                                       # controllerChain, mythic, cou
    g = Gear('controllerChain', 'Gear Chain', 'mythic')
    s = g.part('chaine')
    pts = [(0.0, 3.50, 0.60), (0.40, 3.62, 0.56), (0.64, 3.86, 0.30), (0.70, 4.02, -0.10), (0.56, 4.08, -0.52),
           (0.0, 4.10, -0.66)]
    s.chain(D, pts, 0.075, 0.075, step=0.15, kinds=[D, A], sym=True)
    s.b(A, -0.09, 0.09, 3.38, 3.56, 0.54, 0.68)                         # clasp
    m = g.part('manette')                                # pendant, pivot top (0, 3.4375, 0.625)
    m.b(D, -0.08, 0.08, 3.30, 3.44, 0.56, 0.70)                         # bail
    cog(m, B, B, 0.0, 2.92, 0.54, 0.72, 0.18, 0.33, teeth=8, tl=0.10)
    m.ring_xy(D, 0.0, 2.92, 0.11, 0.18, 0.58, 0.76, n=8)
    m.b(A, -0.04, 0.04, 2.62, 3.22, 0.70, 0.74)
    m.b(A, -0.30, 0.30, 2.88, 2.96, 0.70, 0.74)
    m.b(G, -0.09, 0.09, 2.83, 3.01, 0.70, 0.78)                         # core
    return g


# =========================================================================== TORSO
def mechanic_vest():                                    # hackerHoodie, rare, torse
    g = Gear('hackerHoodie', 'Mechanic Vest', 'rare', glow='#FFC21A')
    s = g.part('corps')
    s.b(B, 0.08, 1.06, 2.86, 3.98, 0.50, 0.64, sym=True)                # chest plates
    s.b(D, -0.08, 0.08, 2.00, 3.98, 0.50, 0.60)                         # zipper
    s.rivets(A, 'F', 0.60, -0.04, 0.04, 2.3, 1, sz=0.05)
    s.b(B, -1.06, 1.06, 2.00, 2.86, 0.50, 0.62)                         # lower front
    s.hazard('F', 0.62, -1.06, 1.06, 2.00, 2.16, 10, t=0.04, k1=HZ, k2=D)
    for sx in (1, -1):                                                  # pockets
        x0, x1 = sorted((sx * 0.30, sx * 0.86))
        s.b(B2, x0, x1, 2.26, 2.70, 0.62, 0.72)
        s.b(D, x0 - 0.02, x1 + 0.02, 2.62, 2.74, 0.62, 0.76)
    s.b(B2, 0.36, 0.84, 3.28, 3.66, 0.64, 0.72)                         # chest pocket (left)
    s.b(D, 0.34, 0.86, 3.60, 3.70, 0.64, 0.76)
    s.b(A, 0.44, 0.50, 3.66, 3.92, 0.66, 0.70)                          # screwdriver
    s.b(HZ, 0.42, 0.52, 3.56, 3.68, 0.65, 0.71)
    s.b(A, 0.62, 0.72, 3.66, 3.86, 0.66, 0.70)                          # wrench
    s.b(G, -0.80, -0.36, 3.56, 3.62, 0.64, 0.67)                        # name badge light
    s.b(G, -0.80, -0.36, 3.46, 3.50, 0.64, 0.67)
    s.b(D, 1.00, 1.08, 2.00, 3.94, -0.50, 0.50, sym=True)               # sides
    s.b(B, -1.06, 1.06, 2.00, 3.98, -0.64, -0.50)                       # back
    s.b(D, 0.30, 0.80, 3.96, 4.06, -0.60, 0.62, sym=True)               # shoulder straps
    s.b(D, -0.42, 0.42, 3.94, 4.10, 0.46, 0.66)                         # collar
    s.rivets(A, 'F', 0.64, 0.20, 0.96, 3.90, 3, sz=0.06, sym=True)
    c = g.part('capuche')                                # back tool pack, (0, 3.6875, -0.8125)
    c.b(B, -0.56, 0.56, 3.20, 4.18, -0.98, -0.64)
    c.b(D, -0.62, 0.62, 3.14, 3.26, -1.02, -0.62)
    c.b(D, -0.62, 0.62, 4.12, 4.24, -1.02, -0.62)
    c.vent('K', -0.98, -0.40, 0.40, 3.36, 3.80, 3, fk=D, sk=B2, back=D, d=0.04)
    c.b(A, 0.50, 0.60, 3.40, 3.96, -1.04, -0.92, sym=True)
    c.b(G, -0.30, 0.30, 3.90, 3.98, -1.02, -0.98)
    return g


def endless_coat():                                     # endlessCoat, epic, torse (+ collar, tails)
    g = Gear('endlessCoat', 'Endless Coat', 'epic')
    s = g.part('corps')
    s.b(B, -1.06, 1.06, 2.00, 4.12, -0.62, -0.50)                       # back
    s.b(D, 1.00, 1.08, 2.00, 4.08, -0.56, 0.56, sym=True)
    s.b(B, 0.10, 1.06, 2.10, 4.08, 0.50, 0.62, sym=True)                # front panels
    for (y0, y1) in ((3.10, 3.80), (2.30, 2.96)):                       # armour plates
        s.b(B2, 0.18, 0.94, y0, y1, 0.62, 0.70, sym=True)
        s.b(D, 0.18, 0.94, y1 - 0.06, y1, 0.62, 0.72, sym=True)
    s.hull(D, [(0.10, 4.08, 0.62), (0.44, 4.08, 0.62), (0.10, 3.10, 0.62), (0.10, 4.08, 0.74), (0.44, 4.08, 0.74),
               (0.10, 3.10, 0.74)], sym=True)                           # lapels
    s.b(D, -0.10, 0.10, 2.00, 4.08, 0.50, 0.60)
    s.b(D, -1.08, 1.08, 2.00, 2.14, -0.64, 0.70)                        # belt
    s.b(A, -0.18, 0.18, 1.96, 2.18, 0.66, 0.76)
    s.b(L, -0.08, 0.08, 2.02, 2.12, 0.74, 0.78)
    for y in (3.58, 3.30, 2.80, 2.52):
        s.b(A, 0.20, 0.30, y, y + 0.08, 0.70, 0.76, sym=True)
    s.b(L, 0.92, 1.0, 2.2, 3.9, 0.62, 0.66, sym=True)                   # light piping
    s.vent('K', -0.62, -0.70, 0.70, 3.20, 3.90, 3, fk=D, sk=B2, back=D, d=0.04)
    c = g.part('col')                                    # tall collar (0, 4.1875, 0)
    c.b(B, -0.74, 0.74, 4.06, 4.36, -0.74, -0.54)
    c.b(B, 0.54, 0.74, 4.06, 4.36, -0.74, 0.40, sym=True)
    c.b(D, -0.76, 0.76, 4.32, 4.40, -0.76, -0.52)
    c.b(D, 0.52, 0.76, 4.32, 4.40, -0.76, 0.42, sym=True)
    c.b(L, 0.70, 0.76, 4.12, 4.30, -0.40, 0.30, sym=True)
    t = g.part('panG')                                   # coat tail on left thigh
    t.b(B, 1.00, 1.10, 0.76, 2.00, -0.62, 0.40)
    t.b(B, 0.00, 1.10, 0.76, 2.00, -0.62, -0.52)
    t.b(B, 0.70, 1.10, 0.86, 2.00, 0.40, 0.56)
    t.b(D, -0.02, 1.12, 0.70, 0.82, -0.66, -0.50)                       # hem
    t.b(D, 1.00, 1.14, 0.70, 0.82, -0.66, 0.58)
    t.b(L, 1.10, 1.13, 0.94, 1.90, -0.10, 0.02)
    t.rivets(A, 'S', 1.10, -0.50, 0.30, 1.78, 3, sz=0.07)
    t.b(B2, 0.10, 0.90, 1.00, 1.80, -0.66, -0.62)
    g.mirror_of(t, 'panD')
    return g


def plated_vest():                                      # NEW platedVest, legendary, torse
    g = Gear('platedVest', 'Plated Vest', 'legendary')
    s = g.part('corps')
    s.b(D, -1.06, 1.06, 2.00, 4.04, 0.50, 0.60)                         # underlayer
    s.b(B, 0.06, 0.98, 3.20, 3.98, 0.60, 0.74, sym=True)                # pecs
    s.b(B2, 0.14, 0.90, 3.28, 3.90, 0.74, 0.80, sym=True)
    s.b(D, 0.06, 0.98, 3.12, 3.20, 0.60, 0.76, sym=True)
    for i, (y0, y1) in enumerate(((2.70, 3.06), (2.30, 2.64))):          # ab plates
        s.b(B, 0.06, 0.62, y0, y1, 0.60, 0.72, sym=True)
        s.b(B2, 0.66, 0.98, y0, y1, 0.60, 0.68, sym=True)
    s.b(B, -1.06, 1.06, 2.00, 2.24, 0.56, 0.70)
    s.hazard('F', 0.70, -1.0, 1.0, 2.02, 2.20, 10, t=0.03, k1=D, k2=B)
    s.b(D, 1.00, 1.10, 2.00, 4.00, -0.56, 0.60, sym=True)
    s.b(B, -1.06, 1.06, 2.20, 3.98, -0.66, -0.50)                       # back plate
    s.vent('K', -0.66, -0.70, 0.70, 2.50, 3.60, 4, fk=D, sk=B2, back=D, d=0.05)
    s.rivets(A, 'F', 0.80, 0.20, 0.86, 3.84, 3, sz=0.06, sym=True)
    s.b(G, -0.04, 0.04, 2.30, 3.98, 0.60, 0.70)                         # glowing seams
    s.b(G, 0.10, 0.94, 3.14, 3.18, 0.74, 0.78, sym=True)
    s.b(G, 0.64, 0.66, 2.32, 3.04, 0.68, 0.72, sym=True)
    c = g.part('col')                                    # gorget
    c.b(B, -0.62, 0.62, 3.98, 4.20, 0.30, 0.66)
    c.b(B, 0.42, 0.66, 3.98, 4.20, -0.64, 0.66, sym=True)
    c.b(D, -0.66, 0.66, 4.16, 4.24, 0.26, 0.70)
    c.b(D, -0.66, 0.66, 3.98, 4.18, -0.68, -0.44)
    c.rivets(A, 'F', 0.66, -0.50, 0.50, 4.08, 4, sz=0.06)
    return g


# =========================================================================== WAIST
def wrench_holster():                                   # controllerHolster, mythic, taille
    g = Gear('controllerHolster', 'Wrench Holster', 'mythic', glow='#FFC21A')
    s = g.part('ceinture')
    s.b(D, -1.06, 1.06, 1.72, 2.06, 0.50, 0.62)                         # strap
    s.b(D, -1.06, 1.06, 1.72, 2.06, -0.62, -0.50)
    s.b(D, 1.00, 1.08, 1.72, 2.06, -0.62, 0.62, sym=True)
    s.b(A, -1.08, 1.08, 1.84, 1.92, -0.64, 0.64)
    s.b(B, -0.32, 0.32, 1.62, 2.14, 0.62, 0.74)                         # buckle
    s.b(D, -0.20, 0.20, 1.74, 2.02, 0.74, 0.78)
    s.b(G, -0.14, 0.14, 1.84, 1.92, 0.78, 0.80)
    s.rivets(A, 'F', 0.74, -0.28, 0.28, 2.08, 2, sz=0.06)
    s.b(B, -1.32, -1.06, 1.14, 1.96, -0.34, 0.38)                       # holster pouch (right hip)
    s.b(B2, -1.36, -1.04, 1.86, 2.02, -0.38, 0.42)
    s.hazard('S', -1.32, -0.30, 0.34, 1.20, 1.40, 5, t=0.03, k1=HZ, k2=D) if False else None
    s.f(HZ, 'N', -1.32, -0.30, 0.34, 1.22, 1.32, 0, 0.03, flat=True)
    s.rivets(A, 'N', -1.32, -0.20, 0.24, 1.70, 2, sz=0.07)
    s.b(B2, 0.80, 1.14, 1.50, 1.90, 0.30, 0.66)                         # small pouch (left)
    s.b(D, 0.78, 1.16, 1.86, 1.94, 0.28, 0.68)
    w = g.part('manette')                                # wrench (-1.5, 1.4375, 0)
    w.b(A, -1.46, -1.34, 1.06, 1.80, -0.07, 0.07)                       # handle
    w.b(D, -1.47, -1.33, 1.12, 1.40, -0.09, 0.09)                       # grip
    w.b(A, -1.46, -1.34, 1.80, 1.96, -0.22, 0.22)                       # jaw
    w.b(A, -1.46, -1.34, 1.96, 2.16, -0.22, -0.08)
    w.b(A, -1.46, -1.34, 1.96, 2.12, 0.08, 0.22)
    w.b(B, -1.48, -1.32, 0.96, 1.06, -0.10, 0.10)
    return g


def rivet_belt():                                       # coldWalletBelt, epic, taille
    g = Gear('coldWalletBelt', 'Rivet Belt', 'epic')
    s = g.part('ceinture')
    s.b(B, -1.08, 1.08, 1.52, 1.98, 0.50, 0.62)
    s.b(B, -1.08, 1.08, 1.52, 1.98, -0.62, -0.50)
    s.b(B, 1.00, 1.10, 1.52, 1.98, -0.62, 0.62, sym=True)
    s.b(D, -1.10, 1.10, 1.50, 1.56, -0.64, 0.64)
    s.b(D, -1.10, 1.10, 1.94, 2.00, -0.64, 0.64)
    s.rivets(A, 'F', 0.62, -1.0, 1.0, 1.75, 8, sz=0.09, t=0.05)
    s.rivets(A, 'K', -0.62, -1.0, 1.0, 1.75, 6, sz=0.09, t=0.05)
    s.rivets(A, 'S', 1.10, -0.5, 0.5, 1.75, 3, sz=0.09, t=0.05, sym=True)
    s.b(D, -0.30, 0.30, 1.46, 2.04, 0.62, 0.74)                         # buckle
    s.b(A, -0.20, 0.20, 1.56, 1.94, 0.74, 0.78)
    s.b(D, -0.08, 0.08, 1.66, 1.84, 0.78, 0.81)
    p = g.part('pieces')                                 # hanging nut chain, pivot (0, 1.5625, 0.75)
    pts = [(-0.95, 1.56, 0.68), (-0.6, 1.24, 0.70), (-0.2, 1.06, 0.70), (0.2, 1.06, 0.70), (0.6, 1.24, 0.70),
           (0.95, 1.56, 0.68)]
    p.chain(A, pts, 0.06, 0.06, step=0.14, kinds=[A, D])
    for x in (-0.55, 0.0, 0.55):                                        # hex nuts
        y = 1.10 if x == 0 else 1.22
        p.ring_xy(A, x, y - 0.06, 0.04, 0.10, 0.66, 0.76, n=6, rot=0)
    w = g.part('wallet')                                 # energy cell, pivot top (0.0625, 2.0, 0.8125)
    w.b(D, -0.10, 0.22, 1.22, 1.88, 0.66, 0.86)
    w.b(A, -0.12, 0.24, 1.84, 1.94, 0.64, 0.88)
    w.b(A, -0.12, 0.24, 1.16, 1.26, 0.64, 0.88)
    w.b(D, 0.02, 0.10, 1.94, 2.02, 0.72, 0.80)
    w.b(G, -0.06, 0.18, 1.32, 1.78, 0.86, 0.89)
    return g


# =========================================================================== ARMS (left = +X, right mirrored)
def servo_wristbands():                                 # rgbWristbands, uncommon, bras
    g = Gear('rgbWristbands', 'Servo Wristbands', 'uncommon', glow='#4BE37A')
    s = g.part('brasG')
    s.b(B, 1.00, 2.14, 2.26, 2.74, 0.50, 0.66)
    s.b(B, 1.00, 2.14, 2.26, 2.74, -0.62, -0.50)
    s.b(B, 2.00, 2.14, 2.26, 2.74, -0.62, 0.66)
    s.b(D, 0.96, 1.00, 2.26, 2.74, -0.60, 0.62)
    s.b(D, 0.96, 2.18, 2.20, 2.28, -0.66, 0.70)
    s.b(D, 0.96, 2.18, 2.72, 2.80, -0.66, 0.70)
    s.rivets(A, 'F', 0.66, 1.10, 1.90, 2.50, 3, sz=0.08)
    s.b(D, 2.14, 2.34, 2.30, 2.70, -0.30, 0.30)                         # servo housing
    cylx(s, A, (2.38, 2.50, 0.0), 0.17, 0.08, seg=8)
    s.b(D, 2.40, 2.46, 2.44, 2.56, -0.06, 0.06)
    s.b(A, 2.14, 2.22, 2.34, 2.66, 0.30, 0.42)
    s.b(G, 2.34, 2.37, 2.33, 2.67, 0.22, 0.28)
    s.b(G, 1.10, 1.90, 2.48, 2.52, 0.66, 0.69)
    g.mirror_of(s, 'brasD')
    return g


def magma_gauntlets():                                  # heatsinkGauntlets, rare, bras
    g = Gear('heatsinkGauntlets', 'Magma Gauntlets', 'rare', glow='#FF6A1A')
    s = g.part('gantG')
    s.b(B, 0.96, 2.12, 1.90, 2.96, -0.60, 0.60)
    s.b(D, 0.94, 2.14, 2.86, 3.02, -0.64, 0.64)                         # cuff
    s.b(D, 0.94, 2.14, 1.84, 1.94, -0.62, 0.62)
    s.b(A, 1.04, 2.04, 1.92, 2.30, 0.60, 0.72)                          # knuckles
    for i in range(3):
        x0 = 1.08 + i * 0.32
        s.b(D, x0, x0 + 0.26, 2.00, 2.22, 0.72, 0.78)
    s.panel('F', 0.60, 1.08, 2.00, 2.38, 2.84, fk=D, ik=B2, d=0.05, rk=A)
    s.b(G, 2.12, 2.16, 1.98, 2.88, -0.48, 0.48)                         # magma core behind fins
    for i in range(5):                                                  # heatsink fins
        y0 = 2.00 + i * 0.18
        s.b(D, 2.12, 2.40, y0, y0 + 0.09, -0.54, 0.54)
    s.b(A, 2.12, 2.42, 1.96, 2.92, -0.60, -0.52)
    s.b(A, 2.12, 2.42, 1.96, 2.92, 0.52, 0.60)
    s.b(G, 1.20, 1.84, 2.56, 2.60, 0.64, 0.68)                          # front crack
    s.b(G, 1.48, 1.52, 2.40, 2.80, 0.64, 0.68)
    s.vent('K', -0.60, 1.10, 1.96, 2.10, 2.80, 3, fk=D, sk=B2, back=G, d=0.04)
    g.mirror_of(s, 'gantD')
    return g


def welder_gloves():                                    # NEW weldGloves, rare, bras
    g = Gear('weldGloves', 'Welder Gloves', 'rare', glow='#7FD4FF')
    s = g.part('gantG')
    s.b(B, 0.92, 2.20, 2.56, 3.10, -0.66, 0.66)                         # flared cuff
    s.b(D, 0.90, 2.22, 3.04, 3.14, -0.70, 0.70)
    s.b(HZ, 0.94, 2.18, 2.64, 2.72, 0.66, 0.70)
    s.b(D, 0.98, 2.06, 1.86, 2.56, -0.56, 0.56)                         # hand
    s.b(A, 1.04, 2.00, 2.06, 2.50, 0.56, 0.66)                          # back-of-hand plate
    s.rivets(D, 'F', 0.66, 1.10, 1.94, 2.44, 3, sz=0.06)
    for i in range(4):                                                  # finger plates
        x0 = 1.02 + i * 0.26
        s.b(B2, x0, x0 + 0.22, 1.86, 2.06, 0.56, 0.68)
    # torch on the outer side
    s.b(D, 2.06, 2.24, 2.04, 2.44, -0.20, 0.30)
    cylx(s, A, (2.15, 2.24, 0.50), 0.08, 0.40, seg=8, axis='z')
    s.b(Cu := 'Cu', 2.09, 2.21, 2.18, 2.30, 0.68, 0.76)
    s.b(G, 2.11, 2.19, 2.20, 2.28, 0.76, 0.92)                          # flame
    s.b(G, 2.13, 2.17, 2.22, 2.26, 0.92, 1.00)
    cylx(s, 'Cu', (2.30, 2.70, -0.20), 0.05, 0.50, seg=6, axis='y')     # gas hose
    g.mirror_of(s, 'gantD')
    return g


# =========================================================================== FEET (left = +X)
def jet_boots():                                        # dataRunners, legendary, pieds
    g = Gear('dataRunners', 'Jet Boots', 'legendary', glow='#FF8A1A')
    s = g.part('piedG')
    s.b(D, 0.02, 1.10, 0.00, 0.12, -0.90, 0.90)                         # sole
    s.b(B, 0.06, 1.06, 0.12, 0.50, -0.70, 0.70)
    s.b(B, 0.10, 1.02, 0.12, 0.36, 0.70, 0.92)                          # toe
    s.b(A, 0.16, 0.96, 0.36, 0.44, 0.56, 0.86)
    s.b(D, 0.04, 1.08, 0.50, 0.70, -0.56, 0.56)                         # ankle cuff
    s.b(HZ, 0.04, 1.08, 0.56, 0.62, 0.56, 0.60)
    s.hazard('S', 1.06, -0.50, 0.50, 0.16, 0.30, 4, t=0.03, k1=HZ, k2=D)
    s.f(B2, 'N', 0.06, -0.50, 0.50, 0.16, 0.44, 0, 0.04)
    for i in range(3):                                                  # laces
        z = 0.12 + i * 0.16
        s.b(A, 0.30, 0.82, 0.50, 0.56, z, z + 0.08)
    s.b(D, 0.18, 0.94, 0.14, 0.58, -1.02, -0.70)                        # thruster housing
    s.b(A, 0.14, 0.98, 0.12, 0.20, -1.06, -0.70)
    s.ring_xy(A, 0.56, 0.36, 0.13, 0.22, -1.12, -1.02, n=8)
    s.b(G, 0.44, 0.68, 0.24, 0.48, -1.10, -1.04)
    s.b(B, 0.44, 0.68, 0.58, 0.72, -0.98, -0.70)                        # fin
    s.b(G, 1.06, 1.09, 0.40, 0.44, -0.60, 0.60)
    g.mirror_of(s, 'piedD')
    return g


def coolant_boots():                                    # liquidCooledBoots, legendary, pieds
    g = Gear('liquidCooledBoots', 'Coolant Boots', 'legendary', glow='#5FE6FF')
    s = g.part('botteG')
    s.b(D, 0.00, 1.12, 0.00, 0.14, -0.64, 1.00)                         # sole
    s.b(B, 0.04, 1.08, 0.14, 0.62, -0.60, 0.80)                         # foot
    s.b(A, 0.10, 1.02, 0.14, 0.40, 0.80, 0.98)                          # toe cap
    s.b(B, 0.06, 1.06, 0.62, 1.24, -0.58, 0.58)                         # shaft
    s.b(D, 0.04, 1.08, 1.14, 1.26, -0.62, 0.62)
    s.panel('F', 0.58, 0.18, 0.94, 0.70, 1.10, fk=D, ik=B2, d=0.05, rk=A)
    s.b(D, 0.04, 1.08, 0.58, 0.66, -0.62, 0.62)
    s.b(D, 0.20, 0.90, 0.60, 1.10, -0.80, -0.58)                        # coolant canister
    s.b('Cool', 0.30, 0.80, 0.68, 1.02, -0.84, -0.80)
    s.b(A, 0.18, 0.92, 1.06, 1.12, -0.82, -0.56)
    s.cable([(1.08, 1.10, -0.40), (1.14, 0.90, -0.10), (1.14, 0.50, 0.20), (1.10, 0.24, 0.50)], sz=0.10,
            kinds=('Cool', 'Cool', 'Accent'))
    s.b('Cool', 0.10, 1.00, 0.06, 0.10, 0.98, 1.01)
    v = g.part('vapeurG', neon_whole=True)               # vapour puff (0.5625, -0.125, 0.0625)
    v.b('Cool', 0.40, 0.72, -0.20, -0.06, -0.10, 0.22)
    v.b('Cool', 0.46, 0.66, -0.24, -0.02, -0.06, 0.18)
    g.mirror_of(s, 'botteD')
    g.mirror_of(v, 'vapeurD')
    return g


def magnet_boots():                                     # NEW magnetBoots, epic, pieds
    g = Gear('magnetBoots', 'Magnet Boots', 'epic')
    s = g.part('botteG')
    s.b(D, 0.02, 1.10, 0.10, 0.20, -0.62, 0.92)
    s.b(B, 0.04, 1.08, 0.20, 0.60, -0.58, 0.78)
    s.b(B, 0.06, 1.06, 0.60, 1.10, -0.56, 0.56)
    s.b(D, 0.04, 1.08, 1.04, 1.16, -0.60, 0.60)
    s.b(B2, 0.10, 1.02, 0.20, 0.44, 0.78, 0.92)
    # horseshoe magnet sole: red arc with steel tips
    s.b('Red', 0.00, 1.12, -0.02, 0.10, -0.66, -0.30)
    s.b('Red', 0.00, 0.22, -0.02, 0.10, -0.30, 0.70)
    s.b('Red', 0.90, 1.12, -0.02, 0.10, -0.30, 0.70)
    s.b(A, 0.00, 0.22, -0.02, 0.10, 0.70, 0.96)
    s.b(A, 0.90, 1.12, -0.02, 0.10, 0.70, 0.96)
    s.b(D, 0.22, 0.90, 0.00, 0.10, -0.30, 0.90)
    s.panel('S', 1.08, -0.40, 0.40, 0.66, 1.02, fk=D, ik=B2, d=0.05, rk=A)
    s.f(G, 'S', 1.08, -0.50, 0.50, 0.30, 0.36, 0, 0.03)
    s.f(G, 'N', 0.04, -0.50, 0.50, 0.30, 0.36, 0, 0.03)
    s.b(G, 0.20, 0.92, 0.12, 0.16, 0.92, 0.95)
    s.b(A, 0.20, 0.92, 0.80, 0.88, 0.56, 0.64)
    s.rivets(A, 'F', 0.64, 0.20, 0.92, 0.98, 3, sz=0.07)
    g.mirror_of(s, 'botteD')
    return g


# =========================================================================== BACK
def arc_blade():                                        # katanaExe, mythic, dos
    g = Gear('katanaExe', 'Arc Blade', 'mythic', glow='#FF3C5A')
    m = g.part('fourreau')                               # back mount
    m.b(B, -0.52, 0.52, 2.30, 3.56, -0.64, -0.52)
    m.b(D, -0.58, 0.58, 3.48, 3.62, -0.68, -0.50)
    m.b(D, -0.58, 0.58, 2.24, 2.36, -0.68, -0.50)
    m.vent('K', -0.64, -0.36, 0.36, 2.50, 3.30, 3, fk=D, sk=B2, back=D, d=0.04)
    # clamps holding the blade (diagonal)
    for t in (0.33, 0.62):
        x = 0.95 - 2.0 * t; y = 1.60 + 2.70 * t
        m.ob(D, (x, y, -0.76), (0.20, 0.10, 0.14), rot=(0, 0, math.atan2(2.7, -2.0)))
        m.ob(A, (x, y, -0.86), (0.12, 0.06, 0.04), rot=(0, 0, math.atan2(2.7, -2.0)))
    s = g.part('lame')
    a = (0.95, 1.60, -0.86); b = (-0.62, 3.72, -0.86)                  # tip -> guard
    s.taper(B, a, b, 0.06, 0.10, 0.30, 0.10, up=(0, 0, 1))              # blade
    s.taper(D, (0.86, 1.72, -0.86), b, 0.04, 0.12, 0.12, 0.13, up=(0, 0, 1))   # spine
    s.taper(G, (0.98, 1.58, -0.86), (-0.50, 3.58, -0.86), 0.03, 0.06, 0.08, 0.06, up=(0, 0, 1))
    rot = (0, 0, math.atan2(2.12, -1.57))
    s.ob(A, (-0.66, 3.78, -0.86), (0.30, 0.07, 0.10), rot=(0, 0, math.atan2(2.12, -1.57) + math.pi / 2))  # guard
    s.ob(HZ, (-0.66, 3.78, -0.86), (0.10, 0.10, 0.12), rot=rot)
    s.taper(D, (-0.70, 3.84, -0.86), (-1.00, 4.24, -0.86), 0.12, 0.12, 0.12, 0.12)   # grip
    for k in (0.25, 0.6):
        s.ob(A, (-0.70 - 0.30 * k, 3.84 + 0.40 * k, -0.86), (0.08, 0.03, 0.08), rot=rot)
    s.ob(B, (-1.04, 4.30, -0.86), (0.09, 0.09, 0.09), rot=rot)        # pommel
    return g


def thruster_wings():                                   # singularityWings, secret, dos
    g = Gear('singularityWings', 'Thruster Wings', 'secret')
    s = g.part('aileG')
    s.b(D, 0.26, 0.70, 3.52, 4.26, -0.98, -0.62)                        # root mount
    s.b(A, 0.30, 0.66, 3.62, 4.16, -1.02, -0.98)
    s.taper(B, (0.60, 3.96, -0.92), (3.40, 5.82, -1.00), 0.34, 0.20, 0.16, 0.14, up=(0, 0, 1))   # spar
    s.taper(L, (0.70, 4.12, -0.86), (3.30, 5.92, -0.94), 0.06, 0.06, 0.04, 0.04, up=(0, 0, 1))
    s.plate(B, 'XY', [(0.80, 3.80), (3.30, 5.58), (3.50, 5.10), (1.00, 3.40)], -1.04, -0.92)
    s.plate(B2, 'XY', [(0.86, 3.32), (3.04, 4.62), (3.10, 4.04), (1.00, 2.92)], -1.06, -0.94)
    s.plate(D, 'XY', [(0.92, 2.86), (2.50, 3.42), (2.36, 2.72), (1.00, 2.40)], -1.08, -0.96)
    s.plate(L, 'XY', [(3.30, 5.58), (3.50, 5.10), (3.62, 5.04), (3.44, 5.64)], -1.04, -0.94)
    s.plate(L, 'XY', [(3.04, 4.62), (3.10, 4.04), (3.22, 4.00), (3.16, 4.64)], -1.06, -0.96)
    # thruster pod under the spar
    s.b(D, 1.60, 2.00, 4.10, 4.50, -1.22, -0.98)
    cylx(s, A, (1.80, 4.30, -1.26), 0.16, 0.08, seg=8, axis='z')
    s.b('Lt', 1.72, 1.88, 4.22, 4.38, -1.32, -1.28)
    s.rivets(A, 'K', -1.06, 1.2, 2.8, 4.2, 3, sz=0.07) if False else None
    t = g.part('trouNoir')                               # turbine (0.0625, 3.4375, -0.625), spins around z
    t.ring_xy(D, 0.0625, 3.4375, 0.24, 0.38, -0.84, -0.52, n=8)
    for i in range(6):
        ang = 2 * math.pi * i / 6
        t.ob(B, (0.0625 + 0.17 * math.cos(ang), 3.4375 + 0.17 * math.sin(ang), -0.70), (0.08, 0.035, 0.10),
             rot=(0.4, 0, ang))
    t.b(G, -0.0675, 0.1925, 3.3075, 3.5675, -0.86, -0.80)
    g.mirror_of(s, 'aileD')
    return g


def cable_cape():                                       # NEW cableCape, secret, dos
    g = Gear('cableCape', 'Cable Cape', 'secret')
    e = g.part('epaules')                                # shoulder harness plate on the back
    e.b(B, -0.98, 0.98, 3.70, 4.06, -0.70, -0.52)
    e.b(D, -1.02, 1.02, 4.02, 4.12, -0.74, 0.20)
    e.b(B, 0.70, 1.02, 3.80, 4.12, -0.60, 0.30, sym=True)
    e.rivets(A, 'K', -0.70, -0.80, 0.80, 3.88, 5, sz=0.07)
    e.b(D, -0.90, 0.90, 3.56, 3.70, -0.76, -0.56)
    c = g.part('cape')                                   # cable bundle, pivot top (0, 3.62, -0.68)
    xs = [-0.78, -0.52, -0.26, 0.0, 0.26, 0.52, 0.78]
    for i, x in enumerate(xs):
        bot = 1.10 + 0.14 * abs(i - 3) - (0.0 if i % 2 else 0.10)
        kinds = [D, B] if i % 2 else [B, D]
        c.b(kinds[0], x - 0.09, x + 0.09, bot + 0.16, 3.56, -0.80, -0.64)
        c.b(A, x - 0.11, x + 0.11, bot + 0.06, bot + 0.18, -0.82, -0.62)   # plug
        c.b(G, x - 0.05, x + 0.05, bot - 0.02, bot + 0.06, -0.76, -0.68)  # plug tip
        for y in (2.2, 2.9):
            c.b(kinds[1], x - 0.10, x + 0.10, y + 0.04 * (i % 2), y + 0.10 + 0.04 * (i % 2), -0.82, -0.62)
    c.b(D, -0.92, 0.92, 3.40, 3.58, -0.86, -0.60)
    return g


ALL = [pilot_visor, jet_boots, servo_wristbands, wrench_holster, mechanic_vest, arc_blade, miners_helmet, rivet_belt,
       magma_gauntlets, coolant_boots, antenna_headset, gear_chain, endless_coat, thruster_wings,
       welder_gloves, magnet_boots, plated_vest, scanner_visor, cable_cape]
