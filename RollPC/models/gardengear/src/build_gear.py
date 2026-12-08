# blender -b --factory-startup -P build_gear.py -- <tag>  -> ../out/gardengear_<tag>.fbx, gardengear.blend, gardengear_parts.json
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gardengear  # sets paths
import bpy
from mathutils import Matrix
import gearlib
tag = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'v1'
out = os.path.normpath(os.path.join(HERE, '..', 'out')); os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
EXPECT = {'weldGloves': ['gantG', 'gantG_Neon', 'gantD', 'gantD_Neon'], 'coldWalletBelt': ['ceinture', 'pieces', 'wallet', 'wallet_Neon'],
  'magnetBoots': ['botteG', 'botteG_Neon', 'botteD', 'botteD_Neon'], 'controllerChain': ['chaine', 'manette', 'manette_Neon'],
  'firewallVisor': ['visiere', 'visiere_Neon'], 'heatsinkGauntlets': ['gantG', 'gantG_Neon', 'gantD', 'gantD_Neon'],
  'endlessCoat': ['corps', 'col', 'panG', 'panD'], 'scannerVisor': ['visiere', 'visiere_Neon'], 'platedVest': ['corps', 'corps_Neon', 'col'],
  'singularityWings': ['aileG', 'trouNoir', 'trouNoir_Neon', 'aileD'], 'cableCape': ['epaules', 'cape', 'cape_Neon'],
  'neckHeadset': ['casque', 'casque_Neon', 'micro', 'micro_Neon'], 'hackerHoodie': ['corps', 'corps_Neon', 'capuche', 'capuche_Neon'],
  'minersHelmet': ['casque', 'casque_Neon', 'piece'], 'dataRunners': ['piedG', 'piedG_Neon', 'piedD', 'piedD_Neon'],
  'controllerHolster': ['ceinture', 'ceinture_Neon', 'manette'], 'liquidCooledBoots': ['botteG', 'vapeurG', 'botteD', 'vapeurD'],
  'rgbWristbands': ['brasG', 'brasG_Neon', 'brasD', 'brasD_Neon'], 'katanaExe': ['fourreau', 'lame', 'lame_Neon']}
recs, meta, bad = [], {}, []
for fn in gardengear.ALL:
    g = fn(); r = gearlib.realize(g); recs += r
    names = sorted(x['nom'] for x in r)
    if names != sorted(EXPECT[g.objet]): bad.append((g.objet, names))
    meta[g.objet] = {'label': g.label, 'rarity': g.rarity, 'set': gardengear.SETS[g.objet],
                     'glow': '#%02X%02X%02X' % tuple(int(round(x * 255)) for x in g.glow), 'tris': sum(x['tris'] for x in r)}
    print(f"GEAR {g.objet:20s} {g.label:26s} meshes={len(r)} tris={meta[g.objet]['tris']}")
print('BAD', bad)
json.dump({'tag': tag, 'objets': meta, 'meshes': recs, 'bad': bad}, open(os.path.join(out, 'gardengear_parts.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'gardengear.blend'))
R = Matrix.Rotation(math.pi, 4, 'Z')
for o in bpy.context.scene.objects:
    if o.type == 'MESH':
        o.data.transform(R); o.location = R @ o.location
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=os.path.join(out, 'gardengear_%s.fbx' % tag), use_selection=True, object_types={'MESH'},
                         mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                         use_custom_props=False, path_mode='STRIP', colors_type='SRGB')
print('DONE')
