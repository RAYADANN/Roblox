# Build v4 knives (geometry only). exec() in Blender; set ONLY = ["Knife_D", ...] before exec to rebuild a subset.
import bpy
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(D + r"\kv4_lib.py", encoding="utf-8").read())
exec(open(D + r"\kv4_knives.py", encoding="utf-8").read())
_only = globals().get("ONLY") or list(BUILDERS)
for c in list(bpy.data.collections):
    if c.name.startswith("KV4_") and c.name[4:] in _only:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
for m in list(bpy.data.meshes):
    if m.users == 0: bpy.data.meshes.remove(m)
STATS = globals().get("STATS", {})
for tag in _only:
    b, g, gm, h = BUILDERS[tag]()
    STATS[tag] = dict(body=tris(b), glow=tris(g), gem=tris(gm), outline=tris(h), total=tris(b) + tris(g) + tris(gm) + tris(h))
