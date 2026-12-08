# Bake hand-painted colour, final material, export FBX, hero/side renders for knives v4.
# exec() after kv4_lib.py + kv4_render.py (same globals). Call do_knife(tag) per knife (keeps each call short).
import bpy, math
from mathutils import Matrix
MOD = ROOT + r"\assets\models\knives_v4"
NAMES = {"Knife_D": "D_spike", "Knife_E": "E_thrower", "Knife_F": "F_flying_dagger", "Knife_G": "G_arrowhead", "Knife_H": "H_royal_stiletto"}

def bake_knife(tag, size=2048, samples=32):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix()
    show_only(tag)
    for o in body.children: o.hide_render = True
    uv_unwrap(body)
    im = bake_color(body, f"T_{tag}_v4_COLOR", size, samples)
    fm = final_mat(f"M_{tag}_v4", im)
    body.data.materials.clear(); body.data.materials.append(fm)
    for p in body.data.polygons: p.material_index = 0
    for o in body.children: o.hide_render = False
    return im

def export_knife(tag):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix()
    use_preview(tag, False)
    objs = [body] + list(body.children)
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.fbx(filepath=MOD + rf"\{tag}_v4.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             axis_forward='-Z', axis_up='Y')

def bake_export(tag, samples_bake=32):
    bake_knife(tag, 2048, samples_bake); export_knife(tag)

def render_final(tag, samples=64):
    use_preview(tag, True)
    render(tag, "hero", OUT_IMG + rf"\{NAMES[tag]}_hero.png", samples=samples)
    render(tag, "side", OUT_IMG + rf"\{NAMES[tag]}_side.png", samples=samples)
    use_preview(tag, False)
