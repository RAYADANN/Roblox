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
bpy.ops.wm.read_factory_settings(use_empty=True)
import lib6
ph, gh = titan.make('Titan'); titan.head(gh); titan.scale_part(ph, titan.HEAD_S, (0.0, 46.0, 1.6))
gh.b('Dark', -5.6, 5.6, 44.0, 46.6, -4.5, 3.5)
gh.ob('Body2', (0, 45.0, 6.4), (7.6, 1.8, 0.9), rot=(-0.35, 0, 0))
obs = lib6.realize(ph)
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
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
nt = w.node_tree; bg = nt.nodes['Background']
bg.inputs[0].default_value = (0.62, 0.78, 1.0, 1)
bg.inputs[1].default_value = 0.9
Ls = bpy.data.lights.new('sun', 'SUN'); Ls.energy = 4.0; Ls.color = (1.0, 0.93, 0.82); Ls.angle = 0.1
so = bpy.data.objects.new('sun', Ls); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(40), 0, math.radians(yaw - 40))
cam = bpy.data.cameras.new('c'); cam.lens = lens; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co)
sc.camera = co
a = math.radians(yaw)
import titan as T
hc = (0.0, 53.0, 1.6)
tgt = Vector((hc[0], -hc[2], hc[1])) * SC
co.location = tgt + Vector((dist * math.sin(a), -dist * math.cos(a), ch)) * SC
co.rotation_euler = (tgt - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.film_transparent = True
sc.render.filepath = outp
bpy.ops.render.render(write_still=True)
