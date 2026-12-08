# one .blend with all 8 final skins: import the baked FBX (texture embedded) into collections F4A_<Tag>, pack textures.
import glob, os
bpy.ops.wm.read_factory_settings(use_empty=True)
for f in sorted(glob.glob(MOD + "/*.fbx")):
    tag = os.path.basename(f)[:-4]; c = bpy.data.collections.new(f"F4A_{tag}"); bpy.context.scene.collection.children.link(c)
    before = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=f)
    for o in [o for o in bpy.data.objects if o not in before]:
        for cc in list(o.users_collection): cc.objects.unlink(o)
        c.objects.link(o)
try: bpy.ops.file.pack_all()
except Exception as e: print("pack fail", e)
bpy.ops.wm.save_as_mainfile(filepath=MOD + "/BladeArena_v4_final_a.blend")
print("PACK OK", len(bpy.data.objects), len(bpy.data.images))
