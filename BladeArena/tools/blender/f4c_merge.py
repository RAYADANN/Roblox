# merge the two final parts into assets/models/v4_final_c/BladeArena_v4_final_c.blend (textures packed)
# usage: python3 -I f4c_merge.py
import bpy, os
M = "/home/claude/F4C/assets/models/v4_final_c"
A = M + "/_part_TwinFang_SunMoon_TwinFang_BatWings_TwinFang_OceanWave_TwinFang_PlasmaStaff.blend"
B = M + "/_part_Stiletto_IceQueen_Stiletto_Cupid_Stiletto_WishingStar_Stiletto_PoisonApple.blend"
bpy.ops.wm.open_mainfile(filepath=A)
with bpy.data.libraries.load(B, link=False) as (src, dst):
    dst.collections = [c for c in src.collections if c.startswith("F4C_Stiletto_")]
for c in dst.collections:
    if c and c.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(c)
for c in bpy.context.scene.collection.children: c.hide_render = False; c.hide_viewport = False
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=M + "/BladeArena_v4_final_c.blend")
print("MERGED", [c.name for c in bpy.context.scene.collection.children])
