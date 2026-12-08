import sys, math, bpy
from mathutils import Vector
OUT = '/home/claude/cores/out'
argv = sys.argv[1:]
mode = argv[0] if argv else 'all'   # 'all' or core index
bpy.ops.wm.open_mainfile(filepath=f'{OUT}/cores.blend')
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = True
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
# showcase palettes per core (Body, Dark, Accent, Glow)
PAL = [((.95, .74, .18), (.2, .21, .24), (1, .5, .12), (.55, 1, .45)),
       ((.82, .86, .9), (.18, .2, .24), (.2, .55, 1), (.35, .85, 1)),
       ((.2, .19, .26), (.09, .09, .11), (.55, .3, .9), (1, .3, 1)),
       ((.9, .9, .92), (.16, .17, .2), (.25, .8, .75), (.4, 1, .95)),
       ((.12, .12, .14), (.06, .06, .07), (1, .72, .15), (1, .8, .3))]
M = {}
for i, (b, d, a, gl) in enumerate(PAL):
    M[i] = {'Body': mat(b), 'Dark': mat(d), 'Accent': mat(a), 'Glow': mat(gl, 6), 'Ring1': mat(a), 'Ring2': mat(gl, 6), 'Shell': mat(gl, 1.5, studs=False)}
SP = 3.6 / 1.6
RROT = {'core_reactor_Ring1': (90, 0, 0), 'core_gyro_Ring2': (0, 0, 60), 'core_crystal_Ring1': (90, 0, 0), 'core_cube_Ring1': (75, 0, 15)}
for o in bpy.data.objects:
    i = o['ci']
    o.data.materials.clear(); o.data.materials.append(M[i]['Glow' if o.name == 'core_cube_Ring1' else o['kind']])
    o.location.x += (i - 2) * SP
    if o.name in RROT:
        import mathutils
        me = o.data; vs = [v.co.copy() for v in me.vertices]; c = sum(vs, mathutils.Vector()) / len(vs)
        rx, ry, rz = [math.radians(a) for a in RROT[o.name]]
        R = mathutils.Euler((rx, ry, rz)).to_matrix()
        for v in me.vertices: v.co = R @ (v.co - c) + c
    if mode != 'all' and i != int(mode): o.hide_render = True
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.5; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(-35))
bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, -1.40 / 1.6)); bpy.context.active_object.data.materials.append(mat((.4, .45, .55), studs=False))
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
if mode == 'all':
    sc.render.resolution_x, sc.render.resolution_y = 1600, 520; cam.lens = 50
    co.location = (0, -15.5, 2.6); tgt = Vector((0, 0, 0))
    sc.render.filepath = f'{OUT}/row.png'
else:
    i = int(mode); yaw = float(argv[1]) if len(argv) > 1 else 30
    sc.render.resolution_x, sc.render.resolution_y = 900, 900; cam.lens = 50
    a = math.radians(yaw); cx = (i - 2) * SP
    co.location = (cx + 3.9 * math.sin(a), -3.9 * math.cos(a), 1.3); tgt = Vector((cx, 0, 0))
    sc.render.filepath = f'{OUT}/core_{i}_{int(yaw)}.png'
co.rotation_euler = (tgt - co.location).to_track_quat('-Z', 'Y').to_euler()
bpy.ops.render.render(write_still=True)
