import bpy, math
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_render.py").read())
cam = setup_studio((1500, 1000))
for i, n in enumerate("ABC"):
    o = bpy.data.objects[f"Knife_{n}_Body"]; o.location = (-{'A':0.0,'B':-0.012,'C':0.004}[n] if False else 0.0, (1 - i) * 0.062, 0); o.rotation_euler = (0, 0, -math.pi / 2)
look(cam, (0.03, 0, 1.0), (0.03, 0, 0), ortho=0.29)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.device = 'GPU'
sc.render.filepath = r"C:\Projects\Roblox\BladeArena\docs\references\weapons\knife_variants\_wip_top.png"
