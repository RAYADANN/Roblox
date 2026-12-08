# python build.py <outdir> [fbxname]  -> gear.blend, <fbxname>.fbx, gear_parts.json
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
import gearlib, gears

out = sys.argv[1]; fbx = sys.argv[2] if len(sys.argv) > 2 else 'gear_all'
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
recs, meta = [], {}
for fn in gears.ALL:
    g = fn()
    r = gearlib.realize(g)
    recs += r
    meta[g.objet] = {'label': g.label, 'rarity': g.rarity, 'glow': r[0]['couleur'] if False else
                     '#%02X%02X%02X' % tuple(int(round(x * 255)) for x in g.glow)}
    print(f"{g.objet:20s} {g.label:18s} meshes={len(r)} tris={sum(x['tris'] for x in r)}")
json.dump({'objets': meta, 'meshes': recs}, open(os.path.join(out, 'gear_parts.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'gear.blend'))
# Roblox's importer turns the scene 180 deg about the vertical: pre-turn the geometry so MeshParts import upright
# with identity rotation (positions are not used: Studio places each piece from gear_parts.json).
from mathutils import Matrix
import math as _m
R = Matrix.Rotation(_m.pi, 4, 'Z')
for o in bpy.context.scene.objects:
    if o.type == 'MESH':
        o.data.transform(R); o.location = R @ o.location
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=os.path.join(out, fbx + '.fbx'), use_selection=True, object_types={'MESH'},
                         mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                         use_custom_props=False, path_mode='STRIP', colors_type='SRGB')
