# GREENHOUSE - replaces the Charging Bay (ServerStorage.BYPC_DataCenterGabarit, placed by DataCenterModel).
# Gabarit frame in studs: origin = floor centre on the ground, front (entrance) toward -Z, footprint 25 x 18.
# Animated pieces keep their names: baie1..8 (plant shelves), lum1..8 (grow-light strips), ventilo1/2 (+_neon) roof
# turbine vents spinning around Y at the planche pivots (+-6.5, 12.375, 0.5). Static shell = GH_<kind> MeshParts.
import sys, os, math, random, json
SRC = 'C:/Projects/Roblox/RollPC/models/titan_v2/src'
for p in (SRC, SRC + '/lib'):
    if p not in sys.path: sys.path.insert(0, p)
import bpy
from mathutils import Vector
import lib6
from lib2 import cyl_between
from tlib import make

PI = math.pi
COLORS = {
    'Brick': (0.72, 0.36, 0.24), 'Frame': (0.17, 0.42, 0.30), 'Glass': (0.72, 0.92, 0.86), 'Floor': (0.66, 0.62, 0.54),
    'Wood': (0.58, 0.39, 0.24), 'Pot': (0.80, 0.42, 0.26), 'Soil': (0.27, 0.18, 0.12), 'Leaf': (0.30, 0.66, 0.24),
    'Leaf2': (0.52, 0.82, 0.30), 'Petal': (1.00, 0.80, 0.20), 'Dark': (0.12, 0.10, 0.09), 'Metal': (0.55, 0.60, 0.58),
    'Shelf': (0.58, 0.39, 0.24), 'Grow': (0.62, 0.20, 1.00), 'Cowl': (0.82, 0.84, 0.80), 'Ring': (0.62, 0.20, 1.00),
    'Water': (0.35, 0.65, 0.95), 'Flower': (1.00, 0.55, 0.70),
}
NEON = ('Grow', 'Ring')
GLASS = ('Glass',)
BAYS = [(7.8, 5.7, 'b'), (5.2, 5.7, 'b'), (-5.3, 5.7, 'b'), (-7.8, 5.7, 'b'),
        (-9.7, 2.7, 'l'), (-9.7, 0.2, 'l'), (-9.7, -2.3, 'l'), (-9.7, -4.8, 'l')]
SHELF_Y = (0.9, 2.35, 3.8, 5.25)


def rod(g, kind, a, b, r, seg=6, r2=None):
    g.hull(kind, cyl_between(Vector(a), Vector(b), r, seg=seg, r2=r2))


def octl(g, kind, y0, y1, r0, r1, cx=0.0, cz=0.0, n=8, a0=PI / 8):
    g.hull(kind, [(cx + r * math.cos(a0 + 2 * PI * k / n), y, cz + r * math.sin(a0 + 2 * PI * k / n))
                  for (y, r) in ((y0, r0), (y1, r1)) for k in range(n)])


def pot(g, x, y, z, s=1.0, rng=None, flower=False):
    octl(g, 'Pot', y, y + 0.75 * s, 0.42 * s, 0.55 * s, x, z)
    octl(g, 'Pot', y + 0.75 * s, y + 0.95 * s, 0.62 * s, 0.62 * s, x, z)
    octl(g, 'Soil', y + 0.8 * s, y + 0.9 * s, 0.5 * s, 0.5 * s, x, z)
    g.b('Leaf', x - 0.06 * s, x + 0.06 * s, y + 0.9 * s, y + 1.35 * s, z - 0.06 * s, z + 0.06 * s)
    a = rng.uniform(0, PI) if rng else 0.3
    for sgn in (-1, 1):
        g.ob('Leaf2', (x + sgn * 0.3 * s * math.cos(a), y + 1.35 * s, z + sgn * 0.3 * s * math.sin(a)), (0.32 * s, 0.07 * s, 0.18 * s),
             rot=(0, -a, sgn * 0.35))
    if flower:
        g.ob('Flower', (x, y + 1.5 * s, z), (0.22 * s, 0.22 * s, 0.22 * s))


def build():
    rng = random.Random(3)
    sh, g = make('GH')
    X0, X1, Z0, Z1 = -12.0, 12.0, -8.3, 8.2      # outer wall lines
    EAVE, RIDGE, ZR = 9.6, 13.0, 0.4
    # ---- floor: stone path tiles + soil beds edge
    g.b('Floor', -11.2, 11.2, 0.0, 0.8, -8.2, 7.4)
    for i in range(-5, 6):
        for j in range(-3, 4):
            if (i + j) % 2 and abs(i) >= 4: g.b('Soil', i * 2.0 - 0.95, i * 2.0 + 0.95, 0.8, 0.84, j * 2.0 - 0.95, j * 2.0 + 0.95, flat=True)
    g.b('Brick', -11.6, 11.6, -0.2, 0.25, -9.6, -8.2)           # door sill / front step
    # ---- brick knee wall (sides + back + front piers)
    BW = 2.6
    g.b('Brick', X0, X0 + 0.8, 0.0, BW, Z0, Z1)
    g.b('Brick', X1 - 0.8, X1, 0.0, BW, Z0, Z1)
    g.b('Brick', X0, X1, 0.0, BW, Z1 - 0.8, Z1)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 8.0, sx * 12.0))
        g.b('Brick', x0, x1, 0.0, BW, Z0, Z0 + 0.8)
        g.b('Brick', x0 - 0.1, x1 + 0.1, BW, BW + 0.3, Z0 - 0.1, Z0 + 0.9)   # coping
    g.b('Brick', X0 - 0.1, X0 + 0.9, BW, BW + 0.3, Z0, Z1 + 0.1)
    g.b('Brick', X1 - 0.9, X1 + 0.1, BW, BW + 0.3, Z0, Z1 + 0.1)
    g.b('Brick', X0, X1, BW, BW + 0.3, Z1 - 0.9, Z1 + 0.1)
    # ---- glass walls + frame
    def pane(x0, x1, y0, y1, z0, z1):
        g.b('Glass', x0, x1, y0, y1, z0, z1, flat=True)
    pane(X0 + 0.25, X0 + 0.45, BW + 0.3, EAVE, Z0, Z1)
    pane(X1 - 0.45, X1 - 0.25, BW + 0.3, EAVE, Z0, Z1)
    pane(X0, X1, BW + 0.3, EAVE, Z1 - 0.45, Z1 - 0.25)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * 8.0, sx * 12.0))
        pane(x0, x1, BW + 0.3, EAVE, Z0 + 0.25, Z0 + 0.45)
    FR = 0.32
    zs = [Z0 + 0.35 + (Z1 - Z0 - 0.7) * k / 5 for k in range(6)]
    for x in (X0 + 0.35, X1 - 0.35):
        for z in zs:
            g.b('Frame', x - FR, x + FR, BW, EAVE, z - FR, z + FR)
        for y in (BW + 0.3, 6.2, EAVE):
            g.b('Frame', x - FR, x + FR, y - FR * 0.7, y + FR * 0.7, Z0, Z1)
    for k in range(9):
        x = X0 + 0.35 + (X1 - X0 - 0.7) * k / 8
        g.b('Frame', x - FR, x + FR, BW, EAVE, Z1 - 0.35 - FR, Z1 - 0.35 + FR)
    for y in (BW + 0.3, 6.2, EAVE):
        g.b('Frame', X0, X1, y - FR * 0.7, y + FR * 0.7, Z1 - 0.35 - FR, Z1 - 0.35 + FR)
    for sx in (-1, 1):
        for x in (sx * 8.0, sx * 10.0, sx * 11.65):
            g.b('Frame', x - FR, x + FR, BW, EAVE, Z0 + 0.35 - FR, Z0 + 0.35 + FR)
        x0, x1 = sorted((sx * 8.0, sx * 12.0))
        for y in (6.2, EAVE):
            g.b('Frame', x0, x1, y - FR * 0.7, y + FR * 0.7, Z0 + 0.35 - FR, Z0 + 0.35 + FR)
    # door frame (opening 16 wide x 7.5) + lintel beam over it
    for sx in (-1, 1):
        g.b('Frame', sx * 8.0 - 0.45, sx * 8.0 + 0.45, 0.0, 7.9, Z0 - 0.2, Z0 + 0.9)
    g.b('Frame', -8.45, 8.45, 7.5, 8.3, Z0 - 0.2, Z0 + 0.9)
    pane(-8.0, 8.0, 8.3, EAVE, Z0 + 0.25, Z0 + 0.45)
    # ---- gabled glass roof (ridge along X at z = ZR)
    def slope(z_e, sgn):
        for k in range(7):
            x = X0 + (X1 - X0) * k / 6
            g.st('Frame', (x, EAVE + 0.2, z_e), (x, RIDGE + 0.2, ZR), 0.5, 0.45, up=(0, 1, 0))
        g.hull('Glass', [(x, y, z) for x in (X0, X1) for (y, z) in ((EAVE, z_e), (RIDGE, ZR), (EAVE + 0.15, z_e), (RIDGE + 0.15, ZR))],
               flat=True)
        g.b('Frame', X0 - 0.3, X1 + 0.3, EAVE - 0.2, EAVE + 0.4, z_e - 0.45, z_e + 0.45)        # gutter
    slope(Z0 - 0.4, -1); slope(Z1 + 0.3, 1)
    g.b('Frame', X0 - 0.4, X1 + 0.4, RIDGE, RIDGE + 0.6, ZR - 0.45, ZR + 0.45)
    for sx in (-1, 1):   # gable triangles
        x = sx * (X1 - 0.35)
        g.hull('Glass', [(x + d, y, z) for d in (-0.1, 0.1) for (y, z) in ((EAVE, Z0), (EAVE, Z1), (RIDGE, ZR))], flat=True)
        g.st('Frame', (x, EAVE, Z0), (x, RIDGE, ZR), 0.5, 0.5, up=(1, 0, 0))
        g.st('Frame', (x, EAVE, Z1), (x, RIDGE, ZR), 0.5, 0.5, up=(1, 0, 0))
        for i in range(5):   # finial leaves on the ridge ends
            g.ob('Leaf2', (sx * (X1 + 0.2), RIDGE + 0.9 + i * 0.05, ZR), (0.25, 0.7, 0.25), rot=(0, 0, sx * 0.2))
        g.vsphere('Petal', (sx * (X1 + 0.2), RIDGE + 1.9, ZR), (0.55, 0.55, 0.55), n=3)
    # turbine bases on the ridge
    for sx in (-1, 1):
        octl(g, 'Metal', RIDGE - 0.4, 12.9 + 0.3, 1.4, 1.2, sx * 6.5, 0.5)
    # ---- sign board frame (Enseigne Part stays the text surface at (0, 9.9, -9.1))
    g.b('Wood', -10.9, 10.9, 8.5, 11.4, -9.0, -8.6)
    g.b('Frame', -11.2, 11.2, 11.3, 11.7, -9.25, -8.5)
    g.b('Frame', -11.2, 11.2, 8.25, 8.55, -9.25, -8.5)
    for sx in (-1, 1):
        for i in range(4):
            g.ob('Leaf', (sx * (10.9 + 0.2), 9.0 + i * 0.75, -9.3), (0.55, 0.3, 0.15), rot=(0, 0, sx * (0.5 + i * 0.3)))
        g.vsphere('Petal', (sx * 11.3, 11.9, -9.2), (0.7, 0.7, 0.35), n=3)
        g.vsphere('Soil', (sx * 11.3, 11.9, -9.6), (0.3, 0.3, 0.12), n=2)
    # ---- wall sunflower frame around the face screen (face meshes stay, at z = 6.1)
    for k in range(14):
        a = 2 * PI * k / 14
        g.ob('Petal', (3.25 * math.cos(a), 5.0 + 3.25 * math.sin(a), 6.5), (1.0, 0.55, 0.12), rot=(0, 0, a))
    g.hull('Dark', [(2.65 * math.cos(2 * PI * k / 16), 5.0 + 2.65 * math.sin(2 * PI * k / 16), z) for k in range(16) for z in (6.25, 6.9)])
    g.b('Leaf', -0.15, 0.15, BW + 0.3, 1.9 + 0.1, 6.6, 6.9)
    g.st('Leaf', (0, BW + 0.3, 6.6), (0, 1.8, 6.6), 0.35, 0.3, up=(0, 0, 1))
    for sx in (-1, 1):
        g.ob('Leaf2', (sx * 1.1, 2.4, 6.6), (0.9, 0.18, 0.4), rot=(0, 0, sx * 0.5))
    # ---- watering console (the `console` part is the Terminal hit box at (0, 2.1, -0.4), 4.5 x 2.8 x 2.8)
    g.b('Wood', -2.2, 2.2, 2.55, 2.85, -1.75, 0.95)                  # bench top
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.b('Wood', sx * 1.95 - 0.18, sx * 1.95 + 0.18, 0.8, 2.55, -0.4 + sz * 1.15 - 0.18, -0.4 + sz * 1.15 + 0.18)
    g.b('Wood', -2.0, 2.0, 1.2, 1.4, -1.5, 0.7)                     # lower shelf
    g.b('Frame', -2.25, 2.25, 2.85, 3.0, 0.6, 0.95)
    # watering can (left) + seed tray (right) + hose reel under the bench
    octl(g, 'Water', 2.85, 3.85, 0.45, 0.45, -1.45, -1.0)
    g.st('Water', (-1.1, 3.2, -1.0), (-0.3, 3.9, -1.0), 0.18, 0.18)
    g.b('Water', -1.65, -1.25, 3.85, 4.15, -1.05, -0.95)
    g.b('Soil', 0.8, 2.0, 2.85, 3.1, -1.6, -0.6)
    for i in range(3):
        pot(g, 1.0 + i * 0.45, 3.05, -1.1, 0.4, rng)
    octl(g, 'Frame', 1.4, 2.0, 0.5, 0.5, -1.0, -1.0, n=8)
    rod(g, 'Leaf', (-1.0, 1.4, -1.0), (-1.0, 2.0, -1.0), 0.62, seg=8)
    # ---- right side: rain barrels + soil sacks (collision boxes Col_batteries / Col_cartons_*)
    for z in (-0.4, 2.4, 5.2):
        octl(g, 'Wood', 0.8, 4.4, 0.95, 1.05, 10.0, z, n=10)
        for y in (1.4, 3.6):
            octl(g, 'Metal', y - 0.12, y + 0.12, 1.08, 1.08, 10.0, z, n=10)
        octl(g, 'Water', 4.4, 4.5, 0.85, 0.85, 10.0, z, n=10)
    rod(g, 'Frame', (10.0, 4.6, 5.2), (10.0, 6.8, 5.2), 0.18)
    rod(g, 'Frame', (10.0, 6.8, 5.2), (10.0, 6.8, 7.6), 0.18)
    for (x, y, z, s) in ((9.5, 0.8, -5.5, 1.0), (9.2, 0.8, -3.2, 0.75), (9.5, 2.2, -5.5, 0.75)):
        g.ob('Wood', (x, y + 0.7 * s, z), (1.0 * s, 0.7 * s, 1.0 * s), rot=(0, 0.2, 0))
        g.ob('Soil', (x, y + 1.42 * s, z), (0.85 * s, 0.05, 0.85 * s), rot=(0, 0.2, 0))
    # hanging grow-light housings (neon bars plafond1/2 stay) + chains
    for z in (-3.8, 0.2):
        g.b('Dark', -7.1, 7.1, 9.3, 9.6, z - 0.35, z + 0.35)
        for x in (-6.0, 6.0):
            g.b('Metal', x - 0.06, x + 0.06, 9.6, 11.6, z - 0.06, z + 0.06)
    # entrance pots + ivy
    for sx in (-1, 1):
        pot(g, sx * 10.2, 0.25, -10.3, 1.6, rng, flower=True)
        pot(g, sx * 11.4, 0.25, -9.6, 1.0, rng, flower=True)
        for i in range(9):
            y = 0.6 + i * 1.15
            g.ob('Leaf' if i % 2 else 'Leaf2', (sx * 12.15, y, -8.45 + 0.25 * math.sin(i)), (0.38, 0.3, 0.38), rot=(0.3, i * 0.7, 0))
    # ---- plant shelves (baie1..8) + grow strips (lum1..8) + pots on every slot
    parts = [sh]
    slots = {}
    for i, (cx, cz, wall) in enumerate(BAYS, 1):
        bp, b = make('baie%d' % i)
        lp, l = make('lum%d' % i)
        if wall == 'b':
            f = Vector((0, 0, -1)); s = Vector((1, 0, 0)); fd = 1.35
        else:
            f = Vector((1, 0, 0)); s = Vector((0, 0, 1)); fd = 1.35
        c = Vector((cx, 0, cz))
        def Wp(u, y, w): v = c + s * u + f * w; return (v.x, y, v.z)
        def box(gg, k, u0, u1, y0, y1, w0, w1, flat=False):
            gg.hull(k, [Wp(u, y, w) for u in (u0, u1) for y in (y0, y1) for w in (w0, w1)], flat=flat)
        HW = 1.2
        for u in (-HW, HW - 0.2):
            box(b, 'Shelf', u, u + 0.2, 0.8, 6.9, -fd, fd)
        box(b, 'Shelf', -HW, HW, 0.8, 6.9, -fd, -fd + 0.15)
        box(b, 'Shelf', -HW - 0.1, HW + 0.1, 6.9, 7.15, -fd - 0.05, fd + 0.1)
        for y in SHELF_Y:
            box(b, 'Shelf', -HW, HW, y, y + 0.18, -fd, fd)
            box(l, 'Grow', -HW + 0.25, HW - 0.25, y + 1.27, y + 1.42, fd - 0.45, fd - 0.2)
        sl = []
        for k, y in enumerate(SHELF_Y):
            px, _, pz = Wp(-0.1, 0, 0.1)
            pot(g, px, y + 0.18, pz, 0.75, rng, flower=(k + i) % 3 == 0)
            sl.append(Wp(0.85, y + 0.33, fd + 0.03))
        slots[i] = sl
        parts += [bp, lp]
    # ---- roof turbine vents (spin around Y through (+-6.5, 12.375, 0.5))
    for j, sx in ((1, -1), (2, 1)):
        vp, v = make('ventilo%d' % j)
        np_, nn = make('ventilo%dN' % j)
        cx = sx * 6.5
        octl(v, 'Cowl', 13.2, 14.4, 1.25, 1.45, cx, 0.5, n=10)
        octl(v, 'Cowl', 14.4, 15.0, 1.45, 0.6, cx, 0.5, n=10)
        for k in range(10):    # twisted vanes
            a = 2 * PI * k / 10
            v.st('Cowl', (cx + 1.5 * math.cos(a), 13.25, 0.5 + 1.5 * math.sin(a)),
                 (cx + 1.5 * math.cos(a + 0.5), 14.35, 0.5 + 1.5 * math.sin(a + 0.5)), 0.35, 0.12, up=(math.cos(a), 0, math.sin(a)))
        octl(nn, 'Ring', 13.6, 13.8, 1.52, 1.52, cx, 0.5, n=10)
        octl(v, 'Cowl', 15.0, 15.3, 0.25, 0.25, cx, 0.5, n=6)
        parts += [vp, np_]
    # ---- gable wind fans Fan_1_a (left) / Fan_2_a (right): blades in the YZ plane, spin around X
    for j, sx in ((1, -1), (2, 1)):
        fp, fg_ = make('Fan%d' % j)
        x = sx * (X1 + 0.15)
        g.hull('Frame', [(x + d, 11.0 + 1.25 * math.cos(2 * PI * k / 10), ZR + 1.25 * math.sin(2 * PI * k / 10)) for k in range(10) for d in (-0.05, 0.12 * sx)])
        for k in range(4):
            a = PI / 2 * k + PI / 4
            fg_.taper('Petal', (x + 0.15 * sx, 11.0, ZR), (x + 0.15 * sx, 11.0 + 1.05 * math.cos(a), ZR + 1.05 * math.sin(a)),
                      0.35, 0.08, 0.55, 0.08, up=(1, 0, 0))
        fg_.b('Dark', x + 0.1 * sx - 0.12, x + 0.1 * sx + 0.12, 10.85, 11.15, ZR - 0.15, ZR + 0.15)
        parts.append(fp)
    return parts, {'slots': slots}


def build_all(out):
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_homefile(use_empty=True, use_factory_startup=True)
    parts, meta = build()
    obs = []
    for p in parts:
        obs += lib6.realize(p)
    info = {}
    tot = 0
    for o in obs:
        k = o['kind']
        nm = o.name
        for a, b in (('_Shelf', ''), ('_Grow', ''), ('N_Ring', '_neon'), ('_Cowl', ''), ('Fan1_Petal', 'Fan_1_a'),
                     ('Fan2_Petal', 'Fan_2_a'), ('Fan1_Dark', 'Fan_1_b'), ('Fan2_Dark', 'Fan_2_b')):
            nm = nm.replace(a, b)
        o.name = nm
        m = bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k)
        m.diffuse_color = (*[cc ** 2.2 for cc in COLORS[k]], 1)
        o.data.materials.clear(); o.data.materials.append(m)
        n = sum(len(pl.vertices) - 2 for pl in o.data.polygons)
        tot += n
        gs = [(v.co.x * 1.6, v.co.z * 1.6, -v.co.y * 1.6) for v in o.data.vertices]
        mn = [min(v[i] for v in gs) for i in range(3)]
        mx = [max(v[i] for v in gs) for i in range(3)]
        info[nm] = {'kind': k, 'tris': n, 'min': mn, 'max': mx, 'color': COLORS[k], 'neon': k in NEON, 'glass': k in GLASS}
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'greenhouse.blend'))
    json.dump({'parts': info, 'meta': meta, 'tris': tot}, open(os.path.join(out, 'greenhouse.json'), 'w'), indent=1)
    return tot, {k: v['tris'] for k, v in info.items()}
