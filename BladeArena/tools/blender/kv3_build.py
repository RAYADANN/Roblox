# Build all three v3 knives (geometry only). exec() in Blender.
import bpy
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(D + r"\kv3_lib.py", encoding="utf-8").read())
exec(open(D + r"\kv3_knives.py", encoding="utf-8").read())
for c in list(bpy.data.collections):
    if c.name.startswith("KV3_"):
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
for c in bpy.context.scene.collection.children:
    if not c.name.startswith("KV3_"): c.hide_render = True; c.hide_viewport = True
for m in list(bpy.data.meshes):
    if m.users == 0: bpy.data.meshes.remove(m)
STATS = {}
for f in (build_A, build_B, build_C):
    b, g, gm, h = f()
    STATS[b.name] = dict(body=tris(b), glow=tris(g), gem=tris(gm), outline=tris(h), total=tris(b) + tris(g) + tris(gm) + tris(h))
