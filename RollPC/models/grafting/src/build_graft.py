# blender -b --factory-startup -P build_graft.py -- <tag>   -> ../out/grafting_<tag>.fbx, grafting.blend, grafting_parts.json
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import glib  # sets paths
import bpy, math
from mathutils import Matrix
import gearlib, grafting
tag = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'v1'
out = os.path.normpath(os.path.join(HERE, '..', 'out')); os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
g = grafting.build()
recs = gearlib.realize(g)
EXPECT = ['socle', 'socle_Neon', 'dock1', 'dock1_Neon', 'ventiloG', 'ventiloG_Neon', 'ram1', 'ram1_Neon', 'pince1', 'ecran',
          'anneau', 'anneau_Neon', 'plaque', 'dock2', 'dock2_Neon', 'plateforme', 'plateforme_Neon', 'pince2', 'ram2',
          'ram2_Neon', 'ventiloD', 'ventiloD_Neon', 'ram3', 'ram3_Neon', 'levier', 'levier_Neon', 'dock3', 'dock3_Neon',
          'pince3', 'visage_neutre', 'visage_cligne', 'visage_miam', 'visage_regard', 'visage_effort', 'visage_ravi',
          'visage_fache', 'visage_sablier']
names = [r['nom'] for r in recs]
missing = [n for n in EXPECT if n not in names]; extra = [n for n in names if n not in EXPECT]
for r in recs:
    r['partie'] = 'ecran' if r['nom'].startswith('visage_') else r['partie']
    r['racine'] = r['nom'] == 'socle'
tot = sum(r['tris'] for r in recs)
print('GRAFT meshes', len(recs), 'tris', tot, 'missing', missing, 'extra', extra)
json.dump({'tag': tag, 'objet': 'fuseMachine', 'missing': missing, 'extra': extra, 'tris': tot, 'meshes': recs},
          open(os.path.join(out, 'grafting_parts.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'grafting.blend'))
R = Matrix.Rotation(math.pi, 4, 'Z')
for o in bpy.context.scene.objects:
    if o.type == 'MESH':
        o.data.transform(R); o.location = R @ o.location
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=os.path.join(out, 'grafting_%s.fbx' % tag), use_selection=True, object_types={'MESH'},
                         mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                         use_custom_props=False, path_mode='STRIP', colors_type='SRGB')
print('DONE')
