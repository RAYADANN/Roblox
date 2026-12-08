import sys, json, os, math
sys.path.insert(0, '/home/claude/crf')
import bpy
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
import lib3, parts4
OUT = '/home/claude/crf/out5'; os.makedirs(OUT, exist_ok=True)
sc = bpy.context.scene
mats = {k: bpy.data.materials.new('M_' + k) for k in ('Body', 'Dark', 'Accent', 'Glow', 'Eyes')}
info = {}
for setn, funcs in (('A', parts4.A), ('B', parts4.B_)):
    for f in funcs:
        part = f()
        for o in lib3.realize(part, {}):
            o['set'] = setn
            o.data.materials.clear(); o.data.materials.append(mats[o['kind']])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            info[o.name] = {'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'kind': o['kind'], 'set': setn, 'tris': len(o.data.polygons)}
json.dump(dict(sorted(info.items())), open(f'{OUT}/centres.json', 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=f'{OUT}/robots_brick.blend')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=f'{OUT}/robots_brick.fbx', use_selection=True, object_types={'MESH'}, mesh_smooth_type='OFF',
    use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False,
    add_leaf_bones=False, use_custom_props=False, path_mode='STRIP')
print('N', len(info), 'TRIS', {k: sum(v['tris'] for v in info.values() if v['set'] == k) for k in 'AB'})
