import bpy, math
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_render.py").read())
cam = setup_studio((1500, 1000))
for i, n in enumerate("ABC"):
    o = bpy.data.objects[f"Knife_{n}_Body"]; o.location = (0, (1 - i) * 0.062, 0); o.rotation_euler = (0, 0, -math.pi / 2)
look(cam, (0.03, 0, 1.0), (0.03, 0, 0), ortho=0.29)
light("L_key", (0.6, -0.5, 0.9), 25, 0.6, (1, 0.95, 0.88))
light("L_fill", (-0.8, 0.3, 0.5), 8, 1.0, (0.75, 0.85, 1.0))
light("L_rim", (0.0, 0.9, 0.3), 15, 0.5, (0.8, 0.9, 1.0))
sc = bpy.context.scene; sc.cycles.samples = 32
sc.render.filepath = r"C:\Projects\Roblox\BladeArena\docs\references\weapons\knife_variants\_wip_lit.png"
bpy.ops.render.render(write_still=True)
