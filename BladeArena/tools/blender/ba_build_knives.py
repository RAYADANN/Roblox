import bpy, math
for _c in bpy.context.scene.collection.children: _c.hide_viewport = False; _c.hide_render = False
for o in list(bpy.data.objects):
    if o.name.startswith(("Knife_", "A_", "B_", "C_", "cut")): bpy.data.objects.remove(o, do_unlink=True)
for m in list(bpy.data.meshes):
    if m.users == 0: bpy.data.meshes.remove(m)
for m in list(bpy.data.materials):
    if m.name.startswith(("Paint_", "M_Knife", "M_Glow")): bpy.data.materials.remove(m)
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_knives.py").read())
KN = {}
for f in (build_A, build_B, build_C):
    b, g = f(); KN[b.name] = (tris(b), tris(g))
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_bake.py").read())
for n in "ABC": bake_knife(n, samples=16)
