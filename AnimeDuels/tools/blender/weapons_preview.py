"""Витринная сцена для рендеров оружия (EEVEE). exec(...); setup_stage(); shot(name, target, cam_loc, look_at, lens)"""
import bpy, math
from mathutils import Vector

def setup_stage(res=(1600, 900)):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'AgX'
    try: sc.view_settings.look = 'AgX - Punchy'
    except Exception: pass
    w = sc.world or bpy.data.worlds.new("World"); sc.world = w
    w.use_nodes = True; nt = w.node_tree
    bg = next(n for n in nt.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value = (0.010, 0.012, 0.022, 1); bg.inputs[1].default_value = 1.0
    for o in list(bpy.data.objects):
        if o.type in ('LIGHT', 'CAMERA'): bpy.data.objects.remove(o, do_unlink=True)
    def area(name, loc, rot, energy, color, size):
        l = bpy.data.lights.new(name, 'AREA'); l.energy = energy; l.color = color; l.size = size
        o = bpy.data.objects.new(name, l); sc.collection.objects.link(o); o.location = loc
        o.rotation_euler = rot
        return o
    def aim(o, target=(0, -0.6, 0.2)):
        d = Vector(target) - o.location; o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    k = area("Key", (3.0, 2.0, 3.5), (0, 0, 0), 450, (1.0, 0.95, 0.9), 2.5); aim(k)
    r = area("RimCyan", (-2.5, -3.0, 1.5), (0, 0, 0), 600, (0.35, 0.85, 1.0), 1.5); aim(r)
    r2 = area("RimRed", (-3.0, 2.5, 0.8), (0, 0, 0), 350, (1.0, 0.25, 0.3), 1.5); aim(r2)
    f = area("Fill", (2.5, -1.0, -1.5), (0, 0, 0), 120, (0.7, 0.75, 1.0), 3.0); aim(f)
    cam = bpy.data.cameras.new("Cam"); co = bpy.data.objects.new("Cam", cam); sc.collection.objects.link(co); sc.camera = co
    return co

def shot(path, cam_loc, look_at, lens=50):
    sc = bpy.context.scene; co = sc.camera
    co.location = cam_loc; co.data.lens = lens
    d = Vector(look_at) - Vector(cam_loc); co.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path
