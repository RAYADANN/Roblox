import bpy, math
from mathutils import Vector, Matrix, Euler

def setup_studio(res=(1600, 1000)):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    w = bpy.data.worlds.get("BA_World") or bpy.data.worlds.new("BA_World")
    sc.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputWorld'); bg = nt.nodes.new('ShaderNodeBackground')
    sky = nt.nodes.new('ShaderNodeTexGradient'); tc = nt.nodes.new('ShaderNodeTexCoord')
    mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value = (0, -math.pi / 2, 0)
    cr = nt.nodes.new('ShaderNodeValToRGB')
    cr.color_ramp.elements[0].color = (0.10, 0.11, 0.13, 1); cr.color_ramp.elements[1].color = (0.55, 0.58, 0.64, 1)
    nt.links.new(tc.outputs['Generated'], mp.inputs[0]); nt.links.new(mp.outputs[0], sky.inputs[0])
    nt.links.new(sky.outputs[0], cr.inputs[0]); nt.links.new(cr.outputs[0], bg.inputs[0])
    bg.inputs['Strength'].default_value = 1.0
    nt.links.new(bg.outputs[0], out.inputs[0])
    cam = bpy.data.objects.get("BA_Cam")
    if not cam:
        cd = bpy.data.cameras.new("BA_Cam"); cam = bpy.data.objects.new("BA_Cam", cd); sc.collection.objects.link(cam)
    sc.camera = cam
    return cam

def light(name, loc, energy, size, color=(1, 1, 1), target=(0, 0, 0)):
    l = bpy.data.objects.get(name)
    if not l:
        ld = bpy.data.lights.new(name, 'AREA'); l = bpy.data.objects.new(name, ld); bpy.context.scene.collection.objects.link(l)
    l.data.energy = energy; l.data.size = size; l.data.color = color; l.hide_render = False
    l.location = loc
    d = Vector(target) - Vector(loc); l.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return l

def backdrop(color=(0.32, 0.34, 0.38)):
    ob = bpy.data.objects.get("BA_Backdrop")
    if not ob:
        bpy.ops.mesh.primitive_plane_add(size=4)
        ob = bpy.context.active_object; ob.name = "BA_Backdrop"
    m = bpy.data.materials.get("BA_Backdrop") or bpy.data.materials.new("BA_Backdrop"); m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF"); p.inputs['Base Color'].default_value = (*color, 1); p.inputs['Roughness'].default_value = 0.8
    ob.data.materials.clear(); ob.data.materials.append(m)
    return ob

def look(cam, loc, target, lens=85, ortho=None):
    cam.location = loc
    d = Vector(target) - Vector(loc); cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    if ortho:
        cam.data.type = 'ORTHO'; cam.data.ortho_scale = ortho
    else:
        cam.data.type = 'PERSP'; cam.data.lens = lens
    cam.data.clip_start = 0.005; cam.data.clip_end = 50

def only(colls):
    for c in bpy.context.scene.collection.children:
        c.hide_render = c.name not in colls
        c.hide_viewport = c.name not in colls
