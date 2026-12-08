# Build all three v2 knives (geometry only). exec() in Blender.
import bpy
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(D + r"\kv2_lib.py", encoding="utf-8").read())
exec(open(D + r"\kv2_knives.py", encoding="utf-8").read())
for c in list(bpy.data.collections):
    if c.name.startswith("KV2_"):
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
for c in bpy.context.scene.collection.children:
    if not c.name.startswith("KV2_"): c.hide_render = True; c.hide_viewport = True
for m in list(bpy.data.meshes):
    if m.users == 0: bpy.data.meshes.remove(m)
STATS = {}
for f in (build_A, build_B, build_C):
    b, g, h = f()
    STATS[b.name] = dict(body=tris(b), glow=tris(g), outline=tris(h), total=tris(b) + tris(g) + tris(h))
