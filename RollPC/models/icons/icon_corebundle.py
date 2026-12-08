# Core bundle product icon: 3 energy cores of rising rarity (waffle=Bootloop, coolant=Shutdown, mecha=Flatline) + sparkles.
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import icolib as L
from mathutils import Vector
OUT = sys.argv[-1]
CB = f'{L.UP}/cores_top/out/top'

def sparkle(name, loc, size, m):
    e = L.bpy.data.objects.new(name, None); L.bpy.context.scene.collection.objects.link(e)
    a = L.box(name + 'a', -size, size, -0.035, 0.035, -0.07, 0.07, m); a.parent = e
    b = L.box(name + 'b', -0.07, 0.07, -0.035, 0.035, -size, size, m); b.parent = e
    c = L.box(name + 'c', -0.12, 0.12, -0.05, 0.05, -0.12, 0.12, m); c.parent = e; c.rotation_euler.y = 0.785
    e.location = loc; return e

def build():
    # name, position, scale, yaw
    lay = [('mecha', (0.0, 0.75, 0.95), 2.7, 0), ('waffle', (-1.3, -0.75, 0.0), 2.25, 14), ('coolant', (1.3, -0.75, 0.0), 2.25, -14)]
    for nm, pos, sc_, yaw in lay:
        objs = L.load_blend(f'{CB}/cores_top_v2.blend', f'{CB}/parts.json', prefix=f'case_{nm}_',
                            glow_kinds=('Glow', 'Eyes'), emit=4.0)
        g = L.group(objs, nm); g.location = pos; g.scale = (sc_,) * 3; g.rotation_euler.z = math.radians(yaw)
    # two-tier brick pedestal so the three cores read as one stacked bundle
    dk = L.mat((0.11, 0.1, 0.16), 'Dark'); dk2 = L.mat((0.2, 0.18, 0.3), 'Body')
    neon = L.mat((1.0, 0.1, 0.6), 'Glow', emit=5.0); neon2 = L.mat((0.3, 0.75, 1.0), 'Glow', emit=5.0)
    L.box('t1', -2.55, 2.55, -1.65, 1.75, -0.42, 0.0, dk2, 0.03)
    L.box('t1n', -2.45, 2.45, -1.72, -1.64, -0.3, -0.18, neon)
    L.box('t2', -1.35, 1.35, 0.05, 1.6, 0.0, 0.95, dk2, 0.03)
    L.box('t2n', -1.25, 1.25, -0.02, 0.06, 0.75, 0.85, neon2)
    for x in (-2.2, -1.1, 0.0, 1.1, 2.2):
        L.box(f'ft{x}', x - 0.18, x + 0.18, -1.7, -1.62, -0.12, -0.04, dk)
    sp = [((1.0, 0.75, 0.15), 4), ((0.45, 0.7, 1.0), 4), ((1.0, 0.2, 0.7), 4)]
    pts = [(-2.2, 0.2, 2.9, 0.26, 0), (2.2, 0.2, 3.3, 0.3, 2), (-0.9, 0.3, 4.6, 0.2, 1), (1.3, 0.6, 4.7, 0.22, 2),
           (-2.6, -0.6, 1.6, 0.18, 1), (2.7, -0.6, 1.9, 0.2, 0)]
    for i, (x, y, z, s, k) in enumerate(pts):
        sparkle(f'sp{i}', (x, y, z), s, L.mat(sp[k][0], 'Glow', emit=sp[k][1]))
    L.rig_lights((0, 0, 1.6), rim_col=(1.0, 0.35, 0.8), rim2_col=(0.5, 0.6, 1.0), s=1.4)
    L.camera((0, 0, 1.6), 18, 10, 30, lens=55)
    L.fit(1.03)
L.run(build, 'corebundle', OUT)
