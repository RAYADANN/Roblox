# python render.py <out.png> <cam x y z> <look x y z> [lens] [res] [cutaway]   (roblox studs, gabarit frame)
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
from mathutils import Vector
import chargingbay as cb
from lib6 import SC
a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
outp = a[0]
cam = tuple(map(float, a[1:4])); look = tuple(map(float, a[4:7]))
lens = float(a[7]) if len(a) > 7 else 35
res = a[8] if len(a) > 8 else '1600x1000'
cut = len(a) > 9 and a[9] == 'cut'


def P(x, y, z):
    return Vector((x * SC, -z * SC, y * SC))


obs = cb.realize_all()
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = map(int, res.split('x'))
sc.view_settings.view_transform = 'Standard'
L = os.path.join(HERE, 'lib')
simg = bpy.data.images.load(os.path.join(L, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(L, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
cache = {}


def mat(col, neon, emit=3.0, alpha=1.0):
    key = (tuple(col), neon, alpha)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    lin = (*[c ** 2.2 for c in col], 1)
    b.inputs['Roughness'].default_value = 0.5
    if neon:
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
    o.data.materials.clear(); o.data.materials.append(mat(cb.COLORS[k], k in cb.NEONS))


def box(c0, c1, col, neon=False, rot=None, piv=None):
    x0, y0, z0 = c0; x1, y1, z1 = c1
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.scale = ((x1 - x0) * SC, (z1 - z0) * SC, (y1 - y0) * SC)
    o.location = P((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    if rot is not None:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        o.rotation_euler = (-rot, 0, 0)
    me = o.data; uv = me.uv_layers.active
    for l in me.loops:
        v = me.vertices[l.vertex_index].co
        uv.data[l.index].uv = (v.x * 4, v.y * 4)
    o.data.materials.append(mat(col, neon))
    return o


NE = cb.NEON_ANIM
# stand-ins for the KEPT original parts (wall-screen face, console monitor + screen)
box((-2.5, 3.0, 6.12), (2.5, 7.0, 6.25), (0.05, 0.07, 0.12))
for sx in (-1, 1):
    box((sx * 1.2 - 0.45, 5.0, 6.05), (sx * 1.2 + 0.45, 5.9, 6.12), NE, True)
box((-1.0, 3.9, 6.05), (1.0, 4.2, 6.12), NE, True)
box((-1.75, 3.38, 0.28), (1.75, 5.88, 1.28), (0.11, 0.11, 0.13), rot=math.radians(25))
box((-1.5, 3.7, 0.12), (1.5, 5.45, 0.25), NE, True, rot=math.radians(25))
# ground
bpy.ops.mesh.primitive_plane_add(size=300 * SC); pl = bpy.context.active_object
me = pl.data; uv = me.uv_layers.active
for l in me.loops:
    v = me.vertices[l.vertex_index].co
    uv.data[l.index].uv = (v.x / SC, v.y / SC)
pl.data.materials.append(mat((0.36, 0.62, 0.36), False))
if cut:
    for o in obs:
        if o.name in ('CB_Body', 'CB_Dark', 'CB_Accent', 'CB_Glow'):
            pass
    # hide roof by clipping: move camera clip is not enough -> delete faces above y=9.45 in roof objects
    import bmesh
    for o in obs:
        bm = bmesh.new(); bm.from_mesh(o.data)
        kill = [f for f in bm.faces if min((v.co.z / SC) for v in f.verts) > 9.0 and o['kind'] in
                ('Body', 'Dark', 'Accent', 'Glow', 'Body2', 'Gen1', 'Gen1N', 'Gen2', 'Gen2N')]
        bmesh.ops.delete(bm, geom=kill, context='FACES'); bm.to_mesh(o.data); bm.free()
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.62, 0.78, 1.0, 1); bg.inputs[1].default_value = 0.9
Ls = bpy.data.lights.new('sun', 'SUN'); Ls.energy = 3.5; Ls.color = (1.0, 0.94, 0.85); Ls.angle = 0.12
so = bpy.data.objects.new('sun', Ls); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(48), 0, math.radians(-150))
for (x, z) in ((0, -2), (-5, 3), (5, 3)):                          # interior fill
    lp = bpy.data.lights.new('p', 'POINT'); lp.energy = 60; lp.color = (0.8, 0.9, 1.0)
    lo = bpy.data.objects.new('p', lp); sc.collection.objects.link(lo); lo.location = P(x, 8.0, z)
c = bpy.data.cameras.new('c'); c.lens = lens; co = bpy.data.objects.new('c', c); sc.collection.objects.link(co)
sc.camera = co
co.location = P(*cam)
co.rotation_euler = (P(*look) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp
bpy.ops.render.render(write_still=True)
