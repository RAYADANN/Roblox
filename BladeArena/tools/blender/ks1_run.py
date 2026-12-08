# Build / bake / export / render the 5 kunai skins. exec() in Blender after setting ONLY (optional) and MODE.
# MODE: "build" (geometry), "final" (bake 2048 + FBX + hero/side renders, one tag per call recommended)
import bpy, math
from mathutils import Matrix
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
if "KitS" not in globals():
    exec(open(D + r"\ks1_lib.py", encoding="utf-8").read())
exec(open(D + r"\ks1_skins.py", encoding="utf-8").read())
exec(open(D + r"\kv2_render.py", encoding="utf-8").read())
OUT_IMG = ROOT + r"\docs\references\weapons\kunai_skins"
MOD = ROOT + r"\assets\models\kunai_skins"

def show_only(tag):
    for c in bpy.context.scene.collection.children:
        on = c.name == f"KS1_{tag}"
        c.hide_render = not on; c.hide_viewport = not on

def pose(body, mode):
    if mode == "side": body.matrix_world = Matrix.Rotation(-math.pi / 2, 4, 'Z')
    else: body.matrix_world = Matrix.Rotation(math.radians(-50), 4, 'Z') @ Matrix.Rotation(math.radians(-26), 4, 'Y') @ Matrix.Rotation(math.radians(10), 4, 'X')
    body.location = (0, 0, 0)

def render(tag, mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]; keep = body.matrix_world.copy()
    pose(body, mode); frame_cam(cam, body, mode, margin=1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def build(tags):
    for c in list(bpy.data.collections):
        if c.name.startswith("KS1_") and c.name[4:] in tags:
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    st = {}
    for t in tags:
        b, g, gm, h = BUILDERS[t]()
        st[t] = dict(body=tris(b), glow=tris(g), gem=tris(gm), outline=tris(h), total=tris(b) + tris(g) + tris(gm) + tris(h))
    return st

def bake_export(tag, samples=32):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix(); show_only(tag)
    for o in body.children: o.hide_render = True
    uv_unwrap(body)
    im = bake_color(body, f"T_{tag}_COLOR", 2048, samples)
    body.data.materials.clear(); body.data.materials.append(final_mat(f"M_{tag}", im))
    for p in body.data.polygons: p.material_index = 0
    for o in body.children: o.hide_render = False
    objs = [body] + list(body.children)
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.fbx(filepath=MOD + rf"\{tag}.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             axis_forward='-Z', axis_up='Y')

def render_final(tag, samples=64):
    use_preview(tag, True)
    render(tag, "hero", OUT_IMG + rf"\{NAMES[tag]}_hero.png", samples=samples)
    render(tag, "side", OUT_IMG + rf"\{NAMES[tag]}_side.png", samples=samples)
    use_preview(tag, False)
