"""Собрать оба оружия (без запекания). exec в Blender."""
import bpy
for o in list(bpy.data.objects):
    if o.type == 'MESH': bpy.data.objects.remove(o, do_unlink=True)
for me in list(bpy.data.meshes):
    if me.users == 0: bpy.data.meshes.remove(me)
R = {}
nb = {}; exec(open('C:/Projects/Roblox/AnimeDuels/tools/blender/blade_build.py').read(), nb)
R["blade"] = nb['build_blade']()
for a, b in (("Handle", "BladeBase_Handle"), ("Glow", "BladeBase_Glow")):
    bpy.data.objects[a].name = b
ng = {}; exec(open('C:/Projects/Roblox/AnimeDuels/tools/blender/gun_build.py').read(), ng)
R["gun"] = ng['build_gun']()
for a, b in (("Handle", "GunBase_Handle"), ("Glow", "GunBase_Glow")):
    bpy.data.objects[a].name = b
