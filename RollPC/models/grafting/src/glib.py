# glib: shared garden helpers for the Grafting Station + garden gear (Roll A Plant!).
# Built on the robot gear toolkit (models/gear/src: gearlib -> lib6/lib2/tlib). Coordinates: gabarit studs,
# +X = left of the character / machine, +Y up, +Z = FRONT. All shapes are convex hulls (bricks), no smooth forms.
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
GEAR_SRC = os.path.normpath(os.path.join(HERE, '..', '..', 'gear', 'src'))
for d in (GEAR_SRC, HERE):
    if d not in sys.path: sys.path.insert(0, d)
import gearlib
from gearlib import Gear, hexrgb
from lib2 import cyl
from mathutils import Vector

# garden palette (vertex colours, studs overlay on top)
PAL = {
    'Wood': '#B9824B', 'Wood2': '#7C4F2B', 'Plank': '#D39A5E', 'Bark': '#5B4636', 'Bark2': '#3E2F25',
    'Clay': '#D66B3A', 'Clay2': '#A9502A', 'Soil': '#4B2F1F', 'Stone': '#A8A397', 'Stone2': '#7E7A70',
    'Leaf': '#5DBB3F', 'Leaf2': '#3C8A2E', 'Moss': '#93CC4A', 'Hedge': '#2E8B3E', 'Hedge2': '#58B947',
    'Vine': '#2F6B2A', 'Brass': '#E2B341', 'Iron': '#34363C', 'Dark': '#2A2C30', 'Glass': '#BFE6EE',
    'Cream': '#F4E7C6', 'White': '#F5F5EF', 'Red': '#D9443A', 'Rose': '#D2264B', 'Rose2': '#9E1B3A',
    'Pink': '#FF8FB8', 'Pink2': '#E0608F', 'Yel': '#FFD23F', 'Yel2': '#E8A920', 'Orange': '#F08A2E',
    'Straw': '#EBC867', 'Straw2': '#C99A3E', 'Denim': '#3E6FB0', 'Denim2': '#2C4F86', 'Lea': '#8A4E2C',
    'Lea2': '#63371E', 'Canvas': '#5E8F6A', 'Canvas2': '#47705A', 'Teal': '#4E9C93', 'Teal2': '#367068',
    'Burlap': '#C8A46A', 'Acorn': '#C98B4A', 'Wither': '#7A5C9E', 'Wither2': '#55407A', 'Sky': '#7FD0FF',
    'Sky2': '#3C7FC0', 'Navy': '#2B3A7A', 'Blight': '#3A2A4A', 'Blight2': '#5A3E72', 'Toxic': '#8FD13A',
    'Purple': '#8A3FBF', 'Bone': '#D8CFC0', 'Steel': '#C9CFD8', 'Twine': '#C9A86A', 'Sun': '#FFC928',
    'Brown': '#6B4226', 'Grass': '#5FAF3F', 'Rubber': '#2F3A2C', 'Mud': '#6B5235', 'Lilac': '#B89BE0',
}


def G(objet, label, rarity, glow):
    g = Gear(objet, label, rarity, glow=glow)
    for k, v in PAL.items(): g.cols[k] = hexrgb(v)
    return g


def octo(s, kind, cx, cz, r, y0, y1, n=8, rot=None, sx=1.0, flat=False):
    """horizontal n-gon prism (convex), circumradius r, x stretched by sx"""
    rot = math.pi / n if rot is None else rot
    pts = []
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        x, z = cx + r * sx * math.cos(a), cz + r * math.sin(a)
        pts += [(x, y0, z), (x, y1, z)]
    s.hull(kind, pts, flat=flat)


def hring(s, kind, cx, cz, r0, r1, y0, y1, n=8, rot=None, sx=1.0):
    rot = math.pi / n if rot is None else rot
    for i in range(n):
        a0 = rot + 2 * math.pi * i / n; a1 = rot + 2 * math.pi * (i + 1) / n
        q = [(cx + r * sx * math.cos(a), cz + r * math.sin(a)) for a in (a0, a1) for r in (r0, r1)]
        s.hull(kind, [(u, y, v) for (u, v) in q for y in (y0, y1)])


def disc(s, kind, cx, cy, r, z0, z1, n=8, rot=None, sy=1.0, flat=False):
    """n-gon prism facing +Z"""
    rot = math.pi / n if rot is None else rot
    pts = []
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        pts += [(cx + r * math.cos(a), cy + r * sy * math.sin(a), z) for z in (z0, z1)]
    s.hull(kind, pts, flat=flat)


def discx(s, kind, cy, cz, r, x0, x1, n=8, rot=None, flat=False):
    """n-gon prism facing +X"""
    rot = math.pi / n if rot is None else rot
    pts = []
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        pts += [(x, cy + r * math.sin(a), cz + r * math.cos(a)) for x in (x0, x1)]
    s.hull(kind, pts, flat=flat)


def leaf(s, kind, a, b, w, t, up=(0, 0, 1), mid=0.45, flat=False):
    """diamond leaf from a (stem) to b (tip), width w at fraction mid, thickness t along `up`"""
    a, b = Vector(a), Vector(b); d = (b - a)
    u = Vector(up); side = d.cross(u)
    if side.length < 1e-5: side = d.cross(Vector((1, 0, 0)))
    side.normalize(); nrm = side.cross(d.normalized()).normalized()
    m = a + d * mid
    pts = []
    for p in (a + side * w * 0.08, a - side * w * 0.08, m + side * w / 2, m - side * w / 2, b):
        for k in (-t / 2, t / 2):
            pts.append(tuple(p + nrm * k))
    s.hull(kind, pts, flat=flat)


def pix(s, kind, rows, cx, cy, p, z0, z1):
    """pixel art in the XY plane facing +Z, centred on (cx, cy); '#' = filled. Horizontal runs merged.
    Column 0 is on the viewer's LEFT (-X) when seen from the front."""
    h, w = len(rows), max(len(r) for r in rows)
    for j, row in enumerate(rows):
        i = 0
        while i < len(row):
            if row[i] == '#':
                k = i
                while k < len(row) and row[k] == '#': k += 1
                # viewer stands at +Z looking -Z: viewer's left = -X
                xa = cx + (i - w / 2) * p; xb = cx + (k - w / 2) * p
                ya = cy + (h / 2 - j - 1) * p; yb = ya + p
                s.b(kind, xb, xa, ya, yb, z0, z1)
                i = k
            else:
                i += 1


def flower(s, cx, cy, z0, z1, r, petal, centre, n=6, pw=None, rot=0.0):
    """flat flower facing +Z: n petals (boxes rotated) + centre disc"""
    pw = pw or r * 0.55
    for i in range(n):
        a = rot + 2 * math.pi * i / n
        c = (cx + r * 0.62 * math.cos(a), cy + r * 0.62 * math.sin(a), (z0 + z1) / 2)
        s.ob(petal, c, (r * 0.42, pw / 2, (z1 - z0) / 2), rot=(0, 0, a))
    disc(s, centre, cx, cy, r * 0.36, z0 - 0.01, z1 + 0.02, n=6)


def cylx(s, kind, c, r, h, seg=8, axis='x', flat=False):
    s.hull(kind, cyl(c, axis, r, h, seg, rot=math.pi / seg), flat=flat)
