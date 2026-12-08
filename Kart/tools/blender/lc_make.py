# Build one variant, save .blend + .fbx, render shots.  Needs: VAR, FOLDER, PCT, FRAME (camera distance mult)
import bpy, os
DIR = "C:\\Projects\\Roblox\\Kart\\tools\\blender\\"
BASE = "C:\\Projects\\Roblox\\Kart\\assets\\models\\legendary_car\\"
g = {"__name__": "lc"}
for f in ("lc_lib.py", VAR + ".py", "lc_join.py"):
    exec(compile(open(DIR + f).read(), f, "exec"), g)
info = g["result"]; root = bpy.data.objects[g["ROOTNAME"]]
out = BASE + FOLDER + "\\"; os.makedirs(out, exist_ok=True)
per = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'}
# FBX (car only)
if EXPORT:
    bpy.ops.object.select_all(action='DESELECT')
    for o in [root] + list(root.children_recursive): o.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.fbx(filepath=out + g["ROOTNAME"] + ".fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
        apply_scale_options='FBX_SCALE_UNITS', axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', bake_space_transform=False)
# render
gl = dict(globals()); gl["DIR"] = DIR
exec(compile(open(DIR + "legendary_car_render.py").read(), "render", "exec"), gl)
sc = bpy.context.scene
from mathutils import Vector
for cn in ("Cam_34", "Cam_Game", "Cam_Side"):
    c = bpy.data.objects[cn]; aim = Vector((0, 0.3, 1.0 * AIMZ))
    c.location = aim + (c.location - aim) * FRAME
    d = aim - c.location; c.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
sc.render.resolution_percentage = PCT
sc.eevee.taa_render_samples = 16 if PCT < 100 else 128
for cn, fn in SHOTS:
    sc.camera = bpy.data.objects[cn]; sc.render.filepath = out + fn; bpy.ops.render.render(write_still=True)
if EXPORT:
    bpy.ops.wm.save_as_mainfile(filepath=out + g["ROOTNAME"] + ".blend", copy=True)
result = {"tris": info["tris"], "per": per}
