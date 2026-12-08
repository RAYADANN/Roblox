# Shared render/scene helpers for Hunter/Tactical concept blockouts (container bpy or background Blender).
import bpy, math, os
def setup_render(cam_u=0.085, ortho=0.46, res=(1200, 560)):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"; sh.color_type = "TEXTURE"; sh.show_object_outline = True; sh.object_outline_color = (0.02, 0.02, 0.05)
    sh.show_cavity = True; sh.cavity_type = "WORLD"; sh.show_specular_highlight = True
    sc.display.render_aa = "16"
    sc.render.film_transparent = True; sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.get("HC_Cam")
    if not cam:
        cd = bpy.data.cameras.new("HC_Cam"); cam = bpy.data.objects.new("HC_Cam", cd); sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"; cam.data.ortho_scale = ortho
    cam.location = (0.0, cam_u, 1.0); cam.rotation_euler = (0, 0, math.radians(90)); sc.camera = cam

def import_base(fbx, colname):
    c = bpy.data.collections.get(colname)
    if c: return c
    c = bpy.data.collections.new(colname); bpy.context.scene.collection.children.link(c)
    before = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=fbx)
    for o in set(bpy.data.objects) - before:
        for uc in list(o.users_collection): uc.objects.unlink(o)
        c.objects.link(o)
        if o.name.endswith("_Outline") or o.type != "MESH": o.hide_render = True
    return c

def render_only(colname, path):
    for o in bpy.context.scene.objects:
        if o.type in ("CAMERA", "LIGHT"): continue
        inside = any(c.name == colname for c in o.users_collection)
        if inside and (o.name.endswith("_Outline") or o.type == "EMPTY"): inside = False
        o.hide_render = not inside
    bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)
