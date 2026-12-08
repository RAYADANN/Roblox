# python render.py <out.png> <yaw_deg> <cam_height> <dist> [look_y] [lens] [res]
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
from mathutils import Vector
import titan
from lib6 import SC
args = sys.argv[1:]
outp, yaw, ch, dist = args[0], float(args[1]), float(args[2]), float(args[3])
look_y = float(args[4]) if len(args) > 4 else 28
lens = float(args[5]) if len(args) > 5 else 35
res = args[6] if len(args) > 6 else '1280x800'
obs = titan.realize_all()
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = map(int, res.split('x'))
sc.view_settings.view_transform = 'Standard'
L = os.path.join(HERE, 'lib')
simg = bpy.data.images.load(os.path.join(L, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(L, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
cache = {}


def mat(col, kind, emit=6.0):
    key = (tuple(col), kind)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    lin = (*[c ** 2.2 for c in col], 1)
    b.inputs['Roughness'].default_value = 0.5
    if kind in ('Glow', 'Eyes'):
        b.inputs['Base Color'].default_value = lin
        b.inputs['Emission Color'].default_value = lin; b.inputs['Emission Strength'].default_value = emit
    else:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    cache[key] = m; return m


for o in obs:
    k = o['kind']
    o.data.materials.clear(); o.data.materials.append(mat(titan.COLORS[k], k, 2.2 if o.name == 'Core_Glow' else 1.6))
# ground: green stud plane + circle hint
bpy.ops.mesh.primitive_plane_add(size=400 * SC); pl = bpy.context.active_object
me = pl.data; uv = me.uv_layers.active
for l in me.loops:
    v = me.vertices[l.vertex_index].co
    uv.data[l.index].uv = (v.x / SC, v.y / SC)
pl.data.materials.append(mat((0.36, 0.80, 0.38), 'Body'))
bpy.ops.mesh.primitive_torus_add(major_radius=30 * SC, minor_radius=0.25 * SC, location=(0, 0, 0.02))
bpy.context.active_object.data.materials.append(mat((1.0, 0.82, 0.2), 'Glow', 2.0))
# human-scale reference (5-stud blocky player)
for (x, y, z, sx, sy, sz, col) in ((6, 0, 22, 1, 1, 2, (0.2, 0.4, 0.9)), (6, 0, 25, 1.1, 0.6, 1.6, (0.9, 0.3, 0.3)),
                                    (6, 0, 27.3, 0.6, 0.6, 0.6, (0.95, 0.8, 0.6))):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x * SC, -z * SC, (y + 0) * SC))
    c = bpy.context.active_object; c.scale = (sx * SC, sz * 0.5 * SC, sy * SC)
for o in list(sc.objects):
    if o.type == 'MESH' and o.name.startswith('Cube'):
        o.location.z = 0; o.data.materials.append(mat((0.9, 0.35, 0.3), 'Body'))
# simple 5-stud figure: one block 2x5x1
bpy.data.objects.remove(bpy.data.objects['Cube.001']); bpy.data.objects.remove(bpy.data.objects['Cube.002'])
c = bpy.data.objects['Cube']; c.location = (7 * SC, -24 * SC, 2.5 * SC); c.scale = (2 * SC, 1 * SC, 5 * SC)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
nt = w.node_tree; bg = nt.nodes['Background']
bg.inputs[0].default_value = (0.62, 0.78, 1.0, 1)
bg.inputs[1].default_value = 0.9
Ls = bpy.data.lights.new('sun', 'SUN'); Ls.energy = 4.0; Ls.color = (1.0, 0.93, 0.82); Ls.angle = 0.1
so = bpy.data.objects.new('sun', Ls); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(yaw + 35))
cam = bpy.data.cameras.new('c'); cam.lens = lens; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co)
sc.camera = co
a = math.radians(yaw)
co.location = (dist * math.sin(a) * SC, -dist * math.cos(a) * SC, ch * SC)
co.rotation_euler = (Vector((0, 0, look_y * SC)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp
bpy.ops.render.render(write_still=True)
