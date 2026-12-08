# Bake hand-painted colour (2048), final material, export FBX, hero/side renders. exec() after kv3_build.py (same globals)
import bpy, math
from mathutils import Matrix
exec(open(_D + r"\kv3_render.py", encoding="utf-8").read())
MOD = ROOT + r"\assets\models\knife_v3"

def bake_knife(tag, size=2048, samples=32):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix()
    show_only(tag)
    for o in body.children: o.hide_render = True
    uv_unwrap(body)
    im = bake_color(body, f"T_{tag}_v3_COLOR", size, samples)
    fm = final_mat(f"M_{tag}_v3", im)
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
    bpy.ops.export_scene.fbx(filepath=MOD + rf"\{tag}_v3.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             axis_forward='-Z', axis_up='Y')

NAMES = {"Knife_A": "A_kunai", "Knife_B": "B_tactical", "Knife_C": "C_karambit"}
def run_all(samples_bake=32, samples_render=64):
    for tag in NAMES:
        bake_knife(tag, 2048, samples_bake)
        export_knife(tag)
    for tag, nm in NAMES.items():
        use_preview(tag, True)
        render(tag, "hero", OUT_IMG + rf"\{nm}_hero.png", samples=samples_render)
        render(tag, "side", OUT_IMG + rf"\{nm}_side.png", samples=samples_render)
        use_preview(tag, False)
