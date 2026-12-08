import sys, json, os, math
sys.path.insert(0, '/home/claude/cores'); sys.path.insert(1, '/home/claude/crf')
import bpy
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, lib6, cores7
OUT = '/home/claude/cores/out'; os.makedirs(OUT, exist_ok=True)
KINDS = ('Body', 'Dark', 'Accent', 'Glow', 'Shell', 'Ring1', 'Ring2')
mats = {k: bpy.data.materials.new('M_' + k) for k in KINDS}
info = {}
for ci, (name, funcs) in enumerate(cores7.CORES):
    for f in funcs:
        part = f()
        for o in lib6.realize(part):
            o['core'] = name; o['ci'] = ci
            o.data.materials.clear(); o.data.materials.append(mats[o['kind']])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            info[o.name] = {'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'kind': o['kind'], 'core': name, 'tris': len(o.data.polygons)}
json.dump(dict(sorted(info.items())), open(f'{OUT}/centres.json', 'w'), indent=1)
with open(f'{OUT}/centres.lua', 'w') as fh:
    fh.write('local C={' + ','.join('["%s"]=Vector3.new(%.4f,%.4f,%.4f)' % (k, *v['c']) for k, v in sorted(info.items())) + '}\n')
bpy.ops.wm.save_as_mainfile(filepath=f'{OUT}/cores.blend')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=f'{OUT}/cores.fbx', use_selection=True, object_types={'MESH'}, mesh_smooth_type='OFF',
    use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y', apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False,
    add_leaf_bones=False, use_custom_props=False, path_mode='STRIP')
for n, _ in cores7.CORES:
    t = sum(v['tris'] for v in info.values() if v['core'] == n)
    ex = [v for v in info.values() if v['core'] == n]
    lo = [min(v['c'][i] - v['s'][i] / 2 for v in ex) for i in range(3)]
    hi = [max(v['c'][i] + v['s'][i] / 2 for v in ex) for i in range(3)]
    print(n, 'tris', t, 'maxmesh', max(v['tris'] for v in ex), 'size_studs', [round((h - l) * 1.6, 2) for l, h in zip(lo, hi)])
