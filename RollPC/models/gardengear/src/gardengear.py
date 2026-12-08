# gardengear.py - the 19 tower GEAR wearables of Roll A Plant! (gardener gear), brick + studs.
# SAME objet ids, partie names, meshes (<partie>, <partie>_Neon) and frame as the robot gear (models/gear/src/gears.py),
# so Data.EquipementPieces / EquipementMaillages (slots, attachments, rig pivots, anims) stay unchanged.
# Frame: gabarit studs of the R6 avatar: torso x+-1 y2..4 z+-0.5, head centre y4.625 (1.25), arms x+-1..2 y2..4,
# legs x+-0..1 y0..2. +X = character's LEFT, +Y up, +Z = FRONT. Pairs authored LEFT (+X), right mirrored.
# Animated parties keep their robot centre on the pivot (piece, manette, wallet, pieces, trouNoir, vapeur, cape, capuche).
# Sets (tower -> set): cyber=Yard, gaming=Thorn, hacking=Swamp, crypto=Mines, thermique=Meadow, nightmare=Grove,
#                      infinite=Maze, zeroday=Blight.
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(HERE, '..', '..', 'grafting', 'src')))
from glib import G, octo, hring, disc, discx, leaf, flower, cylx
GL = 'Glow'

SETS = {'firewallVisor': 'Yard', 'dataRunners': 'Yard', 'rgbWristbands': 'Thorn', 'controllerHolster': 'Thorn',
        'hackerHoodie': 'Swamp', 'katanaExe': 'Swamp', 'minersHelmet': 'Mines', 'coldWalletBelt': 'Mines',
        'heatsinkGauntlets': 'Meadow', 'liquidCooledBoots': 'Meadow', 'neckHeadset': 'Grove', 'controllerChain': 'Grove',
        'endlessCoat': 'Maze', 'singularityWings': 'Maze', 'weldGloves': 'Blight', 'magnetBoots': 'Blight',
        'platedVest': 'Blight', 'scannerVisor': 'Blight', 'cableCape': 'Blight'}


# =========================================================================== YARD (cyber)
def straw_hat():                                        # firewallVisor, common, tete
    g = G('firewallVisor', 'Straw Sun Hat', 'common', '#FFE56B')
    s = g.part('visiere')
    octo(s, 'Straw2', 0, 0, 1.25, 4.96, 5.06, n=12)                                     # brim
    octo(s, 'Straw', 0, 0, 1.12, 5.06, 5.11, n=12)
    hring(s, 'Straw2', 0, 0, 1.18, 1.32, 4.93, 5.04, n=12)                              # brim edge
    octo(s, 'Straw', 0, 0, 0.74, 5.0, 5.62, n=10)                                       # crown
    octo(s, 'Straw2', 0, 0, 0.62, 5.62, 5.72, n=10)
    octo(s, 'Straw', 0, 0, 0.5, 5.72, 5.8, n=10)
    hring(s, 'Straw2', 0, 0, 0.73, 0.775, 5.42, 5.48, n=10)                             # weave rings
    hring(s, 'Straw2', 0, 0, 0.73, 0.775, 5.54, 5.58, n=10)
    hring(s, 'Red', 0, 0, 0.72, 0.8, 5.1, 5.3, n=10)                                    # gingham band
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        s.ob('White', (0.8 * math.cos(a), 5.2, 0.8 * math.sin(a)), (0.06, 0.05, 0.06), rot=(0, -a, 0))
    flower(s, 0.42, 5.24, 0.74, 0.8, 0.26, 'White', GL, n=6)                            # daisy, glowing heart
    leaf(s, 'Leaf', (0.25, 5.15, 0.77), (-0.05, 5.0, 0.86), 0.16, 0.04)
    for (x, z, a) in ((-0.2, 0.1, 0.4), (0.15, -0.15, 2.0), (0.0, 0.2, 4.0)):            # straw tufts on top
        s.ob('Straw2', (x, 5.86, z), (0.03, 0.08, 0.03), rot=(0.4, a, 0))
    s.b('Red', -0.95, -0.75, 5.06, 5.16, 0.6, 0.8)                                       # ladybug on the brim
    s.b('Dark', -0.97, -0.73, 5.06, 5.13, 0.79, 0.86)
    s.b('Dark', -0.86, -0.84, 5.16, 5.17, 0.6, 0.8)
    return g


def rain_boots():                                       # dataRunners, legendary, pieds
    g = G('dataRunners', 'Frog Rain Boots', 'legendary', '#7FE0FF')
    s = g.part('piedG')
    s.b('Rubber', 0.02, 1.10, 0.00, 0.14, -0.62, 0.98)                                  # sole
    for z in (-0.4, 0.0, 0.4, 0.8):
        s.b('Dark', 0.06, 1.06, -0.02, 0.02, z - 0.06, z + 0.06)
    s.b('Yel', 0.06, 1.06, 0.14, 0.58, -0.58, 0.80)                                     # foot
    s.b('Yel', 0.10, 1.02, 0.14, 0.46, 0.80, 0.96)                                      # toe
    s.b('Yel2', 0.04, 1.08, 0.58, 0.66, -0.58, 0.58)
    s.b('Yel', 0.04, 1.08, 0.66, 1.3, -0.56, 0.56)                                      # shaft
    s.b('Denim', 0.0, 1.12, 1.24, 1.44, -0.6, 0.6)                                      # turned-down denim cuff
    s.b('Denim2', 0.0, 1.12, 1.24, 1.28, -0.61, 0.61)
    for x in (0.15, 0.45, 0.75, 1.0):
        s.b('Denim2', x - 0.03, x + 0.03, 1.28, 1.44, 0.6, 0.63)
    for x in (0.3, 0.8):                                                                 # frog eyes on the toe
        s.b('Yel', x - 0.15, x + 0.15, 0.46, 0.66, 0.66, 0.88)
        s.b('White', x - 0.11, x + 0.11, 0.5, 0.64, 0.88, 0.91)
        s.b('Dark', x - 0.05, x + 0.05, 0.52, 0.6, 0.91, 0.93)
    s.b('Red', 0.36, 0.74, 0.22, 0.26, 0.96, 0.98)                                      # smile
    s.f(GL, 'S', 1.08, -0.45, 0.85, 0.16, 0.22, 0, 0.03)                                 # puddle-glow sole line
    s.f(GL, 'N', 0.04, -0.45, 0.85, 0.16, 0.22, 0, 0.03)
    s.b('Rubber', 0.4, 0.68, 0.9, 1.24, -0.64, -0.56)                                    # pull tab
    leaf(s, 'Leaf', (0.85, 1.4, -0.4), (1.25, 1.85, -0.75), 0.3, 0.06, up=(1, 0, 0))      # sprout from the cuff
    s.b('Leaf2', 0.82, 0.88, 1.38, 1.6, -0.42, -0.36)
    s.b(GL, 1.08, 1.11, 0.82, 1.0, -0.1, 0.1)                                           # raindrop badge
    s.b('Sky', 1.08, 1.1, 0.78, 1.04, -0.14, 0.14)
    g.mirror_of(s, 'piedD')
    return g


# =========================================================================== THORN (gaming)
def rose_bracers():                                     # rgbWristbands, uncommon, bras
    g = G('rgbWristbands', 'Rose Bracers', 'uncommon', '#FF5A7A')
    s = g.part('brasG')
    s.b('Lea', 1.00, 2.14, 2.24, 2.76, 0.50, 0.66)
    s.b('Lea', 1.00, 2.14, 2.24, 2.76, -0.62, -0.50)
    s.b('Lea', 2.00, 2.14, 2.24, 2.76, -0.62, 0.66)
    s.b('Lea2', 0.96, 1.00, 2.24, 2.76, -0.60, 0.62)
    s.b('Lea2', 0.96, 2.18, 2.18, 2.26, -0.66, 0.70)
    s.b('Lea2', 0.96, 2.18, 2.74, 2.82, -0.66, 0.70)
    for i in range(4):                                                                   # thorn vine wrap
        x = 1.1 + i * 0.28
        s.ob('Vine', (x, 2.5, 0.68), (0.16, 0.035, 0.03), rot=(0, 0, 0.8))
        s.spike('Vine', (x + 0.06, 2.56, 0.69), (x + 0.1, 2.62, 0.84), 0.06)
    for (y, z) in ((2.36, -0.4), (2.64, -0.1), (2.36, 0.2)):                             # thorns, outer side
        s.spike('Vine', (2.14, y, z), (2.32, y + 0.04, z), 0.07)
    # rose on the outer side
    discx(s, 'Rose2', 2.5, 0.22, 0.26, 2.14, 2.24, n=8)
    discx(s, 'Rose', 2.5, 0.22, 0.2, 2.24, 2.32, n=8, rot=0)
    discx(s, 'Rose2', 2.5, 0.22, 0.12, 2.32, 2.37, n=8)
    s.b(GL, 2.37, 2.4, 2.46, 2.54, 0.18, 0.26)                                          # dewdrop
    leaf(s, 'Leaf', (2.2, 2.4, 0.05), (2.22, 2.24, -0.3), 0.18, 0.05, up=(1, 0, 0))
    s.b(GL, 1.10, 1.90, 2.5, 2.53, 0.66, 0.69)                                          # glowing seam
    g.mirror_of(s, 'brasD')
    return g


def shears_holster():                                   # controllerHolster, mythic, taille
    g = G('controllerHolster', 'Pruning Shears Belt', 'mythic', '#FF4F7A')
    s = g.part('ceinture')
    s.b('Lea', -1.06, 1.06, 1.72, 2.06, 0.50, 0.62)
    s.b('Lea', -1.06, 1.06, 1.72, 2.06, -0.62, -0.50)
    s.b('Lea', 1.00, 1.08, 1.72, 2.06, -0.62, 0.62, sym=True)
    s.b('Lea2', -1.08, 1.08, 1.84, 1.9, -0.64, 0.64)
    s.b('Vine', -0.34, 0.34, 1.62, 2.16, 0.62, 0.72)                                     # rose buckle
    disc(s, 'Rose2', 0, 1.89, 0.2, 0.72, 0.78, n=8)
    disc(s, 'Rose', 0, 1.89, 0.14, 0.78, 0.82, n=8, rot=0)
    s.b(GL, -0.05, 0.05, 1.84, 1.94, 0.82, 0.84)
    for sx in (1, -1):
        s.spike('Vine', (0.34 * sx, 1.89, 0.67), (0.48 * sx, 1.95, 0.67), 0.06)
    s.b('Lea', -1.32, -1.06, 1.14, 1.96, -0.34, 0.38)                                    # holster (right hip)
    s.b('Lea2', -1.36, -1.04, 1.86, 2.02, -0.38, 0.42)
    s.f('Rose', 'N', -1.32, -0.2, 0.24, 1.3, 1.36, 0, 0.03, flat=True)
    s.rivets('Brass', 'N', -1.32, -0.24, 0.28, 1.7, 2, sz=0.07)
    s.b('Burlap', 0.80, 1.14, 1.46, 1.9, 0.30, 0.66)                                    # seed pouch (left)
    s.b('Twine', 0.78, 1.16, 1.84, 1.92, 0.28, 0.68)
    s.b('Leaf2', 0.94, 1.0, 1.92, 2.06, 0.45, 0.51)
    m = g.part('manette')                                # shears, centre (-1.5, 1.4375, 0)
    m.ob('Red', (-1.40, 1.12, -0.13), (0.06, 0.26, 0.07), rot=(0.35, 0, 0))             # handles
    m.ob('Red', (-1.40, 1.12, 0.13), (0.06, 0.26, 0.07), rot=(-0.35, 0, 0))
    m.ob('Dark', (-1.40, 0.88, -0.22), (0.07, 0.06, 0.08), rot=(0.35, 0, 0))
    m.ob('Dark', (-1.40, 0.88, 0.22), (0.07, 0.06, 0.08), rot=(-0.35, 0, 0))
    cylx(m, 'Brass', (-1.40, 1.42, 0.0), 0.08, 0.2, seg=8)                               # pivot bolt
    m.ob('Steel', (-1.43, 1.72, 0.04), (0.03, 0.3, 0.06), rot=(-0.12, 0, 0))            # blades
    m.ob('Steel', (-1.37, 1.72, -0.04), (0.03, 0.3, 0.06), rot=(0.12, 0, 0))
    m.ob('Brass', (-1.40, 1.32, 0.0), (0.03, 0.04, 0.12))                                # spring
    return g


# =========================================================================== SWAMP (hacking)
def swamp_apron():                                      # hackerHoodie, rare, torse
    g = G('hackerHoodie', 'Frog Gardener Apron', 'rare', '#B6FF5A')
    s = g.part('corps')
    s.b('Canvas', -0.62, 0.62, 3.0, 3.92, 0.5, 0.6)                                     # bib
    s.b('Canvas', -0.92, 0.92, 1.5, 3.0, 0.5, 0.62)                                     # skirt
    s.b('Canvas2', -0.96, 0.96, 1.42, 1.54, 0.5, 0.64)                                  # hem
    s.b('Canvas2', -0.66, 0.66, 3.86, 3.96, 0.5, 0.64)
    s.b('Twine', -1.06, 1.06, 2.4, 2.54, -0.62, -0.5)                                   # waist ties
    s.b('Twine', 1.0, 1.08, 2.4, 2.54, -0.6, 0.6, sym=True)
    s.b('Twine', 0.6, 0.7, 3.9, 4.06, -0.56, 0.5, sym=True)                             # neck strap
    s.b('Twine', -0.7, 0.7, 3.96, 4.06, -0.6, -0.5)
    s.b('Twine', -0.3, -0.18, 2.1, 2.4, -0.66, -0.62)                                   # bow tails
    s.b('Twine', 0.18, 0.3, 2.1, 2.4, -0.66, -0.62)
    s.b('Canvas2', -0.78, 0.78, 1.72, 2.3, 0.62, 0.7)                                   # big pocket
    s.b('Leaf2', -0.8, 0.8, 2.24, 2.32, 0.62, 0.72)
    s.b('Leaf2', -0.03, 0.03, 1.74, 2.26, 0.7, 0.72)
    s.b(W := 'Wood', -0.6, -0.5, 2.24, 2.62, 0.64, 0.7)                                 # trowel handle
    s.b('Steel', -0.64, -0.46, 2.62, 2.66, 0.62, 0.72) if False else None
    s.b('Lilac', 0.2, 0.62, 2.1, 2.32, 0.7, 0.74)                                       # lily-pad patch
    s.b('Lea2', -0.52, -0.2, 3.3, 3.66, 0.6, 0.68)                                      # chest pocket
    s.b('Glass', -0.44, -0.28, 3.5, 3.86, 0.62, 0.72)                                   # firefly jar
    s.b('Wood2', -0.46, -0.26, 3.86, 3.92, 0.62, 0.74)
    s.b(GL, -0.42, -0.30, 3.56, 3.74, 0.72, 0.74)
    for (x, y) in ((0.3, 3.5), (0.5, 3.2)):                                             # embroidered leaves
        leaf(s, 'Leaf', (x - 0.12, y - 0.08, 0.61), (x + 0.12, y + 0.1, 0.61), 0.12, 0.03)
    s.b('Brass', -0.6, -0.5, 3.84, 3.94, 0.6, 0.66); s.b('Brass', 0.5, 0.6, 3.84, 3.94, 0.6, 0.66)
    c = g.part('capuche')                                # frog hood on the back, centre (0, 3.6875, -0.8125)
    c.b('Canvas', -0.56, 0.56, 3.2, 4.18, -0.98, -0.64)
    c.b('Canvas2', -0.62, 0.62, 3.14, 3.26, -1.02, -0.62)
    c.b('Canvas', -0.5, 0.5, 4.18, 4.28, -0.96, -0.66)
    for sx in (-1, 1):                                                                   # frog eyes on top
        c.b('Canvas', 0.18 * sx - 0.14, 0.18 * sx + 0.14, 4.0, 4.3, -1.06, -0.9)
        c.b('White', 0.18 * sx - 0.1, 0.18 * sx + 0.1, 4.04, 4.26, -1.1, -1.06)
        c.b(GL, 0.18 * sx - 0.05, 0.18 * sx + 0.05, 4.1, 4.2, -1.12, -1.1)
    c.b('Pink2', -0.28, 0.28, 3.78, 3.82, -1.0, -0.98)                                   # mouth
    c.b('Leaf2', -0.4, -0.3, 3.4, 3.5, -1.0, -0.97); c.b('Leaf2', 0.25, 0.35, 3.5, 3.6, -1.0, -0.97)
    return g


def watering_can_pack():                                # katanaExe, mythic, dos
    g = G('katanaExe', 'Watering Can Pack', 'mythic', '#5FE6FF')
    m = g.part('fourreau')
    octo(m, 'Teal', 0.0, -1.0, 0.6, 2.3, 3.55, n=8, sx=1.0)                              # can body
    hring(m, 'Teal2', 0.0, -1.0, 0.58, 0.68, 2.3, 2.42, n=8)
    hring(m, 'Teal2', 0.0, -1.0, 0.58, 0.68, 3.43, 3.55, n=8)
    octo(m, 'Teal2', 0.0, -1.0, 0.45, 3.55, 3.62, n=8)
    m.b('Teal2', -0.08, 0.08, 3.62, 4.0, -1.42, -1.3)                                    # handle arch
    m.b('Teal2', -0.08, 0.08, 3.9, 4.0, -1.42, -0.6)
    m.b('Teal2', -0.08, 0.08, 3.62, 4.0, -0.72, -0.6)
    m.b('Lea', 0.36, 0.6, 2.5, 4.02, -0.56, -0.48, sym=True)                             # straps
    m.b('Lea', 0.36, 0.6, 3.96, 4.06, -0.56, 0.12, sym=True)
    m.b('Lea2', -0.62, 0.62, 2.62, 2.74, -0.6, -0.5)
    disc(m, 'Lilac', 0.0, 2.95, 0.22, -1.6, -1.56, n=8)                                   # lily sticker
    disc(m, 'Yel', 0.0, 2.95, 0.08, -1.62, -1.58, n=6)
    m.rivets('Brass', 'K', -1.55, -0.4, 0.4, 3.3, 3, sz=0.07) if False else None
    s = g.part('lame')                                   # spout over the right shoulder
    s.taper('Teal', (-0.45, 2.62, -1.0), (-1.02, 4.22, -1.0), 0.24, 0.24, 0.16, 0.16, up=(0, 0, 1))
    s.taper('Teal2', (-0.45, 2.5, -1.0), (-0.6, 2.9, -1.0), 0.3, 0.3, 0.3, 0.3, up=(0, 0, 1))
    disc(s, 'Brass', -1.08, 4.38, 0.22, -1.12, -0.88, n=8)                               # sprinkler rose
    s.ob('Brass', (-1.05, 4.3, -1.0), (0.12, 0.1, 0.12))
    for (x, y) in ((-1.1, 4.44), (-1.02, 4.36), (-1.16, 4.32), (-1.0, 4.46)):
        s.b('Dark', x - 0.025, x + 0.025, y - 0.025, y + 0.025, -0.88, -0.86)
    s.taper(GL, (-0.5, 2.75, -0.88), (-0.98, 4.1, -0.88), 0.05, 0.03, 0.05, 0.03, up=(0, 0, 1))   # water line
    for (x, y, z) in ((-1.25, 4.6, -1.0), (-1.38, 4.4, -0.9), (-1.2, 4.78, -0.92)):            # drops
        s.b(GL, x - 0.04, x + 0.04, y - 0.05, y + 0.05, z - 0.04, z + 0.04)
    return g


# =========================================================================== MINES (crypto)
def mushroom_helmet():                                  # minersHelmet, uncommon, tete
    g = G('minersHelmet', 'Mushroom Lamp Helmet', 'uncommon', '#FFE37A')
    s = g.part('casque')
    octo(s, 'Cream', 0, 0.05, 0.98, 4.9, 4.98, n=12)                                     # gills
    octo(s, 'Red', 0, 0.05, 1.04, 4.98, 5.16, n=12)                                      # cap
    octo(s, 'Red', 0, 0.05, 0.9, 5.16, 5.42, n=12)
    octo(s, 'Red', 0, 0.05, 0.72, 5.42, 5.62, n=12)
    octo(s, 'Red', 0, 0.05, 0.46, 5.62, 5.76, n=12)
    for (x, y, z, w) in ((0.55, 5.25, 0.62, 0.14), (-0.6, 5.3, 0.5, 0.12), (0.0, 5.5, 0.68, 0.12),
                         (-0.35, 5.55, -0.5, 0.13), (0.62, 5.3, -0.5, 0.12), (0.2, 5.7, -0.2, 0.12),
                         (-0.8, 5.1, -0.2, 0.1), (0.85, 5.08, 0.1, 0.1)):
        s.b('Cream', x - w, x + w, y - 0.05, y + 0.05, z - w, z + w)                     # spots (slabs)
    hring(s, 'Wood', 0, 0.05, 0.86, 0.96, 4.98, 5.08, n=12)                              # root band
    s.b('Wood2', 0.70, 0.92, 4.80, 5.10, -0.40, 0.30)                                    # side lamp mount (left)
    s.b('Cream', 0.74, 0.86, 5.1, 5.3, 0.36, 0.5)                                        # glowshroom lamp
    octo(s, GL, 0.8, 0.43, 0.2, 5.3, 5.42, n=6)
    octo(s, GL, 0.8, 0.43, 0.12, 5.42, 5.48, n=6)
    s.b('Leaf2', -0.04, 0.04, 5.3, 5.58, 0.70, 0.8)                                      # flower stalk
    p = g.part('piece')                                  # spinning daisy, centre (0.0625, 5.4375, 0.875)
    cx, cy, cz = 0.0625, 5.4375, 0.875
    for i in range(6):
        a = 2 * math.pi * i / 6
        p.ob('Yel', (cx + 0.19 * math.cos(a), cy + 0.19 * math.sin(a), cz), (0.11, 0.06, 0.05), rot=(0, 0, a))
    disc(p, 'Orange', cx, cy, 0.1, cz - 0.07, cz + 0.07, n=6)
    return g


def seed_belt():                                        # coldWalletBelt, epic, taille
    g = G('coldWalletBelt', 'Seed Pouch Belt', 'epic', '#FFB347')
    s = g.part('ceinture')
    s.b('Lea', -1.08, 1.08, 1.52, 1.98, 0.50, 0.62)
    s.b('Lea', -1.08, 1.08, 1.52, 1.98, -0.62, -0.50)
    s.b('Lea', 1.00, 1.10, 1.52, 1.98, -0.62, 0.62, sym=True)
    s.b('Lea2', -1.10, 1.10, 1.50, 1.56, -0.64, 0.64)
    s.b('Lea2', -1.10, 1.10, 1.94, 2.00, -0.64, 0.64)
    s.rivets('Wood', 'F', 0.62, -1.0, 1.0, 1.75, 8, sz=0.08, t=0.05)
    s.rivets('Wood', 'K', -0.62, -1.0, 1.0, 1.75, 6, sz=0.08, t=0.05)
    disc(s, 'Bark', 0, 1.75, 0.3, 0.62, 0.72, n=6)                                       # root-knot buckle
    disc(s, 'Wood', 0, 1.75, 0.18, 0.72, 0.78, n=6)
    s.b('Bark2', -0.04, 0.04, 1.62, 1.88, 0.76, 0.8)
    for sx in (1, -1):                                                                   # burlap seed pouches
        x0, x1 = sorted((sx * 1.04, sx * 1.3))
        s.b('Burlap', x0, x1, 1.3, 1.9, -0.3, 0.3)
        s.b('Twine', min(x0, x1) - 0.02, max(x0, x1) + 0.02, 1.82, 1.9, -0.32, 0.32)
        s.b('Acorn', x0 + 0.04, x1 - 0.04, 1.9, 1.98, -0.12, 0.12)
    p = g.part('pieces')                                 # hanging seed-bead garland, pivot (0, 1.5625, 0.75)
    pts = [(-0.95, 1.56, 0.68), (-0.6, 1.24, 0.70), (-0.2, 1.06, 0.70), (0.2, 1.06, 0.70), (0.6, 1.24, 0.70),
           (0.95, 1.56, 0.68)]
    p.chain('Twine', pts, 0.05, 0.05, step=0.14, kinds=['Twine', 'Acorn', 'Twine', 'Leaf2'])
    for x in (-0.55, 0.0, 0.55):                                                         # acorns
        y = 1.10 if x == 0 else 1.22
        octo(p, 'Acorn', x, 0.71, 0.09, y - 0.22, y - 0.06, n=6)
        octo(p, 'Wood2', x, 0.71, 0.11, y - 0.07, y, n=6)
    w = g.part('wallet')                                 # glowing seed jar, pivot top (0.0625, 2.0, 0.8125)
    w.b('Glass', -0.10, 0.22, 1.22, 1.84, 0.66, 0.86)
    w.b('Wood', -0.12, 0.24, 1.84, 1.96, 0.64, 0.88)
    w.b('Twine', -0.12, 0.24, 1.7, 1.75, 0.64, 0.88)
    w.b('Wood2', 0.02, 0.10, 1.94, 2.02, 0.72, 0.80)
    w.b(GL, -0.06, 0.18, 1.26, 1.62, 0.86, 0.89)
    for (x, y) in ((0.0, 1.68), (0.12, 1.72)):
        w.b('Acorn', x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.86, 0.9)
    return g


# =========================================================================== MEADOW (thermique)
def sunflower_gloves():                                 # heatsinkGauntlets, rare, bras
    g = G('heatsinkGauntlets', 'Sunflower Gloves', 'rare', '#FFD23F')
    s = g.part('gantG')
    s.b('Cream', 0.96, 2.12, 1.90, 2.86, -0.60, 0.60)                                    # canvas glove
    s.b('Grass', 0.92, 2.16, 2.80, 3.04, -0.66, 0.66)                                    # cuff
    s.b('Leaf2', 0.92, 2.16, 2.76, 2.82, -0.67, 0.67)
    for i in range(5):                                                                   # leaf fringe on the cuff
        x = 1.02 + i * 0.25
        leaf(s, 'Leaf', (x, 3.0, 0.62), (x, 3.22, 0.7), 0.16, 0.05)
    for i in range(4):                                                                   # leather finger tips
        x0 = 1.0 + i * 0.28
        s.b('Lea', x0, x0 + 0.24, 1.84, 2.06, 0.5, 0.66)
    s.b('Lea', 0.98, 2.1, 1.84, 1.96, -0.62, 0.62)
    s.b('Lea2', 1.3, 1.8, 2.2, 2.26, 0.6, 0.64)                                          # stitch
    # sunflower patch on the outer side
    for i in range(10):
        a = 2 * math.pi * i / 10
        s.ob('Yel' if i % 2 else 'Yel2', (2.18, 2.38 + 0.26 * math.sin(a), 0.26 * math.cos(a)), (0.04, 0.07, 0.14),
             rot=(-a + math.pi / 2, 0, 0))
    discx(s, 'Brown', 2.38, 0.0, 0.17, 2.12, 2.24, n=8)
    discx(s, GL, 2.38, 0.0, 0.09, 2.24, 2.27, n=8)
    s.b(GL, 1.4, 1.48, 2.6, 2.68, 0.6, 0.63)                                             # dew drops
    s.b(GL, 1.7, 1.76, 2.4, 2.46, 0.6, 0.63)
    g.mirror_of(s, 'gantD')
    return g


def dew_boots():                                        # liquidCooledBoots, legendary, pieds
    g = G('liquidCooledBoots', 'Dewdrop Boots', 'legendary', '#7FE8FF')
    s = g.part('botteG')
    s.b('Rubber', 0.00, 1.12, 0.00, 0.14, -0.64, 1.00)
    s.b('Grass', 0.04, 1.08, 0.14, 0.62, -0.60, 0.80)
    s.b('Leaf2', 0.10, 1.02, 0.14, 0.40, 0.80, 0.98)                                     # toe cap
    s.b('Grass', 0.06, 1.06, 0.62, 1.2, -0.58, 0.58)
    s.b('Leaf2', 0.04, 1.08, 0.58, 0.66, -0.62, 0.62)
    for i in range(6):                                                                   # leaf-fringe cuff
        a = 2 * math.pi * i / 6
        x, z = 0.56 + 0.52 * math.cos(a), 0.52 * math.sin(a)
        leaf(s, 'Leaf' if i % 2 else 'Moss', (0.56 + 0.4 * math.cos(a), 1.16, 0.4 * math.sin(a)),
             (0.56 + 0.72 * math.cos(a), 1.48, 0.72 * math.sin(a)), 0.3, 0.06, up=(-math.sin(a), 0, math.cos(a)))
    flower(s, 0.56, 0.9, 0.58, 0.62, 0.2, 'White', 'Yel', n=6)                           # daisy patch (front)
    s.b('Glass', 0.30, 0.82, 0.30, 0.9, -0.76, -0.58)                                    # dew bulb on the heel
    s.b('Sky', 0.38, 0.74, 0.34, 0.66, -0.78, -0.76)
    s.b('Brass', 0.28, 0.84, 0.86, 0.94, -0.78, -0.56)
    s.b('Sky', 0.10, 1.0, 0.06, 0.10, 0.98, 1.01)
    v = g.part('vapeurG', neon_whole=True)               # water splash, centre (0.5625, -0.125, 0.0625)
    cx, cy, cz = 0.5625, -0.125, 0.0625
    for i in range(6):
        a = 2 * math.pi * i / 6
        v.b('Sky', cx + 0.3 * math.cos(a) - 0.06, cx + 0.3 * math.cos(a) + 0.06, cy - 0.06, cy + 0.06 + 0.05 * (i % 2),
            cz + 0.3 * math.sin(a) - 0.06, cz + 0.3 * math.sin(a) + 0.06)
    v.b('Sky', cx - 0.12, cx + 0.12, cy - 0.11, cy + 0.0, cz - 0.12, cz + 0.12)
    g.mirror_of(s, 'botteD')
    g.mirror_of(v, 'vapeurD')
    return g


# =========================================================================== GROVE (nightmare)
def ivy_scarf():                                        # neckHeadset, epic, cou
    g = G('neckHeadset', 'Ivy Scarf & Bumblebee', 'epic', '#C6FF6A')
    s = g.part('casque')
    hring(s, 'Wither', 0, 0, 0.62, 0.86, 3.92, 4.1, n=8)                                  # wrap
    hring(s, 'Wither2', 0, 0, 0.6, 0.82, 4.1, 4.28, n=8, rot=0)
    hring(s, 'Moss', 0, 0, 0.66, 0.88, 4.0, 4.04, n=8)                                     # stripe
    s.b('Wither', -0.62, -0.3, 3.82, 4.18, 0.62, 0.86)                                    # knot
    s.b('Wither2', -0.56, -0.36, 3.86, 4.14, 0.86, 0.9)
    s.b('Wither', -0.6, -0.36, 2.9, 3.86, 0.56, 0.68)                                     # tails
    s.b('Wither2', -0.32, -0.1, 3.1, 3.86, 0.55, 0.65)
    for (x0, x1, y) in ((-0.6, -0.36, 2.9), (-0.32, -0.1, 3.1)):
        for i in range(3):
            x = x0 + (x1 - x0) * (i + 0.5) / 3
            s.b('Moss', x - 0.03, x + 0.03, y - 0.14, y, 0.58, 0.64)
        s.b('Moss', x0, x1, y + 0.3, y + 0.36, 0.64, 0.7)
    for (x, y, z) in ((0.55, 4.18, 0.62), (0.75, 4.1, 0.2), (-0.7, 4.15, -0.3), (0.2, 4.2, -0.78)):   # ivy leaves
        leaf(s, 'Leaf2', (x, y, z), (x * 1.2, y + 0.18, z * 1.2 + 0.02), 0.2, 0.05)
    for (x, y, z) in ((0.62, 4.24, 0.66), (-0.48, 3.5, 0.69), (-0.2, 3.3, 0.67)):         # glowing berries
        s.b(GL, x - 0.05, x + 0.05, y - 0.05, y + 0.05, z - 0.03, z + 0.05)
    m = g.part('micro')                                  # bumblebee, centre (0.875, 4.25, 0.6875)
    m.b('Yel', 0.77, 0.98, 4.15, 4.35, 0.52, 0.84)
    m.b('Dark', 0.765, 0.985, 4.145, 4.355, 0.6, 0.66)
    m.b('Dark', 0.765, 0.985, 4.145, 4.355, 0.72, 0.77)
    m.b('Dark', 0.8, 0.95, 4.18, 4.32, 0.84, 0.9)                                         # face
    m.b(GL, 0.81, 0.85, 4.25, 4.3, 0.9, 0.92); m.b(GL, 0.9, 0.94, 4.25, 4.3, 0.9, 0.92)   # eyes
    m.b('White', 0.70, 0.86, 4.35, 4.4, 0.6, 0.76); m.b('White', 0.89, 1.05, 4.35, 4.4, 0.6, 0.76)   # wings
    m.b('Dark', 0.86, 0.89, 4.18, 4.22, 0.48, 0.52)                                       # stinger
    return g


def acorn_amulet():                                     # controllerChain, mythic, cou
    g = G('controllerChain', 'Glowing Acorn Amulet', 'mythic', '#FFC94A')
    s = g.part('chaine')
    pts = [(0.0, 3.50, 0.60), (0.40, 3.62, 0.56), (0.64, 3.86, 0.30), (0.70, 4.02, -0.10), (0.56, 4.08, -0.52),
           (0.0, 4.10, -0.66)]
    s.chain('Vine', pts, 0.06, 0.06, step=0.14, kinds=['Vine', 'Leaf2'], sym=True)
    for (x, y, z) in ((0.52, 3.72, 0.46), (0.69, 3.95, 0.1), (0.66, 4.06, -0.32)):
        leaf(s, 'Leaf', (x, y, z), (x + 0.18, y - 0.1, z + 0.12), 0.14, 0.04)
        leaf(s, 'Leaf', (-x, y, z), (-x - 0.18, y - 0.1, z + 0.12), 0.14, 0.04)
    s.b('Wood2', -0.09, 0.09, 3.38, 3.56, 0.54, 0.68)
    m = g.part('manette')                                # acorn pendant, pivot top (0, 3.4375, 0.625)
    m.b('Wood2', -0.05, 0.05, 3.28, 3.44, 0.6, 0.68)                                      # stem loop
    octo(m, 'Wood2', 0, 0.66, 0.26, 3.1, 3.28, n=8)                                       # cap
    octo(m, 'Bark', 0, 0.66, 0.31, 2.98, 3.1, n=8)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        m.b('Wood', 0.29 * math.cos(a) - 0.04, 0.29 * math.cos(a) + 0.04, 3.0, 3.08,
            0.66 + 0.29 * math.sin(a) - 0.04, 0.66 + 0.29 * math.sin(a) + 0.04)
    octo(m, 'Acorn', 0, 0.66, 0.27, 2.74, 2.98, n=8)                                      # nut
    octo(m, 'Acorn', 0, 0.66, 0.2, 2.6, 2.74, n=8)
    octo(m, 'Acorn', 0, 0.66, 0.09, 2.52, 2.6, n=8)
    m.b(GL, -0.1, 0.1, 2.68, 2.92, 0.9, 0.93)                                             # glowing crack / gem
    m.b(GL, -0.04, 0.04, 2.62, 2.96, 0.89, 0.92)
    return g


# =========================================================================== MAZE (infinite)
def topiary_coat():                                     # endlessCoat, epic, torse (+ collar, tails)
    g = G('endlessCoat', 'Topiary Hedge Coat', 'epic', '#58B947')
    s = g.part('corps')
    s.b('Hedge', -1.06, 1.06, 2.00, 4.12, -0.62, -0.50)
    s.b('Hedge', 1.00, 1.08, 2.00, 4.08, -0.56, 0.56, sym=True)
    s.b('Hedge', 0.10, 1.06, 2.10, 4.08, 0.50, 0.62, sym=True)
    for (y0, y1) in ((3.1, 3.8), (2.3, 2.96)):                                            # clipped leaf blocks
        for (x0, x1) in ((0.18, 0.54), (0.58, 0.94)):
            s.b('Hedge2', x0, x1, y0, y1, 0.62, 0.7, sym=True)
    s.hull('Hedge2', [(0.10, 4.08, 0.62), (0.44, 4.08, 0.62), (0.10, 3.10, 0.62), (0.10, 4.08, 0.74),
                      (0.44, 4.08, 0.74), (0.10, 3.10, 0.74)], sym=True)                 # lapels
    s.b('White', -0.1, 0.1, 2.0, 4.08, 0.5, 0.6)                                          # trellis placket
    for y in (3.6, 3.2, 2.8, 2.4):
        s.b('White', -0.16, 0.16, y, y + 0.06, 0.58, 0.64)
    s.b('Twine', -1.08, 1.08, 2.00, 2.14, -0.64, 0.70)                                    # twine belt
    s.b('Wood', -0.18, 0.18, 1.96, 2.18, 0.66, 0.76)
    for y in (3.58, 3.30, 2.80, 2.52):
        s.b('Wood2', 0.20, 0.30, y, y + 0.08, 0.70, 0.76, sym=True)                       # wooden toggles
    flower(s, 0.62, 3.92, 0.72, 0.76, 0.16, 'Pink', 'Yel', n=5)                           # boutonniere
    for (x, y) in ((-0.5, 3.4), (0.4, 2.8), (-0.2, 2.4), (0.7, 3.6), (-0.8, 2.9), (0.1, 3.7)):   # back leaf tufts
        s.b('Hedge2', x - 0.14, x + 0.14, y - 0.14, y + 0.14, -0.7, -0.62)
    s.b('White', -0.9, 0.9, 3.95, 4.0, -0.66, -0.62)
    c = g.part('col')                                    # leafy collar (0, 4.1875, 0)
    c.b('Hedge', -0.74, 0.74, 4.06, 4.36, -0.74, -0.54)
    c.b('Hedge', 0.54, 0.74, 4.06, 4.36, -0.74, 0.40, sym=True)
    for i in range(7):
        x = -0.6 + i * 0.2
        c.b('Hedge2', x - 0.08, x + 0.08, 4.36, 4.48, -0.76, -0.56)
    for z in (-0.4, -0.1, 0.2):
        c.b('Hedge2', 0.56, 0.76, 4.36, 4.48, z - 0.08, z + 0.08, sym=True)
    t = g.part('panG')                                   # hedge coat tail, left thigh
    t.b('Hedge', 1.00, 1.10, 0.76, 2.00, -0.62, 0.40)
    t.b('Hedge', 0.00, 1.10, 0.76, 2.00, -0.62, -0.52)
    t.b('Hedge', 0.70, 1.10, 0.86, 2.00, 0.40, 0.56)
    for (x, z) in ((0.15, -0.6), (0.45, -0.6), (0.75, -0.6), (1.05, -0.3), (1.05, 0.0), (1.05, 0.3)):
        t.b('Hedge2', x - 0.1, x + 0.1, 0.66, 0.84, z - 0.1, z + 0.1)
    t.b('White', 1.10, 1.13, 0.94, 1.90, -0.10, 0.02)
    t.b('Hedge2', 0.10, 0.90, 1.0, 1.8, -0.66, -0.62)
    g.mirror_of(t, 'panD')
    return g


def butterfly_wings():                                  # singularityWings, secret, dos
    g = G('singularityWings', 'Butterfly Wings', 'secret', '#FF7AE6')
    s = g.part('aileG')
    s.b('Dark', 0.26, 0.70, 3.52, 4.26, -0.98, -0.62)                                     # root mount
    s.b('Lilac', 0.30, 0.66, 3.62, 4.16, -1.02, -0.98)
    s.plate('Navy', 'XY', [(0.6, 3.95), (2.6, 5.8), (3.55, 5.5), (3.4, 4.3), (0.7, 3.55)], -1.04, -0.92)   # upper
    s.plate('Sky', 'XY', [(0.85, 3.95), (2.6, 5.5), (3.25, 5.3), (3.15, 4.4), (0.9, 3.7)], -1.07, -0.95)
    s.plate('Pink', 'XY', [(1.2, 4.1), (2.4, 5.0), (2.8, 4.7), (1.3, 3.9)], -1.09, -0.97)
    s.plate('Navy', 'XY', [(0.6, 3.5), (2.7, 3.4), (2.9, 2.6), (2.0, 2.0), (0.7, 3.1)], -1.04, -0.92)    # lower
    s.plate('Sky', 'XY', [(0.85, 3.4), (2.55, 3.28), (2.7, 2.7), (2.0, 2.25), (0.9, 3.15)], -1.07, -0.95)
    for (x, y) in ((3.2, 5.35), (3.4, 4.9), (3.38, 4.5), (2.8, 3.25), (2.55, 2.5)):     # white edge spots
        s.b('White', x - 0.07, x + 0.07, y - 0.07, y + 0.07, -1.1, -1.06)
    for (a, b) in (((0.8, 3.85), (2.7, 5.3)), ((0.8, 3.8), (3.1, 4.6)), ((0.8, 3.3), (2.4, 2.5))):          # veins
        s.taper('Navy', (a[0], a[1], -1.08), (b[0], b[1], -1.08), 0.05, 0.03, 0.04, 0.03, up=(0, 0, 1))
    t = g.part('trouNoir')                               # spinning pinwheel flower (0.0625, 3.4375), about Z
    cx, cy = 0.0625, 3.4375
    t.ring_xy('Dark', cx, cy, 0.24, 0.34, -0.84, -0.6, n=8)
    for i in range(6):
        ang = 2 * math.pi * i / 6
        t.ob('Pink' if i % 2 else 'Pink2', (cx + 0.26 * math.cos(ang), cy + 0.26 * math.sin(ang), -0.88),
             (0.17, 0.07, 0.04), rot=(0, 0, ang + 0.5))
    disc(t, GL, cx, cy, 0.13, -0.96, -0.9, n=8)
    g.mirror_of(s, 'aileD')
    return g


# =========================================================================== BLIGHT (zeroday)
def doctor_gloves():                                    # weldGloves, rare, bras
    g = G('weldGloves', 'Plant Doctor Gloves', 'rare', '#B5FF3A')
    s = g.part('gantG')
    s.b('Purple', 0.92, 2.20, 2.56, 3.10, -0.66, 0.66)                                    # flared cuff
    s.b('Blight', 0.90, 2.22, 3.04, 3.14, -0.70, 0.70)
    s.b('Toxic', 0.94, 2.18, 2.64, 2.70, 0.66, 0.70)
    s.b('Blight2', 0.98, 2.06, 1.86, 2.56, -0.56, 0.56)                                   # hand
    s.b('Bone', 1.3, 1.74, 2.18, 2.30, 0.56, 0.62)                                        # leaf cross (plant doctor)
    s.b('Bone', 1.46, 1.58, 2.04, 2.44, 0.56, 0.62)
    leaf(s, 'Toxic', (1.52, 2.24, 0.64), (1.75, 2.42, 0.64), 0.12, 0.03)
    for i in range(4):
        x0 = 1.02 + i * 0.26
        s.b('Purple', x0, x0 + 0.22, 1.86, 2.06, 0.56, 0.66)
    s.b('White', 2.06, 2.30, 2.04, 2.62, -0.24, 0.24)                                     # spray bottle (outer side)
    s.b('Glass', 2.30, 2.32, 2.1, 2.5, -0.16, 0.16)
    s.b(GL, 2.32, 2.34, 2.12, 2.36, -0.12, 0.12)
    s.b('Dark', 2.1, 2.26, 2.62, 2.78, -0.1, 0.1)
    s.b('Dark', 2.14, 2.22, 2.7, 2.78, 0.1, 0.3)
    s.b(GL, 2.15, 2.21, 2.72, 2.76, 0.3, 0.34)
    s.b('Lea2', 2.04, 2.3, 2.3, 2.36, -0.26, 0.26)
    g.mirror_of(s, 'gantD')
    return g


def toadstool_boots():                                  # magnetBoots, epic, pieds
    g = G('magnetBoots', 'Toadstool Boots', 'epic', '#C0FF3A')
    s = g.part('botteG')
    s.b('Bone', 0.02, 1.10, 0.0, 0.14, -0.62, 0.92)                                       # bone sole
    s.b('Blight', 0.04, 1.08, 0.14, 0.60, -0.58, 0.78)
    s.b('Blight', 0.06, 1.06, 0.60, 1.10, -0.56, 0.56)
    s.b('Blight2', 0.04, 1.08, 1.04, 1.16, -0.60, 0.60)
    s.b('Blight2', 0.10, 1.02, 0.14, 0.44, 0.78, 0.92)
    for (x, z) in ((0.2, 0.9), (0.9, 0.9), (0.55, 0.95)):                                 # roots creeping on the toe
        s.b('Bark', x - 0.04, x + 0.04, 0.12, 0.3, z - 0.04, z + 0.04)
    # toadstools growing on the outer side
    for (y, z, r) in ((0.75, -0.15, 0.22), (0.45, 0.35, 0.16)):
        s.b('Bone', 1.08, 1.22, y - 0.12, y + 0.04, z - 0.05, z + 0.05)
        discx(s, 'Purple', y + 0.04, z, r, 1.16, 1.28, n=8)
        discx(s, 'Purple', y + 0.04, z, r * 0.65, 1.28, 1.33, n=8)
        s.b(GL, 1.33, 1.35, y + 0.0, y + 0.08, z - 0.06, z + 0.02)
        s.b(GL, 1.28, 1.34, y + 0.1, y + 0.14, z + r * 0.5, z + r * 0.5 + 0.06)
    s.f(GL, 'N', 0.04, -0.50, 0.50, 0.30, 0.36, 0, 0.03)
    s.b(GL, 0.20, 0.92, 0.12, 0.16, 0.92, 0.95)
    s.rivets('Bone', 'F', 0.56, 0.20, 0.92, 0.98, 3, sz=0.07)
    g.mirror_of(s, 'botteD')
    return g


def bark_vest():                                        # platedVest, legendary, torse
    g = G('platedVest', 'Bark Armor Vest', 'legendary', '#A6FF3A')
    s = g.part('corps')
    s.b('Bark2', -1.06, 1.06, 2.00, 4.04, 0.50, 0.60)
    s.b('Bark', 0.06, 0.98, 3.20, 3.98, 0.60, 0.74, sym=True)                             # chest bark plates
    s.b('Bark2', 0.14, 0.90, 3.28, 3.90, 0.74, 0.78, sym=True)
    for (x0, x1) in ((0.2, 0.3), (0.5, 0.58), (0.75, 0.82)):                              # bark grooves
        s.b('Bark', x0, x1, 3.3, 3.88, 0.78, 0.8, sym=True)
    for (y0, y1) in ((2.70, 3.06), (2.30, 2.64)):
        s.b('Bark', 0.06, 0.62, y0, y1, 0.60, 0.72, sym=True)
        s.b('Bark2', 0.66, 0.98, y0, y1, 0.60, 0.68, sym=True)
    s.b('Bark', -1.06, 1.06, 2.00, 2.24, 0.56, 0.70)
    s.b('Moss', 0.3, 0.7, 3.84, 3.98, 0.7, 0.78)                                          # moss patches
    s.b('Moss', -0.9, -0.5, 2.24, 2.3, 0.6, 0.72)
    s.b('Bark2', 1.00, 1.10, 2.00, 4.00, -0.56, 0.60, sym=True)
    s.b('Bark', -1.06, 1.06, 2.20, 3.98, -0.66, -0.50)
    for x in (-0.6, -0.2, 0.2, 0.6):
        s.b('Bark2', x - 0.06, x + 0.06, 2.3, 3.9, -0.7, -0.66)
    s.rivets('Bone', 'F', 0.80, 0.20, 0.86, 3.84, 3, sz=0.06, sym=True)                    # bone toggles
    s.b(GL, -0.04, 0.04, 2.30, 3.98, 0.60, 0.70)                                          # glowing sap seams
    s.b(GL, 0.10, 0.94, 3.14, 3.18, 0.74, 0.78, sym=True)
    s.b(GL, 0.64, 0.66, 2.32, 3.04, 0.68, 0.72, sym=True)
    c = g.part('col')                                    # thorny bark gorget
    c.b('Bark', -0.62, 0.62, 3.98, 4.20, 0.30, 0.66)
    c.b('Bark', 0.42, 0.66, 3.98, 4.20, -0.64, 0.66, sym=True)
    c.b('Bark2', -0.66, 0.66, 4.16, 4.24, 0.26, 0.70)
    c.b('Bark2', -0.66, 0.66, 3.98, 4.18, -0.68, -0.44)
    for x in (-0.45, -0.15, 0.15, 0.45):
        c.spike('Bark2', (x, 4.22, 0.6), (x, 4.42, 0.74), 0.08)
    return g


def nightbloom_crown():                                 # scannerVisor, mythic, tete
    g = G('scannerVisor', 'Nightbloom Flower Crown', 'mythic', '#E07BFF')
    s = g.part('visiere')
    hring(s, 'Vine', 0, 0, 0.68, 0.8, 5.0, 5.12, n=10)                                   # vine ring
    hring(s, 'Leaf2', 0, 0, 0.7, 0.82, 5.12, 5.16, n=10, rot=0)
    for i in range(10):                                                                  # thorns + leaves
        a = 2 * math.pi * (i + 0.5) / 10
        x, z = 0.8 * math.cos(a), 0.8 * math.sin(a)
        if i % 2:
            leaf(s, 'Leaf2', (x, 5.08, z), (1.05 * math.cos(a + 0.3), 5.0, 1.05 * math.sin(a + 0.3)), 0.14, 0.04,
                 up=(0, 1, 0))
        else:
            s.spike('Vine', (x, 5.1, z), (x * 1.18, 5.22, z * 1.18), 0.05)
    for i in range(7):                                                                   # dark blooms, glowing hearts
        a = math.pi / 2 + 2 * math.pi * i / 7
        x, z = 0.8 * math.cos(a), 0.8 * math.sin(a)
        r = 0.2 if i == 0 else 0.15
        for k in range(5):
            b = 2 * math.pi * k / 5
            s.ob('Blight2' if k % 2 else 'Purple', (x + r * 0.6 * math.cos(b), 5.2, z + r * 0.6 * math.sin(b)),
                 (r * 0.45, 0.05, r * 0.28), rot=(0, -b, 0))
        octo(s, GL, x, z, r * 0.35, 5.2, 5.3, n=6)
    # big front-left bloom
    flower(s, 0.38, 5.2, 0.7, 0.8, 0.3, 'Purple', 'Blight2', n=6)
    s.b(GL, 0.34, 0.42, 5.16, 5.24, 0.82, 0.86)
    return g


def leaf_cape():                                        # cableCape, secret, dos
    g = G('cableCape', 'Thornvine Leaf Cape', 'secret', '#9DFF4A')
    e = g.part('epaules')                                # leafy shoulder mantle
    e.b('Vine', -0.98, 0.98, 3.70, 4.06, -0.70, -0.52)
    e.b('Blight', -1.02, 1.02, 4.02, 4.12, -0.74, 0.20)
    for i in range(6):
        x = -0.85 + i * 0.34
        leaf(e, 'Leaf2' if i % 2 else 'Vine', (x, 4.12, -0.2), (x * 1.1, 3.9, -0.78), 0.32, 0.06, up=(0, 1, 0.3))
    e.b('Vine', 0.70, 1.02, 3.80, 4.12, -0.60, 0.30, sym=True)
    disc(e, 'Bone', 0.0, 3.9, 0.16, -0.8, -0.72, n=6)                                    # bone brooch
    for sx in (-1, 1):
        e.spike('Bark2', (0.12 * sx, 3.9, -0.78), (0.32 * sx, 4.0, -0.8), 0.05)
    e.b('Blight', -0.90, 0.90, 3.56, 3.70, -0.76, -0.56)
    c = g.part('cape')                                   # hanging leaves, pivot top (0, 3.62, -0.68)
    rows = [(3.5, 2.75, (-0.66, -0.22, 0.22, 0.66)), (2.85, 2.05, (-0.78, -0.39, 0.0, 0.39, 0.78)),
            (2.15, 1.25, (-0.66, -0.22, 0.22, 0.66))]
    for j, (ya, yb, xs) in enumerate(rows):
        z = -0.70 - 0.05 * j
        for i, x in enumerate(xs):
            kd = ('Vine', 'Leaf2', 'Blight2')[(i + j) % 3]
            leaf(c, kd, (x, ya, z), (x * 1.05, yb, z - 0.04), 0.46, 0.07, up=(0, 0, 1), mid=0.45)
            c.taper('Toxic', (x, ya - 0.05, z - 0.05), (x * 1.04, yb + 0.12, z - 0.07), 0.04, 0.03, 0.03, 0.03,
                    up=(0, 0, 1))
            c.b(GL, x * 1.05 - 0.04, x * 1.05 + 0.04, yb + 0.02, yb + 0.1, z - 0.1, z - 0.04)
    c.b('Blight', -0.92, 0.92, 3.40, 3.58, -0.86, -0.60)
    return g


ALL = [straw_hat, rain_boots, rose_bracers, shears_holster, swamp_apron, watering_can_pack, mushroom_helmet,
       seed_belt, sunflower_gloves, dew_boots, ivy_scarf, acorn_amulet, topiary_coat, butterfly_wings,
       doctor_gloves, toadstool_boots, bark_vest, nightbloom_crown, leaf_cape]
