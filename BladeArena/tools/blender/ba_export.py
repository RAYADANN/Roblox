import bpy, math
from mathutils import Matrix
ROOT = r"C:\Projects\Roblox\BladeArena"
def sel(objs):
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
for c in bpy.context.scene.collection.children: c.hide_viewport = False; c.hide_render = False
out = {}
for v in "ABC":
    b = bpy.data.objects[f"Knife_{v}_Body"]
    b.parent = None; b.matrix_world = Matrix()
    objs = [b] + [o for o in b.children]
    sel(objs)
    p = ROOT + rf"\assets\models\knife\Knife_{v}.fbx"
    bpy.ops.export_scene.fbx(filepath=p, use_selection=True, object_types={'MESH', 'EMPTY'}, apply_unit_scale=True,
                             apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE', use_mesh_modifiers=True,
                             path_mode='COPY', embed_textures=True, bake_anim=False, axis_forward='-Z', axis_up='Y')
    out[v] = [o.name for o in objs]
arm = bpy.data.objects["FP_Arms_Rig"]
arm.data.pose_position = 'REST'
ms = [bpy.data.objects[n] for n in ("R_Arm_Skin", "R_Arm_Sleeve", "L_Arm_Skin", "L_Arm_Sleeve")]
sel([arm] + ms)
bpy.ops.export_scene.fbx(filepath=ROOT + r"\assets\models\arms\FP_Arms.fbx", use_selection=True, object_types={'ARMATURE', 'MESH'},
                         apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', add_leaf_bones=False, bake_anim=False,
                         primary_bone_axis='Y', secondary_bone_axis='X', armature_nodetype='NULL', mesh_smooth_type='FACE',
                         path_mode='COPY', embed_textures=True, axis_forward='-Z', axis_up='Y')
arm.data.pose_position = 'POSE'
# weights check: max influences
mx = 0
for o in ms:
    for vtx in o.data.vertices:
        mx = max(mx, sum(1 for g in vtx.groups if g.weight > 0.0))
out["max_infl"] = mx
