# AutoCollect gamepass icon: floppy robot raising a big brick horseshoe magnet, coins + energy cells streaming in.
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import icolib as L
from mathutils import Vector, Euler
OUT = sys.argv[-1]

def build():
    objs = L.load_blend(f'{L.UP}/themes/out/floppy/theme_floppy.blend', f'{L.UP}/themes/out/floppy/parts.json')
    arm = [o for o in objs if '_ArmL' in o.name]
    piv = Vector((1.30, 0.0, 3.45))
    e = L.bpy.data.objects.new('armpiv', None); L.bpy.context.scene.collection.objects.link(e); e.location = piv
    L.bpy.context.view_layer.update()
    for o in arm:
        mw = o.matrix_world.copy(); o.parent = e; o.matrix_parent_inverse = e.matrix_world.inverted(); o.matrix_world = mw
    e.rotation_euler = (math.radians(-20), math.radians(-104), 0)
    L.bpy.context.view_layer.update()
    hand = e.matrix_world @ Vector((0.5, 0, -2.25))      # approx fist centre in pivot space
    # ---- magnet (local: opening +X, prongs split on Z)
    red = L.mat((0.92, 0.10, 0.12), 'Body', rough=0.45)
    redd = L.mat((0.55, 0.04, 0.06), 'Dark', rough=0.5)
    steel = L.mat((0.92, 0.94, 0.98), 'Body', rough=0.25, metal=0.6, studs=False)
    tipg = L.mat((0.45, 0.95, 1.0), 'Glow', emit=6.0)
    mg = L.bpy.data.objects.new('magnet', None); L.bpy.context.scene.collection.objects.link(mg)
    T, W, D = 0.78, 1.45, 0.48   # bar thickness, half-height, half-depth
    parts = [
        L.box('m_bridge', -0.1, T, -D, D, -W, W, red, 0.03),
        L.box('m_pt', T, 2.05, -D, D, W - T, W, red, 0.03),
        L.box('m_pb', T, 2.05, -D, D, -W, -W + T, red, 0.03),
        L.box('m_tt', 2.05, 2.75, -D - 0.04, D + 0.04, W - T - 0.04, W + 0.04, steel, 0.04),
        L.box('m_tb', 2.05, 2.75, -D - 0.04, D + 0.04, -W - 0.04, -W + T + 0.04, steel, 0.04),
        L.box('m_gt', 2.75, 2.85, -D + 0.1, D - 0.1, W - T + 0.1, W - 0.1, tipg),
        L.box('m_gb', 2.75, 2.85, -D + 0.1, D - 0.1, -W + 0.1, -W + T - 0.1, tipg),
        L.box('m_band1', 0.3, 0.42, -D - 0.03, D + 0.03, -W + 0.05, W - 0.05, redd),
        L.box('m_grip', -0.35, 0.05, -D + 0.08, D - 0.08, -0.45, 0.45, L.mat((0.15, 0.16, 0.2), 'Dark')),
    ]
    for p in parts: p.parent = mg
    mg.scale = (0.66, 0.66, 0.66)
    mg.rotation_euler = (0, math.radians(-24), math.radians(-22))
    mg.location = hand + Vector((0.05, -0.05, 0.1))
    L.bpy.context.view_layer.update()
    mouth = mg.matrix_world @ Vector((2.9, 0, 0)); axis = (mg.matrix_world.to_3x3() @ Vector((1, 0, 0))).normalized()
    # ---- magnetic field: brick arcs in front of the opening
    up = (mg.matrix_world.to_3x3() @ Vector((0, 0, 1))).normalized()
    fld = L.mat((0.35, 0.9, 1.0), 'Glow', emit=5.0)
    for k, rad in enumerate((0.75, 1.35)):
        n = 5 + 2 * k
        for j in range(n):
            a = math.radians(-50 + 100 * j / (n - 1))
            pc = mouth - axis * 0.55 + axis * (rad * math.cos(a)) + up * (rad * math.sin(a))
            b = L.box(f'f{k}{j}', -0.07, 0.07, -0.07, 0.07, -0.13, 0.13, fld)
            b.location = pc
            b.rotation_euler = mg.rotation_euler.copy(); b.rotation_euler.y += -a
    # ---- loot streaming into the magnet
    gold = L.mat((1.0, 0.78, 0.12), 'Body', rough=0.3, metal=0.35)
    goldd = L.mat((0.85, 0.5, 0.04), 'Body', rough=0.35, metal=0.35, studs=False)
    goldh = L.mat((1.0, 0.92, 0.45), 'Glow', emit=1.6)
    cell = L.mat((0.2, 1.0, 0.55), 'Glow', emit=5.0)
    dark = L.mat((0.12, 0.13, 0.17), 'Dark')
    trail = L.mat((1.0, 0.85, 0.3), 'Glow', emit=4.0)
    side = axis.cross(Vector((0, 1, 0))).normalized()
    items = [(1.3, 0.05, 'coin'), (1.75, -0.95, 'cell'), (2.05, 0.9, 'coin'), (2.6, -0.1, 'coin'), (1.45, 1.6, 'cell')]
    for n, (d, s, kind) in enumerate(items):
        p = mouth - axis * 0.2 + axis * d + up * s + Vector((0, -0.3 * (n % 3), 0))
        if kind == 'coin':
            L.brick_coin(f'coin{n}', p, (math.radians(70 + 23 * n), math.radians(15 * n), math.radians(30 * n)), r=0.44, m_gold=gold, m_dark=goldd, m_hi=goldh)
        else:
            c = L.box(f'cell{n}', -0.18, 0.18, -0.18, 0.18, -0.34, 0.34, cell)
            for zz in (-0.5, 0.42):
                k = L.box(f'cap{n}{zz}', -0.22, 0.22, -0.22, 0.22, zz * 0.8, zz * 0.8 + 0.09, dark); k.parent = c
            c.location = p; c.rotation_euler = (math.radians(30 * n), math.radians(50 + 20 * n), 0)
        # speed trail (away from magnet)
        tl = 0.3 + 0.12 * (n % 3)
        t = L.box(f'tr{n}', 0.0, tl, -0.035, 0.035, -0.035, 0.035, trail)
        t.location = p + axis * 0.5
        t.rotation_euler = axis.to_track_quat('X', 'Z').to_euler()
    L.rig_lights((1.8, 0, 4.4), rim_col=(0.45, 0.8, 1.0), rim2_col=(1.0, 0.75, 0.35), s=1.5)
    L.camera((2.6, 0, 4.0), 26, -8, 30, lens=50)
    L.fit(1.04)
L.run(build, 'autocollect', OUT)
