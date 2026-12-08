# Bake hand-painted colour (2048), swap to final material, render, export. exec() in Blender after kv2_build.py
import bpy, math
from mathutils import Matrix
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(D + r"\kv2_lib.py", encoding="utf-8").read())
exec(open(D + r"\kv2_render.py", encoding="utf-8").read())
IMG = ROOT + r"\docs\references\weapons\knife_v2"
MOD = ROOT + r"\assets\models\knife_v2"

def bake_knife(tag, size=2048, samples=32):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix()
    show_only(tag)
    for o in body.children: o.hide_render = True
    uv_unwrap(body)
    im = bake_color(body, f"T_{tag}_v2_COLOR", size, samples)
    fm = final_mat(f"M_{tag}_v2", im)
    body.data.materials.clear(); body.data.materials.append(fm)
    for p in body.data.polygons: p.material_index = 0
    for o in body.children: o.hide_render = False
    return im

def export_knife(tag):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix()
    objs = [body] + list(body.children)
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.fbx(filepath=MOD + rf"\{tag}_v2.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             axis_forward='-Z', axis_up='Y')
