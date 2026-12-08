import bpy, math
BACKDROP = globals().get('BACKDROP', (0.66, 0.70, 0.80, 1))
from mathutils import Vector
sc = bpy.context.scene
col = sc.collection
for n in ("Studio_Floor", "Key", "Rim", "Fill", "Top", "Cam_34", "Cam_Game", "Cam_Side"):
    o = bpy.data.objects.get(n)
    if o: bpy.data.objects.remove(o, do_unlink=True)

sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 1600, 1000
sc.render.film_transparent = False
sc.view_settings.view_transform = 'AgX'
try: sc.view_settings.look = 'AgX - Punchy'
except Exception: pass
ee = sc.eevee
for k, v in (("taa_render_samples", 64), ("use_shadows", True), ("use_raytracing", True), ("shadow_ray_count", 2)):
    try: setattr(ee, k, v)
    except Exception: pass
try: ee.ray_tracing_options.resolution_scale = '1'
except Exception: pass

# world: flat neutral blue-grey studio (matches floor tone so the horizon dissolves)
w = sc.world or bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
nt = w.node_tree; nt.nodes.clear()
out = nt.nodes.new("ShaderNodeOutputWorld"); bg = nt.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.40, 0.44, 0.53, 1); bg.inputs["Strength"].default_value = 1.0
bg2 = nt.nodes.new("ShaderNodeBackground"); bg2.inputs["Color"].default_value = BACKDROP; bg2.inputs["Strength"].default_value = 1.0
lp = nt.nodes.new("ShaderNodeLightPath"); mx = nt.nodes.new("ShaderNodeMixShader")
nt.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0]); nt.links.new(bg.outputs["Background"], mx.inputs[1]); nt.links.new(bg2.outputs["Background"], mx.inputs[2])
nt.links.new(mx.outputs["Shader"], out.inputs["Surface"])

# floor with curved backdrop feel: big disc, neutral blue-grey
bpy.ops.mesh.primitive_circle_add(vertices=64, radius=400, fill_type='NGON', location=(0, 0, 0))
fl = bpy.context.active_object; fl.name = "Studio_Floor"
fm = bpy.data.materials.get("M_Floor") or bpy.data.materials.new("M_Floor"); fm.use_nodes = True
b = fm.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.17, 0.19, 0.24, 1); b.inputs["Roughness"].default_value = 0.6
fl.data.materials.append(fm)

def light(name, kind, loc, energy, color, size=3.0, aim=(0, 0, 0.8)):
    ld = bpy.data.lights.new(name, kind); ld.energy = energy; ld.color = color
    if kind == 'AREA': ld.size = size
    if kind == 'SUN': ld.angle = math.radians(size)
    o = bpy.data.objects.new(name, ld); col.objects.link(o); o.location = loc
    d = Vector(aim) - Vector(loc); o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return o
light("Key", 'SUN', (6, 6, 10), 5.0, (1.0, 0.93, 0.82), size=3)
light("Rim", 'AREA', (-4, -9, 5), 2600, (0.55, 0.75, 1.0), size=6)
light("Fill", 'AREA', (-9, 5, 3), 900, (0.7, 0.8, 1.0), size=8)
light("Top", 'AREA', (0, 0, 9), 900, (1.0, 1.0, 1.0), size=6)

def cam(name, loc, aim, lens):
    cd = bpy.data.cameras.new(name); cd.lens = lens
    o = bpy.data.objects.new(name, cd); col.objects.link(o); o.location = loc
    d = Vector(aim) - Vector(loc); o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return o
cam("Cam_34", (8.6, 9.2, 4.4), (0, 0.2, 0.9), 50)
cam("Cam_Game", (0, -11.5, 6.2), (0, 0.6, 0.9), 42)   # behind & above, like the gameplay camera
cam("Cam_Side", (14.5, 0, 1.6), (0, 0, 0.95), 55)
sc.camera = bpy.data.objects["Cam_34"]

# bloom via compositor (Blender 5 node-group compositor)
try:
    ng = sc.compositing_node_group
    if ng is None:
        ng = bpy.data.node_groups.new("Comp", "CompositorNodeTree"); sc.compositing_node_group = ng
    ng.nodes.clear()
    ng.interface.clear()
    ng.interface.new_socket("Image", in_out='OUTPUT', socket_type='NodeSocketColor')
    rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare"); go = ng.nodes.new("NodeGroupOutput")
    for k, v in (("Type", "Bloom"), ("Quality", "High")):
        try: gl.inputs[k].default_value = v
        except Exception: pass
    for k, v in (("Threshold", 1.2), ("Strength", 0.55), ("Size", 0.6)):
        try: gl.inputs[k].default_value = v
        except Exception: pass
    ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs["Image"], go.inputs[0])
    bloom = "ok"
except Exception as e:
    bloom = repr(e)
result = {"bloom": bloom}
