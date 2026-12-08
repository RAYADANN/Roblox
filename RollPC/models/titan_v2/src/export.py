# python export.py <A|B|C> <outdir> : saves titan_v2_<V>.blend + .fbx (one mesh per kind) + fx/lights json + stats
import sys, os, json, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
import common as C
var, out = sys.argv[1], sys.argv[2]
mod = importlib.import_module('variant_' + var.lower())
obs, tot = C.realize(mod.build())
for o in obs:
    m = bpy.data.materials.get('M_' + o['kind']) or bpy.data.materials.new('M_' + o['kind'])
    m.diffuse_color = (*[c ** 2.2 for c in C.COLORS[o['kind']]], 1)
    o.data.materials.clear(); o.data.materials.append(m)
os.makedirs(out, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'titan_v2_%s.blend' % var))
bpy.ops.export_scene.fbx(filepath=os.path.join(out, 'titan_v2_%s.fbx' % var), use_selection=False, apply_unit_scale=True,
                         axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE')
json.dump({'variant': var, 'tris': tot, 'meshparts': [o.name for o in obs], 'units': '1 blender unit = 1.6 studs (scale x1.6 on import)',
           'colors_srgb': {k: v for k, v in C.COLORS.items()}, 'neon_kinds': list(C.NEON),
           'fx': C.FX, 'lights': C.LIGHTS}, open(os.path.join(out, 'titan_v2_%s.json' % var), 'w'), indent=1)
print('EXPORTED', var, tot, len(obs))
