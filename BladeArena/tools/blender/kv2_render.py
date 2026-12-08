# Preview renders for knife v2. exec() after kv2_lib.py
import bpy, math
from mathutils import Vector, Matrix, Euler
OUT_IMG = ROOT + r"\docs\references\weapons\knife_v2"

def setup(res=(1600, 1000), engine='CYCLES', samples=48):
    sc = bpy.context.scene
    sc.render.engine = engine
    if engine == 'CYCLES':
        sc.cycles.samples = samples; sc.cycles.use_denoising = True
        try:
            prefs = bpy.context.preferences.addons['cycles'].preferences
            prefs.compute_device_type = 'OPTIX'; prefs.get_devices()
            for d in prefs.devices: d.use = True
            sc.cycles.device = 'GPU'
        except Exception: pass
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
    w = bpy.data.worlds.get("KV2_World") or bpy.data.worlds.new("KV2_World")
    sc.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear(); N = nt.nodes; L = nt.links.new
    out = N.new('ShaderNodeOutputWorld'); tc = N.new('ShaderNodeTexCoord'); sp = N.new('ShaderNodeSeparateXYZ')
    L(tc.outputs['Window'], sp.inputs[0])
    cr = N.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].color = (*srgb("#0C1028"), 1); cr.color_ramp.elements[1].color = (*srgb("#2B3A78"), 1)
    L(sp.outputs['Y'], cr.inputs[0])
    bgc = N.new('ShaderNodeBackground'); L(cr.outputs[0], bgc.inputs[0])
    bgl = N.new('ShaderNodeBackground'); bgl.inputs[0].default_value = (0.32, 0.36, 0.48, 1); bgl.inputs[1].default_value = 0.8
    lp = N.new('ShaderNodeLightPath'); mx = N.new('ShaderNodeMixShader')
    L(lp.outputs['Is Camera Ray'], mx.inputs[0]); L(bgl.outputs[0], mx.inputs[1]); L(bgc.outputs[0], mx.inputs[2])
    L(mx.outputs[0], out.inputs[0])
    cam = bpy.data.objects.get("KV2_Cam")
    if not cam:
        cam = bpy.data.objects.new("KV2_Cam", bpy.data.cameras.new("KV2_Cam")); sc.collection.objects.link(cam)
    sc.camera = cam
    for nm, loc, e, sz in (("KV2_Key", (-0.35, 0.45, 0.6), 22, 0.6), ("KV2_Rim", (0.4, -0.3, -0.2), 18, 0.4), ("KV2_Fill", (0.4, 0.1, 0.5), 6, 0.8)):
        l = bpy.data.objects.get(nm)
        if not l:
            l = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'AREA')); sc.collection.objects.link(l)
        l.data.energy = e; l.data.size = sz; l.location = loc
        l.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return cam

def show_only(tag):
    for c in bpy.context.scene.collection.children:
        on = c.name == f"KV2_{tag}"
        c.hide_render = not on; c.hide_viewport = not on

def pose(body, mode):
    if mode == "side":
        body.rotation_euler = Euler((0, 0, -math.pi / 2), 'XYZ')
    elif mode == "hero":
        body.rotation_euler = Euler((0, 0, -math.radians(52)), 'XYZ'); body.rotation_euler.rotate(Euler((0, 0, 0)))
        az, tl = {"Knife_A": (-52, -28), "Knife_B": (-50, -28), "Knife_C": (-62, -26)}.get(body.name[:-5], (-52, -28))
        body.matrix_world = Matrix.Rotation(math.radians(az), 4, 'Z') @ Matrix.Rotation(math.radians(tl), 4, 'Y')
    elif mode == "tip":
        body.matrix_world = Matrix.Rotation(-math.radians(35), 4, 'Z') @ Matrix.Rotation(math.radians(55), 4, 'X') @ Matrix.Rotation(math.radians(-20), 4, 'Y')
    body.location = (0, 0, 0)

def frame_cam(cam, body, mode, margin=1.05):
    bpy.context.view_layer.update()
    pts = []
    for o in [body] + list(body.children):
        if o.type != 'MESH': continue
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (mn + mx) / 2
    sc = bpy.context.scene; asp = sc.render.resolution_x / sc.render.resolution_y
    w = mx.x - mn.x; h = mx.y - mn.y
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(w, h * asp) * margin
    cam.location = (ctr.x, ctr.y, 1.0); cam.rotation_euler = (0, 0, 0)
    cam.data.clip_start = 0.01; cam.data.clip_end = 5

def render(tag, mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(tag)
    body = bpy.data.objects[f"{tag}_Body"]
    keep = body.matrix_world.copy()
    pose(body, mode); frame_cam(cam, body, mode)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep
