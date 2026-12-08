# python build_rogue.py  -> out/rogue_bots.fbx, .blend, parts.json, palette pngs
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, bmesh
import numpy as np
from mathutils import Vector
import lib6
from tlib import make
import rogue
OUT = os.path.join(HERE, 'out'); os.makedirs(OUT, exist_ok=True)
SC = lib6.SC  # raw = studs * SC
BOSS_SP, MIN_Z = 44.0, 30.0
# palette cells (4x2 grid of 16 px on a 64x32 image): kind -> (col,row)
CELLS = {'Body': (0, 0), 'Glow': (1, 0), 'Body2': (2, 0), 'Body3': (3, 0), 'Dark': (0, 1), 'Eyes': (1, 1), 'Glow2': (2, 1)}

bpy.ops.wm.read_factory_settings(use_empty=True)
info = []

def stats(o):
    vs = [v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    c = (mn + mx) / 2; s = mx - mn
    # blender (x, y, z) = roblox (x, -z, y) in raw units -> studs
    return [c.x / SC, c.z / SC, -c.y / SC], [s.x / SC, s.z / SC, s.y / SC]

def place(o, off):
    o.location = Vector((off[0] * SC, -off[2] * SC, off[1] * SC))
    bpy.context.view_layer.update()
    me = o.data; me.transform(o.matrix_basis); o.matrix_basis.identity()

def radius(objs):
    r = 0
    for o in objs:
        for v in o.data.vertices:
            r = max(r, v.co.length / SC)
    return r

summary = {}
for i, fam in enumerate(rogue.ORDER):
    # ---- boss
    p, g = make(f'RB_{fam}_boss')
    rogue.BOSS[fam](g)
    objs = lib6.realize(p)
    rad = radius(objs)
    tri = sum(len(o.data.polygons) for o in objs)
    for o in objs:
        c, s = stats(o)
        info.append({'name': o.name, 'fam': fam, 'model': 'boss', 'kind': o['kind'], 'c': c, 's': s, 'tris': len(o.data.polygons)})
        place(o, (i * BOSS_SP, 0, 0))
    summary[fam] = {'boss_tris': tri, 'boss_radius': round(rad, 2)}
    # ---- minion: join kinds into one mesh with palette UVs
    p, g = make(f'RB_{fam}_minion')
    rogue.MINION[fam](g)
    objs = lib6.realize(p)
    for o in objs:
        cu, cv = CELLS[o['kind']]
        uv = o.data.uv_layers[0]
        for l in uv.data:
            l.uv = ((cu + 0.5) / 4, 1 - (cv + 0.5) / 2)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    m = bpy.context.view_layer.objects.active
    m.name = f'RB_{fam}_minion'; m.data.name = m.name
    c, s = stats(m)
    info.append({'name': m.name, 'fam': fam, 'model': 'minion', 'kind': 'Palette', 'c': c, 's': s, 'tris': len(m.data.polygons)})
    summary[fam]['minion_tris'] = len(m.data.polygons); summary[fam]['minion_size'] = [round(x, 2) for x in s]
    place(m, (i * BOSS_SP, 0, MIN_Z))
print(json.dumps(summary, indent=0))
json.dump({'parts': info, 'boss_sp': BOSS_SP, 'min_z': MIN_Z}, open(os.path.join(OUT, 'parts.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'rogue_bots.blend'))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, 'rogue_bots.fbx'), use_selection=True, object_types={'MESH'},
                         mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                         use_custom_props=False, path_mode='STRIP')
