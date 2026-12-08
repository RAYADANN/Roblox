# re-export FBX with the 2048 texture embedded (after f4b_final): python3 -I f4b_reexport.py  (cloud bpy)
import bpy, os, sys
MOD = "/home/claude/F4B/assets/models/v4_final_b"
bpy.ops.wm.open_mainfile(filepath=MOD + "/BladeArena_v4_final_b.blend")
for c in bpy.context.scene.collection.children:
    c.hide_viewport = False; c.hide_render = False
def unexclude(lc):
    lc.exclude = False; lc.hide_viewport = False
    for ch in lc.children: unexclude(ch)
unexclude(bpy.context.view_layer.layer_collection)
def tree(o): return [o] + [c for ch in o.children for c in tree(ch)]
for body in [o for o in bpy.data.objects if o.name.endswith("_Body") and o.name.startswith(("Fang_", "Dragon_"))]:
    tag = body.name[:-5]; png = MOD + f"/T_{tag}_COLOR.png"; im = bpy.data.images.get(f"T_{tag}_COLOR")
    if im is None or not os.path.exists(png): print("skip", tag); continue
    im.filepath_raw = png; im.filepath = png
    for o in bpy.context.view_layer.objects: o.select_set(False)
    objs = tree(body)
    for o in objs:
        o.hide_viewport = False; o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.fbx(filepath=MOD + f"/{tag}.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             use_custom_props=True, axis_forward='-Z', axis_up='Y')
    print("FBX", tag, os.path.getsize(MOD + f"/{tag}.fbx"), len(objs))
