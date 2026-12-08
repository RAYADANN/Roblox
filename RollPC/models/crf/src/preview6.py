import sys, math, bpy
from mathutils import Vector
OUT = '/home/claude/crf/out6'
argv = sys.argv[sys.argv.index('--') + 1:]
yaw = float(argv[0]); tag = argv[1]
bpy.ops.wm.open_mainfile(filepath=f'{OUT}/robots_v6.blend')
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = 1000, 720
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load('/home/claude/crf/out5/stud_color.png')
nimg = bpy.data.images.load('/home/claude/crf/out5/stud_normal.png'); nimg.colorspace_settings.name = 'Non-Color'
def mat(col, emit=0, studs=True):
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    lin = (*[c ** 2.2 for c in col], 1)
    b.inputs['Roughness'].default_value = 0.55
    if emit:
        b.inputs['Base Color'].default_value = lin
        b.inputs['Emission Color'].default_value = lin; b.inputs['Emission Strength'].default_value = emit
        return m
    if studs:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'
        mix.inputs[6].default_value = lin
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    else:
        b.inputs['Base Color'].default_value = lin
    return m
C = {('A', 'Body'): mat((1, .78, .2)), ('A', 'Dark'): mat((.21, .22, .25)), ('A', 'Accent'): mat((1, .55, .16), studs=False),
     ('A', 'Glow'): mat((1, .9, .55), 4), ('A', 'Eyes'): mat((.4, .9, 1), 5),
     ('B', 'Body'): mat((.18, .165, .23)), ('B', 'Dark'): mat((.08, .08, .1)), ('B', 'Accent'): mat((.42, .24, .72), studs=False),
     ('B', 'Glow'): mat((1, .25, 1), 5), ('B', 'Eyes'): mat((1, .9, 1), 6)}
for o in bpy.data.objects:
    o.data.materials.clear(); o.data.materials.append(C[(o['set'], o['kind'])])
    o.location.x += -3.4 / 1.6 * 1.0 if o['set'] == 'A' else 3.4 / 1.6
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.5; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(45), 0, math.radians(-35 + (180 if yaw > 90 else 0)))
bpy.ops.mesh.primitive_plane_add(size=60); bpy.context.active_object.data.materials.append(mat((.35, .75, .35), studs=False))
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
a = math.radians(yaw); co.location = (14 * math.sin(a), -14 * math.cos(a), 5.0)
co.rotation_euler = (Vector((0, 0, 2.5)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = f'{OUT}/prev_{tag}.png'; bpy.ops.render.render(write_still=True)
