import bpy, math
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_arms.py").read())
arm, meshes = build_arms()
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_fp.py").read())
skin = bpy.data.materials["Prev_Skin"]; slv = bpy.data.materials["Prev_Sleeve"]
for s in "RL":
    bpy.data.objects[f"{s}_Arm_Skin"].data.materials[0] = skin
    bpy.data.objects[f"{s}_Arm_Sleeve"].data.materials[0] = slv
    pose_grip(arm, s, HAND_OVR.get(s))
attach_knife(arm, "R", bpy.data.objects[f"Knife_{KN_V}_Body"]); attach_knife(arm, "L", bpy.data.objects[f"Knife_{KN_V}_Body_L"])
only(["FP_Arms", f"Knife_{KN_V}"])
cam = fp_camera()
sc = bpy.context.scene; sc.cycles.samples = 24
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
