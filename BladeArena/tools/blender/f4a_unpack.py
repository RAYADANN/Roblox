# re-save the combined .blend with textures linked (relative //T_*.png next to it) instead of packed -> small file for transfer
import os
bpy.ops.wm.open_mainfile(filepath=MOD + "/BladeArena_v4_final_a.blend")
for im in bpy.data.images:
    base = os.path.basename(im.filepath or im.name)
    if im.packed_file: im.unpack(method='REMOVE')
    im.filepath = "//" + base; print("IMG", im.name, im.filepath, os.path.exists(MOD + "/" + base))
bpy.ops.wm.save_as_mainfile(filepath=MOD + "/BladeArena_v4_final_a.blend", relative_remap=True)
