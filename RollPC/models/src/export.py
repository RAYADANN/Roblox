import bpy, json
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath='/tmp/robot/robots_src.blend')
mats = {}
for k in ('Body','Dark','Accent','Glow','Eyes'):
    mats[k] = bpy.data.materials.new('M_'+k)
centres = {}
for o in bpy.data.objects:
    o.data.materials.clear(); o.data.materials.append(mats[o['kind']])
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    c = (mn+mx)/2; sz = mx-mn
    centres[o.name] = {'c': [c.x, c.z, -c.y], 's': [sz.x, sz.z, sz.y], 'kind': o['kind'], 'side': o['side'], 'part': o['part'], 'tris': sum(len(p.vertices)-2 for p in o.data.polygons)}
json.dump(centres, open('/tmp/robot/centres.json','w'))
bpy.ops.wm.save_as_mainfile(filepath='/mnt/user-data/outputs/models/robot_parts_pilot.blend')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath='/mnt/user-data/outputs/models/robot_parts_pilot.fbx', use_selection=True,
    object_types={'MESH'}, mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
    apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False, use_custom_props=False)
print('n', len(centres))
