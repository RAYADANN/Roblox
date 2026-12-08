import sys, math, bpy
from mathutils import Vector
OUT = '/home/claude/crf/out5'
bpy.ops.wm.open_mainfile(filepath=f'{OUT}/robots_brick.blend')
sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = 1200, 800
sc.view_settings.view_transform = 'Standard'
def flat(col, emit=0):
    m = bpy.data.materials.new('x'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*[c ** 2.2 for c in col], 1); b.inputs['Roughness'].default_value = 0.5
    if emit: b.inputs['Emission Color'].default_value = (*[c ** 2.2 for c in col], 1); b.inputs['Emission Strength'].default_value = emit
    return m
C = {('A', 'Body'): flat((1, .75, .16)), ('A', 'Dark'): flat((.2, .21, .24)), ('B', 'Body'): flat((.16, .15, .2)), ('B', 'Dark'): flat((.07, .07, .09)),
     'Accent': flat((1, .55, .16)), ('A', 'Glow'): flat((1, .8, .25), 5), ('B', 'Glow'): flat((.9, .2, 1), 5)}
yaw = float(sys.argv[-1])
for o in bpy.data.objects:
    k = o['kind']; s = o['set']; k2 = 'Glow' if k == 'Eyes' else k
    o.data.materials.clear(); o.data.materials.append(C['Accent'] if k == 'Accent' else C[(s, k2)])
    o.location.x += -1.7 if s == 'A' else 1.7
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.6, 0.75, 0.95, 1)
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(-35))
bpy.ops.mesh.primitive_plane_add(size=40); bpy.context.active_object.data.materials.append(flat((.3, .75, .3)))
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
a = math.radians(yaw); co.location = (13 * math.sin(a), -13 * math.cos(a), 4.0)
co.rotation_euler = (Vector((0, 0, 2.5)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = f'{OUT}/prev_{int(yaw)}.png'; bpy.ops.render.render(write_still=True)
