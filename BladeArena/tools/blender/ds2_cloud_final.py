# Dragon v2 cloud final pass: knives_v5 copy -> BladeArena_dragon_skins_v2_final.blend, then ds2_final.py (bake 2048 + FBX + renders + motion + json).
import bpy, sys
bpy.ops.wm.open_mainfile(filepath="/home/claude/BA/assets/models/knives_v5/BladeArena_knives_v5.blend")
bpy.ops.wm.save_as_mainfile(filepath="/home/claude/BA/assets/models/dragon_skins_v2/BladeArena_dragon_skins_v2_final.blend", copy=False)
D = "/home/claude/BA/tools/blender"
exec(open(D + "/ds2_final.py", encoding="utf-8").read(), globals())
